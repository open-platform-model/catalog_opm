package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

#TaskWorkloadSchema: {
	container:      res.#ContainerSchema
	jobConfig?:     tr.#JobConfigSchema
	restartPolicy?: tr.#RestartPolicySchema
	sidecarContainers?: [...tr.#SidecarContainersSchema]
	initContainers?: [...tr.#InitContainersSchema]
}

// A task that runs to completion once (Job).
#TaskWorkloadBlueprint: c.#Blueprint & {
	metadata: {
		modulePath:     "\(id.kindPrefix.blueprints)/v1beta2"
		name:           "task-workload"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.blueprints)/task-workload@v1beta2"
		description:    "A task that runs to completion once (Job)"
	}

	// Answers the container resource's required matching key (enhancement 0010):
	// attaching this blueprint is what completes a component's matching
	// identity. Matching reads matchLabels; metadata.labels on the wrapper
	// below stays as a transitional duplicate until the kernel's matcher
	// flips its read (enhancement 0010, library matching).
	matchLabels: "core.opmodel.dev/workload-type": "task"

	composedResources: [
		res.#ContainerResource,
	]

	composedTraits: [
		tr.#JobConfigTrait,
		tr.#RestartPolicyTrait,
		tr.#SidecarContainersTrait,
		tr.#InitContainersTrait,
	]

	spec: taskWorkload: #TaskWorkloadSchema
}

#TaskWorkload: c.#Component & {
	metadata: labels: {
		"core.opmodel.dev/workload-type": "task"
	}

	#blueprints: (#TaskWorkloadBlueprint.metadata.fqn): #TaskWorkloadBlueprint

	res.#Container
	tr.#JobConfig
	tr.#RestartPolicy
	tr.#SidecarContainers
	tr.#InitContainers

	// Override spec to propagate values from taskWorkload.
	//
	// Guards hoisted at component level — do not move back inside the spec
	// block (CUE v0.17.0 closedness regression; see
	// docs/cue-guard-closedness-workaround.md in the catalog_opm repo).
	spec: {
		taskWorkload: #TaskWorkloadSchema
		container:    spec.taskWorkload.container

		// WHY: the defaults are load-bearing. The composed traits declare open
		// values, and the kernel refuses a component that holds one, so a
		// module that leaves a setting out would not render. Kubernetes
		// has no default that a Job accepts; this is the one of the transformer.
		restartPolicy: string | *"OnFailure"
	}
	if spec.taskWorkload.jobConfig != _|_ {
		spec: jobConfig: spec.taskWorkload.jobConfig
	}
	if spec.taskWorkload.restartPolicy != _|_ {
		spec: restartPolicy: spec.taskWorkload.restartPolicy
	}
	if spec.taskWorkload.sidecarContainers != _|_ {
		spec: sidecarContainers: spec.taskWorkload.sidecarContainers
	}
	if spec.taskWorkload.initContainers != _|_ {
		spec: initContainers: spec.taskWorkload.initContainers
	}
}
