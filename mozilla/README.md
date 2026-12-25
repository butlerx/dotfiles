# Firefox profile configuration

Startup preferences and profile stylesheets for Firefox on Linux and macOS.

## Files and behavior

- `firefox/butlerx.default/user.js` sets profile stylesheet support, tabs in the
  title bar and normal UI density.
- `chrome/userChrome.css` styles browser chrome, theme/gradient backgrounds and
  navigation controls.
- `chrome/userContent.css` styles home, new-tab and private-browsing pages.

Pets installs Firefox and links these files into the configured profile.

## Profile destinations

| Platform | Profile directory                                                          | Declarations                                |
| -------- | -------------------------------------------------------------------------- | ------------------------------------------- |
| Linux    | `~/.mozilla/firefox/butlerx.default/`                                      | `user.js` directives and `chrome/.petsfile` |
| macOS    | `~/Library/Application Support/Firefox/Profiles/mnq8doro.default-release/` | `user.js.petsfile` and `chrome.petsfile`    |

Use the profile listed in the declarations. For a different macOS profile, check
`profiles.ini` in `~/Library/Application Support/Firefox` and set both sidecar
destinations to its directory. Firefox must create/select the profile.

## Apply

```sh
pets sync
```

Restart Firefox to load `user.js` and the CSS. Browser-chrome selectors depend
on the Firefox version; inspect them when adjusting the appearance.
