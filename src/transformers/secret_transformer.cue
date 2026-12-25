package transformers

import (
	"encoding/base64"

	id "opmodel.dev/catalogs/opm/identity"
	c "opmodel.dev/core@v1"
	res "opmodel.dev/catalogs/opm/resources/v1beta2"
)

// WHY: never stringData. The API server only merges stringData into data, and a
// server-side apply that owns stringData keys cannot remove them again. The
// object is not unified with the Kubernetes #Secret type, which declares data
// as CUE bytes: the output holds the base64 text itself.

// WHY: The name is instance-scoped ({instance}-{component}-{name}) so two
// instances of the same module coexist in one namespace. #ImmutableName
// appends a content hash when the secret is immutable — the same name
// #ToK8sVolumes computes for an inline secret volume, so a volume resolves
// its object without extra wiring.

// SecretTransformer converts Secrets resources to Kubernetes Secrets. `data`
// holds text, and renders as `data` in base64, so that a removed key leaves
// the object. The object is named {instance}-{component}-{name}, with a
// content-hash suffix appended when the secret is immutable.
#SecretTransformer: c.#ComponentTransformer & {
	metadata: {
		modulePath:     id.kindPrefix.transformers
		name:           "secret-transformer"
		catalogVersion: id.Version
		fqn:            "\(id.kindPrefix.transformers)/secret-transformer@\(id.Version)"
		description:    "Converts Secrets resources to Kubernetes Secrets"

		labels: {
			"core.opmodel.dev/resource-category": "config"
			"core.opmodel.dev/resource-type":     "secret"
		}
	}

	requiredLabels: {}

	// Required resources - Secrets MUST be present
	requiredResources: {
		(res.#SecretsResource.metadata.fqn): res.#SecretsResource
	}

	optionalResources: {}
	requiredTraits: {}
	optionalTraits: {}

	#transform: {
		#component: _
		#context:   c.#TransformerContext

		_secrets: #component.spec.secrets

		// Build the instance-scoped prefix: {instanceName}-{componentName}
		let _relName = #context.#moduleInstanceMetadata.name
		let _compName = #context.#componentMetadata.name

		// Emit one K8s Secret per entry in the component's secrets map.
		// Output is a list of resources; the renderer dispatches on cue.Kind
		// (see core's #ComponentTransformer output contract) and produces one
		// Compiled per list element.
		output: [
			for _, secret in _secrets
			let _k8sName = (res.#ImmutableName & {
				baseName:  "\(_relName)-\(_compName)-\(secret.name)"
				data:      secret.data
				immutable: secret.immutable
			}).out {
				{
					apiVersion: "v1"
					kind:       "Secret"
					metadata: {
						name:      _k8sName
						namespace: #context.#moduleInstanceMetadata.namespace
						labels:    #context.labels
						if len(#context.componentAnnotations) > 0 {
							annotations: #context.componentAnnotations
						}
					}
					type: secret.type
					if secret.immutable == true {
						immutable: true
					}
					data: {
						for k, v in secret.data {
							(k): base64.Encode(null, v)
						}
					}
				}
			},
		]
	}
}
