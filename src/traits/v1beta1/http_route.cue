package v1beta1

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
)

// Gateway API HTTP routing rules for a workload. Renders an HTTPRoute when the
// component also attaches the expose trait.
#HttpRouteTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta1"
		name:           "http-route"
		apiVersion:     "v1beta1"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/http-route@v1beta1"
		description:    "Gateway API HTTP routing rules for a workload"
		labels: {
			"trait.opmodel.dev/category": "network"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: httpRoute: #HttpRouteSchema
}

#HttpRoute: c.#Component & {
	#traits: (#HttpRouteTrait.metadata.fqn): #HttpRouteTrait
}

/////////////////////////////////////////////////////////////////
//// HTTP Route Schemas
//// Shared route mixins (#RouteRuleBase, #RouteAttachmentSchema,
//// #RouteHeaderMatch) live in _route_common.cue.
/////////////////////////////////////////////////////////////////

#HttpRouteMatchSchema: {
	path?: {
		type:   "PathPrefix" | "Exact" | "RegularExpression"
		value!: string
	}
	headers?: [...#RouteHeaderMatch]
	method?: "GET" | "POST" | "PUT" | "DELETE" | "PATCH" | "HEAD" | "OPTIONS"
}

#HttpRouteRuleSchema: {
	#RouteRuleBase
	matches?: [...#HttpRouteMatchSchema]
	// Gateway API durations, such as "10s" or "500ms".
	timeouts?: {
		request?:        string
		backendRequest?: string
	}
}

#HttpRouteSchema: {
	#RouteAttachmentSchema
	hostnames?: [...string]
	rules: [#HttpRouteRuleSchema, ...#HttpRouteRuleSchema]
}
