# Decisions

The ledger tool printed this file from questions.yaml. Do not edit it: the next print writes it again.

## Least confident

### What does a consumer of the catalog have to do?

> Nothing to keep working on 4.8.0. A consumer that takes 4.9.0 while it is still on core 2 gets both core majors in its graph; the release waits for two checks of that case, which the session of the road runs on the dev build of the branch

**Doubt:** The two checks on the dev build can show that a module on core 2 cannot take the minor, and then the version line of the release is the owner's decision again.

### Where do the tests go that every member keeps its value?

> The publish gates in a dry run, opm catalog publish ./src --dry-run, with the pinned cli, as the required job runs them

**Doubt:** The gate compares 36 beta and GA members and skips the 8 alpha members, and the pass of the dry run was seen only on a local build of the cli, because the cli with the fix is not released.

### Does the pin of the org workflows ride this change, or a pull request of its own?

> It rides this change, as its last section

**Doubt:** The guide of the catalog says that a pin pull request changes nothing but the six commit ids, so a reviewer can read this change as a break of that rule.

### When are the bytes of the pin reader and the cascade task fixed?

> In the plan: the design gives the exact edit of each file and the sha256 of the result, so the partner change is written from the plan

**Doubt:** A fix round that changes one byte of the pin reader or of the cascade task after the partner change merged makes the stored sha256 wrong, and the partner change must be made a second time.

### Does the repo get a lasting check that refuses a second core major?

> No: the search of this change runs once, and the module file shows a second major in every later diff

**Doubt:** A later import of core at major 2 in one file passes every check of the repo, and only the review of the module file stops it.

## Product design

| Decision | Decided | By |
| --- | --- | --- |
| Which core does the catalog build on, and what does it release? | Core 1.2.0 on module major 1, released as the next minor of the 4 line | owner |
| What comes first: the move of the catalog, or the fix of the publish gate in the cli? | The gate is fixed first: the cli releases a beta with the fix, the catalog pins that cli, then the catalog moves | owner |
| What does this change hold, and what stays out of it? | The imports and the pin under src, the key of core in the cascade files and their test data, each live line that names core 2 as the schema of the catalog, and the pin of the org workflows to the commit that holds the partner change. Out: the bump of the pinned cli, the partner change in the org workflow repo, the changelog, the archive and the notes that record what was measured on an old core | agent |
| Which title type does the pull request take? | feat with the scope deps: a minor release, 4.9.0 | agent |
| What does a consumer of the catalog have to do? | Nothing to keep working on 4.8.0. A consumer that takes 4.9.0 while it is still on core 2 gets both core majors in its graph; the release waits for two checks of that case, which the session of the road runs on the dev build of the branch | agent |
| Which behaviours of this change are critical? | Two, both by the criterion public contract, named in the design in words: every beta and GA member keeps its value against 4.8.0, and the output of every transformer stays the same | agent |

### Which core does the catalog build on, and what does it release?

> Core 1.2.0 on module major 1, released as the next minor of the 4 line

**Why:** The approved road of 2026-12-12, stage 3: 'The catalog moves and releases the next 4.x minor.' Its table of open lines says: 'The catalog stays on its version 4 line'.

**Not chosen:**

- Core 1.2.0 on module major 1, released as a new major line of the catalog: Every consumer must edit every import of the catalog, for a change that alters no member

---

### What comes first: the move of the catalog, or the fix of the publish gate in the cli?

> The gate is fixed first: the cli releases a beta with the fix, the catalog pins that cli, then the catalog moves

**Why:** The owner's answer of 2026-12-12 in the thread of the road: 'The gate is fixed first (your recommendation)'.

**Not chosen:**

- The catalog moves on a prerelease line first: The catalog gets prerelease settings that it does not have
- The catalog moves last, after the tools: It rests on the Go kernel working with both core majors in one graph, which nobody has run

---

### What does this change hold, and what stays out of it?

> The imports and the pin under src, the key of core in the cascade files and their test data, each live line that names core 2 as the schema of the catalog, and the pin of the org workflows to the commit that holds the partner change. Out: the bump of the pinned cli, the partner change in the org workflow repo, the changelog, the archive and the notes that record what was measured on an old core

**Why:** One pull request leaves main whole at each step: the pin reader, its tests and the source agree in every commit.

**Not chosen:**

- The same, with the cascade files in a second pull request: Between the two merges the pin reader finds no core pin on main, so the cascade and its tests are blind to core
- The same, with the pinned cli bumped inside this change: The bump of the pinned cli is a release-tool change of its own type, and the dry run of this pull request must already run on the fixed cli

---

### Which title type does the pull request take?

> feat with the scope deps: a minor release, 4.9.0

**Why:** The release rules of the repo give a minor for a feat title, and the road names a minor.

**Not chosen:**

- fix with the scope deps: a patch release, 4.8.1: The owner decided on a minor, and a patch would hide a change of the dependency graph of every consumer

---

### What does a consumer of the catalog have to do?

> Nothing to keep working on 4.8.0. A consumer that takes 4.9.0 while it is still on core 2 gets both core majors in its graph; the release waits for two checks of that case, which the session of the road runs on the dev build of the branch

**Why:** The values of the members do not change, but the graph of a consumer does, and only a run can show that the kernel accepts it.

**Not chosen:**

- Name the minor as safe for every consumer with no check: Nobody has run the Go kernel on a graph with both core majors, and a catalog release cannot be taken back

---

### Which behaviours of this change are critical?

> Two, both by the criterion public contract, named in the design in words: every beta and GA member keeps its value against 4.8.0, and the output of every transformer stays the same

**Why:** A changed member or a changed output breaks code outside the repo.

**Not chosen:**

- None: Platforms and modules pin the catalog, and a changed member breaks them with no change on their side

---

### Critical behaviours

No behaviour of this change is marked as critical.

## Architecture design

| Decision | Decided | By |
| --- | --- | --- |
| Which parts does the move have? | Four parts in the repo: the moved module, the cascade files, the text that names the schema, and the pin of the org workflows. Two more that the repo cannot prove: a consumer that is still on core 2, and what GitHub runs after the merge | agent |
| Where do the tests of the moved module go? | The check task of the repo, task check, on the moved tree | agent |
| Where do the tests go that every member keeps its value? | The publish gates in a dry run, opm catalog publish ./src --dry-run, with the pinned cli, as the required job runs them | agent |
| Where do the tests of the cascade files go? | The cascade suite, task deps:cascade:test, and the pin reader, bash .tasks/cascade/pins.sh | agent |
| Where do the tests of the pin of the org workflows go? | The wiring check with its online mode, bash .tasks/cascade/wiring-check.sh --pin-on-main, and a comparison of the three files with the table and the pin reader of the org workflows at the pinned commit | agent |
| Where do the tests of the text that names the schema go? | A search of the tree for the old name, with a written list of the places that keep it: the changelog, the archive of changes, and the notes that record what was measured on an old core | agent |
| What proves that a consumer still on core 2 can take the moved catalog? | Not proven by a test of this repo: the session of the road runs two checks on the dev build of the branch before the release pull request merges, a build of library on core 1.2.0 and a render of a module on core 2 | agent |
| What proves the release as 4.9.0 and the first runs of the cascade on the new pin? | Not proven by a test: the release pull request shows the version, its own run of the required job rehearses the publish gates on the new version, and the first cascade runs on the new pin are read by the session of the road | agent |

### Which parts does the move have?

> Four parts in the repo: the moved module, the cascade files, the text that names the schema, and the pin of the org workflows. Two more that the repo cannot prove: a consumer that is still on core 2, and what GitHub runs after the merge

**Why:** Each part has its own files and its own check, and the two outside parts are named so that the plan says who proves them.

---

### Where do the tests of the moved module go?

> The check task of the repo, task check, on the moved tree

**Why:** It is the one seam of the module in this repo, and the fixtures compare the output of every transformer with a stored literal.

---

### Where do the tests go that every member keeps its value?

> The publish gates in a dry run, opm catalog publish ./src --dry-run, with the pinned cli, as the required job runs them

**Why:** The gate that guards the real release is the one that must pass, and it reads the published 4.8.0 from the registry.

**Not chosen:**

- An own comparison of the exported values of the two trees: A second comparator beside the one that guards every release, which the repo would have to keep

---

### Where do the tests of the cascade files go?

> The cascade suite, task deps:cascade:test, and the pin reader, bash .tasks/cascade/pins.sh

**Why:** It is the one seam of these files, and it fails when the pin reader does not report the core pin of the tree.

---

### Where do the tests of the pin of the org workflows go?

> The wiring check with its online mode, bash .tasks/cascade/wiring-check.sh --pin-on-main, and a comparison of the three files with the table and the pin reader of the org workflows at the pinned commit

**Why:** The wiring check proves one commit on the main branch in all six places, and the comparison proves that this commit knows the new files.

---

### Where do the tests of the text that names the schema go?

> A search of the tree for the old name, with a written list of the places that keep it: the changelog, the archive of changes, and the notes that record what was measured on an old core

**Why:** A search is the only thing that reads the text, and the list of kept places is short.

---

### What proves that a consumer still on core 2 can take the moved catalog?

> Not proven by a test of this repo: the session of the road runs two checks on the dev build of the branch before the release pull request merges, a build of library on core 1.2.0 and a render of a module on core 2

**Why:** Only a published build can be pinned by a consumer, and the dev build of the branch is one.

**Not chosen:**

- A consumer fixture inside the catalog repo: A fixture cannot import the tree as a published dependency without a registry, and the rules forbid a second module in the repo

---

### What proves the release as 4.9.0 and the first runs of the cascade on the new pin?

> Not proven by a test: the release pull request shows the version, its own run of the required job rehearses the publish gates on the new version, and the first cascade runs on the new pin are read by the session of the road

**Why:** No check of a repo can start a workflow or the release tool.

## Program design

| Decision | Decided | By |
| --- | --- | --- |
| Which commands move the pin of core? | In src: cue mod get opmodel.dev/core@v1.2.0, then the tidy task of the repo | agent |
| Does the pin of the org workflows ride this change, or a pull request of its own? | It rides this change, as its last section | agent |
| When are the bytes of the pin reader and the cascade task fixed? | In the plan: the design gives the exact edit of each file and the sha256 of the result, so the partner change is written from the plan | agent |
| Does the repo get a lasting check that refuses a second core major? | No: the search of this change runs once, and the module file shows a second major in every later diff | agent |
| Which sentences about a break of the core beta stay as they are? | They stay: the change rewrites only the lines that name core 2 as the schema of the catalog | agent |
| Where do the two rules land that a later author needs? | In the cascade reference of the repo, references/cascade-wiring.md | rule |

### Which commands move the pin of core?

> In src: cue mod get opmodel.dev/core@v1.2.0, then the tidy task of the repo

**Why:** The two commands are the ones that the cascade task of the repo itself runs, and they work in a lone clone.

**Not chosen:**

- The pin task of the workspace root: It is no file of this repo, it also moves the Kubernetes types, and it reads no hold

---

### Does the pin of the org workflows ride this change, or a pull request of its own?

> It rides this change, as its last section

**Why:** The guide of the org workflow repo asks for it, and main is whole after one merge.

**Not chosen:**

- A pin pull request of its own, after this change merges: Between the two merges the org workflows refuse to push for the catalog, because its files differ from the copy that its pin knows

---

### When are the bytes of the pin reader and the cascade task fixed?

> In the plan: the design gives the exact edit of each file and the sha256 of the result, so the partner change is written from the plan

**Why:** The edit is one token in three lines, and the trial gave the sha256 of the result.

**Not chosen:**

- After the build: the partner change reads the files from the branch: The build then waits in its middle for a merge in another repo

---

### Does the repo get a lasting check that refuses a second core major?

> No: the search of this change runs once, and the module file shows a second major in every later diff

**Why:** The repo asks for the simplest thing that meets a real need, and no such import was ever added.

**Not chosen:**

- Yes: a task that refuses a module file with two core keys: One more gate for a case that the diff of the module file already shows

---

### Which sentences about a break of the core beta stay as they are?

> They stay: the change rewrites only the lines that name core 2 as the schema of the catalog

**Why:** The rule is still true for any break of core, and its wording is the owner's.

**Not chosen:**

- They are rewritten for core 1: It changes a rule of the owner on breaks, which the move does not ask for

---

### Where do the two rules land that a later author needs?

> In the cascade reference of the repo, references/cascade-wiring.md

**Why:** The repo's rule on decisions names a file under docs or references as their home.

## Slices and tests

| Decision | Decided | By |
| --- | --- | --- |
| How is the change cut into slices? | Three slices: the catalog builds on core 1.2.0 (source, pin, cascade files and their test data); the text names core 1 (the eight files and the two rules for a later author); the org workflows are pinned at the commit that knows the new files | agent |

### How is the change cut into slices?

> Three slices: the catalog builds on core 1.2.0 (source, pin, cascade files and their test data); the text names core 1 (the eight files and the two rules for a later author); the org workflows are pinned at the commit that knows the new files

**Why:** Each slice ends green, the first crosses every layer, and the slice that needs the partner commit is the last.

**Not chosen:**

- Two slices, with the text inside the first: The first slice ships, and text and source in one commit hide which lines are the contract
