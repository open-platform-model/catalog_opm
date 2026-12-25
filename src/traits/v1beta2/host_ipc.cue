package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// Shares the node's IPC namespace with the workload's pods (hostIPC). Required
// for workloads that use shared memory or IPC mechanisms with host processes.
#HostIPCTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta2"
		name:           "host-ipc"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/host-ipc@v1beta2"
		description:    "Shares the node's IPC namespace with the workload's pods (hostIPC)"
		labels: {
			"trait.opmodel.dev/category": "security"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: hostIpc: bool
}

#HostIPC: c.#Component & {
	#traits: (#HostIPCTrait.metadata.fqn): #HostIPCTrait
}
