## Context

Transformers read the flat fields (`spec.securityContext`, `spec.hostPid`), never `spec.statelessWorkload`.
The wrapper copies each setting to its flat field. Three settings had no copy. The segment is
`blueprints/v1beta1`.

## Goals / Non-Goals

**Goals:** each setting of the blueprint reaches the pod, and a module that sets none renders as before.

**Non-Goals:** the three settings on the other workload blueprints, which do not declare them.

## Decisions

- Copy the settings and do not remove them. A removal is a break of `stateless-workload@v1beta1`.
- `hostPid` and `hostIpc` get the default `false` in the wrapper, not in the traits. The traits declare
  an open `bool`, and the kernel refuses a component that holds an open value. `cue vet` accepts it.
- `composedTraits` of the blueprint does not change. The list is part of the published contract, and the
  publish gate refuses a longer one. Matching reads the traits of the component, so the wrapper is enough.
- The Deployment transformer leaves both out when they are `false`. Without this, each Deployment of the
  blueprint would gain two fields.
- Alternative: embed the traits only when a setting is present. CUE refuses it with "field not allowed",
  because the spec of a component is closed before the condition is read.

## Risks / Trade-offs

- [A module on this version renders on a platform with an older transformer] -> the pod shows
  `hostPID: false`, which is the Kubernetes default.

## Durable decisions

A composed trait with an open scalar needs a default in the wrapper, and `composedTraits` of a published
blueprint may not grow: `references/authoring-rules.md` and `docs/site/extending/write-a-blueprint.md`.
