#!/usr/bin/env bash
# The stand-in scripts below are written from single-quoted text on purpose.
# shellcheck disable=SC2016
set -euo pipefail

# workflows-scan-test.sh — test the workflow scan: the scan task on fixture trees, the scan task
# against a scanner of another version, the install task against a stand-in for curl, the scanner
# config, the workflow files (an ignore comment, an expression in a script, the scope of the App
# token) and the required job (its steps and its scan). At least one line of output for each failed
# case, exit 1 when a case fails. It needs the pinned scanner (zizmor), task and mikefarah yq v4 on PATH,
# and no network.

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
cd "$root"
testdata=".tasks/workflows-scan/testdata"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
n=0
bad=0

fail() {
  echo "workflows-scan-test: FAIL $1: $2" >&2
  bad=1
}

# scan_case <name> <fixture folder> <want> [audit]: scan the fixture tree under the config of the
# repository. want is "pass" (exit 0) or "fail" (non-zero, and the output holds [audit]).
scan_case() {
  local name="$1" dir="$testdata/$2" want="$3" audit="${4:-}" out got=0
  n=$((n + 1))
  out="$(task workflows:scan DIR="$dir" 2>&1)" || got=$?
  if [ "$want" = pass ]; then
    [ "$got" = 0 ] || fail "$name" "want a pass, got exit $got"
  else
    if [ "$got" = 0 ]; then
      fail "$name" "want a failure, got a pass"
    elif ! grep -qF "[$audit]" <<<"$out"; then
      fail "$name" "output holds no [$audit]"
    fi
  fi
}

scan_case "an action pinned by a tag" unpinned-tag fail unpinned-uses
scan_case "the docs-kit publish.yml at a release tag" docs-kit-tag pass
scan_case "an expression in a script" expression-in-script fail template-injection
scan_case "pull_request_target in another workflow" pull-request-target fail dangerous-triggers
scan_case "pull_request_target in cascade-gates.yml" pull-request-target-cascade-gates pass
scan_case "an App token step with no permission" app-token-unscoped fail github-app
scan_case "an App token step with a repository and a permission" app-token-scoped pass

# A scanner of another version on PATH: the scan task stops before it scans.
n=$((n + 1))
mkdir -p "$tmp/other/bin"
printf '%s\n' '#!/usr/bin/env bash' \
  'if [ "${1:-}" = "--version" ]; then echo "zizmor 0.0.1"; exit 0; fi' \
  'echo scanned >> "$(dirname "$0")/scans"' 'exit 0' > "$tmp/other/bin/zizmor"
chmod +x "$tmp/other/bin/zizmor"
got=0
out="$(PATH="$tmp/other/bin:$PATH" task workflows:scan DIR="$testdata/docs-kit-tag" 2>&1)" || got=$?
if [ "$got" = 0 ]; then
  fail "a scanner of another version on PATH" "want a failure, got a pass"
elif ! grep -qF "task workflows:scan:install" <<<"$out"; then
  fail "a scanner of another version on PATH" "message does not name task workflows:scan:install"
elif [ -e "$tmp/other/bin/scans" ]; then
  fail "a scanner of another version on PATH" "the scanner ran before the version check stopped it"
fi

# The install task, with a stand-in for curl that hands over a prepared archive.
mkdir -p "$tmp/stub/bin" "$tmp/archive"
printf '%s\n' '#!/usr/bin/env bash' 'echo "zizmor 1.33.1"' > "$tmp/archive/zizmor"
chmod +x "$tmp/archive/zizmor"
tar -czf "$tmp/prepared.tar.gz" -C "$tmp/archive" zizmor
printf '%s\n' '#!/usr/bin/env bash' \
  'set -eu' \
  'out=""' \
  'while [ "$#" -gt 0 ]; do' \
  '  if [ "$1" = "-o" ]; then out="$2"; shift; fi' \
  '  shift' \
  'done' \
  'cp "$PREPARED_ARCHIVE" "$out"' > "$tmp/stub/bin/curl"
chmod +x "$tmp/stub/bin/curl"
export PREPARED_ARCHIVE="$tmp/prepared.tar.gz"

# A download that differs from the pin: the install fails and extracts nothing.
n=$((n + 1))
got=0
PATH="$tmp/stub/bin:$PATH" task workflows:scan:install DIR="$tmp/install-bad" >/dev/null 2>&1 || got=$?
if [ "$got" = 0 ]; then
  fail "a download that differs from the pin" "want a failure, got a pass"
elif [ -e "$tmp/install-bad/zizmor" ]; then
  fail "a download that differs from the pin" "zizmor was extracted"
fi

# A download that matches the pin: the install passes and leaves the binary.
n=$((n + 1))
sum="$(sha256sum "$tmp/prepared.tar.gz" | cut -d' ' -f1)"
got=0
PATH="$tmp/stub/bin:$PATH" task workflows:scan:install DIR="$tmp/install-good" ZIZMOR_SHA256="$sum" >/dev/null 2>&1 || got=$?
if [ "$got" != 0 ]; then
  fail "a download that matches the pin" "want a pass, got exit $got"
elif [ ! -x "$tmp/install-good/zizmor" ]; then
  fail "a download that matches the pin" "no zizmor in the folder"
fi

# The config holds exactly the two exceptions.
n=$((n + 1))
printf '%s\n' \
  'rules:' \
  '  unpinned-uses:' \
  '    config:' \
  '      policies:' \
  '        "open-platform-model/docs-kit/*": ref-pin' \
  '  dangerous-triggers:' \
  '    ignore:' \
  '      - cascade-gates.yml' > "$tmp/expected-config.yml"
want="$(yq -o=json -I=0 '.' "$tmp/expected-config.yml")"
have="$(yq -o=json -I=0 '.' .github/zizmor.yml)"
[ "$want" = "$have" ] || fail "the config holds exactly the two exceptions" "got $have"

# No workflow holds an ignore comment of the scanner.
n=$((n + 1))
if grep -rnE 'zizmor: *ignore' .github/workflows >/dev/null 2>&1; then
  fail "no workflow holds an ignore comment of the scanner" "$(grep -rnE 'zizmor: *ignore' .github/workflows | head -1)"
fi

# The required job installs the scanner and runs these tests, after the wiring step and before
# the registry login.
n=$((n + 1))
ci=.github/workflows/ci.yml
idx() { yq ".jobs.ci.steps | to_entries | .[] | select(.value.name == \"$1\") | .key" "$ci" | head -1; }
wiring="$(idx "Verify the cascade wiring")"
install="$(idx "Install the pinned workflow scanner")"
tests="$(idx "Workflow scanner tests")"
login="$(idx "Login to GHCR (read deps)")"
if [ -z "$wiring" ] || [ -z "$install" ] || [ -z "$tests" ] || [ -z "$login" ]; then
  fail "the required job installs the scanner and runs the tests" "a step is missing (wiring '$wiring', install '$install', tests '$tests', login '$login')"
elif ! { [ "$wiring" -lt "$install" ] && [ "$install" -lt "$tests" ] && [ "$tests" -lt "$login" ]; }; then
  fail "the required job installs the scanner and runs the tests" "steps out of order (wiring $wiring, install $install, tests $tests, login $login)"
else
  install_run="$(yq ".jobs.ci.steps[$install].run" "$ci")"
  tests_run="$(yq ".jobs.ci.steps[$tests].run" "$ci")"
  grep -qF 'task workflows:scan:install' <<<"$install_run" ||
    fail "the required job installs the scanner and runs the tests" "the install step does not run task workflows:scan:install"
  [ "$tests_run" = "task workflows:scan:test" ] ||
    fail "the required job installs the scanner and runs the tests" "the tests step runs '$tests_run'"
fi

# No script text holds an expression: every run: value of every workflow, at any depth.
n=$((n + 1))
for wf in .github/workflows/*.yml; do
  runs="$(yq -o=json -I=0 '.. | select(tag == "!!map" and has("run")) | .run' "$wf")"
  hit="$(grep -F -m1 '${{' <<<"$runs" || true)"
  if [ -n "$hit" ]; then
    fail "no script text of a workflow holds an expression" "$wf: $hit"
  fi
done

# The App token step names its scope: an owner, a repository, and exactly the two permissions.
n=$((n + 1))
app='.jobs.release-please.steps[] | select(.id == "app-token") | .with'
inputs="$(yq "$app | keys | .[]" .github/workflows/release.yml)"
perms="$(grep '^permission-' <<<"$inputs" | sort | paste -sd, - || true)"
if ! grep -qx 'owner' <<<"$inputs" || ! grep -qx 'repositories' <<<"$inputs"; then
  fail "the App token step names its scope" "owner or repositories is missing"
elif [ "$perms" != "permission-contents,permission-pull-requests" ]; then
  fail "the App token step names its scope" "permission inputs are '$perms'"
else
  [ "$(yq "$app.permission-contents" .github/workflows/release.yml)" = write ] &&
    [ "$(yq "$app.permission-pull-requests" .github/workflows/release.yml)" = write ] ||
    fail "the App token step names its scope" "a permission is not write"
fi

# The required job scans the repository: after the tests step, before the registry login.
n=$((n + 1))
scan="$(idx "Scan the workflows")"
if [ -z "$scan" ] || [ -z "$tests" ] || [ -z "$login" ]; then
  fail "the required job scans the repository" "a step is missing (tests '$tests', scan '$scan', login '$login')"
elif ! { [ "$tests" -lt "$scan" ] && [ "$scan" -lt "$login" ]; }; then
  fail "the required job scans the repository" "steps out of order (tests $tests, scan $scan, login $login)"
elif [ "$(yq ".jobs.ci.steps[$scan].run" "$ci")" != "task workflows:scan" ]; then
  fail "the required job scans the repository" "the scan step runs '$(yq ".jobs.ci.steps[$scan].run" "$ci")'"
fi

if [ "$bad" = 0 ]; then
  echo "OK: the workflow scan passes its $n cases."
fi
exit "$bad"
