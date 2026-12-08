
# Runs from ~ so a project's [bootstrap] sections and `bootstrap` task stay out
# of it. On Linux apt is left alone, so upd never needs root there; run
# `mise bootstrap` after adding an apt package, and `mise run dotfiles:os-upgrade`
# for system upgrades. mise self-updates only where its installer put it;
# `whence -p` because activation makes `mise` a shell function.
#
# App Store apps are left out of the main run and installed after it, so an App
# Store failure (macOS changing the private API mas relies on) is a warning
# rather than a failed run. They are never upgraded here: on macOS 27 `mas
# upgrade` fails and raises an App Store dialog, and the App Store updates
# them itself.
converge() {
  git -C ~/.dotfiles pull --quiet
  local args=(--upgrade --yes)
  [[ $(whence -p mise) == $HOME/.local/bin/mise ]] && args+=(--self-update)
  [[ $OSTYPE == linux* ]] && args+=(--skip packages)
  (cd ~ && MISE_SYSTEM_PACKAGES_MANAGERS=brew,brew-cask,apt mise bootstrap "${args[@]}" "$@") || return
  [[ $OSTYPE == darwin* ]] || return 0
  (cd ~ && mise bootstrap packages apply --manager mas --yes) ||
    print -u2 "converge: warning: App Store apps were not installed; install them from the App Store"
}
alias upd='converge'
