# pets: package=zsh
# pets: package=cargo:eza
# pets: package=bat
# pets: symlink=~/.zshrc

# Source .zprofile early for Homebrew PATH/env, if this machine has one.
[[ -r "$HOME/.zprofile" ]] && source "$HOME/.zprofile"

# Set up fpath before compinit — include Homebrew site-functions for mise, etc.
typeset -U fpath
fpath=(~/.dotfiles/zsh-completions $HOME/.docker/completions ${HOMEBREW_PREFIX:+$HOMEBREW_PREFIX/share/zsh/site-functions} $fpath)

# Recheck completion definitions every 24 hours. Zsh's glob qualifiers work
# on both macOS and Linux, without invoking date or platform-specific stat.
autoload -Uz compinit
typeset -a _zsh_compdump_fresh
_zsh_compdump_fresh=("$HOME"/.zcompdump(N.mh-24))
if ((${#_zsh_compdump_fresh})); then
  compinit -C
else
  compinit
fi
unset _zsh_compdump_fresh

for file in ${HOME}/.dotfiles/zsh.d/*.zsh; do
  # shellcheck disable=SC1091
  # shellcheck source=~/.dotfiles/zsh/*.zsh
  source "$file"
done
