# Authoring rules for transformers and provider adapters

**Status:** Permanent authoring rules, measured 2026-09-13 against CUE `v0.17.1` and the
shipped kernel during the enhancement 0015 backup experiments
(`02-policy-and-command`). Every rule below cost a failed render or a failed platform
build before it was written down.

These apply to any `#ComponentTransformer`, in this catalog or in a provider catalog that
implements one of this catalog's `fulfilment: "provider"` contracts.

## 1. The per-volume selection key is `volume.opmodel.dev/name`

`#PVCTransformer` stamps every rendered PersistentVolumeClaim with

```cue
labels: #context.labels & {"volume.opmodel.dev/name": volumeName}
```

where `volumeName` is the component's **volume map key** — exactly what
`backup@v1alpha1`'s `volumes` field names.

**An adapter that backs up, snapshots or otherwise selects one of a component's volumes
MUST match on this label.** There is no other stable way to tell one of a component's PVCs
from another: the object name is `<instance>-<component>-<volume>`, which is a rendering
detail, not a contract.

## 2. Build label maps by comprehension; add keys to `labels`, never to `componentLabels`

`#context.componentLabels` is a **closed** struct. Unifying an extra key into it fails:

```cue
// WRONG — "field not allowed", surfaced only as an opaque transformer error at render
labels: #context.componentLabels & {"volume.opmodel.dev/name": volumeName}
```

`#context.labels` is open (it ends in `...`) and accepts an extra key by unification, which
is the form rule 1 uses. When you need to reshape a label map rather than add to it, build a
new struct by comprehension over the source map instead of unifying into it.

## 3. Validation inside a transformer never uses `error()` without a guard

A transformer definition is evaluated **once at platform build time, with no component in
scope**. An `error()` fallback intended to reject a bad component therefore fires during that
evaluation and refuses *every platform that carries the catalog* — the catalog becomes
unusable, and the message names the platform, not the offending module.

```cue
// WRONG — fires at platform build, with no component present
_port: #component.spec.expose.port | error("expose.port is required")
```

An `error()` behind guards that hold only for a concrete component is safe, because the
platform build does not reach it. Use it where the constraint cannot say what is wrong
(`#ServiceTransformer`, `nodePort` on a ClusterIP Service). Put it on a field of the output
that the Kubernetes type has, outside any hidden field: an `error()` in the main container,
which reaches the pod through a hidden field and `list.Concat`, panics CUE `v0.17.1` and the
CLI with it (measured 2026-12-25), so `#PodSecurityFields` refuses container settings on the pod.

Else express the requirement as a constraint the value must satisfy, and let unification produce
the bottom at render time with the field named:

```cue
// RIGHT — bottom only when a real component fails the constraint
_port: #component.spec.expose.port & int & >0
```

## 4. Guard every field computed from the component on presence

The same single evaluation with no component means any field derived from `#component`
must tolerate its absence. An unguarded computation over component data fails the platform
build even when no module would ever hit it:

```cue
// WRONG — list.Max over an absent struct fails at platform build
_longest: list.Max([for _, v in #component.spec.backup.retention {v}])

// RIGHT — computed only when the source is actually there
if #component.spec.backup.retention != _|_ {
    _longest: list.Max([for _, v in #component.spec.backup.retention {v}])
}
```

This is the transformer-side counterpart of the blueprint rule in
`cue-guard-closedness-workaround.md`: there the guard must be hoisted out of `spec`, here
the guard must exist at all.

## 5. Quoting a module's shell line is the adapter's job

`backup-command@v1alpha1`'s `command` is "a shell line", with no restriction on which
characters it contains. An engine that wraps it in its own shell invocation (k8up's
`sh -c '...'`) must escape the line or use an exec form. The contract deliberately carries
no quote ban: banning one character in the contract only moves the breakage to the next one
and makes every module pay for one engine's wrapper.

## 6. OPM-only input on a passthrough object is a definition field, never a hidden one

Some members carry objects the transformer renders as written, yet the transformer needs one
fact the object does not hold: `objects@v1alpha1` needs each custom resource's scope
(`Namespaced` or `Cluster`) to decide whether the instance namespace applies. That fact is
OPM's input, and it must never reach the cluster.

Put it in a **definition field** on the object (`#scope`), not a regular field and not a
hidden one:

```cue
// the author writes it beside the object
selfsigned: {
	#scope:     "Cluster"
	apiVersion: "cert-manager.io/v1"
	kind:       "ClusterIssuer"
	spec: selfSigned: {}
}

// the transformer copies regular fields only, so #scope is never emitted
for k, v in o if k != "metadata" {(k): v}
if o.#scope == "Namespaced" if o.metadata.namespace == _|_ {
	namespace: #context.#moduleInstanceMetadata.namespace
}
```

- **Hidden fields are package-scoped.** A module's `_scope` and the transformer's `o._scope`
  name two different fields, because the transformer lives in the catalog's package; the read
  never sees the module's value.
- **A definition field crosses packages, and the kernel carries it.** Measured 2026-10-02
  (CUE `v0.17.1`, cli at `db4f9fd`, change `add-objects-resource`): `opm module build` handed
  `#transform` the component's `#scope`, and the rendered objects carried no trace of it.
  `cue export` never writes a definition, and a field comprehension (`for k, v in o`) never
  iterates one, so nothing has to strip it.
- **A regular field would have to be stripped by hand** in every transformer that copies the
  object, and one that forgets ships an unknown field to the API server.

A refusal that depends on such a field sits in the member's schema, behind guards that hold
only for a concrete entry, never in the transformer (rule 3). See
`src/resources/v1alpha1/objects.cue` for the schema side.

## 7. A field of the shared security context is wired at every scope it renders at

`#SecurityContextSchema` (`resources/v1beta1/container.cue`) is one schema for two
scopes: a container's `securityContext`, and the pod-level `securityContext` of the
`security-context` trait. Adding a field to it is not done until every renderer of each
scope Kubernetes accepts it at carries it:

- **Pod scope:** the pod-level block of all five workload transformers (Deployment,
  StatefulSet, DaemonSet, Job, CronJob). Each block opens with a presence guard over the
  fields it renders; the new field goes into that guard as well as into the body. Without
  it, a pod security context holding only the new field renders no `securityContext` at
  all, and a fixture that also sets `runAsNonRoot` hides the bug.
- **Container scope:** `#ToK8sContainer` in `container_helpers.cue`, which renders main,
  init and sidecar containers alike.

Assert each scope with a presence-list guard (references/fixtures.md), and give
the pod-level fixture the new field and no other pod-level field, so the presence guard
itself is under test.

## 8. A Secret renders `data`, never `stringData`

The API server only merges `stringData` into `data`, and a server-side apply that owns
`stringData` keys cannot remove them again. Encode each value with `base64.Encode` and do not
unify the object with the Kubernetes `#Secret` type, which declares `data` as CUE bytes.

## 9. A workload without an account clears the old account field

The API server copies `serviceAccountName` into the deprecated `serviceAccount`, nobody owns
the copy, and it brings a removed account back. A pod template without an identity renders
`serviceAccount: ""`. The name `default` would restart every such workload once.

## 10. A refusal whose text must reach the user

The CLI hides values in messages, so a conflict of two strings does not show them, and a
value that is interpolated inside an `error()` call reads `(not shown)`. Build the message in a
field of its own and hand that field to `error()` (`#SharedDisk`, measured 2026-12-25 with
CLI 1.3.1). Keep the `error()` behind a guard, on a field of the output.
