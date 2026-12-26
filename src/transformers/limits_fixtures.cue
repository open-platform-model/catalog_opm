@if(fixtures)

package transformers

import (
	"strings"

	res "opmodel.dev/catalogs/opm/resources/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

// The longest names that still render. The first longer ones are refusals in
// #Refused of every_field_fixtures.cue.

_limitContainer: {
	name: strings.Repeat("c", 63)
	image: {repository: "nginx", tag: "1", digest: ""}
}

_testLimitCronJob: (#CronJobTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		tr.#CronJobConfig
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", resourceName: strings.Repeat("a", 52), labels: "core.opmodel.dev/workload-type": "scheduled-task"}
		spec: {container: _limitContainer, cronJobConfig: scheduleCron: "0 3 * * *"}
	}
}).output
_testLimitCronJobConcrete: _testLimitCronJob.metadata.name & strings.Repeat("a", 52)

_testLimitJob: (#JobTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", resourceName: strings.Repeat("a", 63), labels: "core.opmodel.dev/workload-type": "task"}
		spec: container: _limitContainer
	}
}).output
_testLimitJobConcrete: _testLimitJob.metadata.name & strings.Repeat("a", 63)

_testLimitStatefulSet: (#StatefulsetTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		res.#Volumes
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", resourceName: strings.Repeat("a", 54), labels: "core.opmodel.dev/workload-type": "stateful"}
		spec: {
			container: _limitContainer
			volumes: (strings.Repeat("v", 63)): emptyDir: {}
		}
	}
}).output
_testLimitStatefulSetConcrete: [_testLimitStatefulSet.metadata.name, _testLimitStatefulSet.spec.template.spec.volumes[0].name] & [strings.Repeat("a", 54), strings.Repeat("v", 63)]

_testLimitClaim: (#PVCTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Volumes
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: name: "web"
		spec: volumes: (strings.Repeat("v", 63)): persistentClaim: {size: "1Gi", accessMode: "ReadWriteOnce", storageClass: "standard"}
	}
}).output
_testLimitClaimConcrete: _testLimitClaim[0].metadata.labels["volume.opmodel.dev/name"] & strings.Repeat("v", 63)

// Without pods, only the object name counts.
_testLimitStatefulSetNoPods: (#StatefulsetTransformer.#transform & {
	#moduleInstance: _everyInstance
	#context: #runtimeName: "opm-test"
	#component: {
		res.#Container
		tr.#Scaling
		#instance: {name: "shop", namespace: "apps", uuid: "00000000-0000-0000-0000-000000000000"}
		metadata: {name: "web", resourceName: strings.Repeat("a", 63), labels: "core.opmodel.dev/workload-type": "stateful"}
		spec: {container: _limitContainer, scaling: count: 0}
	}
}).output
_testLimitStatefulSetNoPodsConcrete: _testLimitStatefulSetNoPods.metadata.name & strings.Repeat("a", 63)
