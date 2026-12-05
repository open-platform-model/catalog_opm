@if(fixtures)

package transformers

import (
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
)

/////////////////////////////////////////////////////////////////
//// Test Data
/////////////////////////////////////////////////////////////////

// Test: a component with two persistentClaim volumes, so the per-volume
// selection key is proved distinct per PVC rather than constant.
_testVolumeLabelComponent: {
	res.#Volumes
	metadata: name: "db"
	spec: volumes: {
		data: persistentClaim: {
			size:         "10Gi"
			accessMode:   "ReadWriteOnce"
			storageClass: "fast"
		}
		exports: persistentClaim: {
			size:         "5Gi"
			accessMode:   "ReadWriteOnce"
			storageClass: "standard"
		}
	}
}

_testVolumeLabelOutput: (#PVCTransformer.#transform & {
	#moduleInstance: metadata: {
		name:      "app"
		namespace: "prod"
	}
	#component: _testVolumeLabelComponent
	#context: #runtimeName: "opm-cli"
}).output

// Interpolation pins: each PVC's name and its volume.opmodel.dev/name label
// are forced concrete together, so a label that went missing, went constant,
// or disagreed with the volume map key errors. `cue eval -c -t fixtures -e
// _testVolumeLabel ./transformers` additionally proves concreteness.
_testVolumeLabel: {
	let P = _testVolumeLabelOutput
	pvc0: "\(P[0].metadata.name)|\(P[0].metadata.labels["volume.opmodel.dev/name"])" & "app-db-data|data"
	pvc1: "\(P[1].metadata.name)|\(P[1].metadata.labels["volume.opmodel.dev/name"])" & "app-db-exports|exports"
}

// Test: a persistentClaimRef volume is not owned by the module, so no PVC is
// rendered for it; only the sibling own-claim volume produces one.
_testVolumeClaimRefComponent: {
	res.#Volumes
	metadata: name: "ops"
	spec: volumes: {
		"server-data": persistentClaimRef: name: "mc-hub-data"
		scratch: persistentClaim: {
			size:         "1Gi"
			accessMode:   "ReadWriteOnce"
			storageClass: "fast"
		}
	}
}

_testVolumeClaimRefOutput: (#PVCTransformer.#transform & {
	#moduleInstance: metadata: {
		name:      "app"
		namespace: "prod"
	}
	#component: _testVolumeClaimRefComponent
	#context: #runtimeName: "opm-cli"
}).output

_testVolumeClaimRef: {
	count: len(_testVolumeClaimRefOutput) & 1
	name:  "\(_testVolumeClaimRefOutput[0].metadata.name)" & "app-ops-scratch"
}
