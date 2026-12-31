#!/usr/bin/env bash
# Quick check of a built binary: loads a config and applies the fps file
# (999 has to end up as 120). Usage: smoke.sh path/to/quickshell
set -euo pipefail
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
echo 999 >"$d/fps"
cat >"$d/shell.qml" <<'Q'
import Quickshell
import QtQuick
ShellRoot {
  property int n: 0
  FrameAnimation { running: true; onTriggered: parent.n++ }
  Timer { interval: 2000; running: true; onTriggered: { console.log("TICKS " + parent.n); Qt.quit() } }
}
Q
sed -i 's/ShellRoot {/ShellRoot { id: root/; s/parent\.n/root.n/g' "$d/shell.qml"
out=$(XDG_RUNTIME_DIR="$d" QT_QPA_PLATFORM=offscreen QSG_RENDER_LOOP=basic QS_RENDER_CONTROL=1 \
    QS_ANIMATION_FPS_FILE="$d/fps" timeout 20 "$1" -p "$d/shell.qml" 2>&1) || true
grep -q 'Configuration Loaded' <<<"$out" || { echo "$out"; echo "config did not load"; exit 1; }
grep -q 'Animation rate: 120 fps' <<<"$out" || { echo "$out"; echo "fps cap missing"; exit 1; }
t=$(grep -oE 'TICKS [0-9]+' <<<"$out" | cut -d' ' -f2)
echo "ok: $t animation ticks in 2 s"
(( t > 0 && t <= 246 )) || { echo "animations run faster than 120 fps"; exit 1; }
