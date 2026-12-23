#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
TMP_BIN="$(mktemp -t foldermint_artgen)"
trap 'rm -f "$TMP_BIN"' EXIT
swiftc -O -parse-as-library scripts/ArtCore.swift scripts/main.swift scripts/packs/*.swift -o "$TMP_BIN"
"$TMP_BIN"
