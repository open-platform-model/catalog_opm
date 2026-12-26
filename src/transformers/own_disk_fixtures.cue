@if(fixtures)

package transformers

import (
	"strings"
	"encoding/json"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

// Which volumes of a stateful workload each copy gets its own claim for, and
// which claims are still rendered for all copies.

_testOwnDiskContext: {
	#moduleInstance: {
		metadata: {name: "shop", namespace: "apps", fqn: "opmodel.dev/modules/shop@0.1.0", uuid: "00000000-0000-0000-0000-000000000000"}
		#moduleMetadata: version: "0.1.0"
	}
	#context: #runtimeName: "opm-test"
}

_testOwnDiskBase: {
	res.#Container
	res.#Volumes
	tr.#Scaling

	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}

	#resources: (res.#ContainerResource.metadata.fqn): matchLabels: "core.opmodel.dev/workload-type": string

	// A label of the author reaches the objects and the selector, and not the
	// claim template.
	metadata: {
		name: "db"
		labels: team: "shop"
	}

	spec: {
		container: {
			name: "db"
			image: {repository: "postgres", tag: "17", digest: ""}
		}
		scaling: count: int
		volumes: [string]: readOnly: false
	}
}

_testOwnDiskStateful: {
	_testOwnDiskBase
	#resources: (res.#ContainerResource.metadata.fqn): matchLabels: "core.opmodel.dev/workload-type": "stateful"
	metadata: {
		labels: "core.opmodel.dev/workload-type": "stateful"
		annotations: note:                        "x"
	}
	spec: {
		scaling: count: 2
		volumes: {
			data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			media: persistentClaim: {size: "5Gi", accessMode: "ReadWriteMany", storageClass: "nfs"}
			books: persistentClaim: {size: "2Gi", accessMode: "ReadOnlyMany", storageClass: "nfs"}
			old: persistentClaimRef: name: "kept"
			scratch: emptyDir: {}
		}
	}
}

_testOwnDiskStatefulSet: (#StatefulsetTransformer.#transform & _testOwnDiskContext & {
	#component: _testOwnDiskStateful
}).output

_testOwnDiskTemplates: (_testOwnDiskStatefulSet.spec.volumeClaimTemplates & [{
	metadata: {
		name: "data"
		labels: {
			"app.kubernetes.io/name":           "db"
			"module-instance.opmodel.dev/name": "shop"
			"volume.opmodel.dev/name":          "data"
		}
	}
	spec: {
		accessModes: ["ReadWriteOnce"]
		resources: requests: storage: "1Gi"
		storageClassName: "standard"
	}
}])
_testOwnDiskTemplateKeys: [for k, _ in _testOwnDiskTemplates[0].metadata.labels {k}] & [_, _, _]
_testOwnDiskTemplateAnnotations: [if _testOwnDiskTemplates[0].metadata.annotations != _|_ {"set"}] & []

// The volume with a template is not a volume of the pod.
_testOwnDiskPodVolumes: [for v in _testOwnDiskStatefulSet.spec.template.spec.volumes {v.name}] & ["media", "books", "old", "scratch"]
_testOwnDiskRetention: [if _testOwnDiskStatefulSet.spec.persistentVolumeClaimRetentionPolicy != _|_ {"set"}] & []
_testOwnDiskReplicas: "\(_testOwnDiskStatefulSet.spec.replicas)" & "2"

_testOwnDiskClaims: (#PVCTransformer.#transform & _testOwnDiskContext & {
	#component: _testOwnDiskStateful
}).output
_testOwnDiskClaimNames: [for c in _testOwnDiskClaims {c.metadata.name}] & ["shop-db-media", "shop-db-books"]

// One copy has the same template, and no pod volume list when every volume has
// one. With autoscaling the autoscaler owns the count.
_testOwnDiskAlone: {
	_testOwnDiskBase
	#resources: (res.#ContainerResource.metadata.fqn): matchLabels: "core.opmodel.dev/workload-type": "stateful"
	metadata: labels: "core.opmodel.dev/workload-type": "stateful"
	spec: {
		scaling: {count: 1, auto: {min: 1, max: 3, metrics: [{type: "cpu", target: averageUtilization: 80}]}}
		volumes: {
			data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			wal: persistentClaim: {size: "2Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
		}
	}
}
_testOwnDiskAloneSet: (#StatefulsetTransformer.#transform & _testOwnDiskContext & {
	#component: _testOwnDiskAlone
}).output
_testOwnDiskAloneTemplates: [for t in _testOwnDiskAloneSet.spec.volumeClaimTemplates {t.metadata.name}] & ["data", "wal"]
_testOwnDiskAloneVolumes: [if _testOwnDiskAloneSet.spec.template.spec.volumes != _|_ {"set"}] & []
_testOwnDiskAloneReplicas: [if _testOwnDiskAloneSet.spec.replicas != _|_ {"set"}] & []
_testOwnDiskAloneClaims: (len((#PVCTransformer.#transform & _testOwnDiskContext & {
	#component: _testOwnDiskAlone
}).output) & 0)

// Every other workload keeps one claim for each volume.
_testOwnDiskDaemon: {
	_testOwnDiskBase
	#resources: (res.#ContainerResource.metadata.fqn): matchLabels: "core.opmodel.dev/workload-type": "daemon"
	metadata: labels: "core.opmodel.dev/workload-type": "daemon"
	spec: {
		scaling: count: 1
		volumes: data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
	}
}
_testOwnDiskDaemonClaims: (#PVCTransformer.#transform & _testOwnDiskContext & {
	#component: _testOwnDiskDaemon
}).output
_testOwnDiskDaemonNames: [for c in _testOwnDiskDaemonClaims {c.metadata.name}] & ["shop-db-data"]

// A claim template counts as a volume for a mount: by its key or by the
// volume's own name, and readOnly is the one of the volume. The name limit of
// a StatefulSet with copies holds with claim templates too.
_testOwnDiskMounts: (#StatefulsetTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		res.#Volumes
		#resources: (res.#ContainerResource.metadata.fqn): matchLabels: "core.opmodel.dev/workload-type": "stateful"
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "db", resourceName: strings.Repeat("a", 54), labels: "core.opmodel.dev/workload-type": "stateful"}
		spec: {
			volumes: {
				data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
				files: {name: "cfg", readOnly: true, persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}}
				(strings.Repeat("v", 63)): persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			}
			container: {
				name: "db"
				image: {repository: "postgres", tag: "17", digest: ""}
				volumeMounts: {
					data: mountPath: "/data"
					cfg: mountPath:  "/cfg"
				}
			}
		}
	}
}).output
_testOwnDiskMountsConcrete: json.Marshal({
	mounts: _testOwnDiskMounts.spec.template.spec.containers[0].volumeMounts
	templates: [for t in _testOwnDiskMounts.spec.volumeClaimTemplates {t.metadata.name}]
	podVolumes: [if _testOwnDiskMounts.spec.template.spec.volumes != _|_ {"some"}, "none"][0]
}) & #"{"mounts":[{"mountPath":"/data","name":"data"},{"mountPath":"/cfg","name":"files","readOnly":true}],"templates":["data","files","vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv"],"podVolumes":"none"}"#

// Kubernetes compares claim templates as an ordered list and never lets them
// change, so they are sorted by volume key: the order in which the fields are
// written or unified must not reach the cluster.
_testOwnDiskOrder: (#StatefulsetTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		res.#Volumes
		#resources: (res.#ContainerResource.metadata.fqn): matchLabels: "core.opmodel.dev/workload-type": "stateful"
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "db", labels: "core.opmodel.dev/workload-type": "stateful"}
		spec: {
			volumes: {
				logs: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
				data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
				archive: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			}
			container: {name: "db", image: {repository: "postgres", tag: "17", digest: ""}}
		}
	}
}).output
_testOwnDiskOrderConcrete: [for t in _testOwnDiskOrder.spec.volumeClaimTemplates {t.metadata.name}] & ["archive", "data", "logs"]
