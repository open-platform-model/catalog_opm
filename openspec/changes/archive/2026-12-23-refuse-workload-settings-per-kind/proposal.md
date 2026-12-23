## Why

The `restart-policy` and `update-strategy` traits are shared by all workload types. Each type accepts values
that Kubernetes refuses for its kind. Such a module passes every check, and the API server refuses the
object. Two modules of the fleet were published this way.

## What Changes

- The render stops on a value that Kubernetes refuses for the kind, and the error names the field.
- The doc comments of the two traits say which values each workload type takes.

| Workload type | Refused now |
| --- | --- |
| stateless | strategy `OnDelete`, `partition`, restart policy `OnFailure` and `Never` |
| stateful | strategy `Recreate`, `maxSurge`, restart policy `OnFailure` and `Never` |
| daemon | strategy `Recreate`, `partition`, restart policy `OnFailure` and `Never` |
| task, scheduled task | restart policy `Always` |

## Before / After

**Before**

```cue
statefulWorkload: updateStrategy: type: "Recreate" // refused by the cluster
```

**After**

```cue
statefulWorkload: updateStrategy: type: "Recreate"      // refused by the render
statefulWorkload: updateStrategy: type: "RollingUpdate" // renders as before
```

## Impact

The schemas of the two traits do not change. Only a value that no normal cluster accepts stops to render.
Kubernetes 1.37 has `Recreate` for a StatefulSet as an alpha feature that is off by default. `gotify` and
`ntfy` 3.1.0 used it, and their next version does not. Release class: `fix`.

## User stories

- As a module author, I want to learn at render time that a setting does not fit the workload type, so
  that the apply does not fail.

## Enhancement

None.
