package transformers

// WHY: two transformers must agree on this. The StatefulSet transformer turns
// each of these volumes into a claim template, so that every copy gets its own
// claim, and the claim transformer then renders no claim for it. A claim made
// for many (ReadWriteMany, ReadOnlyMany) is one claim that the copies share.

// #OwnDisks names the volumes of a stateful workload that each copy gets its
// own claim for, by their key in spec.volumes.
#OwnDisks: {
	#comp!: _

	// WHY the match label and no other sign: it is what the StatefulSet
	// transformer matches on, so no claim is left out without a template.
	_stateful: [
		if #comp.matchLabels != _|_
		if #comp.matchLabels["core.opmodel.dev/workload-type"] != _|_
		if #comp.matchLabels["core.opmodel.dev/workload-type"] == "stateful" {true},
		false,
	][0]

	out: {
		if _stateful if #comp.spec.volumes != _|_ {
			for key, v in #comp.spec.volumes
			if v.persistentClaim != _|_
			if v.persistentClaim.accessMode == "ReadWriteOnce" {
				(key): v.persistentClaim
			}
		}
	}
}
