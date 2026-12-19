#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 thoge191
# Print <config.toml> with `local_feed = true|false` set in its [bridge] table (R1.11).
#
#   set-local-feed.sh <config.toml> on|off      new config on stdout; the input is not modified
#
# on  -> local_feed = true   (the service keeps a TLS connection to the bridge, default)
# off -> local_feed = false  (the service never connects to the bridge; state comes from the cloud)
# Replaces an existing key (keeping a trailing comment), otherwise inserts it right after the [bridge] header.
# Idempotent. Everything else is copied unchanged. Pure bash + POSIX awk (also works with the awk on a NAS).
# Note: regexes are awk literals on purpose ("awk -v" would interpret backslashes).
set -euo pipefail

cfg="${1:?usage: set-local-feed.sh <config.toml> on|off}"
mode="${2:?usage: set-local-feed.sh <config.toml> on|off}"
case "$mode" in
  on)  value="true" ;;
  off) value="false" ;;
  *)   echo "set-local-feed: mode must be 'on' or 'off'" >&2; exit 2 ;;
esac
[[ -r "$cfg" ]] || { echo "set-local-feed: cannot read $cfg" >&2; exit 1; }
grep -Eq '^\[bridge\][[:space:]]*$' "$cfg" || { echo "set-local-feed: $cfg has no [bridge] table" >&2; exit 1; }

awk -v value="$value" '
  { L[NR] = $0 }
  /^\[bridge\][ \t]*$/ { if (!hdr) hdr = NR; inb = 1; next }
  /^\[/                { inb = 0 }
  inb && /^local_feed[ \t]*=/ { if (!key) key = NR }
  END {
    for (i = 1; i <= NR; i++) {
      if (i == key) {
        c = index(L[i], "#")
        print "local_feed = " value (c ? "  " substr(L[i], c) : "")
      } else {
        print L[i]
      }
      if (!key && i == hdr) print "local_feed = " value
    }
  }
' "$cfg"
