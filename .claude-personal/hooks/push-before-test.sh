#!/usr/bin/env bash
# PreToolUse(Bash): refuses a slow local check in a checkout whose HEAD has
# commits that no remote has. CI runs the same suite, so testing before pushing
# only delays CI. Uncommitted work is allowed, so test-driven debugging works.
# tests/push-before-test.sh has the cases.
set -euo pipefail

input=$(cat)
cwd=$(jq -r '.cwd // "."' <<<"$input")

# Prints a line for each slow check in the command on stdin: the last thing the
# command did in that directory before it ("commit" or "none"; a check after a
# push is left out), then the directory. Words are split as the shell does, so
# that quoted text and heredocs are not read as commands, except for the script
# given to `sh -c`.
# shellcheck disable=SC2016
slow_checks() {
  perl -0777 -ne '
    my $flags = qr/(?:(?:-[Cc]|-j|--cd|--jobs|--config|--color) \S+ |[-+]\S+ )*/;
    # Shell keywords, and wrappers with their arguments. A word that contains
    # spaces is matched as `_`.
    my $before = qr/(?:(?>(?:then|do|else|if|while|until|(?:\S*\/)?(?:time|env|nice|lockf|flock|g?timeout|caffeinate|nohup|sudo|(?:ba|z)?sh(?! -n ))|exec|command(?! -[vV] )|mise $flags(?:x|exec)|[!{]|-\S*|\d\S*|[A-Z_]+|\$\S*|(?!\/(?:usr\/|opt\/homebrew\/)?bin\/)\S*[.\/=@]\S*) ))*/;
    # A `lint` task is clippy in the Rust repositories.
    my $task = qr/(?!(?:fmt|format|changelog):)(?:\S*[:\/])?(?:(?:test|typecheck|tsc|check|build|ci)(?::\S+)?|lint|clippy)/;
    my $slow = qr/^$before(?:\S*\/)?(?:
        (?:cargo|mbx)[ ]$flags(?:test|nextest|build|check|clippy)
      | mise[ ]$flags(?:(?:r|run)[ ]$flags(?:.*[ ]:::[ ])?)?$task
      | mise-tasks\/$task
      | (?:npm|pnpm|yarn|bun|aube|task|just|make)[ ]$flags(?:run[ ]$flags)?(?:test|typecheck|tsc|check|build)(?::\S+)?
      | (?:task|just|make)[ ]ci
      | go[ ](?:test|build|vet) | swift[ ](?:test|build) | mix[ ]test | xcodebuild
      | (?:(?:npx|bunx|(?:npm|pnpm|yarn|bun|aube|uv)[ ](?:run|exec|x|dlx)|yarn|python3?[ ]-m)[ ]$flags)?
        (?:\S*\/)?(?:tsc|vitest|jest|pytest|playwright[ ]test)
    )(?![ ]--?version)(?:[ ]|$)/x;

    my $dir = ".";
    my (%var, %last);

    sub expand {
      my ($word, $out) = (shift, "");
      while ($word =~ /\G(?:\x27([^\x27]*)\x27|\\(.)|"((?:\\.|[^"\\]++)*)"|([^\x27"\\]+))/gcs) {
        if (defined($1 // $2)) { $out .= $1 // $2; next }
        my $text = $3 // $4;
        $text =~ s{\\(["\\\$`])|\$(?:\{(\w+)\}|(\w+))}{
          my $name = $2 // $3;
          $1 // $var{$name} // $ENV{$name} // "\$$name"
        }ge;
        $out .= $text;
      }
      return $out;
    }

    sub command {
      my @words = @_;
      shift @words while @words && $words[0] =~ /^(?:[{!]|then|do|else|if|while|until|time)$/;
      while (@words && $words[0] =~ /^(?:(\w+)=(.*)|export)$/s) { $var{$1} = $2 if defined $1; shift @words }
      my $line = join " ", map { $_ eq "" || /\s/ ? "_" : $_ } @words;
      if ($line =~ /^(?:cd|pushd)(?: |$)/) {
        my ($to) = grep { !/^-./ } @words[1 .. $#words];
        $to //= $ENV{HOME};
        $to =~ s{^~(?=/|$)}{$ENV{HOME}};
        $dir = $to =~ m{^/} ? $to : "$dir/$to";
      } elsif ($line =~ /^$before(?:\S*\/)?(?:ba|z)?sh (?:-\S+ |pipefail )*?-\w*c (?=\S)/) {
        my $outer = $dir;
        commands($words[$& =~ tr/ //]);
        $dir = $outer;
      } elsif ($line =~ /^${before}git $flags(commit|push)(?: |$)/) {
        $last{$dir} = $1;
      } elsif ($line =~ $slow) {
        my $last = $last{$dir} // "none";
        print "$last $dir\n" if $last ne "push";
      }
    }

    sub commands {
      my ($text, @outer, @words) = shift;
      $text =~ s/(?<!<)<<(?!<)-?\s*(["\x27]?)(\w+)\1([^\n]*)\n.*?^\s*\2$/$3/gsm;
      while ($text =~ /\G(?:[ \t]+|\\\n|#[^\n]*|([;&|\n`]+|[()])|((?:\x27[^\x27]*\x27|"(?:\\.|[^"\\]++)*"|\\.|[^\s;&|()`\x27"\\]++)+)|.)/gcs) {
        my ($separator, $word) = ($1, $2);
        if (defined $word) { push @words, expand($word) }
        next unless defined $separator;
        command(splice @words);
        if ($separator eq "(") { push @outer, $dir }
        elsif ($separator eq ")" && @outer) { $dir = pop @outer }
      }
      command(@words);
    }

    commands($_);
  '
}

while read -r last dir; do
  case $dir in
  /*) ;;
  *) dir=$cwd/$dir ;;
  esac
  [ -n "$(git -C "$dir" remote 2>/dev/null)" ] || continue
  if [ "$last" = commit ] || [ -n "$(git -C "$dir" rev-list -1 HEAD --not --remotes 2>/dev/null)" ]; then
    root=$(git -C "$dir" rev-parse --show-toplevel)
    jq -n --arg r "This runs a slow check in $root before its commits are pushed. Push first (open or update the PR), so that CI can start." \
      '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
    exit 0
  fi
done < <(jq -r '.tool_input.command // ""' <<<"$input" | slow_checks)
