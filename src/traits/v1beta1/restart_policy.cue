package v1beta1

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
)

// The restart policy of a workload's pods: Always, OnFailure or Never. The
// render refuses what Kubernetes refuses: a stateless, stateful or daemon
// workload takes only Always, a task or scheduled task never takes it.
#RestartPolicyTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta1"
		name:           "restart-policy"
		apiVersion:     "v1beta1"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/restart-policy@v1beta1"
		description:    "The restart policy of a workload's pods: Always, OnFailure or Never"
		labels: {
			"trait.opmodel.dev/category": "workload"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: restartPolicy: #RestartPolicySchema
}

#RestartPolicy: c.#Component & {
	#traits: (#RestartPolicyTrait.metadata.fqn): #RestartPolicyTrait
}

#RestartPolicySchema: "Always" | "OnFailure" | "Never"
