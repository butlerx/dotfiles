#!/usr/bin/env zsh

# macOS native extension builds may need an explicit architecture.
if [[ "$OSTYPE" == darwin* ]]; then
  export ARCHFLAGS="-arch $(uname -m)"
fi
# Do not derive GPG_TTY from zsh's $TTY here. .zshenv already does the right thing
# (export GPG_TTY=$(tty)); this line ran after it and clobbered the good value. $TTY
# is empty whenever zsh has no controlling terminal, so the clobber exported an empty
# GPG_TTY, gpg-agent received ttyname="", and pinentry died with:
#   gpg: signing failed: Inappropriate ioctl for device
# $(tty) is unconditionally correct. The second line matters because gpg-agent
# outlives the login session: reconnect over SSH and you get a new /dev/pts/N while
# the agent is still holding the previous one. updatestartuptty hands it the current.
export GPG_TTY=$(tty)
gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
export LESS='--ignore-case --raw-control-chars'
export PAGER='bat'
export EDITOR='nvim'
# pets defaults its config dir to ~/pets, which does not exist here; the
# configs live in this repo. 0.5.1+ reads PETS_DIR, so plain `pets` works.
export PETS_DIR="$HOME/.dotfiles"

# CTAGS Sorting in VIM/Emacs is better behaved with this in place
export LC_COLLATE=C
export LANG="en_US.UTF-8"

# Keep the Go workspace and system Go installation available.
export GOPATH="$HOME"/go
export GOBIN="$HOME"/.local/bin # Pets' Go tools share uv's executable directory.

# mise owns Node versions, including projects that still use .nvmrc or
# .node-version. Its activation hook handles directory changes; no wrappers.
export MISE_IDIOMATIC_VERSION_FILE_ENABLE_TOOLS=node

# uv/mise installers use ~/.local/bin. Preserve inherited paths, but avoid
# duplicates when this file is sourced again. mise activation runs last.
typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/.cargo/bin" /usr/local/go/bin $path /usr/local/bin "$GOPATH/bin")

export BAT_THEME="Monokai Extended"
export BAT_PAGER="less -RF"
export ANSIBLE_COW_SELECTION=random

# Cross-platform tool hooks
(($+commands[direnv])) && eval "$(direnv hook zsh)"
(($+commands[mise])) && eval "$(mise activate zsh)"
