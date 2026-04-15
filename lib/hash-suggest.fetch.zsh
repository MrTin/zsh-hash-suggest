# Subprocess calls to hash-suggest-query and result cache.

# Append hash-suggest-query stderr into debug log (avoid 2> >(tee …) under ZLE — can flicker "permission denied").
_hash_suggest_log_suggest_stderr() {
  [[ -n "${HASH_SUGGEST_DEBUG:-}" ]] || return 0
  [[ -s "$1" ]] || return 0
  local f="$1" line
  _ai_cmd_debug_log "--- query stderr ---"
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line//$'\r'/ }"
    (( ${#line} > 2400 )) && line="${line[1,2400]}…(truncated for log)"
    _ai_cmd_debug_log "| $line"
  done <"$f"
  _ai_cmd_debug_log "--- query stderr end ---"
}

# Sets _zhs_fetch_body to newline-separated suggestions; returns 0 on success.
_hash_suggest_run_fetch() {
  local q="$1" suggest_err rc

  if [[ -n "${_zhs_last_ok_q:-}" && "$q" == "$_zhs_last_ok_q" && -n "${_zhs_last_ok_body:-}" ]]; then
    _zhs_fetch_body="$_zhs_last_ok_body"
    _ai_cmd_debug_log "fetch: cache len=${#q}"
    return 0
  fi

  suggest_err=$(mktemp "${TMPDIR:-/tmp}/zsh-hash-suggest.suggest.XXXXXX")
  _zhs_fetch_body=""
  _ai_cmd_debug_log "fetch: run len=${#q}"
  if [[ -n "${HASH_SUGGEST_DEBUG:-}" ]]; then
    _zhs_fetch_body=$(command "$_ai_cmd_suggest_bin" "$q" 2>"$suggest_err")
    rc=$?
  else
    _zhs_fetch_body=$(command "$_ai_cmd_suggest_bin" "$q" 2>/dev/null)
    rc=$?
  fi
  if [[ "$rc" -ne 0 ]] || [[ -z "$_zhs_fetch_body" ]]; then
    _ai_cmd_debug_log "fetch: fail rc=$rc body=${#_zhs_fetch_body:-0}"
    _hash_suggest_log_suggest_stderr "$suggest_err"
    rm -f "$suggest_err"
    return 1
  fi
  rm -f "$suggest_err"

  _zhs_last_ok_q="$q"
  _zhs_last_ok_body="$_zhs_fetch_body"
  return 0
}

# Animated variant used by Enter: runs fetch in background and redraws #query.
_hash_suggest_run_fetch_animated() {
  setopt localoptions nomonitor nonotify
  local q="$1" suggest_err out_file rc pid
  local dots_idx marker_start marker_end loading_buf
  local -a dots
  dots=('.' '..' '...')

  if [[ -n "${_zhs_last_ok_q:-}" && "$q" == "$_zhs_last_ok_q" && -n "${_zhs_last_ok_body:-}" ]]; then
    _zhs_fetch_body="$_zhs_last_ok_body"
    _ai_cmd_debug_log "fetch: cache len=${#q}"
    return 0
  fi

  suggest_err=$(mktemp "${TMPDIR:-/tmp}/zsh-hash-suggest.suggest.XXXXXX")
  out_file=$(mktemp "${TMPDIR:-/tmp}/zsh-hash-suggest.out.XXXXXX")
  _zhs_fetch_body=""
  _ai_cmd_debug_log "fetch: run len=${#q} async=1"

  if [[ -n "${HASH_SUGGEST_DEBUG:-}" ]]; then
    command "$_ai_cmd_suggest_bin" "$q" >"$out_file" 2>"$suggest_err" &
  else
    command "$_ai_cmd_suggest_bin" "$q" >"$out_file" 2>/dev/null &
  fi
  pid=$!

  dots_idx=0
  while kill -0 "$pid" 2>/dev/null; do
    loading_buf="#${q}${dots[$(( dots_idx + 1 ))]}"
    BUFFER="$loading_buf"
    CURSOR=${#BUFFER}
    marker_start=$(( ${#loading_buf} - ${#dots[$(( dots_idx + 1 ))]} ))
    marker_end=${#loading_buf}
    if [[ "${HASH_SUGGEST_NO_UI_COLOR:-0}" == 1 ]]; then
      region_highlight=()
    else
      region_highlight=(
        "P0 1 fg=magenta,bold"
        "P${marker_start} ${marker_end} fg=green,bold"
      )
    fi
    zle -R
    dots_idx=$(( (dots_idx + 1) % 3 ))
    command sleep 0.1
  done

  wait "$pid"
  rc=$?
  _zhs_fetch_body=$(<"$out_file")
  rm -f "$out_file"

  if [[ "$rc" -ne 0 ]] || [[ -z "$_zhs_fetch_body" ]]; then
    _ai_cmd_debug_log "fetch: fail rc=$rc body=${#_zhs_fetch_body:-0} async=1"
    _hash_suggest_log_suggest_stderr "$suggest_err"
    rm -f "$suggest_err"
    return 1
  fi
  rm -f "$suggest_err"

  _zhs_last_ok_q="$q"
  _zhs_last_ok_body="$_zhs_fetch_body"
  return 0
}
