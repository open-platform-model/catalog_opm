@if(fixtures)

package transformers

import (
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// The security context of a container is its own plus what the pod level has on
// containers only, never a mix that Kubernetes refuses; a mount finds its
// volume by either name.

_testMixContainer: {
	name: "c"
	image: {repository: "nginx", tag: "1.27", digest: ""}
}

// _testMix converts one container under one pod level, as main, sidecar and
// init container, which share one converter.
_testMix: {
	#pod: {...}
	#own: res.#SecurityContextSchema
	out: [
		(#ToK8sContainer & {"in": _testMixContainer & {securityContext: #own}, pod: #pod}).out.securityContext,
		for c in (#ToK8sContainers & {"in": [
			_testMixContainer & {name: "side", securityContext: #own},
			_testMixContainer & {name: "init", securityContext: #own},
		], pod: #pod
		}).out {c.securityContext},
	]
}

_testMixCases: {
	podForbidsOwnPrivileged: _testMix & {#pod: allowPrivilegeEscalation: false, #own: privileged: true}
	podForbidsOwnAdmin: _testMix & {#pod: allowPrivilegeEscalation: false, #own: capabilities: add: ["SYS_ADMIN"]}
	podForbidsOwnCapAdmin: _testMix & {#pod: allowPrivilegeEscalation: false, #own: capabilities: add: ["CAP_SYS_ADMIN"]}
	podPrivilegedOwnForbids: _testMix & {#pod: privileged: true, #own: allowPrivilegeEscalation: false}
	podAdminOwnForbids: _testMix & {#pod: capabilities: {add: ["SYS_ADMIN", "NET_ADMIN"], drop: ["ALL"]}, #own: allowPrivilegeEscalation: false}
	podBoth: _testMix & {#pod: {privileged: true, allowPrivilegeEscalation: false}, #own: runAsUser: 1}
	podForbidsOwnPlain: _testMix & {#pod: allowPrivilegeEscalation: false, #own: privileged: false}
}

_testMix_podForbidsOwnPrivileged: [for s in _testMixCases.podForbidsOwnPrivileged.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {["privileged=true"]}]
_testMix_podForbidsOwnAdmin: [for s in _testMixCases.podForbidsOwnAdmin.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {[]}]
_testMix_podForbidsOwnCapAdmin: [for s in _testMixCases.podForbidsOwnCapAdmin.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {[]}]
_testMix_podPrivilegedOwnForbids: [for s in _testMixCases.podPrivilegedOwnForbids.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {["allowPrivilegeEscalation=false"]}]
_testMix_podAdminOwnForbids: [for s in _testMixCases.podAdminOwnForbids.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {["allowPrivilegeEscalation=false"]}]
_testMix_podBoth: [for s in _testMixCases.podBoth.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {["privileged=true"]}]
_testMix_podForbidsOwnPlain: [for s in _testMixCases.podForbidsOwnPlain.out {[
	for k in ["privileged", "allowPrivilegeEscalation"] if s[k] != _|_ {"\(k)=\(s[k])"},
]}] & [for _ in [1, 2, 3] {["privileged=false", "allowPrivilegeEscalation=false"]}]
_testMixAdminCaps: [for s in _testMixCases.podAdminOwnForbids.out {[s.capabilities.add, s.capabilities.drop]}] & [for _ in [1, 2, 3] {[["NET_ADMIN"], ["ALL"]]}]

_testMixEmpty: (#ToK8sContainer & {"in": _testMixContainer & {securityContext: {}}}).out
_testMixEmptyKept: [if _testMixEmpty.securityContext != _|_ {len(_testMixEmpty.securityContext)}] & [0]

_testMountNames: (#ToK8sContainer & {
	"in": _testMixContainer & {volumeMounts: {
		byKey: {name: "tmp", mountPath: "/key", readOnly: false, emptyDir: {}}
		byName: {name: "scratch", mountPath: "/name", readOnly: false, emptyDir: {}}
	}}
	volumes: tmp: {name: "scratch", readOnly: false, emptyDir: {}}
}).out
_testMountNamesAreKeys: [for m in _testMountNames.volumeMounts {m.name}] & ["tmp", "tmp"]
_testMountVolumeName: [for v in (#ToK8sVolumes & {"in": tmp: {name: "scratch", readOnly: false, emptyDir: {}}}).out {v.name}] & ["tmp"]

// automountToken: true is the Kubernetes default and is not written.
_testAutomount: [for v in [true, false] {
	let _out = (#PodIdentityFields & {#comp: spec: workloadIdentity: {name: "app", automountToken: v}}).out
	[if _out.automountServiceAccountToken != _|_ {_out.automountServiceAccountToken}]
}] & [[], [false]]
