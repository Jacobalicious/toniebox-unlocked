#!/bin/sh
# Batch-download every Tonie TAF into the TeddyCloud library using each dump's cloud auth.
# Runs INSIDE the teddycloud container. Reads /tmp/tonie_auths.txt (DIR ruid auth name).
LIST=/tmp/tonie_auths.txt
LOG=/tmp/dl_tonies.log
: > "$LOG"
total=$(wc -l < "$LIST"); n=0; okc=0; failc=0; skipc=0
while read DIR RUID AUTH NAME; do
  n=$((n+1))
  OUT="/teddycloud/data/content/default/$DIR/500304E0"
  if [ -s "$OUT" ]; then skipc=$((skipc+1)); echo "[$n/$total] SKIP $DIR exists" >> "$LOG"; continue; fi
  mkdir -p "/teddycloud/data/content/default/$DIR"
  code=$(curl -sk --max-time 180 --cert /tmp/c.pem --key /tmp/k.pem -H "Authorization: BD $AUTH" -o "$OUT" -w "%{http_code}" "https://prod.de.tbs.toys/v2/content/$RUID")
  sz=$(wc -c < "$OUT" 2>/dev/null || echo 0)
  if [ "$code" = "200" ] && [ "$sz" -gt 5000 ]; then
    okc=$((okc+1)); echo "[$n/$total] OK $DIR $sz $NAME" >> "$LOG"
  else
    failc=$((failc+1)); echo "[$n/$total] FAIL $DIR http=$code sz=$sz $NAME" >> "$LOG"; rm -f "$OUT"
  fi
done < "$LIST"
echo "DONE ok=$okc fail=$failc skip=$skipc total=$total" >> "$LOG"
