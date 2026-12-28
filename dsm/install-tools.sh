#!/bin/sh
# Install everyday terminal tools without changing DSM or requiring a compiler.
set -eu

if [ "$(uname -s)" != Linux ] || [ "$(uname -m)" != x86_64 ]; then
  printf '%s\n' 'This installer requires x86-64 Linux.' >&2
  exit 1
fi

export PATH="$HOME/.local/bin:/usr/local/bin:/usr/local/sbin:/usr/syno/bin:$PATH"
bin="$HOME/.local/bin"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$bin"

install_tool() {
  name=$1 version=$2 url=$3 digest=$4 member=$5
  if [ -x "$bin/$name" ] && "$bin/$name" --version | grep -Fq "$version"; then
    printf '%s %s already installed\n' "$name" "$version"
    return
  fi
  archive="$work/$name.tar.gz"
  curl -fsSL --retry 3 "$url" -o "$archive"
  printf '%s  %s\n' "$digest" "$archive" | sha256sum -c -
  mkdir -p "$work/$name"
  tar -xzf "$archive" -C "$work/$name" "$member"
  if [ -e "$bin/$name" ]; then
    cp -p "$bin/$name" "$bin/$name.pets-backup"
  fi
  cp "$work/$name/$member" "$bin/$name.pets-new"
  chmod 755 "$bin/$name.pets-new"
  mv -f "$bin/$name.pets-new" "$bin/$name"
  printf 'Installed %s %s\n' "$name" "$version"
}

# SHA-256 values from the official GitHub release assets, not unverified scripts.
install_tool bat 0.27.0 \
  https://github.com/sharkdp/bat/releases/download/v0.27.0/bat-v0.27.0-x86_64-unknown-linux-musl.tar.gz \
  350b244087c555d316f82c3c2ee45e3273b4dac2530890be892452eb8aa3d22c \
  bat-v0.27.0-x86_64-unknown-linux-musl/bat
install_tool delta 0.25.0 \
  https://github.com/dandavison/delta/releases/download/0.25.0/delta-0.25.0-x86_64-unknown-linux-musl.tar.gz \
  40a419159a6edcc8f8e23cdb68c7cbc6bb3648410e3d0261f680894ce57e9960 \
  delta-0.25.0-x86_64-unknown-linux-musl/delta
install_tool eza 0.23.5 \
  https://github.com/eza-community/eza/releases/download/v0.23.5/eza_x86_64-unknown-linux-musl.tar.gz \
  e06eebab74b73d6b7d51a796a353824b001bea82df077706382e100815d28904 \
  ./eza
install_tool fzf 0.77.0 \
  https://github.com/junegunn/fzf/releases/download/v0.77.0/fzf-0.77.0-linux_amd64.tar.gz \
  20d43040c0e5f188a0c7b24590dd77b7a8ad511dadd37407312ecbdeb7a28831 \
  fzf
install_tool rg 16.0.0 \
  https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-x86_64-unknown-linux-musl.tar.gz \
  54268ab4643c00a290a29b0086066d64b3f56236dd805ec64629a86f9bd29fd0 \
  ripgrep-16.0.0-x86_64-unknown-linux-musl/rg
install_tool fd 10.5.2 \
  https://github.com/sharkdp/fd/releases/download/v10.5.2/fd-v10.5.2-x86_64-unknown-linux-musl.tar.gz \
  7e2d07fa2b8807642aaec67b7e2972a9fbe4db26fcb340a7372392db42b26694 \
  fd-v10.5.2-x86_64-unknown-linux-musl/fd

# Only initialize TPM; preserve the existing Powerlevel10k checkout.
git -C "$HOME/.dotfiles" submodule update --init tmux/plugins/tpm

# Vim's lightweight shared configuration uses the same theme and pane navigation.
plugins="$HOME/.vim/pack/dsm/start"
mkdir -p "$plugins" "$HOME/.vim/cache/undo" "$HOME/.vim/spell"
for plugin in sickill/vim-monokai christoomey/vim-tmux-navigator; do
  target="$plugins/${plugin##*/}"
  if [ ! -e "$target" ]; then
    git clone --depth 1 "https://github.com/$plugin.git" "$target"
  fi
done

if [ ! -f "$HOME/.vim/spell/en.utf-8.spl" ]; then
  curl -fsSL --retry 3 https://ftp.nluug.nl/pub/vim/runtime/spell/en.utf-8.spl -o "$work/en.utf-8.spl"
  printf '%s  %s\n' fecabdc949b6a39d32c0899fa2545eab25e63f2ed0a33c4ad1511426384d3070 "$work/en.utf-8.spl" | sha256sum -c -
  mv "$work/en.utf-8.spl" "$HOME/.vim/spell/en.utf-8.spl"
fi
