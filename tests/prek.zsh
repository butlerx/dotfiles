#!/usr/bin/env zsh
# Real Git/prek shim with stubbed mise tasks; remote hooks are not installed.
emulate -L zsh
setopt err_exit pipe_fail
root=${0:A:h:h}
prek_bin=$(mise -C "$root" which prek)
sandbox=$(mktemp -d)
trap 'command rm -rf -- "$sandbox"' EXIT
export PREK_HOME="$sandbox/cache" TEST_PREK_LOG="$sandbox/checks.log"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
command mkdir -p "$sandbox/bin" "$sandbox/repo"
export PATH="$sandbox/bin:$PATH"
fail() {
  print -u2 -r -- "FAIL: $*"; exit 1
}
print -r -- '#!/bin/sh
printf "%s\n" "$*" >> "$TEST_PREK_LOG"
case "$*" in
  "run check:config-text") [ "${TEST_PREK_FAIL_LINT:-0}" != 1 ] || exit 13 ;;
  "run test" | "run test:integration" | "run check:indentation" | "run check:config-text --fix" | "run check:indentation --fix") ;;
  *) exit 99 ;;
esac' >"$sandbox/bin/mise"
command chmod +x "$sandbox/bin/mise"
"$prek_bin" validate-config "$root/prek.toml"
# Keep the exact local runner definitions, but make the fixture offline.
python3 - "$root/prek.toml" "$sandbox/repo/prek.toml" <<'PY'
import json
import re
import sys
import tomllib
from pathlib import Path

config = tomllib.loads(Path(sys.argv[1]).read_text())
assert set(config["default_install_hook_types"]) == {"pre-commit", "commit-msg"}
remote = [repo for repo in config["repos"] if repo["repo"] not in {"local", "builtin"}]
assert all(re.fullmatch(r"[0-9a-f]{40}", repo["rev"]) for repo in remote)
hooks = {hook["id"]: hook for repo in config["repos"] for hook in repo["hooks"]}
builtin = next(repo for repo in config["repos"] if repo["repo"] == "builtin")
assert {"check-json", "check-yaml", "trailing-whitespace"} <= {hook["id"] for hook in builtin["hooks"]}
assert hooks["config-text"]["groups"] == ["lint"]
assert hooks["native-indent"]["groups"] == ["lint"]
assert hooks["tests-integration"]["groups"] == ["integration"]
assert hooks["tests-integration"]["stages"] == ["manual"]
assert hooks["tests"]["groups"] == ["tests"]
assert {"trailing-whitespace", "check-json", "check-yaml", "tombi-format",
        "tombi-lint", "yamlfmt", "actionlint", "zizmor"} <= hooks.keys()
assert hooks["conventional-pre-commit"]["stages"] == ["commit-msg"]
local = next(repo for repo in config["repos"] if repo["repo"] == "local")
root = Path(sys.argv[1]).parent
mise = tomllib.loads((root / ".mise.toml").read_text())
for name, alias in {"lint": "format:check", "format": "f",
                    "test:integration": "test-integration", "test": "t"}.items():
    task = mise["tasks"][name]
    assert task["alias"] == alias and task["description"]
assert mise["tasks"]["test"]["depends"] == ["test:unit:*"]
def metadata(path):
    assert path.stat().st_mode & 0o111
    return tomllib.loads("\n".join(line[6:].strip() for line in path.read_text().splitlines()
                                 if line.startswith("#MISE ")))
unit_dir = root / ".mise/tasks/test/unit"
unit_names = {"test:unit:" + path.name for path in unit_dir.iterdir() if path.is_file()}
assert {"test:unit:" + name for name in ("timeout", "zsh-syntax", "lua-syntax",
        "weechat", "shell", "shell-helpers", "worktrees", "prek", "nvim-config",
        "nvim-lsp", "nvim-rex", "agents", "providers", "config-text")} <= unit_names
assert all(metadata(path)["description"] for path in unit_dir.iterdir() if path.is_file())
startup_dir = root / ".mise/tasks/test/startup"
assert metadata(startup_dir / "file")["depends"] == ["test:startup:empty"]
assert metadata(startup_dir / "buffers")["depends"] == ["test:startup:file"]
for name in ("check", "lint", "format"):
    assert "--verbose" in mise["tasks"][name]["usage"]
    assert "usage.verbose" in mise["tasks"][name]["run"]
for name in ("config-text", "indentation"):
    path = root / ".mise/tasks/check" / name
    assert metadata(path)["description"] and '#USAGE flag "--fix"' in path.read_text()
lines = ["default_install_hook_types = [\"pre-commit\"]"]
for key in ("default_stages", "fail_fast"):
    lines.append(f"{key} = {json.dumps(config[key])}")
lines.extend(["[[repos]]", 'repo = "local"'])
for hook in local["hooks"]:
    if hook["id"] not in {"config-text", "native-indent", "config-text-write", "native-indent-write", "tests", "tests-integration"}:
        continue
    lines.append("[[repos.hooks]]")
    lines.extend(f"{key} = {json.dumps(value)}" for key, value in hook.items())
Path(sys.argv[2]).write_text("\n".join(lines) + "\n")
PY
cd "$sandbox/repo"
git init -q -b main
git config user.name test
git config user.email test@example.test
print fixture >fixture.txt
print '" fixture' >vimrc
git add prek.toml fixture.txt vimrc
"$prek_bin" install
# Successful commits invoke the workspace tasks once, without filenames.
git commit -qm 'test: fixture'
expected=$'run check:config-text\nrun check:indentation\nrun test'
# Native groups let the lint task exclude unit/startup tests.
[[ $(command cat "$TEST_PREK_LOG") == "$expected" ]] || fail 'commit checks or filename forwarding'
: >"$TEST_PREK_LOG"
"$prek_bin" run --all-files --group lint
[[ $(command cat "$TEST_PREK_LOG") == $'run check:config-text\nrun check:indentation' ]] || fail 'lint group selection'
: >"$TEST_PREK_LOG"
"$prek_bin" run tests --all-files
expected='run test'
[[ $(command cat "$TEST_PREK_LOG") == "$expected" ]] || fail 'commit checks or filename forwarding'
previous=$(git rev-parse HEAD)
print changed >>fixture.txt
git add fixture.txt
: >"$TEST_PREK_LOG"
if TEST_PREK_FAIL_LINT=1 git commit -qm 'test: rejected' >"$sandbox/rejected.log" 2>&1; then
  fail 'failed lint allowed a commit'
fi
[[ $(git rev-parse HEAD) == "$previous" ]] || fail 'failed checks changed HEAD'
[[ $(command cat "$TEST_PREK_LOG") == 'run check:config-text' ]] || fail 'fail-fast behavior'
: >"$TEST_PREK_LOG"
"$prek_bin" run tests-integration --all-files --hook-stage manual
[[ $(command cat "$TEST_PREK_LOG") == 'run test:integration' ]] || fail 'manual startup stage'
: >"$TEST_PREK_LOG"
"$prek_bin" run --all-files --group format --stage manual
[[ $(command cat "$TEST_PREK_LOG") == $'run check:config-text --fix\nrun check:indentation --fix' ]] || fail 'format group isolation'
"$prek_bin" uninstall
print 'PASS: shared pinned prek hooks, mise tasks, Git commit rejection, fail-fast and manual startup stage'
