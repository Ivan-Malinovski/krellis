#!/usr/bin/env bash
# A tiled window that goes fullscreen later (a video in Brave) covers the whole output, drawn untransformed, and gets its tile back.
exec >"$NEST_OUT/log.txt" 2>&1
export WAYLAND_DISPLAY=$NEST_SOCKET; unset DISPLAY
set -e
call() { qdbus6 org.kde.KWin /Krellis org.kde.kwin.KWin.KrellisEffect."$@"; }
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; fi; }
row() { call dump | grep "^$1 " | head -1; }
c++ -fPIC "$KRELLIS_ROOT/scenarios/damage-client.cpp" -o "$NEST_WORK/damage-client" $(pkg-config --cflags --libs Qt6Widgets)
c++ -std=c++20 -fPIC "$KRELLIS_ROOT/scenarios/pointer-driver.cpp" -o "$NEST_WORK/pointer-driver" $(pkg-config --cflags --libs KWaylandClient wayland-client)
for n in A B C; do
    "$NEST_WORK/damage-client" "win-$n" steelblue >"$NEST_OUT/client-$n.txt" 2>&1 &
    sleep 2
done
trap 'pkill -P "$$" -x damage-client || true' EXIT
sleep 1
echo "--- tiled"; call dump | grep -E "^camera|^p[0-9]"
before=$(row p2)
setfull() {
cat >"$NEST_WORK/full.js" <<JS
for (const w of workspace.windowList()) {
    if (w.caption !== 'win-B') continue;
    if ($1) workspace.activeWindow = w;
    w.fullScreen = $1;
}
JS
n=$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$NEST_WORK/full.js" full$1$RANDOM)
qdbus6 org.kde.KWin /Scripting/Script$n org.kde.kwin.Script.run >/dev/null
}
setfull true
sleep 2
echo "--- fullscreen"; call dump | grep -E "^camera|^p[0-9]"
sleep 2; "$KRELLIS_ROOT/tools/shot" fullscreen >/dev/null 2>&1 || true
# Frame and drawn size must both be the output (1280x800).
after=$(row p2)
echo "$after" | grep -q "frame 0.0,0.0 1280[.0]*x800" && echo "PASS B's frame is the output" || echo "FAIL B's frame is not the output: $after"
# The old bug: the frame was right, but the effect still painted it scaled into its tile.
echo "$after" | grep -q " drawn " && echo "FAIL B is still painted through the canvas: $after" || echo "PASS B is painted untransformed"
printf 'move 640 400\ndown\nup\nquit\n' | "$NEST_WORK/pointer-driver"
sleep 1
check "B receives the fullscreen click" "$(grep -c '^CLICK ' "$NEST_OUT/client-B.txt" || true)" 1
check "B receives the fullscreen release" "$(grep -c '^RELEASE ' "$NEST_OUT/client-B.txt" || true)" 1
check "Neither covered window receives a click" "$(grep -hc '^CLICK ' "$NEST_OUT"/client-{A,C}.txt || true)" "$(printf '0\n0')"
setfull false
sleep 2
echo "--- restored"; call dump | grep -E "^camera|^p[0-9]"
check "B has its tile back" "$(row p2)" "$before"
"$KRELLIS_ROOT/tools/shot" restored >/dev/null 2>&1 || true
