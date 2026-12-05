## 1. externalTrafficPolicy

- [x] 1.1 Add the field to `#ExposeSchema` and render it in the Service transformer
- [x] 1.2 Fixtures: set renders, unset absent, ClusterIP ignored

## 2. persistentClaimRef

- [x] 2.1 Add the schema, the `#VolumeSchema` arm and the `#ToK8sVolumes` mapping
- [x] 2.2 Fixtures: exact claim name, readOnly when set, no PVC rendered
- [x] 2.3 `task generate:index`; `task check` green
