## Context

`src/transformers/statefulset_transformer.cue` renders one claim for every pod. Own claims for each copy
change the shape of the block and are not part of 4.x.

## Goals / Non-Goals

**Goals:** no render puts several copies on a claim made for one writer.

**Non-Goals:** claims of their own for each copy; a refusal for a Deployment.

## Decisions

- Refuse at render, not in the schema: the published contracts stay as they are.
- The refusal is an `error()` on `spec.replicas`, with a message built outside the call. The CLI hides a
  value that is interpolated inside `error()`, and a conflict of two values does not show its text.
- A claim that no container mounts, or that every container mounts `readOnly`, is allowed.

## Risks / Trade-offs

- [An application that shares one claim on purpose stops to render] -> `ReadWriteMany` says that intent.

## Durable decisions

The form of a refusal whose text must reach the user: `docs/transformer-authoring.md`.
