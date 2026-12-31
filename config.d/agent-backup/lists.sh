# shellcheck shell=bash disable=SC2034 # the tasks use the variables
# What the lists say is backed up. This much works without the role.
lists=~/.dotfiles/config.d/agent-backup
sets=(notes chats databases)

# The patterns of a list, if there is such a list.
patterns() { [ ! -e "$lists/$1" ] || grep -v '^#' "$lists/$1"; }

# The paths from the home that they match.
matches() {
  local pattern
  while IFS= read -r pattern; do
    [ -z "$pattern" ] || (cd ~ && compgen -G "$pattern") || true
  done <<<"$(patterns "$1")"
}

# Every path that a list names here, from the home.
agent_data() {
  local set list
  for set in "${sets[@]}"; do
    for list in files databases without-images; do matches "$set.$list"; done
  done
}
