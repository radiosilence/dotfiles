#!/usr/bin/env python3
"""Runs setup-macos in empty homes, on a terminal, up to `mise bootstrap`.

It must never reach the real sudo, op or gh, which ask the person at this machine for
something. They have stand-ins, the only other programs on PATH are those listed here,
and the test fails before it starts if one of them would be found elsewhere.
"""

import json
import os
import pty
import re
import select
import shutil
import socket
import subprocess
import sys
import tempfile
import time

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Without jq, which macOS has only since 15.
TOOLS = "awk bash cat cp dirname env git grep id ln mkdir mv rm sed sh sleep touch uname zsh".split()
STAND_INS = "brew curl gh mise op sudo xcode-select yq".split()
MISE = subprocess.run("mise which mise 2>/dev/null || command -v mise", shell=True, text=True, capture_output=True).stdout.strip()

script = os.path.join(REPO, "setup-macos")
if re.search(r"/(sudo|op|gh)\b", re.sub(r"(?m)^\s*#.*", "", open(script).read())):
    sys.exit("setup-macos calls sudo, op or gh by its path, which the stand-ins do not catch")

tmp = tempfile.mkdtemp(prefix="setup")
failed = False
sockets = []


def check(name, got, expected):
    global failed
    if got != expected:
        failed = True
        print(f"FAIL: {name}\n  expected: {expected}\n  got:      {got}")


def git(*args):
    subprocess.run(
        ["git", "-c", "user.name=x", "-c", "user.email=x@example.com", "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null", *args],
        check=True, env={**os.environ, "HOME": tmp, "HK": "0"},
    )


# The files as they are in the working tree.
source = f"{tmp}/source"
files = subprocess.check_output(["git", "-C", REPO, "ls-files", "-co", "--exclude-standard"], text=True).splitlines()
for file in files:
    if os.path.exists(f"{REPO}/{file}"):
        os.makedirs(os.path.dirname(f"{source}/{file}"), exist_ok=True)
        shutil.copy2(f"{REPO}/{file}", f"{source}/{file}")
git("init", "-q", source)
git("-C", source, "add", "-A")
git("-C", source, "commit", "-qm", "x")

tools = f"{tmp}/tools"
os.mkdir(tools)
for tool in TOOLS:
    os.symlink(shutil.which(tool), f"{tools}/{tool}")


def run(name, keys, ready=False, old_roles=False, broken_tools=False):
    """Answers each prompt with a key, and returns the output and what was called."""
    home = f"{tmp}/{name}"
    bin = f"{home}/.local/bin"
    log = f"{home}/calls"
    config = f"{home}/.dotfiles/config.d/mise/config.local.toml"
    os.makedirs(bin)
    open(log, "w").close()

    def stand_in(tool, body=""):
        with open(f"{bin}/{tool}", "w") as file:
            file.write(f'#!/bin/bash\necho "{tool} $*" >>"{log}"\n{body}\n')
        os.chmod(f"{bin}/{tool}", 0o755)

    for tool in STAND_INS:
        stand_in(tool)
    # Signed in from the second look on, so the script has to wait.
    if ready:
        stand_in("op", f'if [ -e "{home}/looked" ]; then echo \'[{{"x": 1}}]\'; else echo "[]"; fi; touch "{home}/looked"')
        agent = f"{home}/Library/Group Containers/2BUA8C4S2C.com.1password/t"
        os.makedirs(agent)
        # The path of a socket has to be short.
        short = tempfile.mkdtemp(prefix="dotfiles", dir="/tmp")
        sockets.append(short)
        socket.socket(socket.AF_UNIX).bind(f"{short}/s")
        os.symlink(f"{short}/s", f"{agent}/agent.sock")
    else:
        stand_in("op", "echo '[]'")
    # Names the directory before git is in it.
    stand_in("xcode-select", f'''[ "$1" = -p ] || exit 0
echo "{home}/developer"
[ ! -e "{home}/developer" ] || {{ mkdir -p "{home}/developer/usr/bin"; cp /bin/sh "{home}/developer/usr/bin/git"; }}
mkdir -p "{home}/developer"''')
    if broken_tools:
        stand_in("xcode-select", f'[ "$1" = -p ] || exit 1\necho "{home}/developer"')
    stand_in("yq", "echo dev; echo gone")
    stand_in("mise", f'case "$1" in run | config) exec "{MISE}" "$@" ;; esac\n[ "$*" != "bootstrap --yes" ] || cp "{config}" "{home}/applied" 2>/dev/null || true')
    git("config", "--file", f"{home}/.gitconfig", f"url.{source}.insteadOf", "https://github.com/radiosilence/dotfiles.git")
    if old_roles:
        git("clone", "-q", source, f"{home}/.dotfiles")
        open(f"{home}/.dotfiles/dotfiles-roles.yml", "w").close()

    env = {"HOME": home, "PATH": f"{bin}:{tools}", "TERM": "xterm", "USER": "someone"}
    # As the script changes it.
    later = {**env, "PATH": f"{bin}:/opt/homebrew/bin:{env['PATH']}"}
    for path in (env, later):
        for tool in STAND_INS:
            found = shutil.which(tool, path=path["PATH"])
            if found != f"{bin}/{tool}":
                sys.exit(f"{tool} would be {found}")

    pid, terminal = pty.fork()
    if pid == 0:
        os.chdir(home)
        os.dup2(os.open(script, os.O_RDONLY), 0)
        os.execve(f"{tools}/zsh", ["zsh", "-f"], env)
    output = b""
    prompts = [b"[y/N]", b"to go on without"]
    end = time.time() + 40
    while time.time() < end:
        if select.select([terminal], [], [], 1)[0]:
            try:
                data = os.read(terminal, 4096)
            except OSError:
                break
            if not data:
                break
            output += data
            if keys and prompts[0] in output:
                prompts.pop(0)
                os.write(terminal, keys.pop(0).encode())
    else:
        os.kill(pid, 9)
        check(f"{name}: finished", False, True)
    check(f"{name}: status", os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]), 1 if broken_tools else 0)
    applied = open(f"{home}/applied").read() if os.path.exists(f"{home}/applied") else ""
    include = []
    if applied:
        result = subprocess.run([MISE, "config", "get", "-f", config, "include"], text=True, capture_output=True, env={**env, "PATH": f"{tools}"}, cwd=home)
        include = json.loads(result.stdout or "[]")
    text = output.decode(errors="replace")
    if failed:
        print(text)
    return text, open(log).read(), include


ROLE = "roles/personal-machine.toml"
try:
    text, calls, include = run("other", ["n\n"])
    check("other: role", ROLE in include, False)
    check("other: 1Password", "1password" in calls or "\nop " in calls, False)
    check("other: identity", "this machine's own git identity" in text, True)
    check("other: sudo is the stand-in", "sudo grep" in calls, True)
    check("other: waits for git", calls.count("xcode-select -p"), 2)

    text, calls, include = run("broken", ["n\n"], broken_tools=True)
    check("broken: remedy", "sudo xcode-select --reset" in text, True)
    check("broken: goes no further", "sudo" in calls, False)

    text, calls, include = run("owner", ["y\n"], ready=True)
    check("owner: role before the bootstrap", ROLE in include, True)
    check("owner: 1Password", "brew-cask:1password-cli" in calls and "agent and cli ready" in text, True)
    check("owner: nothing left to do", "are not restored" in text, False)

    text, calls, include = run("skipped", ["y\n", "s"])
    check("skipped: role before the bootstrap", ROLE in include, True)
    check("skipped: how to catch up", "mise run agent-backup:restore" in text, True)

    text, calls, include = run("old", ["y\n", "s"], old_roles=True)
    check("old: roles", include, ["roles/core.toml", "roles/dev.toml", ROLE])
    check("old: list removed", os.path.exists(f"{tmp}/old/.dotfiles/dotfiles-roles.yml"), False)
finally:
    for directory in [tmp, *sockets]:
        shutil.rmtree(directory, ignore_errors=True)
if failed:
    sys.exit(1)
print("setup-macos: ok")
