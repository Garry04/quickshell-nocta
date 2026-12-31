# quickshell-nocta

[Quickshell](https://quickshell.org) with a few patches, moved to every new upstream commit automatically.

| Patch | What it does |
|---|---|
| `monitorcrash.patch` | Fixes a crash when a hidden window or its monitor comes back. [Upstream #1442](https://github.com/quickshell-mirror/quickshell/pull/1442) by afonsojramos. Not needed from Qt 6.12.2 |
| `partialredraw.patch` | Tells the compositor which part of a window changed. [Upstream #1448](https://github.com/quickshell-mirror/quickshell/pull/1448) by bbedward, plus the 120 fps cap and a non-blocking GPU wait for NVIDIA |
| `diskcache.patch` | Keeps compiled QML on disk, for configs with `//@ pragma DiskCache`. [Upstream #1049](https://github.com/quickshell-mirror/quickshell/pull/1049) by bbedward |
| `rewatch.patch` | Fixes edits that didn't trigger a reload. [Upstream #1335](https://github.com/quickshell-mirror/quickshell/pull/1335) by Aeysol |
| `watchjs.patch` | Reloads when an imported `.js` file changes. [Upstream #1407](https://github.com/quickshell-mirror/quickshell/pull/1407) by Ybucaille |
| `notifimage.patch` | Handles broken notification images. [Upstream #1636](https://github.com/quickshell-mirror/quickshell/pull/1636) by FilipNowakowicz |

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
| `QS_ANIMATION_FPS_FILE=/path` | A file with the frame rate, read live. Never goes above 120. Needs `QSG_RENDER_LOOP=basic` |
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
