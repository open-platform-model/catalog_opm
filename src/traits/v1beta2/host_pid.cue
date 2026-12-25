package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// Shares the node's PID namespace with the workload's pods (hostPID). Required
// for workloads that must observe or signal host processes.
#HostPIDTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta2"
		name:           "host-pid"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/host-pid@v1beta2"
		description:    "Shares the node's PID namespace with the workload's pods (hostPID)"
		labels: {
			"trait.opmodel.dev/category": "security"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: hostPid: bool
}

#HostPID: c.#Component & {
	#traits: (#HostPIDTrait.metadata.fqn): #HostPIDTrait
}
