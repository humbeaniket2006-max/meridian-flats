#!/bin/bash
# Used by .github/workflows/mac.yml on a Mac: starts the built app the way a player does, then from set viewpoints, then runs the driving and story checks.
cd "$(dirname "$0")"; mkdir -p out /tmp/s; unzip -q MeridianFlats-Mac.zip; A="$PWD/Meridian Flats.app"; X="$A/Contents/MacOS/Meridian Flats"; bad=0
say() { echo "$2"; echo "::$1 title=$(uname -m)::$2"; }
run() { perl -e 'alarm shift; exec @ARGV' "$@"; } # seconds, then the command
system_profiler SPHardwareDataType SPDisplaysDataType | grep -i "chip\|processor name\|chipset\|metal\|memory:\|resolution"; sw_vers -productVersion
codesign --verify --deep "$A" && echo "signature ok" || { say error "The app's signature is broken"; bad=1; }
# 1. a plain start, as from Finder
"$X" > out/start.txt 2>&1 & P=$!; sleep 75; screencapture -x out/start.png 2>/dev/null
if pgrep -f "Contents/MacOS/Meridian Flats" >/dev/null; then say notice "Starts and keeps running. $(grep -m1 'Metal\|Vulkan\|OpenGL' out/start.txt)"; else wait $P; say error "Closed by itself, code $?. $(grep -m1 -i 'error' out/start.txt)"; bad=1; fi
pkill -f "Contents/MacOS/Meridian Flats"; sleep 3; tail -20 out/start.txt
# 2. pictures from set viewpoints, drawn by the Mac
run 900 "$X" --resolution 1280x720 --fixed-fps 60 --disable-vsync --audio-driver Dummy -- shot=V tier=${TIER:-2} only=yard,barn,herd,foal,cafe,woods > out/pictures.txt 2>&1; c=$?; n=$(ls /tmp/s/*.jpg 2>/dev/null | wc -l | tr -d ' '); cp /tmp/s/*.jpg out/ 2>/dev/null
grep '^shot\|SCRIPT ERROR\|^ERROR' out/pictures.txt | sort | uniq -c | head -20; if [ "$n" -ge 6 ]; then say notice "$n pictures drawn. $(grep '^shot' out/pictures.txt | awk '{print $2, $3 "ms"}' | tr '\n' ' ')"; else say error "Only $n of 6 pictures, code $c"; bad=1; fi
# 3. the same physics as on the other machine
GAME="$X" ./check.sh 1 story kin || bad=1; cp check-*.txt out/; cp ~/Library/Logs/DiagnosticReports/*Meridian* out/ 2>/dev/null
exit $bad
