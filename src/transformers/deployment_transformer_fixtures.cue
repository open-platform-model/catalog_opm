@if(fixtures)

package transformers

import (
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

/////////////////////////////////////////////////////////////////
//// Test Data
////
//// Guard idioms, and why they are not plain goldens:
////   - wrong VALUE  -> force resolution with string interpolation or
////     arithmetic. `"\(x)" & "want"` is non-invertible, so it cannot repair
////     the value it is checking. A bare golden `name: "want"` WOULD repair a
////     regression to `x | *y` and pass against broken code.
////   - ABSENT field -> empty comprehension against a one-element list. An
////     unset optional is merely incomplete, which plain `cue vet` accepts;
////     a list-length conflict fails at every vet level.
////   - LEAKED field -> empty comprehension against an empty list.
/////////////////////////////////////////////////////////////////

// Shared stub inputs. Core projects BOTH #moduleInstanceMetadata and
// #componentMetadata at the #transform site (alpha.7, enhancement 0019), so a fixture
// supplies #moduleInstance and #component and never the projections; filling
// them leaves #moduleInstance at `_` and the output never becomes concrete.
// componentLabels therefore resolves to three entries:
// app.kubernetes.io/name=istiod (from #component.metadata.name),
// module-instance.opmodel.dev/name=istio and the container wrapper's required
// core.opmodel.dev/workload-type label.
_testDeployModuleInstance: {
	metadata: {
		name:      "istio"
		namespace: "istio-system"
		fqn:       "opmodel.dev/modules/istio@0.1.0"
		uuid:      "00000000-0000-0000-0000-000000000000"
	}
	#moduleMetadata: version: "0.1.0"
}

_testDeployContext: #runtimeName: "opm-test"

_testDeployContainer: {
	name: "discovery"
	image: {
		repository: "docker.io/istio/pilot"
		tag:        "1.30.3-distroless"
		digest:     ""
	}
}

// ---- Default naming: no metadata.resourceName -> instance-scoped -------------
_testDeployDefaultNameComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: container: _testDeployContainer
}

_testDeployDefaultNameTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployDefaultNameComponent
	#context:        _testDeployContext
}).output

_testDeployDefaultNameResolves: "\(_testDeployDefaultNameTransformer.metadata.name)" & "istio-istiod"

// A component with none of the three new traits must not grow any of their
// output. These are the guards that catch an unguarded passthrough.
_testDeployNoPodAnnotations: [
	if _testDeployDefaultNameTransformer.spec.template.metadata.annotations != _|_ {"leaked"},
] & []

_testDeployNoNodeSelector: [
	if _testDeployDefaultNameTransformer.spec.template.spec.nodeSelector != _|_ {"leaked"},
] & []

_testDeployNoTolerations: [
	if _testDeployDefaultNameTransformer.spec.template.spec.tolerations != _|_ {"leaked"},
] & []

_testDeployNoPriorityClass: [
	if _testDeployDefaultNameTransformer.spec.template.spec.priorityClassName != _|_ {"leaked"},
] & []

// ---- Exact name + pod metadata + scheduling ---------------------------------
// Mirrors the live istiod Deployment on an ambient mesh: the workload renders
// unprefixed, `istio.io/dataplane-mode: none` is a POD label (it must never
// reach the immutable selector), and the prometheus annotations are pod-only.
_testDeployExactComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#PodMetadata
	tr.#PodScheduling

	metadata: {
		name:         "istiod"
		resourceName: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		podMetadata: {
			labels: {
				"sidecar.istio.io/inject": "false"
				"istio.io/dataplane-mode": "none"
			}
			annotations: {
				"prometheus.io/scrape": "true"
				"prometheus.io/port":   "15014"
			}
		}
		podScheduling: {
			nodeSelector: "kubernetes.io/os": "linux"
			tolerations: [{key: "cni.istio.io/not-ready", operator: "Exists"}]
			priorityClassName: "system-node-critical"
		}
	}
}

_testDeployExactTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployExactComponent
	#context:        _testDeployContext
}).output

_testDeployExactNameResolves: "\(_testDeployExactTransformer.metadata.name)" & "istiod"

// The whole point of #PodMetadata: pod labels grow, the SELECTOR does not.
// Arithmetic on the lengths is non-invertible, so a leak into the selector
// cannot be repaired by the assertion.
_testDeploySelectorStaysThree: (len(_testDeployExactTransformer.spec.selector.matchLabels) + 0) & 3
_testDeployPodLabelsAreFive:   (len(_testDeployExactTransformer.spec.template.metadata.labels) + 0) & 5

_testDeployPodLabelPresent: [
	if _testDeployExactTransformer.spec.template.metadata.labels["istio.io/dataplane-mode"] != _|_ {
		_testDeployExactTransformer.spec.template.metadata.labels["istio.io/dataplane-mode"]
	},
] & ["none"]

// ...and that label must NOT have reached the selector.
_testDeploySelectorUnpolluted: [
	if _testDeployExactTransformer.spec.selector.matchLabels["istio.io/dataplane-mode"] != _|_ {"leaked"},
] & []

_testDeployPodAnnotationPresent: [
	if _testDeployExactTransformer.spec.template.metadata.annotations["prometheus.io/port"] != _|_ {
		_testDeployExactTransformer.spec.template.metadata.annotations["prometheus.io/port"]
	},
] & ["15014"]

_testDeployNodeSelectorPresent: [
	if _testDeployExactTransformer.spec.template.spec.nodeSelector["kubernetes.io/os"] != _|_ {
		_testDeployExactTransformer.spec.template.spec.nodeSelector["kubernetes.io/os"]
	},
] & ["linux"]

_testDeployTolerationPresent: [
	if _testDeployExactTransformer.spec.template.spec.tolerations != _|_ {
		_testDeployExactTransformer.spec.template.spec.tolerations[0].key
	},
] & ["cni.istio.io/not-ready"]

_testDeployPriorityClassPresent: [
	if _testDeployExactTransformer.spec.template.spec.priorityClassName != _|_ {
		_testDeployExactTransformer.spec.template.spec.priorityClassName
	},
] & ["system-node-critical"]

// ---- Update strategy: declared value must reach spec.strategy ---------------
//
// Regression guard for a bug that shipped silently through alpha.8: the
// extraction was spelled `_updateStrategy: *null | { if ... }`, whose marked
// default always won, so `strategy` was omitted from EVERY Deployment. No test
// caught it because every module in the fleet declared RollingUpdate, which is
// also the Kubernetes default — the omission was invisible until a module asked
// for Recreate and silently got a rolling update instead.
//
// Recreate rather than RollingUpdate on purpose: it is the value that differs
// from the Kubernetes default, so this fails if the field is dropped again.
_testDeployRecreateComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#UpdateStrategy

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		updateStrategy: type: "Recreate"
	}
}

_testDeployRecreateTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployRecreateComponent
	#context:        _testDeployContext
}).output

// ABSENT-field guard, NOT the interpolation idiom. The failure mode being
// guarded is an omitted `strategy`, and `"\(...spec.strategy.type)" & "Recreate"`
// does NOT catch that: with the field absent the interpolation is merely
// incomplete, which plain `cue vet` accepts — verified by reintroducing the bug
// and watching vet still exit 0. The one-element-list form conflicts on length
// instead, which fails at every vet level (see the idiom notes above).
//
// This doubles as the wrong-value guard: a strategy that renders with the wrong
// type produces ["RollingUpdate"], which also conflicts.
_testDeployRecreatePresent: [
	if _testDeployRecreateTransformer.spec.strategy != _|_ {
		_testDeployRecreateTransformer.spec.strategy.type
	},
] & ["Recreate"]

// ABSENT-field guard: Recreate must not carry a rollingUpdate block.
_testDeployRecreateHasNoRollingUpdate: [
	if _testDeployRecreateTransformer.spec.strategy.rollingUpdate != _|_ {"leaked"},
] & []

// ...and a component that declares no strategy must not grow one.
_testDeployNoStrategyLeak: [
	if _testDeployDefaultNameTransformer.spec.strategy != _|_ {"leaked"},
] & []

// ---- Update strategy: omitted rollingUpdate params must not fail ------------
//
// Regression guard for the sibling of the alpha.8 bug above: the extraction
// dereferenced `spec.updateStrategy.rollingUpdate` unguarded whenever type was
// RollingUpdate, but #UpdateStrategySchema leaves the substruct optional — so
// a schema-legal `updateStrategy: type: "RollingUpdate"` with no parameters
// failed the whole transform with an empty disjunction (first hit by the
// library's web_app flow fixture during the core-v2 retarget).
_testDeployRollingDefaultsComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#UpdateStrategy

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		updateStrategy: type: "RollingUpdate"
	}
}

_testDeployRollingDefaultsTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployRollingDefaultsComponent
	#context:        _testDeployContext
}).output

// The strategy is emitted with its type...
_testDeployRollingDefaultsPresent: [
	if _testDeployRollingDefaultsTransformer.spec.strategy != _|_ {
		_testDeployRollingDefaultsTransformer.spec.strategy.type
	},
] & ["RollingUpdate"]

// ...and no rollingUpdate block is invented for the omitted substruct —
// Kubernetes applies its own maxSurge/maxUnavailable defaults.
_testDeployRollingDefaultsNoParams: [
	if _testDeployRollingDefaultsTransformer.spec.strategy.rollingUpdate != _|_ {"leaked"},
] & []

// ---- Pod-level seccomp profile alone ----------------------------------------
// The trait sets ONLY a seccomp profile, no other pod-level field, so the
// pod-level presence guard itself is under test: if it does not name
// seccompProfile, no pod securityContext renders at all.
_testDeploySeccompComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#SecurityContext

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: {
			_testDeployContainer
			securityContext: seccompProfile: type: "RuntimeDefault"
		}
		securityContext: seccompProfile: type: "RuntimeDefault"
	}
}

_testDeploySeccompTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeploySeccompComponent
	#context:        _testDeployContext
}).output

_testDeploySeccompPodProfile: [
	if _testDeploySeccompTransformer.spec.template.spec.securityContext.seccompProfile != _|_ {
		_testDeploySeccompTransformer.spec.template.spec.securityContext.seccompProfile.type
	},
] & ["RuntimeDefault"]

_testDeploySeccompPodNoLocalhostProfile: [
	if _testDeploySeccompTransformer.spec.template.spec.securityContext.seccompProfile.localhostProfile != _|_ {"leaked"},
] & []

// The container-level profile renders on the container.
_testDeploySeccompContainerProfile: [
	if _testDeploySeccompTransformer.spec.template.spec.containers[0].securityContext.seccompProfile != _|_ {
		_testDeploySeccompTransformer.spec.template.spec.containers[0].securityContext.seccompProfile.type
	},
] & ["RuntimeDefault"]

// ---- Pod-level seccomp profile beside the other pod-level fields -----------
// Adding seccompProfile must not drop any field the pod block already renders.
_testDeploySeccompMixedComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#SecurityContext

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		securityContext: {
			runAsNonRoot: true
			runAsUser:    1337
			runAsGroup:   1337
			fsGroup:      1337
			supplementalGroups: [2000]
			seccompProfile: type: "RuntimeDefault"
		}
	}
}

_testDeploySeccompMixedTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeploySeccompMixedComponent
	#context:        _testDeployContext
}).output

// Field count is arithmetic, so a dropped or leaked field cannot be absorbed;
// the list guard pins each value.
_testDeploySeccompMixedFieldCount: (len(_testDeploySeccompMixedTransformer.spec.template.spec.securityContext) + 0) & 6
_testDeploySeccompMixedValues: [
	if _testDeploySeccompMixedTransformer.spec.template.spec.securityContext != _|_ {
		let S = _testDeploySeccompMixedTransformer.spec.template.spec.securityContext
		"\(S.runAsNonRoot)|\(S.runAsUser)|\(S.runAsGroup)|\(S.fsGroup)|\(S.supplementalGroups[0])|\(S.seccompProfile.type)"
	},
] & ["true|1337|1337|1337|2000|RuntimeDefault"]

// ---- Pod-level security context without a seccomp profile ----------------
// The pod securityContext renders (runAsNonRoot is set), so the absence check
// below is not vacuous: a seccompProfile rendered unconditionally fails it.
_testDeployNoSeccompComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#SecurityContext

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		securityContext: runAsNonRoot: true
	}
}

_testDeployNoSeccompTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployNoSeccompComponent
	#context:        _testDeployContext
}).output

_testDeployNoSeccompPodRunAsNonRoot: [
	if _testDeployNoSeccompTransformer.spec.template.spec.securityContext.runAsNonRoot != _|_ {"rendered"},
] & ["rendered"]

_testDeployNoSeccompPodProfileAbsent: [
	if _testDeployNoSeccompTransformer.spec.template.spec.securityContext.seccompProfile != _|_ {"leaked"},
] & []

// ---- Host namespaces: on renders, off renders nothing ---------------------
// The stateless blueprint gives every component the two fields with the value
// false, so an unguarded copy would add both to every Deployment.
_testDeployHostOnComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#HostPID
	tr.#HostIPC

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		hostPid:   true
		hostIpc:   true
	}
}

_testDeployHostOnTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployHostOnComponent
	#context:        _testDeployContext
}).output

_testDeployHostOnValues: [
	if _testDeployHostOnTransformer.spec.template.spec.hostPID != _|_ {"hostPID \(_testDeployHostOnTransformer.spec.template.spec.hostPID)"},
	if _testDeployHostOnTransformer.spec.template.spec.hostIPC != _|_ {"hostIPC \(_testDeployHostOnTransformer.spec.template.spec.hostIPC)"},
] & ["hostPID true", "hostIPC true"]

_testDeployHostOffComponent: {
	#instance: {name: "istio", namespace: "istio-system", uuid: "00000000-0000-0000-0000-000000000000"}

	res.#Container
	tr.#HostPID
	tr.#HostIPC

	metadata: {
		name: "istiod"
		labels: "core.opmodel.dev/workload-type": "stateless"
	}

	spec: {
		container: _testDeployContainer
		hostPid:   false
		hostIpc:   false
	}
}

_testDeployHostOffTransformer: (#DeploymentTransformer.#transform & {
	#moduleInstance: _testDeployModuleInstance
	#component:      _testDeployHostOffComponent
	#context:        _testDeployContext
}).output

_testDeployHostOffAbsent: [
	if _testDeployHostOffTransformer.spec.template.spec.hostPID != _|_ {"hostPID"},
	if _testDeployHostOffTransformer.spec.template.spec.hostIPC != _|_ {"hostIPC"},
] & []
