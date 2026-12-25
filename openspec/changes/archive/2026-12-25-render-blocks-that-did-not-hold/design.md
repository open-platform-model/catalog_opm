## Context

The transformers under `src/transformers/` and the port schema in `src/resources/v1beta1/container.cue`.

## Goals / Non-Goals

**Goals:** each block renders an object that a later apply can change and remove.

**Non-Goals:** cleaning up keys that lost their owner before this release.

## Decisions

- Encode at render and keep the hash input of immutable names, so no name changes.
- Render `serviceAccount: ""`, not `serviceAccountName: "default"`, which restarts every workload once.
- `nodePort` is a field of `#PortSchema` and not of the expose ports alone: a module writes
  `container.ports.http & {nodePort: 30080}`, and the container port value is closed.

## Risks / Trade-offs

- [A task mounted a hand-made claim by its bare name] -> the upgrade page names `persistentClaimRef`.

## Durable decisions

Secrets render `data`, and a workload without an account clears the old field:
`docs/transformer-authoring.md`.
