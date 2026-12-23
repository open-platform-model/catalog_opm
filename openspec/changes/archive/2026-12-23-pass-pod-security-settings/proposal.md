## Why

The `stateless-workload` blueprint accepts `securityContext`, `hostPid` and `hostIpc`, and drops them. A
module that sets one passes every check, and its Deployment does not hold it.

## What Changes

- The wrapper of the blueprint embeds the `security-context`, `host-pid` and `host-ipc` traits and copies
  the three settings to them.
- With nothing set, the two host settings are `false`.
- The Deployment transformer renders `hostPID` and `hostIPC` only when they are `true`.

## Before / After

**Before**

```cue
spec: statelessWorkload: {
	container: {...}
	hostPid:   true // accepted, never rendered
}
```

**After**

```cue
spec: statelessWorkload: {
	container: {...}
	hostPid:   true // renders hostPID: true on the pod
}
```

## Impact

No field is added, removed or narrowed. A module that sets none of the three renders the same objects. A
module that sets one gets it on its pods at the next apply. No module of the fleet sets one through the
blueprint. Release class: `fix`.

## User stories

- As a module author, I want the security settings of the blueprint on the pod, so that a pod passes the
  Pod Security level that I wrote it for.

## Enhancement

None.
