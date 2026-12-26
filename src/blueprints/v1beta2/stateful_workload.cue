package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

#StatefulWorkloadSchema: {
	container: res.#ContainerSchema
	volumes?: [volumeName=string]: res.#VolumeSchema & {name: string | *volumeName}
	scaling?:        tr.#ScalingSchema
	restartPolicy?:  tr.#RestartPolicySchema
	updateStrategy?: tr.#UpdateStrategySchema
	sidecarContainers?: [...tr.#SidecarContainersSchema]
	initContainers?: [...tr.#InitContainersSchema]
}

// A workload whose pods keep a stable identity (StatefulSet). Each copy gets
// its own storage: one claim of its own for each ReadWriteOnce volume. A claim
// for many (ReadWriteMany, ReadOnlyMany) is one that all copies share.
#StatefulWorkloadBlueprint: c.#Blueprint & {
	metadata: {
		modulePath:     "\(id.kindPrefix.blueprints)/v1beta2"
		name:           "stateful-workload"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.blueprints)/stateful-workload@v1beta2"
		description:    "A workload whose pods keep a stable identity (StatefulSet)"
	}

	// Answers the container resource's required matching key (enhancement 0010):
	// attaching this blueprint is what completes a component's matching
	// identity. Matching reads matchLabels; metadata.labels on the wrapper
	// below stays as a transitional duplicate until the kernel's matcher
	// flips its read (enhancement 0010, library matching).
	matchLabels: "core.opmodel.dev/workload-type": "stateful"

	// The StatefulSet name is a DNS label (pod DNS <sts>-<n>.<svc>...): no
	// dots (enhancement 0019). The StatefulSet transformer refuses the length. Kept beside the container resource's
	// conditional (enhancement 0019) and load-bearing, not redundant: on this path the
	// workload-type key is answered HERE, never on the container entry, so
	// the container's conditional cannot fire (measured, cue v0.17.1; see
	// docs/name-constraints.md).
	#nameConstraint: res.#StatefulNameShape

	composedResources: [
		res.#ContainerResource,
		res.#VolumesResource,
	]

	composedTraits: [
		tr.#ScalingTrait,
		tr.#RestartPolicyTrait,
		tr.#UpdateStrategyTrait,
		tr.#SidecarContainersTrait,
		tr.#InitContainersTrait,
	]

	spec: statefulWorkload: #StatefulWorkloadSchema
}

#StatefulWorkload: c.#Component & {
	metadata: labels: {
		"core.opmodel.dev/workload-type": "stateful"
	}

	#blueprints: (#StatefulWorkloadBlueprint.metadata.fqn): #StatefulWorkloadBlueprint

	res.#Container
	res.#Volumes
	tr.#Scaling
	tr.#RestartPolicy
	tr.#UpdateStrategy
	tr.#SidecarContainers
	tr.#InitContainers

	// Override spec to propagate values from statefulWorkload.
	//
	// Guards hoisted at component level — do not move back inside the spec
	// block (CUE v0.17.0 closedness regression; see
	// docs/cue-guard-closedness-workaround.md in the catalog_opm repo).
	spec: {
		statefulWorkload: #StatefulWorkloadSchema
		container:        spec.statefulWorkload.container

		// WHY: the defaults are load-bearing. The composed traits declare open
		// values, and the kernel refuses a component that holds one, so a
		// module that leaves a setting out would not render. They are the
		// defaults of Kubernetes.
		scaling: count: int | *1
		restartPolicy: string | *"Always"
		updateStrategy: type: string | *"RollingUpdate"
	}
	if spec.statefulWorkload.volumes != _|_ {
		spec: volumes: spec.statefulWorkload.volumes
	}
	if spec.statefulWorkload.scaling != _|_ {
		spec: scaling: spec.statefulWorkload.scaling
	}
	if spec.statefulWorkload.restartPolicy != _|_ {
		spec: restartPolicy: spec.statefulWorkload.restartPolicy
	}
	if spec.statefulWorkload.updateStrategy != _|_ {
		spec: updateStrategy: spec.statefulWorkload.updateStrategy
	}
	if spec.statefulWorkload.sidecarContainers != _|_ {
		spec: sidecarContainers: spec.statefulWorkload.sidecarContainers
	}
	if spec.statefulWorkload.initContainers != _|_ {
		spec: initContainers: spec.statefulWorkload.initContainers
	}
}
