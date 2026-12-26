package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
)

/////////////////////////////////////////////////////////////////
//// ServiceAccount Resource
/////////////////////////////////////////////////////////////////

// A ServiceAccount rendered on its own, apart from any workload.
#ServiceAccountResource: c.#Resource & {
	metadata: {
		modulePath:     "\(id.kindPrefix.resources)/v1beta2"
		name:           "service-account"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.resources)/service-account@v1beta2"
		description:    "A ServiceAccount rendered on its own, apart from any workload"
		labels: {
			"resource.opmodel.dev/category": "security"
		}
	}

	spec: serviceAccount: #ServiceAccountSchema
}

#ServiceAccount: c.#Component & {
	#resources: (#ServiceAccountResource.metadata.fqn): #ServiceAccountResource
}

/////////////////////////////////////////////////////////////////
//// Identity Schemas
//// Both #ServiceAccountSchema and #WorkloadIdentitySchema live here.
//// #WorkloadIdentitySchema is read by traits/workload_identity.cue
//// (the trait spec) and by #RoleSubjectSchema in role.cue.
/////////////////////////////////////////////////////////////////

#ServiceAccountSchema: {
	name!:           string
	automountToken?: bool
}

// Workload identity — used by #WorkloadIdentityTrait and as a #RoleSubjectSchema variant.
#WorkloadIdentitySchema: {
	name!: string
	// false keeps the account token out of the pods. true, like unset, leaves
	// it to the account: one that forbids the token wins.
	automountToken?: bool
}
