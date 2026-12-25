# Named hooks coexist with mise, direnv and any user-defined prompt hooks.
_dotfiles_set_title() {
  [[ -t 1 ]] || return 0
  printf '\033]%s;%s\007' "$1" "$2"
}

_dotfiles_title_precmd() {
  local cwd=${PWD//[[:cntrl:]]/}
  _dotfiles_set_title 2 "$cwd"
  _dotfiles_set_title 1 "${cwd:h:t}/${cwd:t}"
}

_dotfiles_title_preexec() {
  local command=${1//[[:cntrl:]]/}
  local dir=${${PWD:t}//[[:cntrl:]]/}
  _dotfiles_set_title 1 "$dir: $command"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _dotfiles_title_precmd
add-zsh-hook preexec _dotfiles_title_preexec
