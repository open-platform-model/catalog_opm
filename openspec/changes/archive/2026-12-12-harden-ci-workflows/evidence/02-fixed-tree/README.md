# The proposed edits on a copy of the tree

Run on 2026-12-12 on a throwaway copy of `.github/`, `.tasks/` and `Taskfile.yml` of `main` at
`1dbaa13`, with zizmor 1.33.1 and the repo's own wiring check. Outside tool: this folder shows how
the scanner reads its config and collects its inputs. The files here are drafts for the reader; the
build writes the real ones.

- `proposed-zizmor-config.txt`: the config with its two exceptions.
- `proposed-github.diff.txt`: the config, the six script lines, the App token scope and the three
  steps of the `Validate catalog` job.
- `proposed-taskfile.diff.txt`: the pin and the install and scan tasks.
- `scan-after.txt`: the scan of the copy, as a git checkout, with the config, the fixes and the
  fixture trees: no finding.
- `scan-copy-without-git.txt`: the same scan while the copy had no `.git` entry (see the last
  finding below).

## What the trial showed

1. With the config alone the scan still reports six findings: five `template-injection` and one
   `github-app`. The two exceptions take away the four docs-kit findings and the trigger of
   `cascade-gates.yml`, and nothing else.
2. With the config and the fixes the scan reports nothing and exits 0. The stricter levels then
   hold only `undocumented-permissions` (12) and `concurrency-limits` (4).
3. `github-app` is quiet once the step names `owner`, `repositories` and two `permission-` inputs.
4. No script text of a workflow holds an expression after the fixes. Counted with `yq` over the
   `run:` values of every step: six before, none after.
5. The wiring check (`bash .tasks/cascade/wiring-check.sh`, offline) passes with the three new
   steps after "Test the cascade task (offline)" and before "Login to GHCR (read deps)", and with a
   step-level `env:` on each login step.
6. Fixture trees under `.tasks/workflows-scan/testdata/<case>/.github/workflows/`, scanned one by
   one with `task workflows:scan DIR=<tree>`, are read under the config of the repository:
   - an action pinned by a tag: `unpinned-uses`, the task fails;
   - the docs-kit `publish.yml` at a release tag: no finding;
   - an expression in a script: `template-injection`, the task fails;
   - `pull_request_target` in a workflow of another name: `dangerous-triggers`, the task fails;
   - the same workflow under the name `cascade-gates.yml`: no finding;
   - an App token step with only `client-id` and `private-key`: `github-app`, the task fails;
   - the same step with `owner`, `repositories` and one `permission-` input: no finding.
7. A scanner of another version on `PATH` stops the scan task before it scans, with the message
   that names the install task.
8. The install task with a wrong sha256 fails at `sha256sum -c` and extracts nothing: the folder
   holds only the archive.
9. The install task with a stand-in `curl` on `PATH` (a script that copies a prepared archive to
   the `-o` target) needs no network. With the committed pin it fails at `sha256sum -c` and leaves
   only the archive. With `ZIZMOR_SHA256=<sha256 of the prepared archive>` on the command line of
   the task it passes, and the folder holds `zizmor`. So a value on the command line takes the
   place of the variable of `Taskfile.yml`, and a test can run both cases offline.
10. A scan of the repository root reads the fixture trees only when the root holds no `.git` entry.
   With a `.git` folder (a clone) or a `.git` file (a linked worktree), the scan reads the
   workflows of the root alone, and the fixtures with their findings do not fail it. In a copy with
   no `.git` entry, the same scan reports the findings of the fixtures (`scan-copy-without-git.txt`). CI and a
   developer both scan a git checkout.
