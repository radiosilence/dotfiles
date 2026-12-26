#!/usr/bin/env bash
# After a Bash command that pushed, runs the repository's `check` or `test` mise
# task in the background (asyncRewake). Exit 2 wakes Claude with the output, so a
# pass says nothing. A newer push from the same checkout replaces the run, and a
# commit already checked is not checked again.
set -uo pipefail

input=$(cat)
cwd=$(jq -r '.cwd // ""' <<<"$input")

# Prints the directory that the command's `git push` ran in, as `cd`, `git -C`
# and variables set in the command give it, or exits 1 if there was no push.
# Words are split as the shell does, so that text in a commit message is not
# read as a command.
# shellcheck disable=SC2016
named=$(jq -r '.tool_input.command // ""' <<<"$input" | perl -0777 -e '
  $_ = <STDIN> // "";
  s/(?<!<)<<(?!<)-?\s*(["\x27]?)(\w+)\1([^\n]*)\n.*?^\s*\2$/$3/gsm;
  my ($dir, %var, @words) = ("");
  sub in {
    my ($from, $to) = @_;
    $to =~ s{^~(?=/|$)}{$ENV{HOME}};
    return $from eq "" || $to =~ m{^/} ? $to : "$from/$to";
  }
  sub expand {
    my ($word, $out) = (shift, "");
    while ($word =~ /\G(?:\x27([^\x27]*)\x27|\\(.)|"((?:\\.|[^"\\])*)"|([^\x27"\\]+))/gcs) {
      if (defined($1 // $2)) { $out .= $1 // $2; next }
      my $text = $3 // $4;
      $text =~ s/\$(?:\{(\w+)\}|(\w+))/my $n = $1 \/\/ $2; $var{$n} \/\/ $ENV{$n} \/\/ "\$$n"/ge;
      $out .= $text;
    }
    return $out;
  }
  sub command {
    shift @words while @words && $words[0] =~ /^(?:[{!]|then|do|else|time)$/;
    while (@words && $words[0] =~ /^(\w+)=(.*)/s) { $var{$1} = $2; shift @words }
    if (@words && $words[0] =~ /^(?:cd|pushd)$/) {
      my ($to) = grep { !/^-./ } @words[1 .. $#words];
      $dir = in($dir, $to // $ENV{HOME});
    }
    for my $i (grep { $words[$_] =~ m{(?:^|/)git$} } 0 .. $#words) {
      my ($from, @args) = ($dir, @words[$i + 1 .. $#words]);
      while (@args && $args[0] =~ /^-/) {
        my $option = shift @args;
        next unless $option =~ /^(?:-C|-c|--git-dir|--work-tree|--namespace|--config-env)$/;
        my $value = shift(@args) // "";
        $from = in($from, $value) if $option eq "-C";
      }
      if (@args && $args[0] eq "push") { print $from; exit 0 }
    }
    @words = ();
  }
  while (/\G(?:[ \t]+|\\\n|#[^\n]*|([;&|()\n]+)|((?:\x27[^\x27]*\x27|"(?:\\.|[^"\\])*"|\\.|[^\s;&|()\x27"\\])+)|.)/gcs) {
    if (defined $1) { command() } elsif (defined $2) { push @words, expand($2) }
  }
  command();
  exit 1;
') || exit 0

case $named in
*[\$\`]*) dir= ;;
/*) dir=$named ;;
*)
  # The session's directory may already be the one the command changed to.
  dir=$cwd/$named
  git -C "$dir" rev-parse 2>/dev/null || dir=$cwd
  ;;
esac
if [ -z "$dir" ] || ! root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null); then
  echo "No checks ran after this push: its checkout could not be read from the command. Run the repository's checks in the background." >&2
  exit 2
fi
cd "$root" || exit 0
head=$(git rev-parse HEAD)
# Nothing to check unless the push landed.
[ -n "$(git for-each-ref --points-at HEAD refs/remotes)" ] || exit 0

tasks=$(mise tasks ls --local --no-header 2>/dev/null | awk '{print $1}')
for task in check test ""; do
  grep -qx "$task" <<<"$tasks" && break
done
[ -n "$task" ] || exit 0

state=${XDG_STATE_HOME:-$HOME/.local/state}/claude-checks
mkdir -p "$state"
key=$state/$(shasum <<<"$root" | cut -c1-16)
[ "$head" = "$(cat "$key.done" 2>/dev/null)" ] && exit 0
read -r old checking 2>/dev/null <"$key.running"
# The pid may have been reused since.
case $(ps -o command= -p "${old:-0}" 2>/dev/null) in
*check-after-push*)
  [ "$checking" = "$head" ] && exit 0
  kill -TERM "$old" 2>/dev/null
  ;;
esac
echo "$$ $head" >"$key.running"

# Its own process group, so that stopping this script stops everything it started.
set -m
nice -n 10 mise run "$task" >"$key.log" 2>&1 &
pid=$!
trap 'kill -TERM -- "-$pid" 2>/dev/null; exit 0' TERM INT HUP
wait "$pid"
status=$?

echo "$head" >"$key.done"
[ "$status" -eq 0 ] && exit 0
{
  echo "\`mise run $task\` failed in $root after the push of ${head:0:9}. It ran in the working tree, so later edits may be the cause. Fix it forward. Full output: $key.log"
  tail -n 60 "$key.log"
} >&2
exit 2
