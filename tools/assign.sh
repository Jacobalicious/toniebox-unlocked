#!/bin/sh
# Point ONE tag at any story already in your TeddyCloud library.
#
# Usage:  sh assign.sh <ruid16> <libAudioId>
#   <ruid16>     the tag's reversed-UID, 16 hex chars (see README "Finding a tag's rUID")
#   <libAudioId> the audioID of the TAF you want it to play (TeddyCloud web UI -> Library)
#
# TeddyCloud has a "cloud claim disabled" setting; with it on, the box accepts any genuine
# tag and TeddyCloud serves whatever content you bind to that rUID here.
#
# Set TC to your TeddyCloud base URL. Default assumes you run this on the TeddyCloud host.
TC="${TC:-http://localhost}"

RUID="$1"; WANT="$2"
[ -z "$WANT" ] && { echo "usage: sh assign.sh <ruid16> <libAudioId>"; exit 1; }

curl -s -X POST "$TC/content/json/set/$RUID" \
  -d "source=lib://by/audioID/$WANT.taf&nocloud=true&live=false&cache=false" && echo
echo "Bound $RUID -> $WANT"
echo "Tap the tag again. (If the box still plays the old audio, it cached it on its SD card;"
echo " re-tap a couple of times or power-cycle so it re-fetches.)"
