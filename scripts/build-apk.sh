#!/usr/bin/env bash
# Build the debug APK. Requires an Android SDK and the project Gradle wrapper.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"
if [ -z "${GRADLE:-}" ] && [ -x "$HERE/gradlew" ]; then
  GRADLE="$HERE/gradlew"
fi
GRADLE="${GRADLE:-$(find "$HOME/.gradle/wrapper/dists" -type f -path '*/bin/gradle' 2>/dev/null | head -1)}"
if [ -z "$GRADLE" ]; then
  echo "Gradle not found; set GRADLE=/path/to/gradle" >&2
  exit 1
fi
if [ -z "${ANDROID_HOME:-}" ]; then
  if [ -d "$HOME/Android/Sdk" ]; then
    ANDROID_HOME="$HOME/Android/Sdk"
  else
    ANDROID_HOME="$HOME/Library/Android/sdk"
  fi
fi
ANDROID_HOME="$ANDROID_HOME" "$GRADLE" --no-daemon :app:assembleDebug
ls -lh app/build/outputs/apk/debug/app-debug.apk
