# Every PATH and fpath edit. 20-completion.zsh scans fpath once, so completions
# added later are never found, and mise treats a PATH changed after its hook ran
# as dirty, so a later edit makes the first prompt evaluate everything again.

if [[ -d /opt/homebrew ]]; then
  export BREW_PREFIX=/opt/homebrew
elif [[ -x /usr/local/bin/brew ]]; then
  export BREW_PREFIX=/usr/local
fi

if [[ -n $BREW_PREFIX ]]; then
  # Homebrew keeps the builds under opt/ off PATH because macOS has commands of
  # the same names. These win on purpose: Apple's curl has no brotli, zstd or
  # HTTP/3, its make is 3.81 from 2006, its openssl is an old LibreSSL, and its
  # date, find, stat and xargs lack the GNU options that Linux one-liners use.
  path=(
    $BREW_PREFIX/opt/libpq/bin(N)
    $BREW_PREFIX/opt/{libressl,curl}/bin(N)
    $BREW_PREFIX/opt/{findutils,coreutils,make}/libexec/gnubin(N)
    $BREW_PREFIX/{bin,sbin}
    $path
  )
  fpath=($BREW_PREFIX/share/zsh/site-functions(N) $fpath)

  if [[ -d $BREW_PREFIX/opt/libpq && $LDFLAGS != *libpq* ]]; then
    export LDFLAGS="$LDFLAGS -L$BREW_PREFIX/opt/libpq/lib"
    export CPPFLAGS="$CPPFLAGS -I$BREW_PREFIX/opt/libpq/include"
  fi
fi

# Before Homebrew's, as in profile.sh. `upd` runs the first mise here, and only the one
# its installer put there can update itself once min_version has passed it. The role
# core's cannot, and without Homebrew nothing else would.
path=(~/.local/bin $path)

# The JBR bundled with Android Studio, so the CLI and the IDE build with the
# same runtime.
if [[ -d "/Applications/Android Studio.app" ]]; then
  export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  export ANDROID_HOME=~/Library/Android/sdk
  path=($ANDROID_HOME/platform-tools $path)
fi

[[ -f ~/.orbstack/shell/init.zsh ]] && source ~/.orbstack/shell/init.zsh

# Completions that mise cannot ask the command for: cargo and lsd ship files, and
# the cloned ones cover claude and commands that generate none, such as node and
# cmake. The last toolchain in order is stable, where there is one.
fpath=(
  ~/.rustup/toolchains/*/share/zsh/site-functions(N[-1])
  ~/.local/share/zsh/claude-code-zsh-completion/completions(N)
  ~/.local/share/mise/installs/lsd/latest/*/autocomplete(N)
  $fpath
  ~/.local/share/zsh/zsh-completions/src(N)
)

export PATH
