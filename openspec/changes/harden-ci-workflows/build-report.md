# Build report: harden-ci-workflows

Base: main

The repo has no specs, so the build ran without the test steps: one code writer built each slice
and showed its Done when line, and no commit carries a `Tests-For` trailer.

## Slices

- **S1: The scanner, its config and its tests.**
  `1ae97c0 ci(workflows): add the pinned scanner with its config and tests`.
  Done when shown: `task workflows:scan:test` passed its 13 cases, `task cascade:wiring:check`
  passed, and `task workflows:scan` on the repository reported exactly six findings, five
  `template-injection` and one `github-app`. `task check` passed.
- **S2: No script text holds an expression.**
  `ec9aa0a ci(workflows): pass the login token and actor through env`.
  Done when shown: `task workflows:scan` on the repository reported the one `github-app` finding
  and no other, and `task workflows:scan:test` (14 cases) and `task cascade:wiring:check` passed.
- **S3: The App token names its scope, and the required job scans the repository.**
  `3ace550 ci(workflows): scope the release App token and scan in the required job`.
  Done when shown: `task workflows:scan` passed on the repository with no finding, and
  `task workflows:scan:test` (16 cases), `task cascade:wiring:check` and `task check` passed.
- **S4: The expression case reads its search input without a pipe** (a fix slice, added in the
  build). `3c4e6fa ci(workflows): search the run values without a pipe in the scan test`.
  Done when shown: `shellcheck .tasks/workflows-scan-test.sh` exits 0 with no finding, and
  `task workflows:scan:test` passed its 16 cases.

## Assumptions of the writers

- S1: none.
- S2: How deep does the test look for a `run:` value? At every depth of each workflow file, so a
  nested job is covered.
- S2: How does a hit report? One failure line for each workflow file, counted as one case.
- S3: Where do the new rules go in `references/release-publishing.md`? In the section on branch
  builds, credentials and caches, which already holds the credential and permission rules.
- S3: How does the test find the App token step? By its step id `app-token` in the job
  `release-please`, not by its name or its position.
- S3: Does the test of the scan step count the steps of that name? No. It reads the first step of
  the name, as the earlier cases do.
- S3: May a doc name `zizmor` and `.github/zizmor.yml`? Yes. A doc names files, not lines or
  headings.
- S4: Is a here-string the right input for the search? Yes. It is the form that the linter
  suggests, and it needs no temporary file.
- S4: What happens when `yq` cannot read a workflow file? The test script stops with an error,
  and the case does not pass in silence.
- Docs pass: Does the layout block of `AGENTS.md` list `.github/zizmor.yml`? Yes. The rules point
  a reader to that file, and the layout did not show it.
- Docs pass: Does the list of `task check` gates in `README.md` need the scan? No. The scan is
  not in `task check`.

## Bugs, fix slices and leads

- **One bug, fixed in the fix slice S4.** The writer of S3 reported it as left: shellcheck 0.12.0
  gave the warning SC2337 on the test case of S2 ("no script text of a workflow holds an
  expression"), because a search with `grep -m1` stood after a pipe under `pipefail`. The result
  of the case was right, and no check of the repo runs shellcheck. S4 removed the pipe.
- No lead.

## Disputed tests and guard tests

None. The repo has no tests-first step.

## Base failures and checkout failures

None. `task check:commit` and `task check` passed on the tree before the first slice. No command
ran in a changed form.

## Failed checks

None. The check command passed before every commit, at the first run.

## Stops

- **A resume.** An earlier build session of this change stopped on 2026-12-12 in the middle of
  slice S1, before any commit of the build: the account of the session changed, and the agent
  could send nothing more. This run resumed at S1, at its first step. The uncommitted files of
  the stopped session were set aside in a git stash named "leftover of the stopped build", and no
  writer of this run read them. There are no earlier slices, so this report holds every
  assumption, bug and check of the build.

## Rules and commands

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: `task check:commit`, exit 0 before each commit of the build

## Docs

The docs commit: `4953449 docs(agents): list the workflow scan files in the layout`. It adds the
scan tests, their fixture trees and the scanner config to the layout block of `AGENTS.md`. The
check command passed after it.

## Tools of this machine

- The scanner zizmor 1.33.1 is not installed on the machine. The build used a copy in the run
  folder whose archive matches the committed sha256. The writer of S1 also ran
  `task workflows:scan:install` once for real into a scratch folder: the download matched the
  committed sha256, and the binary printed `zizmor 1.33.1`.
- Local Task is 3.52.0, yq is v4.54.3, shellcheck is 0.12.0.

## Not proven by the build

- That the scoped App token is enough for release-please and for the push of the version commit.
  The first run of `release.yml` on `main` after the merge shows the token, and the next open
  release pull request shows the push.
- That the three scanner steps run in the required job on GitHub. The pull request of this change
  runs that job when the build commits are pushed.
