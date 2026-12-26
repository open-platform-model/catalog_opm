@if(fixtures)

package transformers

import (
	"list"

	bp "opmodel.dev/catalogs/opm/blueprints/v1beta2"
)

// A blueprint lists every trait that its component wrapper attaches, and no
// other one.
_blueprintPairs: {
	stateless: {wrapper: bp.#StatelessWorkload, blueprint: bp.#StatelessWorkloadBlueprint}
	stateful: {wrapper: bp.#StatefulWorkload, blueprint: bp.#StatefulWorkloadBlueprint}
	daemon: {wrapper: bp.#DaemonWorkload, blueprint: bp.#DaemonWorkloadBlueprint}
	task: {wrapper: bp.#TaskWorkload, blueprint: bp.#TaskWorkloadBlueprint}
	scheduledTask: {wrapper: bp.#ScheduledTaskWorkload, blueprint: bp.#ScheduledTaskWorkloadBlueprint}
}
_testBlueprintTraitsConcrete: [for name, p in _blueprintPairs {
	"\(name)": list.SortStrings([for t in p.blueprint.composedTraits {t.metadata.fqn}])
}] & [for name, p in _blueprintPairs {
	"\(name)": list.SortStrings([for fqn, _ in p.wrapper.#traits {fqn}])
}]
