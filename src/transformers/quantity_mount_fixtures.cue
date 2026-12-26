@if(fixtures)

package transformers

import (
	"encoding/json"
	"strings"

	bp "opmodel.dev/catalogs/opm/blueprints/v1beta1"
	schemas "opmodel.dev/catalogs/opm/schemas"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
	tr "opmodel.dev/catalogs/opm/traits/v1beta1"
)

// The quantity forms of Kubernetes.
_testQuantities: (#DeploymentTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", labels: "core.opmodel.dev/workload-type": "stateless"}
		spec: container: {
			name: "web"
			image: {repository: "nginx", tag: "1", digest: ""}
			resources: {
				requests: {cpu: "2", memory: "512M"}
				limits: {cpu: ".5", memory: "1.5Gi"}
			}
		}
	}
}).output
_testQuantitiesConcrete: json.Marshal(_testQuantities.spec.template.spec.containers[0].resources) & #"{"limits":{"cpu":"500m","memory":"1.5Gi"},"requests":{"cpu":"2","memory":"512M"}}"#
_testQuantityFormsConcrete: [for x in ["100m", "2000m", ".5", "1.", "2.5", "0.0001"] {(schemas.#NormalizeCPU & {"in": x}).out}] & ["100m", "2", "500m", "1", "2500m", "1m"]

// An author's own default of a quantity, alone or in a union of both types.
_testQuantityDefaults: (#DeploymentTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", labels: "core.opmodel.dev/workload-type": "stateless"}
		spec: container: {
			name: "web"
			image: {repository: "nginx", tag: "1", digest: ""}
			resources: {
				requests: {cpu: number | string | *2, memory: string | *"512Mi"}
				limits: {cpu: number | string | *"1500m", memory: number | string | *"1Gi"}
			}
		}
	}
}).output
_testQuantityDefaultsConcrete: json.Marshal(_testQuantityDefaults.spec.template.spec.containers[0].resources) & #"{"limits":{"cpu":"1500m","memory":"1Gi"},"requests":{"cpu":"2","memory":"512Mi"}}"#

// A number in a union with a default is rounded as a number, not as a string.
// Only the schema of a container shows it, so this renders.
_testQuantityUnionRounding: (#DeploymentTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", labels: "core.opmodel.dev/workload-type": "stateless"}
		spec: container: {
			name: "web"
			image: {repository: "nginx", tag: "1", digest: ""}
			resources: {
				requests: cpu: number | string | *0.3333
				limits: cpu:   number | string | *1.0004
			}
		}
	}
}).output
_testQuantityUnionRoundingConcrete: json.Marshal(_testQuantityUnionRounding.spec.template.spec.containers[0].resources) & #"{"limits":{"cpu":"1"},"requests":{"cpu":"333m"}}"#

// A mount is its path: the source stays with the volume, the name is the key or
// the volume's own name, and readOnly is the one of the volume. A mount that
// sets readOnly keeps its own value.
_testMounts: (#DeploymentTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		res.#Volumes
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", labels: "core.opmodel.dev/workload-type": "stateless"}
		spec: {
			volumes: {
				data: emptyDir: {}
				files: {name: "cfg", emptyDir: {}}
				host: {readOnly: true, hostPath: path: "/etc"}
				own: {readOnly: true, emptyDir: {}}
			}
			container: {
				name: "web"
				image: {repository: "nginx", tag: "1", digest: ""}
				volumeMounts: {
					data: mountPath: "/data"
					cfg: mountPath:  "/cfg"
					host: mountPath: "/host"
					own: {mountPath: "/own", readOnly: false}
				}
			}
		}
	}
}).output
_testMountsConcrete: json.Marshal(_testMounts.spec.template.spec.containers[0].volumeMounts) & #"[{"mountPath":"/data","name":"data"},{"mountPath":"/cfg","name":"files"},{"mountPath":"/host","name":"host","readOnly":true},{"mountPath":"/own","name":"own"}]"#

// An author's own default for readOnly stays the only default: on a volume
// that is repeated in the mount, on a mount, and on a volume alone.
_readOnlyVolume: {name: "d", readOnly: bool | *true, emptyDir: {}}
_testReadOnlyDefault: (#DeploymentTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		res.#Volumes
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", labels: "core.opmodel.dev/workload-type": "stateless"}
		spec: {
			volumes: {
				d: _readOnlyVolume
				e: {name: "e", emptyDir: {}}
				f: {name: "f", readOnly: bool | *true, emptyDir: {}}
			}
			container: {
				name: "web"
				image: {repository: "nginx", tag: "1", digest: ""}
				volumeMounts: {
					d: _readOnlyVolume & {mountPath: "/d"}
					e: {name: "e", emptyDir: {}, mountPath: "/e", readOnly: bool | *true}
					f: mountPath: "/f"
				}
			}
		}
	}
}).output
_testReadOnlyDefaultConcrete: json.Marshal(_testReadOnlyDefault.spec.template.spec.containers[0].volumeMounts) & #"[{"mountPath":"/d","name":"d","readOnly":true},{"mountPath":"/e","name":"e","readOnly":true},{"mountPath":"/f","name":"f","readOnly":true}]"#

// The stateful blueprint takes a volume without a name, and two copies may
// mount a disk that the volume marks readOnly.
_statefulReaders: {
	bp.#StatefulWorkload
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: name: "db"
	spec: statefulWorkload: {
		scaling: count: 2
		volumes: data: {readOnly: true, persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}}
		container: {
			name: "db"
			image: {repository: "postgres", tag: "17", digest: ""}
			volumeMounts: data: mountPath: "/data"
		}
	}
}
_testStatefulReaders: (#StatefulsetTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: _statefulReaders
}).output
_testStatefulReadersConcrete: [_testStatefulReaders.spec.replicas, _testStatefulReaders.spec.template.spec.containers[0].volumeMounts[0].readOnly] & [2, true]
_testStatefulVolumeNameConcrete: _statefulReaders.spec.statefulWorkload.volumes.data.name & "data"

// A stateful component takes a resourceName of any length: the transformer
// refuses the length and names it. A conflict here fails cue vet.
_testStatefulShapeBlueprint: {
	bp.#StatefulWorkload
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: {name: "db", resourceName: strings.Repeat("a", 64)}
}
_testStatefulShapeContainer: {
	res.#Container
	tr.#Scaling
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: {name: "db", resourceName: strings.Repeat("a", 64), labels: "core.opmodel.dev/workload-type": "stateful"}
}

// A mount takes at most one source, as a volume does.
_testMountTwoSources: [
	if (res.#VolumeMountSchema & {mountPath: "/d", emptyDir: {}, hostPath: path: "/etc"}) != _|_ {"accepted"},
] & []
