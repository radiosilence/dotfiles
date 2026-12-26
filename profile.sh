# shellcheck shell=sh
# PATH for login shells that do not read .zshrc: `zsh -lc`, `bash -lc`, and
# programs that take their environment from one, as Herdr Core does. A managed
# line in ~/.zprofile and ~/.profile sources it, which runs it after the system
# profiles: macOS's path_helper puts /usr/bin ahead of Homebrew there, and
# would undo the same lines in ~/.zshenv. Herdr Core keeps the PATH it started
# with; `env -i HOME="$HOME" /bin/zsh -lc 'echo $PATH'` prints what it would get now.
if [ -d /opt/homebrew/bin ]; then
  PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
fi
# Nothing here runs mise's hook, so shims are what make a project's pinned
# tools win. `mise activate` in .zshrc takes them off interactive shells.
export PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$PATH"

# Ubuntu's /etc/zsh/zshrc runs compinit before ~/.zshrc does unless this is set.
# shellcheck disable=SC2034
skip_global_compinit=1
