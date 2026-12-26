---
title: "Upgrade the OPM catalog"
description: "What to check before a module moves to a newer version of the opm catalog."
type: how-to
weight: 30
---

This page lists what a running application can see when its module moves to a newer version of `opmodel.dev/catalogs/opm`. A module moves when it pins the new version. Read the entries of each version that you skip, the oldest first.

## 5.0.0

Catalog 5 is a new major. A module moves to it by changing its import lines, and catalog 4 keeps working beside it on one Platform, so nothing moves until you move it. [Move to catalog 5](/docs/authoring/move-to-catalog-5/) has the steps. This entry is for a module that comes from 4.11.0.

**Upgrade first:** the `opm` CLI to 1.5.0 and the controller to 1.5.0 or newer. An older one can start a moved application on an empty disk and report it as ready.

### A stateful application needs its disk moved once

- **Who:** a stateful workload with a `ReadWriteOnce` `persistentClaim`.
- **Before:** one claim, `<instance>-<component>-<volume>`, that every copy mounted.
- **Now:** a claim for each copy, `<volume>-<statefulset>-<n>`, made by Kubernetes from a claim template.
- **If you do nothing:** the CLI and the controller refuse the new version (`DiskRefused`), and the old one keeps running.

### What else changes for such a workload

- **Copies no longer share a disk.** Each copy starts with its own, empty one. The refusal of several copies on one disk is gone. An application whose copies must share files takes `ReadWriteMany`, or `persistentClaimRef`.
- **A claim template cannot change:** not the size, the storage class or the list of volumes. See "Change a disk later" on the move page.
- **The claims are not removed with the application,** also with `--delete-data` or `dataPolicy: Delete`.
- **The claims have fewer labels:** the component, the instance and the volume, and the selector labels. Component annotations, `managed-by` and the instance UUID are not on them. A backup tool that selects claims finds them by `volume.opmodel.dev/name`, not by a claim name.
- **A `persistentClaimRef` to such a claim** must name the new claim.

### Every block has a new version

Resources, traits and blueprints are `v1beta2` and `v1alpha2`. A platform provider of `backup` or `backupCommand` must serve the new versions.

### Shorten the name of a StatefulSet on catalog 5

The name limits of 4.11.0 hold, and a volume name can have 63 characters also for a claim template. **A new name of the StatefulSet gives other claims,** so the steps of 4.11.0 are not enough. Before the first install, set `metadata.resourceName` and you are done. For an application that runs:

1. Suspend the controller and set `dataPolicy` to `Keep`, as in step 3 of the move page.
2. Keep the labels of the StatefulSet, as in step 1 of the move page.
3. Delete the StatefulSet: `kubectl delete statefulset <name> -n <namespace> --cascade=foreground`.
4. For every copy and every volume with a claim of its own, do steps 4 to 6 of the move page, with `STS` set to the old name, `OLD` to `<volume>-<statefulset>-<n>` and `NEW` to `<volume>-<new name>-<n>`.
5. Set `metadata.resourceName` to the new name, apply, set the reclaim policies back, and resume the controller.

The refusal looks only for data that it can find by name and labels. It is no proof that every claim is moved: count them.

## 4.11.0

An application that renders today and that a cluster takes renders the same bytes. A render that a cluster would refuse now stops earlier and names the reason. The one exception is a StatefulSet of 55 characters or more, see below.

**Set the Platform to 4.11.0 before a module uses a new form.** On a Platform with 4.10 these fail: `cpu: "2"` or `"0.5"`, a memory string such as `512M`, a volume mount without the volume in it, and a volume or a mount without `readOnly`.

### A name that is too long stops the render

| Name | Longest that renders |
| --- | --- |
| CronJob | 52 |
| Job, container, volume | 63 |
| StatefulSet with copies | 54 |
| StatefulSet with `scaling.count: 0` | 63 |

The name of a workload is `<instance>-<component>`, or `metadata.resourceName` of the component.

**Before the first install**, set `metadata.resourceName` on the component, or use a shorter instance or component name. Nothing runs yet, so nothing else is needed.

**Who can set it.** The author of the module sets it on the component. The user of a module can set it in `instance.cue`: `#module: opmModule & {#components: db: metadata: resourceName: "shop-db"}`. A ModuleInstance in the cluster has no field for it, so there the author must.

`resourceName` renames the workload, the Service that `expose` makes (unless `expose.name` is set), and the routes, the PodDisruptionBudget, the NetworkPolicy and the autoscaler. A new Service name is a new DNS name. On catalog 4, claims, ConfigMaps and Secrets keep their names, because they are named after the instance and the component. On catalog 5 the claims of a claim template do not, see [5.0.0](#shorten-the-name-of-a-statefulset-on-catalog-5). A new instance or component name renames them too, and a running application then starts on an empty disk.

### StatefulSet names

A StatefulSet with copies can have 54 characters. Each pod gets a label with the name and a hash of the pod template, at most 63 characters together. The hash has up to 10 digits, and each change of the template makes a new one.

- **52 or less** always fits.
- **53 or 54** renders. About 23 of 100 hashes fit at 53, and about 2 at 54. A name that works today can stay. A later change of the pod template can stop the new pods, and then you shorten the name with the steps below.
- **55 or more** is refused. About 2 of 1000 hashes fit. If such a StatefulSet runs, shorten the name with the steps below. This also works after the Platform moved.

### Shorten the name of a running StatefulSet

These steps are for catalog 4. On catalog 5 they are not enough, see [5.0.0](#shorten-the-name-of-a-statefulset-on-catalog-5).

**Do not only rename it.** The CLI and the controller apply the new StatefulSet before they remove the old one. Both pods then write to the same disk, and two databases in one folder destroy each other's data.

Do not use `--no-prune`, or `spec.prune: false`, for these steps: the old StatefulSet then stays.

1. Set `scaling.count` of the component to `0`, and apply. Take `scaling.auto` out if the component has it.
2. Wait until `kubectl get pods -n <namespace>` shows no pod of the StatefulSet.
3. Set `metadata.resourceName`, set the old `scaling` again, and apply.

The application is down between step 1 and step 3, and starts with the same disk. If the module does not let you set `scaling`, ask its author.

### A mount of a volume that does not exist stops the render

A mount whose name is no volume of the component is refused, with the names that exist. A cluster refused such a pod before.

### Volumes and quantities are easier to write

- `volumeMounts: data: mountPath: "/data"` is enough. The name is the key, and the source stays in `volumes`.
- A mount that does not set `readOnly` takes the one of its volume. A mount that sets it keeps its own.
- `cpu` takes `"2"` and `"0.5"`. `memory` takes a number with a binary or decimal unit, such as `"512M"` or `"1.5Gi"`.

## 4.10.0

**Take 4.10.1, not 4.10.0.** Both have the changes below, but a cluster refuses a Platform with 4.10.0: `Ready` is `False` with the reason `ComparablePredicates`. If you set it already, set 4.10.1. Your applications stayed on the version before, and nothing in the cluster changed. A module that pins 4.10.0 needs no change where the Platform has 4.10.1.

**Upgrade the `opm` CLI to 1.4.0 and the controller to 1.3.0 first.** The catalog is released after them for this reason. An older CLI or controller that applies a render of 4.10.0 drops the record of the keys that a Secret held as `stringData`. A key that you remove from the module then stays in the cluster for good.

**Who decides when an application moves.**

- Where the cluster has a Platform, as with the controller, the catalog version of the Platform decides, for the controller and for the CLI. One change of the Platform moves every application at once.
- Without a Platform, the version that the module pins decides, one application at a time.

Several entries below say how to keep the old result. Each of those is a change to the module, so it needs the author of the module. If you use a module of somebody else, stay on 4.9.2 until the module has the change: keep the Platform on 4.9.2, or without a Platform do not move to a release of the module that pins 4.10.0 or 4.10.1.

**Compare before you upgrade.** Use the CLI 1.4.0: `diff` in 1.3.1 does not show fields that are added or removed.

1. With a Platform, write it to a folder: `opm platform pull ./next-platform`.
2. In that folder set the catalog to 4.10.1 in both places: `v: "v4.10.1"` in `cue.mod/module.cue`, and `version: "4.10.1"` in `platform.cue`.
3. For each instance run `opm instance diff <instance.cue> --platform ./next-platform`.

Without a Platform, pin 4.10.1 in the module and run `opm instance diff <instance.cue>`. A render that 4.10.0 refuses shows here too.

The entries are in the order of danger.

### A stateful workload with several copies on one disk is refused

- **Who:** a stateful workload with `scaling.count` or `scaling.auto.max` above 1 where a container can write to a `persistentClaim` with `accessMode: "ReadWriteOnce"`.
- **Before:** it rendered. Every copy mounted the same claim, although the block promised each copy its own storage. Copies that write to one folder, such as two database servers, destroy each other's data, and Kubernetes says nothing.
- **Now:** the render stops and names the component, the volume and the number of copies. Nothing in the cluster changes.
- **Find out:** this lists each StatefulSet that runs, or that an autoscaler can bring to, more than one copy on a claim of the catalog. A claim taken with `persistentClaimRef` is not listed.

  ```bash
  kubectl get statefulset,horizontalpodautoscaler,persistentvolumeclaim -A -o json | jq -r '
    .items as $all
    | [$all[] | select(.kind == "PersistentVolumeClaim" and .metadata.labels["volume.opmodel.dev/name"])
       | "\(.metadata.namespace)/\(.metadata.name)"] as $own
    | ([$all[] | select(.kind == "HorizontalPodAutoscaler" and .spec.scaleTargetRef.kind == "StatefulSet")
       | {key: "\(.metadata.namespace)/\(.spec.scaleTargetRef.name)", value: .spec.maxReplicas}] | from_entries) as $max
    | $all[] | select(.kind == "StatefulSet")
    | "\(.metadata.namespace)/\(.metadata.name)" as $name
    | ([.spec.replicas, $max[$name] // 0] | max) as $copies | select($copies > 1)
    | .metadata.namespace as $ns | .spec.template.spec.volumes[]? | .persistentVolumeClaim.claimName // empty
    | select("\($ns)/\(.)" as $claim | $own | index($claim))
    | "\($name) copies=\($copies) claim=\(.)"'
  ```

- **Such a database may already have lost data.** Before you restart, scale or upgrade anything, read the data through each running copy and compare: a running server can show rows that are not safe on the disk. Make a dump from each copy that differs.
- **Then, one of these:**
  - run one copy (`scaling.count: 1`, or `scaling.auto.max: 1`);
  - for an application that is made for several writers, use a claim made for many (`accessMode: "ReadWriteMany"`). A claim that exists cannot change its mode, see the entry on access modes;
  - for an application that is made to share, take the claim by name with `persistentClaimRef`;
  - wait for catalog 5, which gives each copy its own disk.
- A volume that every container mounts with `readOnly: true` is not refused.
- A workload with one copy is not affected by this entry.

### A task or scheduled task mounts another claim

- **Before:** a task with a `persistentClaim` volume named `data` mounted the claim called `data`, while the catalog created a claim called `<instance>-<component>-data`. Every other kind of volume was left out of the pod.
- **Now:** a task mounts its volumes as every other workload does. A `persistentClaim` volume mounts `<instance>-<component>-<volume>`, and `configMap`, `secret`, `emptyDir`, `hostPath`, `nfs`, `projected` and the reference volumes reach the pod.
- **Check:** whether a claim with the bare volume name exists in the namespace and holds data that a task uses.
- **Keep the old result:** declare the volume as `persistentClaimRef: name: "data"`, which mounts that claim and creates none.
- A Job that exists already cannot take another volume. The CLI 1.4.0 and the controller 1.3.0 replace it when it is finished, and the task runs once more.

### A network policy with egress rules governs egress

- **Before:** without `policyTypes`, the policy governed ingress only. Egress rules had no effect.
- **Now:** as in Kubernetes, a policy with egress rules governs ingress and egress. Outgoing traffic that no rule allows is blocked, DNS included.
- **Check:** every `networkPolicy` with `egress` and no `policyTypes`. Ingress stays blocked without ingress rules, as before.
- **Keep the old result:** `policyTypes: ["Ingress"]`. To limit only outgoing traffic, set `["Egress"]`.

### Security settings of the workload take effect

- **Before:** `privileged`, `readOnlyRootFilesystem`, `allowPrivilegeEscalation` and `capabilities` of the workload `securityContext` were dropped. A task lost `fsGroup` too.
- **Now:** each container that does not set the field itself takes it: the main, sidecar and init containers. The container wins. `fsGroup` reaches the pod of a task.
- Kubernetes refuses a container that forbids privilege escalation and is privileged or adds `SYS_ADMIN`. So `allowPrivilegeEscalation: false` of the workload does not reach such a container, and `privileged: true` or `SYS_ADMIN` of the workload does not reach a container that sets `allowPrivilegeEscalation: false`. When the workload sets both, `allowPrivilegeEscalation: false` is left out.
- **Check:** every workload `securityContext`. A container that writes to its own file system, or needs a capability, can now fail. `privileged: true` gives every container of the workload that right. The pods restart.
- **Keep the old result:** remove the field from the workload, or set it on one container.
- `fsGroup` and `supplementalGroups` on a container had no effect and are now refused. Move them to the `securityContext` of the component.
- A Job that exists already cannot change. The CLI 1.4.0 and the controller 1.3.0 replace it when it is finished, and the task runs once more.

### A removed identity takes effect

- **Before:** when you removed `workloadIdentity` from a workload, its pods kept the old ServiceAccount.
- **Now:** a workload without the trait clears the account. Such a workload moves to the `default` account at the first apply, which restarts its pods.
- **Check:** every workload that has no `workloadIdentity` and still runs under an account that it needs.
- **Find out:** this lists the workloads of OPM that run under an account of their own. Compare each with its module: one without `workloadIdentity` moves to `default`.

  ```bash
  kubectl get deployment,statefulset,daemonset,cronjob,job -A -l module.opmodel.dev/name -o json | jq -r '
    .items[]
    | (.spec.jobTemplate.spec.template.spec // .spec.template.spec) as $pod
    | select(($pod.serviceAccountName // "default") != "default")
    | "\(.kind) \(.metadata.namespace)/\(.metadata.name) \($pod.serviceAccountName)"'
  ```

- **Keep the old result:** add `workloadIdentity: name: "<account>"` to the component.
- A workload that never had an identity does not restart. Its rendered output changes, so a controller applies it once.

### A task with `parallelism` and no `completions` runs its pods at once

- **Before:** the Job had `completions: 1`, so one pod ran.
- **Now:** as in Kubernetes, the Job is a work queue: up to `parallelism` pods run at once.
- **Check:** every task with `parallelism` above 1, above all one that must not run twice at once, such as a migration.
- **Keep the old result:** set `completions: 1`, or remove `parallelism`.

### A finished task stays, and runs no time limit

- **Before:** a task was stopped after 300 seconds and deleted 100 seconds after it finished, unless `jobConfig` said otherwise. The next apply then ran it again.
- **Now:** neither limit exists unless you set it. A finished Job stays, and it does not run again.
- **The move to 4.10.0 runs each task once more.** The old Job is gone, because the old limit deleted it, so the first apply creates it again. That was so before too, at every change of the application. A task that must not run twice needs a look before you upgrade.
- When you change the image or the settings of a finished task, the CLI 1.4.0 and the controller 1.3.0 replace the Job, and the new task runs. The logs of the old run go with the old Job. A task that still runs is never replaced: the update stops and says so.
- **Check:** a task that relied on the 300 second limit to end it, and a task that must not run again after a change, such as a one-time import.
- **Keep the old result:** `jobConfig: {activeDeadlineSeconds: 300, ttlSecondsAfterFinished: 100}`.

### A volume claim asks for the access mode that you wrote

- **Before:** every claim was `ReadWriteOnce`.
- **Now:** a claim has the `accessMode` of the volume. A claim that exists cannot change it, so the apply is refused.
- **Check:** every `persistentClaim` with `ReadWriteMany` or `ReadOnlyMany`.
- **One copy, keep the claim and its data:** set `accessMode: "ReadWriteOnce"`.
- **A stateful workload with several copies:** its copies share one `ReadWriteOnce` disk today, so read the first entry before anything else. `ReadWriteOnce` is then refused. Declare the volume as `persistentClaimRef: name: "<instance>-<component>-<volume>"`, the name of the claim that exists. The claim then leaves the render: do not apply with `--delete-data`, and do not use `dataPolicy: Delete`, or the claim and its data are deleted.
- Do not delete a claim to change its mode unless you have copied the data.

### Secrets render `data`

- **Before:** a Secret rendered `stringData`. A key that you removed from the module stayed in the cluster.
- **Now:** a Secret renders `data` in base64. The cluster holds the same bytes, and no Secret name changes.
- **Check:** each Secret for old keys. Only a key that you removed before the first apply with 4.10.0, while an older CLI or controller applied the application, stays. Delete it by hand.
- A tool that reads `stringData` from the rendered manifests must read `data`.
- Write text in `data`, as before. A value that is base64 already stays that text.

### `automountToken: false` of the identity reaches the pods

- **Before:** `workloadIdentity.automountToken` had no effect.
- **Now:** with `false`, the pod has `automountServiceAccountToken: false`, and the pods restart. `true` is the default of Kubernetes and is not rendered: nothing changes, and an account that itself forbids the token wins.
- **Check:** every `automountToken: false`. An application that calls the Kubernetes API loses its token.
- **Keep the old result:** remove `automountToken`.
- The trait creates no ServiceAccount, as before. Declare the account with the service account resource, or create it yourself.

### Routes and metric targets are checked

- **Before:** a misspelt or unknown field in a route was ignored, such as `hostname` for `hostnames`. A metric with `averageUtilization` and `averageValue` used the percentage.
- **Now:** both stop the render.
- **Check:** render your modules. A route that had `hostname` answered for every host: check what it published.
- **Keep the old result:** remove the field. A route rule now takes `name` (Gateway API 1.4 or newer) and an HTTP rule takes `timeouts`.

### A scheduled task takes its start deadline

- **Before:** `startingDeadlineSeconds` had no effect. `suspend` was refused.
- **Now:** both reach the CronJob.
- **Check:** every `startingDeadlineSeconds`: a run that starts later than this is skipped.
- **Keep the old result:** remove the field.

### A NodePort Service no longer asks for its service port as the node port

- **Before:** with type `NodePort`, `exposedPort` was also the node port, so a cluster refused `exposedPort: 80`.
- **Now:** the node port is `nodePort` when you set it, else an `exposedPort` from 30000 to 32767, else Kubernetes picks one.
- **Check:** a cluster with its own node port range, where a module relied on an `exposedPort` outside 30000 to 32767.
- **Keep the old result:** set `nodePort` to that number.

### Autoscaling on a daemon or a task creates no autoscaler

- **Before:** `scaling.auto` on a daemon or a task created a HorizontalPodAutoscaler for a Deployment that did not exist.
- **Now:** no autoscaler is created, the render warns that the trait is not handled, and the old object is removed at the next apply.
- **Check:** nothing to keep. The old autoscaler did not scale anything.

### Modules that did not render now render

A route with `tls`, and a ServiceAccount without `automountToken`, failed to render. They render now, and no running application is affected.
