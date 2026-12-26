@if(fixtures)

package transformers

import (
	"encoding/base64"

	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

// Inputs that a module could write and that did not render, or rendered an
// object that the cluster could not keep in step with the module.

_testRenderableInstance: {
	metadata: {
		name:      "shop"
		namespace: "apps"
		fqn:       "opmodel.dev/modules/shop@0.1.0"
		uuid:      "00000000-0000-0000-0000-000000000000"
	}
	#moduleMetadata: version: "0.1.0"
}

_testRenderableContext: #runtimeName: "opm-test"

_testRenderableBase: {
	res.#Container

	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}

	metadata: name: "web"
	spec: container: {
		name: "web"
		image: {repository: "nginx", tag: "1.27", digest: ""}
	}
}

// ---- Secrets render data, so that a removed key can leave the object --------
_testSecretDataComponent: res.#Secrets & {
	metadata: name: "web"
	spec: secrets: a: data: {
		plain:   "hunter2"
		empty:   ""
		unicode: "blåbär 秘密"
		encoded: "aHVudGVyMg=="
	}
}

_testSecretData: (#SecretTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testSecretDataComponent
	#context:        _testRenderableContext
}).output

// Each value is encoded exactly once, so the cluster holds the bytes that
// stringData held. A value that looks like base64 is text like any other.
_testSecretDataValues: [
	for k, v in _testSecretData[0].data {"\(k)=\(base64.Decode(null, v))"},
] & ["plain=hunter2", "empty=", "unicode=blåbär 秘密", "encoded=aHVudGVyMg=="]

_testSecretNoStringData: [if _testSecretData[0].stringData != _|_ {"stringData"}] & []

// ---- A workload without an identity clears the old account field ------------
_testNoIdentityStateless: {
	_testRenderableBase
	metadata: labels: "core.opmodel.dev/workload-type": "stateless"
}
_testNoIdentityStateful: {
	_testRenderableBase
	metadata: labels: "core.opmodel.dev/workload-type": "stateful"
}
_testNoIdentityDaemon: {
	_testRenderableBase
	metadata: labels: "core.opmodel.dev/workload-type": "daemon"
}
_testNoIdentityTask: {
	_testRenderableBase
	tr.#JobConfig
	metadata: labels: "core.opmodel.dev/workload-type": "task"
}
_testNoIdentityScheduled: {
	_testRenderableBase
	tr.#CronJobConfig
	metadata: labels: "core.opmodel.dev/workload-type": "scheduled-task"
	spec: cronJobConfig: scheduleCron:                  "0 3 * * *"
}

_testNoIdentityDeployment: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testNoIdentityStateless
	#context:        _testRenderableContext
}).output
_testNoIdentityStatefulSet: (#StatefulsetTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testNoIdentityStateful
	#context:        _testRenderableContext
}).output
_testNoIdentityDaemonSet: (#DaemonSetTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testNoIdentityDaemon
	#context:        _testRenderableContext
}).output
_testNoIdentityJob: (#JobTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testNoIdentityTask
	#context:        _testRenderableContext
}).output
_testNoIdentityCronJob: (#CronJobTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testNoIdentityScheduled
	#context:        _testRenderableContext
}).output

_testNoIdentityPods: {
	deployment:  _testNoIdentityDeployment.spec.template.spec
	statefulSet: _testNoIdentityStatefulSet.spec.template.spec
	daemonSet:   _testNoIdentityDaemonSet.spec.template.spec
	job:         _testNoIdentityJob.spec.template.spec
	cronJob:     _testNoIdentityCronJob.spec.jobTemplate.spec.template.spec
}
_testNoIdentityOldField: [
	for k, p in _testNoIdentityPods if p.serviceAccount != _|_ {"\(k)=\(p.serviceAccount)"},
] & ["deployment=", "statefulSet=", "daemonSet=", "job=", "cronJob="]
_testNoIdentityNoName: [
	for k, p in _testNoIdentityPods if p.serviceAccountName != _|_ {k},
] & []

// With an identity, only the account name renders.
_testIdentityDeployment: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component: {
		_testNoIdentityStateless
		tr.#WorkloadIdentity
		spec: workloadIdentity: name: "app"
	}
	#context: _testRenderableContext
}).output
_testIdentityFields: [
	"\(_testIdentityDeployment.spec.template.spec.serviceAccountName)",
	if _testIdentityDeployment.spec.template.spec.serviceAccount != _|_ {"old field"},
] & ["app"]

// ---- Tasks mount every kind of volume, as the other workloads do ------------
_testVolumes: {
	data: {name: "data", readOnly: false, persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}}
	tmp: {name: "tmp", readOnly: false, emptyDir: {}}
	host: {name: "host", readOnly: true, hostPath: path: "/var/log"}
}

_testVolumeJob: (#JobTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component: {
		_testNoIdentityTask
		res.#Volumes
		spec: volumes: _testVolumes
	}
	#context: _testRenderableContext
}).output
_testVolumeCronJob: (#CronJobTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component: {
		_testNoIdentityScheduled
		res.#Volumes
		spec: volumes: _testVolumes
	}
	#context: _testRenderableContext
}).output

_testVolumeSources: [
	for p in [_testVolumeJob.spec.template.spec, _testVolumeCronJob.spec.jobTemplate.spec.template.spec]
	for v in p.volumes {
		[
			if v.persistentVolumeClaim != _|_ {"\(v.name)=\(v.persistentVolumeClaim.claimName)"},
			if v.emptyDir != _|_ {"\(v.name)=emptyDir"},
			if v.hostPath != _|_ {"\(v.name)=\(v.hostPath.path)"},
		][0]
	},
] & [
	"data=shop-web-data", "tmp=emptyDir", "host=/var/log",
	"data=shop-web-data", "tmp=emptyDir", "host=/var/log",
]

// ---- A route with a TLS setting renders --------------------------------------
_testRouteTlsComponent: {
	_testRenderableBase
	tr.#Expose
	tr.#HttpRoute
	tr.#GrpcRoute
	tr.#TcpRoute
	tr.#TlsRoute

	metadata: {
		labels: "core.opmodel.dev/workload-type": "stateless"
		annotations: team:                        "shop"
	}
	_tls: {mode: "Terminate", certificateRef: {name: "cert", namespace: "certs"}}
	spec: {
		expose: {type: "ClusterIP", ports: http: targetPort: 8080}
		httpRoute: {tls: _tls, rules: [{backendPort: 8080}]}
		grpcRoute: {tls: mode: "Passthrough", rules: [{backendPort: 8080}]}
		tcpRoute: {tls: certificateRef: name: "cert", rules: [{backendPort: 8080}]}
		tlsRoute: {tls: _tls, hostnames: ["a.example.com"], rules: [{backendPort: 8080}]}
	}
}

_testRouteTlsHttp: (#HttpRouteTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testRouteTlsComponent
	#context:        _testRenderableContext
}).output
_testRouteTlsGrpc: (#GrpcRouteTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testRouteTlsComponent
	#context:        _testRenderableContext
}).output
_testRouteTlsTcp: (#TcpRouteTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testRouteTlsComponent
	#context:        _testRenderableContext
}).output
_testRouteTlsTls: (#TlsRouteTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testRouteTlsComponent
	#context:        _testRenderableContext
}).output

_testRouteTlsAnnotations: [
	for r in [_testRouteTlsHttp, _testRouteTlsGrpc, _testRouteTlsTcp, _testRouteTlsTls] {
		[
			for k in ["team", "route.opmodel.dev/tls-mode", "route.opmodel.dev/tls-certificate-ref"]
			if r.metadata.annotations[k] != _|_ {"\(r.metadata.annotations[k])"},
		]
	},
] & [
	["shop", "Terminate", "certs/cert"],
	["shop", "Passthrough"],
	["shop", "cert"],
	["shop", "Terminate", "certs/cert"],
]

// ---- A service account without automountToken renders -------------------------
_testBareAccount: (#ServiceAccountResourceTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component: res.#ServiceAccount & {
		metadata: name: "id"
		spec: serviceAccount: name: "app"
	}
	#context: _testRenderableContext
}).output
_testBareAccountName: "\(_testBareAccount.metadata.name)" & "app"

// ---- A node port is only set when the author asks for one ---------------------
_testNodePortComponent: {
	_testRenderableBase
	tr.#Expose
	metadata: labels: "core.opmodel.dev/workload-type": "stateless"
	spec: expose: {
		type: "NodePort"
		ports: {
			low: {targetPort: 8080, exposedPort: 80}
			inrange: {targetPort: 8081, exposedPort: 30081}
			own: {targetPort: 8082, exposedPort: 82, nodePort: 30082}
			both: {targetPort: 8083, exposedPort: 30001, nodePort: 30083}
			outside: {targetPort: 8084, nodePort: 1084}
			bare: {targetPort: 8085}
		}
	}
}

_testNodePortService: (#ServiceTransformer.#transform & {
	#moduleInstance: _testRenderableInstance
	#component:      _testNodePortComponent
	#context:        _testRenderableContext
}).output

_testNodePorts: [
	for p in _testNodePortService.spec.ports {
		[if p.nodePort != _|_ {"\(p.name)=\(p.port)/\(p.nodePort)"}, "\(p.name)=\(p.port)"][0]
	},
] & ["low=80", "inrange=30081/30081", "own=82/30082", "both=30001/30083", "outside=8084/1084", "bare=8085"]
