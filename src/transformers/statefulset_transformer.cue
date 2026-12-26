package transformers

import (
	id "opmodel.dev/catalogs/opm/identity"
	"list"
	k8sappsv1 "opmodel.dev/catalogs/opm/schemas/kubernetes/apps/v1"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

// StatefulsetTransformer converts stateful workload components to Kubernetes StatefulSets
#StatefulsetTransformer: c.#ComponentTransformer & {
	metadata: {
		modulePath:     id.kindPrefix.transformers
		name:           "statefulset-transformer"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.transformers)/statefulset-transformer@\(id.Version)"
		description:    "Converts stateful workload components to Kubernetes StatefulSets"

		labels: {
			"core.opmodel.dev/workload-type": "stateful"
			"core.opmodel.dev/resource-type": "statefulset"
		}
	}

	// Required label to match stateful workloads
	requiredLabels: {
		"core.opmodel.dev/workload-type": "stateful"
	}

	// Required resources - Container MUST be present
	requiredResources: {
		(res.#ContainerResource.metadata.fqn): res.#ContainerResource
	}

	// Optional resources
	optionalResources: {
		(res.#VolumesResource.metadata.fqn): res.#VolumesResource
	}

	// No required traits
	requiredTraits: {}

	// Optional traits that enhance statefulset behavior
	optionalTraits: {
		(tr.#ScalingTrait.metadata.fqn):           tr.#ScalingTrait
		(tr.#RestartPolicyTrait.metadata.fqn):     tr.#RestartPolicyTrait
		(tr.#UpdateStrategyTrait.metadata.fqn):    tr.#UpdateStrategyTrait
		(tr.#SidecarContainersTrait.metadata.fqn): tr.#SidecarContainersTrait
		(tr.#InitContainersTrait.metadata.fqn):    tr.#InitContainersTrait
		(tr.#HostNetworkTrait.metadata.fqn):       tr.#HostNetworkTrait
		(tr.#SecurityContextTrait.metadata.fqn):   tr.#SecurityContextTrait
		(tr.#RuntimeClassTrait.metadata.fqn):      tr.#RuntimeClassTrait
		(tr.#WorkloadIdentityTrait.metadata.fqn):  tr.#WorkloadIdentityTrait
		(tr.#ImagePullSecretsTrait.metadata.fqn):  tr.#ImagePullSecretsTrait
		(tr.#HostPIDTrait.metadata.fqn):           tr.#HostPIDTrait
		(tr.#HostIPCTrait.metadata.fqn):           tr.#HostIPCTrait
		(tr.#GracefulShutdownTrait.metadata.fqn):  tr.#GracefulShutdownTrait
		(tr.#PodSchedulingTrait.metadata.fqn):     tr.#PodSchedulingTrait
		(tr.#PodMetadataTrait.metadata.fqn):       tr.#PodMetadataTrait
		(tr.#NetworkPolicyTrait.metadata.fqn):     tr.#NetworkPolicyTrait
		(tr.#ExposeTrait.metadata.fqn):            tr.#ExposeTrait
	}

	#transform: {
		#component: _ // Unconstrained; validated by matching, not by transform signature
		#context:   c.#TransformerContext

		// Extract required Container resource
		_container: #component.spec.container

		// Apply defaults for optional traits (defaults inlined post-014).
		// When `auto` is set the HPA owns the replica count. Emitting
		// `replicas` too would put this transformer and the autoscaler in a
		// permanent server-side-apply tug-of-war on every reconcile, so the
		// field is omitted entirely (see _hasAuto below).
		_hasAuto: #component.spec.scaling != _|_ && #component.spec.scaling.auto != _|_

		_scalingCount: int | *1
		if #component.spec.scaling != _|_ if #component.spec.scaling.auto == _|_ {
			_scalingCount: #component.spec.scaling.count
		}

		_restartPolicy: string | *"Always"
		if #component.spec.restartPolicy != _|_ {
			_restartPolicy: #component.spec.restartPolicy
		}

		// WHY: ⚠ THE GUARD MUST BE A SEPARATE ASSIGNMENT, not an `if` nested inside
		// the second disjunct — see the long note on the identical block in
		// deployment_transformer.cue. In short: the nested form resolved to
		// `null` for every component, so `updateStrategy` was never emitted on
		// any StatefulSet, and a module asking for OnDelete or Recreate got a
		// silent RollingUpdate instead.
		// The rollingUpdate reference carries its own existence conjunct:
		// #UpdateStrategySchema leaves the substruct optional under
		// RollingUpdate, and an unguarded dereference of the omitted field
		// fails the whole guarded struct — a schema-legal component must
		// render, with Kubernetes applying its own rolling defaults.

		// Extract update strategy with defaults.
		_updateStrategy: *null | {...}
		if #component.spec.updateStrategy != _|_ {
			_updateStrategy: {
				type: #component.spec.updateStrategy.type
				if #component.spec.updateStrategy.type == "RollingUpdate" &&
					#component.spec.updateStrategy.rollingUpdate != _|_ {
					rollingUpdate: #component.spec.updateStrategy.rollingUpdate
				}
			}
		}

		_volumes: [if #component.spec.volumes != _|_ {#component.spec.volumes}, {}][0]

		// The settings of the pod security context that Kubernetes has on
		// containers only; each container takes the ones it does not set.
		_podSecurity: [if #component.spec.securityContext != _|_ {#component.spec.securityContext}, {}][0]

		// Build main container: base conversion via helper, unified with trait fields
		_mainContainer: (#ToK8sContainer & {"in": _container, pod: _podSecurity, volumes: _volumes}).out

		// Build container list (main container + optional sidecars)
		_sidecarContainers: [...] | *[]
		if #component.spec.sidecarContainers != _|_ {
			_sidecarContainers: #component.spec.sidecarContainers
		}

		// Extract init containers with defaults
		_initContainers: [...] | *[]
		if #component.spec.initContainers != _|_ {
			_initContainers: #component.spec.initContainers
		}

		// The volumes that become claim templates, one claim for each copy.
		_ownDisks: (#OwnDisks & {#comp: #component}).out

		// A StatefulSet without pods needs no room for their labels, see #FitName.
		// With an autoscaler the count here stays at its default of 1.
		_nameLimit: [if _scalingCount > 0 {54}, 63][0]

		// Build StatefulSet resource
		output: k8sappsv1.#StatefulSet & {
			apiVersion: "apps/v1"
			kind:       "StatefulSet"
			metadata: {
				name: (#FitName & {#what: "StatefulSet", #name: #component.#names.resourceName, #limit: _nameLimit, #hint: #LongStatefulSetNameHint}).out
				namespace: #context.#moduleInstanceMetadata.namespace
				labels:    #context.labels
				// Include component annotations if present
				if len(#context.componentAnnotations) > 0 {
					annotations: #context.componentAnnotations
				}
			}
			spec: {
				// WHY: Deliberately NOT metadata.name. serviceName is a cross-object
				// reference to the governing Service (enhancement 0019; carve-out 3 in docs/name-constraints.md), whose one
				// authoritative name is expose.name, and an author may set that apart from
				// the workload's resourceName. The read goes through #ServiceName so it
				// stays byte-identical to the Service transformer's, including the fallback
				// for a component compiled against a build whose expose.name was optional.

				// The governing Service's name: #ServiceName when #Expose is
				// attached, else the component's own short DNS name (a
				// default-named headless Service). See docs/name-constraints.md.
				serviceName: [
					if #component.spec.expose != _|_ {(#ServiceName & {#comp: #component}).out},
					#component.#names.dns.short,
				][0]
				if !_hasAuto {
					replicas: _scalingCount
				}
				selector: matchLabels: #context.componentLabels
				template: {
					metadata: (#PodTemplateMetadata & {
						#comp:   #component
						#labels: #context.componentLabels
					}).out
					spec: {
						(#PodSchedulingFields & {#comp: #component}).out

						_convertedSidecars: (#ToK8sContainers & {"in": _sidecarContainers, pod: _podSecurity, volumes: _volumes}).out
						containers: list.Concat([[_mainContainer], _convertedSidecars])

						if len(_initContainers) > 0 {
							initContainers: (#ToK8sContainers & {"in": _initContainers, pod: _podSecurity, volumes: _volumes}).out
						}

						restartPolicy: _restartPolicy & #ServiceRestartPolicy

						// The named RuntimeClass must already exist in the cluster;
						// this only references it.
						if #component.spec.runtimeClass != _|_ {
							runtimeClassName: #component.spec.runtimeClass
						}

						if #component.spec.hostNetwork != _|_ {
							hostNetwork: #component.spec.hostNetwork
						}

						if #component.spec.hostPid != _|_ {
							hostPID: #component.spec.hostPid
						}

						if #component.spec.hostIpc != _|_ {
							hostIPC: #component.spec.hostIpc
						}

						(#PodSecurityFields & {#comp: #component, #containers: list.Concat([[_container], _sidecarContainers, _initContainers])}).out

						(#PodIdentityFields & {#comp: #component}).out

						// Image pull secrets: pod-level registry credentials
						if #component.spec.imagePullSecrets != _|_ {
							imagePullSecrets: #component.spec.imagePullSecrets
						}

						// Volumes: convert OPM volume specs to Kubernetes volume specs.
						// A volume with a claim template is not listed here: the
						// StatefulSet controller adds it to each pod.
						if #component.spec.volumes != _|_ {
							let _all = (#ToK8sVolumes & {"in": #component.spec.volumes, #instancePrefix: "\(#context.#moduleInstanceMetadata.name)-\(#context.#componentMetadata.name)"}).out
							let _pod = [for v in _all if _ownDisks[v.name] == _|_ {v}]
							if len(_pod) > 0 || len(_ownDisks) == 0 {
								volumes: _pod
							}
						}

						// Graceful shutdown: pod-level termination grace period
						if #component.spec.gracefulShutdown != _|_ {
							terminationGracePeriodSeconds: #component.spec.gracefulShutdown.terminationGracePeriodSeconds
						}
					}
				}

				// WHY these labels and no others: Kubernetes refuses every later
				// change of a claim template. So no module or catalog version, no
				// managed-by (the cli and the controller differ), no instance UUID
				// (it moves with the module path) and no annotation. No retention
				// policy either: the Kubernetes default keeps the claims. The order
				// is by key: Kubernetes compares the list in order.
				if len(_ownDisks) > 0 {
					volumeClaimTemplates: [for key in list.SortStrings([for k, _ in _ownDisks {k}]) let claim = _ownDisks[key] {
						metadata: {
							// The key, as the mounts and the pod volumes are named.
							name: key
							labels: {
								"app.kubernetes.io/name":           #context.#componentMetadata.name
								"module-instance.opmodel.dev/name": #context.#moduleInstanceMetadata.name
								"volume.opmodel.dev/name":          key
							}
						}
						spec: {
							accessModes: [claim.accessMode]
							resources: requests: storage: claim.size
							if claim.storageClass != _|_ {
								storageClassName: claim.storageClass
							}
						}
					}]
				}

				if _updateStrategy != null {
					updateStrategy: _updateStrategy & #StatefulSetStrategy
				}
			}
		}
	}
}
