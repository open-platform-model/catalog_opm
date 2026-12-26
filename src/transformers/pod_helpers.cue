package transformers

import (
	"list"
	"strings"
)

/////////////////////////////////////////////////////////////////
//// Pod template helpers
////
//// Shared by every workload transformer (Deployment, StatefulSet, DaemonSet,
//// Job, CronJob) so the pod-template metadata and scheduling rules are built
//// in exactly one place.
/////////////////////////////////////////////////////////////////

// Pod-level security context from #SecurityContextTrait. The other fields of
// the trait exist on containers only, and #ToK8sContainer renders them.
#PodSecurityFields: {
	#comp!: _
	#containers!: [...]

	// WHY: refused here, on the pod, and not where a container is converted:
	// an error() in the main container, which reaches the pod through a hidden
	// field and list.Concat, panics CUE v0.17.1 and the CLI with it.
	_refused: [
		for c in #containers if c.securityContext != _|_
		for k, _ in c.securityContext if k == "fsGroup" || k == "supplementalGroups" {"\(c.name).\(k)"},
	]

	// A container name is a DNS label. It is refused here for the same reason.
	_long: [for c in #containers if len(c.name) > 63 {(#FitName & {#what: "container", #name: c.name, #limit: 63, #hint: "Use a shorter container name."}).message}]

	// A mount of a volume that the component does not have: every cluster
	// refuses the pod. The refusal stands on the volumes of the pod.
	_volumes: [if #comp.spec.volumes != _|_ {#comp.spec.volumes}, {}][0]
	_names: [for k, _ in _volumes {k}]
	_unknown: [
		for c in #containers if c.volumeMounts != _|_
		for mk, m in c.volumeMounts
		let r = (#ResolveMount & {#key: mk, #mount: m, #volumes: _volumes})
		if !r.found {
			[
				if r.twice {"container \(c.name) mounts the volume \(r.name), and more than one volume has that name. Give each volume its own name."},
				"container \(c.name) mounts the volume \(r.name), which the component does not have. Its volumes: \(strings.Join(list.Concat([list.SortStrings(_names), [if len(_names) == 0 {"none"}]]), ", ")).",
			][0]
		},
	]

	out: {
		if len(_unknown) > 0 {
			volumes: error(_unknown[0])
		}
		if len(_long) > 0 {
			hostname: error(_long[0])
		}
		if len(_refused) > 0 {
			securityContext: error("fsGroup and supplementalGroups are settings of the pod: move them from the container to the securityContext of the component")
		}
		if len(_refused) == 0 if #comp.spec.securityContext != _|_ {
			let _sc = #comp.spec.securityContext
			let _set = {
				for k in ["runAsNonRoot", "runAsUser", "runAsGroup", "fsGroup", "supplementalGroups", "seccompProfile"]
				if _sc[k] != _|_ {
					(k): _sc[k]
				}
			}
			if len(_set) > 0 {
				securityContext: _set
			}
		}
	}
}

// WHY: a component without an identity sets the deprecated serviceAccount field
// to the empty string. The API server copies serviceAccountName into that field,
// nobody owns the copy, and it brings a removed account back. The empty string
// clears it and starts no rollout on a workload that never had an identity; the
// name "default" would restart every such workload once.

// Pod-spec account fields from #WorkloadIdentityTrait.
#PodIdentityFields: {
	#comp!: _

	out: {
		if #comp.spec.workloadIdentity != _|_ {
			serviceAccountName: #comp.spec.workloadIdentity.name
			// Only false: true is the Kubernetes default, writing it would
			// restart the pods for nothing and overrule the account.
			if #comp.spec.workloadIdentity.automountToken != _|_ if !#comp.spec.workloadIdentity.automountToken {
				automountServiceAccountToken: false
			}
		}
		if #comp.spec.workloadIdentity == _|_ {
			serviceAccount: ""
		}
	}
}

// WHY: Usage:
//   template: metadata: (#PodTemplateMetadata & {
//       #comp:     #component
//       #labels:    #context.componentLabels
//   }).out
//
// The merge is plain unification, deliberately. If a podMetadata label
// collides with a context label, CUE fails at compile time — and that is the
// correct outcome, because #labels is ALSO the workload's
// `spec.selector.matchLabels`, which Kubernetes makes immutable. A "user wins"
// override would desync the pod labels from the selector and the workload
// would never become ready; failing loudly beats shipping that.

// Pod-template metadata: context labels merged with #PodMetadataTrait labels,
// plus pod-only annotations.
#PodTemplateMetadata: {
	#comp!: _
	#labels!: [string]: string

	out: {
		labels: {
			#labels
			if #comp.spec.podMetadata != _|_ if #comp.spec.podMetadata.labels != _|_ {
				#comp.spec.podMetadata.labels
			}
		}

		// Pod annotations come from the trait ONLY. #context.componentAnnotations
		// already lands on the workload object; copying it here too would put a
		// single authored annotation in two places.
		if #comp.spec.podMetadata != _|_ if #comp.spec.podMetadata.annotations != _|_ {
			annotations: #comp.spec.podMetadata.annotations
		}
	}
}

// WHY: Embed the result
// directly into the pod spec:
//
//   spec: {
//       (#PodSchedulingFields & {#comp: #component}).out
//       ...
//   }

// Pod-spec scheduling fields from #PodSchedulingTrait.
// Emits nothing when the trait is absent, so embedding is always safe.
#PodSchedulingFields: {
	#comp!: _

	out: {
		if #comp.spec.podScheduling != _|_ {
			let _sched = #comp.spec.podScheduling
			if _sched.nodeSelector != _|_ {nodeSelector: _sched.nodeSelector}
			if _sched.tolerations != _|_ {tolerations: _sched.tolerations}
			if _sched.priorityClassName != _|_ {priorityClassName: _sched.priorityClassName}
		}
	}
}
