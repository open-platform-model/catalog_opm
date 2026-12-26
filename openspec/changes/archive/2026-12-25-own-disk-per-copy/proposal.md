## Why

The copies of a stateful workload mount one claim. Two database servers on one disk destroy each other's data, and
version 4 can only refuse that case. Each copy needs its own disk, which a running application cannot get without a
step by hand, so it is a new major.

## What Changes

- **BREAKING** The module path is `opmodel.dev/catalogs/opm@v5`.
- **BREAKING** Every resource, trait and blueprint moves to a new apiVersion segment (`v1beta2`, `v1alpha2`), so that
  two majors serve one Platform without contract collisions.
- **BREAKING** A stateful workload renders a claim template for each `ReadWriteOnce` `persistentClaim`, and no claim
  object for it. The refusal of several copies on such a claim goes.

## Before / After

**Before**

```cue
spec: template: spec: volumes: [{name: "data", persistentVolumeClaim: claimName: "shop-db-data"}]
```

**After**

```cue
spec: volumeClaimTemplates: [{metadata: name: "data", spec: accessModes: ["ReadWriteOnce"]}]
```

## Impact

Every module changes its import lines. A running stateful application needs its disk moved once; the page
"Move to catalog 5" has the steps. A provider of `backup` or `backup-command` must serve `v1alpha2`. Release class:
`feat!`.

## User stories

- As a module author, I want several copies of a database each to have their own storage.

## Enhancement

None.
