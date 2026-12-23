@if(fixtures)

package transformers

// Each helper is asked directly: a refused value inside a component would fail
// this whole package.

// ---- Restart policy ---------------------------------------------------------

_testServiceRestartAccepted: [
	for p in ["Always", "OnFailure", "Never"]
	if (#ServiceRestartPolicy & p) != _|_ {p},
] & ["Always"]

_testTaskRestartAccepted: [
	for p in ["Always", "OnFailure", "Never"]
	if (#TaskRestartPolicy & p) != _|_ {p},
] & ["OnFailure", "Never"]

// ---- Update strategy: type --------------------------------------------------

_testDeploymentStrategyTypes: [
	for t in ["RollingUpdate", "Recreate", "OnDelete"]
	if (#DeploymentStrategy & {type: t}).type != _|_ {t},
] & ["RollingUpdate", "Recreate"]

_testStatefulSetStrategyTypes: [
	for t in ["RollingUpdate", "Recreate", "OnDelete"]
	if (#StatefulSetStrategy & {type: t}).type != _|_ {t},
] & ["RollingUpdate", "OnDelete"]

_testDaemonSetStrategyTypes: [
	for t in ["RollingUpdate", "Recreate", "OnDelete"]
	if (#DaemonSetStrategy & {type: t}).type != _|_ {t},
] & ["RollingUpdate", "OnDelete"]

// ---- Update strategy: rolling parameters ------------------------------------

_testRollingParams: [
	{maxUnavailable: 1},
	{maxSurge: 1},
	{partition: 1},
]

_testDeploymentRollingParams: [
	for p in _testRollingParams
	if (#DeploymentStrategy & {type: "RollingUpdate", rollingUpdate: p}) != _|_ {p},
] & [{maxUnavailable: 1}, {maxSurge: 1}]

_testStatefulSetRollingParams: [
	for p in _testRollingParams
	if (#StatefulSetStrategy & {type: "RollingUpdate", rollingUpdate: p}) != _|_ {p},
] & [{maxUnavailable: 1}, {partition: 1}]

_testDaemonSetRollingParams: [
	for p in _testRollingParams
	if (#DaemonSetStrategy & {type: "RollingUpdate", rollingUpdate: p}) != _|_ {p},
] & [{maxUnavailable: 1}, {maxSurge: 1}]
