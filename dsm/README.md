# Synology DSM profile

Use Pets 0.7.4+ and its static `x86_64-unknown-linux-musl` release on the DS218+
(`10.0.0.57`, hostname `hephaestus`). The profile uses the existing Entware
installation for `less`; Cargo and other development toolchains are not
required.

This terminal-focused profile reuses the shared Zsh, Git, Git ignore, tmux and
Vim configurations, including Powerlevel10k, Monokai colours and pane
navigation. It uses the existing native `zsh-static`, `git` and `synocli-net`
packages. Checksum-verified static binaries provide eza, bat, Delta, fzf,
ripgrep and fd; Entware provides `less`. Configurations are symlinks or thin
`source`/`include` wrappers, not copies of the shared settings. Agents,
language/build toolchains, desktop applications and SSH settings are left alone.

Vim is the lightweight editor on this box; the full Neovim development setup is
not provisioned. Where `less` is missing, bat and Delta use DSM's native `more`.
The shared shell retains its normal aliases and uses `vim` as the editor when
Neovim is unavailable.

**Do not sync the repository root on DSM.** DSM also matches `when=os:linux`, so
the full configuration would install desktop packages, run systemd hooks and
provision the workstation's npm/Python/editor/agent toolchains. Pets has no
files-only flag, and repository-level resources cannot have platform conditions.

## Install Pets

Run as your normal DSM user, not root:

```sh
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/local/sbin:/usr/syno/bin:/opt/bin:/opt/sbin:$PATH"
version=0.7.4
asset=pets-x86_64-unknown-linux-musl.tar.gz
base="https://github.com/butlerx/pets-configurator/releases/download/v$version"
work=$(mktemp -d)
curl -fSL "$base/$asset" -o "$work/$asset"
curl -fSL "$base/$asset.sha256" -o "$work/$asset.sha256"
(cd "$work" && sha256sum -c "$asset.sha256" && tar -xzf "$asset")
mkdir -p "$HOME/.local/bin"
cp "$work/pets" "$HOME/.local/bin/pets"
chmod 755 "$HOME/.local/bin/pets"
pets --version
```

Check the [releases](https://github.com/butlerx/pets-configurator/releases)
before changing the pinned version. Do not use the GNU/glibc binary on older DSM
libc.

## Sync and check

The shared checkout must be at `~/.dotfiles`. Install the everyday tools first;
the script is idempotent, checks release archive hashes, initializes only the
TPM submodule, and installs Vim's Monokai/pane-navigation plugins:

```sh
sh "$HOME/.dotfiles/dsm/install-tools.sh"
sudo /opt/bin/opkg install less
```

Pets queries Entware packages as the normal user. Its default public feed
configuration (`/opt/etc/opkg.conf`) and installed-package registry
(`/opt/lib/opkg/status`) must be readable. An installer run with a restrictive
umask may create them as root-only; for the default public configuration, use:

```sh
sudo chmod 644 /opt/etc/opkg.conf /opt/lib/opkg/status
```

Do not expose a custom feed configuration containing credentials. Entware
boot-time mounting is managed separately; this profile does not change it.

Use this profile explicitly for the first sync, leaving Pets' default backups
enabled:

```sh
pets --conf-dir "$HOME/.dotfiles/dsm" --dry-run sync
pets --conf-dir "$HOME/.dotfiles/dsm" sync
pets --conf-dir "$HOME/.dotfiles/dsm" --check sync
```

The managed `~/.profile` exposes user-local and Package Center commands, exports
`PETS_DIR=~/.dotfiles/dsm`, and starts Zsh only for interactive terminal logins.
The DSM Zsh wrapper also selects this profile, so subsequent interactive
sessions can run plain `pets sync` safely. The account's DSM login shell is not
changed.

Non-interactive SSH commands do not read `~/.profile`; source it explicitly:

```sh
ssh 10.0.0.57 '. "$HOME/.profile"; pets --check sync'
```

Zsh's completion security check requires the checkout and completion directories
not to be group/world writable. If an old SMB-created checkout has broad
permissions, remove write access from those directories rather than disabling
`compaudit`:

```sh
chmod go-w "$HOME/.dotfiles" "$HOME/.dotfiles/zsh-completions" \
  "$HOME/.dotfiles/dsm" "$HOME/.dotfiles/dsm/completions"
```

Install tmux's plugins from a running tmux session with `Ctrl+A I`. The profile
sets its default shell to the native Zsh executable and otherwise loads the
shared tmux configuration unchanged.

Native package installation needs administrator access if `zsh-static`, `git`,
`synocli-net` or Entware's `less` is missing. Subsequent syncs need no sudo when
those packages are installed and Entware's public metadata is readable. No
Package Center feeds, DSM services, login-shell settings or SSH configuration
are modified by this profile.
