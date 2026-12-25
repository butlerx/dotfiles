# WeeChat configuration

WeeChat settings, server definitions, relay configuration and scripts. Pets
installs WeeChat and links this directory to `~/.weechat`.

## Configuration

| Files/directories                                                 | Function                                             |
| ----------------------------------------------------------------- | ---------------------------------------------------- |
| `weechat.conf`                                                    | Core behavior, layouts, bars, colors and keybindings |
| `irc.conf`, `alias.conf`, `charset.conf`                          | IRC servers, aliases and character handling          |
| `buflist.conf`, `buffers.conf`, sorting/buffer configs            | Buffer display and organization                      |
| `relay.conf`, `sec.conf`                                          | Relay settings and secure-data references            |
| `plugins.conf`, language configs, `script.conf`                   | Plugin/script settings                               |
| `python/`, `perl/`, `javascript/`                                 | Local scripts and language-specific autoload entries |
| `logger.conf`, `spell.conf`, `trigger.conf`, other plugin configs | Logging, spelling, triggers and plugin behavior      |

Python autoload scripts provide sorting, buffer management, grep/search,
corrections, nick coloring, emoji/media helpers and vi-mode controls. Perl
autoload entries provide command indication and multiline input. Other scripts
can be loaded through their language plugin when needed.

## Use

```sh
pets sync
weechat -d ~/.weechat
```

Use `/set` and `/fset` for live settings and the language/script commands to
manage scripts. Configuration and layouts save on exit. Because the directory is
symlinked, those writes update repository files.

The configuration enables a TLS relay on port **9001**. Supply the password
referenced by `${sec.data.relay}` and the certificate at
`~/.weechat/ssl/relay.pem`. Server credentials and external-script service
requirements are configured locally.

## Runtime files

Chat logs under `logs/`, the script repository index under `script/`, and PEM
files are gitignored. Configuration files remain tracked. Inspect configuration
changes with Git after adjusting settings in WeeChat.
