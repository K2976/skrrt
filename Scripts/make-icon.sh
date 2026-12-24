#!/bin/sh
# Draws the app icon again. Only needed after changing its shape or colors.
set -e
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
xcrun swiftc -target "$(uname -m)-apple-macos13.0" -default-isolation MainActor -o "$out/make-icon" \
  Scripts/make-icon/main.swift Skrrt/Look.swift
"$out/make-icon" Skrrt/Assets.xcassets/AppIcon.appiconset
