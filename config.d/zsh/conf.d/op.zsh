# openssh finds 1Password's agent through IdentityAgent in ~/.ssh/config, which
# programs that embed libgit2 do not read. They use $SSH_AUTH_SOCK, which on
# macOS is launchd's agent and holds no identities.
_op_ssh_sock="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
[[ -S $_op_ssh_sock ]] && export SSH_AUTH_SOCK=$_op_ssh_sock
unset _op_ssh_sock

[[ -f ~/.config/op/plugins.sh ]] && source ~/.config/op/plugins.sh

# buf: BUF_TOKEN injected per-invocation via op run (inline ref, nothing on
# disk). It lives in the Claude vault so the claude-code service account can
# read it too. The vault is the owner's, so elsewhere buf runs as it is, with a login of
# its own. Only BSR-authed subcommands (push, remote generate) actually use it.
if [[ -L ~/.claude-personal/CLAUDE.md ]] && command -v buf >/dev/null && command -v op >/dev/null; then
  buf() {
    # Completion runs `buf __complete` on every Tab
    [[ $1 == __complete* ]] && { command buf "$@"; return }
    op run --no-masking \
      --env-file=<(print 'BUF_TOKEN=op://Claude/buf.build/token') \
      -- command buf "$@"
  }
fi
