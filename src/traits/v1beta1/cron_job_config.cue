package v1beta1

import (
	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta1"
)

// CronJob settings for a scheduled task: schedule, concurrency and job
// history.
#CronJobConfigTrait: c.#Trait & {
	metadata: {
		modulePath:     "\(id.kindPrefix.traits)/v1beta1"
		name:           "cron-job-config"
		apiVersion:     "v1beta1"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.traits)/cron-job-config@v1beta1"
		description:    "CronJob settings for a scheduled task: schedule, concurrency and job history"
		labels: {
			"trait.opmodel.dev/category": "workload"
		}
	}

	// Advisory posture (enhancement 0010): a workload without this trait still
	// renders; a module may narrow the default at the attachment site.
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: cronJobConfig: #CronJobConfigSchema
}

#CronJobConfig: c.#Component & {
	#traits: (#CronJobConfigTrait.metadata.fqn): #CronJobConfigTrait
}

#CronJobConfigSchema: {
	scheduleCron!:               string
	concurrencyPolicy?:          "Allow" | "Forbid" | "Replace"
	startingDeadlineSeconds?:    uint
	suspend?:                    bool
	successfulJobsHistoryLimit?: uint
	failedJobsHistoryLimit?:     uint
}
