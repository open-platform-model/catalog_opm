package transformers

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	tr "opmodel.dev/catalogs/opm/traits/v1beta1"
)

// TcpRouteTransformer creates Gateway API TCPRoutes from components with TcpRoute and Expose traits.
// Untyped struct output — see #HttpRouteTransformer for rationale.
#TcpRouteTransformer: c.#ComponentTransformer & {
	metadata: {
		modulePath:     id.kindPrefix.transformers
		name:           "tcp-route-transformer"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.transformers)/tcp-route-transformer@\(id.Version)"
		description:    "Creates Gateway API TCPRoutes for components with TcpRoute and Expose traits"

		labels: {
			"core.opmodel.dev/trait-type":    "network"
			"core.opmodel.dev/resource-type": "tcp-route"
		}
	}

	requiredLabels: {}
	requiredResources: {}
	optionalResources: {}

	// #ExposeTrait is required: a route without a Service has nothing to point
	// at, so that shape is refused at match time instead of rendering a
	// dangling backendRef.
	requiredTraits: {
		(tr.#TcpRouteTrait.metadata.fqn): tr.#TcpRouteTrait
		(tr.#ExposeTrait.metadata.fqn):   tr.#ExposeTrait
	}
	optionalTraits: {}

	#transform: {
		#component: _
		#context:   c.#TransformerContext

		_tcpRoute: #component.spec.tcpRoute
		_name:     #component.#names.resourceName
		// The backing Service has one authoritative name field (enhancement 0019), read
		// through #ServiceName so the reference cannot drift from the Service
		// transformer's output, legacy (<= alpha.5) expose shape included.
		_backendName: (#ServiceName & {#comp: #component}).out

		_routeAnnotations: (#RouteAnnotations & {#route: _tcpRoute, #annotations: #context.componentAnnotations}).out

		_fields: #RouteFields & {
			#route: _tcpRoute
			#fields: ["gatewayRef", "tls", "rules"]
			#ruleFields: ["name", "backendPort"]
		}

		output: {
			apiVersion: "gateway.networking.k8s.io/v1"
			kind:       "TCPRoute"
			metadata: {
				name:      _name
				namespace: #context.#moduleInstanceMetadata.namespace
				labels:    #context.labels
				if len(_routeAnnotations) > 0 {
					annotations: _routeAnnotations
				}
			}
			if _fields.ok {
				spec: {
					if _tcpRoute.gatewayRef != _|_ {
						parentRefs: [{
							name: _tcpRoute.gatewayRef.name
							if _tcpRoute.gatewayRef.namespace != _|_ {
								namespace: _tcpRoute.gatewayRef.namespace
							}
						}]
					}

					rules: [for rule in _tcpRoute.rules {
						if rule.name != _|_ {
							name: rule.name & string
						}
						backendRefs: [{
							name: _backendName
							port: rule.backendPort
						}]
					}]
				}
			}
			if !_fields.ok {
				spec: error(_fields.message)
			}
		}
	}
}
