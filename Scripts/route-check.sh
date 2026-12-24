#!/bin/sh
# Shows which IP address a connection gets when it is tied to Wi-Fi, to the VPN, or to nothing.
set -e
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
xcrun swiftc -target "$(uname -m)-apple-macos13.0" -o "$out/route-check" \
  Scripts/route-check/main.swift SkrrtExtension/RouteFinder.swift
"$out/route-check"
