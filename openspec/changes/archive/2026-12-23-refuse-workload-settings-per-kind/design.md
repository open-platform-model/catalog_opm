## Context

Five transformers copy the two settings to the pod template and to the update strategy of their object. The
Kubernetes types in `cue.dev/x/k8s.io` declare both as open strings, so they catch nothing.

## Goals / Non-Goals

**Goals:** a setting that the Kubernetes validation of the kind refuses stops the render.

**Non-Goals:** rules between two values, such as `maxSurge` and `maxUnavailable` both at zero.

## Decisions

- Check in the transformers, by unification with one definition for each kind. A narrower
  `#UpdateStrategySchema` or `#RestartPolicySchema` would be a break of two `v1beta1` traits.
- Do not translate `Recreate` to `RollingUpdate` on a StatefulSet. To change a value without a word is the
  kind of defect that this change removes.
- Refuse a value that only an alpha feature allows. A cluster with that feature is rare, and the refusal
  can be lifted without a break.

## Risks / Trade-offs

- [A published module holds a refused value and stops to render on this catalog] -> a normal cluster
  refused its objects already. The modules of the fleet are fixed first.

## Durable decisions

A shared trait stays wide, and the transformer refuses what its own kind refuses:
`references/authoring-rules.md`.
