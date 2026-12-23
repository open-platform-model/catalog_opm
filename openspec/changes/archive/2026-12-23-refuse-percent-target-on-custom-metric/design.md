## Context

`#MetricTargetSpec` is shared by the `cpu`, `memory` and `custom` metrics. The Kubernetes validation of a
`Pods` metric requires `target.averageValue`.

## Goals / Non-Goals

**Goals:** a target that Kubernetes refuses for a custom metric stops the render.

**Non-Goals:** the same check for `cpu` and `memory` metrics with no target field.

## Decisions

- Check the target in the transformer, with a closed struct on the value. A narrower `#MetricSpec` would be
  a break of `scaling@v1beta1`.
- Do not turn a percentage into a value. Nothing states what the percentage is of.
- A target with both fields is refused too. To drop one without a word is the kind of defect that this
  change removes.

## Risks / Trade-offs

- [The error comes from the render and not from the trait] -> it names the field `averageValue`.

## Durable decisions

None.
