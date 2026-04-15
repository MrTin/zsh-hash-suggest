# Debug logging and first-time setup stamp (see HASH_SUGGEST_DEBUG, HASH_SUGGEST_DEBUG_LOG).
#
# Optional log size guard (developer trace, not an audit log):
#   HASH_SUGGEST_DEBUG_LOG_MAX_BYTES  (default 1048576 = 1 MiB)
#   HASH_SUGGEST_DEBUG_LOG_KEEP_LINES (default 400)
# When the file exceeds the byte cap, it is replaced with the last KEEP_LINES lines (via tail).

# Before append: if log is over byte cap, keep only the last N lines (single file, no logrotate).
_ai_cmd_debug_log_trim_if_needed() {
  local log="$1" max_bytes keep tmp ts sz
  if [[ "${HASH_SUGGEST_DEBUG_LOG_MAX_BYTES:-}" == 0 ]]; then
    return 0
  fi
  max_bytes="${HASH_SUGGEST_DEBUG_LOG_MAX_BYTES:-1048576}"
  keep="${HASH_SUGGEST_DEBUG_LOG_KEEP_LINES:-400}"
  (( max_bytes >= 65536 )) || max_bytes=65536
  (( keep >= 50 )) || keep=50

  _zhs_debug_log_trim_i=$(( ${_zhs_debug_log_trim_i:-0} + 1 ))
  (( _zhs_debug_log_trim_i % 20 != 0 )) && return 0
  [[ -f "$log" ]] || return 0

  sz=$(wc -c <"$log" 2>/dev/null | tr -d '[:space:]')
  [[ -n "$sz" ]] && (( sz < max_bytes )) && return 0

  tmp="${log}.trim.$$"
  if ! command tail -n "$keep" "$log" >"$tmp" 2>/dev/null; then
    rm -f "$tmp"
    return 0
  fi
  if ! command mv -f "$tmp" "$log" 2>/dev/null; then
    rm -f "$tmp"
    return 0
  fi
  ts="${(%):-%D{%Y-%m-%d %H:%M:%S}}"
  print -r -- "$ts [zsh-hash-suggest] debug log trimmed to last $keep lines (was over ${max_bytes} bytes)" >>"$log"
}

# Follow the debug log: run `hash-suggest-logs` (bin/hash-suggest-logs) in a second terminal while HASH_SUGGEST_DEBUG=1.

# HASH_SUGGEST_DEBUG=1 — log widget / fetch / menu keys (see HASH_SUGGEST_DEBUG_LOG).
# HASH_SUGGEST_DEBUG_TRACE=1 — extra: bare Esc in query mode, each menu redraw loop (noisy).
# Timestamp via prompt expansion (no fork). Neutralize ESC/CR so tail -f on the log file cannot inject terminal sequences.
_ai_cmd_debug_log() {
  [[ -n "${HASH_SUGGEST_DEBUG:-}" ]] || return 0
  local log="${HASH_SUGGEST_DEBUG_LOG:-$_ai_cmd_state_dir/debug.log}" msg ts
  ts="${(%):-%D{%Y-%m-%d %H:%M:%S}}"
  mkdir -p "${log:h}" 2>/dev/null || true
  _ai_cmd_debug_log_trim_if_needed "$log"
  msg="$*"
  msg="${msg//$'\r'/ }"
  msg="${msg//$'\e'/<ESC>}"
  print -r -- "$ts $msg" >>"$log"
}

_ai_cmd_check_setup_once() {
  if [[ "$_ai_cmd_setup_checked" -eq 1 ]]; then
    return
  fi

  _ai_cmd_setup_checked=1

  if [[ -f "$_ai_cmd_setup_stamp" ]]; then
    _ai_cmd_setup_ok=1
    return
  fi

  if command -v jq >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
    mkdir -p "$_ai_cmd_state_dir" 2>/dev/null || true
    touch "$_ai_cmd_setup_stamp" 2>/dev/null || true
    _ai_cmd_setup_ok=1
  fi
}
