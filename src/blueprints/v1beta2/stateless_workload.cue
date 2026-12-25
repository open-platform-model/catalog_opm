package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

#StatelessWorkloadSchema: {
	container:       res.#ContainerSchema
	scaling?:        tr.#ScalingSchema
	restartPolicy?:  tr.#RestartPolicySchema
	updateStrategy?: tr.#UpdateStrategySchema
	sidecarContainers?: [...tr.#SidecarContainersSchema]
	initContainers?: [...tr.#InitContainersSchema]
	securityContext?: res.#SecurityContextSchema
	hostPid?:         bool
	hostIpc?:         bool
}

// A workload of interchangeable pods with no stable identity (Deployment).
#StatelessWorkloadBlueprint: c.#Blueprint & {
	metadata: {
		modulePath:     "\(id.kindPrefix.blueprints)/v1beta2"
		name:           "stateless-workload"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.blueprints)/stateless-workload@v1beta2"
		description:    "A workload of interchangeable pods with no stable identity (Deployment)"
	}

	// Answers the container resource's required matching key (enhancement 0010):
	// attaching this blueprint is what completes a component's matching
	// identity. Matching reads matchLabels; metadata.labels on the wrapper
	// below stays as a transitional duplicate until the kernel's matcher
	// flips its read (enhancement 0010, library matching).
	matchLabels: "core.opmodel.dev/workload-type": "stateless"

	composedResources: [
		res.#ContainerResource,
	]

	composedTraits: [
		tr.#ScalingTrait,
		tr.#RestartPolicyTrait,
		tr.#UpdateStrategyTrait,
		tr.#SidecarContainersTrait,
		tr.#InitContainersTrait,
	]

	// WHY: the wrapper below also embeds the security-context, host-pid and
	// host-ipc traits. They are not in composedTraits, because the list is part
	// of the published v1beta2 contract and may not change: the publish gate
	// refuses a longer one. Matching reads the traits of the component.

	spec: statelessWorkload: #StatelessWorkloadSchema
}

#StatelessWorkload: c.#Component & {
	metadata: labels: {
		"core.opmodel.dev/workload-type": "stateless"
	}

	#blueprints: (#StatelessWorkloadBlueprint.metadata.fqn): #StatelessWorkloadBlueprint

	res.#Container
	tr.#Scaling
	tr.#RestartPolicy
	tr.#UpdateStrategy
	tr.#SidecarContainers

	tr.#InitContainers
	tr.#SecurityContext
	tr.#HostPID

	tr.#HostIPC

	// WHY: The `if … != _|_` guards MUST stay hoisted at component level (outside
	// the spec block): a guard whose condition references a nested non-scalar
	// field from *inside* the spec struct trips a CUE evaluator closedness
	// regression (v0.17.0-alpha.2 through v0.17.0) that rejects the guarded
	// field as "field not allowed". Hoisting is semantics-preserving.

	// Override spec to propagate values from statelessWorkload.
	// See docs/cue-guard-closedness-workaround.md in the catalog_opm repo.
	spec: {
		statelessWorkload: #StatelessWorkloadSchema
		container:         spec.statelessWorkload.container

		// WHY: the defaults are load-bearing. The composed traits declare open
		// values, and the kernel refuses a component that holds one, so a
		// module that leaves a setting out would not render. They are the
		// defaults of Kubernetes.
		scaling: count: int | *1
		restartPolicy: string | *"Always"
		updateStrategy: type: string | *"RollingUpdate"
		hostPid: bool | *false
		hostIpc: bool | *false
	}
	if spec.statelessWorkload.scaling != _|_ {
		spec: scaling: spec.statelessWorkload.scaling
	}
	if spec.statelessWorkload.restartPolicy != _|_ {
		spec: restartPolicy: spec.statelessWorkload.restartPolicy
	}
	if spec.statelessWorkload.updateStrategy != _|_ {
		spec: updateStrategy: spec.statelessWorkload.updateStrategy
	}
	if spec.statelessWorkload.sidecarContainers != _|_ {
		spec: sidecarContainers: spec.statelessWorkload.sidecarContainers
	}
	if spec.statelessWorkload.initContainers != _|_ {
		spec: initContainers: spec.statelessWorkload.initContainers
	}
	if spec.statelessWorkload.securityContext != _|_ {
		spec: securityContext: spec.statelessWorkload.securityContext
	}
	if spec.statelessWorkload.hostPid != _|_ {
		spec: hostPid: spec.statelessWorkload.hostPid
	}
	if spec.statelessWorkload.hostIpc != _|_ {
		spec: hostIpc: spec.statelessWorkload.hostIpc
	}
}
