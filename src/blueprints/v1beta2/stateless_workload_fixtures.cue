@if(fixtures)

package v1beta2

import (
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)

_testStatelessContainer: {
	name: "web"
	image: {repository: "nginx", tag: "1.29"}
}

// The pod security settings of the blueprint reach the flat fields the
// Deployment transformer reads.
_testStatelessSecurity: #StatelessWorkload & {
	metadata: name: "web"
	spec: statelessWorkload: {
		container: _testStatelessContainer
		securityContext: {
			runAsNonRoot: true
			seccompProfile: type: "RuntimeDefault"
		}
		hostPid: true
		hostIpc: true
	}
}

// A comprehension forces resolution: plain `cue vet` accepts a guard that
// stays incomplete, but not a list of another length.
_testStatelessSecurityContextCopied: [
	if _testStatelessSecurity.spec.securityContext.runAsNonRoot != _|_ {"runAsNonRoot"},
	if _testStatelessSecurity.spec.securityContext.seccompProfile != _|_ {"seccompProfile"},
] & ["runAsNonRoot", "seccompProfile"]
_testStatelessHostPidCopied: [if _testStatelessSecurity.spec.hostPid != _|_ {"\(_testStatelessSecurity.spec.hostPid)"}] & ["true"]
_testStatelessHostIpcCopied: [if _testStatelessSecurity.spec.hostIpc != _|_ {"\(_testStatelessSecurity.spec.hostIpc)"}] & ["true"]

// With nothing set, the two host settings are concrete and off. The kernel
// refuses a component with an open `bool`, so a missing default would break
// every module that uses this blueprint.
_testStatelessPlain: #StatelessWorkload & {
	metadata: name: "web"
	spec: statelessWorkload: container: _testStatelessContainer
}
_testStatelessHostPidOff: [if _testStatelessPlain.spec.hostPid != _|_ {"\(_testStatelessPlain.spec.hostPid)"}] & ["false"]
_testStatelessHostIpcOff: [if _testStatelessPlain.spec.hostIpc != _|_ {"\(_testStatelessPlain.spec.hostIpc)"}] & ["false"]
_testStatelessNoSecurityContext: [
	if _testStatelessPlain.spec.securityContext.runAsNonRoot != _|_ {"leaked"},
] & []

// The separate traits still attach beside the blueprint.
_testStatelessSeparateTraits: #StatelessWorkload & {
	tr.#SecurityContext
	tr.#HostPID

	metadata: name: "web"
	spec: {
		statelessWorkload: container: _testStatelessContainer
		securityContext: runAsUser:   1000
		hostPid: true
	}
}
_testStatelessSeparateHostPid:   "\(_testStatelessSeparateTraits.spec.hostPid)" & "true"
_testStatelessSeparateRunAsUser: (_testStatelessSeparateTraits.spec.securityContext.runAsUser + 0) & 1000
