@if(fixtures)

package transformers

import (
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
	tr "opmodel.dev/catalogs/opm/traits/v1beta1"
)

// Which claims #SharedDisk refuses. A refusal stops the render, so it cannot
// be a fixture of the transformer; these hold its decision.

_testDiskBase: {
	res.#Container
	res.#Volumes

	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}

	metadata: {
		name: "db"
		labels: "core.opmodel.dev/workload-type": "stateful"
	}

	spec: {
		container: {
			name: "db"
			image: {repository: "postgres", tag: "17", digest: ""}
			volumeMounts: data: {name: "data", readOnly: false, mountPath: "/data", emptyDir: {}}
		}
		volumes: data: {
			name:     "data"
			readOnly: false
			persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce" | "ReadWriteMany" | "ReadOnlyMany", storageClass: "standard"}
		}
	}
}

_testDisk: {
	two: (#SharedDisk & {#name: "db", #comp: {
		_testDiskBase
		tr.#Scaling
		spec: scaling: count: 2
		spec: volumes: data: persistentClaim: accessMode: "ReadWriteOnce"
	}})
	auto: (#SharedDisk & {#name: "db", #comp: {
		_testDiskBase
		tr.#Scaling
		spec: scaling: {count: 1, auto: {min: 1, max: 3, metrics: [{type: "cpu", target: averageUtilization: 80}]}}
		spec: volumes: data: persistentClaim: accessMode: "ReadWriteOnce"
	}})
	one: (#SharedDisk & {#name: "db", #comp: {
		_testDiskBase
		tr.#Scaling
		spec: scaling: count: 1
		spec: volumes: data: persistentClaim: accessMode: "ReadWriteOnce"
	}})
	unscaled: (#SharedDisk & {#name: "db", #comp: {
		_testDiskBase
		spec: volumes: data: persistentClaim: accessMode: "ReadWriteOnce"
	}})
	many: (#SharedDisk & {#name: "db", #comp: {
		_testDiskBase
		tr.#Scaling
		spec: scaling: count: 2
		spec: volumes: data: persistentClaim: accessMode: "ReadWriteMany"
	}})
	readers: (#SharedDisk & {#name: "db", #comp: {
		_testDiskBase
		tr.#Scaling
		spec: scaling: count: 2
		spec: volumes: data: persistentClaim: accessMode: "ReadOnlyMany"
	}})
}

_testDiskDecisions: [
	for k, d in _testDisk {"\(k) \(d.copies) \(len(d.volumes))"},
] & ["two 2 1", "auto 3 1", "one 1 0", "unscaled 1 0", "many 2 0", "readers 2 0"]

// Two copies on one claim, mounted by one container.
_testDiskReader: {
	res.#Container
	res.#Volumes
	tr.#Scaling
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: {name: "db", labels: "core.opmodel.dev/workload-type": "stateful"}
	spec: {
		container: {
			name: "db"
			image: {repository: "postgres", tag: "17", digest: ""}
			volumeMounts: data: {name: "data", readOnly: bool, mountPath: "/data", emptyDir: {}}
		}
		scaling: count: 2
		volumes: data: {name: "data", readOnly: false, persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}}
	}
}

// One container that writes is enough.
_testDiskMixed: (#SharedDisk & {#name: "db", #comp: {
	_testDiskReader
	spec: container: volumeMounts: data: readOnly: true
	spec: initContainers: [{
		name: "init"
		image: {repository: "postgres", tag: "17", digest: ""}
		volumeMounts: data: {name: "data", readOnly: false, mountPath: "/data", emptyDir: {}}
	}]
	res.#Container
	tr.#InitContainers
}})
_testDiskMixedRefused: [for v in _testDiskMixed.volumes {v}] & ["data"]

// A claim that the module does not own is left alone, and so is a claim that
// no container mounts, or that every container mounts readOnly.
_testDiskOthers: {
	readOnly: (#SharedDisk & {#name: "db", #comp: {
		_testDiskReader
		spec: container: volumeMounts: data: readOnly: true
	}})
	existing: (#SharedDisk & {#name: "db", #comp: {
		res.#Container
		res.#Volumes
		tr.#Scaling
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "db", labels: "core.opmodel.dev/workload-type": "stateful"}
		spec: {
			container: {
				name: "db"
				image: {repository: "postgres", tag: "17", digest: ""}
				volumeMounts: data: {name: "data", readOnly: false, mountPath: "/data", emptyDir: {}}
			}
			scaling: count: 2
			volumes: data: {name: "data", readOnly: false, persistentClaimRef: name: "shared"}
		}
	}})
	unmounted: (#SharedDisk & {#name: "db", #comp: {
		res.#Container
		res.#Volumes
		tr.#Scaling
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "db", labels: "core.opmodel.dev/workload-type": "stateful"}
		spec: {
			container: {name: "db", image: {repository: "postgres", tag: "17", digest: ""}}
			scaling: count: 2
			volumes: data: {name: "data", readOnly: false, persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}}
		}
	}})
}
_testDiskOthersAllowed: [for k, d in _testDiskOthers {"\(k) \(len(d.volumes))"}] & ["readOnly 0", "existing 0", "unmounted 0"]

// One copy renders, with its replica count.
_testDiskOneCopy: (#StatefulsetTransformer.#transform & {
	#moduleInstance: {
		metadata: {name: "shop", namespace: "apps", fqn: "opmodel.dev/modules/shop@0.1.0", uuid: "00000000-0000-0000-0000-000000000000"}
		#moduleMetadata: version: "0.1.0"
	}
	#component: {
		_testDiskBase
		spec: volumes: data: persistentClaim: accessMode: "ReadWriteOnce"
	}
	#context: #runtimeName: "opm-test"
}).output
_testDiskOneCopyReplicas: "\(_testDiskOneCopy.spec.replicas)" & "1"
