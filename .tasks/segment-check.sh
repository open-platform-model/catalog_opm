#!/usr/bin/env bash
# segment-check.sh — catalog 4 takes no new apiVersion segment.
#
# A contract key carries no catalog major, so catalog 4 and catalog 5 on one
# Platform must not share a segment: one shared key stops every render on it.
# Catalog 5 takes v1beta2 and v1alpha2. While the module path is @v4 this
# refuses any folder or apiVersion other than v1beta1 and v1alpha1.
#
# Usage (run from the repo root): bash .tasks/segment-check.sh src
set -euo pipefail

MODULE="${1:?Error: module argument required. Usage: bash .tasks/segment-check.sh src}"
MODULE="${MODULE%/}"

module_file="$MODULE/cue.mod/module.cue"
[[ -f $module_file ]] || { echo "Error: $module_file not found (run from the repo root)" >&2; exit 1; }
if ! grep -qE '^module:[[:space:]]*"[^"]*@v4"' "$module_file"; then
  echo "OK: $MODULE is not catalog 4, which alone is held to its segments."
  exit 0
fi

bad=0
for kind in resources traits blueprints; do
  for dir in "$MODULE/$kind"/*/; do
    [[ -d $dir ]] || continue
    case "$(basename "$dir")" in
      v1beta1 | v1alpha1) continue ;;
    esac
    echo "FAIL: ${dir%/}: catalog 4 takes no new apiVersion segment, catalog 5 uses it" >&2
    bad=1
  done
done
while IFS= read -r line; do
  [[ -n $line ]] || continue
  echo "FAIL: $line: catalog 4 takes no new apiVersion segment, catalog 5 uses it" >&2
  bad=1
done < <(grep -rnE '^[[:space:]]*apiVersion:[[:space:]]*"v[0-9]+((alpha|beta)[0-9]+)?"' \
  "$MODULE/resources" "$MODULE/traits" "$MODULE/blueprints" --include='*.cue' |
  grep -vE '"v1(beta|alpha)1"' || true)
(( bad == 0 )) || exit 1
echo "OK: $MODULE takes no segment but v1beta1 and v1alpha1."
