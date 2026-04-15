# zsh-hash-suggest — AI command suggestions via `#` at an empty prompt.
#
# Configuration: HASH_SUGGEST_PROVIDER, HASH_SUGGEST_MODEL, HASH_SUGGEST_API_KEY,
# HASH_SUGGEST_TOTAL, HASH_SUGGEST_DEBUG*, HASH_SUGGEST_DEBUG_TRACE, HASH_SUGGEST_DEBUG_LOG_MAX_BYTES, HASH_SUGGEST_DEBUG_LOG_KEEP_LINES, HASH_SUGGEST_NO_UI_COLOR.
# Requires: jq, curl (see hash-suggest-install).
#
# While the widget is open: Ctrl+C / Ctrl+G cancel; Esc cancels menu; Backspace on empty query cancels;
# Ctrl+U kill line or cancel in menu; Ctrl+W backward-kill-word; Enter fetches suggestions.
# Menu: arrows; digits 1–n; typing / Backspace returns to query.

0=${(%):-%N}
_ZHS_ROOT="${0:A:h}"

. "$_ZHS_ROOT/lib/hash-suggest.paths.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.debug.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.tty.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.buffer.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.fetch.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.input.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.menu.zsh"
. "$_ZHS_ROOT/lib/hash-suggest.widget.zsh"

_ai_cmd_check_setup_once
