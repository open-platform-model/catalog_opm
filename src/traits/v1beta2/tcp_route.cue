package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// Gateway API TCP routing rules for a workload. Renders a TCPRoute at v1 when
// the component also attaches the expose trait, so the cluster needs Gateway
// API 1.6 or newer.
#TcpRouteTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta2"
		name:           "tcp-route"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/tcp-route@v1beta2"
		description:    "Gateway API TCP routing rules for a workload"
		labels: {
			"trait.opmodel.dev/category": "network"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: tcpRoute: #TcpRouteSchema
}

#TcpRoute: c.#Component & {
	#traits: (#TcpRouteTrait.metadata.fqn): #TcpRouteTrait
}

// No L7 match fields for TCP.
#TcpRouteRuleSchema: #RouteRuleBase

#TcpRouteSchema: #RouteAttachmentSchema & {
	rules: [#TcpRouteRuleSchema, ...#TcpRouteRuleSchema]
}
