## 1. The scanner, its config and its tests

- [x] 1.1 Add the variables `ZIZMOR_VERSION` and `ZIZMOR_SHA256` and the tasks `workflows:scan:install`, `workflows:scan` and `workflows:scan:test` to `Taskfile.yml`, as `design.md` gives them
- [x] 1.2 Add `.github/zizmor.yml` with its two exceptions, each with its reason as a comment
- [x] 1.3 Add `.tasks/workflows-scan-test.sh` and the fixture trees under `.tasks/workflows-scan/testdata/`: the seven scan cases, the two cases of the scanner version and the install, the matching install, the config held to its two exceptions, no ignore comment in a workflow, and the two scanner steps of the job `ci`
- [x] 1.4 Add the steps "Install the pinned workflow scanner" and "Workflow scanner tests" to the job `ci` of `.github/workflows/ci.yml`, after "Test the cascade task (offline)" and before "Login to GHCR (read deps)"
- [x] 1.5 Show the Done when line: with the pinned scanner on `PATH`, `task workflows:scan` on the repository reports exactly six findings, five `template-injection` and one `github-app`
- [x] 1.6 `task workflows:scan:test` and `task check` green (commit type `ci`)

## 2. No script text holds an expression

- [x] 2.1 Give the five registry login steps (`ci.yml`, `branch-publish.yml`, three in `release.yml`) the token and the actor name through `env:` as `TOKEN` and `ACTOR`, both quoted in the script
- [x] 2.2 Make the script that starts the required check on the release branch read `$GITHUB_REPOSITORY`
- [x] 2.3 Add the case to `.tasks/workflows-scan-test.sh`: no `run:` value of any workflow holds `${{`
- [x] 2.4 Show the Done when line: `task workflows:scan` on the repository reports the one `github-app` finding and no other
- [x] 2.5 `task workflows:scan:test` and `task check` green (commit type `ci`)

## 3. The App token names its scope, and the required job scans the repository

- [x] 3.1 Add `owner`, `repositories`, `permission-contents: write` and `permission-pull-requests: write` to the App token step of `.github/workflows/release.yml`
- [x] 3.2 Add the step "Scan the workflows" to the job `ci` of `ci.yml`, after "Workflow scanner tests"
- [x] 3.3 Add the two cases to `.tasks/workflows-scan-test.sh`: the App token step names its scope, and the job `ci` scans the repository before the registry login
- [x] 3.4 Land the durable decision on the scan in `references/release-publishing.md`: it runs in the required check, `task workflows:scan` runs it by hand after a workflow edit, and a bump moves the version and the sha256 together
- [x] 3.5 Land the durable decision on exceptions in `references/release-publishing.md`: each stands in `.github/zizmor.yml` with its reason, and no workflow holds an ignore comment
- [x] 3.6 Land the durable decision on `task check` in `references/release-publishing.md`: it never runs the scanner, because the branch publish job runs it with a write grant
- [x] 3.7 Land the durable decision on script text in `references/release-publishing.md`: a value reaches a script through `env:`, never through an expression in its text
- [x] 3.8 Land the durable decision on the App token in `references/release-publishing.md`: it names its repository and its permissions, and a new use adds its permission on the step; add the scan to the checklist of that file
- [x] 3.9 Add the three tasks to the command table of `AGENTS.md`
- [x] 3.10 Show the Done when line: `task workflows:scan` passes on the repository
- [x] 3.11 `task workflows:scan:test` and `task check` green (commit type `ci`)
- [x] 3.12 Land the durable decision on the scan fixtures in `references/release-publishing.md`: they stand inside the repository because the scan reads only the workflows of the root of a git checkout, and they move out when a scanner bump makes the scan read them

## 4. The expression case reads its search input without a pipe

- [x] 4.1 In `.tasks/workflows-scan-test.sh`, give the `grep` of the case "no script text of a workflow holds an expression" its input with no pipe, so that `shellcheck` reports no finding on the file
- [x] 4.2 `task workflows:scan:test` and `task check` green (commit type `ci`)
