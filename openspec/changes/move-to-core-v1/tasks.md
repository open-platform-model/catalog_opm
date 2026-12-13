## 1. The catalog builds on core 1.2.0

- [x] 1.1 Check the start state: `.opm-cli-version` names a release of the opm CLI later than `v1.0.0-beta.13`. When it does not, stop and report: the bump of the pinned cli to a release with the fix of the publish gate lands first, as a pull request of its own
- [x] 1.2 In each of the 71 files under `src/` that import core, change the line `c "opmodel.dev/core@v2"` to `c "opmodel.dev/core@v1"`, and change no other line
- [x] 1.3 In `src/`, run `cue mod get opmodel.dev/core@v1.2.0`, then `task tidy`. The module file then holds the key `opmodel.dev/core@v1` at `v1.2.0`, no key of core at major 2, and no other changed line
- [x] 1.4 `.tasks/cascade/pins.sh` and `.tasks/cascade/cascade.sh`: set `CORE_KEY=opmodel.dev/core@v1`, and name `opmodel.dev/core@v1` in the header comment of `cascade.sh`, as `design.md` gives the lines
- [x] 1.5 `.tasks/cascade/test.sh`: set `CORE_KEY=opmodel.dev/core@v1` and name `core@v1` in its two `sed` programs. `.tasks/cascade/testdata/older.tsv`: the core row reads `opmodel.dev/core@v1`, a tab, `v1.1.0`. `.tasks/cascade/testdata/s1-calls.txt`: its two lines name `opmodel.dev/core@v1`
- [x] 1.6 `task generate:index:check` passes with no change of `src/INDEX.md`
- [x] 1.7 Show the Done when line: `git grep -n 'core@v2' -- src .tasks/cascade` prints nothing; `bash .tasks/cascade/pins.sh WORKTREE` prints the core row with `opmodel.dev/core@v1` and `v1.2.0`; `sha256sum .tasks/cascade/pins.sh .tasks/cascade/cascade.sh` prints the two values of `design.md`; `opm catalog publish ./src --dry-run` with the pinned cli reports 0 refused members in its compat gate, and its only refusal is the version that is already published
- [x] 1.8 `task deps:cascade:test` and `task check` green (commit type `feat(deps)`)

## 2. The text names core 1

- [x] 2.1 `AGENTS.md`: name `opmodel.dev/core@v1` in the first paragraph and in Dependencies, and give the row `main` of the branch table the sentence of `design.md`. Leave the Mentions rule and the sentence on a break of the core beta as they are
- [x] 2.2 `README.md`, `GLOSSARY.md` and `openspec/config.yaml`: name `opmodel.dev/core@v1` as the schema of the catalog, in the three lines that `design.md` lists
- [x] 2.3 `.github/workflows/ci.yml`: name `opmodel.dev/core@v1` in the comment of the workflow `env`
- [x] 2.4 `docs/name-constraints.md`: give the first sentence the words of `design.md`, and leave the measured lines as they are
- [x] 2.5 `references/cascade-wiring.md`: add the section "Moving core across a major" with the list of places that hold the key of core
- [x] 2.6 `references/cascade-wiring.md`: add to that section the rule that a change of the pin reader, the cascade task or the classes needs the matching change in the org workflow repo merged first, and carries the pin of that commit
- [x] 2.7 Show the Done when line: `git grep -n 'core@v2' -- . ':!CHANGELOG.md' ':!openspec/changes'` prints one line, the Mentions rule of `AGENTS.md`, and `references/cascade-wiring.md` holds the section "Moving core across a major" with its two rules
- [x] 2.8 `task check` green (commit type `docs`)

## 3. The org workflows are pinned at the commit that knows the new files

- [ ] 3.1 Check the start state: the session that runs the road has named the commit of the org workflow repo that holds the partner change, and `gh api repos/open-platform-model/.github/compare/<commit>...main --jq .status` prints `identical` or `ahead`. With no such commit, stop and report: the partner change lands first
- [ ] 3.2 Replace the commit id in the six references that `references/cascade-wiring.md` lists, in `release.yml`, `deps-cascade.yml`, `cascade-gates.yml`, `ci.yml` and `cascade-task.yml`, and change nothing else in those lines
- [ ] 3.3 Replace `.tasks/cascade/wiring-check.sh` with the file of the org workflow repo at that commit when the two differ, and move `CITE_LINT_REF` in `Taskfile.yml` when the default of the cite-lint workflow at that commit differs, as `references/cascade-wiring.md` says
- [ ] 3.4 Show the Done when line: `bash .tasks/cascade/wiring-check.sh --pin-on-main` prints its ok line with the new commit; the sha256 of `pins.sh`, `classes` and `cascade.sh` equal the rows of `mirror_sources` for the catalog at that commit; `wiring/pins.sh` of that commit, with `CASCADE_PINS_REPO=catalog_opm`, prints the same rows as `bash .tasks/cascade/pins.sh HEAD`
- [ ] 3.5 `task workflows:scan:test` green with the pinned scanner on `PATH`, and `task check` green (commit type `ci(deps)`)
