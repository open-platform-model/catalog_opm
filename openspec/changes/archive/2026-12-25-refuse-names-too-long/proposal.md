## Why

A name that is too long passes every check and fails in the cluster: a CronJob is refused, a StatefulSet
is created and never gets a pod. Quantities such as `cpu: "2"` pass the schema and then fail to render, and
a volume mount has to repeat the source of its volume.

## What Changes

- The render stops for a CronJob name over 52, a Job, container or volume name over 63, and a StatefulSet
  name over 54 when it has copies (63 without).
- `cpu` takes plain core strings. `memory` takes a number with a binary or decimal unit.
- A volume mount needs only `mountPath`; an unset `readOnly` is the one of the volume.
- A mount of a volume that the component does not have stops the render.

## Before / After

**Before**

```cue
container: {resources: requests: {cpu: "2", memory: "512M"}, volumeMounts: data: volumes.data & {mountPath: "/data"}}
```

**After**

```cue
container: {resources: requests: {cpu: "2", memory: "512M"}, volumeMounts: data: mountPath: "/data"}
```

## Impact

The output of a module that renders today does not change. Release class: `fix`.

## User stories

- As an author, I want a name that the cluster refuses to stop the render, with the name and the limit.
- As an author, I want to write quantities and mounts as in Kubernetes.

## Enhancement

None.
