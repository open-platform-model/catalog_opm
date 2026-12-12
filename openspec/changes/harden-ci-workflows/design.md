## Context

See `proposal.md` for the motivation. The state of `main` that shapes the design:

- The first real scanner run reports eleven findings (`evidence/01-scanner-run/README.md`): five
  registry login scripts with the token and the actor name in their text, one release App token
  with no scope, four calls of the docs-kit `publish.yml` by tag, and the `pull_request_target`
  trigger of `cascade-gates.yml`.
- `main` requires one check, `Validate catalog`, the job `ci` of `ci.yml`. `release.yml` also
  dispatches that job onto the release branch.
- The wiring check (`.tasks/cascade/wiring-check.sh`) is a byte copy of the org's file, and this
  change MUST NOT edit it. It refuses a `run:` step before its own step in the job `ci`, an `env:`
  on that job or workflow, and a workflow-level `env:` key of `release.yml` outside its allow-list.
  It reads no step-level `env:`.
- `branch-publish.yml` runs `task check` in a job that holds `packages: write`.
- The repo has no specs and no test-first build. Its task scripts have shell tests that a task
  runs (`.tasks/openspec-check-test.sh`).
- `.github/`, `.tasks/` and `Taskfile.yml` need a code owner's review.

No member file and no `apiVersion` segment is touched. No definition changes its closedness, its
defaults or its required fields.

## Goals / Non-Goals

**Goals:**

- The scan of the repository reports no finding, and the required check fails when one comes back.
- Every exception is written once, with its reason, in a file that the scanner reads.
- The same task runs the scan in CI and on a developer machine.
- The scanner never runs in a job that can write, and never while a registry credential is on the
  runner.
- The task names, the config file and the install form are the ones of the other repos of the
  hardening pass.

**Non-Goals:**

- The stricter levels of the scanner. They add 16 findings of low severity on permission comments
  and concurrency groups.
- The audits that need the GitHub API.
- The Task version `3.x` in five workflow steps.
- Any change of `cascade-gates.yml`, of a docs-kit pin or of the wiring check.
- A scan inside `task check`.

## Decisions

The decisions of this change stand in `decisions.md`.

## Critical behaviours

The ledger tool marks a behaviour as critical only on a requirement of a spec, and this repo has no
specs. So `decisions.md` says that no behaviour is marked. These three behaviours are critical by
the criterion security, and the seam map says what catches each:

- **The scan fails the required check on a finding.** It decides whether a workflow that holds a
  write grant or a secret can gain an unsafe line unseen.
- **Every exception stands in the one config file.** An exception decides what the scan does not
  hold.
- **The release App token holds only its named scope.** The token can write to the repo, and
  without a scope it holds every permission of the App installation.

## Research & Decisions

The decisions stand in `decisions.md`. This section holds what the research found.

### The scanner on today's tree

**Context**: The list of findings came from scanner runs by hand in October 2026 and from a read of
the workflows on 2026-12-12. Nobody had run the scanner on today's tree.
**Explored**: zizmor 1.33.1, offline, at its three levels: `evidence/01-scanner-run/README.md`.
**Decision**: Six findings are fixed, and five are excepted in two rules of the config.
**Rationale**: Every finding of the default level was on the October list. The scanner sees the
unscoped App token (`github-app`), so the scan itself holds that fix.

### The proposed edits on a copy of the tree

**Context**: The design rests on how the scanner reads its config and collects its inputs.
**Explored**: The config, the fixes, the tasks and the three CI steps on a throwaway copy, with the
repo's wiring check: `evidence/02-fixed-tree/README.md`.
**Decision**: The fixture trees stand inside the repo, under `.tasks/workflows-scan/testdata/`.
**Rationale**: With the config and the fixes the scan reports nothing. A fixture tree is scanned
under the config of the repository. A scan of the root of a git checkout reads only the workflows
of the root, so the fixtures with their findings do not fail it. In a copy with no `.git` entry the
same scan reads the fixtures: CI and a developer both scan a git checkout, and the scan fails closed
if that ever changes. The wiring check passes with the three steps and with the step-level `env:`.

### The scope of the release App token

**Context**: A scope that is too narrow would fail the release job on `main`.
**Explored**: The inputs of the token action at its pinned commit, the release workflow of
`library`, and its releases: `evidence/04-outside-facts/README.md`.
**Decision**: The token is limited to this repository, with write on contents and on pull requests.
**Rationale**: `library` has cut three releases through release-please with exactly this scope.
This repo's job does one thing more with the token, the push of the version commit to the release
branch, which is a write on contents. No run of this repo has shown it yet.

### Where the scan runs

**Context**: Only a required check holds a pull request back, and the scanner is a downloaded
binary.
**Explored**: The ruleset of `main`, the order of the steps of the job `ci`, and the jobs that run
`task check`: `evidence/04-outside-facts/README.md`.
**Decision**: Three steps of the job `ci`, after the offline checks and before the registry login.
`task check` does not run the scan.
**Rationale**: Before the login the registry credential is not yet in the docker config, and the
job's own GitHub token holds read rights only. `task check` also runs in the
branch publish job, which can write packages, and a downloaded binary MUST NOT run there.

### The scanner as a new tool

**Context**: The scanner is new to the repo.
**Explored**: The library check and a read of the project: `evidence/03-library-check-zizmor/`.
**Decision**: zizmor 1.33.1, from its release file, checked against a committed sha256.
**Rationale**: No flag on its sheet. MIT licence, releases since 2024-10-27, no vulnerability known
to OSV. Its one advisory concerns debug logging of a token, and this change gives the scanner no
token.

## The form in files

`Taskfile.yml` holds the pin as two variables and three tasks:

```yaml
vars:
  # The workflow scanner (zizmor) and the sha256 of its release file
  # zizmor-x86_64-unknown-linux-gnu.tar.gz. A bump moves both lines.
  ZIZMOR_VERSION: 1.33.1
  ZIZMOR_SHA256: 3e6a301c7a820a2501915f5a9de8c0486da82bdec7965f068477538a98743d43

tasks:
  workflows:scan:install:
    desc: Install zizmor at ZIZMOR_VERSION into DIR (linux amd64), checked against ZIZMOR_SHA256 before anything from it runs
    requires:
      vars: [DIR]
    cmds:
      - |
        set -eu
        name=zizmor-x86_64-unknown-linux-gnu.tar.gz
        mkdir -p "{{.DIR}}"
        curl -sSfL --proto '=https' --tlsv1.2 -o "{{.DIR}}/$name" \
          "https://github.com/zizmorcore/zizmor/releases/download/v{{.ZIZMOR_VERSION}}/$name"
        echo "{{.ZIZMOR_SHA256}}  {{.DIR}}/$name" | sha256sum -c -
        tar -xzf "{{.DIR}}/$name" -C "{{.DIR}}" zizmor

  workflows:scan:
    desc: Scan the workflows and the Dependabot config with zizmor at ZIZMOR_VERSION, offline (DIR=<tree> scans another tree under .github/zizmor.yml)
    vars:
      DIR: '{{.DIR | default "."}}'
    preconditions:
      - sh: test "$(zizmor --version)" = "zizmor {{.ZIZMOR_VERSION}}"
        msg: "zizmor is not {{.ZIZMOR_VERSION}} on PATH: run `task workflows:scan:install DIR=<a folder on PATH>` (linux amd64), or install that version"
    cmds:
      - zizmor --offline --no-progress "{{.DIR}}"

  workflows:scan:test:
    desc: Test .github/zizmor.yml, the scan and install tasks and the workflow files (offline)
    cmds:
      - bash .tasks/workflows-scan-test.sh
```

The scanner config, `.github/zizmor.yml`, holds exactly two rules:

```yaml
rules:
  unpinned-uses:
    config:
      policies:
        # docs-kit's publish.yml is pinned by docs-kit release tag, never a
        # SHA (owner decision, 2026-12-11): the ref moves together with
        # .opm-docs-version in one pull request, and task docs:pins:check
        # holds every docs-kit ref to that tag. The org ruleset tags-immutable
        # refuses a moved or re-created tag. Every other action keeps the
        # default, a full commit SHA.
        "open-platform-model/docs-kit/*": ref-pin
  dangerous-triggers:
    ignore:
      # cascade-gates.yml runs on pull_request_target by the release cascade's
      # wiring contract: it checks out no code and runs no code of the pull
      # request, and task cascade:wiring:check holds its trigger, grants and
      # jobs to one fixed shape.
      - cascade-gates.yml
```

The three steps of the job `ci` in `ci.yml`, after "Test the cascade task (offline)" and before
"Login to GHCR (read deps)":

```yaml
      # Offline and before the registry login: the scanner is a downloaded
      # binary, and the registry credential is not yet in the docker config
      # while it runs. The job's own token holds read rights only.
      - name: Install the pinned workflow scanner
        run: |
          task workflows:scan:install DIR="$RUNNER_TEMP/zizmor"
          echo "$RUNNER_TEMP/zizmor" >> "$GITHUB_PATH"

      - name: Workflow scanner tests
        run: task workflows:scan:test

      - name: Scan the workflows
        run: task workflows:scan
```

The first slice adds the first two steps. The last slice adds "Scan the workflows", when the
repository has no finding left.

Each of the five registry login steps takes this form. The step keeps its own name and comment:

```yaml
        env:
          TOKEN: ${{ secrets.GITHUB_TOKEN }}
          ACTOR: ${{ github.actor }}
        run: echo "$TOKEN" | docker login ghcr.io -u "$ACTOR" --password-stdin
```

The script that starts the required check on the release branch reads the repository name from the
runner's own variable: `--repo "$GITHUB_REPOSITORY"`.

The App token step gains four inputs, as `proposal.md` shows. A step that needs another permission
of the App later MUST add its `permission-` input in the same pull request.

The tests are one shell script, `.tasks/workflows-scan-test.sh`, in the form of
`.tasks/openspec-check-test.sh`: at least one line of output for each failed case, exit 1 when a case
fails. It needs the pinned scanner, `task` and mikefarah `yq` v4 on `PATH`, and no network. Its
cases:

| Case | Through | Expected |
| --- | --- | --- |
| An action pinned by a tag | scan of a fixture tree | fails, output holds `[unpinned-uses]` |
| The docs-kit `publish.yml` at a release tag | scan of a fixture tree | passes |
| An expression in a script | scan of a fixture tree | fails, `[template-injection]` |
| `pull_request_target` in another workflow | scan of a fixture tree | fails, `[dangerous-triggers]` |
| `pull_request_target` in `cascade-gates.yml` | scan of a fixture tree | passes |
| An App token step with no permission | scan of a fixture tree | fails, `[github-app]` |
| An App token step with a repository and a permission | scan of a fixture tree | passes |
| A scanner of another version on `PATH` | scan task with a stand-in scanner | fails before it scans, message names `task workflows:scan:install` |
| A download that differs from the pin | install task with a stand-in `curl` | fails, no `zizmor` in the folder |
| A download that matches the pin | install task with a stand-in `curl` and its own sha256 | passes, `zizmor` in the folder |
| The config holds exactly the two exceptions | `.github/zizmor.yml` read as YAML | equal to the expected document |
| No workflow holds an ignore comment of the scanner | the workflow files as text | no `zizmor: ignore` |
| The required job installs the scanner and runs these tests | `ci.yml` read as YAML | the two steps stand in the job `ci`, after the wiring step and before the registry login |
| No script text holds an expression (second slice) | every `run:` value of every workflow | none holds `${{` |
| The App token step names its scope (third slice) | `release.yml` read as YAML | `owner`, `repositories`, and exactly `permission-contents: write` and `permission-pull-requests: write` |
| The required job scans the repository (third slice) | `ci.yml` read as YAML | "Scan the workflows" stands after the tests step and before the registry login |

The fixture trees stand under `.tasks/workflows-scan/testdata/<case>/.github/workflows/`, one
folder for each scan case.

## Risks / Trade-offs

- [The scoped App token is too narrow for the push of the version commit] → The release job fails
  on `main` and no release PR is advanced. The fix is one more `permission-` line. The first run of
  `release.yml` on `main` after the merge shows that the token is minted and that release-please
  runs with it; the push itself shows at the next open release PR.
- [The download of the scanner fails and stops `Validate catalog` before the registry checks] → The
  step fails with the download error as its last lines. A rerun of the job is the remedy, as for
  the opm CLI download of the same job.
- [A bump of the scanner reports new findings on an unchanged tree] → The pin moves only by a
  hand-made pull request, which carries the fixes or the new exceptions.
- [The pin policy accepts any ref of docs-kit, a branch included] → `task docs:pins:check` holds
  every docs-kit ref to the release tag of `.opm-docs-version`, in the same job.
- [The ignore for `cascade-gates.yml` goes by file name] → The wiring check holds the trigger of
  that file to one fixed value.
- [A later scanner release reads nested trees, and the fixtures fail the scan of the repository] →
  The scan fails closed, on the pull request that bumps the scanner. The fixtures then move out of
  the scanned tree.
- [`task check` does not scan, so a finding shows first in CI] → The guide and the release
  reference say to run `task workflows:scan` after a workflow edit.
- [An offline scan does not see an action with a known vulnerability] → Dependabot alerts watch for
  those. The scan gives the same result on the same tree.
- [The branch of this change publishes a dev catalog when it is pushed] → That is today's branch
  publish behaviour for every branch. The login step it runs is the one this change edits.

## Durable decisions

- The workflow scanner runs in the required check, and `task workflows:scan` runs it by hand after
  a workflow edit. A bump of the scanner moves its version and its sha256 together. Lands in
  `references/release-publishing.md`.
- Every scanner exception stands in the scanner config with its reason, and no workflow holds an
  ignore comment. Lands in `references/release-publishing.md`.
- `task check` never runs the scanner, because the branch publish job runs `task check` with a
  write grant. Lands in `references/release-publishing.md`.
- No script text of a workflow holds an expression: a value reaches a script through `env:`. Lands
  in `references/release-publishing.md`.
- The release App token names its repository and its permissions, and a new use of the token adds
  its permission on the step. Lands in `references/release-publishing.md`.
- The fixture trees of the scan tests stand inside the repository, because the scan of the root of
  a git checkout reads only the workflows of the root. When a bump of the scanner makes the scan of
  the repository read the fixtures, they move out of the scanned tree. Lands in
  `references/release-publishing.md`.

## Seam map

Settled at Architecture design.

| Part | Its tests go through | Catches | Misses | Outside systems |
| --- | --- | --- | --- | --- |
| The workflow scan | `task workflows:scan`, on fixture trees and on the repository | A rule that stops refusing, an exception that stops holding, a finding in the repository (an unscoped App token among them), a scan with a scanner of another version | The audits that need the GitHub API; the stricter levels of the scanner | The scanner: the real binary at the pinned version, with no network |
| The scanner install | `task workflows:scan:install`, with a stand-in for the download | An archive that differs from the pin and is still extracted; a matching archive that leaves no binary | That the real download works, and that the committed sha256 is the one of the real release | The GitHub release of the scanner: a stand-in for `curl` that hands over a prepared archive |
| The workflow and config files | The files, read as YAML and as text: `.github/workflows/*.yml`, `.github/zizmor.yml` | A removed or moved scan step, an exception added to the config, an ignore comment in a workflow, an expression in a script text, an App token step that loses a scope input | That GitHub runs the files as written | None |
| What GitHub runs | Not proven by a test | Nothing | That the scoped App token is enough for release-please and for the push of the version commit, and that the three steps run in the required job: no check of the repo can start a workflow. The pull request of this change runs the required job, and the first run of `release.yml` on `main` after the merge mints the token. | GitHub Actions: the real thing, seen only in a run |

The three critical behaviours against the rows: the first two rows and the third catch that the
scan runs and fails on a finding. The third row catches an exception outside the config and a
config with a third exception. The first and the third row catch an App token with no scope; that
the scope is wide enough is the fourth row, which no test proves.

## Interface sheet

Settled at Program design.

### The workflow scan

- **Names:** `task workflows:scan`, with the optional variable `DIR=<tree>`. `task
  workflows:scan:test`. The config file `.github/zizmor.yml`. The pin `ZIZMOR_VERSION` in
  `Taskfile.yml`.
- **What a caller must know:**
  - `DIR` is the tree to scan, by default the repository. The scan reads `.github/workflows/` and
    `.github/dependabot.yml` of that tree. A tree inside the repository is scanned under the config
    of the repository.
  - The scan needs the scanner at the pinned version on `PATH`, and no network and no token.
  - Result: the task passes when the scan reports no finding.
  - Error: the task fails when the scan reports a finding. The output holds, for each finding, its
    audit in square brackets (`[unpinned-uses]`) and the file with its line.
  - Error: the task fails before it scans when the scanner on `PATH` is not the pinned version. The
    message names `task workflows:scan:install`.
  - `task workflows:scan:test` prints at least one line for each failed case and fails when a case fails. It
    needs the pinned scanner, `task` and `yq` on `PATH`.
- **What it hides:** the command line of the scanner, its level, and how it finds its config.

### The scanner install

- **Names:** `task workflows:scan:install DIR=<folder>`. The pin `ZIZMOR_VERSION` and
  `ZIZMOR_SHA256` in `Taskfile.yml`.
- **What a caller must know:**
  - `DIR` is required. The task needs the network, and it installs the linux amd64 binary.
  - Result: the task passes, and `<folder>/zizmor` is the scanner. The caller puts the folder on
    `PATH`.
  - Error: the task fails when the sha256 of the downloaded archive differs from the pin. Nothing
    is extracted.
  - A value of `ZIZMOR_SHA256` on the command line of the task takes the place of the pin for that
    call. The tests use it.
- **What it hides:** the name of the archive, the address of the release, and the order of
  download, check and extract.

### The workflow and config files

- **Names:** the steps "Install the pinned workflow scanner", "Workflow scanner tests" and "Scan
  the workflows" of the job `ci` in `.github/workflows/ci.yml`. The keys `rules.unpinned-uses` and
  `rules.dangerous-triggers` of `.github/zizmor.yml`. The inputs `owner`, `repositories`,
  `permission-contents` and `permission-pull-requests` of the App token step in
  `.github/workflows/release.yml`. The step-level variables `TOKEN` and `ACTOR` of a registry login
  step.
- **What a caller must know:**
  - The three steps stand after the wiring step and before the registry login, in that order.
  - A new exception is a new rule in `.github/zizmor.yml` with its reason, and the test of the
    config changes in the same pull request.
  - A script reads a value of GitHub from its `env:` or from a variable of the runner, never from
    an expression in its text.
- **What it hides:** nothing. These files are read by GitHub as written.

## Libraries

Settled at Program design.

- cargo `zizmor` 1.33.1, new. Installed as the release file of the project for linux amd64, not
  built from the crate. Sheet: `evidence/03-library-check-zizmor/sheet.md`.

## Docs

Settled at Slices and tests.

### New

- A reader must learn that the workflow scanner runs in the required check, that `task
  workflows:scan` runs it by hand after a workflow edit, and that a bump moves the version and the
  sha256 together: `references/release-publishing.md`.
- A reader must learn that every exception stands in `.github/zizmor.yml` with its reason, and that
  `task check` never runs the scanner: `references/release-publishing.md`.
- A reader must learn the three tasks and when to run each: the command table of `AGENTS.md`.

### Changed

- How the release job's App token is scoped. Search the docs for `App token` and
  `RELEASE_APP_PRIVATE_KEY`.
- What to check after a workflow edit. Search the docs for `cascade:wiring:check`.
- How a script gets a value of GitHub. Search the docs for `docker login` and `persist-credentials`.

### Retired

none

### Removed

none

## Slices

### S1: The scanner, its config and its tests

Delivers: The three tasks and the pin; the config with its two exceptions; a test for each rule that the scan refuses and for each exception that it holds; a scanner of another version stops the scan; a wrong archive is not extracted; the required job installs the scanner and runs the tests
Seam: The workflow scan; The scanner install; The workflow and config files
May affect: none
Depends on: none
Done when: `task workflows:scan:test` and `task cascade:wiring:check` pass with the pinned scanner on `PATH`, and `task workflows:scan` on the repository reports exactly six findings, five `template-injection` and one `github-app`.
Evidence: `evidence/02-fixed-tree/README.md` (outside tool: the config, the fixture trees, the install task and the wiring check on a copy of the tree); `evidence/01-scanner-run/README.md` (outside tool: the findings on today's tree)

### S2: No script text holds an expression

Delivers: The five registry login steps take the token and the actor name through `env:`; the script that starts the required check on the release branch reads the repository name from the runner; a test that no script text of a workflow holds an expression
Seam: The workflow scan; The workflow and config files
May affect: none
Depends on: S1
Done when: `task workflows:scan` on the repository reports the one `github-app` finding and no other, and `task workflows:scan:test` and `task cascade:wiring:check` pass.
Evidence: `evidence/02-fixed-tree/README.md` (outside tool: the scan after the login fixes, and the wiring check with a step-level `env:`)

### S3: The App token names its scope, and the required job scans the repository

Delivers: The release App token is limited to this repository, with write on contents and on pull requests; a test of that step; the step "Scan the workflows" in the required job, and a test of it; the rules in the release reference and in the guide
Seam: The workflow scan; The workflow and config files; What GitHub runs
May affect: none
Depends on: S2
Done when: `task workflows:scan` passes on the repository, and `task workflows:scan:test`, `task cascade:wiring:check` and `task check` pass.
Evidence: `evidence/02-fixed-tree/README.md` (outside tool: the scan with every fix reports nothing); `evidence/04-outside-facts/README.md` (the releases of `library` with the same token scope, and the required check of `main`)

### S4: The expression case reads its search input without a pipe

Delivers: The case "no script text of a workflow holds an expression" of `.tasks/workflows-scan-test.sh` gives `grep` its input with no pipe, so that under `pipefail` the result of the search does not depend on a race
Seam: The workflow and config files
May affect: none
Depends on: S2
Done when: `shellcheck .tasks/workflows-scan-test.sh` exits 0 and reports no finding (shellcheck 0.12.0 reported SC2337 on the `grep -F -m1` after a pipe), and `task workflows:scan:test` passes its 16 cases.
Evidence: none
