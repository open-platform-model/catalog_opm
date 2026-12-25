## Why

Several settings pass every check and reach no object: container settings of the workload security context,
the start deadline of a scheduled task, a second metric target, unknown route fields and the token setting of
the identity. A field reference beside a marked default is always the default, and a task has limits that no
text names.

## What Changes

- The container settings of the workload security context reach each container that does not set them.
- A container `fsGroup` or `supplementalGroups` is refused, as are two metric targets and unknown route fields.
- Route rules take `name`, HTTP rules `timeouts`, and a CronJob `suspend` and `startingDeadlineSeconds`.
- `policyTypes` follows the rules that are given.
- Job defaults are those of Kubernetes.
- One autoscaler transformer for each of the stateless and stateful workloads.
- `task vet:fields` and `task vet:defaults` find the next case.

## Before / After

**Before**

```cue
securityContext: readOnlyRootFilesystem: true // no container has it
persistentClaim: accessMode: "ReadWriteMany"  // the claim is ReadWriteOnce
```

**After**

```cue
securityContext: readOnlyRootFilesystem: true // every container has it
persistentClaim: accessMode: "ReadWriteMany"  // the claim is ReadWriteMany
```

## Impact

Settings that had no effect take effect; the upgrade page lists what to check. The route schemas do not
change. The default of `policyTypes` adds Egress when there are egress rules. Release class: `fix`, with `feat` for the new
fields.

## User stories

- As a module author, I want a setting that the schema accepts to take effect or to stop the render.

## Enhancement

None.
