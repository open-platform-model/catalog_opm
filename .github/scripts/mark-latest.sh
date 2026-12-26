#!/usr/bin/env bash
# Gives GitHub's Latest mark to the highest final release of a component, after
# a release. release-please gives the mark to whatever it published last, so a
# patch of an older major would take it from the newer one.
#
#   mark-latest.sh <tag>    the tag that was just released
#
# release-line.sh latest decides. Needs gh with a token that may edit releases
# (GH_TOKEN, GH_REPO) and the tags of origin. It changes the mark only, never a
# tag or an asset.
set -euo pipefail

die() { echo "mark-latest: $*" >&2; exit 2; }

[ $# = 1 ] || die "usage: mark-latest.sh <tag>"
tag="$1"
line="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/release-line.sh"

latest=$(bash "$line" latest "$tag")
if [ "$latest" != true ]; then
  [[ $tag =~ ^(.*v)[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || die "\`$tag\` is not a release tag"
  prefix="${BASH_REMATCH[1]}"
  refs=$(git ls-remote --refs origin "refs/tags/$prefix*") || die "cannot list the tags of origin"
  top=$(cut -f2 <<<"$refs" | sed "s|^refs/tags/$prefix||" | { grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' || true; } | sort -V | tail -n1)
  # A prerelease with no final version before it: no release can hold the mark.
  [ -n "$top" ] || { echo "no final release of $prefix: the mark stays"; exit 0; }
  tag="$prefix$top"
fi

echo "marking $tag as Latest"
gh release edit "$tag" --latest
