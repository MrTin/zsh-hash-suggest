# shellcheck shell=bash
# Shared helpers for bin/hash-suggest-* (bash). Source from scripts in bin/:
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
#   # shellcheck source=../lib/hash-suggest-cli-common.sh
#   . "$SCRIPT_DIR/../lib/hash-suggest-cli-common.sh"

hsk_state_dir() {
  printf '%s\n' "${XDG_STATE_HOME:-$HOME/.local/state}/zsh-hash-suggest"
}

# Effective model id (same defaults as hash-suggest-query).
hsk_effective_model() {
  local prov="${1:-anthropic}" raw="${2:-}"
  if [[ -n "$raw" ]]; then
    printf '%s\n' "$raw"
    return
  fi
  case "$prov" in
    anthropic) printf '%s\n' 'claude-haiku-4-5-20251001' ;;
    openai) printf '%s\n' 'gpt-4o-mini' ;;
    *) printf '%s\n' '(invalid provider)' ;;
  esac
}

# How many command lines the model returns (HASH_SUGGEST_TOTAL; default 5; only 1-10 allowed — out-of-range values become 1 or 10).
hsk_total() {
  local n="${HASH_SUGGEST_TOTAL:-5}"
  case "$n" in
    '' | *[!0-9]*) n=5 ;;
  esac
  (( 10#$n < 1 )) && n=1
  (( 10#$n > 10 )) && n=10
  printf '%s\n' "$n"
}

mask_key() {
  local k="$1"
  if [[ -z "$k" ]]; then
    echo "(not set)"
    return
  fi
  local len=${#k}
  if (( len <= 12 )); then
    echo "(set, hidden)"
    return
  fi
  echo "${k:0:10}...${k: -4}"
}

dep_line() {
  local name="$1"
  if command -v "$name" >/dev/null 2>&1; then
    printf "  %-6s ok   (%s)\n" "$name" "$(command -v "$name")"
  else
    printf "  %-6s missing\n" "$name"
  fi
}

# Single place for "what to put in .zshrc" (install + doctor).
print_env_cheat_sheet() {
  local sd
  sd=$(hsk_state_dir)
  echo ""
  echo "Environment variables"
  echo "  Required to use # suggestions:"
  echo "    HASH_SUGGEST_API_KEY      Anthropic or OpenAI secret (matches HASH_SUGGEST_PROVIDER)"
  echo ""
  echo "  Optional (sensible defaults if unset):"
  echo "    HASH_SUGGEST_PROVIDER     anthropic | openai   (default: anthropic)"
  echo "    HASH_SUGGEST_MODEL        Override model id (defaults: claude-haiku-4-5-20251001 / gpt-4o-mini)"
  echo "    HASH_SUGGEST_TOTAL       Number of command lines returned (default 5; must be 1-10, out-of-range → 1 or 10)"
  echo ""
  echo "  Optional (debug / UI):"
  echo "    HASH_SUGGEST_DEBUG=1       Trace widget, fetch, menu keys; use hash-suggest-logs"
  echo "    HASH_SUGGEST_DEBUG_TRACE=1 Noisy: bare Esc in query, every menu redraw"
  echo "    HASH_SUGGEST_DEBUG_LOG     Log path (default: $sd/debug.log)"
  echo "    HASH_SUGGEST_DEBUG_LOG_MAX_BYTES   Cap log size; 0 = never trim (default: 1048576)"
  echo "    HASH_SUGGEST_DEBUG_LOG_KEEP_LINES  Lines kept after trim (default: 400)"
  echo "    HASH_SUGGEST_NO_UI_COLOR=1  Plain # in the overlay if colors break"
  echo ""
  echo "  Example (.zshrc):"
  echo "    export HASH_SUGGEST_PROVIDER=anthropic   # or openai"
  echo "    export HASH_SUGGEST_API_KEY=\"sk-...\""
  echo "    # hash-suggest-doctor   # verify paths and key"
}
