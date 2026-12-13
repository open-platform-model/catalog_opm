# The move, tried on a scratch copy

Run on 2026-12-13 on a scratch copy of the catalog at `main` commit `6023cd8`, outside the repo.
Nothing was pushed and nothing was published. The registry was read only. No local registry was used.

Tools: `cue` v0.17.1, `task`, the opm CLI 1.0.0-beta.13 (the release file, sha256 checked by the
earlier trial of the road), a local build of the cli `main` with the fix of the publish gate (not
released), and the scripts of the org workflow repo at the commit that the catalog pins,
`70abeb08e168b4c091c4d50542e1c8182d7aa4ee`.

## What was changed on the copy

1. The import path of core in 71 `.cue` files under `src/`, one line each (`src-stat.txt`).
2. The pin, with `cue mod get opmodel.dev/core@v1.2.0` and `cue mod tidy` in `src/`
   (`module-cue.diff`). The key of major 2 is gone, the key of major 1 holds `v1.2.0`, and no other
   line of the file changed.
3. The key of core in the cascade files: `pins.sh`, `cascade.sh`, `test.sh`, and the two test data
   files `older.tsv` and `s1-calls.txt` (`cascade-files.diff`, nine lines). The older version of the
   test data is `v1.1.0`, which is published and older than the pin.

## What ran, and the result

| Check | Result | File |
| --- | --- | --- |
| `task check` on the moved copy | exit 0: format, vet twice, listing, descriptions, 76 rendered-output fixtures, the index, the docs bundles (48 and 7 pages), the wiring check | `task-check.txt` |
| `task deps:cascade:test`, offline | exit 0, every scenario passes | `cascade-test-offline.txt` |
| `task -x deps:cascade:test` with every scenario and the real resolver | exit 0, the title and body scenario included | `cascade-test-all.txt` |
| The real resolver, asked for core at major 1 | from `v1.1.0` it answers `v1.2.0`; from `v1.2.0` it answers "nothing newer" (exit 3); an expected version of another major is ignored, in both directions | `resolver-real.txt` |
| `task -x deps:cascade` with the real resolver | exit 3, nothing to do; the same with the expected pair that a core 2 release sends today | `cascade-real.txt` |
| The publish gates in a dry run, as the CI step runs them, with the pinned cli 1.0.0-beta.13 | refused, 3 refusals: the version is already published, and two members "would break a contract". The CI step accepts only the first as a lone refusal, so the step is red | `dry-run-pr-opm.txt` |
| The same dry run with the local build that holds the fix | 1 refusal, "already holds v4.8.0"; the compat gate reads 36 compared, 0 refused. The CI step accepts that | `dry-run-pr-opm-strict.txt` |
| The branch publish of a dev build, in a dry run, with the pinned cli | GO: the compat gate reads "dev-exempt" | `dry-run-dev-build-pinned-cli.txt` |
| The mirror of the catalog's pin reader in the org workflow repo, at the pinned commit, on the moved copy | it prints the cli row only: the core row is gone, because the mirror reads the key of major 2 | `mirror-pins-old-commit.txt` |

## What the resolver adds after the move

Every run of the resolver for core at major 1 prints the warning "new major available:
`v2.0.0-beta.4` (prerelease)". It is a warning, the run still succeeds, and the bot never crosses
a major.

## The sha256 of the cascade files after the move

`cascade-files-sha256.txt` holds them. The org workflow repo stores the sha256 of `pins.sh`,
`classes` and `cascade.sh` of the catalog and refuses to push for the catalog when one differs.

| File | sha256 on `main` today | sha256 after the move |
| --- | --- | --- |
| `.tasks/cascade/pins.sh` | `264c6f70bf10629c93a3dc86df0f82aeaccbceb707d3ca21281021f46c16b8aa` | `529767956d4a5b8a0574ee210804edeaa0be4c11bd4ef72d9b679098438c4f12` |
| `.tasks/cascade/cascade.sh` | `c5605510fd56160f520c172bb0bbd30e50faff490b72cc37e08704ae061dd766` | `b83f33a63d0c7c0c4ae2367d80adb7a47f32228691b1eca9dfaf9448742ff05f` |
| `.tasks/cascade/classes` | `83e67ce0d82150b3847a13100ef36dab818a37338a6ba6b9c9e77f30cd5e24e1` | unchanged |

The values of today equal the table `mirror_sources` in `wiring/lib.sh` of the org workflow repo at
the pinned commit.

## What the org workflow repo says about such a change

Read in that repo at the pinned commit, not in this one:

- `references/cascade-security.md`, "Keeping the mirrors in step": a receiver change to its
  `cascade.sh`, its pin parser or its classes needs the matching change there (mirror, allow-list
  and hash) merged first, and the receiver's change carries its pin bump to that commit, so both
  land together. Until both have, the publish step refuses the plans of that receiver.
- `references/cascade-pinning.md`, "Which repos move when": a change of `wiring/lib.sh` touches
  both cascade actions. With a live receiver, one live receiver is the canary: it moves first, and
  no other repo moves until its first live publish run and its first live notify run on the new
  pin have succeeded.
- `wiring/lib.sh` names core at major 2 in three functions that are not a mirror of one repo: the
  expected pair of a core release (`expect_pair`), the source of a changelog for the breaking check
  (`changelog_source`), and the mirrored pin reader of each receiver.

## Not run

- A consumer module on core 2 with the moved catalog. It needs a published build.
- The Go kernel of library on the moved catalog.
- The cli release with the fix. The local build is not that release.
