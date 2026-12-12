## Context

See `proposal.md` for the motivation. The state of `main` that shapes the design:

- 71 files under `src/` import core as `c "opmodel.dev/core@v2"`, one line each. The module file
  `src/cue.mod/module.cue` pins `opmodel.dev/core@v2` at `v2.0.0-beta.4`. Core 1.2.0 on module
  major 1 holds the same schema files.
- The cascade task of the repo moves the core pin inside one major. Its pin reader
  (`.tasks/cascade/pins.sh`), its task (`.tasks/cascade/cascade.sh`), its test script
  (`.tasks/cascade/test.sh`) and two test data files name the key `opmodel.dev/core@v2`. The pin
  reader prints no core row when the module file holds another key.
- The org workflow repo holds a copy of the pin reader and the sha256 of `pins.sh`, `classes` and
  `cascade.sh`. Its publish step refuses to push for the catalog when one of them differs from
  the catalog's `main`. The catalog names one commit of that repo in six places of five workflow
  files, and keeps a byte copy of its wiring check, which this change MUST NOT edit by hand.
- The required job `Validate catalog` runs the publish gates in a dry run on every pull request,
  with the opm CLI that `.opm-cli-version` names. It accepts one refusal only: the version is
  already published. With the cli pinned today (1.0.0-beta.13) the moved tree gets two more
  refusals, for two members that did not change. That is a defect of the cli, and its fix is a
  change in the cli repo.
- A push of a branch publishes a dev build of the catalog. A dev build is outside the compat gate,
  so the branch publishes with the cli pinned today.
- The version of the catalog is written only on the release pull request, by the release workflow.
  This change does not touch `src/identity/`.
- No file under `src/` changed on `main` since the release of 4.8.0, so the next release holds
  this change alone.
- The repo has no specs and no test-first build. `.github/`, `.tasks/` and `Taskfile.yml` need a
  code owner's review.

The 71 files are `src/catalog.cue`, 5 files under `src/blueprints/v1beta1/`, 12 under
`src/resources/` (`v1alpha1` and `v1beta1`), 26 under `src/traits/` (`v1alpha1` and `v1beta1`) and
27 under `src/transformers/`. `evidence/01-moved-tree-trial/src-files.txt` lists each one. Each is
touched in one line, its import of core. No `apiVersion` segment moves. No definition changes its
closedness, its defaults or its required fields.

## Goals / Non-Goals

**Goals:**

- The published catalog depends on `opmodel.dev/core@v1` at `v1.2.0` and on no other core major.
- Every member keeps its value, and every transformer keeps its output.
- The release cascade reads the core pin of the catalog after the move, in the repo and in the
  org workflows that it pins.
- No live file of the repo says that the catalog is typed against core at major 2.

**Non-Goals:**

- The bump of the pinned opm CLI. It lands first, as a pull request of its own.
- The partner change in the org workflow repo. It lands first. This design gives what it needs.
- A change of any member, and any new member.
- The changelog, the archive of changes, and the notes that record what was measured on an old
  core (`docs/struct-disjunctions.md`, `references/fixtures.md`, `.tasks/fixtures.sh`, the measured
  lines of `docs/name-constraints.md`, one comment of the service transformer fixtures).
- The three sentences that ask for the owner's yes on a break of the core beta. They stay as they
  are.
- A lasting check that refuses a second core major.
- The two release gates on the dev build. The session that runs the road runs them.

## Decisions

The decisions of this change stand in `decisions.md`.

## Critical behaviours

The ledger tool marks a behaviour as critical only on a requirement of a spec, and this repo has no
specs. So `decisions.md` says that no behaviour is marked. These two behaviours are critical by the
criterion public contract, and the seam map says what catches each:

- **Every beta and GA member keeps its value against 4.8.0.** Platforms and modules pin the
  catalog, and a member whose value changes breaks them with no change on their side.
- **The output of every transformer stays the same.** A platform renders its resources through
  the transformers, and a changed output changes what reaches a cluster.

## Research & Decisions

The decisions stand in `decisions.md`. This section holds what the research found.

### The move on a scratch copy

**Context**: The plan rests on the move being one import line per file and the pin, with every
check of the repo green after it.
**Explored**: The move on a scratch copy of `main`, with the check task, the cascade suite and the
publish gates in a dry run: `evidence/01-moved-tree-trial/README.md`.
**Decision**: The move is the import path in 71 files, `cue mod get opmodel.dev/core@v1.2.0` and
the tidy task. Nothing else under `src/` changes.
**Rationale**: `task check` exits 0 on the moved copy: both vets, the listing, the descriptions,
all 76 rendered-output fixtures, the index and both docs bundles. The module file changes in two
lines.

### The publish gates on the moved tree

**Context**: The catalog is published by the cli that it pins, and the cli compares each member
with the published 4.8.0 first.
**Explored**: The dry run of the required job on the moved copy, with the pinned cli and with a
local build of the cli that holds the fix of the gate: `evidence/01-moved-tree-trial/README.md`.
**Decision**: This change MUST be built on a `main` whose `.opm-cli-version` names a cli release
with the fix. The first task of the first slice checks it by the dry run itself.
**Rationale**: With the pinned cli the dry run reports 3 refusals, and the required job is red.
With the fix it reports 36 members compared and 0 refused, and its one refusal is the version that
is already published, which the job accepts. The pass was seen on a local build only, because the
cli with the fix is not released yet.

### The cascade files and the resolver

**Context**: Nobody had run the resolver of the org workflows for a repo that pins core at major 1.
**Explored**: The cascade suite of the repo, offline and with the real resolver at the pinned
commit, the resolver alone, and the cascade task on the moved copy:
`evidence/01-moved-tree-trial/README.md`.
**Decision**: The key moves in three scripts and two test data files, nine lines. The older
version of the test data is `v1.1.0`.
**Rationale**: Every scenario passes. The resolver answers `v1.2.0` from `v1.1.0`, answers "nothing
newer" from `v1.2.0`, and ignores an expected version of another major. It prints a warning that
a newer major exists, and the run still succeeds.

### The copy in the org workflow repo

**Context**: The org workflows refuse to push for a receiver whose cascade files differ from their
copy.
**Explored**: The table of sha256 and the copied pin reader at the pinned commit, and that pin
reader on the moved copy: `evidence/01-moved-tree-trial/README.md`.
**Decision**: The pin of the org workflows rides this change as its last slice. The exact bytes of
`pins.sh` and `cascade.sh` are fixed by this design, so the partner change is written from it.
**Rationale**: At the pinned commit the copied pin reader prints no core row for the moved tree,
and two of the three stored sha256 differ. The guide of the org workflow repo says that the
receiver's change carries its pin bump, so that both land together.

## The form in files

### The module source

In each of the 71 files, the one line `c "opmodel.dev/core@v2"` becomes `c "opmodel.dev/core@v1"`.
No other line of a file under `src/` changes, apart from the module file.

The pin moves by command, in `src/`, never by an edit of the file:

```sh
cue mod get opmodel.dev/core@v1.2.0
task tidy
```

The module file then reads:

```cue
deps: {
	"cue.dev/x/k8s.io@v0": {
		v:       "v0.12.0"
		default: true
	}
	"opmodel.dev/core@v1": {
		v: "v1.2.0"
	}
}
```

`language.version` stays `v0.17.0`, and the Kubernetes pin stays `v0.12.0`. A tidy that keeps a key
of core at major 2 means that a file still imports it.

### The cascade files

| File | Line | After |
| --- | --- | --- |
| `.tasks/cascade/pins.sh` | `CORE_KEY=` | `CORE_KEY=opmodel.dev/core@v1` |
| `.tasks/cascade/cascade.sh` | the header comment that names the core pin | the same line with `opmodel.dev/core@v1` in place of `opmodel.dev/core@v2` |
| `.tasks/cascade/cascade.sh` | `CORE_KEY=` | `CORE_KEY=opmodel.dev/core@v1` |
| `.tasks/cascade/test.sh` | `CORE_KEY=` | `CORE_KEY=opmodel.dev/core@v1` |
| `.tasks/cascade/test.sh` | the two `sed` programs that name the key (in `set_older` and in the stand-in for `cue`) | `core@v1` in place of `core@v2` |
| `.tasks/cascade/testdata/older.tsv` | the core row | `opmodel.dev/core@v1`, a tab, `v1.1.0` |
| `.tasks/cascade/testdata/s1-calls.txt` | the two lines that name the key | `opmodel.dev/core@v1` in place of `opmodel.dev/core@v2` |

Each edit replaces the one token and nothing else. The two files that the org workflow repo hashes
MUST then have exactly these sha256:

| File | sha256 after the edit |
| --- | --- |
| `.tasks/cascade/pins.sh` | `529767956d4a5b8a0574ee210804edeaa0be4c11bd4ef72d9b679098438c4f12` |
| `.tasks/cascade/cascade.sh` | `b83f33a63d0c7c0c4ae2367d80adb7a47f32228691b1eca9dfaf9448742ff05f` |
| `.tasks/cascade/classes` | unchanged: `83e67ce0d82150b3847a13100ef36dab818a37338a6ba6b9c9e77f30cd5e24e1` |

The contract stub `.tasks/cascade/testdata/stub-resolve.sh` and the wiring check copy do not
change in the first slice.

### The text

| File | Today | After |
| --- | --- | --- |
| `AGENTS.md`, first paragraph | typed against `opmodel.dev/core@v2` | typed against `opmodel.dev/core@v1` |
| `AGENTS.md`, branch table, row `main` | "It stays stable through the OPM beta while it depends on the `core@v2` beta line." | "It depends on the stable core line, `opmodel.dev/core@v1`." |
| `AGENTS.md`, Dependencies | `opmodel.dev/core@v2` | `opmodel.dev/core@v1` |
| `README.md`, Dependencies | `opmodel.dev/core@v2` | `opmodel.dev/core@v1` |
| `GLOSSARY.md`, first paragraph | the schema of `opmodel.dev/core@v2` | the schema of `opmodel.dev/core@v1` |
| `openspec/config.yaml`, Core Principles | typed entirely against `opmodel.dev/core@v2` | typed entirely against `opmodel.dev/core@v1` |
| `.github/workflows/ci.yml`, the comment of the workflow `env` | vet resolves `opmodel.dev/core@v2` | vet resolves `opmodel.dev/core@v1` |
| `docs/name-constraints.md`, first sentence | "Core (`opmodel.dev/core@v2`, from `v2.0.0-alpha.6`)" | "Core (`opmodel.dev/core@v1` from `v1.2.0`; on the major 2 line from `v2.0.0-alpha.6`)" |

The cascade reference `references/cascade-wiring.md` gains one section, "Moving core across a
major", with two rules:

- The places that hold the key of core: the imports under `src/`, the module file (by `cue mod get`
  and the tidy task), `CORE_KEY` in the pin reader, the cascade task and the test script, the two
  `sed` programs of the test script, the two test data files, and the eight text places above.
- A change of `pins.sh`, `cascade.sh` or `classes` needs the matching change in the org workflow
  repo merged first, and the change here carries the pin of that commit. It is the one case in
  which a pull request holds the six commit ids together with other files.

### The pin of the org workflows

The six references and their comment `# .github main` keep their form. Only the 40-character
commit id changes, to the commit of the org workflow repo's `main` that holds the partner change.
The session that runs the road names that commit before the build starts. The copy
`.tasks/cascade/wiring-check.sh` is replaced by the file at that commit when the two differ, and
`CITE_LINT_REF` in `Taskfile.yml` moves when the default of the cite-lint workflow at that commit
differs, as the cascade reference says.

### What the partner change must hold

It is no part of this change. The copy of the catalog in `wiring/lib.sh` of the org workflow repo
MUST hold, at the pinned commit:

- the key `opmodel.dev/core@v1` in its copy of the catalog's pin reader;
- the two sha256 of the table above for `pins.sh` and `cascade.sh`;
- a changelog source for the key `opmodel.dev/core@v1`, so that the breaking check reads the
  releases of core for a core 1 move;
- an expected pair of a core release that names the major of the released tag, so that a core 1
  release reaches a receiver on core 1 with its expected version.

## Risks / Trade-offs

- [A module on core 2 cannot take the minor] → The session that runs the road renders such a
  module with the dev build of the branch and the released cli before the release pull request
  merges. If it fails, the version line goes back to the owner, and nothing is released.
- [The cli release with the fix refuses the moved tree after all] → The required job of the pull
  request runs the dry run with that release and is red. Nothing merges. The run of the required
  job on the release branch rehearses the gates again on the new version.
- [One byte of `pins.sh` or `cascade.sh` differs from this design] → The third slice compares the
  sha256 with the table of the pinned commit and stops. The publish step of the org workflows
  would refuse to push for the catalog, which fails closed.
- [The partner change is not merged when the build reaches the third slice] → The build stops
  there and reports. The first two slices are whole without it, but the pull request MUST NOT
  merge without the third.
- [A later import of core at major 2] → `task tidy` writes a second core key into the module file,
  where a review sees it. No check refuses it.
- [The warning "new major available" in every cascade run of the catalog] → It is a warning of
  the resolver. The bot never crosses a major.
- [The pull request holds the six commit ids together with other files] → The guide of the org
  workflow repo asks for it in this one case, and the new section of the cascade reference says
  so.

## Durable decisions

- A move of core across a major touches a fixed list of places: the imports, the module file by
  command, the key in three cascade scripts, their two test data files and eight text places.
  Lands in `references/cascade-wiring.md`.
- A change of the pin reader, the cascade task or the classes needs the matching change in the org
  workflow repo merged first, and carries the pin of that commit. Lands in
  `references/cascade-wiring.md`.

## Seam map

Settled at Architecture design.

| Part | Its tests go through | Catches | Misses | Outside systems |
| --- | --- | --- | --- | --- |
| The moved module | `task check`, on the moved tree | A package that does not vet as a consumer loads it or with its fixtures, a member that leaves the listing, a rendered-output fixture that no longer equals its stored literal, a stale index, a docs bundle that does not build | A file that still imports core at major 2 and still vets; a consumer on core 2 | The registry: the real GHCR, read only |
| The published contract | `opm catalog publish ./src --dry-run` with the pinned cli, as the required job runs it | A beta or GA member whose value differs from the published 4.8.0; a cli without the fix of the gate | The 8 alpha members, which the gate does not compare; the transformers, which the fixtures of the first row hold | The registry: the real GHCR, read only. The cli: the real release that the pin file names |
| The cascade files | `task deps:cascade:test` and `bash .tasks/cascade/pins.sh` | A script or a test data file that keeps the old key, an older version that is not older, a title or a body that the real resolver does not render | That the copy in the org workflows agrees | The resolver: the contract stub offline, the real one at the pinned commit in the weekly workflow |
| The pin of the org workflows | `bash .tasks/cascade/wiring-check.sh --pin-on-main`, and the three files held against the table and the pin reader of the org workflows at the pinned commit | Two commit ids in the repo, a commit that is not on `main` there, a copy of the wiring check that differs, a sha256 that the pinned commit does not know, a core row that its pin reader does not print | That GitHub runs the cascade with it | The GitHub API: the real thing, read only |
| The text that names the schema | A search of the tree for `core@v2`, with a written list of kept places | A live line that still names core at major 2 as the schema of the catalog | A sentence that is wrong in other words | None |
| A consumer that is still on core 2 | Not proven by a test | Nothing | That a module on core 2 renders with the moved catalog, and that library builds on core 1.2.0 with it: the repo holds no consumer and no Go kernel, and a consumer needs a published build. The session that runs the road runs both on the dev build of the branch before the release pull request merges. | The registry and the Go kernel, seen only in those two runs |
| What GitHub runs | Not proven by a test | Nothing | That the release pull request proposes 4.9.0, and that the first cascade runs on the new pin succeed: no check of the repo can start the release tool or a workflow. The release pull request shows the version, and its run of the required job rehearses the publish gates on it. | GitHub Actions and the release tool, seen only after the merge |

The two critical behaviours against the rows: the second row catches a beta or GA member whose
value changed. The first row catches a transformer whose output changed, through the 76
rendered-output fixtures. An alpha member is compared by no row; alpha promises nothing, and its
transformers are still held by their fixtures.

The owner's two answers against the rows: that the release is the next minor is the last row,
which no test proves. That the gate is fixed first is the second row: without the fix the dry run
is red.

## Interface sheet

Settled at Program design.

### The moved module

- **Names:** the import path `opmodel.dev/core@v1`. The key `"opmodel.dev/core@v1"` with
  `v: "v1.2.0"` in `src/cue.mod/module.cue`. `cue mod get opmodel.dev/core@v1.2.0` and `task tidy`,
  run in `src/`. `task check`. `task generate:index:check`.
- **What a caller must know:**
  - A consumer of the catalog keeps its import paths of the catalog. Its dependency graph gains
    `opmodel.dev/core@v1`.
  - `cue` needs the registry: `CUE_REGISTRY` and `OPM_REGISTRY` as the guide of the repo gives
    them.
  - Result: `task check` passes, and the index is unchanged.
  - Error: `task check` fails when a package does not vet, a fixture does not evaluate to its
    stored literal, or the index is stale. The output names the package or the fixture.
  - Error: after `task tidy`, a key `opmodel.dev/core@v2` in the module file means that a file
    still imports core at major 2.
- **What it hides:** nothing. No member changes its shape.

### The published contract

- **Names:** `opm catalog publish ./src --dry-run`, with the opm CLI that `.opm-cli-version` names.
  The step "Publish gates dry-run" of the job `Validate catalog`.
- **What a caller must know:**
  - The dry run pushes nothing. It reads the newest published build from the registry.
  - Result: exit 0 when every gate passes. On a pull request the committed version is already
    published, so the dry run exits 2 with one refusal that says the registry already holds the
    version. The step accepts exactly that.
  - Error: exit 2 with a refusal that says the catalog would break a contract it already
    published. It names the member and the path. Any refusal beside the already-published one
    fails the step.
  - Order: the pin file MUST name a cli release with the fix of the gate before this change is
    built.
- **What it hides:** how the cli compares two members.

### The cascade files

- **Names:** `task -x deps:cascade`. `task deps:cascade:test`, with `CASCADE_TEST_SET=all` and
  `CASCADE_RESOLVER_REAL` for the scenario of the title and the body. `bash
  .tasks/cascade/pins.sh WORKTREE` or a git ref. The key `opmodel.dev/core@v1`.
- **What a caller must know:**
  - The pin reader prints one row for core: the key, `core`, `shipped`, the version, and no
    label. Then one row for the opm CLI.
  - `task -x deps:cascade` exits 0 when it moved a pin, 3 when there is nothing to do, and any
    other code on an error. On the moved tree today it exits 3.
  - The resolver warns that a newer major exists. The warning is no error.
  - Error: the suite fails when the pin reader does not report both pins of the tree, and when
    the older version of the test data is not older than the pin.
  - The two hashed files have the sha256 that "The form in files" gives.
- **What it hides:** how the task asks the resolver and how it runs `cue`.

### The pin of the org workflows

- **Names:** the six references of the cascade reference, each with the comment `# .github main`.
  `bash .tasks/cascade/wiring-check.sh --pin-on-main`. `task cascade:wiring:check`. The table
  `mirror_sources` and the pin reader `wiring/pins.sh` of the org workflow repo at the pinned
  commit.
- **What a caller must know:**
  - Result: the wiring check prints `cascade wiring: ok, .github <commit> (.github main)`.
  - Result: the sha256 of `pins.sh`, `classes` and `cascade.sh` equal the three rows for the
    catalog in `mirror_sources` at that commit, and `wiring/pins.sh` with
    `CASCADE_PINS_REPO=catalog_opm` prints the same rows as the pin reader of the repo on the same
    commit.
  - Error: the wiring check fails on two different commit ids, on a commit that is not on `main`
    of the org workflow repo, and on a copy that differs from the file at that commit.
  - Order: the partner change MUST be on `main` of the org workflow repo before this slice is
    built.
- **What it hides:** nothing. GitHub reads the references as written.

## Libraries

Settled at Program design.

- cue `opmodel.dev/core` v1.2.0, known. Its version changes from v2.0.0-beta.4 on module major 2
  to v1.2.0 on module major 1. It was not checked: it is a module of the org's own registry, which
  the library check does not read.

## Docs

Settled at Slices and tests.

### New

- A reader must learn the places that a move of core across a major touches, and that a change of
  the cascade files needs a partner change in the org workflow repo: `references/cascade-wiring.md`.

### Changed

- Which core the catalog is typed against. Search the docs for `core@v2`.
- Which line of core the `main` branch depends on. Search the docs for `beta line`.

### Retired

- `opmodel.dev/core@v2` as the schema of the catalog.

### Removed

none

## Slices

### S1: The catalog builds on core 1.2.0

Delivers: Every package imports core from module major 1 and the module pins core 1.2.0 alone; every check of the repo passes on the moved tree; the publish gates dry run of the moved tree has no refusal but the already-published version; the pin reader reports the core pin under its new key; the cascade suite passes
Seam: The moved module; The published contract; The cascade files
May affect: `.tasks/cascade/test.sh`
Depends on: none
Done when: `task check` and `task deps:cascade:test` pass, `git grep -n 'core@v2' -- src .tasks/cascade` prints nothing, `bash .tasks/cascade/pins.sh WORKTREE` prints the core row with `opmodel.dev/core@v1` and `v1.2.0`, the sha256 of `pins.sh` and `cascade.sh` equal the two values of the design, and `opm catalog publish ./src --dry-run` with the pinned cli reports 0 refused members in its compat gate.
Evidence: `evidence/01-moved-tree-trial/README.md` (outside tool: the move on a scratch copy, the check task, the cascade suite with the stub and with the real resolver, and the publish gates dry run with two builds of the cli)

### S2: The text names core 1

Delivers: No live file names core at major 2 as the schema of the catalog; the cascade reference holds the places of a move across a major and the rule of the partner change
Seam: The text that names the schema; The moved module
May affect: `.tasks/workflows-scan-test.sh`
Depends on: S1
Done when: `git grep -n 'core@v2' -- . ':!CHANGELOG.md' ':!openspec/changes'` prints one line, the Mentions rule of `AGENTS.md`, `references/cascade-wiring.md` holds the section "Moving core across a major" with its two rules, and `task check` passes with both docs bundles.
Evidence: none

### S3: The org workflows are pinned at the commit that knows the new files

Delivers: The six references name the commit that holds the partner change; the copy of the catalog in the org workflows agrees with the tree at that commit
Seam: The pin of the org workflows
May affect: `.tasks/workflows-scan-test.sh`
Depends on: S1
Done when: `bash .tasks/cascade/wiring-check.sh --pin-on-main` prints its ok line with the new commit, the sha256 of `pins.sh`, `classes` and `cascade.sh` equal the rows of `mirror_sources` for the catalog at that commit, `wiring/pins.sh` of that commit prints the same rows as `bash .tasks/cascade/pins.sh HEAD`, and `task check` passes, and `task workflows:scan:test` passes with the pinned scanner on `PATH`.
Evidence: `evidence/01-moved-tree-trial/README.md` (outside tool: the table and the pin reader of the org workflows at the commit pinned today, on the moved copy)
