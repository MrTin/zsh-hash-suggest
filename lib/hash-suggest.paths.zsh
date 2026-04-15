# Paths, XDG state, setup flags, and CLI aliases (see bin/hash-suggest-*).
# Expects: $_ZHS_ROOT — plugin directory (set by zsh-hash-suggest.plugin.zsh).

_ai_cmd_suggest_bin="$_ZHS_ROOT/bin/hash-suggest-query"
_ai_cmd_install_bin="$_ZHS_ROOT/bin/hash-suggest-install"
_ai_cmd_doctor_bin="$_ZHS_ROOT/bin/hash-suggest-doctor"
_ai_cmd_logs_bin="$_ZHS_ROOT/bin/hash-suggest-logs"
_ai_cmd_state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/zsh-hash-suggest"
_ai_cmd_setup_stamp="$_ai_cmd_state_dir/setup-ok"
_ai_cmd_setup_checked=0
_ai_cmd_setup_ok=0

alias hash-suggest-install="$_ai_cmd_install_bin"
alias hash-suggest-doctor="$_ai_cmd_doctor_bin"
alias hash-suggest-logs="$_ai_cmd_logs_bin"
