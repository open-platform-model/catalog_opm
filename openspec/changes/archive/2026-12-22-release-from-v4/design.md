## Context

release-please, the release PR steps of `release.yml`, the docs bundles and the branch builds assume the
default branch. No member file and no `apiVersion` segment is touched.

## Goals / Non-Goals

**Goals:** a push to `v4` releases the catalog as a push to `main` does, and `main` works as before.

**Non-Goals:** cutting `v4`, repository settings, GitHub's Latest mark.

## Decisions

- One workflow file for both branches. `v4` MUST be named explicitly, never by a pattern, so no other
  branch name gets a key or a write token.
- The line check MUST be a job of its own with `contents: read` and no Environment, so a refusal happens
  before any key is read. The same script runs in the required `Validate catalog` job. That job also runs
  as a dispatch on the release branch, where there is no base ref, so the step reads the base from the
  branch name.
- Docs bundles publish from `main` only, because the publish workflow refuses any other ref. A job with
  `actions: write` alone dispatches `docs.yml` on `main`, once per bundle.
- The notify job has no ref condition and needs no change.
- GitHub's Latest mark is not set by the workflow. release-please creates the GitHub Release, and its
  pinned version has no option for the mark, so this is a documented step by hand.

## Risks / Trade-offs

- [A dispatched docs run fails without failing the release run] -> the run is visible, and a hand
  dispatch recovers it.
- [A `4.x` release takes GitHub's Latest mark from a higher major] -> set it back by hand.
- [`v4` releases before it has protection] -> the `release` and `cascade` Environments refuse it until
  they admit it.

## Durable decisions

The release branch rules land in `references/release-publishing.md`.
