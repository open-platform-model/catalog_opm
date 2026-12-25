package transformers

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

// GrpcRouteTransformer creates Gateway API GRPCRoutes from components with GrpcRoute and Expose traits.
// Untyped struct output — see #HttpRouteTransformer for rationale.
#GrpcRouteTransformer: c.#ComponentTransformer & {
	metadata: {
		modulePath:     id.kindPrefix.transformers
		name:           "grpc-route-transformer"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.transformers)/grpc-route-transformer@\(id.Version)"
		description:    "Creates Gateway API GRPCRoutes for components with GrpcRoute and Expose traits"

		labels: {
			"core.opmodel.dev/trait-type":    "network"
			"core.opmodel.dev/resource-type": "grpc-route"
		}
	}

	requiredLabels: {}
	requiredResources: {}
	optionalResources: {}

	// #ExposeTrait is required: a route without a Service has nothing to point
	// at, so that shape is refused at match time instead of rendering a
	// dangling backendRef.
	requiredTraits: {
		(tr.#GrpcRouteTrait.metadata.fqn): tr.#GrpcRouteTrait
		(tr.#ExposeTrait.metadata.fqn):    tr.#ExposeTrait
	}
	optionalTraits: {}

	#transform: {
		#component: _
		#context:   c.#TransformerContext

		_grpcRoute: #component.spec.grpcRoute
		_name:      #component.#names.resourceName
		// The backing Service has one authoritative name field (enhancement 0019), read
		// through #ServiceName so the reference cannot drift from the Service
		// transformer's output, legacy (<= alpha.5) expose shape included.
		_backendName: (#ServiceName & {#comp: #component}).out

		_routeAnnotations: (#RouteAnnotations & {#route: _grpcRoute, #annotations: #context.componentAnnotations}).out

		_fields: #RouteFields & {
			#route: _grpcRoute
			#fields: ["gatewayRef", "tls", "hostnames", "rules"]
			#ruleFields: ["name", "backendPort", "matches"]
		}

		output: {
			apiVersion: "gateway.networking.k8s.io/v1"
			kind:       "GRPCRoute"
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
					if _grpcRoute.gatewayRef != _|_ {
						parentRefs: [{
							name: _grpcRoute.gatewayRef.name
							if _grpcRoute.gatewayRef.namespace != _|_ {
								namespace: _grpcRoute.gatewayRef.namespace
							}
						}]
					}

					if _grpcRoute.hostnames != _|_ {
						hostnames: _grpcRoute.hostnames
					}

					rules: [for rule in _grpcRoute.rules {
						if rule.name != _|_ {
							name: rule.name & string
						}
						backendRefs: [{
							name: _backendName
							port: rule.backendPort
						}]
						if rule.matches != _|_ {
							matches: [for m in rule.matches {
								if m.service != _|_ || m.method != _|_ {
									method: {
										if m.service != _|_ {
											service: m.service
										}
										if m.method != _|_ {
											method: m.method
										}
									}
								}
								if m.headers != _|_ {
									headers: [for h in m.headers {
										name:  h.name
										value: h.value
									}]
								}
							}]
						}
					}]
				}
			}
			if !_fields.ok {
				spec: error(_fields.message)
			}
		}
	}
}
