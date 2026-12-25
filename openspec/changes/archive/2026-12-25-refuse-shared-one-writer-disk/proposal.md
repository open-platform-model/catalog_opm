## Why

A stateful workload mounts one claim in every copy. With a `ReadWriteOnce` claim and several copies, the
copies write into one folder and destroy each other's data, and nothing says so. The blueprint promised
each copy its own storage.

## What Changes

- The StatefulSet render stops when `scaling.count` or `scaling.auto.max` is above 1 and a container mounts a
  `persistentClaim` in access mode `ReadWriteOnce`.
- The blueprint text no longer promises each copy its own storage.

## Before / After

**Before**

```cue
statefulWorkload: {scaling: count: 2, volumes: data: persistentClaim: accessMode: "ReadWriteOnce"} // renders
```

**After**

```cue
statefulWorkload: {scaling: count: 2, volumes: data: persistentClaim: accessMode: "ReadWriteOnce"} // refused
```

## Impact

A module of this shape stops to render until it runs one copy. The output of one copy does not change.
Release class: `fix`.

## User stories

- As an operator, I want a render that would put two database servers on one disk to stop.

## Enhancement

None.
