## Why

The workload blueprints mark `scaling`, `restartPolicy` and `updateStrategy` as optional. A module that
leaves one out does not render: the kernel stops with `incomplete value "Always" | "OnFailure" | "Never"`.
`cue vet` accepts the module.

## What Changes

- Each blueprint gives the settings that it composes a default: one replica, the strategy
  `RollingUpdate`, and the restart policy `Always`, or `OnFailure` for a task and a scheduled task.

## Before / After

**Before**

```cue
spec: statelessWorkload: container: {...} // does not render
```

**After**

```cue
spec: statelessWorkload: container: {...} // a Deployment with one replica
```

## Impact

No field is added, removed or narrowed. A module that renders today sets all of them, so its objects do not
change. Release class: `fix`.

## User stories

- As a module author, I want to write only the container of a workload, so that I can start small.

## Enhancement

None.
