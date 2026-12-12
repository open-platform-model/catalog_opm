## Why

A workflow scanner reports eleven findings in the workflows of this repo, and no check stops a new
one. The tools of OPM release 1.0.0 soon, and the owner decided on 2026-12-11 that every scanner
finding is fixed first, in one change for each repo. On 2026-12-12 the owner also decided that the
scanner runs as a check on every pull request. The tracker of that work is
open-platform-model/.github#38.

## What Changes

- The workflow scanner zizmor, at one exact version, runs in the required check `Validate catalog`
  on every pull request. A finding fails the check.
- Three tasks run it, in CI and on a developer machine: `workflows:scan:install`, `workflows:scan`
  and `workflows:scan:test`.
- One config file, `.github/zizmor.yml`, holds every exception with its reason. It has two:
  - The docs-kit `publish.yml` stays pinned by release tag (owner decision of 2026-12-11).
  - `cascade-gates.yml` keeps its `pull_request_target` trigger, which the wiring contract of the
    release cascade fixes.
- The five registry login steps take the token and the actor name through `env:`. No script text
  of any workflow holds an expression.
- The release App token names its scope: this repository, with write on contents and on pull
  requests. Today it holds every permission of the App installation.
- The release reference and the repo guide state the new rules.

No catalog member changes, and nothing is published differently.

### In scope

- `.github/workflows/ci.yml`: the login step, and three new steps for the scanner.
- `.github/workflows/branch-publish.yml`: the login step only.
- `.github/workflows/release.yml`: three login steps, the App token step, and the script that
  starts the required check on the release branch.
- `.github/zizmor.yml` (new), `Taskfile.yml`, `.tasks/workflows-scan-test.sh` (new) with its
  fixture trees under `.tasks/workflows-scan/testdata/` (new).
- `references/release-publishing.md`, `AGENTS.md` and `CONTEXT.md`.

### Out of scope

- The rule on which branches may publish a dev catalog. The owner accepted that flaw for 1.0.0;
  issue 36 of the org workflow repo tracks its fix.
- The Task version `3.x` in five workflow steps. The scanner does not report it, and the hardening
  pass fixes it only where its October list has it.
- The stricter levels of the scanner (a comment on every permission, a concurrency group on every
  workflow).
- `cascade-gates.yml`, `cascade-task.yml`, `deps-cascade.yml`, `docs.yml` and the wiring check:
  none of them changes.
- `task check`: it does not run the scan. The design says why.

## Before / After

No catalog member changes, so there is no CUE shape to show. The review surface is the workflow
text.

**Before**

```yaml
# ci.yml, branch-publish.yml, release.yml (three times)
- name: Login to GHCR
  run: echo "${{ secrets.GITHUB_TOKEN }}" | docker login ghcr.io -u ${{ github.actor }} --password-stdin

# release.yml
- name: Mint the release App token
  uses: actions/create-github-app-token@64ab729a6294000f5aa4a4bc0b73d1f32bc45510 # v3.3.0
  with:
    client-id: ${{ vars.RELEASE_APP_CLIENT_ID }}
    private-key: ${{ secrets.RELEASE_APP_PRIVATE_KEY }}
```

**After**

```yaml
# ci.yml, branch-publish.yml, release.yml (three times)
- name: Login to GHCR
  env:
    TOKEN: ${{ secrets.GITHUB_TOKEN }}
    ACTOR: ${{ github.actor }}
  run: echo "$TOKEN" | docker login ghcr.io -u "$ACTOR" --password-stdin

# release.yml
- name: Mint the release App token
  uses: actions/create-github-app-token@64ab729a6294000f5aa4a4bc0b73d1f32bc45510 # v3.3.0
  with:
    client-id: ${{ vars.RELEASE_APP_CLIENT_ID }}
    private-key: ${{ secrets.RELEASE_APP_PRIVATE_KEY }}
    owner: ${{ github.repository_owner }}
    repositories: ${{ github.event.repository.name }}
    permission-contents: write
    permission-pull-requests: write

# ci.yml, job ci, between the offline cascade test and the registry login
- name: Install the pinned workflow scanner
  run: |
    task workflows:scan:install DIR="$RUNNER_TEMP/zizmor"
    echo "$RUNNER_TEMP/zizmor" >> "$GITHUB_PATH"
- name: Workflow scanner tests
  run: task workflows:scan:test
- name: Scan the workflows
  run: task workflows:scan
```

## Impact

- Downstream consumers: none. The `modules` fleet, the platforms that subscribe to the catalog and
  the `cli` fixtures get the same published module. No member, no transformer output and no
  published file changes.
- Release class: each section commits as `ci`, and the pull request title is `ci`. That type is
  hidden, so the change cuts no release. No member moves to a new `apiVersion` segment.
- The release path: the next run of `release.yml` on `main` mints the release App token with the
  narrower scope. If that scope were too narrow, the release job would fail on `main` until a fix
  lands. The design names what this rests on.
- The required check gets slower by one download of about 10 MB and three short steps.
- A workflow edit that adds a finding now fails `Validate catalog`.
- Open pull requests: Dependabot pull request 182 edits the `uses:` line of the App token step,
  and 181 edits the Setup Go steps. This change edits neither line.

## Enhancement

None.

## User stories

- As a maintainer of the catalog, I want a pull request that adds a workflow finding to fail the
  required check, so that a fixed finding does not come back.
- As a maintainer, I want every scanner exception in one file with its reason, so that I can see
  what the scan does not hold.
- As the owner of the org, I want the release App token to hold only what the release job uses, so
  that a fault in that job cannot use another permission of the App.
- As a maintainer, I want to run the same scan on my machine with one task, so that I see a finding
  before the pull request does.
