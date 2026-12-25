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

### A stateful workload with several copies on one disk is refused

- **Who:** a stateful workload with `scaling.count` or `scaling.auto.max` above 1 that mounts a `persistentClaim` with `accessMode: "ReadWriteOnce"`.
- **Before:** it rendered. Every copy mounted the same claim, although the block promised each copy its own storage. Copies that write to one folder, such as two database servers, destroy each other's data, and Kubernetes says nothing.
- **Now:** the render stops and names the component, the volume and the number of copies. Nothing in the cluster changes.
- **Find out:** list the StatefulSets with more than one replica and a claim, and check each autoscaler too:

  ```bash
  kubectl get statefulset -A -o json | jq -r '.items[]
    | select(.spec.replicas > 1)
    | . as $s | .spec.template.spec.volumes[]? | select(.persistentVolumeClaim)
    | "\($s.metadata.namespace)/\($s.metadata.name) \($s.spec.replicas) \(.persistentVolumeClaim.claimName)"'
  ```

- **Such a database may already have lost data.** Before you restart, scale or upgrade anything, read the data through each running copy and compare: a running server can show rows that are not safe on the disk. Make a dump from each copy that differs.
- **Then:** run one copy (`scaling.count: 1`, or `scaling.auto.max: 1`), or wait for catalog 5, which gives each copy its own disk.
- A claim with `ReadWriteMany` or `ReadOnlyMany`, and a `persistentClaimRef`, stay allowed. Allow several writers only for an application that is made for it.
- A workload with one copy renders as before.
