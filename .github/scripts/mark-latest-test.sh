#!/usr/bin/env bash
# Offline tests of mark-latest.sh, against a throwaway origin and a gh that
# only writes down what it was asked.
set -euo pipefail

script=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/mark-latest.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fails=0 count=0

mkdir "$work/bin"
printf '#!/bin/sh\necho "$*" >>"%s/gh.log"\n' "$work" >"$work/bin/gh"
chmod +x "$work/bin/gh"

git init -q --bare "$work/origin"
git init -q "$work/repo"
cd "$work/repo"
git config user.name test
git config user.email test@example.com
git config commit.gpgsign false
git config tag.gpgsign false
git commit -q --allow-empty -m start
git remote add origin "$work/origin"
for t in opm-v4.9.0 opm-v4.11.1 opm-v5.0.0 opm-v5.1.0-beta.1 k8s-v9.0.0 v8.0.0 new-v1.0.0-beta.1; do git tag "$t"; done
git push -q origin HEAD:refs/heads/main --tags

# expect <name> <released tag> <tag that gets the mark, or empty>
expect() {
  local name="$1" tag="$2" want="$3" have rc=0
  count=$((count + 1))
  : >"$work/gh.log"
  PATH="$work/bin:$PATH" bash "$script" "$tag" >/dev/null 2>&1 || rc=$?
  have=$(cat "$work/gh.log")
  [ -z "$want" ] || want="release edit $want --latest"
  if [ "$rc" != 0 ] || [ "$have" != "$want" ]; then
    fails=$((fails + 1))
    printf 'FAIL %s: exit %s, gh was asked: %s\n' "$name" "$rc" "$have"
  fi
}

expect "the highest final release keeps the mark" opm-v5.0.0 opm-v5.0.0
expect "a patch of an older major gives the mark back" opm-v4.11.1 opm-v5.0.0
expect "a prerelease never takes the mark" opm-v5.1.0-beta.1 opm-v5.0.0
expect "another component does not count" k8s-v9.0.0 k8s-v9.0.0
expect "a prerelease with no final release leaves the mark" new-v1.0.0-beta.1 ""

[ "$fails" = 0 ] || { echo "mark-latest: $fails of $count failed"; exit 1; }
echo "mark-latest: $count of $count passed"
