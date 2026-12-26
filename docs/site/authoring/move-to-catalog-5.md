---
title: "Move to catalog 5"
description: "Move an application from opm catalog 4 to 5, and move the disk of a stateful application to its new claim."
type: how-to
weight: 31
---

Catalog 5.0.0 changes one thing in the cluster: each copy of a stateful workload gets its own disk. It also gives every building block a new version (`v1beta1` is now `v1beta2`, `v1alpha1` is now `v1alpha2`), so that catalog 4 and catalog 5 can serve one Platform side by side. You can move one application at a time, when you want to.

## Who needs to do what

| Your module | What you do |
| --- | --- |
| No stateful workload, or a stateful one with no `ReadWriteOnce` `persistentClaim` | Change the import lines. The cluster objects stay the same. |
| A stateful workload with a `ReadWriteOnce` `persistentClaim` | Change the import lines, and [move the disk](#move-a-disk) once for each running application. |
| It uses `backup` or `backupCommand` | Your platform needs a backup provider that serves their `v1alpha2` versions. Ask its author before you move. |
| It names the claim of a stateful workload in a `persistentClaimRef` | That claim gets a new name, `<volume>-<statefulset>-0`. Change the reference. |
| The name of a StatefulSet is over 54 characters | Set `metadata.resourceName` in the same release as the move, and use the new name for the new claim, see [step 1](#steps). |

A `ReadWriteMany` or `ReadOnlyMany` claim stays one claim that all copies share. A `persistentClaimRef`, a Deployment, a DaemonSet and a task keep what they do.

## Before you begin

- The `opm` CLI 1.5.0 or newer, and the controller 1.5.0 or newer where you use it. `opm controller install` of the CLI 1.5.0 installs that controller. Both refuse a new version that would start an application on another disk than the one that holds its data. Older versions do not, and can start it on an empty disk.
- Catalog 4.11.0 running without errors. Read the entries of "Upgrade the OPM catalog" up to it first.
- `kubectl` and `jq`.

## Run catalog 4 and catalog 5 on one Platform

Skip this when your cluster has no Platform: each module then brings its own catalog.

1. Add catalog 5 to the Platform, and keep catalog 4:

   ```bash
   kubectl edit platform cluster
   ```

   ```yaml
   spec:
     registry:
       opmodel.dev/catalogs/opm@v4:
         version: "4.11.0"   # the version you run now
       opmodel.dev/catalogs/opm@v5:
         version: "5.0.0"
   ```

2. Check that the Platform is ready: `kubectl get platform cluster`. Nothing that runs changes.
3. Move one module at a time, as below.
4. When no module that you run imports catalog 4, remove the `@v4` entry. An application that still needs it stops rendering and reports why. Nothing of it is deleted. Put the entry back to recover.

## Change the import lines

Find the lines, from the folder of the module:

```bash
grep -rnE 'opmodel\.dev/catalogs/opm(@v4|/(resources|traits|blueprints)/v1(beta|alpha)1)' --include='*.cue' .
```

Before:

```cue
// cue.mod/module.cue
deps: "opmodel.dev/catalogs/opm@v4": v: "v4.11.0"

// components.cue
bp "opmodel.dev/catalogs/opm/blueprints/v1beta1"
tra "opmodel.dev/catalogs/opm/traits/v1alpha1"
```

After:

```cue
// cue.mod/module.cue
deps: "opmodel.dev/catalogs/opm@v5": v: "v5.0.0"

// components.cue
bp "opmodel.dev/catalogs/opm/blueprints/v1beta2"
tra "opmodel.dev/catalogs/opm/traits/v1alpha2"
```

Do not change a Kubernetes API version that only looks alike, such as `storage.k8s.io/v1beta1`. Then run `opm module tidy` and `opm module vet`, and publish the module as a new version. If you use a module of somebody else, wait for its release on catalog 5.

## Move a disk

Catalog 4 rendered one claim, `<instance>-<component>-<volume>`, and the StatefulSet mounted it. Catalog 5 renders a claim template, and Kubernetes creates `<volume>-<statefulset>-0` from it. The steps give the disk you have that new name. No data is copied. The application is down from step 4 to step 7.

Kubernetes does not let a StatefulSet gain a claim template, so the StatefulSet is deleted once and created again.

**If you skip these steps,** the CLI 1.5.0 and the controller 1.5.0 refuse the new version. Nothing is written, and the old application keeps running.

- `opm instance apply` and its `--dry-run` stop with exit code 2. `opm instance diff` shows the differences and then exits 2.
- A ModuleInstance reports `Ready` `False` with the reason `DiskRefused`.

The message names the claim that holds your data and the claim that the new version would use. No setting switches this off: not `--force`, not `--delete-data`, not `spec.rollout.forceConflicts`, not `spec.dataPolicy`. You see the same refusal when you delete the StatefulSet and apply too early. The message ends with a command that deletes the old claim. **That command destroys the data.** Do not use it to get past the refusal.

A StatefulSet that somebody deleted can still be restored: when you apply exactly what was last applied with success, and its claim exists, the application comes back on that claim.

**One moment is not protected:** in step 6 the old claim is gone and the new one is not there yet. An apply in that moment starts the application on a new, empty disk. Your data is then still on the volume of step 5, because its policy is `Retain`. So do not apply before the check of step 6 says `Bound`.

**CLI and controller before 1.5.0 do not refuse.** With `spec.rollout.forceConflicts: true` such a controller deletes the StatefulSet, starts the application on an empty disk and reports `Ready`. With `spec.dataPolicy: Delete` it also deletes the old claim. Upgrade them before you give the Platform or an application anything of catalog 5.

What happens to the data of a deleted claim depends on the reclaim policy of its volume. With `Delete`, the data is gone.

### Steps

1. Find the claims to move. Build the new version and read the `volumeClaimTemplates` and the name of the StatefulSet:

   ```bash
   opm instance build <instance.cue>
   ```

   Then list what runs now:

   ```bash
   kubectl get statefulset -A -o json | jq -r '.items[]
     | .metadata as $m
     | select($m.labels["app.kubernetes.io/managed-by"] // "" | startswith("opm-"))
     | .spec.template.spec.volumes[]? | select(.persistentVolumeClaim)
     | "\($m.namespace) \($m.name) \(.name) \(.persistentVolumeClaim.claimName)"'
   ```

   Move a line when its volume is a claim template in the new version. A claim that the module names in a `persistentClaimRef` does not move. Set these for one line, and repeat steps 4 to 6 for each further volume:

   ```bash
   NS=<namespace> STS=<statefulset> VOL=<volume> OLD=<claim>
   NEWSTS="$STS"
   NEW="$VOL-$NEWSTS-0"
   ```

   `STS` is the StatefulSet that runs now. When the new version gives it another name, as for a name over 54 characters, set `NEWSTS` to that name and set `NEW` again. In the steps below, delete `$STS` and create `$NEW`.

   **A StatefulSet with more than one copy** shared one disk. Copy 0 gets that disk, and every other copy starts empty. Read "A stateful workload with several copies on one disk is refused" in "Upgrade the OPM catalog" first: the data can be damaged already.

2. **Back up.** Use the tool of the application, such as a database dump, or a volume snapshot. Check that you can read the backup.
3. Stop the controller from acting while you work. Skip this for an instance that the CLI manages.

   ```bash
   kubectl patch moduleinstance <name> -n "$NS" --type=merge \
     -p '{"spec":{"suspend":true,"dataPolicy":"Keep","rollout":{"forceConflicts":false}}}'
   ```

   Note the old values, to set them again in step 8. When a tool such as Flux or Argo CD writes the ModuleInstance, make the change there.

   Check: `kubectl get moduleinstance <name> -n "$NS"` reports `Suspended`.

4. Stop the application:

   ```bash
   kubectl delete statefulset "$STS" -n "$NS" --cascade=foreground
   ```

   Check: no pod of it is left, and `kubectl get pvc "$OLD" -n "$NS"` still says `Bound`.

5. Protect the volume, and save the old claim:

   ```bash
   kubectl get pvc "$OLD" -n "$NS" -o json > "claim-$NS-$OLD.json"
   PV=$(jq -r .spec.volumeName "claim-$NS-$OLD.json")
   POLICY=$(kubectl get pv "$PV" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}')
   echo "volume $PV, policy $POLICY"
   kubectl patch pv "$PV" --type=merge -p '{"spec":{"persistentVolumeReclaimPolicy":"Retain"}}'
   ```

   Check: `kubectl get pv "$PV"` shows `Retain`. **Do not go on until it does.**

6. Give the volume to a claim with the new name:

   ```bash
   jq --arg name "$NEW" --arg vol "$VOL" '{apiVersion: "v1", kind: "PersistentVolumeClaim",
     metadata: {name: $name, namespace: .metadata.namespace, labels: {
       "app.kubernetes.io/name": .metadata.labels["app.kubernetes.io/name"],
       "module-instance.opmodel.dev/name": .metadata.labels["module-instance.opmodel.dev/name"],
       "volume.opmodel.dev/name": $vol}},
     spec: .spec}' "claim-$NS-$OLD.json" > "claim-$NS-$NEW.json"

   kubectl delete pvc "$OLD" -n "$NS"
   ```

   Then run these two together, so that no other waiting claim takes the free volume:

   ```bash
   kubectl patch pv "$PV" --type=json -p '[{"op":"remove","path":"/spec/claimRef"}]'
   kubectl apply -f "claim-$NS-$NEW.json"
   ```

   Check: `kubectl get pvc "$NEW" -n "$NS"` says `Bound`, and its volume is `$PV`. **Do not go on until it does.**

7. Apply the new version.
   - CLI: `opm instance apply <instance.cue>`.
   - Controller: set the new module version on the ModuleInstance, then set `spec.suspend` to `false`.

   Check: the pod is ready, the application shows your data, and `kubectl get pvc -n "$NS"` shows no new, empty claim for this volume.

8. Restore the settings, after you have checked the data:

   ```bash
   kubectl patch pv "$PV" --type=merge -p "{\"spec\":{\"persistentVolumeReclaimPolicy\":\"$POLICY\"}}"
   ```

   Set `spec.dataPolicy` and `spec.rollout.forceConflicts` back if you want them. The new claim is not tracked by OPM, so neither setting deletes it.

**Way back before step 7:** put the claim under its old name again. Delete the claim `$NEW`, remove the `claimRef` of the volume, and apply the saved claim:

```bash
jq '{apiVersion, kind, metadata: {name: .metadata.name, namespace: .metadata.namespace, labels: .metadata.labels}, spec}' \
  "claim-$NS-$OLD.json" > "back-$NS-$OLD.json"
kubectl delete pvc "$NEW" -n "$NS"
kubectl patch pv "$PV" --type=json -p '[{"op":"remove","path":"/spec/claimRef"}]'
kubectl apply -f "back-$NS-$OLD.json"
```

Then apply the old version.

## You copy the data yourself

You can also move the data with the tool of the application, such as a database dump, and keep the old disk as it is.

1. Make the dump, and check that you can read it.
2. Do step 3 of the steps above, and delete the StatefulSet as in step 4. While the StatefulSet is there, OPM still refuses, with or without the label of the next step.
3. Take the label from the old claim. This deletes nothing, and OPM no longer counts it as a disk of this application. The CLI and the controller 1.5.0 then leave it alone, with `--delete-data` and `dataPolicy: Delete` too.

   ```bash
   kubectl label pvc "$OLD" -n "$NS" module-instance.opmodel.dev/name-
   ```

4. Apply the new version, as in step 7. The claim `$NEW` starts empty, unless you made and filled it before.
5. Load the dump into the application, and check the data. Keep the old claim until you are sure.

## Go back to catalog 4

1. Set the copies to 1. Catalog 4 mounts one disk, so only the disk of copy 0 goes back. The disks of the other copies stay in the cluster with their data.
2. Do steps 2 to 5 above, with `OLD` set to the claim of copy 0 (`<volume>-<statefulset>-0`) and `NEW` to `<instance>-<component>-<volume>`.
3. Delete the claim of copy 0, remove the `claimRef`, and create the claim from the file that you saved when you moved to catalog 5, with the `jq` command of the way back. Without that file, give the claim the labels `app.kubernetes.io/managed-by` (`opm-cli` or `opm-controller`) and `module-instance.opmodel.dev/uuid` (as on the StatefulSet). Without them OPM refuses to apply over it.
4. Apply the old version of the module, and resume the controller.

## Change a disk later

Kubernetes never changes a claim template. A new `size`, `storageClass`, a volume that you add, remove or rename: the apply fails with `Forbidden: updates to statefulset spec`, and nothing of the StatefulSet changes, a new image included.

**The name of a claim holds the volume and the StatefulSet: `<volume>-<statefulset>-<n>`.** A new name of either gives other claims.

- A new `metadata.resourceName` on a component with such a claim is refused by the CLI and the controller 1.5.0, because the old claims are still there. To keep the data, move every claim, see "Shorten the name of a StatefulSet on catalog 5" in "Upgrade the OPM catalog".
- **A renamed volume key, component or instance is not refused.** OPM takes it for a new disk or a new application, and it starts empty. The old claims stay in the cluster.

To grow a disk, when its storage class allows volume expansion:

1. Set the new size on each claim: `kubectl patch pvc <claim> -n <namespace> --type=merge -p '{"spec":{"resources":{"requests":{"storage":"<size>"}}}}'`.
2. Delete the StatefulSet and keep its pods: `kubectl delete statefulset <name> -n <namespace> --cascade=orphan`.
3. Apply again. The new StatefulSet takes over the pods and the claims.

For an added volume or a new storage class, steps 2 and 3 are enough. For a renamed volume they give an empty disk. The pods restart, and only a claim that does not exist yet is created from the new template. An existing claim keeps its size and class.

With `forceConflicts: true` the controller does step 2 and 3 itself and restarts the pods. **The claims do not grow:** do step 1 yourself.

## Remove the disks of a deleted application

Kubernetes keeps the claims of a claim template when the application is deleted or scaled down, and so does OPM, with `--delete-data` and `dataPolicy: Delete` too. A later install with the same names, or a scale up, takes them back with their old data.

List them, check the list, then delete:

```bash
kubectl get pvc -n <namespace> -l module-instance.opmodel.dev/name=<instance>,volume.opmodel.dev/name
kubectl delete pvc -n <namespace> <claim>...
```
