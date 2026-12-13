## Why

The catalog is typed against core on module major 2, which is a beta line. Core 1.2.0 was released
on module major 1 on 2026-12-12 with the same schema. The tools of OPM release 1.0.0 on core 1.2.0,
and the approved road to that release moves every repo to it, the catalog first: library, the
controller and the cli build on the catalog. The tracker of that work is
open-platform-model/.github#38.

## What Changes

- Every package of the catalog imports core from `opmodel.dev/core@v1`. The module pins
  `opmodel.dev/core@v1` at `v1.2.0`, and the pin of major 2 is gone.
- No member changes: no field, no default, no constraint and no transformer output. No member
  moves to a new `apiVersion` segment. Nothing here is **BREAKING**.
- The cascade files of the repo read the core pin under its new key, so the release cascade keeps
  the catalog on the newest core 1 release. Their tests and test data move with them.
- The repo pins the org workflows at the commit that knows the new cascade files.
- The guide, the readme, the glossary, the OpenSpec config, one workflow comment and one docs note
  name core 1 as the schema of the catalog.
- The cascade reference of the repo gains the list of places that a move of core across a major
  touches, and the rule that a change of the cascade files needs a partner change in the org
  workflow repo.

Not in this change, each a pull request of its own that lands first:

- The bump of the pinned opm CLI in `.opm-cli-version` to a release that holds the fix of the
  publish gate. With the cli pinned today, the publish gates refuse the moved catalog for two
  members that did not change.
- The partner change in the org workflow repo, which stores a copy of the catalog's pin reader and
  the sha256 of its cascade files.

## Before / After

No member shape changes. The review surface is the import line of each package and the pin.

**Before**

```cue
// each of the 71 files under src/ that use core
import (
	c "opmodel.dev/core@v2"
)

// src/cue.mod/module.cue
deps: {
	"opmodel.dev/core@v2": {
		v: "v2.0.0-beta.4"
	}
}
```

**After**

```cue
// each of the 71 files under src/ that use core
import (
	c "opmodel.dev/core@v1"
)

// src/cue.mod/module.cue
deps: {
	"opmodel.dev/core@v1": {
		v: "v1.2.0"
	}
}
```

## Impact

- Release class: the first section commits as `feat(deps)`, the second as `docs` and the third as
  `ci(deps)`. The pull request title is `feat(deps)`, so the release tool proposes the minor
  4.9.0. The owner decided on a minor in the approved road. The title carries no `!`: the catalog
  stays on its version 4 line and its module path does not change.
- The `modules` fleet and the platforms that subscribe to the catalog: nothing to do to stay on
  4.8.0. A consumer that takes 4.9.0 gets `opmodel.dev/core@v1` in its dependency graph. A consumer
  that is still on core 2 then holds both core majors in one graph. The two majors hold the same
  schema, and a trial of the opposite case (a module on core 1 with the catalog 4.8.0) evaluates
  in CUE. Nobody has run the Go kernel on such a graph.
- Library, the controller and the cli: a hold file keeps their catalog pin at 4.8.0 until each of
  them moves to core 1.2.0 in its own change.
- The `cli` fixtures under `testing.opmodel.dev`: they pin an exact catalog version and do not
  move.
- Two gates stand before the release pull request merges, outside the sections of this change.
  The session that runs the road runs both on the dev build that CI publishes from the branch:
  library builds and passes its tests on core 1.2.0 with that build, and a module on core 2
  renders with that build and the released cli. A catalog release cannot be taken back. If the
  second gate fails, the version line of the release goes back to the owner.
- The release cascade: every run of the resolver for the catalog prints a warning that a newer
  major of core exists. The bot never crosses a major, so the warning changes nothing.
- Open pull requests: Dependabot pull requests 181 and 182 edit action pins in workflow files.
  This change edits other lines of those files: the six commit ids of the org workflows and one
  comment.
- A finished change of another session, `expose-traffic-policy-and-claim-ref`, stands unarchived
  on `main`. This change does not touch its folder.

## Enhancement

None.

## User stories

- As a module author on core 1.2.0, I want the catalog on the same core, so that my module holds
  one core in its dependency graph.
- As a maintainer of library, the controller and the cli, I want a released catalog on core 1.2.0,
  so that each tool can move to core 1.2.0 with a catalog that matches.
- As a maintainer of the catalog, I want the release cascade to read the core pin under its new
  key, so that a core 1 fix release reaches the catalog by the bot.
- As a later author who moves core across a major, I want the list of places in the cascade
  reference, so that no file keeps the old key.
