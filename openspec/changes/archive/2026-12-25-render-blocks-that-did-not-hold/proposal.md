## Why

Some blocks render an object that the cluster cannot keep in step with the module, or do not render at
all. A key removed from a Secret stays. A removed identity stays. A task cannot use a volume. A route with
`tls` and a ServiceAccount without `automountToken` fail. A NodePort Service asks for its service port as
node port.

## What Changes

- The Secret transformer renders `data` in base64 in place of `stringData`.
- A workload without `workloadIdentity` renders `serviceAccount: ""`.
- Job and CronJob use the volume helper of the other workloads.
- The four route transformers build their annotations by comprehension.
- The ServiceAccount renders without `automountToken`.
- A port takes an optional `nodePort`. An `exposedPort` is the node port only from 30000 to 32767.

## Before / After

**Before**

```cue
expose: {type: "NodePort", ports: http: {targetPort: 80, exposedPort: 80}} // nodePort: 80
```

**After**

```cue
expose: {type: "NodePort", ports: http: {targetPort: 80, exposedPort: 80}} // Kubernetes picks
expose: {type: "NodePort", ports: http: {targetPort: 80, nodePort: 30080}} // nodePort: 30080
```

## Impact

`#PortSchema` gains one optional field. A running application can see each change except the routes and the
ServiceAccount; the upgrade page lists what to check. Release class: `fix`, with `feat` for `nodePort`.

## User stories

- As an operator, I want a removed Secret key and a removed identity to leave the cluster.
- As a module author, I want a task to mount its volumes and a NodePort Service to be accepted.

## Enhancement

None.
