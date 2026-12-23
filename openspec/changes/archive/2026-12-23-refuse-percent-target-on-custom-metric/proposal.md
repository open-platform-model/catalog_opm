## Why

A `custom` metric of the `scaling` trait renders a `Pods` metric. With `averageUtilization` as its target,
the HorizontalPodAutoscaler has the target type `Utilization`. Kubernetes accepts only an average value
there, and the API server refuses the object.

## What Changes

- The transformer accepts only `averageValue` as the target of a `custom` metric. Any other target stops
  the render, and the error names the field.
- `cpu` and `memory` metrics do not change.
- The comments of the target fields say which metric types take them.

## Before / After

**Before**

```cue
metrics: [{type: "custom", metricName: "rps", target: averageUtilization: 80}] // refused by the cluster
```

**After**

```cue
metrics: [{type: "custom", metricName: "rps", target: averageUtilization: 80}] // refused by the render
metrics: [{type: "custom", metricName: "rps", target: averageValue: "100"}]    // renders as before
```

## Impact

The schema of the trait does not change. Only a target that no cluster accepts stops to render. No module
of the fleet uses a custom metric. Release class: `fix`.

## User stories

- As a module author, I want to learn at render time that a custom metric needs an average value, so that
  the apply does not fail.

## Enhancement

None.
