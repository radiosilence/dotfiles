#!/usr/bin/env bash
# PreToolUse(Bash): refuses a slow local check in a checkout whose HEAD has
# commits that no remote has. CI runs the same suite, so testing before pushing
# only delays CI. Uncommitted work is allowed, so test-driven debugging works.
# This is a nudge and not a barrier: whatever it cannot work out, it allows.
# tests/push-before-test.sh has the cases.
set -uo pipefail

input=$(cat)
cd "$(jq -r '.cwd // "."' <<<"$input" 2>/dev/null)" 2>/dev/null || exit 0

# Prints a line for each slow check in the command on stdin, unless the command
# pushes the same checkout first: 1 if it commits there before the check and 0
# if not, then the checkout. Words are split as the shell does, so that quoted
# text and heredocs are not read as commands, except for `$(…)` and the script
# given to `sh -c`.
# shellcheck disable=SC2016
slow_checks() {
  perl -0777 -ne '
    # Unbalanced nesting can make the patterns below take for ever.
    alarm 5;

    my $flags = qr/(?:(?:-[Cc]|-j|--cd|--jobs|--config|--color) \S+ |[-+]\S+ )*/;
    # Shell keywords, and wrappers with their arguments. A word that contains
    # spaces is matched as `_`. A search tool, or any program in a bin
    # directory, is not a wrapper: what follows it is text.
    my $tool = qr/[^\s=]*\/(?:(?:bin|shims)\/[^\s.\/]+|rg|ag|ack|[ef]?grep) /;
    my $before = qr/(?:(?>(?:then|do|else|if|while|until|(?:\S*\/)?(?:time|env|nice|lockf|flock|g?timeout|caffeinate|nohup|sudo|(?:ba|z)?sh(?! -n ))|exec|command(?! -[vV] )|mise $flags(?:x|exec)|[!{]|-\S*|\d\S*|[A-Z_]+|\$\S*|(?!$tool)\S*[.\/=@]\S*) ))*/;
    # A `lint` task is clippy in the Rust repositories.
    my $task = qr/(?!(?:fmt|format|changelog):)(?:\S*[:\/])?(?:(?:test|typecheck|tsc|check|build|ci)(?::\S+)?|lint|clippy)/;
    my $slow = qr/^$before(?:\S*\/)?(?:
        (?:cargo|mbx)[ ]$flags(?:test|t|nextest|build|b|check|c|clippy)
      | mise[ ]$flags(?:(?:r|run)[ ]$flags(?:.*[ ]:::[ ])?)?$task
      | mise-tasks\/$task
      | (?:npm|pnpm|yarn|bun|aube|task|just|make)[ ]$flags(?:run[ ]$flags)?(?:test|typecheck|tsc|check|build)(?::\S+)?
      | (?:task|just|make)[ ]ci
      | go[ ](?:test|build|vet) | swift[ ](?:test|build) | mix[ ]test | xcodebuild
      | (?:(?:npx|bunx|(?:npm|pnpm|yarn|bun|aube|uv)[ ](?:run|exec|x|dlx)|yarn|python3?[ ]-m)[ ]$flags)?
        (?:\S*\/)?(?:tsc|vitest|jest|pytest|playwright[ ]test)
    )(?=[ ]|$)(?!(?:[ ](?!--[ ])\S+)*[ ](?:-h|--?help|-V|--?version)(?:[ ]|$))/x;

    # A balanced `(…)`, and a double-quoted string, which can hold a `$(…)`.
    my $nested = qr/(?(DEFINE)
      (?<group>\((?:[^()\x27"\\]++|\\.|\x27[^\x27]*\x27|(?&double)|(?&group))*+\))
      (?<double>"(?:[^"\\\$]++|\\.|\$(?&group)|\$)*+")
    )/xs;

    my $dir = ".";
    my (%var, %committed, %pushed);

    sub path {
      my ($from, $to) = @_;
      $to =~ s{^~(?=/|$)}{$ENV{HOME}};
      return $to =~ m{^/} ? $to : "$from/$to";
    }

    # The checkout that a directory is in, or "" if there is none.
    sub root {
      open(my $git, "-|", "git", "-C", shift, "rev-parse", "--show-toplevel") or return "";
      return (<$git> // "") =~ /(.+)/ ? $1 : "";
    }

    sub subshell {
      my ($text, $outer) = (shift, $dir);
      commands($text);
      $dir = $outer;
    }

    sub value {
      my ($group, $name) = @_;
      return $var{$name} // $ENV{$name} // "\$$name" if defined $name;
      subshell(substr $group, 1, -1);
      return "\$$group";
    }

    sub quoted {
      my $text = shift;
      $text =~ s{(?:\\([\\"\$`\n])|(\\.)|\$(?:((?&group))|\{(\w+)\}|(\w+)))$nested}{$1 // $2 // value($3, $4 // $5)}ges;
      return $text;
    }

    sub expand {
      my $word = shift;
      $word =~ s{(?:\x27([^\x27]*)\x27|\\(.)|((?&double))|[\$<>]((?&group))|\$(?:\{(\w+)\}|(\w+)))$nested}{
        $1 // $2 // (defined $3 ? quoted(substr $3, 1, -1) : value($4, $5 // $6))
      }ges;
      return $word;
    }

    # Returns the checkout that the command pushed, or "". $failed is the one
    # whose push has to fail for the command to run.
    sub command {
      my ($failed, @words) = @_;
      shift @words while @words && $words[0] =~ /^(?:[{!]|then|do|else|if|while|until|time)$/;
      while (@words && $words[0] =~ /^(?:(\w+)=(.*)|export)$/s) { $var{$1} = $2 if defined $1; shift @words }
      my $line = join " ", map { $_ eq "" || /\s/ ? "_" : $_ } @words;
      if ($line =~ /^(?:cd|pushd)(?: |$)/) {
        my ($to) = grep { !/^-./ } @words[1 .. $#words];
        $to //= $ENV{HOME};
        # The directory before the last `cd` is not known, so use one that no
        # checkout can be in.
        $dir = $to eq "-" ? "/dev/null" : path($dir, $to);
      } elsif ($line =~ /^$before(?:\S*\/)?(?:ba|z)?sh (?:-\S+ |pipefail )*?-\w*c (?=\S)/) {
        subshell($words[$& =~ tr/ //]);
      } elsif ($line =~ /^($before(?:\S*\/)?git )((?:-[Cc] \S+ |-\S+ )*)(commit|push(?!(?: \S+)* (?:--dry-run|-n|--delete|-d)(?: |$)))(?: |$)/) {
        my ($first, $count, $push, $at) = ($1 =~ tr/ //, $2 =~ tr/ //, $3 eq "push", $dir);
        for ($first .. $first + $count - 2) { $at = path($at, $words[$_ + 1]) if $words[$_] eq "-C" }
        my $root = root($at);
        $committed{$root} = 1 unless $push;
        $pushed{$root} = $push;
        return $root if $push;
      } elsif ($line =~ $slow) {
        my $root = root($dir);
        print $committed{$root} // 0, " $root\n" if $root ne "" && ($failed eq $root || !$pushed{$root});
      }
      return "";
    }

    sub commands {
      my $text = shift;
      my ($failed, $redirect, @outer, @words) = ("", 0);
      $text =~ s/(?<!<)<<(?!<)-?[ \t]*(["\x27]?)\\?([\w-]++)\1([^\n]*)\n.*?^\t*\2$/$3/gsm;
      while ($text =~ /\G(?:
          [ \t]+ | \\\n | \#[^\n]*
        | ((?:&|\d+)?[<>]+[&|]?(?!\())
        | ([;&|\n`]+|[()])
        | ((?:\x27[^\x27]*\x27|(?&double)|\\.|[\$<>](?&group)|\$|[^\s;&|()<>`\x27"\\\$]++)+)
        | .
      )$nested/gcsx) {
        my ($operator, $separator, $word) = ($1, $2, $3);
        if (defined $operator) { $redirect = 1 }
        if (defined $word) {
          push @words, expand($word) unless $redirect;
          $redirect = 0;
        }
        next unless defined $separator;
        if (@words) {
          my $root = command($failed, splice @words);
          $failed = $separator =~ /^\|\|/ ? $root : "";
        }
        if ($separator eq "(") { push @outer, $dir }
        elsif ($separator eq ")" && @outer) { $dir = pop @outer }
      }
      command($failed, @words);
    }

    commands($_);
  ' 2>/dev/null
}

while read -r committed root; do
  [ -n "$(git -C "$root" remote)" ] || continue
  if [ "$committed" = 1 ] || [ -n "$(git -C "$root" rev-list -1 HEAD --not --remotes 2>/dev/null)" ]; then
    jq -n --arg r "This runs a slow check in $root before its commits are pushed. Push first (open or update the PR), so that CI can start." \
      '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
    exit 0
  fi
done < <(jq -r '.tool_input.command // ""' <<<"$input" 2>/dev/null | slow_checks)
