#!/bin/bash
# Builds the PC, Mac and phone versions into build/. The phone build needs KEY (path to the Android signing key) and KEYPASS. Keep both out of this repo.
cd "$(dirname "$0")"; unset JAVA_TOOL_OPTIONS; mkdir -p build
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KEY GODOT_ANDROID_KEYSTORE_RELEASE_USER=ranch GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$KEYPASS
G="godot --headless"; [ $(uname) = Darwin ] && G=godot; command -v xvfb-run >/dev/null && G="xvfb-run -a godot" # shader_baker prepares graphics code ahead of time and needs a screen; Mac code needs a Mac
for t in "${@:-Windows}"; do case $t in Android) f=build/MeridianFlats-Godot.apk;; macOS) f=build/MeridianFlats-Mac.zip;; Windows) f=build/MeridianFlats.exe;; esac; $G --path . --audio-driver Dummy --export-release $t $f 2>&1 | tee build/export.txt | grep -i -A3 "error\|warn" ; ls -la $f; done
