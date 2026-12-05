## Context

`src/traits/v1beta1/expose.cue`, `src/transformers/service_transformer.cue`, `src/resources/v1beta1/volume.cue`, `src/transformers/container_helpers.cue` (`#ToK8sVolumes`). Enhancement 0010 holds no `persistentClaimRef` shape; the name and shape here follow the `configMapRef`/`secretRef` arms.

## Goals / Non-Goals

**Goals:** the two optional fields with fixtures. **Non-Goals:** Job/CronJob volume mapping, `loadBalancerSourceRanges`.

## Decisions

```cue
#ExposeSchema: {
	externalTrafficPolicy?: "Cluster" | "Local"
	if type == "ClusterIP" {externalTrafficPolicy?: _|_}
}
#ExternalClaimVolumeSourceSchema: {name!: string, readOnly?: bool}
#VolumeSchema: {persistentClaimRef?: #ExternalClaimVolumeSourceSchema, ...}
```

The Service transformer renders the field when set; `#ToK8sVolumes` maps `persistentClaimRef` to `persistentVolumeClaim: {claimName: name, readOnly?}`.

## Research & Decisions

### ClusterIP plus externalTrafficPolicy
**Context**: the API server rejects the field on ClusterIP Services.
**Explored**: silently ignoring it in the transformer versus a schema refusal.
**Decision**: the schema refuses it for ClusterIP with `if type == "ClusterIP" {externalTrafficPolicy?: _|_}`.
**Rationale**: adding a refusal later would be a breaking tightening. The guard tests a string field, so the closedness regression in `AGENTS.md` (struct- or list-valued guards in `spec`) does not apply. `clusterIP` is no precedent: the transformer renders it on every Service type.

### persistentClaimRef shape
**Decision**: `{name!: string, readOnly?: bool}` as a new `#VolumeSchema` arm, added to the `matchN(1, ...)` list.
**Rationale**: `name` matches the sibling `secretRef`, which uses `name` although Kubernetes calls it `secretName`; `readOnly` is the pod-level claim flag, distinct from the mount's `readOnly`.

## Risks / Trade-offs

A `matchN` list edit is a published-contract widening only.

## Durable decisions

None.
