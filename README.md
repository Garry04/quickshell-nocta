# quickshell-nocta

[Quickshell](https://quickshell.org) with a few patches, moved to every new upstream commit automatically.

| Patch | What it does |
|---|---|
| `monitorcrash.patch` | Fixes a crash when a hidden window or its monitor comes back. [Upstream #1442](https://github.com/quickshell-mirror/quickshell/pull/1442) by afonsojramos. Not needed from Qt 6.12.2 |
| `partialredraw.patch` | Tells the compositor which part of a window changed. [Upstream #1448](https://github.com/quickshell-mirror/quickshell/pull/1448) by bbedward, plus a frame rate cap and a non-blocking GPU wait for NVIDIA |
| `diskcache.patch` | Keeps compiled QML on disk, for configs with `//@ pragma DiskCache`. [Upstream #1049](https://github.com/quickshell-mirror/quickshell/pull/1049) by bbedward |
| `rewatch.patch` | Fixes edits that didn't trigger a reload. [Upstream #1335](https://github.com/quickshell-mirror/quickshell/pull/1335) by Aeysol |
| `watchjs.patch` | Reloads when an imported `.js` file changes. [Upstream #1407](https://github.com/quickshell-mirror/quickshell/pull/1407) by Ybucaille |
| `notifimage.patch` | Handles broken notification images. [Upstream #1636](https://github.com/quickshell-mirror/quickshell/pull/1636) by FilipNowakowicz |
| `hyprsocket.patch` | Fixes a crash when Hyprland answers a request. [Upstream #1538](https://github.com/quickshell-mirror/quickshell/pull/1538) by LordMikkel |
| `hyprreconnect.patch` | Reconnects to Hyprland when its event connection drops, instead of freezing workspaces and windows. [Upstream #1560](https://github.com/quickshell-mirror/quickshell/pull/1560) by vaknin |
| `hyprtitles.patch` | No ghost entries for windows that never opened (Steam). [Upstream #1465](https://github.com/quickshell-mirror/quickshell/pull/1465) by immindich |
| `hyprghosts.patch` | No ghost entries for windows that just closed. [Upstream #1490](https://github.com/quickshell-mirror/quickshell/pull/1490) by samanyudas |
| `pwteardown.patch` | Fixes a crash when the PipeWire connection drops. [Upstream #1460](https://github.com/quickshell-mirror/quickshell/pull/1460) by DanteCpp |
| `pwerrors.patch` | An error on one audio device no longer drops all of them. [Upstream #1478](https://github.com/quickshell-mirror/quickshell/pull/1478) by GonzFC |
| `pwdefault.patch` | Finds the default speaker or microphone again after it is re-created (Bluetooth). [Upstream #1302](https://github.com/quickshell-mirror/quickshell/pull/1302) by TrafficDemotion |
| `btremove.patch` | Fixes a crash when a Bluetooth device is removed. [Upstream #1059](https://github.com/quickshell-mirror/quickshell/pull/1059) by andckadir |
| `trayowner.patch` | No duplicate tray icons after the tray service restarts. [Upstream #1554](https://github.com/quickshell-mirror/quickshell/pull/1554) by sujoshua |
| `trayrace.patch` | No dead tray icons from apps that quit while registering. [Upstream #1191](https://github.com/quickshell-mirror/quickshell/pull/1191) by diogochaves |
| `idletimeout.patch` | Idle detection keeps working after its timeout changes. [Upstream #1097](https://github.com/quickshell-mirror/quickshell/pull/1097) by voglster |
| `notifids.patch` | Notification ids aren't reused after a restart. [Upstream #1617](https://github.com/quickshell-mirror/quickshell/pull/1617) by faryvojnik |

The full patched source is on the [`source`](../../tree/source) branch.

## Performance

Measured on 2026-12-31 with one large real-world bar config, in a hidden Hyprland session with a virtual 240 Hz screen on an NVIDIA card.

"Before" is an older build with only a simple animation frame rate patch, **not stock Quickshell**, which hasn't been benchmarked.

| | Before | quickshell-nocta | Change |
|---|---|---|---|
| Config load at start | 2.57 s | **0.29 s** | about 9x faster |
| CPU, idle | 14% of a core | **11-12%** | about 14-21% less |
| CPU, opening pages | 26% of a core | **19-20%** | about 23-27% less |
| Most frames in one second, one surface | 241 | **120** | capped |
| Animation speed when set to 120 | 125 fps | **120 fps** | exact |

- The faster start needs `//@ pragma DiskCache` in the config, and a first run to fill the cache.
- Partial redraw depends on the window: two of the four busiest surfaces went from marking 100% of their area as changed to about 3%, while the busiest one still averages about 75%.
- The CPU numbers are from an earlier build the same day, before the non-blocking GPU wait and the last four patches were added.
- GPU use and memory were not measured.

## Settings

| Variable | Effect |
|---|---|
| `QS_ANIMATION_FPS_FILE=/path` | A file with the frame rate, read live. 10 to 500, 120 without a file. Needs `QSG_RENDER_LOOP=basic` |
| `QS_RENDER_CONTROL=1` | Turns on partial redraw (Wayland + OpenGL) |

## Install

```sh
makepkg -si
```

Rebuild after every Qt update, quickshell uses Qt's private API.

## How updates work

1. Every day `.github/workflows/update.yml` runs `update.sh`. If upstream changed, it puts the patches on top, builds, runs `smoke.sh` and pushes. If any of that fails nothing is pushed and an issue is opened.
2. `local-update.sh` pulls this repo, builds in the background and shows a notification with an install button. Turn it on with:

```sh
systemctl --user link ~/quickshell-nocta/quickshell-nocta.service
systemctl --user enable --now ~/quickshell-nocta/quickshell-nocta.timer
```

Quickshell is LGPL-3.0, and so are these patches.
