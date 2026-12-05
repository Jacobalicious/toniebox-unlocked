#!/bin/sh
# Hands-free tag enrolment. Run this ON the TeddyCloud host (or anywhere that can reach the
# Docker container + the web API). It watches the TeddyCloud log; every time a NEW tag is
# tapped for the first time, it assigns the next unused story from your picks file.
#
# Picks file: one line per story ->  <RUID8> <name/title>
#   RUID8 = the content-directory name TeddyCloud makes for that story (first 4 rUID bytes,
#   uppercase). See fun_picks.example.txt. The TAFs must already be in the library.
#
# Usage:  sh auto_assign.sh picks.txt
#
# ---- EDIT THESE for your setup ----
DOCKER="${DOCKER:-docker exec teddycloud}"   # how to run a command inside the TeddyCloud container
TC="${TC:-http://localhost}"                  # TeddyCloud web API base
C=/teddycloud/data/content/default            # content dir inside the container
L=/teddycloud/data/library                    # library dir inside the container
# Tags you already assigned by hand and want the watcher to IGNORE (space-separated rUID8s):
KNOWN="${KNOWN:-}"
# -----------------------------------

P="$1"; [ -z "$P" ] && { echo "usage: sh auto_assign.sh picks.txt"; exit 1; }
ST="${ST:-$HOME/.tonie_assigned.txt}"; touch "$ST"

# Stage each pick's TAF into library/fun/ once.
while read r t; do
  $DOCKER sh -c "mkdir -p $L/fun; [ -f $L/fun/$r.taf ] || cp $C/$r/500304E0 $L/fun/$r.taf 2>/dev/null"
done < "$P"

assign() { # $1 = new ruid16 (lowercase)
  grep -q "^$1 " "$ST" && return
  for k in $KNOWN; do case $1 in $k*) return;; esac; done
  next=$(while read r t; do grep -q " $r " "$ST" || { echo "$r $t"; break; }; done < "$P")
  [ -z "$next" ] && { echo "out of picks for $1"; return; }
  r=${next%% *}; t=${next#* }
  R8=$(echo "$1" | cut -c1-8 | tr a-f A-F); R2=$(echo "$1" | cut -c9-16 | tr a-f A-F)
  $DOCKER sh -c "mkdir -p $C/$R8; cp $L/fun/$r.taf $C/$R8/$R2"
  curl -s -X POST "$TC/content/json/set/$1" \
    -d "source=lib://fun/$r.taf&nocloud=true&live=false&cache=false" >/dev/null
  echo "$1 $r $t" >> "$ST"; echo "ASSIGNED $1 -> $t"
}

echo "Watching for new tags... tap one on the box. (Ctrl-C to stop.)"
$DOCKER sh -c "exec sh -c 'docker logs 2>/dev/null; :'" >/dev/null 2>&1
# Follow the TeddyCloud log and react to each content request.
( docker logs -f --since 1s teddycloud 2>&1 ) | grep --line-buffered "requested content for rUID" | while read l; do
  u=$(echo "$l" | sed 's/.*rUID \([0-9a-f]*\).*/\1/'); assign "$u"
done
