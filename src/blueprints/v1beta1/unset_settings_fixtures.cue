@if(fixtures)

package v1beta1

// Each blueprint takes a container alone. The kernel refuses a component that
// holds an open value, so every composed trait with one needs a default in the
// wrapper. The comprehensions force resolution, as in the stateless fixtures.

_testUnset: {
	stateless: #StatelessWorkload & {metadata: name: "web", spec: statelessWorkload: container: _testStatelessContainer}
	stateful: #StatefulWorkload & {metadata: name: "web", spec: statefulWorkload: container: _testStatelessContainer}
	daemon: #DaemonWorkload & {metadata: name: "web", spec: daemonWorkload: container: _testStatelessContainer}
	task: #TaskWorkload & {metadata: name: "web", spec: taskWorkload: container: _testStatelessContainer}
	scheduledTask: #ScheduledTaskWorkload & {metadata: name: "web", spec: scheduledTaskWorkload: {
		container: _testStatelessContainer
		cronJobConfig: scheduleCron: "0 * * * *"
	}}
}

_testUnsetReplicas: [
	for k in ["stateless", "stateful"] if "\(_testUnset[k].spec.scaling.count)" != _|_ {"\(k) \(_testUnset[k].spec.scaling.count)"},
] & ["stateless 1", "stateful 1"]

_testUnsetRestartPolicy: [
	for k, w in _testUnset if "\(w.spec.restartPolicy)" != _|_ {"\(k) \(w.spec.restartPolicy)"},
] & ["stateless Always", "stateful Always", "daemon Always", "task OnFailure", "scheduledTask OnFailure"]

_testUnsetUpdateStrategy: [
	for k in ["stateless", "stateful", "daemon"] if "\(_testUnset[k].spec.updateStrategy.type)" != _|_ {"\(k) \(_testUnset[k].spec.updateStrategy.type)"},
] & ["stateless RollingUpdate", "stateful RollingUpdate", "daemon RollingUpdate"]

// A value that the module sets wins over each default.
_testSetWins: {
	stateless: #StatelessWorkload & {metadata: name: "web", spec: statelessWorkload: {
		container: _testStatelessContainer
		scaling: count:       3
		updateStrategy: type: "Recreate"
	}}
	stateful: #StatefulWorkload & {metadata: name: "web", spec: statefulWorkload: {
		container: _testStatelessContainer
		scaling: count: 0
		updateStrategy: {type: "RollingUpdate", rollingUpdate: partition: 1}
	}}
	daemon: #DaemonWorkload & {metadata: name: "web", spec: daemonWorkload: {
		container: _testStatelessContainer
		updateStrategy: type: "OnDelete"
	}}
	task: #TaskWorkload & {metadata: name: "web", spec: taskWorkload: {
		container:     _testStatelessContainer
		restartPolicy: "Never"
	}}
}
_testSetWinsValues: [
	if _testSetWins.stateless.spec.scaling.count == 3 {"count 3"},
	if _testSetWins.stateless.spec.updateStrategy.type == "Recreate" {"Recreate"},
	if _testSetWins.stateful.spec.scaling.count == 0 {"count 0"},
	if _testSetWins.stateful.spec.updateStrategy.rollingUpdate.partition == 1 {"partition 1"},
	if _testSetWins.daemon.spec.updateStrategy.type == "OnDelete" {"OnDelete"},
	if _testSetWins.task.spec.restartPolicy == "Never" {"Never"},
] & ["count 3", "Recreate", "count 0", "partition 1", "OnDelete", "Never"]
