@if(fixtures)

package transformers

import (
	schemas "opmodel.dev/catalogs/opm/schemas"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
	tr "opmodel.dev/catalogs/opm/traits/v1beta1"
)

// The quantity forms of Kubernetes.
_testQuantities: (#ToK8sContainer & {
	"in": {
		name: "web"
		image: {repository: "nginx", tag: "1", digest: ""}
		resources: {
			requests: {cpu: "2", memory: "512M"}
			limits: {cpu: "0.5", memory: "1.5Gi"}
		}
	}
	pod: {}
	volumes: {}
}).out
_testQuantitiesOut: [_testQuantities.resources.requests.cpu, _testQuantities.resources.requests.memory, _testQuantities.resources.limits.cpu, _testQuantities.resources.limits.memory] & ["2", "512M", "500m", "1.5Gi"]
_testQuantityForms: [for x in ["100m", "2000m", ".5", "1.", "2.5", "0.0001"] {(schemas.#NormalizeCPU & {"in": x}).out}] & ["100m", "2", "500m", "1", "2500m", "1m"]

// A mount is its path: the source stays with the volume, the name is the key.
_testMountByKey: {
	res.#Container
	res.#Volumes
	tr.#Scaling
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: {name: "db", labels: "core.opmodel.dev/workload-type": "stateful"}
	spec: {
		volumes: data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
		container: {
			name: "db"
			image: {repository: "postgres", tag: "17", digest: ""}
			volumeMounts: data: mountPath: "/data"
		}
		scaling: count: 2
	}
}
_testMountByKeyOut: (#ToK8sContainer & {"in": _testMountByKey.spec.container, pod: {}, volumes: _testMountByKey.spec.volumes}).out.volumeMounts & [{name: "data", mountPath: "/data"}]
_testMountByKeyIsWriter: [for v in (#SharedDisk & {#name: "db", #comp: _testMountByKey}).volumes {v}] & ["data"]

// The older way, the volume repeated in the mount under another mount key.
_testMountRepeated: {
	_testMountByKey
	spec: container: volumeMounts: other: _testMountByKey.spec.volumes.data & {mountPath: "/other"}
}
_testMountRepeatedOut: [for m in (#ToK8sContainer & {"in": _testMountRepeated.spec.container, pod: {}, volumes: _testMountRepeated.spec.volumes}).out.volumeMounts {m.name}] & ["data", "data"]
