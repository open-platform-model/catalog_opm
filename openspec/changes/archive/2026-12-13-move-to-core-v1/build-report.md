# Build report: move-to-core-v1

Base: main

The repo has no specs, so the build ran without the test steps: one code writer built each slice
and showed its Done when line, and no commit carries a `Tests-For` trailer. The local `main` of the
checkout was behind the remote, so every range of the build used `origin/main`.

Before the first slice, the build merged `origin/main` into the working branch:
`9f61738 Merge remote-tracking branch 'origin/main' into move-to-core-v1`. The merge brought one
commit, the pin of the opm CLI at `v1.0.0-beta.14`, which the first task of the first slice needs.

## Slices

- **S1: The catalog builds on core 1.2.0.**
  `87b3c49 feat(deps): move the catalog to core 1.2.0`.
  Done when shown: `task check` passed (69 members listed, all 76 rendered-output fixtures, the
  index unchanged, both docs bundles) and `task -x deps:cascade:test` passed with
  `CASCADE_TEST_SET=offline` and with `all`. `git grep -n 'core@v2' -- src .tasks/cascade` printed
  nothing. `bash .tasks/cascade/pins.sh WORKTREE` printed the core row with `opmodel.dev/core@v1`
  and `v1.2.0`. The sha256 of `pins.sh`, `cascade.sh` and `classes` equal the three values of the
  design. The step "Publish gates dry-run" of the required job, run word for word with the opm CLI
  `v1.0.0-beta.14` of the release, reported `36 compared, 0 refused` in the compat gate, and its one
  refusal was the version that the registry already holds.
- **S2: The text names core 1.**
  `c012a48 docs: name core 1 as the schema of the catalog`.
  Done when shown: `git grep -n 'core@v2' -- . ':!CHANGELOG.md' ':!openspec/changes'` printed one
  line, the Mentions rule of `AGENTS.md`. `references/cascade-wiring.md` holds the section "Moving
  core across a major" with its two rules. `task check` passed with both docs bundles, and
  `task workflows:scan:test` passed its 16 cases.
- **S3: The org workflows are pinned at the commit that knows the new files.**
  `6ed7498 ci(deps): pin the cascade to .github bb1a288`.
  Done when shown: `bash .tasks/cascade/wiring-check.sh --pin-on-main` printed
  `cascade wiring: ok, .github bb1a288e411b24dd08bf94f5813a0f8fefebb984 (.github main)`. The sha256
  of `pins.sh`, `classes` and `cascade.sh` equal the three rows of `mirror_sources` for the catalog
  at that commit. The pin reader of the org workflow repo at that commit, with
  `CASCADE_PINS_REPO=catalog_opm`, printed the same two rows as `bash .tasks/cascade/pins.sh HEAD`.
  `task check` passed, and `task workflows:scan:test` passed its 16 cases with the pinned scanner
  on `PATH`. The copy of the wiring check equals the file at that commit, and `CITE_LINT_REF`
  equals the default of the cite-lint workflow there, so neither changed.

## Assumptions of the writers

- S1: none that changed a file. The writer ran `task check` against a temporary copy of the git
  index, because the format check compares the tree with the index. The session ran the same
  checks again on the staged tree.
- S2: Does the new section name every text place? It names the six files that hold the eight
  places, and it adds that a second core key after `task tidy` means that a file still imports the
  old major.
- S2: Does a sentence that the new rule makes false stay? No. Two sentences of
  `references/cascade-wiring.md` said that a pin pull request changes the six commit ids and
  nothing else. Each gained a short exception that points to the new section, so the rule itself
  is stated once.
- S2: Does the durable-decisions check need more than the target file? No. It tests that the file
  exists.
- S3: Where are the files of the org workflow repo? Under `.github/scripts/cascade/` there, not in
  a folder `wiring/` at its root.
- S3: Does the data file of the wiring check change? No. The partner change touched no workflow,
  no action and no wiring check, so no input and no caller shape changed.
- Session: The commit of S2 has no scope, because it is a docs change across the whole repo.

## Bugs, fix slices and leads

None. No writer fixed or left a bug, and the build added no fix slice.

## Disputed tests and guard tests

None. The repo has no tests-first step.

## Base failures and checkout failures

None. `task check:commit` passed on the merged tree before the first slice. No command ran in a
changed form.

## Failed checks

None. The check command passed before every commit, at the first run.

## Stops

- **A stop that waited for the partner change.** After S2 closed, the build stopped, because S3
  needs the merged commit of the partner change in the org workflow repo. The session that runs
  the road named the commit `bb1a288e411b24dd08bf94f5813a0f8fefebb984`, and the same build session
  went on with S3. `git ls-remote` showed that hash as `main` of the org workflow repo. This report
  holds every assumption, bug and check of the build.

## Rules and commands

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: `task check:commit`, exit 0 before each commit of the build

## Docs

No doc changed in the docs pass. The docs writer read the whole diff, the guides and every file
under `docs/` and `references/`, and searched the tree for the old key, the old line of core and
the old commit id of the pin. Each hit is true or is one of the places that the design keeps on
purpose.

## Tools of this machine

- The opm CLI `v1.0.0-beta.14` came from its GitHub release into a scratch folder. The sha256 of
  the archive matched the `checksums.txt` of the release.
- The scanner zizmor 1.33.1 was installed by `task workflows:scan:install` into a scratch folder,
  and shellcheck 0.11.0 stood first on `PATH` for the scanner tests.
- Local cue is v0.17.1, Task is 3.52.0, yq is v4.54.3.
- Nothing was published, and every publish run carried `--dry-run`.

## Not proven by the build

- The scenario of the cascade suite that renders a title and a body with the real resolver did not
  run: the build had no checkout of the resolver. The weekly workflow runs it.
- That GitHub runs the required job green on these commits. The build pushes nothing, so the pull
  request shows it after the result gate.
- That a module on core 2 renders with the moved catalog, that the release pull request proposes
  the next minor, and that the first cascade runs on the new pin succeed. The design names each of
  them as outside the checks of the repo.
