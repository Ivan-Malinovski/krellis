#!/usr/bin/env bash
# NEST_OUTPUTS=2. A completed transfer must not aspect-fit subsequent keyboard swaps.
set -euo pipefail
exec >"$NEST_OUT/log.txt" 2>&1
[[ $NEST_SOCKET == krellis-test-* && $NEST_OUTPUTS == 2 ]]
export WAYLAND_DISPLAY=$NEST_SOCKET
unset DISPLAY
call() { qdbus6 org.kde.KWin /Krellis org.kde.kwin.KWin.KrellisEffect."$@"; }
clients=()
trap 'for pid in "${clients[@]}"; do kill "$pid" 2>/dev/null || true; done' EXIT
trap 'echo "FAIL cross-swap at line $LINENO"; call dumpOutput 0; call dumpOutput 1' ERR
call version
kscreen-doctor output.Virtual-0.rotation.right >/dev/null
sleep 2
for name in resident arrival; do
    alacritty --title "$name" -e sleep 600 >/dev/null 2>&1 & clients+=("$!")
    sleep 1.2
done
# Put the resident on the landscape output and the active window on the portrait one.
for source in 0 1; do
    name=resident; if ((source)); then name=arrival; fi
    index=$(call dumpOutput "$source" | awk -v title="'$name'" '/ screen /{if ($2==title) print n+0; n++}')
    if [[ -n $index ]]; then call selectOutput "$source"; call moveToOutput "$index" "$((1-source))"; fi
done
call selectOutput 0
call focusIndex 0
sleep .8
call moveDirection right
call selectOutput 1
sleep .55
call dump | grep ' screen '
# Normalize each sample to position, moving dimension, orthogonal dimension.
sample() {
    call dump | awk -v a="$axis" '/^p[0-9]+ .arrival. screen /{for(i=1;i<NF;i++) if($i=="drawn"){
        split($(i+1),d,"x"); split($(i+3),p,","); print p[a],d[a],d[3-a]}}'
}
rc=0
check_swaps() {
    local axis=$1 dir sizes="$NEST_OUT/$1-sizes"
    sample >"$sizes"
    for dir in "$2" "$3"; do
        call moveDirection "$dir"
        for i in {1..11}; do sample >>"$sizes"; sleep .016; done
        sleep .15
    done
    sample >>"$sizes"
    if awk 'NR==1{x=$1;w=$2;h=low=high=$3}
        $1>x+50 || $1<x-50{moved=1} $2>w+20 || $2<w-20{resized=1}
        $3<low{low=$3} $3>high{high=$3}
        END{print "orthogonal size:",low,"to",high;
            exit !(NR==24 && moved && resized && high-low<=1 && $1<x+2 && $1>x-2)}' "$sizes"; then
        echo "PASS $2/$3 swaps change only the intended axis"
    else
        echo "FAIL $2/$3 swaps"; cat "$sizes"; rc=1
    fi
}
check_swaps 1 right left
# Return both windows to portrait. The arrival enters on the right, which
# becomes the bottom (smaller) tile when the split is flipped to vertical.
index=$(call dump | awk '/ screen /{if ($2=="\047resident\047") print n+0; n++}')
call moveToOutput "$index" 0
sleep .4
call focusIndex 0
call moveDirection left
call selectOutput 0
sleep .5
call flipActive
sleep .4
call dump | grep ' screen '
check_swaps 2 up down
exit "$rc"
