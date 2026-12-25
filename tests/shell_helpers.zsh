#!/usr/bin/env zsh
# Run from the repository root: zsh -df tests/shell_helpers.zsh
repo=${0:A:h:h}
sandbox=$(mktemp -d) || exit 1
trap 'command rm -rf -- "$sandbox"' EXIT
export HOME="$sandbox/home" PATH="$sandbox/bin:/usr/bin:/bin"
command mkdir -p "$HOME" "$sandbox/bin" "$sandbox/project with spaces"
fail() {
  print -u2 -r -- "FAIL: $*"; exit 1
}
IS_MAC=0 IS_LINUX=1
source "$repo/zsh.d/08-aliases.zsh"
source "$repo/zsh.d/09-functions.zsh"

# Any accidental use of the interactive cat alias must fail loudly.
print -r -- '#!/bin/sh
exit 91' >"$sandbox/bin/bat"
command chmod +x "$sandbox/bin/bat"
(
  cd "$sandbox/project with spaces" || exit 1
  s
  cd / || exit 1
  i || fail "saved directory uses the interactive cat alias"
  [[ $PWD == "$sandbox/project with spaces" ]] || fail "saved directory with spaces"
) || exit 1

export TEST_BINARY="$sandbox/binary" TEST_ENCRYPT_MODE=ok
printf '\000\377payload\n' >"$TEST_BINARY"
print -r -- '#!/bin/sh
[ "$TEST_ENCRYPT_MODE" != fail ] || exit 23
out=""
while [ "$#" -gt 0 ]; do
  if [ "$1" = -o ]; then shift; out="$1"; fi
  shift
done
if [ -z "$out" ]; then
  /bin/cat "$TEST_BINARY"
elif [ "$TEST_ENCRYPT_MODE" != empty ]; then
  printf ciphertext > "$out"
fi' >"$sandbox/bin/keybase"
print -r -- '#!/bin/sh
[ "$TEST_ENCRYPT_MODE" != fail ] || exit 23
for arg do file="$arg"; done
[ "$TEST_ENCRYPT_MODE" = empty ] || printf ciphertext > "$file.gpg"' >"$sandbox/bin/gpg"
command chmod +x "$sandbox/bin/keybase" "$sandbox/bin/gpg"
rehash
(
  send() { :; } # Never upload fixture data.
  transfer -e fixture-recipient "$TEST_BINARY"
) >"$sandbox/transferred"
command cmp -s "$TEST_BINARY" "$sandbox/transferred" || fail "binary output was altered by cat=bat"

# Encryption must never delete an original after a failed/empty result.
for helper in encrypt gpgEncrypt; do
  for mode in fail empty ok; do
    export TEST_ENCRYPT_MODE=$mode
    file="$sandbox/$helper $mode"
    command cp "$TEST_BINARY" "$file"
    "$helper" "$file"
    result=$?
    if [[ $mode == ok ]]; then
      ((result == 0)) && [[ ! -e $file ]] || fail "$helper successful cleanup"
    else
      ((result != 0)) && [[ -f $file ]] || fail "$helper deleted original after $mode"
      command cmp -s "$TEST_BINARY" "$file" || fail "$helper corrupted original after $mode"
    fi
  done
  "$helper" "$sandbox/project with spaces"
  [[ $? != 0 && -d "$sandbox/project with spaces" ]] || fail "$helper accepted a directory"
done

export TEST_DF_LOG="$sandbox/df.log"
print -r -- '#!/bin/sh
[ "$TEST_DF_FAIL" != yes ] || exit 7
printf "%s\n" "$@" > "$TEST_DF_LOG"
printf "%s\n" "Filesystem 1024-blocks Used Available Capacity Mounted on" "fixture 100 10 90 10% /"' >"$sandbox/bin/df"
for tool in ip ifconfig bunzip2 hdiutil; do
  print -r -- "#!/bin/sh
printf '%s\\n' '$tool' \"\$@\"" >"$sandbox/bin/$tool"
done
command chmod +x "$sandbox/bin/df" "$sandbox/bin/ip" "$sandbox/bin/ifconfig" "$sandbox/bin/bunzip2" "$sandbox/bin/hdiutil"
rehash
[[ $(diskUsed) == 'Percent used: 10%' ]] || fail "portable disk usage"
[[ $(command cat "$TEST_DF_LOG") == $'-P\n/' ]] || fail "disk usage default target"
diskUsed "$sandbox/project with spaces" >/dev/null
[[ $(command cat "$TEST_DF_LOG") == $'-P\n'"$sandbox/project with spaces" ]] || fail "disk target with spaces"
TEST_DF_FAIL=yes diskUsed >/dev/null
[[ $? == 7 ]] || fail "disk failure status was lost"
[[ $(myip) == $'ip\n-brief\naddress' ]] || fail "Linux network helper"
command rm "$sandbox/bin/ip"
rehash
(
  path=("$sandbox/bin")
  rehash
  [[ $(myip) == ifconfig ]] || fail "network helper fallback"
) || exit 1
(
  path=("$sandbox/no-tools")
  rehash
  myip >/dev/null 2>&1
  [[ $? == 127 ]] || fail "missing network tools should be explicit"
) || exit 1
command touch "$sandbox/archive.bz2" "$sandbox/archive.dmg"
[[ $(ex "$sandbox/archive.bz2") == $'bunzip2\n'"$sandbox/archive.bz2" ]] || fail "bzip2 executable typo"
[[ $(ex "$sandbox/archive.dmg") == $'hdiutil\nmount\n'"$sandbox/archive.dmg" ]] || fail "disk-image executable typo"

# Hook registration must coexist with other hooks and be idempotent.
precmd() { :; }
preexec() { :; }
old_precmd=$functions[precmd] old_preexec=$functions[preexec]
source "$repo/zsh.d/15-hooks.zsh"
source "$repo/zsh.d/15-hooks.zsh"
[[ $functions[precmd] == "$old_precmd" && $functions[preexec] == "$old_preexec" ]] || fail "title hooks replaced user hooks"
for kind in precmd preexec; do
  array="${kind}_functions"
  count=0
  for hook in ${(P)array}; do
    [[ $hook != "_dotfiles_title_$kind" ]] || ((count += 1))
  done
  ((count == 1)) || fail "duplicate title hook: $kind"
done
[[ -z $(_dotfiles_set_title 1 test) ]] || fail "title output leaked to a non-TTY"
typeset -a title_calls
_dotfiles_set_title() { title_calls+=("$1" "$2"); }
_dotfiles_title_preexec $'printf "%s"\n\e[31m\a'
[[ ${(j:|:)title_calls} == *'printf "%s"[31m'* ]] || fail "title command/control characters"
[[ ${(j:|:)title_calls} != *[[:cntrl:]]* ]] || fail "control characters leaked into title"
_dotfiles_title_precmd
((${title_calls[(Ie)2]} && ${title_calls[(Ie)$PWD]})) || fail "prompt window title"

# Exercise the fallback prompt without reading data through bat.
print -r -- sandbox-host >"$HOME/.box-name"
(
  cd "$sandbox" || exit 1
  VIRTUAL_ENV="$sandbox/uv-venv"
  source "$repo/zsh.d/14-prompt.zsh"
  [[ $(box_name) == sandbox-host ]] || fail "fallback prompt"
  [[ $RPROMPT == *uv-venv* ]] || fail "uv venv indicator in fallback prompt"
) || exit 1
print 'PASS: shell title hooks, safe file helpers, binary output, portable network/disk helpers and fallback prompt'
