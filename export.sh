#!/bin/bash
# Builds the PC, Mac and phone versions into build/. The phone build needs KEY (path to the Android signing key) and KEYPASS. Keep both out of this repo.
cd "$(dirname "$0")"; unset JAVA_TOOL_OPTIONS; mkdir -p build
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KEY GODOT_ANDROID_KEYSTORE_RELEASE_USER=ranch GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$KEYPASS
for t in "${@:-Windows}"; do case $t in Android) f=build/MeridianFlats-Godot.apk;; macOS) f=build/MeridianFlats-Mac.zip;; Windows) f=build/MeridianFlats.exe;; esac; godot --headless --path . --export-release $t $f 2>&1 | grep -i -A3 "error\|warn" ; ls -la $f; done
