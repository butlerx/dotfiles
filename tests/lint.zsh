#!/usr/bin/env zsh
emulate -L zsh
setopt err_exit pipe_fail
root=${0:A:h:h}
cd "$root"
case ${1:-} in
'') fix=0 ;;
--fix) fix=1 ;;
*)
  print -u2 'Usage: zsh -df tests/lint.zsh [--fix]'; exit 2
  ;;
esac
export PATH="$root/node_modules/.bin:$HOME/.local/share/nvim/mason/bin:$HOME/.local/bin:$PATH"
for tool in prettier eslint stylua selene shfmt shellcheck vint tombi markdownlint stylelint nvim node tsc python3; do
  command -v "$tool" >/dev/null || {
    print -u2 "Required lint tool missing: $tool"; exit 1
  }
done
sandbox=$(mktemp -d)
trap 'command rm -rf -- "$sandbox"' EXIT
typeset -Ua lua pretty json js css markdown toml zsh shell python native custom
while IFS= read -r -d '' file; do
  [[ -f $file ]] || continue
  case $file in
  themes/* | powerlevel9k/* | tmux/plugins/* | node_modules/* | pi/agent/skills/* | pi/agent/agents/* | config/opencode/skills/* | weechat/python/* | weechat/perl/*) continue ;;
  *.png | *.svg | *.xpm | *.ttf | *.otf | *.spl | *.dat | *.pem | *.lock | package-lock.json | *pack-lock.json) continue ;;
  *.lua) lua+=("$file") ;;
  *.py) python+=("$file") ;;
  *.md)
    pretty+=("$file")
    markdown+=("$file")
    ;;
  *.json)
    pretty+=("$file")
    json+=("$file")
    ;;
  *.js | *.mjs)
    pretty+=("$file")
    js+=("$file")
    ;;
  *.css)
    pretty+=("$file")
    css+=("$file")
    ;;
  *.yaml | *.yml) pretty+=("$file") ;;
  *.toml) toml+=("$file") ;;
  *.zsh | zshrc) zsh+=("$file") ;;
  *.sh | xinitrc) shell+=("$file") ;;
  vimrc | *.plist) native+=("$file") ;;
  *) custom+=("$file") ;;
  esac
done < <(git ls-files -z --cached --others --exclude-standard)

run() {
  local label=$1
  shift
  if ! "$@" >"$sandbox/check.log" 2>&1; then
    print -u2 "FAIL: $label"
    command cat "$sandbox/check.log"
    return 1
  fi
  print "PASS: $label"
}
if ((fix)); then
  run StyLua stylua --config-path config/nvim/.stylua.toml --syntax LuaJit "${lua[@]}"
  run Prettier prettier --config prettierrc.mjs --write "${pretty[@]}"
  run 'Zsh format' shfmt -ln zsh -i 2 -w "${zsh[@]}"
  run 'shell format' shfmt -i 2 -w "${shell[@]}"
  run 'TOML format' tombi format --offline "${toml[@]}"
else
  run StyLua stylua --config-path config/nvim/.stylua.toml --syntax LuaJit --check "${lua[@]}"
  run Prettier prettier --config prettierrc.mjs --check "${pretty[@]}"
  run 'Zsh format' shfmt -ln zsh -i 2 -d "${zsh[@]}"
  run 'shell format' shfmt -i 2 -d "${shell[@]}"
  run 'TOML format' tombi format --offline --check "${toml[@]}"
fi
if ((${#python})); then
  for tool in ruff ty; do command -v "$tool" >/dev/null || {
    print -u2 "Required Python tool missing: $tool"; exit 1
  }; done
  if ((fix)); then run 'Python format' ruff format "${python[@]}"; else run 'Python format' ruff format --check "${python[@]}"; fi
  run 'Python lint' ruff check "${python[@]}"
  run 'Python types (ty)' ty check "${python[@]}"
  run 'custom config validator tests' python3 -m unittest discover -s tests -p test_config_text.py
fi
for file in "${native[@]}"; do
  type=vim
  [[ $file != *.plist ]] || type=xml
  output="$sandbox/${file:t}"
  run "native $type format: $file" env DOTFILES_FORMAT_FILE="$root/$file" DOTFILES_FORMAT_TYPE="$type" \
    DOTFILES_FORMAT_OUTPUT="$output" nvim --headless -u NONE -l tests/format_native.lua
  if ((fix)); then command cp "$output" "$file"; else command cmp -s "$file" "$output"; fi
done
for file in "${zsh[@]}" "${shell[@]}"; do zsh -n "$file"; done
run ShellCheck shellcheck "${shell[@]}"
run ESLint eslint "${js[@]}"
run 'WeeChat callback regression' node tests/weechat.test.mjs
run 'typed shared JS configs' tsc --allowJs --checkJs --noEmit --module nodenext --target ES2022 --skipLibCheck --types node eslint.config.mjs prettierrc.mjs
run CSS stylelint --config .stylelintrc.json "${css[@]}"
run Markdown markdownlint --config .markdownlint.json "${markdown[@]}"
run Vint vint -s vimrc
run 'TOML lint' tombi lint --offline "${toml[@]}"
(
  cd config/nvim
  run 'Neovim/test Lua lint' selene . ../../tests
)
(
  cd config/rex
  run 'Rex Lua lint' selene .
)
typeset -a text_args
text_args=()
((! fix)) || text_args+=(--fix)
run 'custom/generated text validation' python3 tests/check_config_text.py "${text_args[@]}" "${custom[@]}" package-lock.json config/nvim/nvim-pack-lock.json
run whitespace git diff --check HEAD
print "Checked: ${#lua} Lua, ${#pretty} Prettier, ${#zsh} Zsh, ${#shell} shell, ${#toml} TOML, ${#native} native-indent files"
print "NOTE: ${#custom} custom text files receive UTF-8/LF/newline and applicable INI checks, not application-specific semantic linting. Binary/vendor files are excluded; generated JSON is syntax-checked only."
