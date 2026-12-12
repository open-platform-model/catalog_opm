# Decisions

The ledger tool printed this file from questions.yaml. Do not edit it: the next print writes it again.

## Least confident

### How is the docs-kit tag pin excepted?

> A pin policy for the docs-kit repository only: a ref is enough there, and every other action needs a full commit SHA

**Doubt:** The policy accepts any ref of the docs-kit repository, a branch included; only the docs pin check holds the ref to a release tag.

### How is the trigger of the cascade gates excepted?

> An ignore of the trigger audit for that one file, in the config

**Doubt:** The ignore goes by file name, so the scanner would not report a second dangerous trigger in that file; only the wiring check refuses it.

### Which scope does the release App token get?

> This repository only, with write on contents and on pull requests

**Doubt:** No run of this repo has shown that write on contents and on pull requests is enough for the push of the version commit to the release branch; if it is not, the release job fails on main until a fix lands.

### Test seam of the workflow scan: where do its checks go?

> The scan task, on small fixture trees and on the repository

**Doubt:** The scan of the repository passes beside the fixture trees only because the scanner reads a git checkout by its root alone; a later scanner release that reads nested trees would fail the scan until the fixtures move.

### Which local check tasks run the scan?

> None: task check and task check:commit stay as they are, and the required job runs the scan as its own steps

**Doubt:** A developer who runs task check after a workflow edit sees no finding before the pull request does, and the guide must say to run the scan by hand.

## Changed in the build

### Where in CI does the scan run?

- **Before:** As steps of the required Validate catalog job, after the offline checks and before the registry login
- **Now:** As steps of the required Validate catalog job, after the offline checks and before the registry login
- **Decided by:** agent

## Product design

| Decision | Decided | By |
| --- | --- | --- |
| Which findings of the workflow scanner are fixed before 1.0.0? | Every scanner finding, in one change for each repo | owner |
| How is the docs-kit publish workflow pinned? | By release tag, with a recorded scanner exception | owner |
| Do the hardening changes add a workflow scanner to CI? | Fixes, and the scanner as a check on every pull request | owner |
| What happens to each of the eleven findings that the scanner reports in catalog_opm? | Fix the five registry login scripts and the scope of the release App token; except the docs-kit tag pin (four findings) and the trigger of the cascade gates, each with its reason | agent |
| Is the expression in the script that starts the required check on the release branch also taken out of the script text? | Yes: the script reads the repository name from the environment, and a check holds that no script text of any workflow has an expression | agent |
| How strict is the scan that gates a pull request? | The default level, offline, and any finding fails | agent |
| Does this change also make the floating Task version exact? | No: the five steps that install Task as 3.x stay as they are | agent |
| How far does the change go in the branch publish workflow? | Its registry login script only | agent |

### Which findings of the workflow scanner are fixed before 1.0.0?

> Every scanner finding, in one change for each repo

**Why:** The owner, on 2026-12-11, in the thread of the road to 1.0.0: "I would also do the hardening pass."

**Not chosen:**

- Only the findings on the release path: Known findings ship in 1.0.0

---

### How is the docs-kit publish workflow pinned?

> By release tag, with a recorded scanner exception

**Why:** The owner, on 2026-12-11, in the thread of the road to 1.0.0: "I believe we have immutable tags configured in github, which should garantuee this"

**Not chosen:**

- By full commit SHA: Two pins of one release that can drift, and a pin check that no longer reads a tag

---

### Do the hardening changes add a workflow scanner to CI?

> Fixes, and the scanner as a check on every pull request

**Why:** The owner, on 2026-12-12, in the thread of the road to 1.0.0: "Fixes, and the scanner as a check on every pull request (your recommendation)"

**Not chosen:**

- Fixes only: Nothing stops a finding from coming back

---

### What happens to each of the eleven findings that the scanner reports in catalog_opm?

> Fix the five registry login scripts and the scope of the release App token; except the docs-kit tag pin (four findings) and the trigger of the cascade gates, each with its reason

**Why:** The six fixes change no behaviour of a workflow, and each of the two exceptions rests on a written decision.

**Not chosen:**

- Fix all eleven, the docs-kit pin and the cascade gates trigger included: The owner decided that the docs-kit pin stays a tag, and the release cascade's wiring contract fixes the trigger of the cascade gates: the wiring check refuses any other trigger
- Fix the five login scripts only, and except the App token with a reason: A token with every permission of the App installation is the finding with the largest reach, and library shows that two permissions are enough

---

### Is the expression in the script that starts the required check on the release branch also taken out of the script text?

> Yes: the script reads the repository name from the environment, and a check holds that no script text of any workflow has an expression

**Why:** The scanner reports the line only at its stricter level, as low. One rule for every script is easier to follow than a rule with an unwritten exception.

**Not chosen:**

- No: the scanner does not report it at its default level: The line has the same pattern as the five reported ones, and a rule that reads no script text holds no expression is simpler to keep than a list of safe values

---

### How strict is the scan that gates a pull request?

> The default level, offline, and any finding fails

**Why:** The default level holds every finding of the October list. An offline scan gives the same result on the same tree, with no credential.

**Not chosen:**

- The stricter level, which also asks for a comment on every permission and a concurrency group on every workflow: It adds 16 findings of low severity that are style, and the fixes of this change would drown in them
- The default level with the audits that need the GitHub API: The scanner would need a token, and its result would change with the state of GitHub and not only with the tree

---

### Does this change also make the floating Task version exact?

> No: the five steps that install Task as 3.x stay as they are

**Why:** The hardening pass fixes the floating Task version only where the October list has it, which is core.

**Not chosen:**

- Yes: every step names an exact Task version: The scanner does not report it, it was not on the October list of this repo, and an exact version in five steps has no tool that moves it

---

### How far does the change go in the branch publish workflow?

> Its registry login script only

**Why:** The flaw is accepted and tracked elsewhere. This change takes the token out of the script text there and changes nothing else.

**Not chosen:**

- Also the rule on which branches may publish: The owner accepted the branch publish flaw for 1.0.0 on 2026-12-11, and issue 36 of the org workflow repo tracks its fix

---

### Critical behaviours

No behaviour of this change is marked as critical.

## Architecture design

| Decision | Decided | By |
| --- | --- | --- |
| Which scanner runs? | zizmor at the exact version 1.33.1 | agent |
| How does CI get the scanner? | The release file of the scanner for linux amd64, checked against a committed sha256 before anything of it is extracted | agent |
| Where do the version and the sha256 of the scanner live? | Two variables of Taskfile.yml | agent |
| Where are the scanner exceptions written? | In one config file, .github/zizmor.yml, each with its reason as a comment | agent |
| How is the docs-kit tag pin excepted? | A pin policy for the docs-kit repository only: a ref is enough there, and every other action needs a full commit SHA | agent |
| How is the trigger of the cascade gates excepted? | An ignore of the trigger audit for that one file, in the config | agent |
| Which scope does the release App token get? | This repository only, with write on contents and on pull requests | agent |
| How does a registry login script get the token and the actor name? | Through a step-level env, as TOKEN and ACTOR, both quoted in the script | agent |
| Test seam of the workflow scan: where do its checks go? | The scan task, on small fixture trees and on the repository | agent |
| Test seam of the scanner install: where do its checks go? | The install task, with a stand-in for the download | agent |
| Test seam of the workflow and config files: where do their checks go? | The files themselves, read as YAML | agent |
| Test seam of what GitHub runs: where do its checks go? | Not proven by a test | agent |
| Where in CI does the scan run? | As steps of the required Validate catalog job, after the offline checks and before the registry login | agent |

### Which scanner runs?

> zizmor at the exact version 1.33.1

**Why:** zizmor is the scanner that found the October list. Version 1.33.1 is its newest release, 20 days old on 2026-12-12, with no flag on its sheet.

**Not chosen:**

- actionlint: It checks the syntax and the types of a workflow, and not the findings of the October list
- zizmor at its newest version at each run: A new scanner release could fail a pull request that changed no workflow

---

### How does CI get the scanner?

> The release file of the scanner for linux amd64, checked against a committed sha256 before anything of it is extracted

**Why:** The repo installs its other downloaded tools the same way: the opm CLI and the docs tool are release files checked against a checksum. library's written rule asks for this form, and the six repos share one form.

**Not chosen:**

- The official action of the scanner: The action downloads the scanner itself, so the repo would hold no checksum of what runs
- An install from the Python package index: It needs one more tool on the runner, and the repo would hold no checksum of the file

---

### Where do the version and the sha256 of the scanner live?

> Two variables of Taskfile.yml

**Why:** The task that installs and the task that scans read the same two lines, in CI and on a developer machine. The other five repos of the hardening pass use the same place.

**Not chosen:**

- A pin file at the repo root, as the opm CLI and the docs tool have: The pin files of this repo hold one release tag each, and the scanner needs a version and a checksum that move together
- The workflow file: A developer machine would then scan with another version than CI

---

### Where are the scanner exceptions written?

> In one config file, .github/zizmor.yml, each with its reason as a comment

**Why:** One file shows every exception at once, and a check can hold the file to exactly its two exceptions.

**Not chosen:**

- As ignore comments in the workflow files: The exceptions would be spread over three files, and a new one would not stand out in a review

---

### How is the docs-kit tag pin excepted?

> A pin policy for the docs-kit repository only: a ref is enough there, and every other action needs a full commit SHA

**Why:** The policy names the one repository that the owner's decision covers, and leaves the rule strict for every other action.

**Not chosen:**

- An ignore of the pin audit for docs.yml and release.yml: It would also hide any other action in those two files that is not pinned by a SHA

---

### How is the trigger of the cascade gates excepted?

> An ignore of the trigger audit for that one file, in the config

**Why:** The workflow checks out no code and runs no code of the pull request, and the wiring check holds its trigger, grants and jobs to one fixed shape.

**Not chosen:**

- Move the cascade gates to the pull_request trigger: The wiring contract of the release cascade fixes the trigger, and the wiring check of this repo refuses any other

---

### Which scope does the release App token get?

> This repository only, with write on contents and on pull requests

**Why:** The job uses the token for release-please (the release branch, the release pull request and its labels, the tag and the release) and for one push of the version commit to the release branch. library has released three times with this scope.

**Not chosen:**

- This repository only, with every permission of the installation: The scanner still reports a token with no permission named
- Write on contents, pull requests and issues: No step of the job uses the issues permission: release-please labels the release pull request through the pull request permission, as library's releases show

---

### How does a registry login script get the token and the actor name?

> Through a step-level env, as TOKEN and ACTOR, both quoted in the script

**Why:** The docs-kit publish workflow already logs in this way. A step-level env passes the wiring check, which reads only the env of a workflow and of the two key jobs.

**Not chosen:**

- Through the docker login action: It adds an action to three publish workflows, and Dependabot pull requests for it

---

### Test seam of the workflow scan: where do its checks go?

> The scan task, on small fixture trees and on the repository

**Why:** The task is the one way that CI and a developer run the scanner, so a check there sees the config, the version and the command line together.

---

### Test seam of the scanner install: where do its checks go?

> The install task, with a stand-in for the download

**Why:** The task is the only caller of the download, and a stand-in for curl lets a check hand it a wrong archive with no network.

---

### Test seam of the workflow and config files: where do their checks go?

> The files themselves, read as YAML

**Why:** The scan steps of the required job, the scope of the App token, the exceptions of the config and the script texts are lines of files. The wiring check of the repo reads workflow files the same way.

---

### Test seam of what GitHub runs: where do its checks go?

> Not proven by a test

**Why:** No check of the repo can start a workflow. That the scoped App token is enough for release-please and for the push of the version commit, and that the three steps run in the required job, shows only in a real run: the pull request of this change runs the required job, and the first run of release.yml on main after the merge mints the token.

---

### Where in CI does the scan run?

> As steps of the required Validate catalog job, after the offline checks and before the registry login

**Why:** Only the required check holds a pull request back. The scan runs before the registry login, so the registry credential is not yet in the docker config while the downloaded binary runs. The job's own GitHub token is reachable by every process of the job, and the job holds read rights only.

**Not chosen:**

- As a job of its own: The main branch requires only Validate catalog, so a job of its own would report a finding and not block the merge, until the owner changes the ruleset
- As steps at the end of the Validate catalog job, after the docs pin check: The scanner is a downloaded binary, and after the registry login a credential for the registry stands on the runner

## Program design

| Decision | Decided | By |
| --- | --- | --- |
| What does a caller of the scan use? | Three tasks: workflows:scan with an optional DIR for another tree, workflows:scan:install with a required DIR, and workflows:scan:test | agent |
| How does a caller tell a finding from a scanner that is missing or of another version? | The scan task checks the version of the scanner on PATH first and stops with a message that names the install task; a finding is the scanner's own output and exit | agent |
| What are the files called, and where do they stand? | The test script .tasks/workflows-scan-test.sh, and its fixture trees under .tasks/workflows-scan/testdata/, one folder for each case | agent |
| Which local check tasks run the scan? | None: task check and task check:commit stay as they are, and the required job runs the scan as its own steps | agent |
| Where do the rules of this change land for a later author? | In the release reference of the repo, in its section on credentials and in its checklist, and in the command table of the repo guide | agent |

### What does a caller of the scan use?

> Three tasks: workflows:scan with an optional DIR for another tree, workflows:scan:install with a required DIR, and workflows:scan:test

**Why:** The same three names work in every repo of the hardening pass. The scan task hides the command line of the scanner and its level.

**Not chosen:**

- One script under .tasks/ with subcommands: The other five repos of the hardening pass use the three task names, and a caller would have to learn another form here

---

### How does a caller tell a finding from a scanner that is missing or of another version?

> The scan task checks the version of the scanner on PATH first and stops with a message that names the install task; a finding is the scanner's own output and exit

**Why:** A wrong version must never scan: its findings could differ. The two failures read differently, so a developer knows which one it is.

**Not chosen:**

- The scan task installs the scanner itself when it is missing: A scan would then need the network, and a task that scans would also write a binary

---

### What are the files called, and where do they stand?

> The test script .tasks/workflows-scan-test.sh, and its fixture trees under .tasks/workflows-scan/testdata/, one folder for each case

**Why:** The repo keeps its task scripts and their tests under .tasks/, and the cascade task keeps its fixtures in a testdata folder there.

**Not chosen:**

- Fixture trees under .github/: A workflow file under .github/workflows/ of the repo would run on GitHub

---

### Which local check tasks run the scan?

> None: task check and task check:commit stay as they are, and the required job runs the scan as its own steps

**Why:** A downloaded binary stays out of every job that can write. The required check still fails on a finding, and a developer runs task workflows:scan by hand after a workflow edit.

**Not chosen:**

- task check runs the scanner tests and the scan, as in library: The branch publish job runs task check while it holds the write grant on packages, so the downloaded scanner would have to be installed and run in a job that can publish

---

### Where do the rules of this change land for a later author?

> In the release reference of the repo, in its section on credentials and in its checklist, and in the command table of the repo guide

**Why:** The release reference already holds the rules on grants, credentials and caches of the workflows, and the guide holds every task.

**Not chosen:**

- They stay with the change: An archived change must not be the only home of a rule that the next workflow edit has to follow

## Slices and tests

| Decision | Decided | By |
| --- | --- | --- |
| How is the change cut into slices? | Three slices: the scanner with its config, its tests and its install and test steps in CI; then the registry login scripts and the repository name out of the script texts; then the scope of the App token, the scan of the repository in CI, and the docs | agent |

### How is the change cut into slices?

> Three slices: the scanner with its config, its tests and its install and test steps in CI; then the registry login scripts and the repository name out of the script texts; then the scope of the App token, the scan of the repository in CI, and the docs

**Why:** The first slice ends green while the repository still has six findings, because CI does not scan the repository yet. Each later slice takes its own findings away, and the last one turns the scan of the repository on.

**Not chosen:**

- One slice: The scanner and its tests could not be shown green before the fixes, so a wrong exception would hide behind them
- Two slices: the scanner, then every fix: The script texts touch three workflows and the App token touches the release job alone; apart, each fix starts from a scan that is red for exactly its own findings
