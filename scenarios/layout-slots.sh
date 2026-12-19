#!/usr/bin/env bash
# Restore tab membership and selection after floating a sibling and splitting the group.
set -euo pipefail
exec >"$NEST_OUT/log.txt" 2>&1
export WAYLAND_DISPLAY=$NEST_SOCKET
unset DISPLAY
call() { qdbus6 org.kde.KWin /Krellis org.kde.kwin.KWin.KrellisEffect."$@"; }
clients=()
trap 'for pid in "${clients[@]}"; do kill "$pid" 2>/dev/null || true; done' EXIT
trap 'echo "FAIL layout slot at line $LINENO"; call dump' ERR
for n in alpha beta gamma; do
    alacritty --class "layout-$n" --title "layout-$n" -e sleep 600 >/dev/null 2>&1 & clients+=("$!")
    sleep 1.4
done
commandSlot() {
    call togglePalette; sleep 0.3
    call simText ">$1 Layout 1"; sleep 0.3
    call dump | grep '^PROW >'
    call simKey 16777220 true; call simKey 16777220 false; sleep 0.9
}
call groupLeft; sleep 0.9
call dump | grep '^TAB .*layout-beta'
call toggleFloat 0; sleep 0.6
call toggleFloat 0; sleep 0.7
call dump | grep '^STRIP '
echo 'PASS floating sibling with live tab group'
commandSlot Save
test -s "$XDG_STATE_HOME/krellis/layout-1.json"
call splitTab; sleep 0.8
[[ $(call dump | grep -c '^STRIP ') == 0 ]]
commandSlot Load
call sessionStatus | grep 'matched 3 '
call dump | grep '^TAB .*layout-beta'
call dump | grep "^p[0-9]* .*layout-gamma"
echo 'PASS tab group and selected tab round-trip through commands'
