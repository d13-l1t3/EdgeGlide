#!/bin/zsh
set -e
cd "$(dirname "$0")"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
swiftc tests/main.swift Tracker.swift -o "$T/tests"
"$T/tests"
