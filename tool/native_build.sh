#!/usr/bin/env bash
# Builds every module that has an Android side, so its Kotlin or Java is
# compiled rather than read. The proof job does not do this: it has no Android
# SDK and no JDK, and it should stay fast.
#
#   bash tool/native_build.sh
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

if [ -z "${ANDROID_SDK_ROOT:-}" ] && [ -z "${ANDROID_HOME:-}" ]; then
  echo "No ANDROID_SDK_ROOT or ANDROID_HOME: this machine cannot build Android." >&2
  exit 2
fi

modules=$(find modules -mindepth 2 -maxdepth 2 -type d -name android -printf '%h\n' 2>/dev/null | sort || true)
if [ -z "$modules" ]; then
  echo "No module has an android/ directory, so there is nothing to compile."
  exit 0
fi

for module in $modules; do
  echo "::group::$module"

  # A native module with no source in the app's source set would build an APK
  # that contains none of its own code, and pass. This is the guard against
  # that: the build has to have something to compile.
  sources=$(find "$module/android/app/src/main" \( -name '*.kt' -o -name '*.java' \) | wc -l | tr -d ' ')
  if [ "$sources" = 0 ]; then
    echo "$module has an android/ directory but no Kotlin or Java in app/src/main." >&2
    exit 1
  fi
  echo "$module: $sources Kotlin/Java files in the app source set"

  (cd "$module" && flutter pub get >/dev/null && flutter build apk --debug)

  apk="$module/build/app/outputs/flutter-apk/app-debug.apk"
  if [ ! -f "$apk" ]; then
    echo "$module built without producing $apk" >&2
    exit 1
  fi
  echo "$module: built $apk ($(du -h "$apk" | cut -f1))"
  echo "::endgroup::"
done
