#!/bin/sh
# Builds Skrrt, copies it to /Applications and opens it.
#   Scripts/build.sh          signed build, needs a team chosen in Xcode
#   Scripts/build.sh --check  only checks that everything compiles, without signing or installing
set -e
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

# Each scheme has its own folder, so several can build at the same time.
compile() {
  scheme="$1"; shift
  mkdir -p "build/$scheme"
  if ! xcodebuild -project Skrrt.xcodeproj -scheme "$scheme" -configuration Debug \
    -derivedDataPath "build/$scheme" "$@" build > "build/$scheme/build.log" 2>&1; then
    grep -E 'error:' "build/$scheme/build.log" | sort -u >&2
    echo "$scheme did not build. Full log: build/$scheme/build.log" >&2
    return 1
  fi
  echo "$scheme built"
}

if [ "$1" = "--check" ]; then
  jobs=""
  for scheme in Skrrt ProbeA ProbeB; do
    compile "$scheme" CODE_SIGNING_ALLOWED=NO & jobs="$jobs $!"
  done
  failed=0
  for job in $jobs; do wait "$job" || failed=1; done
  exit "$failed"
fi

# macOS only replaces an installed extension when the build number goes up.
compile Skrrt -allowProvisioningUpdates CURRENT_PROJECT_VERSION="$(date +%Y%m%d%H%M)"
app="/Applications/Skrrt.app"
pkill -x Skrrt || true
rm -rf "$app"
ditto "build/Skrrt/Build/Products/Debug/Skrrt.app" "$app"
open "$app"
echo "Installed and opened $app"
