package v1beta1

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
)

// The ServiceAccount a workload's pods run as. The trait creates none: the
// account must exist already, or a component must render it with the
// service-account resource. automountToken: false keeps the token out of the
// pods; true is not rendered, so an account that forbids the token wins.
#WorkloadIdentityTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta1"
		name:           "workload-identity"
		apiVersion:     "v1beta1"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/workload-identity@v1beta1"
		description:    "The ServiceAccount a workload's pods run as"
		labels: {
			"trait.opmodel.dev/category": "security"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	// Schema shape lives in resources/service_account.cue alongside #ServiceAccountSchema
	// because #RoleSubjectSchema (resources package) also references it.
	spec: workloadIdentity: res.#WorkloadIdentitySchema
}

#WorkloadIdentity: c.#Component & {
	#traits: (#WorkloadIdentityTrait.metadata.fqn): #WorkloadIdentityTrait
}
