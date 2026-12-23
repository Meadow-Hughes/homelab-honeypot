#!/usr/bin/env bash
LOGS=~/cowrie-logs/cowrie.json*
IP_FILE=~/.cowrie_my_ip

# Truncates long command strings for readability, without disturbing the
# leading count field that uniq -c already lined up.
truncate_cmds() {
  awk '{
    if (match($0, /^ *[0-9]+ /)) {
      prefix = substr($0, 1, RLENGTH)
      rest = substr($0, RLENGTH+1)
    } else {
      prefix = ""
      rest = $0
    }
    if (length(rest) > 100) rest = substr(rest, 1, 100) "..."
    printf "%s%s\n", prefix, rest
  }'
}

report() {
  echo "=== Total sessions ==="
  jq -r 'select(.eventid=="cowrie.session.connect") | .src_ip' $LOGS 2>/dev/null | wc -l

  echo "=== Unique source IPs ==="
  jq -r 'select(.eventid=="cowrie.session.connect") | .src_ip' $LOGS 2>/dev/null | sort -u | wc -l

  echo "=== Sessions by protocol ==="
  jq -r 'select(.eventid=="cowrie.session.connect") | .protocol' $LOGS 2>/dev/null | sort | uniq -c | sort -rn

  echo "=== Top source IPs ==="
  jq -r 'select(.eventid=="cowrie.session.connect") | .src_ip' $LOGS 2>/dev/null | sort | uniq -c | sort -rn | head -10

  echo "=== Top usernames tried ==="
  jq -r 'select(.eventid=="cowrie.login.failed" or .eventid=="cowrie.login.success") | .username' $LOGS 2>/dev/null | sort | uniq -c | sort -rn | head -10

  echo "=== Top passwords tried ==="
  jq -r 'select(.eventid=="cowrie.login.failed" or .eventid=="cowrie.login.success") | .password' $LOGS 2>/dev/null | sort | uniq -c | sort -rn | head -10

  echo "=== Successful logins (grouped by IP + credentials) ==="
  jq -r 'select(.eventid=="cowrie.login.success") | "\(.src_ip) \(.username):\(.password)\t\(.timestamp)"' $LOGS 2>/dev/null \
    | awk -F'\t' '
        {
          key = $1
          count[key]++
          if (!(key in first) || $2 < first[key]) first[key] = $2
          if (!(key in last)  || $2 > last[key])  last[key]  = $2
        }
        END {
          for (k in count) printf "%7d %s  (first=%s, last=%s)\n", count[k], k, first[k], last[k]
        }' \
    | sort -rn

  echo "=== Longest sessions (duration in seconds) ==="
  jq -s -r '
    def epoch: sub("\\.[0-9]+Z$";"Z") | fromdateiso8601;
    (map(select(.eventid=="cowrie.session.connect")) | map({key: .session, value: {start: (.timestamp|epoch), src_ip: .src_ip}}) | from_entries) as $starts
    | map(select(.eventid=="cowrie.session.closed"))
    | map(select($starts[.session] != null))
    | map({session: .session, src_ip: ($starts[.session].src_ip // ""), duration: (((.timestamp|epoch) - $starts[.session].start) | floor)})
    | sort_by(-.duration)
    | .[0:10][]
    | "\(.duration)\t\(.session)\t\(.src_ip)"
  ' $LOGS 2>/dev/null | awk -F'\t' '{printf "%6ds  session=%-14s  %s\n", $1, $2, $3}'

  echo "=== Commands attackers ran ==="
  jq -r 'select(.eventid=="cowrie.command.input") | .input' $LOGS 2>/dev/null | sort | uniq -c | sort -rn | head -20 | truncate_cmds

  echo "=== Download attempts (grouped by source + URL) ==="
  jq -r 'select(.eventid=="cowrie.session.file_download") | "\(.src_ip)  \(.url // "no-url")"' $LOGS 2>/dev/null | sort | uniq -c | sort -rn | head -15
  DL_COUNT=$(jq -r 'select(.eventid=="cowrie.session.file_download") | .shasum' $LOGS 2>/dev/null | wc -l)
  if [ "$DL_COUNT" -eq 0 ]; then
    echo "(none captured yet)"
  else
    UNIQUE_FILES=$(jq -r 'select(.eventid=="cowrie.session.file_download") | .shasum' $LOGS 2>/dev/null | sort -u | wc -l)
    echo "Unique files captured (by hash): $UNIQUE_FILES  (out of $DL_COUNT total download events)"
  fi
}

if [ -f "$IP_FILE" ] && [ -s "$IP_FILE" ]; then
  MY_IP=$(cat "$IP_FILE")
  report | sed "s/$MY_IP/REDACTED/g"
else
  echo "Warning: ~/.cowrie_my_ip not found or empty — output NOT redacted." >&2
  report
fi
