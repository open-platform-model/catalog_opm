## Why

The catalog needs fixes and minors for `4.x` after `main` holds the next major. Its release workflow runs
on `main` only.

## What Changes

- `release.yml` releases from `main` and from a long-lived branch `v4`, with the same file.
- A release line check refuses a version that a branch may not release, on pull requests and before
  release-please.
- A release on `v4` starts both docs bundles on `main`.
- A push to `v4` publishes no `-dev` branch build.
- The cascade receiver and the `edge` docs publish stay on `main`.

## Before / After

No catalog member changes.

**Before**

```cue
```

**After**

```cue
```

## Impact

No downstream consumer changes anything. No file of the module changes, so the change releases nothing:
every commit and the PR title are `ci`, `docs` or `chore`. The branch `v4` is not cut by this change.

## User stories

- As a user of `opm` `4.x`, I want fixes after the next major starts, so that I can upgrade without a
  break.

## Enhancement

None.
