#!/bin/sh
# pets: destfile=~/.config/rex/appearance.sh
# pets: when=os:macos
# pets: post=/bin/sh -c /bin/sh<"$HOME/.config/rex/appearance.sh"

set -eu

# Only portable preferences belong here. Keep access, devices, hosts and
# runtime state out of the repo. Use --check to compare without writing.
case "${1:-}" in
    ""|--check) ;;
    *) echo "Usage: sh appearance.sh [--check]" >&2; exit 2 ;;
esac
mode=${1:-apply}
drift=0
domain=com.superlogical.rex
set_preference() {
    case "$1" in
        rex.*) key=$1 ;;
        *) key="Workspace.$1" ;;
    esac
    current=$(defaults read "$domain" "$key" 2>/dev/null || echo '<unset>')
    [ "$current" != "$3" ] || return 0
    if [ "$mode" = --check ]; then
        printf '%s: saved %s, local %s\n' "$key" "$3" "$current"
        drift=1
    else
        defaults write "$domain" "$key" "$2" "$3"
    fi
}

set_preference rex.developer-mode-enabled -bool 1
set_preference rex.agents.names-sessions -bool 0
set_preference experiments.usesNewQuickSwitcher -bool 1
set_preference experiments.reflectsHighlightedEdges -bool 1

# Appearance and terminal
set_preference experiments.isAdvancedAppearanceEnabled -bool 1
set_preference usesAdvancedCustomization -bool 1
set_preference usesInactiveWindowStyles -bool 0
set_preference windowTransparencyPercent -int 30
set_preference windowBlurPercent -int 0
set_preference appIcon -string shell
set_preference interfaceStyle -string blendTheme
set_preference lightThemeID -string merino-light
set_preference terminalFontName -string "Hack NFM"
set_preference terminalFontPointSize -float 13
set_preference terminalUseThemePalette -bool 1

# Panes
set_preference focusFollowsMouse -bool 1
set_preference inactivePaneContentOpacity -float 1
set_preference inactivePaneSurfaceOpacity -float 1
set_preference paneDensity -string comfortable
set_preference prefersSampledPaneRim -bool 1
set_preference showsActivePaneBorder -bool 0
set_preference showsSpecularHighlights -bool 0
set_preference usesPaneGlass -bool 1

# Tabs, sidebar and toolbar
set_preference activityGrouping -string priority
set_preference shellIconTheme -string themedAlt
set_preference sidebarCollapsed -bool 0
set_preference sidebarPosition -string left
set_preference sidebarShowsActivity -bool 0
set_preference tabBarEdge -string top
set_preference tabIconCount -int 3
set_preference tabIconTintMode -string off
set_preference tabStyle -string vertical
set_preference tabsFillAvailableSpace -bool 0
set_preference toolbarBehavior -string alwaysShow

# Rex assigns each imported theme a local ID. Reuse it without copying the
# full theme library (or another Mac's preferences) into the dotfiles.
theme="Monokai Soda"
sync_dark_theme() {
    command -v jq >/dev/null || return 1
    themes=$(defaults export "$domain" - |
        plutil -extract 'Workspace\.customThemes' raw - 2>/dev/null |
        base64 -D)
    if [ -n "$themes" ]; then
        id=$(printf '%s' "$themes" | jq -r --arg name "$theme" \
            'first(.[] | select(.name == $name and .appearance == "dark") | .id) // empty') || return 1
        if [ -n "$id" ]; then
            set_preference darkThemeID -string "$id" || return 1
            return 0
        fi
    fi

    [ "$mode" != --check ] || return 1
    # On a fresh install Pets may not have linked the palette yet.
    path="$HOME/.config/ghostty/themes/$theme"
    [ -f "$path" ] || path="${PETS_DIR:-$HOME/.dotfiles}/config/ghostty/themes/$theme"
    [ -f "$path" ] && command -v rex >/dev/null || return 1
    client=$(rex --autostart=false client ls --json | jq -er '
        [.clients[] | select(.info.kind == "app" and .info.platform == "macos"
            and .principal.transport == "unix")] | select(length == 1) | .[0].client_id') || return 1
    rex -C "$client" do client.theme.import "path=$path"
}

if ! sync_dark_theme; then
    if [ "$mode" = --check ]; then
        echo "Cannot verify $theme. Check jq and the imported themes in Rex." >&2
        exit 1
    fi
    echo "Rex: choose Sync Theme from Ghostty in the command palette to import $theme." >&2
fi
exit "$drift"
