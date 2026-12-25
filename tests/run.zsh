#!/usr/bin/env zsh
emulate -L zsh
setopt err_exit pipe_fail

root=${0:A:h:h}
cd "$root"
case ${1:-} in
'') integration=0 ;;
--integration) integration=1 ;;
*)
  print -u2 'Usage: zsh -df tests/run.zsh [--integration]'; exit 2
  ;;
esac
(($# <= 1)) || {
  print -u2 'Too many arguments'; exit 2
}
for tool in zsh nvim node git jq; do
  command -v "$tool" >/dev/null || {
    print -u2 "Required test tool missing: $tool"; exit 1
  }
done
sandbox=$(mktemp -d)
trap 'command rm -rf -- "$sandbox"' EXIT
export DOTFILES_TEST_ROOT="$root"

source "$root/tests/process.zsh"
run_checked() {
  local name=$1 log="$sandbox/${1:t}.log"
  shift
  if ! run_with_timeout 30 "$@" >"$log" 2>&1; then
    command cat "$log"
    return 1
  fi
  command cat "$log"
  command grep -q 'PASS:' "$log" || {
    print -u2 "Test exited without completing: $name"; return 1
  }
}

# Every default Neovim run has isolated state and uses -u NONE. Unit tests
# stub plugin/network boundaries; no installed plugins or network are needed.
unit_nvim() {
  run_checked "$1" env -u TMUX -u REX_BLOCK -u REX_SERVER -u REX_CLIENT -u SSH_TTY -u SSH_CONNECTION \
    XDG_CONFIG_HOME="$sandbox/config" XDG_DATA_HOME="$sandbox/data" \
    XDG_STATE_HOME="$sandbox/state" XDG_CACHE_HOME="$sandbox/cache" \
    nvim --headless -u NONE -l "$1"
}
if run_with_timeout 1 zsh -dfc 'while true; do :; done' >"$sandbox/timeout.log" 2>&1; then
  print -u2 'Timeout guard failed'; exit 1
else
  [[ $? == 124 ]] || {
    print -u2 'Unexpected timeout status'; exit 1
  }
fi
print 'PASS: external wall-clock timeout guard'
for file in zshrc zsh.d/*.zsh tests/*.zsh; do zsh -n "$file"; done
print 'PASS: Zsh syntax'
unit_nvim tests/lua_syntax.lua
run_checked tests/weechat.test.mjs node tests/weechat.test.mjs
for test in tests/shell.zsh tests/shell_helpers.zsh tests/agent_worktrees.zsh; do run_checked "$test" zsh -df "$test"; done
for test in tests/nvim_config.lua tests/nvim_lsp.lua tests/nvim_rex.lua tests/agent_terminal.lua tests/providers.lua; do
  unit_nvim "$test"
done

if ((integration)); then
  # Opt-in: use installed plugins and real config. This can install configured
  # parsers/tools, just like launching Neovim normally. Exercise VimEnter rather
  # than immediately quitting before no-file startup callbacks run.
  for mode in empty file buffers; do
    typeset -a args
    args=()
    [[ $mode == empty ]] || args+=("$root/config/nvim/init.lua")
    [[ $mode != buffers ]] || args+=('+Neotree buffers')
    result="$sandbox/startup-$mode.result"
    run_checked "startup-$mode" env PATH="$HOME/.local/bin:$PATH" XDG_CONFIG_HOME="$root/config" \
      DOTFILES_STARTUP_RESULT="$result" DOTFILES_STARTUP_NEOTREE_MODIFIED="$mode" \
      nvim --headless -u "$root/config/nvim/init.lua" \
      --cmd 'lua dofile(vim.env.DOTFILES_TEST_ROOT .. "/tests/nvim_startup.lua")' \
      "${args[@]}"
    [[ -f $result ]] || {
      print -u2 'Startup test exited without completing'; exit 1
    }
    IFS= read -r marker <"$result"
    [[ $marker == PASS ]] || {
      print -u2 "Startup test failed: $mode"; exit 1
    }
  done
fi
print 'PASS: all requested configuration tests'
