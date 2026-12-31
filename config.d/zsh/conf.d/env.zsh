# Static globals with no tool-specific conf.d file of their own. Anything that
# needs to vary per-directory belongs in mise, not here.

if command -v hx >/dev/null; then
  export EDITOR=hx
elif command -v vim >/dev/null; then
  export EDITOR=vim
else
  export EDITOR=vi
fi

export KERL_BUILD_DOCS=yes
export DD_TOKEN_STORAGE=file               # pup OAuth tokens in ~/.config/pup/ (0600) instead of keychain
if [[ -d ~/.local/share/monokoan-themes ]]; then
  export GLAMOUR_STYLE=~/.local/share/monokoan-themes/glamour/monokoan.json # gh's Markdown
  export GLOW_STYLE=$GLAMOUR_STYLE
fi
export K9S_SKIN=monokoan                   # over the config.yaml macOS keeps in ~/Library; see 05-dotfiles.toml
