package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// Shares the node's network namespace with the workload's pods (hostNetwork).
// Required for workloads that must bind to host interfaces directly (e.g.
// MetalLB speaker for ARP/NDP).
#HostNetworkTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta2"
		name:           "host-network"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/host-network@v1beta2"
		description:    "Shares the node's network namespace with the workload's pods (hostNetwork)"
		labels: {
			"trait.opmodel.dev/category": "network"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: hostNetwork: bool
}

#HostNetwork: c.#Component & {
	#traits: (#HostNetworkTrait.metadata.fqn): #HostNetworkTrait
}
