# Name constraints: where they go and how they behave

Core (`opmodel.dev/core@v1` from `v1.2.0`; on the major 2 line from `v2.0.0-alpha.6`) gives every `#Resource`, `#Trait` and `#Blueprint` a hidden slot `#nameConstraint: _`, and `#Component` asserts the resolved `metadata.resourceName` against the conjunction of every attached primitive's slot (enhancement 0019: dot-hostile primitives declare a `#nameConstraint`, and the component asserts the resolved name against their conjunction). This note is the catalog side of that contract: what a catalog author declares, where, and two evaluator behaviours that are invisible in review.

## The rule: the primitive that owns the reason declares the constraint

A name is dot-restricted iff it becomes a DNS label somewhere. The primitive whose rendered object puts the name in that position is the one that declares the slot; `#Component` and the transformers never carry per-kind knowledge.

| Primitive | Slot | Why |
| --- | --- | --- |
| `#ExposeTrait` | `c.#ServiceNameType` | the Service name is the first FQDN label, and the API server validates it as DNS-1035 (alphabetic first rune) |
| `#StatefulWorkloadBlueprint` | `res.#StatefulNameShape` | pod DNS `<sts>-<n>.<svc>...` puts the StatefulSet name in a label position, so no dots; the length is refused by the StatefulSet transformer, which can name it |
| the `#Container` wrapper, on its container entry | computed: `#StatefulNameShape` when the component's derived `matchLabels` `workload-type` reads `stateful`, top otherwise (enhancement 0019: a primitive computes its `#nameConstraint` from its own state, so the stateful constraint lives on the container resource) | the StatefulSet transformer keys on the label, not on the blueprint, so a raw container component must be covered too |
| `#NamespacesResource` | `c.#NameType`; the rendered names are asserted on the `#Namespaces` wrapper (`"\(ns.name)" & c.#NameType`) | a Namespace name is the second label of every FQDN; this resource renders exact names from its map, so the wrapper assertion is what protects the object. The schema field stays `string`: a type there unifies into the `*KeyName` default and silently drops it (measured) |
| `#ObjectsResource` | none: the slot stays top | each entry renders under its own `metadata.name` (the map key by default), exactly as written, never derived from the component's `resourceName`; the kinds are the author's, so no single DNS rule applies, and the API server validates each name for its kind. The component's `resourceName` names nothing this resource renders |

A primitive that does not care leaves the slot alone: top is the identity under unification and costs nothing. Never guard on the slot's presence (`x.#nameConstraint != _|_` is false for a non-concrete value on cue v0.17.1 and silently never propagates); core collects unconditionally.

## A computed constraint must resolve on every attachment path

```cue
#Container: c.#Component & {
	matchLabels: _
	#resources: (#ContainerResource.metadata.fqn): #ContainerResource & {
		#nameConstraint: [
			if matchLabels["core.opmodel.dev/workload-type"] == "stateful" {#StatefulNameShape},
			_,
		][0]
	}
}
```

- The list index is load-bearing. `c.#NameType | *_` reads as "the type, defaulting to top" and means the opposite: a default arm wins over the concrete one.
- **The hazard (measured, cue v0.17.1, change `catalog-name-constraints`, 2026-08-26):** an unresolved `#nameConstraint` anywhere in a component's attachments defers every `strings.MaxRunes` / `MinRunes` validator in the whole conjunction while the regex bounds still fire. The natural spelling of the stateful constraint, the same conditional on `#ContainerResource` reading the entry's own key, stays unresolved whenever a workload blueprint answers the key instead of the entry, and then a 64-rune override on the StatefulSet and on the Expose Service beside it vetted clean while a dotted one was refused. A `!= _|_ &&` guard does not rescue it: the presence test is `false`, but `false && <unresolved>` does not short-circuit. Reading the component's derived `matchLabels` from the wrapper resolves on every path where a key is answered, and where nothing answers the component already fails its required key.
- Rule: a computed slot is read from a value that is concrete on every path the primitive can be attached through. Test the length bound, not only the dot, when measuring: the dot refusal lies.

## Lexical scope: re-declare what you reference

A struct literal unified with a definition does not see that definition's fields by name. Two sites bite:

- The `#Expose` component wrapper references `#names` to default the Service name (`spec: expose: name: *#names.dns.short | c.#ServiceNameType`). It must declare `#names: _` first, or vet fails with `reference "#names" not found`. Unification with `#Component`'s own slot makes it the same value.
- The `#Container` wrapper references `matchLabels` for the computed constraint and declares `matchLabels: _` first; the `#Namespaces` wrapper references `spec` for its name assertion and declares `spec: _`.

This is the same rule the catalog's `#transform` slots already follow.

## Fixtures that exercise a wrapper default

Transformer test data never passes through `#Module`, so core never injects `#instance`. A fixture that relies on the `#Expose` default must set `#instance: {name, namespace, uuid}` by hand and pin the result with a resolution guard, `"\(x.metadata.name)" & "expected"`: the interpolation collapses the default to a string, so a wrong default fails loudly, where a plain golden would unify vacuously against the type arm. A *missing* `#instance` is not caught by `cue vet` (measured 2026-08-27, core alpha.6): the guard is merely incomplete, `cue vet -t fixtures ./...` (what `task vet` runs on the fixtures, no `-c`) exits 0, and the guard passes vacuously. `cue eval -c -t fixtures ./transformers -e <guard>` is the concreteness gate; a guard it reports incomplete is a fixture missing `#instance`. See `src/transformers/service_transformer_fixtures.cue`.

## Reading fields across builds

A transformer that reads a field whose posture changed within an `apiVersion` (optional → required, or a default moved from the schema to a wrapper) MUST keep a fallback for components compiled against earlier builds of that `apiVersion`, and MUST pin it with a `_test*Legacy*` fixture carrying the earlier shape (enhancement 0010: inside one API version a contract is additive-only, so a supplier at or above the build a module compiled against is unconditionally safe). The kernel hands `#transform` the module's own evaluated value, so a module pinned to an older build presents the older shape to the newest transformer; the schema's `!` protects new builds at vet time and nothing else.

- **Measured (2026-08-28, `opm-v2.0.0-alpha.6`/`alpha.7`):** `#ExposeSchema.name` went `name?: string` → `name!: c.#ServiceNameType` with the default moved to the `#Expose` wrapper, and the Service transformer's read became bare `_expose.name`. Every module pinned to `alpha.2 … alpha.5` then lost its Services on an alpha.6+ platform: `output.metadata.name: cannot reference optional field: name`. The same bare read sat in the StatefulSet `serviceName` (alpha.5 had an inner guard; alpha.6 removed it) and the four route transformers' `backendRefs` (a read alpha.6 introduced). The fix is one list-index fallback in `#ServiceName` (`src/transformers/name_helpers.cue`: `expose.name` when set or defaulted, else `#names.dns.short`, the wrapper's own default) that all six readers go through; new-build components render byte-identically.
- **Legacy-shape fixtures are hand-built structs handed to `#transform` directly; they never embed the current trait.** Embedding `tr.#Expose` gives `name!` and cannot express "optional and unset". Write the field as the older build published it (`name?: string`, nothing set), set `#names` as core would derive it, and carry every default the older schema supplied (`protocol: "TCP"`), so the transformer sees exactly what the kernel would hand it. Pin the result with a resolution guard.
- **`cue vet` does not catch the regression.** A reference to an unset optional field is *incomplete*, not an error, under `cue vet` without `-c`: `task vet` runs both `cue vet ./...` (the shipped view, no fixtures loaded) and `cue vet -t fixtures ./...` (the fixtures), and the legacy guard exits 0 vacuously on the broken transformer under either. `cue eval -c -t fixtures ./transformers -e _testServiceLegacyExposeResolves` is the gate that refuses it; run it when touching a transformer's name read.

## Transformers read names, never derive them

A transformer reads the primary object's name from `#component.#names.resourceName` (enhancement 0019: transformers read `#component.#names` for the primary object and never derive its name). It never re-interpolates `<instance>-<component>` from `#context`: that formula is a second authority for the same string, and it silently ignores `metadata.resourceName`. Core computes `resourceName` once (the default is that formula, so default-named output is byte-identical) and the transformer renders what it is given. Three carve-out classes are exempt, and each site carries an inline `// exact — <contract>` comment naming what it honours:

1. **Exact-name kinds**: the name is a contract with something outside the module and renders verbatim from the authored spec. In this catalog: `namespaces` (externally referenced), `crd` (`<plural>.<group>`), the validating and mutating webhook configurations (patched by name at runtime), `admission_policy` (policy and binding), `role` (every RBAC object, `_role.name`) and the ServiceAccount (`#ToK8sServiceAccount`, referenced by workloads and RoleBindings), and `objects` (every entry renders its own `metadata.name`, so references between raw objects hold; two instances of one module in one namespace collide unless the author puts the instance name into each name).
2. **Secondary and multi-object names**: `configmap` and `secret` emit content-hashed per-item names through the one helper, `#ImmutableName` (`src/resources/v1beta1/configmap.cue`), which names ConfigMap and hand-authored Secret objects alike; `pvc` emits one prefixed name per persistent volume. These are derived because each renders several objects from one component, and stay derived.
3. **Cross-object references** follow the referenced object's naming rule, never the referencing transformer's own name: the route transformers' `backendRefs[].name` and the StatefulSet `serviceName` name the Service, whose one authoritative name field is `expose.name` (enhancement 0019). They read it through `#ServiceName` (`src/transformers/name_helpers.cue`), the same seam the Service transformer renders through, never through their own `expose.name` read: one seam is what keeps the reference byte-identical to the rendered Service, including the fallback for a component compiled against a build whose `expose.name` was optional (see "Reading fields across builds"). The four route transformers therefore require `#ExposeTrait`: a route without a Service has nothing to reference and is refused at match time rather than rendered with a dangling backendRef.

**No transformer copies `resourceName` into a label value** (enhancement 0019). `app.kubernetes.io/name` and the selector labels carry the component name (`#NameType`, at most 63 runes); `resourceName` may be up to 253 runes and would be refused by the API server as a label value. Both rules are enforced in review, not by the evaluator: CUE cannot forbid a string interpolation.

Fixtures for a transformer in the sweep set `#instance` on the component stub and pin the rendered name by interpolation (`"\(x.metadata.name)" & "expected"`, checked with `cue eval -c -t fixtures`); a cross-reference guard pins the referencing field against the referenced transformer's output for the same stub (see `src/transformers/http_route_transformer_fixtures.cue`).

## Length limits of rendered names

A `#nameConstraint` that fails says neither the name nor the limit of the rendered object. A limit that belongs to one Kubernetes kind is refused by its transformer through `#FitName` (`src/transformers/name_helpers.cue`, which holds the source of each limit). Refuse only a length that a cluster refuses. The message stands without quotes, because the CLI hides a quoted word.

A refusal for a container name stands in `#PodSecurityFields`, on the pod: an `error()` in the converted container panics CUE v0.17.1.
