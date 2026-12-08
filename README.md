# Music on CachyOS

Windows guitar plugins (Neural DSP) in native REAPER, through Wine and yabridge.

Tested on 2026-12-09: CachyOS, KDE Wayland, NVIDIA GPU, Audient EVO16. Archetype Rabea X works in REAPER (activation and mouse input). Fortin Nameless Suite X, Mantra, Parallax X and Soldano SLO-100 X install and bridge, but were not tried one by one.

The script replays steps that were done by hand. It has not yet been run end to end on a fresh machine.

You need your own plugin installers and iLok licenses. Neural DSP does not support Linux.

## Install

1. Download the plugin installers.
2. Run the script with the installers you want (it downloads iLok License Support 5.10.5 itself):

   ```sh
   ./setup.sh ~/Downloads/"Archetype Rabea X v1.1.0.exe"
   ```

   - Pacman may ask to replace `jack2` with `pipewire-jack`: accept.
   - In the installers: keep the default paths, keep VST3 checked, do not reboot.
3. In REAPER, started **from the application menu**: set *Preferences > Audio > Device* to **JACK**, check that inputs and outputs are on your audio interface, then *Plug-ins > VST > Re-scan*.
4. Load a plugin and activate its iLok license.

The script can be run again, for example to add a plugin.

## iLok licenses

- A Wine prefix counts as a separate computer.
- Before deleting a prefix, deactivate its licenses in iLok License Manager.
- If no activation is left, deactivate one on your other machine.

## Choices and reasons

| Choice | Why |
|---|---|
| Portable Wine 9.21, for audio only | With Wine 11.23 and yabridge 5.1.1, clicks in plugin windows do nothing ([yabridge #382](https://github.com/robbert-vdh/yabridge/issues/382)). The system Wine stays untouched. |
| Official yabridge | `yabridge-wine10-git` crashed REAPER while loading Rabea (stack overflow on the Wine side). |
| Legacy iLok | The current installer fails its Windows version check (`0x80070643`). |
| `pipewire-jack` | Keeps JACK and PipeWire from fighting over the sound card. |
| Custom REAPER launcher | Gives yabridge the right Wine (`WINELOADER`) and sets the buffer size for REAPER only (`PIPEWIRE_QUANTUM`). |

## Troubleshooting

- **Clicks do nothing in a plugin**: REAPER was started without `WINELOADER`, for example by typing `reaper` in a terminal. Start it from the application menu.
- **Crackles**: set `PIPEWIRE_QUANTUM` to `256/48000` in `~/.local/share/applications/cockos-reaper.desktop`. Running the script again puts back 128.
- **Crash when loading a plugin**: start REAPER with the yabridge log:

  ```sh
  env WINELOADER="$HOME/.local/share/wine-audio/wine-9.21-staging-amd64-wow64/bin/wine" YABRIDGE_DEBUG_FILE=/tmp/yabridge.log YABRIDGE_DEBUG_LEVEL=1 reaper
  ```

- **After a system update**: `yabridge` follows pacman updates while Wine stays on 9.21. If the bridge breaks after an update, suspect that first.
- **Do not** open `~/.wine-audio-921` with the system Wine: it would upgrade the prefix.

## What does not work

- **SSL Download Manager 1.6.10**: it installs (when the installer is run with `WINEDLLOVERRIDES="powershell.exe="`), but the application exits on startup (`exit 3`). The script does not handle it. Untested idea: download the plugin installers from your SSL account on the web.
# archlinux-music-setup
# archlinux-music-setup
# archlinux-music-setup
