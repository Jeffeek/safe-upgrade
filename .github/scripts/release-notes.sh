#!/usr/bin/env bash
# Add the commits made directly to main to GitHub's generated release notes,
# which list pull requests only. Reads the notes on stdin, writes to stdout.
# Usage: release-notes.sh <previous-tag> <tag> <repository-url>
set -euo pipefail

prev=$1
tag=$2
url=$3
header="## What's Changed"
notes=$(cat)

log=$(git log --first-parent --no-merges --reverse \
  --invert-grep --grep='^chore(changelog): ' --format='%H %s' "$prev..$tag")
commits=
while read -r sha subject; do
  [ -n "$sha" ] || continue
  # A squash-merged pull request is already listed by GitHub.
  if [[ $subject =~ \(#([0-9]+)\)$ && $notes =~ /pull/${BASH_REMATCH[1]}([^0-9]|$) ]]; then
    continue
  fi
  commits+=$'\n'"* $subject in $url/commit/$sha"
done <<<"$log"

if [ -z "$commits" ]; then
  printf '%s\n' "$notes"
elif [[ $notes == *"$header"* ]]; then
  before=${notes%%"$header"*}
  rest=${notes#*"$header"}
  prs=${rest%%$'\n\n'*}
  printf '%s%s%s%s%s\n' "$before" "$header" "$prs" "$commits" "${rest#"$prs"}"
else # no pull requests in this release
  printf '%s%s\n\n%s\n' "$header" "$commits" "$notes"
fi
