## Context

The wrapper of a blueprint embeds each composed trait. A trait declares its field with an open value, and the
wrapper copies the value of the module only when the module sets one. The kernel refuses an open value.

## Goals / Non-Goals

**Goals:** a workload with a container alone renders, for all five blueprints.

**Non-Goals:** the same for a component that attaches a trait without a blueprint. Its author adds the trait
to set the value.

## Decisions

- Put the defaults in the wrappers, not in the traits. The right restart policy depends on the workload type.
- Use the values that the transformers and Kubernetes use already.

## Risks / Trade-offs

- [The Deployment of a minimal module shows `replicas: 1` and a strategy] -> Kubernetes sets the same values.

## Durable decisions

A composed trait with an open value needs a default in the wrapper: `references/authoring-rules.md`.
