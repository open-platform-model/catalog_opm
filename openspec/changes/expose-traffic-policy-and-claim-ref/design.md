## Context

`src/traits/v1beta1/expose.cue`, `src/transformers/service_transformer.cue`, `src/resources/v1beta1/volume.cue`, `src/transformers/container_helpers.cue` (`#ToK8sVolumes`). Enhancement 0010 holds no `persistentClaimRef` shape; the name and shape here follow the `configMapRef`/`secretRef` arms.

## Goals / Non-Goals

**Goals:** the two optional fields with fixtures. **Non-Goals:** Job/CronJob volume mapping, `loadBalancerSourceRanges`.

## Decisions

```cue
#ExposeSchema: {
	externalTrafficPolicy?: "Cluster" | "Local"
}
#ExternalClaimVolumeSourceSchema: {name!: string, readOnly?: bool}
#VolumeSchema: {persistentClaimRef?: #ExternalClaimVolumeSourceSchema, ...}
```

The Service transformer renders the field when set and the type is not ClusterIP; `#ToK8sVolumes` maps `persistentClaimRef` to `persistentVolumeClaim: {claimName: name, readOnly?}`.

## Research & Decisions

### ClusterIP plus externalTrafficPolicy
**Context**: the API server rejects the field on ClusterIP Services.
**Explored**: silently ignoring it in the transformer versus a schema refusal.
**Decision**: the transformer drops it on ClusterIP; the schema accepts it on every type.
**Rationale**: the first release shipped the schema refusal (`if type == "ClusterIP" {externalTrafficPolicy?: _|_}`), and the catalog publish compat gate refused opm 4.8.0 for it: `#ExposeTrait v1beta1 ... spec.expose domain narrowed (value not an instance)`. A conditional refusal makes the v1beta1 contract narrower than 4.7.0, so it is not additive. Dropping the field in the transformer keeps the change purely additive; the fixture `_testServiceETPClusterIPAbsent` pins that the field never renders on ClusterIP.

### persistentClaimRef shape
**Decision**: `{name!: string, readOnly?: bool}` as a new `#VolumeSchema` arm, added to the `matchN(1, ...)` list.
**Rationale**: `name` matches the sibling `secretRef`, which uses `name` although Kubernetes calls it `secretName`; `readOnly` is the pod-level claim flag, distinct from the mount's `readOnly`.

## Risks / Trade-offs

A `matchN` list edit is a published-contract widening only.

## Durable decisions

None.
