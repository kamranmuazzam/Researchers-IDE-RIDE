#!/usr/bin/env bash
set -euo pipefail

# RIDE (Researchers IDE) Interactive Installer, Updater, Repair & Uninstaller for macOS.
#
# Usage:
#   curl -fsSL https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.sh | bash
#   curl -fsSL https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.sh | bash -s -- --repair
#   curl -fsSL https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.sh | bash -s -- --menu

MANIFEST_URL="https://kamranmuazzam.github.io/Researchers-IDE-RIDE/latest.json"
FALLBACK_DMG_URL="https://github.com/kamranmuazzam/Researchers-IDE-RIDE/releases/latest/download/RIDE_aarch64.dmg"
BUNDLE_ID="com.ride.researchers-ide"

ACTION="auto"
ASSUME_YES=0
NO_LAUNCH=0
PURGE_DATA=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --auto)       ACTION="auto"; shift ;;
    --menu)       ACTION="menu"; shift ;;
    --install)    ACTION="install"; shift ;;
    --update)     ACTION="update"; shift ;;
    --repair)     ACTION="repair"; shift ;;
    --uninstall)  ACTION="uninstall"; shift ;;
    --status)     ACTION="status"; shift ;;
    -y|--yes)     ASSUME_YES=1; shift ;;
    --no-launch)  NO_LAUNCH=1; shift ;;
    --purge-data) PURGE_DATA=1; shift ;;
    -h|--help)
      echo "Usage: install.sh [--auto|--install|--update|--repair|--uninstall|--status|--menu] [-y|--yes] [--no-launch] [--purge-data]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

C_RESET="" C_CYAN="" C_GREEN="" C_YELLOW="" C_RED="" C_BOLD="" C_DIM=""
if [[ -t 1 ]] || [[ -e /dev/tty ]]; then
  C_RESET=$'\033[0m'
  C_CYAN=$'\033[36m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_RED=$'\033[31m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
fi

info() { printf '  %s[*]%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
ok()   { printf '  %s[+]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '  %s[!]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()  { printf '  %s[x]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }

LOGO_SHOWN=0

show_ride_logo() {
  [[ "$LOGO_SHOWN" -eq 1 ]] && return 0
  LOGO_SHOWN=1
  echo ""
  printf '  %s%s\n' "$C_CYAN" "██████╗  ██╗ ██████╗  ███████╗"
  printf '  %s\n' "██╔══██╗ ██║ ██╔══██╗ ██╔════╝"
  printf '  %s\n' "██████╔╝ ██║ ██║  ██║ █████╗  "
  printf '  %s\n' "██╔══██╗ ██║ ██║  ██║ ██╔══╝  "
  printf '  %s\n' "██║  ██║ ██║ ██████╔╝ ███████╗"
  printf '  %s%s\n' "╚═╝  ╚═╝ ╚═╝ ╚═════╝  ╚══════╝" "$C_RESET"
  printf '  %sResearchers IDE  —  macOS Installer & Maintenance%s\n\n' "$C_DIM" "$C_RESET"
}

glyph_spec() {
  case "$1" in
    A) printf ' ## |#  #|####|#  #|#  #|    ' ;;
    D) printf '### |#  #|#  #|#  #|### |    ' ;;
    E) printf '####|#   |### |#   |####|    ' ;;
    G) printf ' ###|#   |# ##|#  #| ###|    ' ;;
    I) printf '###| # | # | # |###|   ' ;;
    L) printf '#  |#  |#  |#  |###|   ' ;;
    N) printf '#  #|## #|# ##|#  #|#  #|    ' ;;
    O) printf ' ## |#  #|#  #|#  #| ## |    ' ;;
    P) printf '### |#  #|### |#   |#   |    ' ;;
    R) printf '### |#  #|### |# # |#  #|    ' ;;
    S) printf ' ###|#   | ## |   #|### |    ' ;;
    T) printf '###| # | # | # | # |   ' ;;
    U) printf '#  #|#  #|#  #|#  #| ## |    ' ;;
    !) printf '#|#|#| |#| ' ;;
    *) printf '  |  |  |  |  |  ' ;;
  esac
}

show_big_text() {
  local text="$1"
  local color="${2:-$C_CYAN}"
  local r0="" r1="" r2="" r3="" r4="" r5=""
  local g0 g1 g2 g3 g4 g5 ch spec
  local i len="${#text}"
  for (( i = 0; i < len; i++ )); do
    ch="${text:i:1}"
    spec="$(glyph_spec "$ch")"
    IFS='|' read -r g0 g1 g2 g3 g4 g5 <<< "$spec"
    r0="${r0}${g0} "; r1="${r1}${g1} "
    r2="${r2}${g2} "; r3="${r3}${g3} "
    r4="${r4}${g4} "; r5="${r5}${g5} "
  done

  echo ""
  local top bot line c cols="${#r0}" a b
  for pair in "0" "2" "4"; do
    case "$pair" in
      0) top="$r0"; bot="$r1" ;;
      2) top="$r2"; bot="$r3" ;;
      4) top="$r4"; bot="$r5" ;;
    esac
    line=""
    for (( c = 0; c < cols; c++ )); do
      a="${top:c:1}"; b="${bot:c:1}"
      if [[ "$a" == "#" ]] && [[ "$b" == "#" ]]; then line="${line}█"
      elif [[ "$a" == "#" ]]; then line="${line}▀"
      elif [[ "$b" == "#" ]]; then line="${line}▄"
      else line="${line} "
      fi
    done
    printf '  %s%s%s\n' "$color" "$line" "$C_RESET"
  done
  echo ""
}

show_bar() {
  local pct="$1"
  local label="$2"
  local final="${3:-0}"
  [[ "$pct" -lt 0 ]] && pct=0
  [[ "$pct" -gt 100 ]] && pct=100
  local width=26
  local filled=$(( pct * width / 100 ))
  local empty=$(( width - filled ))
  local fill_str="" empty_str=""
  for ((i=0; i<filled; i++)); do fill_str+="█"; done
  for ((i=0; i<empty; i++)); do empty_str+="░"; done
  if [[ "$final" -eq 1 ]]; then
    printf '\r  %s[%s%s] %3d%%  %s%s\033[K\n' "$C_GREEN" "$fill_str" "$empty_str" "$pct" "$label" "$C_RESET"
  else
    printf '\r  %s[%s%s] %3d%%  %s%s\033[K' "$C_CYAN" "$fill_str" "$empty_str" "$pct" "$label" "$C_RESET"
  fi
}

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
  if pgrep -x "ride" >/dev/null 2>&1 || pgrep -x "RIDE" >/dev/null 2>&1; then
    info "Closing running RIDE instances..."
    osascript -e 'tell application "RIDE" to quit' >/dev/null 2>&1 || true
    pkill -x "ride" >/dev/null 2>&1 || true
    pkill -x "RIDE" >/dev/null 2>&1 || true
    sleep 1
    if pgrep -x "ride" >/dev/null 2>&1 || pgrep -x "RIDE" >/dev/null 2>&1; then
      pkill -9 -x "ride" >/dev/null 2>&1 || true
      pkill -9 -x "RIDE" >/dev/null 2>&1 || true
      sleep 1
    fi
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
  printf '\n'
  info "Requesting administrator permission to remove $target..."
  sudo rm -rf "$target"
}

uninstall_all_ride() {
  local purge_data="$1"
  show_bar 10 "Closing running RIDE instances..." 0
  close_ride_instances

  local removed=0
  local apps=()
  while IFS= read -r app; do
    [[ -n "$app" ]] && apps+=("$app")
  done < <(find_installed_apps)

  local total=$(( ${#apps[@]} + 1 ))
  local idx=0
  for app in "${apps[@]+"${apps[@]}"}"; do
    idx=$((idx + 1))
    show_bar $(( idx * 80 / total )) "Removing $app..." 0
    remove_app_bundle "$app"
    removed=1
  done

  show_bar 90 "Cleaning caches & saved state..." 0
  rm -rf "$HOME/Library/Caches/$BUNDLE_ID" \
         "$HOME/Library/Saved Application State/${BUNDLE_ID}.savedState" 2>/dev/null || true

  if [[ "$purge_data" -eq 1 ]]; then
    rm -rf "$HOME/.ride" "$HOME/Library/Application Support/$BUNDLE_ID" 2>/dev/null || true
  fi

  if [[ "$removed" -eq 1 ]]; then
    show_bar 100 "Existing RIDE app bundle(s) removed." 1
  else
    show_bar 100 "No existing RIDE.app installation found." 1
  fi
}

download_with_progress() {
  local url="$1"
  local dest="$2"
  local label="$3"

  local total_bytes=""
  total_bytes="$(curl -fsSIL --max-time 10 "$url" 2>/dev/null | awk 'tolower($1) == "content-length:" { v=$2 } END { gsub(/\r/, "", v); print v }' || true)"

  curl -fsSL "$url" -o "$dest" &
  local cpid=$!
  local spin_pct=8
  local t_start
  t_start="$(date +%s)"

  while kill -0 "$cpid" 2>/dev/null; do
    local cur_bytes=0
    if [[ -f "$dest" ]]; then
      cur_bytes="$(stat -f%z "$dest" 2>/dev/null || echo 0)"
    fi
    local mb_done
    mb_done="$(awk -v b="$cur_bytes" 'BEGIN { printf "%.1f", b / 1048576 }')"
    local elapsed=$(( $(date +%s) - t_start ))
    [[ "$elapsed" -lt 1 ]] && elapsed=1
    local speed
    speed="$(awk -v b="$cur_bytes" -v s="$elapsed" 'BEGIN { printf "%.1f", (b / 1048576) / s }')"

    if [[ -n "$total_bytes" ]] && [[ "$total_bytes" -gt 0 ]]; then
      local pct=$(( cur_bytes * 99 / total_bytes ))
      local mb_tot
      mb_tot="$(awk -v b="$total_bytes" 'BEGIN { printf "%.1f", b / 1048576 }')"
      show_bar "$pct" "Downloading $label  ${mb_done} / ${mb_tot} MB  (${speed} MB/s)" 0
    else
      spin_pct=$(( (spin_pct + 7) % 90 + 5 ))
      show_bar "$spin_pct" "Downloading $label  ${mb_done} MB  (${speed} MB/s)" 0
    fi
    sleep 0.15
  done

  wait "$cpid"
  local final_bytes
  final_bytes="$(stat -f%z "$dest" 2>/dev/null || echo 0)"
  local final_mb
  final_mb="$(awk -v b="$final_bytes" 'BEGIN { printf "%.1f", b / 1048576 }')"
  show_bar 100 "Downloaded $label (${final_mb} MB)" 1
}

compare_semver() {
  local a="${1#v}" b="${2#v}"
  a="${a#V}"; b="${b#V}"
  a="${a%%[-+]*}"; b="${b%%[-+]*}"
  local a1 a2 a3 b1 b2 b3
  IFS=. read -r a1 a2 a3 <<< "$a"
  IFS=. read -r b1 b2 b3 <<< "$b"
  a1="${a1:-0}"; a2="${a2:-0}"; a3="${a3:-0}"
  b1="${b1:-0}"; b2="${b2:-0}"; b3="${b3:-0}"
  [[ "$a1" =~ ^[0-9]+$ ]] && [[ "$b1" =~ ^[0-9]+$ ]] || { echo "-2"; return; }
  for pair in "$a1:$b1" "$a2:$b2" "$a3:$b3"; do
    local x="${pair%%:*}" y="${pair##*:}"
    if (( x < y )); then echo "-1"; return; fi
    if (( x > y )); then echo "1"; return; fi
  done
  echo "0"
}

auto_install_or_update() {
  local launch_after="$1"
  show_ride_logo
  show_bar 15 "Checking installed version & latest release..." 0

  local mf_ver="" mf_url="" mf_sha=""
  local lines=()
  while IFS= read -r line; do
    lines+=("$line")
  done < <(fetch_manifest_fields)
  mf_ver="${lines[0]:-}"
  mf_url="${lines[1]:-$FALLBACK_DMG_URL}"
  mf_sha="${lines[2]:-}"

  local installed_app="" installed_ver=""
  while IFS= read -r app; do
    [[ -n "$app" ]] || continue
    installed_app="$app"
    installed_ver="$(app_version "$app")"
    break
  done < <(find_installed_apps)

  local done_word="INSTALLED!"
  if [[ -n "$installed_app" ]] && [[ -n "$mf_ver" ]] && [[ -n "$installed_ver" ]] && [[ "$installed_ver" != "unknown" ]]; then
    local cmp
    cmp="$(compare_semver "$installed_ver" "$mf_ver")"
    if [[ "$cmp" -ge 0 ]]; then
      show_bar 100 "RIDE v${installed_ver} is already installed and up to date." 1
      show_big_text "UP TO DATE!" "$C_GREEN"
      info "Version  : v${installed_ver}"
      info "Location : $installed_app"
      if pgrep -x "ride" >/dev/null 2>&1 || pgrep -x "RIDE" >/dev/null 2>&1; then
        info "RIDE is already running."
      elif [[ "$launch_after" -eq 1 ]]; then
        info "Launching RIDE..."
        open "$installed_app"
      fi
      printf '  %s(Optional: pass -- --repair or -- --menu for repair/uninstall/menu.)%s\n\n' "$C_DIM" "$C_RESET"
      return 0
    fi
    show_bar 100 "Updating RIDE (${installed_ver} -> ${mf_ver})..." 1
    show_big_text "UPDATING" "$C_CYAN"
    done_word="UPDATED!"
  else
    show_bar 100 "Installing RIDE ${mf_ver:-latest}..." 1
    show_big_text "INSTALLING" "$C_CYAN"
  fi

  install_latest_ride "$launch_after" "$mf_ver" "$mf_url" "$mf_sha" "$done_word"
}

install_latest_ride() {
  local launch_after="$1"
  local mf_ver="${2:-}" mf_url="${3:-}" mf_sha="${4:-}" done_word="${5:-INSTALLED!}"
  if [[ -z "$mf_url" ]]; then
    show_bar 10 "Checking latest release..." 0
    local lines=()
    while IFS= read -r line; do
      lines+=("$line")
    done < <(fetch_manifest_fields)
    mf_ver="${lines[0]:-}"
    mf_url="${lines[1]:-$FALLBACK_DMG_URL}"
    mf_sha="${lines[2]:-}"
    show_bar 100 "Target release: RIDE ${mf_ver:-latest}" 1
  fi

  local label="RIDE ${mf_ver:-latest}"

  local tmp_dir
  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/ride-install.XXXXXX")"
  local dmg_path="$tmp_dir/RIDE.dmg"
  local mnt_dir="$tmp_dir/mnt"
  mkdir -p "$mnt_dir"
  ACTIVE_TMP_DIR="$tmp_dir"
  ACTIVE_MNT_DIR="$mnt_dir"

  download_with_progress "$mf_url" "$dmg_path" "$label"

  if [[ -n "$mf_sha" ]]; then
    show_bar 50 "Verifying DMG SHA-256 checksum..." 0
    local actual_sha
    actual_sha="$(shasum -a 256 "$dmg_path" | awk '{print $1}')"
    if [[ "$actual_sha" != "$mf_sha" ]]; then
      printf '\n'
      err "SHA-256 verification failed (expected $mf_sha, got $actual_sha)."
      return 1
    fi
    show_bar 100 "SHA-256 verified (${actual_sha:0:12}...)" 1
  fi

  show_bar 20 "Mounting DMG..." 0
  hdiutil attach "$dmg_path" -nobrowse -readonly -mountpoint "$mnt_dir" -quiet

  local src_app="$mnt_dir/RIDE.app"
  if [[ ! -d "$src_app" ]]; then
    printf '\n'
    err "RIDE.app not found inside downloaded DMG."
    return 1
  fi

  show_bar 40 "Closing any running RIDE instances..." 0
  close_ride_instances

  local dest_dir="/Applications"
  if [[ ! -w "$dest_dir" ]] && ! sudo -n true 2>/dev/null; then
    if [[ "$ACTION" == "menu" ]]; then
      printf '\n'
      if ! confirm_choice "Install into /Applications (requires sudo)?" 1; then
        dest_dir="$HOME/Applications"
        mkdir -p "$dest_dir"
      fi
    else
      dest_dir="$HOME/Applications"
      mkdir -p "$dest_dir"
    fi
  fi

  local dest_app="$dest_dir/RIDE.app"
  local staged_app="$dest_dir/RIDE.app.installing"

  show_bar 65 "Copying RIDE.app into $dest_dir..." 0
  if [[ -w "$dest_dir" ]]; then
    rm -rf "$staged_app"
    ditto "$src_app" "$staged_app"
    show_bar 88 "Clearing Gatekeeper attributes..." 0
    xattr -cr "$staged_app" >/dev/null 2>&1 || true
    rm -rf "$dest_app"
    mv "$staged_app" "$dest_app"
  else
    sudo rm -rf "$staged_app"
    sudo ditto "$src_app" "$staged_app"
    show_bar 88 "Clearing Gatekeeper attributes..." 0
    sudo xattr -cr "$staged_app" >/dev/null 2>&1 || true
    sudo rm -rf "$dest_app"
    sudo mv "$staged_app" "$dest_app"
  fi

  hdiutil detach "$mnt_dir" -quiet >/dev/null 2>&1 || true
  rm -rf "$tmp_dir" 2>/dev/null || true
  ACTIVE_MNT_DIR=""
  ACTIVE_TMP_DIR=""
  local installed_ver
  installed_ver="$(app_version "$dest_app")"
  show_bar 100 "RIDE $installed_ver installed at $dest_app" 1
  show_big_text "$done_word" "$C_GREEN"

  if [[ "$launch_after" -eq 1 ]]; then
    info "Launching RIDE..."
    open "$dest_app"
  fi
}

show_status() {
  echo ""
  printf '  %s=== RIDE Status & Diagnostics (macOS %s) ===%s\n' "$C_BOLD" "$(uname -m)" "$C_RESET"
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
  local interactive="${2:-0}"
  local launch=1
  [[ "$NO_LAUNCH" -eq 1 ]] && launch=0
  show_ride_logo
  case "$chosen" in
    auto)
      auto_install_or_update "$launch"
      ;;
    install)
      show_big_text "INSTALLING" "$C_CYAN"
      install_latest_ride "$launch" "" "" "" "INSTALLED!"
      ;;
    update)
      show_big_text "UPDATING" "$C_CYAN"
      install_latest_ride "$launch" "" "" "" "UPDATED!"
      ;;
    repair)
      local wipe="$PURGE_DATA"
      if [[ "$interactive" -eq 1 ]] && [[ "$wipe" -eq 0 ]] && [[ "$ASSUME_YES" -eq 0 ]]; then
        confirm_choice "Also reset local ~/.ride cache and saved session?" 0 && wipe=1 || wipe=0
      fi
      show_big_text "REPAIRING" "$C_YELLOW"
      uninstall_all_ride "$wipe"
      install_latest_ride "$launch" "" "" "" "REPAIRED!"
      ;;
    uninstall)
      local wipe="$PURGE_DATA"
      if [[ "$interactive" -eq 1 ]] && [[ "$wipe" -eq 0 ]] && [[ "$ASSUME_YES" -eq 0 ]]; then
        confirm_choice "Also remove local ~/.ride cache and saved session?" 0 && wipe=1 || wipe=0
      fi
      show_big_text "UNINSTALLING" "$C_YELLOW"
      uninstall_all_ride "$wipe"
      show_big_text "UNINSTALLED!" "$C_GREEN"
      ;;
    status)
      show_status
      ;;
  esac
}

wait_before_exit() {
  local seconds="${1:-10}"
  local failed="${2:-0}"
  local has_tty=0
  if { : </dev/tty; } 2>/dev/null; then
    has_tty=1
  fi
  if [[ ! -t 1 ]] && [[ "$has_tty" -eq 0 ]]; then
    return 0
  fi

  local label="Finished."
  local color="$C_DIM"
  if [[ "$failed" -ne 0 ]]; then
    label="Setup encountered an error."
    color="$C_YELLOW"
  fi

  local s
  for (( s = seconds; s >= 1; s-- )); do
    printf '\r  %s%s Closing in %2ds (press any key to close now)...   %s\033[K' \
      "$color" "$label" "$s" "$C_RESET"
    if [[ "$has_tty" -eq 1 ]]; then
      if IFS= read -r -s -n 1 -t 1 _ </dev/tty 2>/dev/null; then
        break
      fi
    else
      sleep 1
    fi
  done
  printf '\r  %s%s%s\033[K\n\n' "$color" "$label" "$C_RESET"
}

ACTIVE_TMP_DIR=""
ACTIVE_MNT_DIR=""
SCRIPT_FAILED=0
SHOULD_PAUSE=1

cleanup_resources() {
  if [[ -n "$ACTIVE_MNT_DIR" ]]; then
    hdiutil detach "$ACTIVE_MNT_DIR" -quiet >/dev/null 2>&1 || true
  fi
  if [[ -n "$ACTIVE_TMP_DIR" ]]; then
    rm -rf "$ACTIVE_TMP_DIR" 2>/dev/null || true
  fi
}

on_err() {
  local line="${1:-?}"
  SCRIPT_FAILED=1
  show_big_text "ERROR" "$C_RED" >&2
  err "Installer stopped unexpectedly (line $line)."
}

on_exit() {
  local rc=$?
  cleanup_resources
  if [[ "$rc" -ne 0 ]] && [[ "$SCRIPT_FAILED" -eq 0 ]]; then
    SCRIPT_FAILED=1
  fi
  if [[ "$SHOULD_PAUSE" -eq 1 ]]; then
    wait_before_exit 10 "$SCRIPT_FAILED" || true
  fi
}

trap 'on_err $LINENO' ERR
trap on_exit EXIT

if [[ "$ACTION" != "menu" ]]; then
  run_action "$ACTION" 0
  exit 0
fi

show_ride_logo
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
    1) run_action "install" 1; break ;;
    2) run_action "repair" 1; break ;;
    3) run_action "uninstall" 1; break ;;
    4) show_status ;;
    5) SHOULD_PAUSE=0; exit 0 ;;
    *) warn "Please enter 1, 2, 3, 4, or 5." ;;
  esac
done
