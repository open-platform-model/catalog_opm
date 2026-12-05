## Why

NorthByte ports its Minecraft modules to OPM v1 and needs two things the catalog cannot express. A LoadBalancer Service in front of mc-router must keep client source IPs, which needs `externalTrafficPolicy: Local`. An ops sidecar module must mount another release's server-data PVC, but `claimName` is always derived from the module's own volume name.

## What Changes

- `#ExposeSchema` gains optional `externalTrafficPolicy?: "Cluster" | "Local"`. The Service transformer renders it only when set. `#ExposeSchema` refuses it for type ClusterIP, where the API server rejects it.
- `#VolumeSchema` gains the source arm `persistentClaimRef?: {name!: string, readOnly?: bool}`, beside `configMapRef` and `secretRef`. It mounts an existing PVC by exact name. `#PVCTransformer` renders nothing for it.
- Both are additive optional fields; no `apiVersion` moves.

## Before / After

**Before**

```cue
#ExposeSchema: {type: "ClusterIP" | "NodePort" | "LoadBalancer", clusterIP?: "None", ...}
#VolumeSchema: {persistentClaim?: ..., configMapRef?: ..., secretRef?: ..., matchN(1, [..., {secretRef!: _}])}
```

**After**

```cue
#ExposeSchema: {..., externalTrafficPolicy?: "Cluster" | "Local", if type == "ClusterIP" {externalTrafficPolicy?: _|_}}
#ExternalClaimVolumeSourceSchema: {name!: string, readOnly?: bool}
#VolumeSchema: {..., persistentClaimRef?: #ExternalClaimVolumeSourceSchema, matchN(1, [..., {secretRef!: _}, {persistentClaimRef!: _}])}
```

## Impact

Additive on `v1beta1`. Existing modules render unchanged. Release class: `feat:`. A Job or CronJob using `persistentClaimRef` renders a volumeMount with no matching volume, which the API server rejects at apply. The Job/CronJob fix is a separate `fix:` change. Follow-up: the Job and CronJob `persistentClaim` arm uses the unprefixed claim name (`job_transformer.cue:197`), while the PVC transformer names the claim `{instance}-{component}-{vol}`.

## Enhancement

None.
