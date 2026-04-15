# TTY key reads: inline query editor and suggestion menu keys.

# _zhs_seed_query — set by the widget when the menu returns to query editing (do not predeclare).

# Returns 0 when _zhs_suggest_buf is ready for menu, 1 on cancel.
_hash_suggest_read_query() {
  local tty="${TTY:-/dev/tty}" key k2 k3 k4 c n
  if (( ${+_zhs_seed_query} )); then
    _zhs_query_buf="$_zhs_seed_query"
    unset _zhs_seed_query
    _zhs_suggest_buf=""
    _zhs_pick_idx=0
    _zhs_open_menu=0
  else
    _zhs_query_buf=""
    _zhs_suggest_buf=""
    _zhs_pick_idx=0
    _zhs_open_menu=0
  fi

  while true; do
    _hash_suggest_redraw_query "$_zhs_query_buf"

    if ! read -k 1 key <"$tty"; then
      _ai_cmd_debug_log "query: tty read failed (EOF?)"
      BUFFER=""
      CURSOR=0
      region_highlight=()
      zle -R
      return 1
    fi

    case "$key" in
      $'\x03' | $'\x07')
        _ai_cmd_debug_log "query: Ctrl+C/G cancel"
        BUFFER=""
        CURSOR=0
        region_highlight=()
        zle -R
        return 1
        ;;
      $'\r' | $'\n')
        _zhs_query_buf="${_zhs_query_buf#"${_zhs_query_buf%%[![:space:]]*}"}"
        _zhs_query_buf="${_zhs_query_buf%"${_zhs_query_buf##*[![:space:]]}"}"
        if [[ -z "$_zhs_query_buf" ]]; then
          BUFFER=""
          CURSOR=0
          region_highlight=()
          zle -R
          zle reset-prompt
          zle -M "zsh-hash-suggest: empty query"
          return 1
        fi
        if _hash_suggest_run_fetch_animated "$_zhs_query_buf"; then
          _zhs_suggest_buf="$_zhs_fetch_body"
          _zhs_open_menu=1
          region_highlight=()
          _ai_cmd_debug_log "query: fetch ok bytes=${#_zhs_suggest_buf}"
          return 0
        fi
        _ai_cmd_debug_log "fetch: failed (network, API, or model)"
        zle reset-prompt
        zle -M "zsh-hash-suggest: can't fetch — check network, key, or HASH_SUGGEST_MODEL"
        ;;
      $'\e')
        if read -t 0.06 -k 1 k2 <"$tty" 2>/dev/null; then
          if [[ "$k2" == '[' ]]; then
            if read -t 0.06 -k 1 k3 <"$tty" 2>/dev/null; then
              if [[ "$k3" == '3' ]]; then
                if read -t 0.06 -k 1 k4 <"$tty" 2>/dev/null && [[ "$k4" == '~' ]]; then
                  if (( ${#_zhs_query_buf} > 0 )); then
                    _zhs_query_buf="${_zhs_query_buf[1,-2]}"
                  fi
                fi
              elif [[ "$k3" == 'A' || "$k3" == 'B' ]]; then
                :
              else
                c="$k3"
                n=0
                while (( n < 32 )) && [[ "$c" != [@-~] ]]; do
                  read -t 0.02 -k 1 c <"$tty" || break
                  (( n++ ))
                done
              fi
            fi
          elif [[ "$k2" == 'O' ]]; then
            read -t 0.06 -k 1 k3 <"$tty" 2>/dev/null || true
          fi
        else
          [[ -n "${HASH_SUGGEST_DEBUG_TRACE:-}" ]] && _ai_cmd_debug_log "query: bare Esc ignored"
          continue
        fi
        ;;
      $'\177' | $'\b')
        if (( ${#_zhs_query_buf} == 0 )); then
          _ai_cmd_debug_log "query: Backspace on empty — cancel"
          BUFFER=""
          CURSOR=0
          region_highlight=()
          zle -R
          return 1
        fi
        _zhs_query_buf="${_zhs_query_buf[1,-2]}"
        ;;
      $'\x15')
        _zhs_query_buf=""
        ;;
      $'\x17')
        _hash_query_backward_kill_word
        ;;
      $'\x04')
        if [[ -z "$_zhs_query_buf" ]]; then
          _ai_cmd_debug_log "query: Ctrl+D cancel"
          BUFFER=""
          CURSOR=0
          region_highlight=()
          zle -R
          return 1
        fi
        ;;
      $'\t')
        _zhs_query_buf+=" "
        ;;
      *)
        if [[ "$key" == [[:print:]] ]]; then
          _zhs_query_buf+="$key"
        fi
        ;;
    esac
  done
}

# Digits 1–max pick (1-based); when max is 10, 0 picks row 10. Arrows, enter, esc, edit keys.
_hash_suggest_read_menu_key() {
  local max="$1"
  local k k2 k3 tty="${TTY:-/dev/tty}" c n d
  _hash_nav_key=
  _hash_nav_pick=0
  _hash_nav_char=
  read -k 1 k <"$tty" || return 1
  if [[ "$k" == <-> ]]; then
    d=$(( #k - 48 ))
    if (( d == 0 && max >= 10 )); then
      _hash_nav_key=pick
      _hash_nav_pick=10
      return 0
    fi
    if (( d >= 1 && d <= max )); then
      _hash_nav_key=pick
      _hash_nav_pick=$d
      return 0
    fi
  fi
  case "$k" in
    $'\x03' | $'\x07')
      _hash_nav_key=abort
      return 0
      ;;
    $'\x15')
      _hash_nav_key=abort
      return 0
      ;;
    $'\r' | $'\n')
      _hash_nav_key=enter
      return 0
      ;;
    $'\e')
      read -t 0.06 -k 1 k2 <"$tty" || { _hash_nav_key=esc; return 0 }
      if [[ "$k2" == '[' ]]; then
        read -t 0.06 -k 1 k3 <"$tty" || { _hash_nav_key=esc; return 0 }
        case "$k3" in
          A) _hash_nav_key=up; return 0 ;;
          B) _hash_nav_key=down; return 0 ;;
        esac
        c="$k3"
        n=0
        while (( n < 32 )) && [[ "$c" != [@-~] ]]; do
          read -t 0.02 -k 1 c <"$tty" || break
          (( n++ ))
        done
        _hash_nav_key=other
        return 0
      elif [[ "$k2" == 'O' ]]; then
        read -t 0.06 -k 1 k3 <"$tty" || { _hash_nav_key=esc; return 0 }
        case "$k3" in
          A) _hash_nav_key=up; return 0 ;;
          B) _hash_nav_key=down; return 0 ;;
        esac
        c="$k3"
        n=0
        while (( n < 32 )) && [[ "$c" != [@-~] ]]; do
          read -t 0.02 -k 1 c <"$tty" || break
          (( n++ ))
        done
        _hash_nav_key=other
        return 0
      fi
      _hash_nav_key=esc
      return 0
      ;;
    $'\177' | $'\b')
      _hash_nav_key=edit_back
      return 0
      ;;
  esac
  if [[ "$k" == [[:print:]] ]]; then
    _hash_nav_key=edit_char
    _hash_nav_char="$k"
  else
    _hash_nav_key=other
    _hash_nav_char="$k"
  fi
  return 0
}
