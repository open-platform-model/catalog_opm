---
title: "Upgrade the OPM catalog"
description: "What to check before a module moves to a newer version of the opm catalog."
type: how-to
weight: 30
---

This page lists what a running application can see when its module moves to a newer version of `opmodel.dev/catalogs/opm`. A module moves when it pins the new version. Read the entries of each version that you skip, the oldest first.

## 4.10.0

**Upgrade the `opm` CLI to 1.4.0 and the controller to 1.3.0 first.** The catalog is released after them for this reason. An older CLI or controller that applies a render of 4.10.0 drops the record of the keys that a Secret held as `stringData`. A key that you remove from the module then stays in the cluster for good.

The entries are in the order of danger. Before you apply, compare what the module renders now with what is in the cluster.

### A task or scheduled task mounts another claim

- **Before:** a task with a `persistentClaim` volume named `data` mounted the claim called `data`, while the catalog created a claim called `<instance>-<component>-data`. Every other kind of volume was left out of the pod.
- **Now:** a task mounts its volumes as every other workload does. A `persistentClaim` volume mounts `<instance>-<component>-<volume>`, and `configMap`, `secret`, `emptyDir`, `hostPath`, `nfs`, `projected` and the reference volumes reach the pod.
- **Check:** whether a claim with the bare volume name exists in the namespace and holds data that a task uses.
- **Keep the old result:** declare the volume as `persistentClaimRef: name: "data"`, which mounts that claim and creates none.
- A Job that exists already cannot take another volume. Delete it, then apply.

### A finished task stays, and runs no time limit

- **Before:** a task was stopped after 300 seconds and deleted 100 seconds after it finished, unless `jobConfig` said otherwise. The next apply then ran it again.
- **Now:** neither limit exists unless you set it. A finished Job stays, and it does not run again.
- **Check:** every task whose image or settings you change later. Kubernetes cannot change a Job that exists, so the apply fails until you delete the finished Job. Check also a task that relied on the 300 second limit to end it.
- **Keep the old result:** `jobConfig: {activeDeadlineSeconds: 300, ttlSecondsAfterFinished: 100}`.

### A task with `parallelism` and no `completions` runs its pods at once

- **Before:** the Job had `completions: 1`, so one pod ran.
- **Now:** as in Kubernetes, the Job is a work queue: up to `parallelism` pods run at once.
- **Check:** every task with `parallelism` above 1, above all one that must not run twice at once, such as a migration.
- **Keep the old result:** set `completions: 1`, or remove `parallelism`.

### A network policy with egress rules governs egress

- **Before:** without `policyTypes`, the policy governed ingress only. Egress rules had no effect.
- **Now:** as in Kubernetes, a policy with egress rules governs ingress and egress. Outgoing traffic that no rule allows is blocked, DNS included.
- **Check:** every `networkPolicy` with `egress` and no `policyTypes`. Ingress stays blocked without ingress rules, as before.
- **Keep the old result:** `policyTypes: ["Ingress"]`. To limit only outgoing traffic, set `["Egress"]`.

### Security settings of the workload take effect

- **Before:** `privileged`, `readOnlyRootFilesystem`, `allowPrivilegeEscalation` and `capabilities` of the workload `securityContext` were dropped. A task lost `fsGroup` too.
- **Now:** each container that does not set the field itself takes it: the main, sidecar and init containers. The container wins. `fsGroup` reaches the pod of a task.
- **Check:** every workload `securityContext`. A container that writes to its own file system, or needs a capability, can now fail. `privileged: true` gives every container of the workload that right. The pods restart.
- **Keep the old result:** remove the field from the workload, or set it on one container.
- `fsGroup` and `supplementalGroups` on a container had no effect and are now refused. Move them to the `securityContext` of the component.
- A Job that exists already cannot change. Delete it, then apply.

### A volume claim asks for the access mode that you wrote

- **Before:** every claim was `ReadWriteOnce`.
- **Now:** a claim has the `accessMode` of the volume. A claim that exists cannot change it, so the apply is refused.
- **Check:** every `persistentClaim` with `ReadWriteMany` or `ReadOnlyMany`.
- **Keep the old claim and its data:** set `accessMode: "ReadWriteOnce"`. Do not delete the claim to change the mode unless you have copied the data.
- A volume with its own `name` now has that name in the pod. The volume mount must use the same name. The claim keeps the name of the map key.

### A removed identity takes effect

- **Before:** when you removed `workloadIdentity` from a workload, its pods kept the old ServiceAccount.
- **Now:** a workload without the trait clears the account. Such a workload moves to the `default` account at the first apply, which restarts its pods.
- **Check:** every workload that has no `workloadIdentity` and still runs under an account that it needs.
- **Keep the old result:** add `workloadIdentity: name: "<account>"` to the component.
- A workload that never had an identity does not restart. Its rendered output changes, so a controller applies it once.

### Secrets render `data`

- **Before:** a Secret rendered `stringData`. A key that you removed from the module stayed in the cluster.
- **Now:** a Secret renders `data` in base64. The cluster holds the same bytes, and no Secret name changes.
- **Check:** each Secret for keys that you removed before. They can stay after the upgrade, so delete them by hand unless your `opm` CLI or controller says that it removes them.
- A tool that reads `stringData` from the rendered manifests must read `data`.
- Write text in `data`, as before. A value that is base64 already stays that text.

### `automountToken` of the identity reaches the pods

- **Before:** `workloadIdentity.automountToken` had no effect.
- **Now:** the pod has `automountServiceAccountToken` with your value, and the pods restart.
- **Check:** every `automountToken: false`. An application that calls the Kubernetes API loses its token.
- **Keep the old result:** remove `automountToken`.
- The trait creates no ServiceAccount, as before. Declare the account with the service account resource, or create it yourself.

### Autoscaling on a daemon or a task creates no autoscaler

- **Before:** `scaling.auto` on a daemon or a task created a HorizontalPodAutoscaler for a Deployment that did not exist.
- **Now:** no autoscaler is created, the render warns that the trait is not handled, and the old object is removed at the next apply.
- **Check:** nothing to keep. The old autoscaler did not scale anything.

### A scheduled task takes its start deadline

- **Before:** `startingDeadlineSeconds` had no effect. `suspend` was refused.
- **Now:** both reach the CronJob.
- **Check:** every `startingDeadlineSeconds`: a run that starts later than this is skipped.
- **Keep the old result:** remove the field.

### Routes and metric targets are checked

- **Before:** a misspelt or unknown field in a route was ignored, such as `hostname` for `hostnames`. A metric with `averageUtilization` and `averageValue` used the percentage.
- **Now:** both stop the render.
- **Check:** render your modules. A route that had `hostname` answered for every host: check what it published.
- **Keep the old result:** remove the field. A route rule now takes `name` (Gateway API 1.4 or newer) and an HTTP rule takes `timeouts`.

### A NodePort Service no longer asks for its service port as the node port

- **Before:** with type `NodePort`, `exposedPort` was also the node port, so a cluster refused `exposedPort: 80`.
- **Now:** the node port is `nodePort` when you set it, else an `exposedPort` from 30000 to 32767, else Kubernetes picks one.
- **Check:** a cluster with its own node port range, where a module relied on an `exposedPort` outside 30000 to 32767.
- **Keep the old result:** set `nodePort` to that number.

### Modules that did not render now render

A route with `tls`, and a ServiceAccount without `automountToken`, failed to render. They render now, and no running application is affected.
