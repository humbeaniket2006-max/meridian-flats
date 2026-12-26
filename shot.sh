#!/bin/bash
# ./shot.sh abcd [phone] : draws set viewpoints with the software Vulkan driver
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; W=${W:-1280x720}
R="--rendering-method forward_plus"; [ "$2" = phone -o "$2" = lite ] && R="--rendering-method mobile"
timeout ${T:-280} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . $R --resolution $W --fixed-fps 60 --disable-vsync --audio-driver Dummy -- shot=$1 $([ "$2" = phone ] && echo phone) $3 2>&1 | grep --line-buffered -v "sandbox\|^$\|Godot Engine\|Vulkan\|WARNING: ALSA\|audio" | head -${N:-20}
