#!/usr/bin/env bash
set -euo pipefail

# RIDE (Researchers IDE) Interactive Installer, Updater, Repair & Uninstaller for macOS.
#
# Usage:
#   curl -fsSL https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.sh | bash
#   curl -fsSL https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.sh | bash -s -- --repair

MANIFEST_URL="https://kamranmuazzam.github.io/Researchers-IDE-RIDE/latest.json"
FALLBACK_DMG_URL="https://github.com/kamranmuazzam/Researchers-IDE-RIDE/releases/latest/download/RIDE_aarch64.dmg"
BUNDLE_ID="com.ride.researchers-ide"

ACTION="menu"
ASSUME_YES=0
NO_LAUNCH=0
PURGE_DATA=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install)   ACTION="install"; shift ;;
    --update)    ACTION="update"; shift ;;
    --repair)    ACTION="repair"; shift ;;
    --uninstall) ACTION="uninstall"; shift ;;
    --status)    ACTION="status"; shift ;;
    -y|--yes)    ASSUME_YES=1; shift ;;
    --no-launch) NO_LAUNCH=1; shift ;;
    --purge-data) PURGE_DATA=1; shift ;;
    -h|--help)
      echo "Usage: install.sh [--install|--update|--repair|--uninstall|--status] [-y|--yes] [--no-launch] [--purge-data]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

info() { printf '  [*] %s\n' "$*"; }
ok()   { printf '  [+] %s\n' "$*"; }
warn() { printf '  [!] %s\n' "$*" >&2; }
err()  { printf '  [x] %s\n' "$*" >&2; }

prompt_tty() {
  local message="$1"
  local reply=""
  if [[ -r /dev/tty ]]; then
    printf '%s' "$message" > /dev/tty
    IFS= read -r reply < /dev/tty || true
  elif [[ -t 0 ]]; then
    printf '%s' "$message"
    IFS= read -r reply || true
  fi
  printf '%s' "$reply"
}

confirm_choice() {
  local message="$1"
  local default_yes="${2:-0}"
  if [[ "$ASSUME_YES" -eq 1 ]]; then
    return 0
  fi
  local suffix="[y/N]"
  [[ "$default_yes" -eq 1 ]] && suffix="[Y/n]"
  local ans
  ans="$(prompt_tty "  $message $suffix: ")"
  ans="$(printf '%s' "$ans" | tr '[:upper:]' '[:lower:]' | xargs)"
  if [[ -z "$ans" ]]; then
    [[ "$default_yes" -eq 1 ]] && return 0 || return 1
  fi
  [[ "$ans" == y* ]]
}

fetch_manifest_fields() {
  local raw
  raw="$(curl -fsSL --max-time 12 "$MANIFEST_URL" 2>/dev/null || true)"
  [[ -n "$raw" ]] || return 0
  /usr/bin/osascript -l JavaScript -e '
    function run(argv) {
      try {
        var d = JSON.parse(argv[0]);
        var p = (d.platforms && d.platforms.macosAarch64) ? d.platforms.macosAarch64 : {};
        return [d.version || "", p.url || "", p.sha256 || ""].join("\n");
      } catch (e) {
        return "";
      }
    }
  ' "$raw" 2>/dev/null || true
}

find_installed_apps() {
  local candidates=(
    "/Applications/RIDE.app"
    "$HOME/Applications/RIDE.app"
  )
  for app in "${candidates[@]}"; do
    if [[ -d "$app" ]]; then
      printf '%s\n' "$app"
    fi
  done
}

app_version() {
  local app="$1"
  defaults read "$app/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "unknown"
}

close_ride_instances() {
  info "Closing all running RIDE instances..."
  osascript -e 'tell application "RIDE" to quit' >/dev/null 2>&1 || true
  pkill -x "ride" >/dev/null 2>&1 || true
  pkill -x "RIDE" >/dev/null 2>&1 || true
  sleep 1
  if pgrep -x "ride" >/dev/null 2>&1 || pgrep -x "RIDE" >/dev/null 2>&1; then
    pkill -9 -x "ride" >/dev/null 2>&1 || true
    pkill -9 -x "RIDE" >/dev/null 2>&1 || true
    sleep 1
  fi
}

remove_app_bundle() {
  local target="$1"
  if [[ ! -e "$target" ]]; then
    return 0
  fi
  if rm -rf "$target" 2>/dev/null; then
    return 0
  fi
  info "Requesting administrator permission to remove $target..."
  sudo rm -rf "$target"
}

uninstall_all_ride() {
  local purge_data="$1"
  close_ride_instances

  local removed=0
  while IFS= read -r app; do
    [[ -n "$app" ]] || continue
    info "Removing $app..."
    remove_app_bundle "$app"
    removed=1
  done < <(find_installed_apps)

  rm -rf "$HOME/Library/Caches/$BUNDLE_ID" \
         "$HOME/Library/Saved Application State/${BUNDLE_ID}.savedState" 2>/dev/null || true

  if [[ "$purge_data" -eq 1 ]]; then
    info "Removing local RIDE data (~/.ride and Application Support)..."
    rm -rf "$HOME/.ride" "$HOME/Library/Application Support/$BUNDLE_ID" 2>/dev/null || true
  fi

  if [[ "$removed" -eq 1 ]]; then
    ok "Existing RIDE app bundle(s) removed."
  else
    info "No existing RIDE.app installation found."
  fi
}

install_latest_ride() {
  local launch_after="$1"
  local mf_ver="" mf_url="" mf_sha=""
  local lines=()
  while IFS= read -r line; do
    lines+=("$line")
  done < <(fetch_manifest_fields)
  mf_ver="${lines[0]:-}"
  mf_url="${lines[1]:-$FALLBACK_DMG_URL}"
  mf_sha="${lines[2]:-}"

  local label="${mf_ver:-latest}"
  local tmp_dir
  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/ride-install.XXXXXX")"
  local dmg_path="$tmp_dir/RIDE.dmg"
  local mnt_dir="$tmp_dir/mnt"
  mkdir -p "$mnt_dir"

  cleanup_tmp() {
    hdiutil detach "$mnt_dir" -quiet >/dev/null 2>&1 || true
    rm -rf "$tmp_dir"
  }
  trap cleanup_tmp RETURN

  info "Downloading RIDE ($label)..."
  curl -fL --progress-bar "$mf_url" -o "$dmg_path"

  if [[ -n "$mf_sha" ]]; then
    local actual_sha
    actual_sha="$(shasum -a 256 "$dmg_path" | awk '{print $1}')"
    if [[ "$actual_sha" != "$mf_sha" ]]; then
      err "SHA-256 verification failed (expected $mf_sha, got $actual_sha)."
      return 1
    fi
    ok "Verified DMG SHA-256 (${actual_sha:0:12}...)."
  fi

  info "Mounting DMG..."
  hdiutil attach "$dmg_path" -nobrowse -readonly -mountpoint "$mnt_dir" -quiet

  local src_app="$mnt_dir/RIDE.app"
  if [[ ! -d "$src_app" ]]; then
    err "RIDE.app not found inside downloaded DMG."
    return 1
  fi

  close_ride_instances

  local dest_dir="/Applications"
  if [[ ! -w "$dest_dir" ]] && ! sudo -n true 2>/dev/null; then
    if ! confirm_choice "Install into /Applications (requires sudo)?" 1; then
      dest_dir="$HOME/Applications"
      mkdir -p "$dest_dir"
    fi
  fi

  local dest_app="$dest_dir/RIDE.app"
  local staged_app="$dest_dir/RIDE.app.installing"

  if [[ -w "$dest_dir" ]]; then
    rm -rf "$staged_app"
    ditto "$src_app" "$staged_app"
    xattr -cr "$staged_app" >/dev/null 2>&1 || true
    rm -rf "$dest_app"
    mv "$staged_app" "$dest_app"
  else
    sudo rm -rf "$staged_app"
    sudo ditto "$src_app" "$staged_app"
    sudo xattr -cr "$staged_app" >/dev/null 2>&1 || true
    sudo rm -rf "$dest_app"
    sudo mv "$staged_app" "$dest_app"
  fi

  hdiutil detach "$mnt_dir" -quiet >/dev/null 2>&1 || true
  local installed_ver
  installed_ver="$(app_version "$dest_app")"
  ok "RIDE $installed_ver installed at $dest_app."

  if [[ "$launch_after" -eq 1 ]]; then
    info "Launching RIDE..."
    open "$dest_app"
  fi
}

show_status() {
  echo ""
  echo "=== RIDE Status & Diagnostics (macOS $(uname -m)) ==="
  local pids
  pids="$(pgrep -x 'ride' 2>/dev/null | tr '\n' ' ' || true)"
  echo "  Running PIDs : ${pids:-None}"
  local found=0
  while IFS= read -r app; do
    [[ -n "$app" ]] || continue
    echo "  Installed    : $(app_version "$app") ($app)"
    found=1
  done < <(find_installed_apps)
  [[ "$found" -eq 0 ]] && echo "  Installed    : Not found"

  local mf_ver
  mf_ver="$(fetch_manifest_fields | sed -n '1p')"
  echo "  Latest online: ${mf_ver:-Unavailable}"
  echo ""
}

run_action() {
  local chosen="$1"
  local launch=1
  [[ "$NO_LAUNCH" -eq 1 ]] && launch=0
  case "$chosen" in
    install|update)
      install_latest_ride "$launch"
      ;;
    repair)
      local wipe="$PURGE_DATA"
      if [[ "$wipe" -eq 0 ]] && [[ "$ASSUME_YES" -eq 0 ]]; then
        confirm_choice "Also reset local ~/.ride cache and saved session?" 0 && wipe=1 || wipe=0
      fi
      uninstall_all_ride "$wipe"
      install_latest_ride "$launch"
      ;;
    uninstall)
      local wipe="$PURGE_DATA"
      if [[ "$wipe" -eq 0 ]] && [[ "$ASSUME_YES" -eq 0 ]]; then
        confirm_choice "Also remove local ~/.ride cache and saved session?" 0 && wipe=1 || wipe=0
      fi
      uninstall_all_ride "$wipe"
      ;;
    status)
      show_status
      ;;
  esac
}

if [[ "$ACTION" != "menu" ]]; then
  run_action "$ACTION"
  exit 0
fi

echo ""
echo "  RIDE (Researchers IDE) — macOS Setup & Maintenance"
echo "  --------------------------------------------------"
show_status

while true; do
  echo "  Choose an action:"
  echo "    [1] Install / Update to latest RIDE"
  echo "    [2] Repair (close, clean uninstall all copies, fresh reinstall)"
  echo "    [3] Uninstall completely"
  echo "    [4] Refresh status"
  echo "    [5] Exit"
  pick="$(prompt_tty "  Enter choice (1-5): ")"
  pick="$(printf '%s' "$pick" | xargs)"
  case "$pick" in
    1) run_action "install"; break ;;
    2) run_action "repair"; break ;;
    3) run_action "uninstall"; break ;;
    4) show_status ;;
    5) exit 0 ;;
    *) warn "Please enter 1, 2, 3, 4, or 5." ;;
  esac
done
