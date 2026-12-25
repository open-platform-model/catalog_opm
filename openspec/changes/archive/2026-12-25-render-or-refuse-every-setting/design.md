## Context

The five workload transformers, the route, network policy and autoscaler transformers, their trait schemas and
the job defaults. A new Go module `tools/fieldcheck/` reads optional fields, which CUE cannot iterate.

## Goals / Non-Goals

**Goals:** every accepted setting is rendered, refused or listed with a reason.

**Non-Goals:** a warning for an identity whose account no component creates; it needs the CLI.

## Decisions

- Refuse container pod settings at render, not in `#ContainerSchema`, which the trait shares.
- A second transformer, not a wider match: `requiredLabels` cannot name two values.
- A Job with `parallelism` and no `completions` is a work queue, as in Kubernetes.
- `policyTypes` is rendered always, with the Kubernetes rule.

## Risks / Trade-offs

- [A setting that had no effect breaks a running application] -> the upgrade page lists each.
- [A finished Job stays, and a changed one cannot be applied] -> the upgrade page says to delete it.

## Durable decisions

Every setting is rendered, refused or listed: `references/authoring-rules.md`. The limit of `error()`:
`docs/transformer-authoring.md`.
