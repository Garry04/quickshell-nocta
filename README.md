# quickshell-patched

[Quickshell](https://quickshell.org) with a few patches, moved to every new upstream commit automatically.

| Patch | What it does |
|---|---|
| `monitorcrash.patch` | Fixes a crash when a hidden window or its monitor comes back. [Upstream #1442](https://github.com/quickshell-mirror/quickshell/pull/1442) by afonsojramos. Not needed from Qt 6.12.2 |
| `partialredraw.patch` | Tells the compositor which part of a window changed. [Upstream #1448](https://github.com/quickshell-mirror/quickshell/pull/1448) by bbedward, plus the 120 fps cap and a non-blocking GPU wait for NVIDIA |

The full patched source is on the [`source`](../../tree/source) branch.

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
systemctl --user link ~/quickshell-patched/quickshell-patched.service
systemctl --user enable --now ~/quickshell-patched/quickshell-patched.timer
```

Quickshell is LGPL-3.0, and so are these patches.
