package transformers

import (
	id "opmodel.dev/catalogs/opm/identity"
	k8sautoscalingv2 "opmodel.dev/catalogs/opm/schemas/kubernetes/autoscaling/v2"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
	tr "opmodel.dev/catalogs/opm/traits/v1beta1"
)

// WHY: two transformers, one for each workload type that has replicas. One
// that matched Container and Scaling alone counted the trait as handled on a
// daemon or a task, and made an autoscaler for a Deployment that did not exist.
// Emitting nothing unless `auto` is set is the correctness condition: `output`
// is a list with a comprehension guard, and an empty list yields zero resources.
//
// WHY the container is optional here: required, each of the two would demand
// everything that the Deployment or StatefulSet transformer demands and the
// trait, so it would match only components that the other one matches too. A
// Platform refuses such a pair (ComparablePredicates), and 4.10.0 was refused
// for it. Only the container resource declares the workload type, so the
// required label alone means a container. task vet:platform guards this.

// HPATransformer realizes the `auto` block of #ScalingTrait on a stateless workload.
#HPATransformer: c.#ComponentTransformer & {
	metadata: {
		modulePath:     id.kindPrefix.transformers
		name:           "hpa-transformer"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.transformers)/hpa-transformer@\(id.Version)"
		description:    "Converts a stateless workload's autoscaling spec to a Kubernetes HorizontalPodAutoscaler"

		labels: {
			"core.opmodel.dev/resource-type": "horizontalpodautoscaler"
		}
	}

	requiredLabels: {
		"core.opmodel.dev/workload-type": "stateless"
	}

	optionalResources: {
		(res.#ContainerResource.metadata.fqn): res.#ContainerResource
	}

	requiredTraits: {
		(tr.#ScalingTrait.metadata.fqn): tr.#ScalingTrait
	}

	#transform: (#AutoscalerTransform & {#kind: "Deployment"}).transform
}

// StatefulHPATransformer realizes the `auto` block of #ScalingTrait on a stateful workload.
#StatefulHPATransformer: c.#ComponentTransformer & {
	metadata: {
		modulePath:     id.kindPrefix.transformers
		name:           "stateful-hpa-transformer"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.transformers)/stateful-hpa-transformer@\(id.Version)"
		description:    "Converts a stateful workload's autoscaling spec to a Kubernetes HorizontalPodAutoscaler"

		labels: {
			"core.opmodel.dev/resource-type": "horizontalpodautoscaler"
		}
	}

	requiredLabels: {
		"core.opmodel.dev/workload-type": "stateful"
	}

	optionalResources: {
		(res.#ContainerResource.metadata.fqn): res.#ContainerResource
	}

	requiredTraits: {
		(tr.#ScalingTrait.metadata.fqn): tr.#ScalingTrait
	}

	#transform: (#AutoscalerTransform & {#kind: "StatefulSet"}).transform
}

// #AutoscalerTransform is what both autoscaler transformers render; #kind is
// the kind of the object that is scaled.
#AutoscalerTransform: {
	#kind: "Deployment" | "StatefulSet"

	transform: {
		#component: _ // Unconstrained; validated by matching, not by transform signature
		#context:   c.#TransformerContext

		// MUST be byte-identical to the name the Deployment/StatefulSet
		// transformer rendered, or the HPA silently targets nothing.
		_targetName: #component.#names.resourceName

		output: [
			if #component.spec.scaling != _|_ if #component.spec.scaling.auto != _|_ {
				let _auto = #component.spec.scaling.auto

				k8sautoscalingv2.#HorizontalPodAutoscaler & {
					apiVersion: "autoscaling/v2"
					kind:       "HorizontalPodAutoscaler"
					metadata: {
						name:      _targetName
						namespace: #context.#moduleInstanceMetadata.namespace
						labels:    #context.labels
						if len(#context.componentAnnotations) > 0 {
							annotations: #context.componentAnnotations
						}
					}
					spec: {
						scaleTargetRef: {
							apiVersion: "apps/v1"
							kind:       #kind
							name:       _targetName
						}
						minReplicas: _auto.min
						maxReplicas: _auto.max

						metrics: [for _m in _auto.metrics {
							// "cpu"/"memory" are the two built-in per-pod
							// resource metrics; anything else is a custom
							// per-pod metric addressed by name.
							if _m.type != "custom" {
								type: "Resource"
								resource: {
									name: _m.type
									target: (#ToK8sMetricTarget & {#target: _m.target}).out
								}
							}
							if _m.type == "custom" {
								type: "Pods"
								pods: {
									metric: name: _m.metricName
									target: (#ToK8sPodsMetricTarget & {#target: _m.target}).out
								}
							}
						}]

						if _auto.behavior != _|_ {
							behavior: {
								if _auto.behavior.scaleUp != _|_ {
									scaleUp: _auto.behavior.scaleUp
								}
								if _auto.behavior.scaleDown != _|_ {
									scaleDown: _auto.behavior.scaleDown
								}
							}
						}
					}
				}
			},
		]
	}
}

// #ToK8sMetricTarget maps OPM's #MetricTargetSpec to a Kubernetes MetricTarget.
// The K8s `type` discriminator is implied by which field the author set, so it
// is derived rather than asked for twice.
#ToK8sMetricTarget: {
	#target!: tr.#MetricTargetSpec

	out: {
		if #target.averageUtilization != _|_ if #target.averageValue == _|_ {
			type:               "Utilization"
			averageUtilization: #target.averageUtilization
		}
		if #target.averageUtilization == _|_ if #target.averageValue != _|_ {
			type:         "AverageValue"
			averageValue: #target.averageValue
		}
		if #target.averageUtilization != _|_ if #target.averageValue != _|_ {
			type: error("set one of averageUtilization and averageValue, not both")
		}
	}
}

// #ToK8sPodsMetricTarget maps the target of a custom metric to a Kubernetes
// MetricTarget. Kubernetes takes only an average value for a Pods metric.
#ToK8sPodsMetricTarget: {
	#target!: tr.#MetricTargetSpec

	// WHY: the closed struct refuses averageUtilization and a missing
	// averageValue by name. The trait accepts both, because its schema is
	// shared with cpu and memory, and a narrower one would be a break.
	_accepted: close({averageValue!: string}) & #target

	out: {
		type:         "AverageValue"
		averageValue: _accepted.averageValue
	}
}
