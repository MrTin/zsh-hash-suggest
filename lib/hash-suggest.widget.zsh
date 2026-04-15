# ZLE widget: dependency check, provider/key gate, TTY query + menu loop, bindkey.

_ai_cmd_widget() {
  local provider query suggestions pick_idx open_menu

  provider="${HASH_SUGGEST_PROVIDER:-anthropic}"

  unset _zhs_seed_query _zhs_menu_outcome _zhs_resume_query_buf

  _ai_cmd_check_setup_once
  if [[ "$_ai_cmd_setup_ok" -ne 1 ]]; then
    _ai_cmd_debug_log "exit: setup not ok (stamp=$_ai_cmd_setup_stamp)"
    zle reset-prompt
    zle -M "zsh-hash-suggest: missing jq/curl or setup stamp. Run: hash-suggest-install"
    return
  fi

  if [[ "$provider" != anthropic && "$provider" != openai ]]; then
    _ai_cmd_debug_log "exit: bad provider=$provider"
    zle reset-prompt
    zle -M "zsh-hash-suggest: invalid HASH_SUGGEST_PROVIDER=${(q)provider} (use anthropic or openai)"
    return
  fi

  if [[ -z "${HASH_SUGGEST_API_KEY:-}" ]]; then
    _ai_cmd_debug_log "exit: no HASH_SUGGEST_API_KEY (provider=${(q)provider})"
    zle reset-prompt
    zle -M "zsh-hash-suggest: set HASH_SUGGEST_API_KEY (provider is ${(q)provider}). Example: export HASH_SUGGEST_API_KEY=sk-...  — run hash-suggest-doctor to verify."
    return
  fi

  _ai_cmd_debug_log "widget: start buf_len=${#BUFFER}"

  zle -I

  _hash_suggest_tty_prepare
  {
    while true; do
      if ! _hash_suggest_read_query; then
        _ai_cmd_debug_log "widget: query exit (cancel or EOF)"
        unset _zhs_query_buf _zhs_suggest_buf _zhs_fetch_body _zhs_pick_idx _zhs_open_menu _zhs_seed_query _zhs_menu_outcome _zhs_resume_query_buf
        region_highlight=()
        zle reset-prompt
        return
      fi

      query="$_zhs_query_buf"
      suggestions="$_zhs_suggest_buf"
      pick_idx=${_zhs_pick_idx:-0}
      open_menu=${_zhs_open_menu:-0}
      unset _zhs_query_buf _zhs_suggest_buf _zhs_fetch_body _zhs_pick_idx _zhs_open_menu
      region_highlight=()

      _ai_cmd_debug_log "widget: fetch ok q=${#query} sug=${#suggestions}"

      local -a lines
      local max raw_nl
      lines=("${(@f)$(_hash_suggest_split_nl "$suggestions")}")
      raw_nl=$#lines
      lines=("${(@)lines:#}")
      max=$#lines
      (( max >= 1 )) && _ai_cmd_debug_log "widget: lines raw=$raw_nl max=$max pick=${pick_idx:-0} menu=${open_menu:-0} first=${#lines[1]}"
      (( max < 1 )) && _ai_cmd_debug_log "widget: lines raw=$raw_nl max=0 (all empty)"
      if (( max < 1 )); then
        unset _zhs_seed_query _zhs_menu_outcome _zhs_resume_query_buf
        region_highlight=()
        zle reset-prompt
        zle -M "zsh-hash-suggest: empty reply — check model name"
        return
      fi

      if (( pick_idx >= 1 && pick_idx <= max )); then
        BUFFER="${lines[pick_idx]}"
        CURSOR=${#BUFFER}
        _ai_cmd_debug_log "widget: digit pick idx=$pick_idx"
        unset _zhs_menu_outcome _zhs_resume_query_buf
        break
      fi

      _ai_cmd_debug_log "widget: menu"
      _hash_suggest_menu "$query" "$suggestions"
      _ai_cmd_debug_log "widget: menu done outcome=${_zhs_menu_outcome:-done}"

      if [[ "${_zhs_menu_outcome:-}" == resume_query ]]; then
        _zhs_seed_query="$_zhs_resume_query_buf"
        zle reset-prompt
        _hash_suggest_redraw_query "$_zhs_seed_query"
        unset _zhs_menu_outcome _zhs_resume_query_buf
        _ai_cmd_debug_log "widget: re-query from menu"
        continue
      fi
      unset _zhs_menu_outcome _zhs_resume_query_buf
      break
    done

    zle -R
    zle reset-prompt
  } always {
    region_highlight=()
    _hash_suggest_tty_restore
  }
}

zle -N _ai_cmd_widget

_ai_cmd_or_hash() {
  if [[ -z "$BUFFER" ]]; then
    _ai_cmd_widget
  else
    LBUFFER+='#'
  fi
}

zle -N _ai_cmd_or_hash
bindkey '#' _ai_cmd_or_hash
