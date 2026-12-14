//! Kado gateway integration, adapted from research-assistant's ai_bridge.
use super::{env::non_empty_env, types::*, LlmProvider};
use async_trait::async_trait;
use serde_json::{json, Value};
use std::time::{Duration, Instant};
use tokio::sync::{mpsc, Mutex};

struct Credentials {
    token: String,
    app_id: Option<String>,
    user: String,
}
pub struct KadoProvider {
    config: ProviderConfig,
    client: reqwest::Client,
    // One authorization/quota consumption per top-level run, not per tool turn.
    credentials: Mutex<Option<Credentials>>,
}

fn model_for_profile(profile: &str) -> String {
    let key = match profile {
        "hydrogen" => "KADO_MODEL_FAST",
        "carbon" => "KADO_MODEL_PRO",
        "argon" => "KADO_MODEL_ARGON",
        _ => "KADO_MODEL_STANDARD",
    };
    if ["hydrogen", "neon", "argon", "carbon"].contains(&profile) {
        non_empty_env(key)
            .or_else(|| non_empty_env("KADO_MODEL"))
            .unwrap_or_else(|| "kado".into())
    } else if profile.trim().is_empty() {
        non_empty_env("KADO_MODEL").unwrap_or_else(|| "kado".into())
    } else {
        profile.into()
    }
}

impl KadoProvider {
    pub fn new(config: ProviderConfig) -> Self {
        Self {
            config,
            client: reqwest::Client::builder()
                .timeout(Duration::from_secs(120))
                .build()
                .unwrap_or_default(),
            credentials: Mutex::new(None),
        }
    }
    fn finish_and_sync(
        creds: &Credentials,
        reservation: crate::usage::Reservation,
        usage: Option<&TokenUsage>,
    ) -> Result<(), String> {
        reservation.finish(usage)?;
        if creds.user.starts_with("usr_") {
            tokio::spawn(async {
                let _ = crate::firebase_auth::report_token_usage_on_percent_step(None).await;
            });
        }
        Ok(())
    }

    async fn authorize(&self) -> Result<Credentials, String> {
        if let Some(cfg) = crate::firebase_auth::load_firebase_config(None) {
            if cfg.kado_app_id.is_none() {
                return Err("Research account access is not configured. Contact your administrator.".into());
            }
        }
        if let Some(grant) = crate::firebase_auth::authorize_and_consume_request(None).await? {
            let app_id = grant
                .kado_app_id
                .ok_or("Research account access is not configured. Contact your administrator.")?;
            return Ok(Credentials {
                token: grant.id_token,
                app_id: Some(app_id),
                user: format!("usr_{}", grant.uid),
            });
        }
        let token = non_empty_env("KADO_API_KEY").unwrap_or_default();
        if token.is_empty() {
            return Err("AI access is not configured. Contact your administrator.".into());
        }
        Ok(Credentials {
            token,
            app_id: None,
            user: non_empty_env("KADO_USER_ID").unwrap_or_else(|| "ride-local".into()),
        })
    }
}

#[async_trait]
impl LlmProvider for KadoProvider {
    async fn stream_chat(
        &self,
        messages: &[ChatMessage],
        tools: &[ToolDefinition],
        delta_tx: mpsc::UnboundedSender<LlmStreamDelta>,
    ) -> Result<TurnResult, String> {
        let base =
            non_empty_env("KADO_BASE_URL").unwrap_or_else(|| "https://api.kado.so/v1".into());
        // Account ID tokens must only be sent to the trusted gateway.
        if base.trim_end_matches('/') != "https://api.kado.so/v1" {
            return Err("The AI service endpoint is not configured correctly.".into());
        }
        let max_output = self.config.max_tokens.unwrap_or(8192).clamp(4096, 16384);
        let estimate = (serde_json::to_vec(messages).map_or(0, |v| v.len()) as u64 + serde_json::to_vec(tools).map_or(0, |v| v.len()) as u64).div_ceil(3) + max_output as u64;
        crate::usage::preflight(estimate)?;
        let mut guard = self.credentials.lock().await;
        if guard.is_none() {
            *guard = Some(self.authorize().await?);
        }
        let creds = guard.as_ref().unwrap();
        static LAST_CALL: std::sync::OnceLock<Mutex<Option<Instant>>> = std::sync::OnceLock::new();
        {
            let mut last = LAST_CALL.get_or_init(|| Mutex::new(None)).lock().await;
            if let Some(prev) = *last {
                tokio::time::sleep(Duration::from_millis(1100).saturating_sub(prev.elapsed()))
                    .await;
            }
            *last = Some(Instant::now());
        }
        let mut body = json!({"model": model_for_profile(&self.config.model), "messages": messages, "temperature": self.config.temperature.unwrap_or(0.2), "max_tokens": max_output});
        if !tools.is_empty() {
            body["tools"] = json!(tools);
            body["tool_choice"] = json!("auto");
        }
        if creds.app_id.is_none() {
            body["safety_identifier"] = json!(creds.user);
        }
        if body.to_string().len() > 1_900_000 {
            return Err(
                "The AI request is too large. Start a new chat or attach smaller excerpts.".into(),
            );
        }
        let mut request = self
            .client
            .post(format!("{}/chat/completions", base.trim_end_matches('/')))
            .bearer_auth(&creds.token)
            .header("x-kado-web-search", "off")
            .json(&body);
        if let Some(app_id) = &creds.app_id {
            request = request.header("X-Kado-App-Id", app_id);
        }
        let estimated = (body.to_string().len() as u64).div_ceil(3) + max_output as u64;
        let reservation = crate::usage::reserve(&creds.user, estimated)?;
        let response = match request.send().await {
            Ok(response) => response,
            Err(_) => { Self::finish_and_sync(&creds, reservation, None)?; return Err("Unable to contact the AI service. Request outcome is uncertain; no automatic retry was sent.".into()); }
        };
        let status = response.status();
        if status.as_u16() == 429 {
            reservation.rejected();
            return Err("AI request rate or daily limit reached. Wait for the allowance to reset before retrying.".into());
        }
        if !status.is_success() {
            if matches!(status.as_u16(), 502 | 503 | 504) {
                // Upstream work may have consumed tokens even without a response.
                Self::finish_and_sync(&creds, reservation, None)?;
                let _ = delta_tx.send(LlmStreamDelta::Usage(None));
                return Err("TEMPORARY_SERVICE: the AI service is temporarily unavailable".into());
            }
            reservation.rejected();
            let raw = response.text().await.unwrap_or_default().to_lowercase();
            if status.as_u16() == 413 || (status.as_u16() == 400 && (raw.contains("context_length") || raw.contains("context window") || raw.contains("maximum context"))) {
                return Err("CONTEXT_LIMIT: reduce the conversation before continuing".into());
            }
            return Err(match status.as_u16() {
                401 | 403 => "Your session could not be authorised. Please sign in again.".into(),
                _ => format!("The AI service could not complete this request (HTTP {}). Your completed work is retained.", status.as_u16()),
            });
        }
        let value: Value = match response.json().await {
            Ok(value) => value,
            Err(_) => { Self::finish_and_sync(&creds, reservation, None)?; return Err("Invalid AI service response; no automatic retry was sent.".into()); }
        };
        let usage = TokenUsage::from_openai(&value);
        Self::finish_and_sync(&creds, reservation, usage.as_ref())?;
        let _ = delta_tx.send(LlmStreamDelta::Usage(usage));
        let turn = parse_turn(&value)?;
        let content = &turn.content;
        if !content.is_empty() {
            let _ = delta_tx.send(LlmStreamDelta::Text(content.clone()));
        }
        Ok(turn)
    }
}

fn parse_turn(value: &Value) -> Result<TurnResult, String> {
    let finish_reason = value.pointer("/choices/0/finish_reason").and_then(Value::as_str).map(str::to_string);
    let (content, tool_calls) = if finish_reason.as_deref() == Some("length") {
        (value.pointer("/choices/0/message/content").and_then(Value::as_str).unwrap_or("").into(), vec![])
    } else { parse_response(value)? };
    Ok(TurnResult { finish_reason, content, reasoning: String::new(), tool_calls })
}

fn parse_response(value: &Value) -> Result<(String, Vec<ToolCallItem>), String> {
    let msg = value
        .pointer("/choices/0/message")
        .ok_or("The AI service returned no assistant message.")?;
    let content = msg["content"].as_str().unwrap_or("").to_string();
    let tool_calls = match msg.get("tool_calls") {
        Some(v) if !v.is_null() => serde_json::from_value(v.clone())
            .map_err(|_| "The AI service returned invalid tool calls.".to_string())?,
        _ => vec![],
    };
    Ok((content, tool_calls))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn tool_only_response_preserves_call_and_arguments() {
        let response = json!({"choices":[{"message":{"content":null,"tool_calls":[{"id":"call-1","type":"function","function":{"name":"read_file","arguments":"{\"path\":\"README.md\"}"}}]}}]});
        let (text, calls) = parse_response(&response).unwrap();
        assert!(text.is_empty());
        assert_eq!(calls[0].id, "call-1");
        assert_eq!(calls[0].function.name, "read_file");
        assert_eq!(calls[0].function.arguments, "{\"path\":\"README.md\"}");
    }
    #[test]
    fn malformed_response_does_not_become_success() {
        assert!(parse_response(&json!({"error":"private upstream details"})).is_err());
        assert!(parse_response(&json!({"choices":[{"message":{"tool_calls":[{}]}}]})).is_err());
    }
    #[test]
    fn truncated_tool_arguments_are_never_executed() {
        let turn = parse_turn(&json!({"choices":[{"finish_reason":"length","message":{"content":"Working", "tool_calls":[{"malformed":"incomplete"}]}}]})).unwrap();
        assert_eq!(turn.finish_reason.as_deref(), Some("length"));
        assert!(turn.tool_calls.is_empty());
    }
    #[test]
    fn explicit_model_is_preserved() {
        assert_eq!(model_for_profile("operator-model"), "operator-model");
    }
}
