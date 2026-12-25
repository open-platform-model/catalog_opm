#!/usr/bin/env bash
set -euo pipefail

# platform-check.sh: refuse a catalog that no Platform can use.
#
# It builds a core #Platform that holds this catalog alone, as a cluster does,
# and reads the gates of its contract report: no contract with two providers
# (routable) and no two transformers of which one matches only components that
# the other one matches too (discriminated). The controller refuses a Platform
# that fails one of them, and `opm platform check` exits 2.
#
# WHY a gate: every other check looks at one member at a time. 4.10.0 passed
# them all and could not be used on a cluster.
#
# The platform is a package in a temporary copy of the module, so nothing of it
# is published and the catalog is the tree and not a published version.
#
# Usage (run from the repo root):
#   bash .tasks/platform-check.sh <module_dir>    # src

MODULE="${1:?Error: module argument required. Usage: bash .tasks/platform-check.sh src}"
MODULE="${MODULE%/}"

[[ -f "$MODULE/catalog.cue" ]] \
    || { echo "Error: $MODULE/catalog.cue not found (run from the repo root)" >&2; exit 1; }

path="$(sed -nE 's/^module: "([^"]+)"$/\1/p' "$MODULE/cue.mod/module.cue")"
core="$(sed -nE 's/^[[:space:]]*"(opmodel\.dev\/core@v[0-9]+)": \{$/\1/p' "$MODULE/cue.mod/module.cue")"
[[ -n "$path" && -n "$core" ]] \
    || { echo "Error: no module path or no core dependency in $MODULE/cue.mod/module.cue" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -r "$tmp"' EXIT
cp -R "$MODULE" "$tmp/module"
mkdir "$tmp/module/platformcheck"
cat > "$tmp/module/platformcheck/platform.cue" <<CUE
package platformcheck

import (
	core "$core"
	cat "$path"
	id "${path%@*}/identity"
)

platform: core.#Platform & {
	metadata: name: "check"
	type: "kubernetes"
	#registry: "$path": {
		enable:   true
		version:  id.Version
		#catalog: cat
	}
}
report: platform.#contracts
CUE

report="$(cd "$tmp/module" && cue export ./platformcheck -e '{
    transformers: len(platform.#composedTransformers)
    routable:     report.routable
    discriminated: report.discriminated
    overSubscribed: report.overSubscribed
    comparable: report.comparable
}')" || { echo "FAIL: $MODULE: the Platform of this catalog does not evaluate" >&2; exit 1; }

if ! jq -e '.routable and .discriminated and .transformers > 0' <<<"$report" > /dev/null; then
    echo "FAIL: a cluster refuses a Platform with this catalog:" >&2
    jq . <<<"$report" >&2
    exit 1
fi
echo "OK: a Platform with $MODULE is routable and discriminated ($(jq .transformers <<<"$report") transformers)."
