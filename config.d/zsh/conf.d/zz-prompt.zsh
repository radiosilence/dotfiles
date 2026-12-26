# Last, so the highlighter wraps every ZLE widget the other files installed.

if command -v starship >/dev/null; then
  export STARSHIP_CONFIG=~/.config/starship/config.toml
  # The init script runs starship once more at every start for PROMPT2, whose text
  # never changes, so the cache holds the text instead.
  _starship_init() {
    starship init zsh | grep -v '^PROMPT2='
    print -r -- "PROMPT2=${(qq)$(starship prompt --continuation)}"
  }
  _cached_eval starship _starship_init
  unfunction _starship_init
fi

# Not _cached_eval: `activate` also starts the highlighter's daemon.
command -v zsh-patina >/dev/null && eval "$(zsh-patina activate)"
