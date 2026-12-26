@if(fixtures)

package transformers

import (
	"strings"
	"list"

	c "opmodel.dev/core@v1"
	bp "opmodel.dev/catalogs/opm/blueprints/v1beta2"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	resa "opmodel.dev/catalogs/opm/resources/v1alpha2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

// The inputs of task vet:fields (tools/fieldcheck). Together they set every
// setting that the spec of a member accepts, and each must reach an output,
// be refused (#Refused) or be listed with its reason (#Unrendered). A text
// that holds "zz" counts wherever it arrives; any other value needs its key.

_everyInstance: {
	metadata: {
		name:      "shop"
		namespace: "apps"
		fqn:       "opmodel.dev/modules/shop@0.1.0"
		uuid:      "00000000-0000-0000-0000-000000000000"
	}
	#moduleMetadata: version: "0.1.0"
}

_everyRender: {
	#c: _
	#t: [...c.#ComponentTransformer]
	in: #c.spec
	out: [for t in #t {(t.#transform & {
		#moduleInstance: _everyInstance
		#component:      #c
		#context: #runtimeName: "opm-test"
	}).output
	}]
}

_everyName: {
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: name: "web"
}

_everyContainer: {
	name: "zz-main"
	image: {repository: "zz-repo", tag: "zz-tag", digest: "sha256:zz-digest", pullPolicy: "Always"}
	ports: "zz-http": {targetPort: 8001, protocol: "UDP", hostIP: "zz-hostip", hostPort: 8002, exposedPort: 8003, nodePort: 30004}
	env: {
		ZZ_VALUE: value: "zz-env"
		ZZ_FIELD: fieldRef: {fieldPath: "zz.field", apiVersion: "zz-v1"}
		ZZ_RES: resourceFieldRef: {resource: "zz-limits.cpu", containerName: "zz-other", divisor: "zz-1m"}
	}
	envFrom: [{secretRef: name: "zz-envsecret", prefix: "zz-prefix"}, {configMapRef: name: "zz-envmap"}]
	command: ["zz-command"]
	args: ["zz-arg"]
	resources: {
		requests: {cpu: "101m", memory: "102Mi"}
		limits: {cpu: "103m", memory: "104Mi"}
		gpu: {resource: "zz.example/gpu", count: 105}
		gpus: other: {resource: "zz.example/other", count: 106}
	}
	volumeMounts: "zz-data": {
		_everyVolumes."zz-data"
		mountPath:        "zz-mount"
		subPath:          "zz-sub"
		readOnly:         true
		mountPropagation: "HostToContainer"
	}
	livenessProbe: {
		httpGet: {path: "zz-live", port: 8011}
		initialDelaySeconds: 11
		periodSeconds:       12
		timeoutSeconds:      13
		successThreshold:    1
		failureThreshold:    14
	}
	readinessProbe: exec: command: ["zz-ready"]
	startupProbe: tcpSocket: port: 8012
	securityContext: {
		privileged:               true
		runAsNonRoot:             true
		runAsUser:                2001
		runAsGroup:               2002
		readOnlyRootFilesystem:   true
		allowPrivilegeEscalation: true
		capabilities: {add: ["zz-add"], drop: ["zz-drop"]}
		seccompProfile: type: "RuntimeDefault"
	}
	preStopCommand: ["zz-prestop"]
}

_everySmallContainer: {
	name: "zz-side"
	image: {repository: "zz-side-repo", tag: "zz-side-tag", digest: ""}

	// Every probe handler and timing, which no cluster would take together.
	livenessProbe:  _everyProbe
	readinessProbe: _everyProbe
	startupProbe:   _everyProbe
}

_everyProbe: {
	httpGet: {path: "zz-side-path", port: 8013}
	exec: command: ["zz-side-exec"]
	tcpSocket: port: 8014
	initialDelaySeconds: 15
	periodSeconds:       16
	timeoutSeconds:      17
	successThreshold:    18
	failureThreshold:    19
}

_everyInit: {
	name: "zz-init"
	image: {repository: "zz-init-repo", tag: "zz-init-tag", digest: ""}
}

_everyPodSecurity: {
	privileged:   false
	runAsNonRoot: false
	runAsUser:    3001
	runAsGroup:   3002
	fsGroup:      3003
	supplementalGroups: [3004]
	readOnlyRootFilesystem:   false
	allowPrivilegeEscalation: false
	capabilities: {add: ["zz-podadd"], drop: ["zz-poddrop"]}
	seccompProfile: type: "RuntimeDefault"
}

_everyVolumes: {
	"zz-data": {name: "zz-data", readOnly: true, persistentClaim: {size: "7Gi", accessMode: "ReadWriteMany", storageClass: "zz-class"}}
	"zz-empty": {name: "zz-empty", readOnly: false, emptyDir: {medium: "memory", sizeLimit: "zz-size"}}
	"zz-cm": {name: "zz-cm", readOnly: false, configMap: {name: "zz-cfg", immutable: false, exactName: true, data: k: "v"}}
	"zz-secret": {
		name:     "zz-secret"
		readOnly: false
		secret: {from: {name: "zz-sec", data: k: "v"}, items: [{key: "zz-key", path: "zz-path", mode: 401}], defaultMode: 402, optional: true}
	}
	"zz-cmref": {name: "zz-cmref", readOnly: false, configMapRef: {name: "zz-extcm", items: [{key: "zz-ck", path: "zz-cp", mode: 403}], defaultMode: 404, optional: true}}
	"zz-secref": {name: "zz-secref", readOnly: false, secretRef: {name: "zz-extsec", items: [{key: "zz-sk", path: "zz-sp", mode: 405}], defaultMode: 406, optional: true}}
	"zz-claimref": {name: "zz-claimref", readOnly: false, persistentClaimRef: {name: "zz-extclaim", readOnly: true}}
	"zz-host": {name: "zz-host", readOnly: false, hostPath: {path: "zz-hostpath", type: "Directory"}}
	"zz-nfs": {name: "zz-nfs", readOnly: false, nfs: {server: "zz-server", path: "zz-export", readOnly: true}}
	"zz-proj": {
		name:     "zz-proj"
		readOnly: false
		projected: {
			defaultMode: 407
			sources: [
				{serviceAccountToken: {audience: "zz-aud", expirationSeconds: 601, path: "zz-token"}},
				{configMap: {name: "zz-pcm", items: [{key: "zz-pk", path: "zz-pp", mode: 408}], optional: true}},
				{secret: {name: "zz-psec", items: [{key: "zz-qk", path: "zz-qp", mode: 409}], optional: true}},
			]
		}
	}
}

// What every workload takes beside its blueprint.
_everyPodTraits: {
	res.#Volumes
	tr.#SecurityContext
	tr.#WorkloadIdentity
	tr.#ImagePullSecrets
	tr.#HostPID
	tr.#HostIPC
	tr.#RuntimeClass
	tr.#GracefulShutdown
	tr.#PodScheduling
	tr.#PodMetadata

	spec: {
		volumes:         _everyVolumes
		securityContext: _everyPodSecurity
		workloadIdentity: {name: "zz-account", automountToken: false}
		imagePullSecrets: [{name: "zz-pull"}]
		hostPid:      true
		hostIpc:      true
		runtimeClass: "zz-runtime"
		gracefulShutdown: terminationGracePeriodSeconds: 41
		podScheduling: {
			nodeSelector: "zz-node": "zz-yes"
			tolerations: [{key: "zz-taint", operator: "Equal", value: "zz-value", effect: "NoExecute", tolerationSeconds: 42}]
			priorityClassName: "zz-priority"
		}
		podMetadata: {labels: "zz-label": "zz-labelled", annotations: "zz-note": "zz-noted"}
	}
}

_everyServiceTraits: {
	tr.#Expose
	tr.#NetworkPolicy
	tr.#DisruptionBudget

	spec: {
		disruptionBudget: minAvailable: 43
		networkPolicy: {
			policyTypes: ["Ingress", "Egress"]
			ingress: [{
				ports: [{protocol: "SCTP", port: 9001, endPort: 9002}]
				from: [{podSelector: matchLabels: a: "zz-pod", namespaceSelector: matchLabels: b: "zz-ns", ipBlock: {cidr: "zz-cidr", except: ["zz-except"]}}]
			}]
			egress: [{
				ports: [{protocol: "UDP", port: 9003, endPort: 9004}]
				to: [{podSelector: matchLabels: a: "zz-epod", namespaceSelector: matchLabels: b: "zz-ens", ipBlock: {cidr: "zz-ecidr", except: ["zz-eexcept"]}}]
			}]
		}
		expose: {
			name:      "zz-service"
			type:      "LoadBalancer"
			clusterIP: "None"
			ports: "zz-http": {targetPort: 8101, protocol: "SCTP", hostIP: "zz-expose-ip", hostPort: 8102, exposedPort: 8103, nodePort: 30104}
			externalTrafficPolicy: "Local"
		}
	}
}

_everyTls: {mode: "Passthrough", certificateRef: {name: "zz-cert", namespace: "zz-certs"}}
_everyGateway: {name: "zz-gateway", namespace: "zz-gateways"}
_everyHeaders: [{name: "zz-header", value: "zz-header-value"}]

_everyRouteTraits: {
	tr.#HttpRoute
	tr.#GrpcRoute
	tr.#TcpRoute
	tr.#TlsRoute

	spec: {
		httpRoute: {
			gatewayRef: _everyGateway
			tls:        _everyTls
			hostnames: ["zz-http.example"]
			rules: [{
				name:        "zz-http-rule"
				backendPort: 8021
				timeouts: {request: "zz-10s", backendRequest: "zz-2s"}
				matches: [{path: {type: "Exact", value: "zz-route"}, headers: _everyHeaders, method: "PATCH"}]
			}]
		}
		grpcRoute: {
			gatewayRef: _everyGateway
			tls:        _everyTls
			hostnames: ["zz-grpc.example"]
			rules: [{name: "zz-grpc-rule", backendPort: 8022, matches: [{service: "zz-grpc-service", method: "zz-grpc-method", headers: _everyHeaders}]}]
		}
		tcpRoute: {gatewayRef: _everyGateway, tls: _everyTls, rules: [{name: "zz-tcp-rule", backendPort: 8023}]}
		tlsRoute: {gatewayRef: _everyGateway, tls: _everyTls, hostnames: ["zz-tls.example"], rules: [{name: "zz-tls-rule", backendPort: 8024}]}
	}
}

_everyServiceTransformers: [
	#ServiceTransformer, #PDBTransformer, #NetworkPolicyTransformer, #PVCTransformer,
	#HttpRouteTransformer, #GrpcRouteTransformer, #TcpRouteTransformer, #TlsRouteTransformer,
]

_everyAuto: {
	min: 44
	max: 45
	metrics: [
		{type: "cpu", target: averageUtilization: 46},
		{type: "memory", target: averageValue: "zz-47Mi"},
		{type: "custom", metricName: "zz-metric", target: averageValue: "zz-48"},
	]
	behavior: {scaleUp: stabilizationWindowSeconds: 49, scaleDown: stabilizationWindowSeconds: 50}
}

_everyStateless: {
	bp.#StatelessWorkload
	_everyName
	_everyPodTraits
	_everyServiceTraits
	_everyRouteTraits
	metadata: annotations: "zz-annotation": "zz-annotated"
	spec: statelessWorkload: {
		container: _everyContainer
		scaling: count: 51
		restartPolicy: "Always"
		updateStrategy: {type: "RollingUpdate", rollingUpdate: {maxUnavailable: 52, maxSurge: 53}}
		sidecarContainers: [_everySmallContainer]
		initContainers: [_everyInit]
		securityContext: _everyPodSecurity
		hostPid:         true
		hostIpc:         true
	}
}

_everyStateful: {
	bp.#StatefulWorkload
	_everyName
	_everyPodTraits
	tr.#HostNetwork
	spec: {
		hostNetwork: true
		statefulWorkload: {
			container: _everyContainer
			volumes:   _everyVolumes
			// A claim template, the one volume source that no other workload renders.
			volumes: "zz-own": {name: "zz-own", readOnly: false, persistentClaim: {size: "9Gi", accessMode: "ReadWriteOnce", storageClass: "zz-ownclass"}}
			scaling: {count: 54, auto: _everyAuto}
			restartPolicy: "Always"
			updateStrategy: {type: "RollingUpdate", rollingUpdate: {maxUnavailable: 55, partition: 56}}
			sidecarContainers: [_everySmallContainer]
			initContainers: [_everyInit]
		}
	}
}

_everyDaemon: {
	bp.#DaemonWorkload
	_everyName
	_everyPodTraits
	tr.#HostNetwork
	spec: {
		hostNetwork: true
		daemonWorkload: {
			container:     _everyContainer
			restartPolicy: "Always"
			updateStrategy: {type: "RollingUpdate", rollingUpdate: {maxUnavailable: 57, maxSurge: 58}}
			sidecarContainers: [_everySmallContainer]
			initContainers: [_everyInit]
		}
	}
}

_everyTask: {
	bp.#TaskWorkload
	_everyName
	_everyPodTraits
	spec: taskWorkload: {
		container: _everyContainer
		jobConfig: {completions: 61, parallelism: 62, backoffLimit: 63, activeDeadlineSeconds: 64, ttlSecondsAfterFinished: 65}
		restartPolicy: "Never"
		sidecarContainers: [_everySmallContainer]
		initContainers: [_everyInit]
	}
}

_everyScheduled: {
	bp.#ScheduledTaskWorkload
	_everyName
	_everyPodTraits
	spec: scheduledTaskWorkload: {
		container: _everyContainer
		cronJobConfig: {
			scheduleCron:               "zz 1 2 3 4"
			concurrencyPolicy:          "Forbid"
			suspend:                    true
			startingDeadlineSeconds:    66
			successfulJobsHistoryLimit: 67
			failedJobsHistoryLimit:     68
		}
		restartPolicy: "Never"
		sidecarContainers: [_everySmallContainer]
		initContainers: [_everyInit]
	}
}

_everyConfig: {
	res.#ConfigMaps
	res.#Secrets
	res.#ServiceAccount
	_everyName
	spec: {
		configMaps: {
			"zz-config": {immutable: true, data: "zz-k": "zz-v"}
			"zz-exact": {exactName: true, data: "zz-k": "zz-v"}
		}
		secrets: "zz-secrets": {type: "kubernetes.io/tls", immutable: true, data: "zz-sk": "zz-sv"}
		serviceAccount: {name: "zz-sa", automountToken: false}
	}
}

_everyRole: {
	res.#Role
	_everyName
	spec: role: {
		name:  "zz-role"
		scope: "namespace"
		rules: [{apiGroups: ["zz-group"], resources: ["zz-resource"], verbs: ["zz-verb"], resourceNames: ["zz-rname"]}]
		subjects: [{name: "zz-subject", automountToken: true}]
	}
}

_everyClusterRole: {
	res.#Role
	_everyName
	spec: role: {
		name:  "zz-clusterrole"
		scope: "cluster"
		rules: [{nonResourceURLs: ["zz-url"], verbs: ["zz-verb"]}]
	}
}

_everyCluster: {
	res.#CRDs
	resa.#Namespaces
	resa.#ValidatingWebhooks
	resa.#MutatingWebhooks
	resa.#ValidatingAdmissionPolicies
	resa.#Objects
	_everyName

	_hook: {
		name: "zz-hook.example"
		clientConfig: service: {name: "zz-hooksvc", namespace: "zz-hookns", path: "zz-hookpath", port: 9443}
		rules: [{apiGroups: ["zz-g"], apiVersions: ["zz-av"], operations: ["CONNECT"], resources: ["zz-r"], scope: "Cluster"}]
		failurePolicy: "Ignore"
		matchPolicy:   "Exact"
		sideEffects:   "NoneOnDryRun"
		admissionReviewVersions: ["zz-review"]
		namespaceSelector: matchLabels: a: "zz-nssel"
		objectSelector: matchLabels: a:    "zz-objsel"
		timeoutSeconds: 29
	}

	spec: {
		crds: "zz-things.zz.example": {
			annotations: "zz-crd": "zz-crdnote"
			group: "zz.example"
			names: {kind: "ZzThing", plural: "zz-things", listKind: "ZzThingList", singular: "zz-thing", shortNames: ["zz-t"], categories: ["zz-all"]}
			scope: "Cluster"
			versions: [{
				name:    "zz-v1"
				served:  true
				storage: true
				schema: openAPIV3Schema: {type: "object", description: "zz-schema"}
				subresources: scale: {specReplicasPath: ".zz-replicas", statusReplicasPath: ".zz-status"}
				additionalPrinterColumns: [{name: "zz-col", type: "string", jsonPath: ".zz"}]
				selectableFields: [{jsonPath: ".zz-select"}]
				deprecated:         true
				deprecationWarning: "zz-deprecated"
			}]
		}
		namespaces: "zz-space": {labels: "zz-l": "zz-lv", annotations: "zz-a": "zz-av"}
		validatingWebhooks: "zz-validating": {labels: "zz-l": "zz-lv", annotations: "zz-a": "zz-av", webhooks: [_hook]}
		mutatingWebhooks: "zz-mutating": {labels: "zz-l": "zz-lv", annotations: "zz-a": "zz-av", webhooks: [_hook & {reinvocationPolicy: "IfNeeded"}]}
		validatingAdmissionPolicies: "zz-policy": {
			apiVersion: "admissionregistration.k8s.io/v1beta1"
			labels: "zz-l":      "zz-lv"
			annotations: "zz-a": "zz-av"
			failurePolicy: "Ignore"
			matchConstraints: {
				resourceRules: [{apiGroups: ["zz-g"], apiVersions: ["zz-v"], operations: ["DELETE"], resources: ["zz-r"], resourceNames: ["zz-n"], scope: "Namespaced"}]
				excludeResourceRules: [{apiGroups: ["zz-xg"], apiVersions: ["zz-xv"], operations: ["UPDATE"], resources: ["zz-xr"], resourceNames: ["zz-xn"], scope: "Cluster"}]
				objectSelector: matchLabels: a:    "zz-objsel"
				namespaceSelector: matchLabels: a: "zz-nssel"
				matchPolicy: "Exact"
			}
			variables: [{name: "zz-var", expression: "zz-varexpr"}]
			validations: [{expression: "zz-expr", message: "zz-message", messageExpression: "zz-msgexpr", reason: "zz-reason"}]
			binding: {name: "zz-binding", validationActions: ["Audit"], matchResources: matchPolicy: "Equivalent"}
		}
		objects: "zz-object": {
			apiVersion: "zz.example/v1"
			kind:       "ZzThing"
			#scope:     "Namespaced"
			metadata: {namespace: "zz-objns", labels: "zz-l": "zz-objlabel", annotations: "zz-a": "zz-objnote"}
			spec: a: "zz-spec"
		}
	}
}

_everyRegistration: {
	resa.#TransformerRegistration
	_everyName
	spec: transformerRegistration: {
		catalog: "opmodel.dev/catalogs/zz@v1"
		version: "1.2.3"
		provides: ["opmodel.dev/catalogs/opm/traits/backup@v1alpha2"]
	}
}

#EveryField: {
	stateless: _everyRender & {#c: _everyStateless, #t: list.Concat([[#DeploymentTransformer, #HPATransformer], _everyServiceTransformers])}
	stateful: _everyRender & {#c: _everyStateful, #t: [#StatefulsetTransformer, #StatefulHPATransformer, #PVCTransformer]}
	daemon: _everyRender & {#c: _everyDaemon, #t: [#DaemonSetTransformer, #PVCTransformer]}
	task: _everyRender & {#c: _everyTask, #t: [#JobTransformer, #PVCTransformer]}
	scheduled: _everyRender & {#c: _everyScheduled, #t: [#CronJobTransformer, #PVCTransformer]}
	config: _everyRender & {#c: _everyConfig, #t: [#ConfigMapTransformer, #SecretTransformer, #ServiceAccountResourceTransformer]}
	role: _everyRender & {#c: _everyRole, #t: [#RoleTransformer]}
	clusterRole: _everyRender & {#c: _everyClusterRole, #t: [#RoleTransformer]}
	cluster: _everyRender & {#c: _everyCluster, #t: [
		#CRDTransformer, #NamespaceTransformer, #ValidatingWebhookTransformer,
		#MutatingWebhookTransformer, #AdmissionPolicyTransformer, #ObjectsTransformer,
	]}
	registration: _everyRender & {#c: _everyRegistration, #t: [#TransformerRegistrationTransformer]}
}

// The settings that no output carries, each with its reason. The path is the
// one of canonical() in tools/fieldcheck: "*" is one step, "**" any rest.
#Unrendered: {
	"backup.**":        "provider-fulfilled contract, no transformer here"
	"backupCommand.**": "provider-fulfilled contract, no transformer here"

	"container.securityContext.fsGroup":              "refused at render on a container"
	"container.securityContext.supplementalGroups.*": "refused at render on a container"
	"container.ports.*.exposedPort":                  "read by the expose trait from its own ports"
	"container.ports.*.nodePort":                     "read by the expose trait from its own ports"
	"container.resources.gpu.count":                  "rendered as a limit under the name of the GPU resource"
	"container.resources.gpus.*.count":               "rendered as a limit under the name of the GPU resource"
	"expose.ports.*.hostIP":                          "a container port setting; expose ports often unify with one"
	"expose.ports.*.hostPort":                        "a container port setting; expose ports often unify with one"

	// A volume is a source and, when a mount embeds it, a mount description.
	"volumes.*.mountPath": "carried by the volume mount that embeds the volume"
	"volumes.*.subPath":   "carried by the volume mount that embeds the volume"
	"volumes.*.readOnly":  "carried by the volume mount that embeds the volume"

	// An inline ConfigMap or Secret source names the object to mount; the
	// config-maps and secrets resources render it.
	"volumes.*.configMap.data.*":      "part of the name of an immutable ConfigMap"
	"volumes.*.configMap.immutable":   "part of the name of an immutable ConfigMap"
	"volumes.*.configMap.exactName":   "chooses the name of the ConfigMap"
	"volumes.*.secret.from.data.*":    "part of the name of an immutable Secret"
	"volumes.*.secret.from.immutable": "part of the name of an immutable Secret"
	"volumes.*.secret.from.type":      "the secrets resource renders the type"

	"configMaps.*.exactName":         "chooses the object name"
	"configMaps.*.immutable":         "false is the Kubernetes default and is left out"
	"role.scope":                     "chooses Role or ClusterRole"
	"role.subjects.*.automountToken": "a subject is a reference; the account holds the setting"
	"scaling.count":                  "the autoscaler owns the replica count when auto is set"
	"scaling.auto.metrics.*.type":    "cpu and memory become a resource name, custom a Pods metric"
}

#Refused: {}

_everyRefused: {
	_everyName
	res.#Container
	metadata: labels: "core.opmodel.dev/workload-type": "stateless"
}

_everyRefusal: {
	#t:     c.#ComponentTransformer
	names!: string
	render: #t.#transform & {
		#moduleInstance: _everyInstance
		#context: #runtimeName: "opm-test"
	}
	component: _
}

// Inputs the render must refuse, each with a text of the refusal.
#Refused: {
	containerFsGroup: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_everyRefused
			spec: container: _everySmallContainer & {securityContext: fsGroup: 1}
		}
		names: "are settings of the pod"
	}
	containerSupplementalGroups: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_everyRefused
			spec: container: _everySmallContainer & {securityContext: supplementalGroups: [1]}
		}
		names: "are settings of the pod"
	}
	bothMetricTargets: _everyRefusal & {
		#t: #HPATransformer
		component: {
			_everyRefused
			tr.#Scaling
			spec: {
				container: _everySmallContainer
				scaling: {count: 1, auto: {min: 1, max: 2, metrics: [{type: "cpu", target: {averageUtilization: 80, averageValue: "1"}}]}}
			}
		}
		names: "not both"
	}
	nodePortOnClusterIP: _everyRefusal & {
		#t: #ServiceTransformer
		component: {
			_everyRefused
			tr.#Expose
			spec: {
				container: _everySmallContainer
				expose: {type: "ClusterIP", ports: http: {targetPort: 80, nodePort: 30080}}
			}
		}
		names: "nodePort needs expose type"
	}
	unknownRouteField: _everyRefusal & {
		#t: #HttpRouteTransformer
		component: {
			_everyRefused
			tr.#Expose
			tr.#HttpRoute
			spec: {
				container: _everySmallContainer
				expose: {type: "ClusterIP", ports: http: targetPort: 80}
				httpRoute: {hostname: ["a"], rules: [{backendPort: 80}]}
			}
		}
		names: "no field hostname"
	}
	unknownRuleField: _everyRefusal & {
		#t: #TcpRouteTransformer
		component: {
			_everyRefused
			tr.#Expose
			tr.#TcpRoute
			spec: {
				container: _everySmallContainer
				expose: {type: "ClusterIP", ports: http: targetPort: 80}
				tcpRoute: rules: [{backendPort: 80, matches: []}]
			}
		}
		names: "no field rules.matches"
	}
	unknownMount: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_everyRefused
			res.#Volumes
			spec: {
				volumes: {data: emptyDir: {}, cache: emptyDir: {}}
				container: _everySmallContainer & {volumeMounts: dta: mountPath: "/data"}
			}
		}
		names: "mounts the volume dta, which the component does not have. Its volumes: cache, data."
	}
	mountWithoutVolumes: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_everyRefused
			spec: container: _everySmallContainer & {volumeMounts: data: mountPath: "/data"}
		}
		names: "Its volumes: none."
	}
	for where in ["initContainers", "sidecarContainers"] {
		"unknownMount-\(where)": _everyRefusal & {
			#t: #DeploymentTransformer
			component: {
				_everyRefused
				res.#Volumes
				tr.#InitContainers
				tr.#SidecarContainers
				spec: {
					container: _everySmallContainer
					volumes: data: emptyDir: {}
					(where): [_everySmallContainer & {volumeMounts: dta: mountPath: "/data"}]
				}
			}
			names: "mounts the volume dta, which the component does not have."
		}
		"containerName64-\(where)": _everyRefusal & {
			#t: #DeploymentTransformer
			component: {
				_everyRefused
				tr.#InitContainers
				tr.#SidecarContainers
				spec: {
					container: _everySmallContainer
					(where): [{image: _everySmallContainer.image, name: strings.Repeat("c", 64)}]
				}
			}
			names: "is 64 characters long, at most 63"
		}
	}
	volumeNameTwice: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_everyRefused
			res.#Volumes
			spec: {
				volumes: {a: {name: "x", emptyDir: {}}, b: {name: "x", emptyDir: {}}}
				container: _everySmallContainer & {volumeMounts: x: mountPath: "/data"}
			}
		}
		names: "more than one volume has that name"
	}
	claimTemplateVolume64: _everyRefusal & {
		#t: #StatefulsetTransformer
		component: {
			_limitWorkload
			res.#Volumes
			metadata: {labels: "core.opmodel.dev/workload-type": "stateful"}
			spec: {
				container: _everySmallContainer & {volumeMounts: {}}
				volumes: (strings.Repeat("v", 64)): persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			}
		}
		names: "the volume name vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv is 64 characters long, at most 63"
	}
	claimTemplateStatefulSetName55: _everyRefusal & {
		#t: #StatefulsetTransformer
		component: {
			_limitWorkload
			res.#Volumes
			metadata: {labels: "core.opmodel.dev/workload-type": "stateful", resourceName: strings.Repeat("a", 55)}
			spec: {
				container: _everySmallContainer & {volumeMounts: data: mountPath: "/data"}
				volumes: data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			}
		}
		names: "is 55 characters long, at most 54"
	}
	claimTemplateUnknownMount: _everyRefusal & {
		#t: #StatefulsetTransformer
		component: {
			_limitWorkload
			res.#Volumes
			metadata: {labels: "core.opmodel.dev/workload-type": "stateful"}
			spec: {
				container: _everySmallContainer & {volumeMounts: dta: mountPath: "/data"}
				volumes: data: persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
			}
		}
		names: "mounts the volume dta, which the component does not have. Its volumes: data."
	}
	autoscaledStatefulSetName55: _everyRefusal & {
		#t: #StatefulsetTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "stateful", resourceName: strings.Repeat("a", 55)}
			tr.#Scaling
			spec: {container: _everySmallContainer, scaling: {count: 0, auto: {min: 1, max: 3, metrics: [{type: "cpu", target: averageUtilization: 80}]}}}
		}
		names: "is 55 characters long, at most 54"
	}
	cronJobName53: _everyRefusal & {
		#t: #CronJobTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "scheduled-task", resourceName: strings.Repeat("a", 53)}
			tr.#CronJobConfig
			spec: {container: _everySmallContainer, cronJobConfig: scheduleCron: "0 3 * * *"}
		}
		names: "is 53 characters long, at most 52 are allowed. Set metadata.resourceName on the component"
	}
	jobName64: _everyRefusal & {
		#t: #JobTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "task", resourceName: strings.Repeat("a", 64)}
			spec: container: _everySmallContainer
		}
		names: "is 64 characters long, at most 63"
	}
	statefulSetName55: _everyRefusal & {
		#t: #StatefulsetTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "stateful", resourceName: strings.Repeat("a", 55)}
			spec: container: _everySmallContainer
		}
		names: "is 55 characters long, at most 54 are allowed. Before the first install, set metadata.resourceName on the component to a shorter name. If the application runs, do not only rename it: the claim of each copy carries the StatefulSet name."
	}
	statefulSetName64NoPods: _everyRefusal & {
		#t: #StatefulsetTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "stateful", resourceName: strings.Repeat("a", 64)}
			tr.#Scaling
			spec: {container: _everySmallContainer, scaling: count: 0}
		}
		names: "is 64 characters long, at most 63"
	}
	containerName64: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "stateless"}
			spec: container: {image: _everySmallContainer.image, name: strings.Repeat("c", 64)}
		}
		names: "is 64 characters long, at most 63"
	}
	volumeName64: _everyRefusal & {
		#t: #DeploymentTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "stateless"}
			res.#Volumes
			spec: {container: _everySmallContainer, volumes: (strings.Repeat("v", 64)): emptyDir: {}}
		}
		names: "is 64 characters long, at most 63"
	}
	claimVolumeName64: _everyRefusal & {
		#t: #PVCTransformer
		component: {
			_limitWorkload
			metadata: {labels: "core.opmodel.dev/workload-type": "stateless"}
			res.#Volumes
			spec: {container: _everySmallContainer, volumes: (strings.Repeat("v", 64)): persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}}
		}
		names: "is 64 characters long, at most 63"
	}
}

_limitWorkload: {
	res.#Container
	#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
	metadata: name: "web"
}
