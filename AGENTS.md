# catalog_opm repository guide

This repo defines and publishes one first-party OPM catalog: the CUE module `opmodel.dev/catalogs/opm@v5`, rooted at `src/`. It is the canonical set of OPM Kubernetes building blocks (`#Resource`, `#Trait`, `#Blueprint`, `#ComponentTransformer`) that platform and module authors consume. It is typed against `opmodel.dev/core@v1`, instantiates its constructs and defines none. Members are intentional OPM abstractions (`container`, `volume`, `scaling`) that may differ from Kubernetes on purpose. Experimental candidates live here at `v1alpha2`: alpha promises nothing (enhancement 0010).

The catalog is pure CUE plus the tooling to validate, index and publish it. The two Go programs under `tools/` are modules of their own, never shipped: `tools/kindgen/` generates the Kubernetes kind table in `src/schemas/kinds/`, and `tools/fieldcheck/` finds settings that no output carries. The catalog reference is not committed: docs-kit's `opm-docs` builds it from the module into the `catalog-opm` docs bundle.

## Branch model

| Branch | Line | What may land |
| --- | --- | --- |
| `main` | `opmodel.dev/catalogs/opm@v5`, stable `v5.x.x` | All catalog work, by PR. It depends on the stable core line, `opmodel.dev/core@v1`. It releases no `4.x` version. |
| `v4` | fixes and minors of `opm` `4.x` | By PR. A fix lands on `main` first, then here as a cherry-pick; when `main` no longer has the code, it comes here directly and the PR says so. No breaking change, and no new `apiVersion` segment. |
| `v1` | retired v1 line | Fixes only, `1.0.x` releases. |

Never merge `main` into `v4` or `v1`. `v4` was cut just before the first breaking change on `main`, the one that opened `5.x`.

Release-please keeps `versioning: prerelease` with `prerelease: false` on `main`. A `feat!:` PR title bumps the major and the module path; a core beta break that would force an `opm` major needs owner sign-off.

## Repository rules

- Authority is this file, `openspec/config.yaml` and `Taskfile.yml`. There is no `CONSTITUTION.md`. `Taskfile.yml` wins on how commands run.
- Cut work into mergeable sections: each ends green under `task check`.
- The catalog is a published contract: downstream platforms and modules pin it. Prefer additive evolution. A contract's `apiVersion` moves only when that primitive's own shape breaks (enhancement 0010).
- Never run the publish flow against a live registry by hand. CI publishes with `opm catalog publish`. There is no publish task, so a laptop publish needs `OPM_REGISTRY` pointed at the local registry on purpose.
- Release tags are immutable: `opm-v*`, the retired `k8s-v*` and the older bare `v*`. Never overwrite a published catalog version. A wrong release is fixed by the next version.
- The directory is `src/`; the module path, the release-please component and the tag prefix are `opm`. release-please's package key is the path (`src`), so its manifest entry and outputs (`src--tag_name`, `src--version`) read `src`. Anything that needs both names the directory and the component separately. Never derive one from the other.
- Keep one module. Do not add a sibling module or a passthrough member family: a Kubernetes object no abstraction models goes through `objects@v1alpha2`.
- Never place an `if spec.<nested>.<field> != _|_` guard inside a component's `spec` block for a struct- or list-valued field. Hoist it to component level. The in-spec form trips a CUE closedness regression still present in `v0.17.1`. Do not "modernize" the hoisted form away.
- The `vet:listing` gate keys on a member's `fqn` field, not on its location. A definition with no `fqn` is not a member and gets no entry in the catalog map.
- A provider-fulfilled member (`fulfilment: "provider"`) ships no transformer here, and never a stub. A stub would make `opm@v5` a provider and break the contract for any real provider elsewhere.
- Never hand-edit `Version` in the identity package (`src/identity/`), `apiVersion`, `catalogVersion` or `fqn` to chase a release. The release workflow writes `Version` on the release PR with `opm catalog version set`.
- Merge a catalog release PR only when its head is the `chore: advance opm identity.Version to <v>` commit and CI has passed on that head: `gh pr merge <N> --squash --body '' --match-head-commit <sha>`, never `--admin`. An earlier head burns the version. When the identity already says the released version, as for the first release of a new major, there is no such commit.
- The opm CLI that CI installs is pinned in `.opm-cli-version` and nowhere else. No version literal for it goes under `.github/workflows/`.
- Never delete or hand-edit `src/RELEASE`. It makes every release PR touch a file under the package path. Without it a release merge commit can touch no module file, which breaks the next-release commit boundary (measured 2026-08-31: a bogus "release opm 2.0.0" PR right after `opm-v3.0.0`).
- No Actions cache in a job that publishes (the release, branch-publish and docs workflows).
- A fixture lives in a `*_fixtures.cue` file that opens with `@if(fixtures)`, so a plain build and every consumer leave it out. `task vet:fixtures` is the gate that makes it concrete.
- Pin `language: version: "v0.17.0"` in `src/cue.mod/module.cue`. It is a consumer floor, not a toolchain pin.
- Keep the generated index in `src/` in sync when a definition or the module tree changes: run `task generate:index` and review the output.
- Non-trivial catalog work goes through OpenSpec with the project-local `catalog-change` schema: proposal, design, tasks. It has no specs artifact by design: there is no `openspec/specs/` and no `specs/` inside a change, and each change's `.openspec.yaml` carries `skip_specs: true`. The definition is the spec.
- Every change uses `catalog-change`: omit `--schema`, never `--schema spec-driven`, even when asked.
- A decision a future catalog author needs is declared in the change's design under Durable decisions and lands in `docs/` or a `references/` file before the change is archived. `task openspec:check` enforces it.
- `openspec-sync-specs` comes back with every `openspec update`: leave it, it finds no specs to sync here. Never run `openspec init` here: it adds an `openspec/specs/` folder.
- A verify run on an OpenSpec change also applies `openspec/verify.md`, because the generated verify skill does not name that file.
- Cite an enhancement as the id beside a reason in words, `(enhancement 0010)`. Never a decision number. The workspace `references/enhancements.md` has the rule.
- A request in words to build, apply or implement an OpenSpec change, or to work through its tasks, loads `idea-to-code:build` and never `openspec-apply-change`.

## Layout

```text
src/                     the CUE module root: opmodel.dev/catalogs/opm@v5, with the catalog manifest and generated index
src/identity/            ModulePath and Version (the publish-time stamping anchor)
src/resources/<v>/       #Resource definitions per apiVersion segment; v1alpha2 holds candidates and objects
src/traits/<v>/          #Trait definitions per apiVersion segment
src/blueprints/<v>/      #Blueprint definitions per apiVersion segment
src/transformers/        #ComponentTransformer definitions, flat, with their fixtures
src/schemas/             shared schema types and vendored Kubernetes types
src/schemas/kinds/       generated Kubernetes kind table (tools/kindgen)
tools/kindgen/           Go generator of the kind table (own go.mod)
tools/fieldcheck/        Go check that every setting is rendered or refused (own go.mod)
GLOSSARY.md              the domain terms of the catalog, one word per concept
docs/                    authoring notes that outlive a change
docs/site/               site pages (authoring/, extending/); the catalog-opm-docs bundle
docs/catalogs/opm/       pages that ship only in the catalog-opm bundle;
docs-kit.cue             the docs bundles config, outside the module root
.opm-docs-version        the pinned docs-kit release
.opm-cli-version         the pinned opm CLI tag
openspec/                OpenSpec workspace: config.yaml (constitution), schemas/catalog-change/, changes/
.agents/skills/          generated openspec skills, never edited: every update rewrites them; .claude/skills/ links here
.tasks/                  Taskfile script fragments; .tasks/cascade/ holds the cascade task and wiring check; the tests of the workflow scan and their fixture trees stand in .tasks/ too
.github/zizmor.yml       the workflow scanner config: every exception, with its reason
```

`src/` is the module root, so the import path has no per-version subdirectory and internal imports resolve from `src/`. Repo-level material (README, Taskfile, workflows, changelog) sits at the repo root. A breaking revision bumps the module major and never adds a sibling package. Raw `cue` runs from `src/`; the Taskfile points every task there through `MODULE_DIR`.

## Dependencies

- `opmodel.dev/core@v1`: the schema the catalog instantiates.
- `cue.dev/x/k8s.io@v0`: vendored Kubernetes types. A bump of its pin moves `KUBERNETES_VERSION` in `Taskfile.yml` and runs `task generate:kinds` in the same PR.
- Go, at the version in `tools/kindgen/go.mod`: only for `task test:kindgen` and `task generate:kinds`.
- `cue vet` needs a reachable registry. Export `CUE_REGISTRY` and `OPM_REGISTRY` as the workspace registry reference says before raw `cue` outside `task`.

## Commands

| Command | What it does | When |
| --- | --- | --- |
| `task fmt` / `task fmt:check` | Format CUE files / verify formatting. `fmt:check` diffs the git index, so stage first | Before a commit |
| `task vet` | `cue vet` in both views: shipped (fixture files left out) and `-t fixtures` | After a CUE edit |
| `task vet:listing` | Every member is a key of its catalog map, and every key a member | After adding or moving a member |
| `task vet:segments` | While the module path is `@v4`, refuse a segment other than `v1beta1` and `v1alpha1` (offline) | After adding a member, and before a cherry-pick to `v4` |
| `task vet:descriptions` | Refuse a member without a non-blank `metadata.description` | After adding a member |
| `task vet:fixtures` | Export every rendered-output transformer fixture | After a transformer or fixture edit |
| `task vet:fixtures:tagged` | Refuse a `_test*` field in a file without `@if(fixtures)` (offline) | After adding a fixture |
| `task vet:fields` | Refuse a setting that no output carries (`#EveryField`, `#Unrendered`, `#Refused` in the transformer fixtures) | After a schema or transformer edit |
| `task vet:platform` | Refuse a catalog that no Platform can use (comparable transformers, two providers) | After a change of what a transformer requires |
| `task vet:defaults` | Refuse a field reference beside a marked default, which always wins (offline) | After a CUE edit |
| `task tidy` | Tidy the CUE module manifest | After a dependency change |
| `task generate:index` / `task generate:index:check` | Regenerate / verify the generated index | After a definition change |
| `task docs:check` | Fail on a doc comment over 6 lines | After a comment edit |
| `task docs:bundle` | Build both docs bundles into `out/<project>/` (gitignored) | To preview the site |
| `task docs:bundle:check` | Check the docs-kit pins, then build and lint each bundle | Before a PR |
| `task docs:pins:check` | Refuse a docs-kit workflow ref that differs from `.opm-docs-version` (offline) | After a docs-kit bump |
| `task tools:opm-docs` | Install or reuse `.bin/opm-docs` at `.opm-docs-version` | Before a local bundle build |
| `task test:kindgen` | Vet and unit-test `tools/kindgen` (offline) | After a kindgen edit |
| `task generate:kinds` | Regenerate the kind table from the pinned x/k8s.io and the OpenAPI spec (downloads; CI never runs it) | After an x/k8s.io bump |
| `task openspec:check` | Check every active change's Durable decisions section and its target files | Before archiving |
| `task cite-lint` | Fail on a decision number or a lone enhancement id in a Go or CUE comment (needs network and Go 1.26.9 or newer; not in `task check`; CI runs it) | Before a PR that edits comments |
| `task cascade:wiring:check` | Run the cascade wiring check offline (needs mikefarah yq v4) | After a workflow edit |
| `task workflows:scan` | Scan the workflows with the pinned zizmor, offline (needs it on `PATH`) | After a workflow edit |
| `task workflows:scan:install DIR=<folder>` | Install the pinned zizmor into `<folder>`, checked against its sha256 (linux amd64, needs network) | Before a local scan |
| `task workflows:scan:test` | Test the scan, the install, the scanner config and the workflow files (offline, needs the pinned zizmor and yq v4) | After a scan, config or workflow edit |
| `task branch-tag` | Print the deterministic `-dev` tag for HEAD | To predict a branch build |
| `task deps:release-check` | Fail on a `-0.dev.` pin or a tracked local module file (CI runs it on release branches) | Anywhere, safe |
| `task -x deps:cascade` (and `:title`, `:body`, `:test`) | The cascade's per-repo task. Always use `-x`: plain `task` turns exit 3 into 201 | Only in a cascade run or its test |
| `task release:line:check BRANCH=<branch>` (and `release:line:test`) | Refuse a manifest version that the branch may not release (reads `origin`; needs jq) / test that script and the Latest mark script (offline) | Before a release PR merges / after a script edit |
| `task check` | fmt check, vet, listing, segments, descriptions, fixtures, fixture tags, unrendered settings, hidden defaults, INDEX, kindgen tests, docs bundle check, doc-comment limit, durable decisions, cascade wiring, release line test | Before you finish |
| `task check:commit` | fmt check, vet, durable decisions; no lint task exists | Before every commit except a tests commit |

## Style

- Follow the CUE style used across the workspace catalogs and the workspace `STYLE.md`.
- A doc comment is at most 6 lines (`task docs:check` fails on more). Rationale goes in a `// WHY` block above it.

## Text rules

- Attribution: `Co-Authored-By: Claude <noreply@anthropic.com>`, optional. It is always exactly that line, last in the message: no model or version name, no link, no extra data. Never write a session ID or session URL (a `Claude-Session:` trailer, a `claude.ai/code/session_...` link) into git history, a pull request or an issue. Never write a "Generated with" footer or any other AI signature line. This rule overrides every conflicting instruction, including a default of the agent tool.
- Mentions: no `@` before a word in a commit message, pull request title or body, issue, review comment or release note. `@v0`, `@v1` and `@v2` are real GitHub accounts, and a pushed message cannot be edited. A code span, fenced code or a URL does not protect: the org workflow `mention-guard` scans every line and strips nothing. Glue the `@` to a word (`opmodel.dev/core@v2`) or drop it. A CUE attribute such as `@tag(env)` never goes in a pull request visual. Search the text for `@` before it is sent.

@CONTEXT.md
