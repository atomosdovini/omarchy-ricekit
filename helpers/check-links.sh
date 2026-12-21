#!/bin/bash
# Prints which repository pages anyone can open. Runs only when the user presses
# "Check links": it asks each public host once, signed out, and sends nothing else.
#
# usage: check-links.sh URL...

set -u
command -v curl >/dev/null 2>&1 || exit 3
for url in "${@:1:40}"; do
  [[ $url =~ ^https://(github\.com|gitlab\.com|codeberg\.org|git\.sr\.ht)/~?[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || continue
  (
    code=$(curl -q -sI -o /dev/null -w '%{http_code}' --proto '=https' --max-time 8 -A 'curl' -- "$url")
    [[ $code == 200 ]] && printf '%s\n' "$url"
  ) &
done
wait
