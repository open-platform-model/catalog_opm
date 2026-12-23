package transformers

// WHY: the restart-policy and update-strategy traits are shared by every
// workload type, so each accepts values that Kubernetes refuses for one of
// them. A narrower trait would be a break of its published contract, so each
// transformer unifies the value with the definition of its own kind instead.
// A refused value stops the render, and the error names the field.

// #ServiceRestartPolicy is the restart policy of a pod that keeps running, in
// a Deployment, a StatefulSet or a DaemonSet.
#ServiceRestartPolicy: "Always"

// #TaskRestartPolicy is the restart policy of a pod that runs to its end, in a
// Job or a CronJob.
#TaskRestartPolicy: "OnFailure" | "Never"

// #DeploymentStrategy holds the update strategies of a Deployment.
#DeploymentStrategy: {
	type!: "RollingUpdate" | "Recreate"
	rollingUpdate?: {
		maxUnavailable?: uint | string
		maxSurge?:       uint | string
	}
}

// #StatefulSetStrategy holds the update strategies of a StatefulSet. With one
// replica, RollingUpdate stops the old pod before it starts the new one.
#StatefulSetStrategy: {
	type!: "RollingUpdate" | "OnDelete"
	rollingUpdate?: {
		maxUnavailable?: uint | string
		partition?:      uint
	}
}

// #DaemonSetStrategy holds the update strategies of a DaemonSet.
#DaemonSetStrategy: {
	type!: "RollingUpdate" | "OnDelete"
	rollingUpdate?: {
		maxUnavailable?: uint | string
		maxSurge?:       uint | string
	}
}
