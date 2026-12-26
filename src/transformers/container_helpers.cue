package transformers

import (
	"strconv"

	k8scorev1 "opmodel.dev/catalogs/opm/schemas/kubernetes/core/v1"
	schemas "opmodel.dev/catalogs/opm/schemas"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
)

// WHY: Env var dispatch:
//   value?            -> { name, value }
//   fieldRef?         -> { name, valueFrom: { fieldRef: ... } }
//   resourceFieldRef? -> { name, valueFrom: { resourceFieldRef: ... } }
//
// Usage:
//   (#ToK8sContainer & {"in": _container}).out

// #ToK8sContainer converts an OPM #ContainerSchema to a Kubernetes #Container.
// OPM uses struct-keyed env/ports/volumeMounts; Kubernetes expects lists.
#ToK8sContainer: {
	X="in": res.#ContainerSchema

	// The pod-level security context of the component.
	P="pod": {...}

	// The volumes of the component, by key.
	V="volumes": {...}

	out: k8scorev1.#Container & {
		name:            X.name // the length: see #PodSecurityFields
		image:           X.image.reference
		imagePullPolicy: X.image.pullPolicy
		if X.command != _|_ {
			command: X.command
		}
		if X.args != _|_ {
			args: X.args
		}
		if X.ports != _|_ {
			ports: [for _, p in X.ports {
				name:          p.name
				containerPort: p.targetPort
				protocol:      p.protocol
				if p.hostIP != _|_ {hostIP: p.hostIP}
				if p.hostPort != _|_ {hostPort: p.hostPort}
			}]
		}

		// Env var dispatch: map OPM source types to K8s env entries
		if X.env != _|_ {
			env: [for _, e in X.env {
				// Literal value — inline string
				if e.value != _|_ {
					name:  e.name
					value: e.value
				}

				// Downward API — pod/container metadata
				if e.fieldRef != _|_ {
					name: e.name
					valueFrom: fieldRef: {
						fieldPath: e.fieldRef.fieldPath
						if e.fieldRef.apiVersion != _|_ {
							apiVersion: e.fieldRef.apiVersion
						}
					}
				}

				// Container resource limits/requests
				if e.resourceFieldRef != _|_ {
					name: e.name
					valueFrom: resourceFieldRef: {
						resource: e.resourceFieldRef.resource
						if e.resourceFieldRef.containerName != _|_ {
							containerName: e.resourceFieldRef.containerName
						}
						if e.resourceFieldRef.divisor != _|_ {
							divisor: e.resourceFieldRef.divisor
						}
					}
				}
			}]
		}

		// Bulk injection from ConfigMaps/Secrets
		if X.envFrom != _|_ {
			envFrom: X.envFrom
		}

		if X.resources != _|_ {
			resources: {
				if X.resources.requests != _|_ {
					requests: {
						if X.resources.requests.cpu != _|_ {
							cpu: (schemas.#NormalizeCPU & {in: X.resources.requests.cpu}).out
						}
						if X.resources.requests.memory != _|_ {
							memory: (schemas.#NormalizeMemory & {in: X.resources.requests.memory}).out
						}
					}
				}

				if X.resources.limits != _|_ {
					limits: {
						if X.resources.limits.cpu != _|_ {
							cpu: (schemas.#NormalizeCPU & {in: X.resources.limits.cpu}).out
						}
						if X.resources.limits.memory != _|_ {
							memory: (schemas.#NormalizeMemory & {in: X.resources.limits.memory}).out
						}
					}
				}

				// GPU extended resource: emitted to both requests and limits.
				// Kubernetes requires extended resource requests == limits (no overcommit).
				if X.resources.gpu != _|_ {
					let _gpuVal = strconv.FormatInt(X.resources.gpu.count, 10)
					requests: {"\(X.resources.gpu.resource)": _gpuVal}
					limits: {"\(X.resources.gpu.resource)": _gpuVal}
				}

				// Same rule per entry, for a container claiming devices from more
				// than one plugin. The map key is a local label only — `resource`
				// is the name that reaches Kubernetes, so two entries may share a
				// resource and will unify rather than overwrite.
				if X.resources.gpus != _|_ {
					for _, _g in X.resources.gpus {
						let _gVal = strconv.FormatInt(_g.count, 10)
						requests: {"\(_g.resource)": _gVal}
						limits: {"\(_g.resource)": _gVal}
					}
				}
			}
		}

		// Container-level security context. A setting that Kubernetes has on
		// containers only comes from the pod level when the container has
		// none of its own.
		let _own = [if X.securityContext != _|_ {X.securityContext}, {}][0]

		// WHY: Kubernetes refuses a container that forbids privilege escalation
		// and is privileged or adds CAP_SYS_ADMIN. Both halves can come from
		// two places, so the half of the pod level stays out; what the
		// container says itself always stands.
		let _ownForbids = [if _own.allowPrivilegeEscalation != _|_ {!_own.allowPrivilegeEscalation}, false][0]
		let _privileged = [if _own.privileged != _|_ {_own.privileged}, if P.privileged != _|_ {P.privileged}, false][0]
		let _caps = [if _own.capabilities != _|_ {_own.capabilities}, if P.capabilities != _|_ {P.capabilities}, {}][0]
		let _added = [if _caps.add != _|_ for c in _caps.add if c == "SYS_ADMIN" || c == "CAP_SYS_ADMIN" {c}]
		let _elevated = _privileged || len(_added) > 0

		// The capabilities that the pod level adds, without CAP_SYS_ADMIN.
		let _podRest = [if P.capabilities != _|_ if P.capabilities.add != _|_ for c in P.capabilities.add if c != "SYS_ADMIN" && c != "CAP_SYS_ADMIN" {c}]
		let _fromPod = {
			if _own.readOnlyRootFilesystem == _|_ if P.readOnlyRootFilesystem != _|_ {
				readOnlyRootFilesystem: P.readOnlyRootFilesystem
			}
			if _own.privileged == _|_ if P.privileged != _|_ if !(_ownForbids && _privileged) {
				privileged: P.privileged
			}
			if _own.allowPrivilegeEscalation == _|_ if P.allowPrivilegeEscalation != _|_ if P.allowPrivilegeEscalation || !_elevated {
				allowPrivilegeEscalation: P.allowPrivilegeEscalation
			}
			if _own.capabilities == _|_ if P.capabilities != _|_ {
				capabilities: {
					if P.capabilities.add != _|_ {
						if !_ownForbids {add: P.capabilities.add}
						if _ownForbids if len(_podRest) > 0 {add: _podRest}
					}
					if P.capabilities.drop != _|_ {
						drop: P.capabilities.drop
					}
				}
			}
		}
		let _set = {
			for k, v in _own {(k): v}
			for k, v in _fromPod {(k): v}
		}

		// fsGroup and supplementalGroups are refused by #PodSecurityFields.
		if X.securityContext != _|_ || len(_set) > 0 {
			securityContext: {
				for k in ["privileged", "runAsNonRoot", "runAsUser", "runAsGroup", "readOnlyRootFilesystem", "allowPrivilegeEscalation", "seccompProfile"]
				if _set[k] != _|_ {
					(k): _set[k]
				}
				if _set.capabilities != _|_ {
					capabilities: {
						if _set.capabilities.add != _|_ {add: _set.capabilities.add}
						if _set.capabilities.drop != _|_ {drop: _set.capabilities.drop}
					}
				}
			}
		}

		// Volume mounts: extract only K8s-valid fields (strip embedded volume source data)
		if X.volumeMounts != _|_ {
			// WHY: a pod volume is named by its key in spec.volumes, and a mount
			// may be written with that key or with the volume's own name.
			volumeMounts: [for mk, vm in X.volumeMounts {
				let _mount = (#ResolveMount & {#key: mk, #mount: vm, #volumes: V})
				name:      _mount.name
				mountPath: vm.mountPath
				if vm.subPath != _|_ {subPath: vm.subPath}
				if _mount.readOnly {readOnly: true}

				// Guarded, not defaulted: emitting an explicit "None" on every
				// mount would be noise on the ~100% of mounts that want the
				// Kubernetes default.
				if vm.mountPropagation != _|_ {mountPropagation: vm.mountPropagation}
			}]
		}

		if X.startupProbe != _|_ {
			startupProbe: X.startupProbe
		}
		if X.livenessProbe != _|_ {
			livenessProbe: X.livenessProbe
		}
		if X.readinessProbe != _|_ {
			readinessProbe: X.readinessProbe
		}

		// Pre-stop lifecycle hook
		if X.preStopCommand != _|_ {
			lifecycle: preStop: exec: command: X.preStopCommand
		}
	}
}

// #ResolveMount finds the volume of a mount. A mount names its volume by the
// key in spec.volumes or by the volume's own name, and by default by the key of
// the mount. An unset readOnly is the one of the volume.
#ResolveMount: {
	#key!:    string
	#mount!:  _
	#volumes: _

	let _wanted = [if #mount.name != _|_ {#mount.name}, #key][0]

	// Looked up only when the wanted name is no key, which keeps the render
	// short for many volumes and mounts.
	let _named = [if #volumes[_wanted] == _|_ for k, v in #volumes if v.name != _|_ if v.name == _wanted {k}]

	name: [
		if #volumes[_wanted] != _|_ {_wanted},
		if len(_named) == 1 {_named[0]},
		_wanted,
	][0]
	found: [if #volumes[name] != _|_ {true}, false][0]
	// More than one volume has the wanted name, and no volume has it as its key.
	twice: len(_named) > 1
	readOnly: [
		if #mount.readOnly != _|_ {#mount.readOnly},
		if #volumes[name] != _|_ if #volumes[name].readOnly != _|_ {#volumes[name].readOnly},
		false,
	][0]
}

// #ToK8sContainers converts a list of OPM containers to Kubernetes containers.
//
// Usage:
//   (#ToK8sContainers & {"in": _initContainers}).out
#ToK8sContainers: {
	X="in": [...res.#ContainerSchema]
	P="pod": {...}
	V="volumes": {...}
	out: [for c in X {
		(#ToK8sContainer & {"in": c, pod: P, volumes: V}).out
	}]
}

// #ToK8sKeyToPath converts OPM key/path/mode items to K8s KeyToPath entries.
// Shared by the inline-secret, external-object, and projection branches of
// #ToK8sVolumes.
#ToK8sKeyToPath: {
	X="in": [...res.#SecretVolumeItemSchema]
	out: [for item in X {
		key:  item.key
		path: item.path
		if item.mode != _|_ {
			mode: item.mode
		}
	}]
}

// #ToK8sObjectProjection converts an OPM object projection (configMap or
// secret source inside a projected volume) to its K8s shape. Both K8s
// projection types are LocalObjectReference-based, so both use `name`.
#ToK8sObjectProjection: {
	X="in": res.#ObjectProjectionSchema
	out: {
		name: X.name
		if X.items != _|_ {
			items: (#ToK8sKeyToPath & {"in": X.items}).out
		}
		if X.optional != _|_ {
			optional: X.optional
		}
	}
}

// WHY: For secret volumes, from is a #SecretSchema (carrying name, immutable, data).
// The K8s secret name is computed via #ImmutableName, so mutable (stable name)
// and immutable (content-hash suffix) secrets both resolve correctly without
// any extra wiring in the component.
//
// Usage:
//   (#ToK8sVolumes & {"in": _component.spec.volumes, #instancePrefix: "my-instance"}).out

// #ToK8sVolumes converts OPM volumes map to Kubernetes volumes list.
// Handles all volume source types: emptyDir, persistentClaim, persistentClaimRef, configMap, secret.
#ToK8sVolumes: {
	X="in": [string]: res.#VolumeSchema
	_prefix=#instancePrefix?: string

	out: [for vName, vol in X {
		// The key, never vol.name: see the mounts of #ToK8sContainer.
		name: (#FitName & {#what: "volume", #name: vName, #limit: 63, #hint: "Use a shorter key in spec.volumes."}).out
		if vol.emptyDir != _|_ {
			emptyDir: {
				if vol.emptyDir.medium != _|_ if vol.emptyDir.medium == "memory" {
					medium: "Memory"
				}
				if vol.emptyDir.sizeLimit != _|_ {
					sizeLimit: vol.emptyDir.sizeLimit
				}
			}
		}
		if vol.persistentClaim != _|_ {
			persistentVolumeClaim: claimName: "\(_prefix)-\(vName)"
		}
		if vol.persistentClaimRef != _|_ {
			persistentVolumeClaim: {
				claimName: vol.persistentClaimRef.name
				if vol.persistentClaimRef.readOnly != _|_ {
					readOnly: vol.persistentClaimRef.readOnly
				}
			}
		}
		if vol.configMap != _|_ {
			// Compute the same K8s name the configmap-transformer will generate:
			//   {instancePrefix}-{configmap.name}[-{contenthash}]
			// #ImmutableName handles both mutable (stable name) and
			// immutable (content-hash suffix) ConfigMaps transparently.
			// exactName short-circuits both (same branch the transformer takes).
			//
			// Note: `let _cmData` captures concrete field values before the
			// definition boundary — same reason #ImmutableName uses `let _d = data`
			// internally. Without this, CUE loses concrete entries through the
			// open [string]: string pattern.
			let _cmData = vol.configMap.data
			let _k8sName = [
				if vol.configMap.exactName {vol.configMap.name},
				(res.#ImmutableName & {
					baseName:  "\(_prefix)-\(vol.configMap.name)"
					data:      _cmData
					immutable: vol.configMap.immutable
				}).out,
			][0]
			configMap: name: _k8sName
		}

		// External ConfigMap — exact name, module does not own the object.
		if vol.configMapRef != _|_ {
			configMap: {
				name: vol.configMapRef.name
				if vol.configMapRef.items != _|_ {
					items: (#ToK8sKeyToPath & {"in": vol.configMapRef.items}).out
				}
				if vol.configMapRef.defaultMode != _|_ {
					defaultMode: vol.configMapRef.defaultMode
				}
				if vol.configMapRef.optional != _|_ {
					optional: vol.configMapRef.optional
				}
			}
		}

		// External Secret — exact name, module does not own the object.
		if vol.secretRef != _|_ {
			secret: {
				secretName: vol.secretRef.name
				if vol.secretRef.items != _|_ {
					items: (#ToK8sKeyToPath & {"in": vol.secretRef.items}).out
				}
				if vol.secretRef.defaultMode != _|_ {
					defaultMode: vol.secretRef.defaultMode
				}
				if vol.secretRef.optional != _|_ {
					optional: vol.secretRef.optional
				}
			}
		}

		// Projected volume — several sources combined into one directory.
		// Object references inside a projection are always external/exact-name
		// and use `name` (K8s SecretProjection uses `name`, not `secretName`).
		if vol.projected != _|_ {
			projected: {
				if vol.projected.defaultMode != _|_ {
					defaultMode: vol.projected.defaultMode
				}
				sources: [for s in vol.projected.sources {
					if s.serviceAccountToken != _|_ {
						serviceAccountToken: {
							audience: s.serviceAccountToken.audience
							path:     s.serviceAccountToken.path
							if s.serviceAccountToken.expirationSeconds != _|_ {
								expirationSeconds: s.serviceAccountToken.expirationSeconds
							}
						}
					}
					if s.configMap != _|_ {
						configMap: (#ToK8sObjectProjection & {"in": s.configMap}).out
					}
					if s.secret != _|_ {
						secret: (#ToK8sObjectProjection & {"in": s.secret}).out
					}
				}]
			}
		}
		if vol.secret != _|_ {
			secret: {
				// Compute the same K8s name the secret-transformer will generate:
				//   {instancePrefix}-{secret.name}[-{contenthash}]
				// #ImmutableName handles both mutable (stable name) and
				// immutable (content-hash suffix) secrets transparently.
				let _k8sName = (res.#ImmutableName & {
					baseName:  "\(_prefix)-\(vol.secret.from.name)"
					data:      vol.secret.from.data
					immutable: vol.secret.from.immutable
				}).out
				secretName: _k8sName
				if vol.secret.items != _|_ {
					items: (#ToK8sKeyToPath & {"in": vol.secret.items}).out
				}
				if vol.secret.defaultMode != _|_ {
					defaultMode: vol.secret.defaultMode
				}
				if vol.secret.optional != _|_ {
					optional: vol.secret.optional
				}
			}
		}
		if vol.hostPath != _|_ {
			hostPath: {
				path: vol.hostPath.path
				if vol.hostPath.type != _|_ {
					type: vol.hostPath.type
				}
			}
		}
		if vol.nfs != _|_ {
			nfs: {
				server: vol.nfs.server
				path:   vol.nfs.path
				if vol.nfs.readOnly != _|_ {
					readOnly: vol.nfs.readOnly
				}
			}
		}
	}]
}
