# Query buffer, suggestion text, redraw, and NL splitting (globals used across widget steps).

# Handoff between widget steps (must stay global — do not use emulate -L in helpers that assign these).
_zhs_query_buf=""
_zhs_suggest_buf=""
_zhs_fetch_body=""
_zhs_pick_idx=0
_zhs_open_menu=0
_zhs_last_ok_q=""
_zhs_last_ok_body=""

_hash_query_backward_kill_word() {
  [[ -z "$_zhs_query_buf" ]] && return 0
  _zhs_query_buf="${_zhs_query_buf%"${_zhs_query_buf##*[![:space:]]#}"}"
  if [[ "$_zhs_query_buf" == *' '* ]]; then
    _zhs_query_buf="${_zhs_query_buf% *}"
  else
    _zhs_query_buf=""
  fi
}

_hash_suggest_redraw_query() {
  local q="$1"
  BUFFER="#$q"
  CURSOR=${#BUFFER}
  if [[ "${HASH_SUGGEST_NO_UI_COLOR:-0}" == 1 ]]; then
    region_highlight=()
  else
    region_highlight=("P0 1 fg=magenta,bold")
  fi
  zle -R
}

# Split stdout from hash-suggest-query (one command per line). Do not trim line content with %% / ## —
# that can mangle lines like `git commit -m 'x'` and collapse the suggestion list.
_hash_suggest_split_nl() {
  local norm="$1" line
  norm="${norm//$'\r'/}"
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" ]] && continue
    printf '%s\n' "$line"
  done <<<"$norm"
}
