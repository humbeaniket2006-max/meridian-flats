#!/bin/bash
# ./check.sh [groups...] : runs the automatic checks and stops with an error if any fail. GAME picks what to run, a Godot project by default or a built app.
cd "$(dirname "$0")"; bad=0; sum=0; [ -n "$GAME" ] && G=("$GAME") || G=(godot --path .)
for t in ${@:-1 story save load open learn gait hooves looks hold moves wood goods fuel field dealer care young kin keys move garden special new speed}; do
	perl -e 'alarm shift; exec @ARGV' ${LIMIT:-900} "${G[@]}" --headless --fixed-fps 60 -- test=$t > "check-$t.txt" 2>&1; code=$?; p=$(grep -c '^PASS' "check-$t.txt"); f=$(grep -c '^FAIL' "check-$t.txt"); e=$(grep -c 'SCRIPT ERROR' "check-$t.txt"); sum=$((sum + p))
	echo "$t: $p passed, $f failed, $e script errors, exit code $code"; grep -A2 '^FAIL\|SCRIPT ERROR' "check-$t.txt" | cut -c1-240 | head -12
	[ $f -gt 0 -o $e -gt 0 -o $code -ne 0 ] || [ $p -eq 0 -a $t != save ] && bad=$((bad + 1))
done
echo "$sum checks passed, $bad groups with trouble"; [ -n "$GITHUB_ACTIONS" ] && echo "::notice title=Checks on $(uname -s) $(uname -m)::$sum passed, $bad groups with trouble"
[ $bad -eq 0 ]
