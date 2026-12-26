package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// How a workload replaces its pods on update: RollingUpdate, Recreate or
// OnDelete. The render refuses what Kubernetes refuses for the workload type:
// OnDelete and partition when stateless, Recreate and maxSurge when stateful,
// Recreate and partition for a daemon.
#UpdateStrategyTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta2"
		name:           "update-strategy"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/update-strategy@v1beta2"
		description:    "How a workload replaces its pods on update: RollingUpdate, Recreate or OnDelete"
		labels: {
			"trait.opmodel.dev/category": "workload"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: updateStrategy: #UpdateStrategySchema
}

#UpdateStrategy: c.#Component & {
	#traits: (#UpdateStrategyTrait.metadata.fqn): #UpdateStrategyTrait
}

#UpdateStrategySchema: {
	type: "RollingUpdate" | "Recreate" | "OnDelete"
	if type == "RollingUpdate" {
		rollingUpdate?: {
			maxUnavailable?: uint | string
			maxSurge?:       uint | string
			partition?:      uint
		}
	}
}
