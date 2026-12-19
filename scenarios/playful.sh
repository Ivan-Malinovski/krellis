#!/usr/bin/env bash
# A two-tile flip should animate without a stream of intermediate client resizes.
set -euo pipefail
exec >"$NEST_OUT/log.txt" 2>&1
export WAYLAND_DISPLAY=$NEST_SOCKET
unset DISPLAY
call() { qdbus6 org.kde.KWin /Krellis org.kde.kwin.KWin.KrellisEffect."$@"; }
clients=()
trap 'for pid in "${clients[@]}"; do kill "$pid" 2>/dev/null || true; done' EXIT
trap 'echo "FAIL playful at line $LINENO"; call dump' ERR
call version
call dump | grep '^ANIMATION profile playful .*glide 1'
for n in A B; do
    alacritty --title "playful-$n" -e sleep 600 >/dev/null 2>&1 & clients+=("$!")
    sleep 1.3
done
snapshot() {
    call dump | awk '/^NATIVE-REQUESTS /{count=$2} /playful-A. screen /{split($5, wh, "x")} END{print count, wh[1], wh[2]}'
}
read -r initial w h < <(snapshot)
call flipActive
sleep .55
read -r final fw fh < <(snapshot)
echo "flip: ${w}x$h -> ${fw}x$fh, $((final-initial)) native requests"
awk -v fw="$fw" -v w="$w" -v fh="$fh" -v h="$h" 'BEGIN {exit !(fw > w && fh < h)}'
((final - initial == 2))
echo 'PASS flip sends one native resize per window'
call flipActive
sleep .06
call flipActive
sleep .6
read -r reversed rw rh < <(snapshot)
[[ $rw == "$fw" && $rh == "$fh" ]]
((reversed - final <= 4))
echo 'PASS interrupted flip returns to its destination without intermediate resizes'
