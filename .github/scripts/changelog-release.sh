#!/usr/bin/env bash
# Move the [Unreleased] entries of a changelog under a new version heading and
# update the compare links at the end of the file.
# Usage: changelog-release.sh <tag> <changelog>
set -euo pipefail

tag=$1
file=$2
ver=${tag#v}

[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || {
  echo "not a version tag: $tag" >&2
  exit 1
}

if grep -qF "## [$ver]" "$file"; then
  echo "$file already has a [$ver] section; nothing to do"
  exit 0
fi

# Both anchors must exist, or the file would be left half updated.
link='^(\[Unreleased\]: (.*)/compare/)(.*)\.\.\.HEAD$'
if ! grep -qxF '## [Unreleased]' "$file" || ! grep -qE "$link" "$file"; then
  echo "$file: [Unreleased] heading or compare link not found" >&2
  exit 1
fi

sed -E -i \
  -e "s|^## \[Unreleased\]\$|&\n\n## [$ver]|" \
  -e "s|$link|\1$tag...HEAD\n[$ver]: \2/compare/\3...$tag|" \
  "$file"
