#!/bin/bash
# publish.sh <zip> : adds an app to the release of this tag. Used by windows.yml and mac.yml, whichever is done first; the release itself is made by hand on GitHub.
T="Meridian Flats ${GITHUB_REF_NAME#v}"; sha256sum "$1" > "$1.sha256"
gh release view "$GITHUB_REF_NAME" > /dev/null 2>&1 || gh release create "$GITHUB_REF_NAME" --title "$T" --notes-file docs/RELEASE.md || sleep 10
gh release edit "$GITHUB_REF_NAME" --title "$T" --notes-file docs/RELEASE.md && gh release upload "$GITHUB_REF_NAME" "$1" "$1.sha256" --clobber && echo "::notice title=Published::$1, $(du -m "$1" | cut -f1) MB"
