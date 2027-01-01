#!/bin/bash
# Used by .github/workflows/mac.yml on a Mac: copies the app off its disk image and starts it the way a player does, then from set viewpoints, then runs the driving and story checks.
cd "$(dirname "$0")"; mkdir -p out /tmp/s; hdiutil attach -quiet -nobrowse -mountpoint /tmp/disk MeridianFlats-Mac.dmg && [ "$(readlink /tmp/disk/Applications)" = /Applications ] && cp -R "/tmp/disk/Meridian Flats.app" . && hdiutil detach -quiet /tmp/disk; A="$PWD/Meridian Flats.app"; X="$A/Contents/MacOS/Meridian Flats"; bad=0; fake=; first=; D=~/Library/Logs/DiagnosticReports
say() { echo "$2"; echo "::$1 title=$(uname -m)::$(printf '%s' "$2" | sed 's/%/%25/g' | awk 'BEGIN{ORS="%0A"}1')"; }
run() { perl -e 'alarm shift; exec @ARGV' "$@"; } # seconds, then the command
crash() { # the last words of the game, and where it stopped
	sleep 12; r=$(ls -t $D/*Meridian*.ips 2>/dev/null | head -1); tail -c 1500 "$1"
	[ -n "$r" ] && python3 - "$r" <<'P'
import json, sys
t = open(sys.argv[1]).read(); d = json.loads(t[t.index('\n'):]); L = d['usedImages']; print('exception', d.get('exception'), d.get('termination', {}).get('indicator'), d.get('asi')); th = next((x for x in d['threads'] if x.get('triggered')), d['threads'][0]); print('thread', th.get('name') or th.get('queue'))
for f in th['frames'][:22]: print(' ', L[f['imageIndex']].get('name'), f.get('symbol', hex(f['imageOffset']))[:110])
P
	[ -n "$r" ] && mv "$r" out/; }
say notice "$(system_profiler SPHardwareDataType SPDisplaysDataType | grep -i "chip\|processor name\|metal\|memory:\|resolution\|vendor"; sw_vers -productVersion)"
# GitHub's Intel Macs have a make-believe graphics card without argument buffers, which real ones have; without this line no Godot game starts on them
if system_profiler SPDisplaysDataType | grep -q "Paravirtualized"; then export MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS=0; fake=warning; WAYS=; first="--rendering-method mobile"; TIER=0; VIEWS=yard; SIZE=640x360; fi # what it cannot draw is a warning, not a failure
codesign --verify --deep "$A" && echo "signature ok" || { say error "The app's signature is broken"; bad=1; }
# 1. a plain start, as from Finder
"$X" $first > out/start.txt 2>&1 & P=$!; for i in $(seq 100); do sleep 5; [ $i -eq 5 ] && screencapture -x out/loading.png 2>/dev/null; grep -q "^first picture" out/start.txt && break; pgrep -f "Contents/MacOS/Meridian Flats" >/dev/null || break; done; sleep 6; screencapture -x out/start.png 2>/dev/null
if pgrep -f "Contents/MacOS/Meridian Flats" >/dev/null; then say notice "Starts and keeps running. $(grep '^first picture\|^Metal\|^Vulkan' out/start.txt || echo 'No picture within eight minutes')"; else wait $P; c=$?; say ${fake:-error} "Closed by itself, code $c. $(crash out/start.txt)"; [ -n "$fake" ] || bad=1; fi
pkill -f "Contents/MacOS/Meridian Flats"; sleep 3
"$X" $first > out/again.txt 2>&1 & for i in $(seq 40); do sleep 3; grep -q "^first picture" out/again.txt && break; done; say notice "Second start: $(grep '^first picture' out/again.txt || echo no picture)"; pkill -f "Contents/MacOS/Meridian Flats"; sleep 3
# 2. pictures from set viewpoints, drawn by the Mac
for way in "${first// /,}" ${WAYS}; do
	rm -f /tmp/s/*; run 900 "$X" $(echo $way | tr , ' ') --resolution ${SIZE:-1280x720} --fixed-fps 60 --disable-vsync --audio-driver Dummy -- shot=$([ -n "$VIEWS" ] && echo V || echo 0V) tier=${TIER:-$([[ $way = *mobile* ]] && echo 1 || echo 2)} only=${VIEWS:-yard,barn,herd,cafe,woods,meadow,bcoop,bhouse,bstore,bstable,bed,wellby,filler} > out/pictures$way.txt 2>&1; c=$?; n=$(ls /tmp/s/*.jpg 2>/dev/null | wc -l | tr -d ' '); mkdir -p "out/p$way"; cp /tmp/s/*.jpg "out/p$way/" 2>/dev/null
	want=$(echo ${VIEWS:-yard,barn,herd,cafe,woods,meadow,bcoop,bhouse,bstore,bstable} | tr , "\n" | wc -l | tr -d " "); if [ "$n" -ge $want ]; then say notice "$way $n pictures drawn. $(grep -m1 '^mist' out/pictures$way.txt) $(grep '^shot' out/pictures$way.txt | awk '{print $2, $3 "ms"}' | tr '\n' ' ')"; else say ${fake:-error} "$way Only $n of $want pictures, code $c. $(crash out/pictures$way.txt)"; [ -n "$fake" ] || bad=1; fi
done
# 3. the same physics as on the other machine
GAME="$X" ./check.sh 1 story kin || bad=1; cp check-*.txt out/ 2>/dev/null
exit $bad
