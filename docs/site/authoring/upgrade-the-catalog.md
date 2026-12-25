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

### A NodePort Service no longer asks for its service port as the node port

- **Before:** with type `NodePort`, `exposedPort` was also the node port, so a cluster refused `exposedPort: 80`.
- **Now:** the node port is `nodePort` when you set it, else an `exposedPort` from 30000 to 32767, else Kubernetes picks one.
- **Check:** a cluster with its own node port range, where a module relied on an `exposedPort` outside 30000 to 32767.
- **Keep the old result:** set `nodePort` to that number.

### Modules that did not render now render

A route with `tls`, and a ServiceAccount without `automountToken`, failed to render. They render now, and no running application is affected.
