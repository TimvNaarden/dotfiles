#!/usr/bin/env bash
# tmux-resurrect hooks that bring Claude Code conversations back after a restore.
#   save:    called from @resurrect-hook-post-save-all, records which panes run claude
#   restore: called from @resurrect-hook-post-restore-all, types `claude --resume <id>` in them
set -uo pipefail

dir="$(tmux show-option -gqv @resurrect-dir)"
dir="${dir:-${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect}"
dir="${dir/#\~/$HOME}"
map="$dir/claude-panes.tsv" # session<TAB>window<TAB>pane<TAB>session uuid<TAB>cwd

uuid_re='^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'

save() {
  mkdir -p "$dir"
  # @claude_session is set by claude-pane-label.py and lingers after claude exits, so also require the live command
  tmux list-panes -a -F "#{session_name}	#{window_index}	#{pane_index}	#{@claude_session}	#{pane_current_path}	#{pane_current_command}" |
    awk -F '\t' -v re="$uuid_re" '$6 == "claude" && $4 ~ re { print $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 }' \
    >"$map.tmp" && mv "$map.tmp" "$map"
}

restore() {
  [ -f "$map" ] || return 0
  while IFS=$'\t' read -r session window pane sid cwd; do
    [[ "$sid" =~ $uuid_re ]] || continue
    target="$session:$window.$pane"
    cmd="$(tmux display-message -p -t "$target" '#{pane_current_command}' 2>/dev/null)" || continue
    # Only type into a freshly restored shell, never into a pane that was already running something
    case "$cmd" in
      zsh|bash|sh|cat) ;;
      *) continue ;;
    esac
    tmux send-keys -t "$target" "cd $(printf '%q' "$cwd") && claude --resume $sid" Enter
  done <"$map"
}

case "${1:-}" in
  save) save ;;
  restore) restore ;;
esac
