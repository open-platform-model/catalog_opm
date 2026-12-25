package transformers

import (
	"list"
	"strings"
)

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

// WHY: the four route schemas are open, and a published v1beta1 contract may
// not be closed (the compat gate of a publish refuses it). So the transformer
// refuses what it does not render, and a misspelt field cannot widen a route:
// without this, `hostname` for `hostnames` answered for every host.

// #RouteFields finds the fields of a route trait that no output carries.
#RouteFields: {
	#route!: _

	// The fields of the route itself, and of one rule.
	#fields!: [...string]
	#ruleFields!: [...string]

	_unknown: [
		for k, _ in #route if !list.Contains(#fields, k) {k},
		if #route.rules != _|_
		for rule in #route.rules
		for k, _ in rule if !list.Contains(#ruleFields, k) {"rules." + k},
		if #route.rules != _|_
		for rule in #route.rules if rule.timeouts != _|_
		for k, _ in rule.timeouts if !list.Contains(["request", "backendRequest"], k) {"rules.timeouts." + k},
	]

	ok: len(_unknown) == 0
	// Concatenated, not interpolated: the CLI hides a value that is
	// interpolated inside an error() call.
	message: string
	if !ok {
		message: "this route has no field " + strings.Join(_unknown, ", ") + " (it takes " + strings.Join(#fields, ", ") + "; a rule takes " + strings.Join(#ruleFields, ", ") + ")"
	}
}
