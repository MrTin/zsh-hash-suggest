# Multi-line TTY suggestion picker (not zle -R) so each option stays on its own row.

_hash_suggest_menu() {
  local active_query="$1"
  local sug="$2"
  local -a lines
  local sel max i w avail hash_tok
  local menufd redraws n tty="${TTY:-/dev/tty}" label row cmd_avail

  unset _zhs_menu_outcome _zhs_resume_query_buf

  lines=("${(@f)$(_hash_suggest_split_nl "$sug")}")
  lines=("${(@)lines:#}")
  max=$#lines
  (( max >= 1 )) || return 1

  sel=1
  w=$(( ${COLUMNS:-80} ))
  (( w < 40 )) && w=80
  avail=$(( w - 2 ))
  hash_tok="$(_hash_ui_hash_token)"

  _ai_cmd_debug_log "menu: open max=$max cols=${COLUMNS:-?}"

  exec {menufd}>"$tty" 2>/dev/null || return 1
  {
    redraws=0
    n=$(( 1 + max ))
    while true; do
      if (( redraws > 0 )); then
        print -rn $'\e['"${n}A" >&$menufd
      fi
      (( redraws++ ))

      print -rn $'\e[2K\r'"$hash_tok  $(_hash_suggest_tty_line "$active_query" "$avail")"$'\n' >&$menufd
      for (( i = 1; i <= max; i++ )); do
        printf -v label '%d. ' "$i"
        cmd_avail=$(( avail - ${#label} ))
        (( cmd_avail < 12 )) && cmd_avail=12
        row="$(_hash_suggest_tty_line "${lines[i]}" "$cmd_avail")"
        print -rn $'\e[2K\r' >&$menufd
        if (( i == sel )); then
          print -rn $'\e[2;37m'"$label"$'\e[0m\e[7m'"$row"$'\e[0m\n' >&$menufd
        else
          print -rn $'\e[2;37m'"$label"$'\e[0m'"$row"$'\n' >&$menufd
        fi
      done

      [[ -n "${HASH_SUGGEST_DEBUG_TRACE:-}" ]] && _ai_cmd_debug_log "menu: redraw sel=$sel redraw=$redraws"

      if ! _hash_suggest_read_menu_key "$max"; then
        _ai_cmd_debug_log "menu: tty read failed (EOF?)"
        break
      fi
      _ai_cmd_debug_log "menu: key=${_hash_nav_key:-?} pick=${_hash_nav_pick:-0} sel=$sel"

      case "$_hash_nav_key" in
        pick)
          BUFFER="${lines[$_hash_nav_pick]}"
          CURSOR=${#BUFFER}
          break
          ;;
        up) sel=$(( (sel + max - 2) % max + 1 )) ;;
        down) sel=$(( sel % max + 1 )) ;;
        enter)
          BUFFER="${lines[sel]}"
          CURSOR=${#BUFFER}
          break
          ;;
        esc | abort)
          _ai_cmd_debug_log "menu: cancel (${_hash_nav_key})"
          break
          ;;
        edit_back)
          if (( ${#active_query} > 0 )); then
            active_query="${active_query[1,-2]}"
          fi
          _zhs_resume_query_buf="$active_query"
          _zhs_menu_outcome=resume_query
          _ai_cmd_debug_log "menu: resume bs len=${#active_query}"
          break
          ;;
        edit_char)
          active_query+="$_hash_nav_char"
          _zhs_resume_query_buf="$active_query"
          _zhs_menu_outcome=resume_query
          _ai_cmd_debug_log "menu: resume type len=${#active_query}"
          break
          ;;
      esac
    done
  } always {
    exec {menufd}>&- 2>/dev/null
  }
  return 0
}
