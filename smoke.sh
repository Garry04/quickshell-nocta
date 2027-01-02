#!/usr/bin/env bash
# Quick check of a built binary: loads a config and applies the fps file
# (999 has to end up as 500, 100 stays 100). Usage: smoke.sh path/to/quickshell
set -euo pipefail
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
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
for pair in "999 500" "100 100"; do
    read -r ask want <<<"$pair"
    echo "$ask" >"$d/fps"
    out=$(XDG_RUNTIME_DIR="$d" QT_QPA_PLATFORM=offscreen QSG_RENDER_LOOP=basic QS_RENDER_CONTROL=1 \
        QS_ANIMATION_FPS_FILE="$d/fps" timeout 20 "$1" -p "$d/shell.qml" 2>&1) || true
    grep -q 'Configuration Loaded' <<<"$out" || { echo "$out"; echo "config did not load"; exit 1; }
    grep -q "Animation rate: $want fps" <<<"$out" || { echo "$out"; echo "fps cap wrong, wanted $want"; exit 1; }
    t=$(grep -oE 'TICKS [0-9]+' <<<"$out" | cut -d' ' -f2)
    echo "ok: $t animation ticks in 2 s at $want fps"
    (( t > 0 && t <= want * 41 / 20 )) || { echo "animations run faster than $want fps"; exit 1; }
done
