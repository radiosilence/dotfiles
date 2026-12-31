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

# Whether this machine has the role. It ends the script if that cannot be told.
marked() {
  local code=0
  "$lists/enabled" || code=$?
  case $code in
  0) ;;
  3) return 1 ;;
  *)
    echo "refused: it could not be checked whether this machine has the role personal-machine, in config.d/mise/config.local.toml" >&2
    exit 1
    ;;
  esac
}

# What stayed on the lists' places when `mise run personal --off` removed the rest.
left_behind=~/.local/state/agent-backup/left-behind

# Every path that a list names here, from the home. After a removal, what came since.
agent_data() {
  if [ -e "$left_behind" ]; then
    "$lists/removal" new "$left_behind" 2>&1 || true
    return
  fi
  local set list
  for set in "${sets[@]}"; do
    for list in files databases without-images; do matches "$set.$list"; done
  done
}
