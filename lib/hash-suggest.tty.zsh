# TTY preparation, menu row clearing, and safe one-line rendering for zle -R / TTY menu.

_hash_tty_save=""
_hash_suggest_tty_prepare() {
  _hash_tty_save=$(stty -g 2>/dev/null) || _hash_tty_save=""
  stty intr undef 2>/dev/null
}

_hash_suggest_tty_restore() {
  [[ -n "$_hash_tty_save" ]] || return 0
  stty "$_hash_tty_save" 2>/dev/null
  _hash_tty_save=""
}

# Cursor must sit on the line *below* an n-line TTY block (as after _hash_suggest_menu). Clears those n lines for zle -R.
_hash_suggest_tty_clear_block_lines() {
  local tty="${TTY:-/dev/tty}" lines="$1" i
  (( lines < 1 )) && return 0
  print -rn $'\r\e['"${lines}A" >"$tty"
  for (( i = 1; i <= lines; i++ )); do
    print -rn $'\e[2K\r' >"$tty"
    (( i < lines )) && print -rn $'\e[1B' >"$tty"
  done
  print -rn $'\e[1B\r' >"$tty"
}

# One line for zle -R: CR/newline → space; then (V) so controls/ESC never reach the terminal as raw bytes.
_hash_suggest_tty_line() {
  local s="$1" max="${2:-76}" vis
  (( max < 12 )) && max=76
  s="${s//$'\r'/}"
  s="${s//$'\n'/ }"
  vis="${(V)s}"
  vis="${vis//$'\t'/ }"
  if (( ${#vis} > max )); then
    print -rn -- "${vis[1, max - 1]}…"
  else
    print -rn -- "$vis"
  fi
}

# Leading “#” for AI mode. zle -R is not print -P — use raw SGR.
_hash_ui_hash_token() {
  if [[ "${HASH_SUGGEST_NO_UI_COLOR:-0}" == 1 ]]; then
    print -rn '#'
    return
  fi
  if [[ "${TERM:-}" == (dumb|emacs) ]] || ! [[ -t 0 ]]; then
    print -rn '#'
    return
  fi
  print -rn $'\e[1;35m#\e[0m'
}
