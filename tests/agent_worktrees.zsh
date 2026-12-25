#!/usr/bin/env zsh
# Real Git fixtures; agent/package commands are stubs, with no network or sessions.
root=${0:A:h:h}
sandbox=$(mktemp -d) || exit 1
trap 'command rm -rf -- "$sandbox"' EXIT
export HOME="$sandbox/home" PATH="$sandbox/bin:/usr/bin:/bin" PETS_DIR="$root"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export TEST_LAUNCH_LOG="$sandbox/launch.log" TEST_SETUP_LOG="$sandbox/setup.log"
command mkdir -p "$HOME" "$sandbox/bin" "$sandbox/main repo"
fail() {
  print -u2 -r -- "FAIL: $*"; exit 1
}
main="$sandbox/main repo"
git -C "$main" init -q -b main || fail "Git init"
git -C "$main" config user.name test
git -C "$main" config user.email test@example.test
print ready >"$main/README"
git -C "$main" add README
git -C "$main" commit -qm init || fail "fixture commit"
for cli in pi claude codex; do
  print -r -- '#!/bin/sh
printf "%s\n" "$PWD" "${TEST_DIRENV:-}" "${TEST_MISE:-}" "$@" > "$TEST_LAUNCH_LOG"' >"$sandbox/bin/$cli"
  command chmod +x "$sandbox/bin/$cli"
done
source "$root/zsh.d/11-git-worktree-functions.zsh"
cd "$main" || exit 1
for cli in pi claude codex; do
  gwt "$cli" feature/shared -- 'prompt with spaces' --resume || fail "$cli launch"
  IFS= read -r launched <"$TEST_LAUNCH_LOG"
  [[ $launched == "$main.worktrees/feature-shared" ]] || fail "$cli worktree path"
  [[ $(command tail -2 "$TEST_LAUNCH_LOG") == $'prompt with spaces\n--resume' ]] || fail "$cli arguments"
done
[[ $(git worktree list --porcelain | command grep -c '^worktree ') == 2 ]] || fail "launcher must reuse worktrees"
(
  cd "$main.worktrees/feature-shared" || exit 1
  [[ $(_gwt_base) == "$main.worktrees" ]] || fail "nested main-checkout resolution"
) || exit 1

# Add a project that needs worktree-local Node and uv installs.
print -r -- '.env
.env.*
.cloudsmith
local.hcl
node_modules/
.venv/
vendor/' >"$main/.gitignore"
print -r -- 'source_env_if_exists .envrc.gwt' >"$main/.envrc"
print -r -- 'TEST=main' >"$main/.env"
print -r -- 'credentials=fixture' >"$main/.cloudsmith"
print -r -- 'fixture=true' >"$main/local.hcl"
print -r -- '{}' >"$main/package.json"
print -r -- fixture >"$main/pnpm-lock.yaml"
print -r -- fixture >"$main/uv.lock"
print -r -- '[tools]' >"$main/mise.toml"
command mkdir -p "$main/node_modules" "$main/.venv" "$main/vendor"
print -r -- main-dependencies >"$main/node_modules/sentinel"
git -C "$main" add .gitignore .envrc package.json pnpm-lock.yaml uv.lock mise.toml
git -C "$main" commit -qm project || fail "project fixture commit"
print -r -- '#!/bin/sh
case "$1" in
 allow) exit 0 ;;
 exec) shift; cd "$1" || exit; shift; export TEST_DIRENV=yes; exec "$@" ;;
esac' >"$sandbox/bin/direnv"
print -r -- '#!/bin/sh
case "$1" in
 trust) exit 0 ;;
 exec) cd "$3" || exit; shift 4; export TEST_MISE=yes; exec "$@" ;;
esac' >"$sandbox/bin/mise"
print -r -- '#!/bin/sh
[ ! -L node_modules ] || exit 91
mkdir -p node_modules
printf ready > node_modules/worktree
printf "pnpm:%s\n" "$PWD" >> "$TEST_SETUP_LOG"' >"$sandbox/bin/pnpm"
print -r -- '#!/bin/sh
mkdir -p .venv
printf ready > .venv/worktree
printf "uv:%s\n" "$PWD" >> "$TEST_SETUP_LOG"' >"$sandbox/bin/uv"
command chmod +x "$sandbox/bin/direnv" "$sandbox/bin/mise" "$sandbox/bin/pnpm" "$sandbox/bin/uv"
rehash
wt="$sandbox/native layout/worker"
git -C "$main" worktree add -q -b native/setup "$wt" || fail "native worktree"
command ln -s "$main/node_modules" "$wt/node_modules"
print -r -- '# checkout-specific settings' >"$wt/.envrc"
input=$(jq -nc --arg repo "$main" --arg wt "$wt" '{repoRoot:$repo,worktreePath:$wt}')
print -r -- "$input" | "$root/pi/agent/extensions/subagent/gwt-worktree-setup.zsh" >"$sandbox/setup.json" || fail "Pi setup hook"
[[ -d "$wt/node_modules" && ! -L "$wt/node_modules" && -f "$wt/node_modules/worktree" ]] || fail "native auto-link prevented local Node install"
[[ -d "$wt/.venv" && ! -L "$wt/.venv" && -f "$wt/.venv/worktree" ]] || fail "worktree-local uv environment"
[[ $(command cat "$main/node_modules/sentinel") == main-dependencies ]] || fail "main dependencies mutated"
[[ $(command cat "$wt/.envrc") == '# checkout-specific settings' ]] || fail "tracked checkout configuration overwritten"
jq -e '.syntheticPaths | index(".envrc.gwt") != null and index("node_modules") != null and index(".venv") != null and index(".envrc") == null' "$sandbox/setup.json" >/dev/null || fail "synthetic paths include ignored helpers, not tracked files"
[[ -L "$wt/.env" && -L "$wt/.cloudsmith" && -L "$wt/local.hcl" && -L "$wt/vendor" ]] || fail "shared configuration/dependency links"
print -r -- "$input" | "$root/pi/agent/extensions/subagent/gwt-worktree-setup.zsh" >"$sandbox/setup-again.json" || fail "idempotent setup"

# Launchers apply the same project environment wrappers for Pi and external CLIs.
for cli in pi claude codex; do
  gwt "$cli" feature/environment HEAD -- 'project prompt' || fail "$cli project environment"
  [[ $(command sed -n '2,3p' "$TEST_LAUNCH_LOG") == $'yes\nyes' ]] || fail "$cli environment wrappers"
done

# A tracked dependency link must not be removed or marked synthetic.
command rm -rf "$wt/node_modules"
command ln -s "$main/node_modules" "$wt/node_modules"
git -C "$wt" add -f node_modules
git -C "$wt" commit -qm tracked-link || fail "tracked dependency fixture"
print -r -- "$input" | "$root/pi/agent/extensions/subagent/gwt-worktree-setup.zsh" >"$sandbox/tracked.json" || fail "tracked-link setup"
[[ -L "$wt/node_modules" ]] || fail "tracked dependency link removed"
jq -e '.syntheticPaths | index("node_modules") == null' "$sandbox/tracked.json" >/dev/null || fail "tracked link marked synthetic"

# Refuse unrelated repositories and the source checkout.
command mkdir "$sandbox/unrelated"
git -C "$sandbox/unrelated" init -q
bad=$(jq -nc --arg repo "$main" --arg wt "$sandbox/unrelated" '{repoRoot:$repo,worktreePath:$wt}')
if print -r -- "$bad" | "$root/pi/agent/extensions/subagent/gwt-worktree-setup.zsh" >/dev/null 2>&1; then fail "unrelated repository accepted"; fi
bad=$(jq -nc --arg repo "$main" '{repoRoot:$repo,worktreePath:$repo}')
if print -r -- "$bad" | "$root/pi/agent/extensions/subagent/gwt-worktree-setup.zsh" >/dev/null 2>&1; then fail "source checkout accepted as worktree"; fi
jq -en --slurpfile config "$root/pi/agent/extensions/subagent/config.json" --slurpfile settings "$root/pi/agent/settings.json" '
  $config[0].worktreeSetupHook == $settings[0].subagents.worktreeSetupHook
  and $config[0].worktreeSetupHookTimeoutMs == $settings[0].subagents.worktreeSetupHookTimeoutMs
  and $config[0].worktreeProvider == "native"' >/dev/null || fail "native Pi/profile hook configuration parity"
print 'PASS: Pi/Claude/Codex gwt launchers, shared native setup, local installs, synthetic paths and checkout protection'
