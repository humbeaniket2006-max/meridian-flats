#!/bin/bash
# Used by .github/workflows/windows.yml on Windows: installs the game with its installer, starts it as a player would, draws set viewpoints, then removes it again. The machine has no graphics card, so Windows draws in software: slow, but the same Direct3D code.
cd "$(dirname "$0")/.."; mkdir -p out /c/tmp/s; D="$(cygpath "$LOCALAPPDATA")/Programs/Meridian Flats"; X="$D/MeridianFlats.exe"; bad=0; export MSYS2_ARG_CONV_EXCL="/VERY;/SUPP;/LOG;/TASKS"
say() { echo "$2"; echo "::$1 title=Windows::$(printf '%s' "$2" | sed 's/%/%25/g' | awk 'BEGIN{ORS="%0A"}1')"; }
kill_() { taskkill //F //IM MeridianFlats.exe > /dev/null 2>&1; sleep 3; }
snap_() { powershell -c "Add-Type -A System.Windows.Forms,System.Drawing; \$s=[Windows.Forms.Screen]::PrimaryScreen.Bounds; \$b=New-Object Drawing.Bitmap \$s.Width,\$s.Height; [Drawing.Graphics]::FromImage(\$b).CopyFromScreen(0,0,0,0,\$b.Size); \$b.Save('$(cygpath -w "$PWD/out")\\$1.png')" || echo "no picture of the screen"; }
place() { powershell -c "[Environment]::GetFolderPath('$1')" | tr -d '\r'; }
./MeridianFlats-Setup.exe & sleep 15; snap_ installer; taskkill //F //IM MeridianFlats-Setup.exe //T > /dev/null 2>&1; taskkill //F //IM MeridianFlats-Setup.tmp > /dev/null 2>&1; sleep 2 # what a player sees first
./MeridianFlats-Setup.exe /VERYSILENT /SUPPRESSMSGBOXES; c=$?; m="$(cygpath "$(place Programs)")/Meridian Flats.lnk"; k="$(cygpath "$(place Desktop)")/Meridian Flats.lnk"
[ $c -eq 0 -a -e "$X" -a -e "$m" -a -e "$k" ] && say notice "Installed: $(du -sm "$D" | cut -f1) MB, on the desktop and in the Start menu" || { say error "The installer failed, code $c. $(ls "$D" "$m" "$k" 2>&1 | head -12)"; exit 1; }
powershell -c '(New-Object -ComObject Shell.Application).MinimizeAll()'; sleep 4; snap_ desktop # the icon as it stands on the desktop
for n in start again; do # on weak graphics the first start reopens the game by itself, without this log file, so it is given two minutes
	"$X" --log-file "$(cygpath -w "$PWD/out/$n.txt")" & for i in $(seq $([ $n = start ] && echo 24 || echo 160)); do sleep 5; grep -q "^first picture" out/$n.txt 2>/dev/null && break; done
	sleep 5; snap_ $n; tasklist | grep -qi MeridianFlats && say notice "$n: running. $(grep -h '^first picture\|^D3D12\|^Vulkan\|^OpenGL' out/$n.txt || echo no picture)" || { say error "$n: closed by itself. $(tail -c 800 out/$n.txt)"; bad=1; }; kill_
done
for way in mobile forward_plus morning; do # morning: the full version at 7.2 hours, for the mist
	m=${way/morning/forward_plus}; v=yard,herd,woods,bstore; h=9.5; [ $way = morning ] && v=woods,meadow && h=7.2
	rm -f /c/tmp/s/*; timeout 1100 "$X" --rendering-method $m --resolution 960x540 --fixed-fps 60 --disable-vsync --audio-driver Dummy --log-file "$(cygpath -w "$PWD/out/pictures-$way.txt")" -- shot=$([ $way = morning ] && echo V || echo 0V) film=0 roll=3 tier=$([ $way = mobile ] && echo 1 || echo 2) only=$v hour=$h; kill_
	mkdir -p out/$way; cp /c/tmp/s/*.jpg out/$way/ 2>/dev/null; n=$(ls out/$way | wc -l); [ $n -gt 0 ] && say notice "$way: $n pictures. $(grep -h '^shot' out/pictures-$way.txt | awk '{print $2, $3 "ms"}' | tr '\n' ' ')" || { say $([ $way = mobile ] && echo error || echo warning) "$way: no pictures. $(tail -c 700 out/pictures-$way.txt)"; [ $way = mobile ] && bad=1; }
done
"$D/unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES; for i in $(seq 20); do sleep 2; [ -e "$X" ] || break; done
[ ! -e "$X" -a ! -e "$m" -a ! -e "$k" ] && say notice "Removed again without a trace" || { say error "Removing it left: $(ls "$D" "$m" "$k" 2>/dev/null | head)"; bad=1; }
exit $bad
