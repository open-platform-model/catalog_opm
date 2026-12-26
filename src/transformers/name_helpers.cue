package transformers

import (
	"strconv"
)

/////////////////////////////////////////////////////////////////
//// Service naming
/////////////////////////////////////////////////////////////////

// WHY: Usage: (#ServiceName & {#comp: #component}).out
//
// Six readers name the Service: the Service transformer itself, the
// StatefulSet's serviceName and the four route transformers' backendRefs.
// The last five are cross-object references (enhancement 0019; carve-out 3 in docs/name-constraints.md) and must
// be byte-identical to what the Service transformer emits, or a headless
// Service or backend is silently pointed at nothing. The fallback arm is what
// keeps a component compiled against a build <= alpha.5 (expose.name?:
// string, unset) rendering (enhancement 0010); alpha.6 dropped it from every reader.
//
// The list-index form is load-bearing. The obvious spelling,
// `#comp.spec.expose.name | *#comp.#names.dns.short`, reads as "the
// override, defaulting to the core name" and means the opposite: in CUE a
// default arm wins over a concrete one, so the override would be silently
// discarded. Same trap that put cert-manager's webhook Service on the wrong
// port (see service_transformer.cue). `#names` is only concrete once
// `#instance` is set, which #Module does at render and fixtures do by hand.

// #ServiceName resolves the name of the Service an Expose component renders:
// expose.name when the component set or defaulted it (every build >= alpha.6
// attaches through the #Expose wrapper), otherwise the component's own
// #names.dns.short, the value that wrapper defaults to.
// See docs/name-constraints.md.
#ServiceName: {
	#comp!: _

	out: [
		if #comp.spec.expose.name != _|_ {#comp.spec.expose.name},
		#comp.#names.dns.short,
	][0]
}

/////////////////////////////////////////////////////////////////
//// Length limits
/////////////////////////////////////////////////////////////////

// WHY: a cluster refuses these names only at apply time, or takes the object
// and then never starts a pod. The render stops instead. A limit stands here
// only where a cluster refuses the longer name:
//   CronJob 52: ValidateCronJobCreate refuses more (63 less the 11 characters
//     of the suffix of each Job).
//   Job 63: its name is the value of the job-name label of its pods.
//   container, volume 63: DNS labels in the pod validation.
//   StatefulSet 63: the API takes a DNS label only.
//   StatefulSet with pods 54: each pod gets the label controller-revision-hash
//     with the value <name>-<hash>, at most 63. The hash is a 32-bit number in
//     up to 10 digits, so 52 always fits. 53 fits when the hash has 9 digits or
//     fewer (about 23 of 100), 54 when it has 8 or fewer (about 2), 55 when it
//     has 7 or fewer (about 2 of 1000). The limit refuses only from 55.

// #FitName returns #name when it has at most #limit characters, and stops the
// render with the name, its length and the limit otherwise.
#FitName: {
	#what!:  string
	#name!:  string
	#limit!: int
	#hint!:  string

	// WHY: built here and handed to error() whole. The CLI replaces a value
	// that is interpolated inside an error() call with "(not shown)", and a
	// quoted word of the text too, so the name stands without quotes.
	message: string
	if len(#name) > #limit {
		message: "the \(#what) name \(#name) is \(strconv.FormatInt(len(#name), 10)) characters long, at most \(strconv.FormatInt(#limit, 10)) are allowed. \(#hint)"
	}

	out: string
	if len(#name) <= #limit {
		out: #name
	}
	if len(#name) > #limit {
		out: error(message)
	}
}

// The way out for a workload name. A claim is named after the instance and the
// component, so resourceName keeps the disks.
#LongNameHint: "Set metadata.resourceName on the component to a shorter name, or, before the first install, use a shorter instance or component name."

// WHY: a StatefulSet that runs and gets a new name starts beside the old one,
// because the tools apply before they prune, and both write to the same disk.

// The way out for a StatefulSet name.
#LongStatefulSetNameHint: "Before the first install, set metadata.resourceName on the component to a shorter name. If the application runs, do not only rename it: follow the steps under Shorten the name of a running StatefulSet on the page Upgrade the OPM catalog."
