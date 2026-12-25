package transformers

import (
	"list"
	"strconv"
	"strings"
)

// WHY: a StatefulSet of this catalog mounts one claim in every pod. A claim
// made for one writer (ReadWriteOnce) is then written by each copy, on one
// node without a word from Kubernetes, and two databases in one folder destroy
// each other's data. The refusal protects the data; catalog 5 gives each copy
// its own claim.

// #SharedDisk finds the ReadWriteOnce claims that several copies of a stateful
// workload would mount, and words the refusal.
#SharedDisk: {
	#comp!: _

	// #name is the component, for the text.
	#name!: string

	// The most copies that can run: the autoscaler owns the count when set.
	copies: int
	copies: [
		if #comp.spec.scaling != _|_ if #comp.spec.scaling.auto != _|_ {#comp.spec.scaling.auto.max},
		if #comp.spec.scaling != _|_ if #comp.spec.scaling.auto == _|_ {#comp.spec.scaling.count},
		1,
	][0]

	_containers: list.Concat([
		[#comp.spec.container],
		[if #comp.spec.sidecarContainers != _|_ for c in #comp.spec.sidecarContainers {c}],
		[if #comp.spec.initContainers != _|_ for c in #comp.spec.initContainers {c}],
	])
	_mounted: {
		for c in _containers if c.volumeMounts != _|_
		for _, m in c.volumeMounts {(m.name): true}
	}

	// The volumes at risk, by their key in spec.volumes.
	volumes: [
		if copies > 1 if #comp.spec.volumes != _|_
		for key, v in #comp.spec.volumes
		if v.persistentClaim != _|_
		if v.persistentClaim.accessMode != "ReadWriteMany" && v.persistentClaim.accessMode != "ReadOnlyMany"
		if _mounted[key] != _|_ || _mounted[v.name] != _|_ {key},
	]

	// WHY: built here and handed to error() whole. The CLI replaces a value
	// that is interpolated inside an error() call with "(not shown)".
	message: string
	if len(volumes) > 0 {
		message: "component \(#name): \(strconv.FormatInt(copies, 10)) copies would write to one ReadWriteOnce disk, volume \(strings.Join(volumes, ", ")). Every copy mounts the same claim and can destroy its data. Run one copy (scaling.count: 1, or auto.max: 1), or move to catalog 5, which gives each copy its own disk."
	}
}
