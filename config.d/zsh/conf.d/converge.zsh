
# Runs from ~ so a project's [bootstrap] sections and `bootstrap` task stay out
# of it. On Linux apt is left alone, so upd never needs root there; run
# `mise bootstrap` after adding an apt package, and `mise run dotfiles:os-upgrade`
# for system upgrades. mise self-updates only where its installer put it;
# `whence -p` because activation makes `mise` a shell function.
#
# App Store apps are left out of the main run and handled after it, so an App
# Store failure (macOS changing the private API mas relies on) is a warning
# rather than a failed run.
converge() {
  git -C ~/.dotfiles pull --quiet
  local args=(--upgrade --yes)
  [[ $(whence -p mise) == $HOME/.local/bin/mise ]] && args+=(--self-update)
  [[ $OSTYPE == linux* ]] && args+=(--skip packages)
  (cd ~ && MISE_SYSTEM_PACKAGES_MANAGERS=brew,brew-cask,apt mise bootstrap "${args[@]}" "$@") || return
  [[ $OSTYPE == darwin* ]] || return 0
  local out
  out=$(cd ~ && {
    mise bootstrap packages apply --manager mas --yes &&
      mise bootstrap packages upgrade --manager mas --yes
  } 2>&1) || print -u2 "converge: warning: App Store apps were not updated; update them in the App Store\n$out"
}
alias upd='converge'
