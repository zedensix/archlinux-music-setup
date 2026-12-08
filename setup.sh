#!/usr/bin/env bash
# Usage: ./setup.sh [plugin-installer.exe ...]
set -euo pipefail

wine_release="wine-9.21-staging-amd64-wow64"
wine_sha256="4e4697611a50b3b982609ed9f22f112f9e6dd3918f8acccb186f14172651c234"
wine_root="$HOME/.local/share/wine-audio"
wine_directory="$wine_root/$wine_release/bin"
prefix="$HOME/.wine-audio-921"
ilok_url="https://installers.ilok.com/iloklicensemanager/legacy/5_10/LicenseSupportInstallerWin64_v5.10.5_c55e8d80.zip"
ilok_sha256="51b575512f1c1973366b66241d56eafc0bd6cf2c6dbc850d929adea2a307442e"
plugin_directory="$prefix/drive_c/Program Files/Common Files/VST3"
launcher="$HOME/.local/share/applications/cockos-reaper.desktop"

fail() {
    echo "error: $*" >&2
    exit 1
}

[[ $EUID -ne 0 ]] || fail "run as your user, not root"
for installer in "$@"; do
    [[ -f $installer ]] || fail "no such installer: $installer"
done

temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT

sudo pacman -S --needed pipewire-jack yabridge yabridgectl winetricks reaper realtime-privileges unzip
if ! id -nG "$USER" | grep -qw realtime; then
    sudo usermod -aG realtime "$USER"
    echo "added to the realtime group: log out and back in once the script is done"
fi

if [[ ! -x $wine_directory/wine ]]; then
    curl -fL -o "$temporary/wine.tar.xz" \
        "https://github.com/Kron4ek/Wine-Builds/releases/download/9.21/$wine_release.tar.xz"
    echo "$wine_sha256  $temporary/wine.tar.xz" | sha256sum -c -
    mkdir -p "$wine_root"
    tar -xJf "$temporary/wine.tar.xz" -C "$wine_root"
fi

export PATH="$wine_directory:$PATH"
export WINE="$wine_directory/wine" WINESERVER="$wine_directory/wineserver"
export WINEPREFIX="$prefix" WINEDEBUG=-all

if [[ ! -f $prefix/system.reg ]]; then
    wineboot -u
    wineserver -w
fi
winetricks -q dxvk

if [[ ! -f "$prefix/drive_c/Program Files (x86)/iLok License Manager/iLok License Manager.exe" ]]; then
    curl -fL -o "$temporary/ilok.zip" "$ilok_url"
    echo "$ilok_sha256  $temporary/ilok.zip" | sha256sum -c -
    unzip -q "$temporary/ilok.zip" -d "$temporary/ilok"
    ilok_installer=$(find "$temporary/ilok" -name 'License Support Win64.exe' -print -quit)
    [[ -n $ilok_installer ]] || fail "'License Support Win64.exe' not found in the iLok archive"
    wine "$ilok_installer"
fi

failed=()
for installer in "$@"; do
    wine "$installer" || failed+=("$installer")
done

mkdir -p "$plugin_directory"
yabridgectl add "$plugin_directory"
yabridgectl sync --prune

if [[ -f $launcher ]] && ! grep -q "$wine_root" "$launcher"; then
    echo "warning: $launcher already exists and is not ours, left untouched" >&2
else
    mkdir -p "$(dirname "$launcher")"
    sed "s|^Exec=\"/usr/lib/REAPER/reaper\"|Exec=env WINELOADER=$wine_directory/wine PIPEWIRE_QUANTUM=128/48000 /usr/lib/REAPER/reaper|" \
        /usr/share/applications/cockos-reaper.desktop >"$launcher"
    grep -q "WINELOADER=" "$launcher" || fail "REAPER's Exec line changed, edit $launcher by hand"
fi

if ((${#failed[@]})); then
    printf 'installer failed or was cancelled: %s\n' "${failed[@]}" >&2
    exit 1
fi
echo "done: start REAPER from the application menu and rescan VST plugins"
