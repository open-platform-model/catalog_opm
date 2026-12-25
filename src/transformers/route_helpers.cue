package transformers

// WHY: built by comprehension over both maps. Embedding the two structs made the
// TLS annotations refer to themselves, and a route with tls did not render.

// The annotations of a route: the component's own, then the TLS hints of the
// trait. Gateway API routes have no tls field (TLS lives on the listener), so
// the hints are annotations that downstream controllers can read.
#RouteAnnotations: {
	#route!: _
	#annotations!: {...}

	out: {
		for k, v in #annotations {
			(k): v
		}
		if #route.tls != _|_ {
			if #route.tls.mode != _|_ {
				"route.opmodel.dev/tls-mode": #route.tls.mode
			}
			if #route.tls.certificateRef != _|_ {
				let _ref = #route.tls.certificateRef
				"route.opmodel.dev/tls-certificate-ref": [
					if _ref.namespace != _|_ {"\(_ref.namespace)/\(_ref.name)"},
					_ref.name,
				][0]
			}
		}
	}
}
