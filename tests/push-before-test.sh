#!/usr/bin/env bash
# Cases for .claude-personal/hooks/push-before-test.sh, against throwaway
# repositories. The commands are only shown to the hook, never run.
set -euo pipefail

hook=$(cd "$(dirname "$0")/.." && pwd)/.claude-personal/hooks/push-before-test.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

commit() { git -C "$tmp/$1" commit -q --allow-empty -m "$2"; }

git init -q --bare "$tmp/origin.git"
git init -q -b main "$tmp/pushed"
git -C "$tmp/pushed" remote add origin "$tmp/origin.git"
commit pushed one
git -C "$tmp/pushed" push -q origin main
git -C "$tmp/pushed" worktree add -q --no-track -b feature "$tmp/feature" origin/main
commit feature two
git -C "$tmp/feature" push -q origin feature
git -C "$tmp/pushed" worktree add -q --detach "$tmp/review" origin/feature
git -C "$tmp/pushed" worktree add -q --track -b tracking "$tmp/tracking" origin/main
commit tracking three
git -C "$tmp/tracking" push -q origin tracking
git -C "$tmp/pushed" worktree add -q --no-track -b dirty "$tmp/dirty" origin/main
touch "$tmp/dirty/file"
git -C "$tmp/dirty" add file
git -C "$tmp/pushed" worktree add -q --no-track -b unpushed "$tmp/unpushed" origin/main
commit unpushed four
mkdir "$tmp/unpushed/crate"
git -C "$tmp/pushed" worktree add -q --no-track -b spaced "$tmp/with space" origin/main
commit "with space" five
git init -q -b main "$tmp/local"
commit local one
mkdir "$tmp/plain"

run=0 failed=0
expect() { # refuse|allow, directory of the session, command
  local got=allow out
  out=$(jq -n --arg cwd "$tmp/$2" --arg command "$3" '{cwd: $cwd, tool_input: {command: $command}}' | bash "$hook")
  if [ -n "$out" ]; then
    got=$(jq -r '.hookSpecificOutput.permissionDecision' <<<"$out")
    [ "$got" != deny ] || got=refuse
  fi
  run=$((run + 1))
  [ "$got" = "$1" ] && return
  failed=$((failed + 1))
  printf 'expected %s, got %s, in %s: %s\n' "$1" "$got" "$2" "$3"
}

# The state of the checkout.
expect refuse unpushed 'cargo test'
expect allow pushed 'cargo test'
expect allow feature 'cargo test'
expect allow review 'cargo test'
expect allow tracking 'cargo test'
expect allow dirty 'cargo test'
expect allow local 'cargo test'
expect allow plain 'cargo test'

# The directory the check runs in.
expect allow unpushed 'cd ../review && cargo test'
expect refuse pushed 'cd ../unpushed && cargo test'
expect refuse pushed "cd $tmp/unpushed; cargo test"
expect refuse pushed "W=$tmp; cd \"\$W/unpushed\" && cargo test"
expect refuse pushed "cd '$tmp/with space' && cargo test"
expect refuse pushed '(cd ../unpushed && cargo test)'
expect refuse unpushed '(cd ../pushed && git status); cargo test'
expect allow unpushed '(cd ../pushed && cargo test)'
expect allow pushed 'cd "$SOMEWHERE_UNKNOWN" && cargo test'
expect refuse pushed "sh -c 'cd ../unpushed && cargo test'"
expect allow pushed "sh -c 'cd ../unpushed && git status'; cargo test"
expect allow pushed 'echo "$(cd ../unpushed && git status)"; cargo test'
expect refuse unpushed 'cd . && cargo test'
expect allow unpushed 'cd - && cargo test'
expect allow unpushed 'cd - && cd .. && cargo test'

# The order of the push and the check.
expect allow unpushed 'git push && cargo test'
expect allow unpushed 'git -c push.default=current push -u origin HEAD && cargo test'
expect refuse unpushed 'cargo test && git push'
expect refuse pushed 'git commit -m "Fix it" && cargo test && git push'
expect allow pushed 'git commit -m "Fix it" && git push && cargo test'
expect refuse unpushed 'echo git push; cargo test'
expect refuse unpushed 'git stash push && cargo test'
expect allow unpushed 'git push && cd . && cargo test'
expect allow unpushed 'cd crate && git push && cd .. && cargo test'
expect refuse unpushed 'git push --dry-run && cargo test'
expect refuse unpushed 'git push -n origin HEAD && cargo test'
expect refuse unpushed 'git push origin --delete old && cargo test'
expect refuse unpushed 'git -C ../pushed push && cargo test'
expect allow pushed 'git -C ../unpushed push && cd ../unpushed && cargo test'
expect refuse unpushed 'git push || cargo test'
expect refuse unpushed 'git push 2>&1 || cargo test'
expect allow unpushed 'git push || exit 1; cargo test'
expect allow unpushed 'git push || git push --force-with-lease && cargo test'
expect refuse pushed 'git commit -m "Fix it" && git push || cargo test'

# Forms of a check.
while IFS= read -r command; do
  expect refuse unpushed "$command"
done <<'EOF'
cargo t
cargo b --release
cargo c
cargo test>out
cargo test>out 2>&1
cargo test &>out
echo $(cargo test)
out=$(cargo test 2>&1 | tail -1)
echo "result: $(cargo test 2>&1 | tail -1)"
diff <(cargo test) expected
cargo -q test
cargo +nightly test --workspace
cargo --locked build
cargo --config net.offline=true clippy
cargo test 2>&1 | tail -20
~/.cargo/bin/cargo test
/usr/bin/lockf -k /tmp/build.lock /usr/bin/env CI=1 cargo test
RUST_LOG=debug cargo nextest run
mbx test
lockf -k /tmp/build.lock nice -n 19 cargo test -p server
time env -u RUSTC_WRAPPER cargo check
gtimeout 300 cargo build
QUEUE="lockf -k /tmp/build.lock nice"; $QUEUE cargo test
bash heavy.sh cargo test
lockf -k /tmp/build.lock nice -n 19 sh -c 'cargo test 2>&1 | tail -20; echo done'
/bin/zsh -o pipefail -c "cd . && echo \"it's on\"; cargo test"
if true; then cargo test; fi
for i in 1 2; do cargo test; done
mise test
mise r test
mise run check
mise run -q test
mise run rust:check
mise run lint
mise run fmt ::: test
mise //server:test
mise exec -- cargo clippy
mise x node@24 -- aube exec vitest run
./mise-tasks/check
npm test
npm run -s build
npx tsc --noEmit
node_modules/.bin/vitest run
uv run pytest
python3 -m pytest
npx playwright test
xcodebuild -scheme App
make ci
EOF

# What only looks like one.
while IFS= read -r command; do
  expect allow unpushed "$command"
done <<'EOF'
git commit -m "Fix the cargo test flake"
echo "then cargo test"
echo 'mise run check failed'
grep -rn 'cargo test' docs
rg cargo test
~/.cargo/bin/rg cargo test
~/.local/share/mise/installs/ripgrep/15.1.0/rg cargo test
rg -n "$(echo cargo)" cargo test
rg $(echo cargo) cargo test
rg 'x=$(cargo test)'
rg "x=\$(cargo test)"
cargo test --help
cargo test -p server --help | head
mise run check -h
which cargo tsc vitest
command -v tsc
pgrep -x cargo
ls # cargo test
cargo fmt --all
cargo metadata --locked
cargo run -- check
mise run fast
mise run fmt:check
mise run lint:fix
mise run changelog --check
mise use cargo:nextest
npm ci
npx playwright install
bash -n mise-tasks/check
bash -c 'echo "cargo test"'
echo sh -c 'cargo test'
cat mise-tasks/check
/bin/cat mise-tasks/check
xcodebuild -version
npx tsc --version
gh pr checks 12
EOF
expect allow unpushed $'cat > notes.md <<\'END-OF-NOTES\'\ncargo test\nEND-OF-NOTES'
expect allow unpushed $'cat > notes.md <<\\EOF\ncargo test\nEOF'
expect allow unpushed $'cat <<-END-OF-NOTES\n\tcargo test\n\tEND-OF-NOTES\nls'
expect refuse unpushed $'cat > notes.md <<\'END-OF-NOTES\'\ntext\nEND-OF-NOTES\ncargo test'
expect allow unpushed $'cat > notes.md <<\'EOF\'\ncargo test\nEOF'
expect allow unpushed $'python3 - <<END\nrun = """\nmise run check\n"""\nEND\nls'
expect refuse unpushed $'cat > notes.md <<\'EOF\'\ntext\nEOF\ncargo test'
expect refuse unpushed $'git status\ncargo test'
expect refuse unpushed $'cargo \\\n  test'

# Input it cannot read is allowed.
run=$((run + 1))
if ! out=$(echo 'not JSON' | bash "$hook") || [ -n "$out" ]; then
  failed=$((failed + 1))
  echo 'unreadable input was not allowed'
fi

echo "$run cases, $failed failed"
[ "$failed" -eq 0 ]
