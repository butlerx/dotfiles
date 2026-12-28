#!/usr/bin/env zsh
# Run from the repository root: zsh -df tests/shell.zsh

repo=${0:A:h:h}
sandbox=$(mktemp -d) || exit 1
trap 'command rm -rf -- "$sandbox"' EXIT
export HOME="$sandbox/home"
export PATH="$sandbox/bin:/usr/bin:/bin:/usr/bin"
command mkdir -p "$HOME" "$sandbox/bin" "$sandbox/bin with spaces"

fail() {
  print -u2 -r -- "FAIL: $*"; exit 1
}

# Stubs isolate shell hooks and avoid changing the real user's tool/agent state.
print -r -- '#!/bin/sh
printf "%s\n" "typeset -g _mise_activated=1"' >"$sandbox/bin/mise"
print -r -- '#!/bin/sh
printf "%s\n" "_uv() { :; }; compdef _uv uv"' >"$sandbox/bin/uv"
print -r -- '#!/bin/sh
printf "%s\n" plan' >"$sandbox/bin with spaces/tofu"
command chmod +x "$sandbox/bin/mise" "$sandbox/bin/uv" "$sandbox/bin with spaces/tofu"
path=("$sandbox/bin with spaces" $path)
rehash

tty() { print /dev/null; }
gpg-connect-agent() { :; }
unset ARCHFLAGS
source "$repo/zsh.d/05-environment.zsh" || fail "environment setup"
[[ $_mise_activated == 1 && $MISE_IDIOMATIC_VERSION_FILE_ENABLE_TOOLS == node ]] || fail "mise activation"
[[ $GOPATH == "$HOME/go" && ${path[(Ie)/usr/local/go/bin]} -gt 0 ]] || fail "system Go preserved"
[[ $path[1] == "$HOME/.local/bin" ]] || fail "uv/mise installer PATH"
[[ $OSTYPE == darwin* || ${+ARCHFLAGS} == 0 ]] || fail "macOS architecture flags leaked to Linux"
first_path=$PATH
source "$repo/zsh.d/05-environment.zsh" || fail "repeated environment setup"
[[ $PATH == "$first_path" ]] || fail "PATH is not idempotent"
typeset -A seen
for entry in $path; do
  [[ ${seen[$entry]:-0} == 0 ]] || fail "duplicate PATH: $entry"
  seen[$entry]=1
done

source "$repo/zsh.d/08-aliases.zsh" || fail "aliases"
[[ $aliases[tf] == tofu ]] || fail "tf must use OpenTofu"
[[ $aliases[tmux] == 'TERM=screen-256color tmux' ]] || fail "tmux alias changed"

autoload -Uz compinit
compinit -i -d "$HOME/.zcompdump" || fail "completion initialization"
source "$repo/zsh.d/06-completion.zsh" || fail "completion configuration"
[[ $_comps[uv] == _uv ]] || fail "uv completion registration"
[[ $_comps[tofu] == _opentofu ]] || fail "lazy OpenTofu completion registration"

# Exercise the real Bash bridge with a minimal completion context.
check_tofu_completion() {
  local expected=$1
  local -a words=(tofu p) completion_args
  local CURRENT=2 QIPREFIX='' IPREFIX='' PREFIX=p SUFFIX='' ISUFFIX=''
  compadd() { completion_args+=("$@"); }
  _opentofu || fail "OpenTofu completion bridge"
  ((${completion_args[(Ie)$expected]})) || fail "wrong project executable used for completion"
}
(
  check_tofu_completion plan
) || exit 1
(
  path=("$sandbox/no-tools")
  rehash
  _bash_complete() { fail "completion invoked for missing OpenTofu"; }
  uv() { fail "completion invoked for missing uv"; }
  source "$repo/zsh.d/06-completion.zsh" || fail "completion without optional tools"
  if _opentofu; then fail "missing OpenTofu unexpectedly completed"; fi
  unfunction _bash_complete

  # Entering a project that provides tofu must work without re-sourcing zshrc.
  path=("$sandbox/bin with spaces" /usr/bin /bin)
  rehash
  check_tofu_completion plan
  command mkdir -p "$sandbox/other project"
  print -r -- '#!/bin/sh
printf "%s\n" apply' >"$sandbox/other project/tofu"
  command chmod +x "$sandbox/other project/tofu"
  path=("$sandbox/other project" $path)
  rehash
  check_tofu_completion apply
) || exit 1

# Git-flow completion preserves success/failure detection without relying on
# combined length/filter parameter operators that formatters cannot parse.
source "$repo/zsh.d/12-git-flow-completion.zsh"
_message() { :; }
(
  true | true
  __git_command_successful || fail "successful Git completion pipeline"
  false | true
  if __git_command_successful; then fail "failed Git completion pipeline"; fi
  false | false
  if __git_command_successful; then fail "multiple failed Git completion stages"; fi
) || exit 1

# Prompt uses OpenTofu without requiring the terraform executable.
source "$repo/zsh.d/13-p10k.zsh"
p10k_config || fail "prompt configuration"
((${POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS[(Ie)tofu]})) || fail "tofu prompt segment"
((${POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS[(Ie)virtualenv]})) || fail "missing uv venv indicator"
p10k() { print -r -- "$*"; }
TF_WORKSPACE='stage%dev'
[[ $(prompt_tofu) == *'tofu:stage%%dev' ]] || fail "workspace environment or prompt escaping"
TF_WORKSPACE=default
[[ -z $(prompt_tofu) ]] || fail "default workspace should be hidden"
unset TF_WORKSPACE
export TF_DATA_DIR="$sandbox/tofu data"
command mkdir -p "$TF_DATA_DIR"
print -rn -- 'production' >"$TF_DATA_DIR/environment"
[[ $(prompt_tofu) == *'tofu:production' ]] || fail "workspace metadata without trailing newline"

# Test bootstrap separately with stubbed compinit and an isolated zsh.d.
command mkdir -p "$HOME/.dotfiles/zsh.d"
print -r -- '_module_loaded=1' >"$HOME/.dotfiles/zsh.d/00-test.zsh"
for age in missing fresh stale; do
  (
    command rm -f "$HOME/.zcompdump" "$HOME/.zprofile"
    if [[ $age != missing ]]; then
      command touch "$HOME/.zcompdump"
      print -r -- '_profile_loaded=1' >"$HOME/.zprofile"
    fi
    [[ $age != stale ]] || command touch -t 200001010000 "$HOME/.zcompdump"
    autoload() { :; }
    compinit() { _compinit_args="$*"; }
    _profile_loaded=0
    source "$repo/zshrc" || fail "bootstrap ($age)"
    [[ $_module_loaded == 1 && ${+_zsh_compdump_fresh} == 0 ]] || fail "module sourcing/bootstrap cleanup"
    if [[ $age == fresh ]]; then
      [[ $_compinit_args == -C ]] || fail "fresh completion dump not reused"
    else
      [[ -z $_compinit_args ]] || fail "missing/stale completion dump not refreshed"
    fi
    [[ $age != missing || $_profile_loaded == 0 ]] || fail "missing profile guard"
    [[ $age == missing || $_profile_loaded == 1 ]] || fail "readable profile not sourced"
    source "$repo/zshrc" || fail "repeated bootstrap"
    typeset -A paths_seen
    for dir in $fpath; do
      [[ ${paths_seen[$dir]:-0} == 0 ]] || fail "duplicate fpath: $dir"
      paths_seen[$dir]=1
    done
  ) || exit 1
done

# DSM login setup must not exec Zsh in provisioning commands or without a TTY.
command mkdir -p "$HOME/.local/bin"
print -r -- '#!/bin/sh
exit 99' >"$HOME/.local/bin/zsh"
command chmod +x "$HOME/.local/bin/zsh"
/bin/sh -ic '. "$1"; [ "$PETS_DIR" = "$HOME/.dotfiles/dsm" ]' sh "$repo/dsm/profile" </dev/null 2>/dev/null || fail "DSM interactive profile without TTY"
/bin/sh -c '
  . "$1" || exit 1
  [ "$PETS_DIR" = "$HOME/.dotfiles/dsm" ] || exit 1
  [ "$SHELL" = "$(command -v zsh)" ] || exit 1
  case $PATH in
    "$HOME/.local/bin:/usr/local/bin:/usr/local/sbin:/usr/syno/bin:/opt/bin:/opt/sbin:"*) ;;
    *) exit 1 ;;
  esac
' sh "$repo/dsm/profile" || fail "DSM non-interactive login profile"

# The DSM wrapper reuses the shared shell, then restores its safe Pets profile.
print -r -- 'export PETS_DIR="$HOME/.dotfiles"
alias cat=bat
export PAGER=bat EDITOR=nvim' >"$HOME/.dotfiles/zshrc"
for tools in missing vim full; do
  (
    toolbin="$sandbox/dsm-$tools"
    command mkdir -p "$toolbin"
    binaries=()
    [[ $tools == missing ]] || binaries+=(vim)
    [[ $tools != full ]] || binaries+=(bat nvim less)
    for binary in $binaries; do
      print -r -- '#!/bin/sh
exit 0' >"$toolbin/$binary"
      command chmod +x "$toolbin/$binary"
    done
    path=("$toolbin")
    rehash
    unset BAT_PAGER DELTA_PAGER
    source "$repo/dsm/zshrc" || fail "DSM shell wrapper ($tools)"
    [[ $PETS_DIR == "$HOME/.dotfiles/dsm" ]] || fail "DSM Pets profile selection"
    ((${fpath[(Ie)$HOME/.dotfiles/dsm/completions]})) || fail "DSM Pets completions"
    if [[ $tools == full ]]; then
      [[ $aliases[cat] == bat && $PAGER == bat && $EDITOR == nvim ]] || fail "DSM installed tools not preserved"
      [[ ${+BAT_PAGER} == 0 && ${+DELTA_PAGER} == 0 ]] || fail "DSM less unnecessarily overridden"
    else
      [[ ${+aliases[cat]} == 0 && $PAGER == more ]] || fail "DSM pager fallback"
      [[ $BAT_PAGER == more && $DELTA_PAGER == more ]] || fail "DSM missing less fallback"
      expected_editor=vi
      [[ $tools != vim ]] || expected_editor=vim
      [[ $EDITOR == $expected_editor ]] || fail "DSM editor fallback ($tools)"
    fi
  ) || exit 1
done

print 'PASS: shell tooling, PATH, OpenTofu/uv completion, prompt, startup cache and DSM profile'
