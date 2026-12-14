export interface FileEntry {
  name: string;
  path: string;
  isDir: boolean;
  isSymlink: boolean;
  size: number;
  modifiedMs: number;
}

export interface FileReadResult {
  content: string;
  size: number;
  modifiedMs: number;
}

export interface QuickFileItem {
  name: string;
  path: string;
  relativePath: string;
}

export interface FsChangedEvent {
  workspacePath: string;
  paths: string[];
}

export interface SearchQuery {
  rootPath: string;
  pattern: string;
  isRegex: boolean;
  caseSensitive: boolFlag;
  wholeWord: boolFlag;
  includeGlob?: string;
  excludeGlob?: string;
  maxResults?: number;
}

type boolFlag = boolean;

export interface SearchLineMatch {
  lineNumber: number;
  lineText: string;
  matchStart: number;
  matchEnd: number;
}

export interface SearchFileResult {
  path: string;
  relativePath: string;
  matches: SearchLineMatch[];
}

export interface SearchResponse {
  files: SearchFileResult[];
  totalMatches: number;
  truncated: boolean;
}

export type TabKind = "file" | "diff" | "pdf" | "welcome" | "free-setup" | "admin-panel" | "pdf-building";

export interface EditorTab {
  id: string;
  kind: TabKind;
  title: string;
  path?: string;
  language: string;
  content: string;
  savedContent: string;
  isDirty: boolean;
  isPinned?: boolean;
  // For diff tabs
  originalContent?: string;
  originalTitle?: string;
  // Jump target when opened from Search / Quick Open
  revealLine?: number;
  revealColumn?: number;
}

export interface EditorGroup {
  id: string;
  tabs: EditorTab[];
  activeTabId: string | null;
}

export type SplitDirection = "horizontal" | "vertical";

export type SidebarView = "explorer" | "search" | "git" | "research" | null;

export type BottomTab = "terminal" | "problems" | "output";

import type { ThemeId } from "../lib/themes";

export interface ResearchToolsStatus {
  python: boolean;
  ocr: boolean;
  ocrEngine: string;
  semantic: boolean;
  typst: boolean;
}

export interface GitChangeEntry {
  status: string;
  path: string;
}

export interface GitStatusView {
  isRepo: boolean;
  branch: string | null;
  entries: GitChangeEntry[];
}

export interface CommandOutputView {
  exitCode: number;
  stdout: string;
  stderr: string;
}

export interface ResearchGraphHubNode {
  id: string;
  kind: string;
  label: string;
  sourceFile: string;
  degree: number;
  community: number;
}

export interface ResearchGraphCommunity {
  id: number;
  label: string;
  nodeCount: number;
}

export interface ResearchGraphSummary {
  totalFiles: number;
  papers: number;
  scripts: number;
  datasets: number;
  manuscripts: number;
  figures: number;
  methods: number;
  citations: number;
  totalNodes: number;
  totalEdges: number;
  communities: ResearchGraphCommunity[];
  topHubs: ResearchGraphHubNode[];
  unlinkedArtifacts: string[];
  updatedAtMs: number;
}

export interface ResearchGraphQueryResult {
  query: string;
  summary: ResearchGraphSummary;
  matches: Array<{
    id: string;
    kind: string;
    label: string;
    sourceFile: string;
    location: string;
    community: number;
    degree: number;
    summary: string;
  }>;
  connections: Array<{
    from: string;
    fromKind: string;
    fromFile: string;
    relation: string;
    confidence: string;
    to: string;
    toKind: string;
    toFile: string;
    evidence: string;
  }>;
}

export interface IdeSettings {
  theme: ThemeId;
  fontSize: number;
  tabSize: number;
  wordWrap: "off" | "on";
  minimap: boolean;
  showHiddenFiles: boolean;
  showTypstSources?: boolean;
  aiDetectionOff?: boolean;
  graphIndexing?: boolean;
  autoSave: boolean;
}

export interface CommandItem {
  id: string;
  label: string;
  category: string;
  shortcut?: string;
  run: () => void | Promise<void>;
}

export type ProviderKind =
  | "kado"
  | "offline-ibm"
  | "free-pool"
  | "openrouter-free"
  | "gemini"
  | "groq"
  | "mistral"
  | "sambanova"
  | "huggingface"
  | "cohere"
  | "nvidia"
  | "cloudflare"
  | "zai"
  | "pollinations"
  | "llm7"
  | "clarifai"
  | "dashscope"
  | "siliconflow"
  | "featherless"
  | "novita"
  | "upstage"
  | "bedrock"
  | "xai"
  | "openai-compat"
  | "mock";

export interface ProviderConfig {
  providerKind: ProviderKind;
  baseUrl: string;
  apiKey: string;
  model: string;
  temperature?: number;
  maxTokens?: number;
  awsRegion?: string;
  awsSecretKey?: string;
  awsSessionToken?: string;
  freeKeys?: Record<string, string>;
}

export interface EnvProviderDefaults {
  defaultProvider: string | null;
  defaultModel: string | null;
  hasKadoKey: boolean;
  hasXaiKey: boolean;
  hasGroqKey: boolean;
  hasOpenrouterKey: boolean;
  hasGeminiKey: boolean;
  hasNvidiaKey: boolean;
  hasMistralKey: boolean;
  hasSambanovaKey: boolean;
  hasHfKey: boolean;
  hasCohereKey: boolean;
  hasCloudflareKey: boolean;
  hasZaiKey: boolean;
  hasPollinationsKey: boolean;
  hasLlm7Key: boolean;
  hasClarifaiKey: boolean;
  hasDashscopeKey: boolean;
  hasSiliconflowKey: boolean;
  hasFeatherlessKey: boolean;
  hasNovitaKey: boolean;
  hasUpstageKey: boolean;
  hasBedrockCreds: boolean;
  awsRegion: string;
}

export interface OfflineDownloadProgress {
  model: string;
  status: "idle" | "downloading" | "completed" | "cancelled" | "error";
  stage: "engine" | "model" | "ready";
  message: string;
  completedBytes: number;
  totalBytes: number;
  percent: number;
  error?: string | null;
  updatedAt: number;
}

export interface OfflineLlmStatus {
  installed: boolean;
  running: boolean;
  modelReady: boolean;
  model: string;
  installedModels: string[];
  download?: OfflineDownloadProgress | null;
}

export interface OpenRouterFreeModel {
  id: string;
  name: string;
  contextLength: number;
}

export interface FileDiffRecord {
  path: string;
  relativePath: string;
  originalContent: string;
  newContent: string;
  wasNew: boolean;
}

export interface AgentToolCallLog {
  callId: string;
  name: string;
  arguments: string;
  output?: string;
  isError?: boolean;
  status: "running" | "done" | "error";
}

export interface TokenUsage { inputTokens: number; outputTokens: number; cachedInputTokens?: number; }

export interface TokenEstimate {
  minTokens: number;
  maxTokens: number;
  summary: string;
}

export interface AgentUiMessage {
  estimate?: TokenEstimate;
  usage?: TokenUsage;
  usageReportedCalls?: number;
  usageMissingCalls?: number;
  id: string;
  role: "user" | "assistant";
  content: string;
  reasoning?: string;
  activity?: string[];
  progress?: string;
  checkpoint?: string;
  runId?: string;
  workspacePath?: string | null;
  toolCalls: AgentToolCallLog[];
  isStreaming?: boolean;
  error?: string;
}

export interface ChatSessionRecord {
  id: string;
  title: string;
  workspacePath: string | null;
  updatedAt: number;
  messages: AgentUiMessage[];
}

export type AgentStreamEvent =
  | { type: "tokenEstimate"; runId: string; minTokens: number; maxTokens: number; summary: string }
  | { type: "checkpoint"; runId: string; context: string }
  | { type: "turnStarted"; runId: string }
  | { type: "progress"; runId: string; message: string }
  | { type: "tokenUsage"; runId: string; usage: TokenUsage | null }
  | { type: "textDelta"; runId: string; delta: string }
  | { type: "reasoningDelta"; runId: string; delta: string }
  | {
      type: "toolStart";
      runId: string;
      callId: string;
      name: string;
      arguments: string;
    }
  | {
      type: "toolEnd";
      runId: string;
      callId: string;
      name: string;
      output: string;
      isError: boolean;
    }
  | { type: "fileChanged"; runId: string; change: FileDiffRecord }
  | { type: "runFinished"; runId: string; cancelled: boolean }
  | { type: "runError"; runId: string; error: string };

