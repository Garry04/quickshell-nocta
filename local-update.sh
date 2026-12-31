#!/usr/bin/env bash
# Keeps this machine on the newest version of this repo. Run daily by
# quickshell-nocta.timer; also after a Qt update, because quickshell has to be
# rebuilt for each Qt version. Builds in the background, then asks before
# installing (a notification; pacman needs your password). Never restarts the
# bar without that click.
#   local-update.sh          check, build if needed, ask
#   local-update.sh check    only say what it would do
#   local-update.sh install  build if needed and install without the notification
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
state=${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-nocta
build=${XDG_CACHE_HOME:-$HOME/.cache}/quickshell-nocta
name=illogical-impulse-quickshell-git
mkdir -p "$state" "$build"
exec 9>"$state/lock"; flock -n 9 || { echo "already running"; exit 0; }

git pull -q --ff-only || echo "could not pull, using the local copy" >&2
want=$(. ./PKGBUILD >/dev/null 2>&1; echo "$pkgver-$pkgrel")
have=$(pacman -Q "$name" 2>/dev/null | cut -d' ' -f2 || true)
qt=$(pacman -Q qt6-base qt6-declarative qt6-wayland | tr '\n' ' ')
builtqt=$(cat "$state/installed-qt" 2>/dev/null || true)

why=
if [[ $(vercmp "$want" "${have:-0}") -gt 0 ]]; then why="$have -> $want"
elif [[ $have == "$want" && -n $builtqt && $builtqt != "$qt" ]]; then why="rebuild for the new Qt"; fi
[[ $have == "$want" && -z $builtqt ]] && echo "$qt" >"$state/installed-qt"
if [[ -z $why ]]; then echo "up to date ($have)"; exit 0; fi
echo "$why"
[[ ${1:-} == check ]] && exit 0

pkg=$build/$name-$want-$(uname -m).pkg.tar.zst
if [[ ! -f $pkg || $(cat "$build/qt" 2>/dev/null) != "$qt" ]]; then
    rm -rf "$build/src" "$build/pkg"; rm -f "$build"/*.pkg.tar.zst "$build"/*.patch
    cp PKGBUILD ./*.patch ./*.hook "$build/"
    if ! (cd "$build" && env -u PKGDEST -u BUILDDIR nice -n 15 makepkg -f --nodeps >build.log 2>&1) \
        || ! ./smoke.sh "$build/pkg/$name/usr/bin/quickshell"; then
        notify-send -a Quickshell -u normal "Quickshell update failed to build" "Nothing was installed. Log: $build/build.log" || true
        exit 1
    fi
    echo "$qt" >"$build/qt"
    rm -rf "$build/src" "$build/pkg"
fi

a=install
[[ ${1:-} == install ]] || a=$(timeout 12h notify-send -a Quickshell -u normal -A install="Install and restart bar" \
    "Quickshell update ready" "$why. Built with your patches." || true)
[[ $a == install ]] || { echo "not installed, will ask again next time"; exit 0; }
pkexec pacman -U --noconfirm "$pkg"
echo "$qt" >"$state/installed-qt"

# keep the copy in the dotfiles (used by a fresh install) the same
qsb=$HOME/dotfiles/quickshell-build
if [[ -d $qsb ]]; then
    cp PKGBUILD ./*.patch "$qsb/"
    [[ -x $qsb/patch-dots-pkgbuild.sh ]] && "$qsb/patch-dots-pkgbuild.sh" || true
fi
# own session: the restart must not depend on this service staying alive
systemd-run --user --collect --quiet "$HOME/.config/hypr/scripts/qs_shell.sh" restart
