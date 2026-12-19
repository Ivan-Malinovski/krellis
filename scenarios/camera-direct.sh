#!/usr/bin/env bash
# A boxed selection must survive cancellation; map dragging changes position, not scale.
set -euo pipefail
exec >"$NEST_OUT/log.txt" 2>&1
export WAYLAND_DISPLAY=$NEST_SOCKET
unset DISPLAY
call() { qdbus6 org.kde.KWin /Krellis org.kde.kwin.KWin.KrellisEffect."$@"; }
clients=()
trap 'for pid in "${clients[@]}"; do kill "$pid" 2>/dev/null || true; done' EXIT
trap 'echo "FAIL direct manipulation at line $LINENO"; call dump' ERR
for n in A B C D; do
    alacritty --title "direct-$n" -e sleep 600 >/dev/null 2>&1 & clients+=("$!")
    sleep 1.1
done
cam() { call dump | awk '/^camera /{print $2,$3,$4,$5}'; }
escape() { call simKey 16777216 true; call simKey 16777216 false; }
call overview; sleep 1
exact=$((0x12000000)) # Meta + Shift
call simButton 390 260 true "$exact"
call simMotion 880 560
call simButton 880 560 false "$exact"; sleep 1
box=$(cam); echo "box $box"
awk '{exit !($1 > 0.21 && $1 < 0.29 && $3 > 0.45 && $3 < 0.55)}' <<<"$box"
call simButton 100 150 true "$exact"
call simMotion 750 550; escape
call simButton 750 550 false "$exact"; sleep 0.7
[[ $(cam) == "$box" ]]
echo 'PASS cancelling a rectangle preserves the exact middle pair'
call barHit 1100 680 | grep '^map:'
call simMiddleButton 1100 680 true
call simMotion 1130 680; sleep 0.3
pan=$(cam); echo "pan $pan"
awk '{exit !($1 > 0.32 && $3 > 0.45 && $3 < 0.55)}' <<<"$pan"
escape; call simMiddleButton 1130 680 false; sleep 0.6
[[ $(cam) == "$box" ]]
echo 'PASS middle-drag moves viewport without zooming and Escape restores it'
call simMiddleButton 1100 680 true
call simMotion 1130 680; call simMiddleButton 1130 680 false; sleep 0.6
[[ $(cam) == "$pan" ]]
echo 'PASS release keeps the new viewport'
