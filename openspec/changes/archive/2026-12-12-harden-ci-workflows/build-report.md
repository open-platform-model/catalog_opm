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

## Fix round

The first verify pass (verify rules `openspec/verify.md`, base `main`) reported two findings. The
session added a third from a lead of that report. All three went the route Fix, and one code
writer fixed them. No finding needed a test, and none went to the owner.

### Findings

- **A false sentence in a doc (docs check). Fixed.** The new bullet on the release App token in
  `references/release-publishing.md` said that a token with no scope reaches every repository of
  the App installation. The token action says otherwise: with no `owner` and no `repositories`
  the token reaches only the current repository, and with no `permission-` input it holds every
  permission of the installation. So the change narrows the permissions, and it names the
  repository that the token already had. The bullet now says that, and it says why the step sets
  `owner` and `repositories` together: `owner` with an empty `repositories` gives a token for
  every repository of the installation.
- **A decision that stood only in the change folder (code review). Fixed.** The rule that the
  fixture trees of the scan tests stand inside the repository, and move out when a bump of the
  scanner makes the scan read them, is now a bullet of `references/release-publishing.md`. The
  Durable decisions section of `design.md` lists it, and task 3.12 lands it.
- **A test script named in the layout block of `AGENTS.md` (added by the session). Fixed.** The
  verify report listed it as a lead, because the rule stands in the workspace file on the form of
  the docs and not in this repo. That rule binds every repo of the workspace, so the session
  routed it to Fix. The line for `.tasks/` now names folders only.

### Commits of the round

- `5e704e7 docs(references): correct the App token scope and add the fixture rule`

### Questions to the owner

None.

### Leads

Each is a suggestion of the verify report that cites no written rule. None was changed.

- The proposal's third user story names the benefit "cannot reach another repository". The token
  reached only this repository before the change too. The change narrows only the permissions.
- `proposal.md` says the scanner download is about 6 MB. The pinned archive is about 10 MB.
- `design.md` says that the test script prints one line for each failed case. The case on
  expressions prints one line for each workflow file that holds one, and the case on the two
  scanner steps can print two lines.
- The helper `idx` of `.tasks/workflows-scan-test.sh` pipes `yq` into `head -1` under `pipefail`,
  the same class of race that slice S4 removed from another case. With one step of each name
  `yq` prints one line, so the risk is remote.
- The test script runs one `yq` expression twice in the case of the scan step, and the five login
  steps repeat one `env:` block.
- The tasks 1.6, 2.5, 3.11 and 4.2 carry the words "commit type `ci`". Each is a run of the
  gates and no delivery task.
- The second new line of the checklist in `references/release-publishing.md` (on script text and
  on the permissions of the App token) goes one line further than task 3.8, which asked only for
  the scan in the checklist.
- The checkout holds an empty folder `openspec/specs/` that git does not track. The repo guide
  says that the repo has no such folder. It was there before the build, and the build left it.

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: `task check:commit`, exit 0 before the commit of the round

## Fix round

The second verify pass, after the round above, reported six findings, all on the text of docs and
of the plan. The flow allows one round for each verify run, so the six went to the owner. The
owner answered on 2026-12-12: "Yes, fix five and keep the list lines". This round ran on that
word. One code writer fixed five findings and two errors of fact that the pass listed as
suggestions.

### Findings

- **The sentence on the credential overstated a protection (docs check). Fixed.** The release
  reference, a comment of the required job and the design said that no credential is on the
  runner while the scanner runs. Code that runs in a job can reach the job's own GitHub token.
  The texts now say what the order gives: the scan runs before the registry login, so the
  registry credential is not yet in the docker config, and the job holds read rights only. The
  decision on where the scan runs keeps its answer and holds the corrected reason: the ledger
  holds a new entry that replaces the earlier one, and `decisions.md` shows both.
- **A wrong download size in the proposal (docs check). Fixed.** About 10 MB, not about 6 MB.
- **A workflow file named in a rule about `task check` (form rule of the docs). Fixed.** The
  release reference now names the branch publish job in words.
- **One rule in two files (form rule of the docs). Fixed.** The rule that `task check` never runs
  the scanner stands only in the release reference. The row of the command table of `AGENTS.md`
  no longer repeats it.
- **No row in the router for scanner tasks (form rule of the docs). Fixed.** `CONTEXT.md` has one
  new row, for a scanner exception, a scanner bump and a finding of the scan.
- **Two checklist lines of the release reference end with a period (style guide). Kept, by the
  owner's answer.** The three older lines of that list end with a period too. The record is
  under Answers.

Two suggestions of the pass were errors of fact, and the same writer corrected them:

- The design and the header comment of the test script said that the script prints one line for
  each failed case. They now say at least one line.
- The third user story of the proposal said that a fault in the release job cannot reach another
  repository. The token reached only this repository before the change, so the story now names
  what the change gives: the fault cannot use another permission of the App.

### Commits of the round

- `71cd5ae docs(references): state what the scan order protects`

### The owner's answers

- On the six findings of the second pass, 2026-12-12: "Yes, fix five and keep the list lines".
- A standing answer for every build of this stage, 2026-12-12: the commits of the branch keep
  their scopes, also a scope that the repo guide does not list. No verify pass reported a scope
  of this change, so this answer has no record line here.
- The rule for the pull request title, from the same standing answers: the title lands on `main`,
  and a repo-wide CI change with no fitting scope takes the form `ci: <description>`. The title
  of the pull request of this change is now `ci: add the workflow scanner and fix its findings`.

### Answers

- Answer: past | 3ace55012c653a7a00d7fa169406b6f8f8fd99fb | keep | two one-sentence checklist lines of references/release-publishing.md end with a period, as the older lines of that list do | 2026-12-12T17:06Z

### Leads

Each cites no written rule. None was changed.

- The helper `idx` of `.tasks/workflows-scan-test.sh` pipes `yq` into `head -1` under `pipefail`.
  With one step of each name the risk is remote.
- The test script runs one `yq` expression twice in the case of the scan step, and the five login
  steps repeat one `env:` block.
- The install task downloads the scanner with no retry. The steps that install the opm CLI retry
  five times, so a download that fails once fails the required check.
- The tasks 1.6, 2.5, 3.11 and 4.2 carry the words "commit type `ci`". Each is a run of the
  gates and no delivery task.
- The second new line of the checklist in `references/release-publishing.md` goes one line
  further than task 3.8 asked.
- The layout block of `AGENTS.md` holds a line for the file `.github/zizmor.yml`. The path is
  fixed by the tool, and the block already lists files.

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: `task check:commit`, exit 0 before the commit of the round

## Text fixes after the last verify pass

The third verify pass, after the second round above, reported one finding, on text. The owner's
answer of 2026-12-12 covers it: when a verify pass after the extra round still holds only text
findings, "The session fixes the text and sends the result for your review". The text is
corrected in one commit, the checks of the repo run again, and no further verify pass runs. The
result review treats the third pass, with the fixes listed here, as the verify of the change.

### The finding and its fix

- **A false clause in this report (docs check). Fixed.** A lead of the first fix round said that
  the five login steps repeat one `env:` block "which workflow YAML does not let them share". A
  workflow file can share such a block with a YAML anchor, so the clause was false for the three
  login steps of `release.yml`. The clause is removed from that lead.

### A suggestion of that pass, corrected in the same commit

- The In scope list of `proposal.md` did not name `CONTEXT.md`, which the second round changed.
  The list now names it.

### Leads of that pass

Each cites no written rule, or is a suggestion. None was changed.

- `decisions.md` says that the change is cut into three slices. The build added a fourth, a fix
  slice. The file is a print of the ledger and takes no hand edit, and the plan's decision was
  three slices; the Slices section of this report names the fourth.
- The three login steps of `release.yml` repeat one `env:` block that a YAML anchor could share.
  The plan fixed the form of each login step.
- The paragraph at the top of `references/release-publishing.md` that says what the file covers
  does not name the workflow scanner, though the router now sends scanner work to that file.
- In `decisions.md`, the entry on where the scan runs shows the same text before and after,
  because only its reason changed.
- The commit `71cd5ae` has the scope `references` and also changes a comment of the required job,
  the header comment of the test script, `AGENTS.md` and `CONTEXT.md`. The owner's standing
  answer keeps the scopes of the branch commits.
- The commit titles `3ace550` and `5e704e7` write "App" with a capital letter. The commit rule
  says lowercase and does not say whether a product noun counts.
- List items of one sentence in the proposal end with a period. The style guide of the workspace
  limits itself to docs that people write.

### Checks after the fix

`task check:commit` and `task check` each ran alone on the corrected tree and passed.

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: `task check:commit`, exit 0 before the commit
