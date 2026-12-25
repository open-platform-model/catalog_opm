package v1beta2

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// Gateway API TLS routing rules for a workload. Renders a TLSRoute at v1 when
// the component also attaches the expose trait, so the cluster needs Gateway
// API 1.5 or newer. Set at least one entry in hostnames: v1 requires it.
#TlsRouteTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta2"
		name:           "tls-route"
		apiVersion:     "v1beta2"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/tls-route@v1beta2"
		description:    "Gateway API TLS routing rules for a workload"
		labels: {
			"trait.opmodel.dev/category": "network"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: tlsRoute: #TlsRouteSchema
}

#TlsRoute: c.#Component & {
	#traits: (#TlsRouteTrait.metadata.fqn): #TlsRouteTrait
}

// No L7 match fields for TLS.
#TlsRouteRuleSchema: #RouteRuleBase

#TlsRouteSchema: #RouteAttachmentSchema & {
	hostnames?: [...string]
	rules: [#TlsRouteRuleSchema, ...#TlsRouteRuleSchema]
}
