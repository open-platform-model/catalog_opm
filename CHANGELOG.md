# Changelog

## [5.0.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.11.0...opm-v5.0.0) (2026-12-26)


### ⚠ BREAKING CHANGES

* **catalog:** a stateful workload with a `ReadWriteOnce` `persistentClaim` gets one claim for each copy, and all imports move to `v1beta2` and `v1alpha2`. Follow the page "Move to catalog 5" before you apply a module that uses catalog 5.

### Features

* **catalog:** give each copy of a stateful app its own disk ([#229](https://github.com/open-platform-model/catalog_opm/issues/229)) ([9cb269f](https://github.com/open-platform-model/catalog_opm/commit/9cb269f4410ac3c0dfca0567ed7c3eb298fe265a))

## [4.11.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.10.1...opm-v4.11.0) (2026-12-26)


### Features

* **catalog:** stop the render on a name that is too long ([#225](https://github.com/open-platform-model/catalog_opm/issues/225)) ([79a577f](https://github.com/open-platform-model/catalog_opm/commit/79a577f38aedf75eb838633679bb406d7f5806e4))

## [4.10.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.10.0...opm-v4.10.1) (2026-12-25)


### Bug Fixes

* **transformers:** let a Platform use the catalog again ([#223](https://github.com/open-platform-model/catalog_opm/issues/223)) ([d62e045](https://github.com/open-platform-model/catalog_opm/commit/d62e045d936d6d41cb82739e022453fe71cd0f34))

## [4.10.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.9.2...opm-v4.10.0) (2026-12-25)


### Features

* **transformers:** render blocks that a cluster can use ([#219](https://github.com/open-platform-model/catalog_opm/issues/219)) ([c73a752](https://github.com/open-platform-model/catalog_opm/commit/c73a752c62ce5719b277087d89c731021014b226))
* **transformers:** render or refuse every accepted setting ([#220](https://github.com/open-platform-model/catalog_opm/issues/220)) ([82dfd2f](https://github.com/open-platform-model/catalog_opm/commit/82dfd2ff476660131624b8c80d01078663496bfc))


### Bug Fixes

* **transformers:** refuse several copies on one ReadWriteOnce claim ([#222](https://github.com/open-platform-model/catalog_opm/issues/222)) ([b4ccaa0](https://github.com/open-platform-model/catalog_opm/commit/b4ccaa0fedf9362063c5e099b39373006b9c4fcf))

## [4.9.2](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.9.1...opm-v4.9.2) (2026-12-23)


### Bug Fixes

* **blueprints:** render a workload that leaves its settings out ([#214](https://github.com/open-platform-model/catalog_opm/issues/214)) ([c6fe8ba](https://github.com/open-platform-model/catalog_opm/commit/c6fe8ba4119799e358225a87810c6cdf16b0b653))
* **transformers:** refuse settings that kubernetes refuses for the kind ([#212](https://github.com/open-platform-model/catalog_opm/issues/212)) ([be004d9](https://github.com/open-platform-model/catalog_opm/commit/be004d9d9907c072dbd3fd285b8915110825475e))

## [4.9.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.9.0...opm-v4.9.1) (2026-12-23)


### Bug Fixes

* **blueprints:** pass the pod security settings of stateless-workload on ([#207](https://github.com/open-platform-model/catalog_opm/issues/207)) ([309887d](https://github.com/open-platform-model/catalog_opm/commit/309887d3fe6dda11d9346f0bfc90f439d4ebac21))
* **transformers:** refuse a percent target on a custom metric ([#209](https://github.com/open-platform-model/catalog_opm/issues/209)) ([0dda423](https://github.com/open-platform-model/catalog_opm/commit/0dda42374fd6e253c15faae5d752812866e1de22))
* **transformers:** render the tls and tcp routes at v1 ([#208](https://github.com/open-platform-model/catalog_opm/issues/208)) ([15a9acb](https://github.com/open-platform-model/catalog_opm/commit/15a9acb7843561d62d26bb293a957bf3cf5d856c))

## [4.9.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.8.0...opm-v4.9.0) (2026-12-13)


### Features

* **deps:** move the catalog to core 1.2.0 ([5dfe094](https://github.com/open-platform-model/catalog_opm/commit/5dfe094c4ada334398b52499d25223f65b74ecc7))
* **deps:** this release needs OPM tools that are built on core 1; a tool built on a core 2 prerelease fails to render workloads with it ("output is not concrete"), so keep catalog 4.8.0 with such a tool (see the README) ([5dfe094](https://github.com/open-platform-model/catalog_opm/commit/5dfe094c4ada334398b52499d25223f65b74ecc7))

## [4.8.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.7.0...opm-v4.8.0) (2026-12-05)


### Features

* add externalTrafficPolicy on expose and a persistentClaimRef volume ([#183](https://github.com/open-platform-model/catalog_opm/issues/183)) ([faed820](https://github.com/open-platform-model/catalog_opm/commit/faed820aed06457e8daa27021b0a227aff57706c))


### Bug Fixes

* keep externalTrafficPolicy additive on the v1beta1 expose trait ([#185](https://github.com/open-platform-model/catalog_opm/issues/185)) ([73d4931](https://github.com/open-platform-model/catalog_opm/commit/73d4931e9f8de89f2e711970823b9c7bd392b518))

## [4.7.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.6.0...opm-v4.7.0) (2026-10-21)


### Features

* **catalog:** render a role with no subjects without a binding ([#143](https://github.com/open-platform-model/catalog_opm/issues/143)) ([3288406](https://github.com/open-platform-model/catalog_opm/commit/3288406366347810c206003d1576d12de82021ef))
* **traits:** remove the sizing and encryption traits, which rendered nothing ([#162](https://github.com/open-platform-model/catalog_opm/issues/162)) ([816baef](https://github.com/open-platform-model/catalog_opm/commit/816baef344aee580801d3b5b8c62790e1190f757))


### Bug Fixes

* **deps:** move the opm catalog onto core v2.0.0-beta.3 ([#156](https://github.com/open-platform-model/catalog_opm/issues/156)) ([0560990](https://github.com/open-platform-model/catalog_opm/commit/05609905bd7b814ede35d4e12d569a00b18c3b71))
* **deps:** move the opm catalog onto core v2.0.0-beta.4 and read its provides ([#157](https://github.com/open-platform-model/catalog_opm/issues/157)) ([423c6f9](https://github.com/open-platform-model/catalog_opm/commit/423c6f9ac3b04387a7b93fb0bfa7f82929ec8ca3))

## [4.6.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.5.2...opm-v4.6.0) (2026-10-04)


### Features

* **catalog:** add a seccomp profile to the workload security context ([#141](https://github.com/open-platform-model/catalog_opm/issues/141)) ([9bdafe8](https://github.com/open-platform-model/catalog_opm/commit/9bdafe8041baa83366559397cbc1c6e688fd334c))

## [4.5.2](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.5.1...opm-v4.5.2) (2026-10-04)


### Bug Fixes

* **catalog:** allow scaling utilization targets above 100 percent ([#136](https://github.com/open-platform-model/catalog_opm/issues/136)) ([91d37d4](https://github.com/open-platform-model/catalog_opm/commit/91d37d40b16627fc685943a39900eaeee8a3908e))

## [4.5.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.5.0...opm-v4.5.1) (2026-10-03)


### Bug Fixes

* **catalog:** describe the catalog as OPM's abstractions, not Kubernetes resources ([#123](https://github.com/open-platform-model/catalog_opm/issues/123)) ([fbe9bf7](https://github.com/open-platform-model/catalog_opm/commit/fbe9bf7da966cc995c6075dceaf14e60e0f2fc7b))

## [4.5.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.4.5...opm-v4.5.0) (2026-10-02)


### Features

* **resources:** add the objects resource ([#118](https://github.com/open-platform-model/catalog_opm/issues/118)) ([819293e](https://github.com/open-platform-model/catalog_opm/commit/819293e3142f7390b072115e16ce11e974a3911c))

## [4.4.5](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.4.4...opm-v4.4.5) (2026-10-02)


### Bug Fixes

* **catalog:** describe every member and generate the catalog reference ([#113](https://github.com/open-platform-model/catalog_opm/issues/113)) ([ac57a74](https://github.com/open-platform-model/catalog_opm/commit/ac57a7469ce74c1db37a4641e05613c6b739bde8))

## [4.4.4](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.4.3...opm-v4.4.4) (2026-09-30)


### Bug Fixes

* **deps:** move the opm catalog onto core v2.0.0-beta.1 ([#106](https://github.com/open-platform-model/catalog_opm/issues/106)) ([b35d644](https://github.com/open-platform-model/catalog_opm/commit/b35d6449ff17957d23abfa96342586eaa9a4efd2))

## [4.4.3](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.4.2...opm-v4.4.3) (2026-09-30)


### Bug Fixes

* **deps:** bump core to v2.0.0-alpha.13 ([14869b5](https://github.com/open-platform-model/catalog_opm/commit/14869b53ef1b589472501614dd7ce16e9360cde4))

## [4.4.2](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.4.1...opm-v4.4.2) (2026-09-30)


### Bug Fixes

* **deps:** bump core to v2.0.0-alpha.12 and cue.dev/x/k8s.io to v0.12.0 ([d710b03](https://github.com/open-platform-model/catalog_opm/commit/d710b03c650a410afa385aade3f755d2338879a4))

## [4.4.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.4.0...opm-v4.4.1) (2026-09-19)


### Bug Fixes

* **deps:** bump core to 2.0.0-alpha.10 ([989d3cc](https://github.com/open-platform-model/catalog_opm/commit/989d3cc47f85ad169608ce3b90bda9958bb6ad17))

## [4.4.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.3.1...opm-v4.4.0) (2026-09-15)


### Features

* **resources:** derive a provider catalog's registration from its own transformers ([f02bc21](https://github.com/open-platform-model/catalog_opm/commit/f02bc218f01150d6db3642b7834bf081fec3f6da))

## [4.3.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.3.0...opm-v4.3.1) (2026-09-15)


### Bug Fixes

* **transformers:** render TransformerRegistration in the operator's API group ([#91](https://github.com/open-platform-model/catalog_opm/issues/91)) ([7026af6](https://github.com/open-platform-model/catalog_opm/commit/7026af6f063dc166a79a9e3344bec639663a32fa))

## [4.3.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.2.0...opm-v4.3.0) (2026-09-15)


### Features

* **opm:** add the transformer-registration contract and its renderer ([#88](https://github.com/open-platform-model/catalog_opm/issues/88)) ([1503b5b](https://github.com/open-platform-model/catalog_opm/commit/1503b5b8fd96b37a3a9a5f5c243d7a5cebb79a23))

## [4.2.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.1.1...opm-v4.2.0) (2026-09-14)


### Features

* **opm:** add provider-fulfilled backup traits at v1alpha1 ([#86](https://github.com/open-platform-model/catalog_opm/issues/86)) ([1a8607c](https://github.com/open-platform-model/catalog_opm/commit/1a8607c9687555c48b22de2a32183079edc46f68))

## [4.1.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.1.0...opm-v4.1.1) (2026-09-14)


### Bug Fixes

* **deps:** bump cue.dev/x/k8s.io to v0.11.0 ([#84](https://github.com/open-platform-model/catalog_opm/issues/84)) ([5cadc8c](https://github.com/open-platform-model/catalog_opm/commit/5cadc8c5568f80fb7cd1fee98eebce29df67b74f))

## [4.1.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.0.1...opm-v4.1.0) (2026-09-14)


### Features

* list every contract member in both catalogs ([#81](https://github.com/open-platform-model/catalog_opm/issues/81)) ([9656acc](https://github.com/open-platform-model/catalog_opm/commit/9656accf70bd888a14417f61647c1183fff18d50))

## [4.0.1](https://github.com/open-platform-model/catalog_opm/compare/opm-v4.0.0...opm-v4.0.1) (2026-08-31)


### Bug Fixes

* **opm:** resolve policy rule disjunction for embedded components ([#77](https://github.com/open-platform-model/catalog_opm/issues/77)) ([df3b790](https://github.com/open-platform-model/catalog_opm/commit/df3b790e82f3cd378bb7ef29841ab69a9cf0a050))

## [4.0.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v3.0.0...opm-v4.0.0) (2026-08-31)


### ⚠ BREAKING CHANGES

* the member opmodel.dev/catalogs/opm/traits/resource-name@v1beta1 leaves the catalog and the module path crosses to opmodel.dev/catalogs/opm@v4 (4.0.0). Exact names are authored on metadata.resourceName.
* #SecretSchema.data narrows from [string]: #Secret | string to [string]: string (0013 D12), and #EnvVarSchema loses its `from` field.
* **opm:** rendering the opm workload transformers now requires a kernel that fills #names (library >= v1.0.0-alpha.14).
* **opm:** a component carrying an http, grpc, tcp or tls route trait without #ExposeTrait no longer matches the route transformer.

### Features

* drop the resource-name trait, cut opmodel.dev/catalogs/opm@v4 ([#74](https://github.com/open-platform-model/catalog_opm/issues/74)) ([089c2dd](https://github.com/open-platform-model/catalog_opm/commit/089c2dd99e1c675f52714254489582480a086916))
* **opm:** routes and network policy read names from the component's #names ([#61](https://github.com/open-platform-model/catalog_opm/issues/61)) ([50ab86c](https://github.com/open-platform-model/catalog_opm/commit/50ab86c684a02ebf50f0cf85d3713d197b4352af))
* **opm:** workload transformers read names from the component's #names ([#64](https://github.com/open-platform-model/catalog_opm/issues/64)) ([a89d37a](https://github.com/open-platform-model/catalog_opm/commit/a89d37aa9ec2fd4ad3d97eb107d4d3226b7ec9ac))
* remove the legacy secret mechanism, cut opmodel.dev/catalogs/opm@v3 ([#71](https://github.com/open-platform-model/catalog_opm/issues/71)) ([c01140f](https://github.com/open-platform-model/catalog_opm/commit/c01140ffaaf0692b73290fc340f54d6a0d72cbcf))


### Bug Fixes

* **opm:** declare identity Version as a plain literal and close the alpha line ([#69](https://github.com/open-platform-model/catalog_opm/issues/69)) ([37d2771](https://github.com/open-platform-model/catalog_opm/commit/37d27710405f9744d8b5605f76638f547db90393))
* **opm:** keep a service-name fallback for components built against alpha.5 and earlier ([#67](https://github.com/open-platform-model/catalog_opm/issues/67)) ([7c45c73](https://github.com/open-platform-model/catalog_opm/commit/7c45c7348ade19b8d80e04556577b746a678c6b9))

## [3.0.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v2.0.0...opm-v3.0.0) (2026-08-30)


### ⚠ BREAKING CHANGES

* #SecretSchema.data narrows from [string]: #Secret | string to [string]: string (0013 D12), and #EnvVarSchema loses its `from` field.

### Features

* remove the legacy secret mechanism, cut opmodel.dev/catalogs/opm@v3 ([#71](https://github.com/open-platform-model/catalog_opm/issues/71)) ([c01140f](https://github.com/open-platform-model/catalog_opm/commit/c01140ffaaf0692b73290fc340f54d6a0d72cbcf))

## [2.0.0](https://github.com/open-platform-model/catalog_opm/compare/opm-v2.0.0-alpha.8...opm-v2.0.0) (2026-08-29)


### Bug Fixes

* **opm:** declare identity Version as a plain literal and close the alpha line ([#69](https://github.com/open-platform-model/catalog_opm/issues/69)) ([37d2771](https://github.com/open-platform-model/catalog_opm/commit/37d27710405f9744d8b5605f76638f547db90393))

## [2.0.0-alpha.8](https://github.com/open-platform-model/catalog_opm/compare/opm-v2.0.0-alpha.7...opm-v2.0.0-alpha.8) (2026-08-28)


### Bug Fixes

* **opm:** keep a service-name fallback for components built against alpha.5 and earlier ([#67](https://github.com/open-platform-model/catalog_opm/issues/67)) ([7c45c73](https://github.com/open-platform-model/catalog_opm/commit/7c45c7348ade19b8d80e04556577b746a678c6b9))

## [2.0.0-alpha.7](https://github.com/open-platform-model/catalog_opm/compare/opm-v2.0.0-alpha.6...opm-v2.0.0-alpha.7) (2026-08-28)


### ⚠ BREAKING CHANGES

* **opm:** rendering the opm workload transformers now requires a kernel that fills #names (library >= v1.0.0-alpha.14).
* **opm:** a component carrying an http, grpc, tcp or tls route trait without #ExposeTrait no longer matches the route transformer.

### Features

* **opm:** routes and network policy read names from the component's #names ([#61](https://github.com/open-platform-model/catalog_opm/issues/61)) ([50ab86c](https://github.com/open-platform-model/catalog_opm/commit/50ab86c684a02ebf50f0cf85d3713d197b4352af))
* **opm:** workload transformers read names from the component's #names ([#64](https://github.com/open-platform-model/catalog_opm/issues/64)) ([a89d37a](https://github.com/open-platform-model/catalog_opm/commit/a89d37aa9ec2fd4ad3d97eb107d4d3226b7ec9ac))

## [2.0.0-alpha.6](https://github.com/open-platform-model/catalog_opm/compare/opm-v2.0.0-alpha.5...opm-v2.0.0-alpha.6) (2026-08-27)


### ⚠ BREAKING CHANGES

* **opm:** ExposeSchema.name is required and DNS-1035 typed (attach through the Expose wrapper or set it); a dotted namespace name refuses at vet.

### Features

* **opm:** declare name constraints and default the expose name ([#51](https://github.com/open-platform-model/catalog_opm/issues/51)) ([1ba119d](https://github.com/open-platform-model/catalog_opm/commit/1ba119de61c67dcc27dc536b96dbf68935483df7))

## [2.0.0-alpha.5](https://github.com/open-platform-model/catalog_opm/compare/opm-v2.0.0-alpha.4...opm-v2.0.0-alpha.5) (2026-08-22)


### ⚠ BREAKING CHANGES

* every raw contract key moves, because the key is built from the catalog's own RegistryPath. Nothing in the workspace demanded a k8s- contract and nothing imported resources/v1 or resources/v2, so the break is priced at zero today. Published opm 2.0.0-alpha.x builds keep carrying the old keys and stay resolvable.

### Features

* **resources:** allow a container to claim several GPUs ([241b740](https://github.com/open-platform-model/catalog_opm/commit/241b7401421f3de9c4fcc6a151b56e4ba97106da))
* split the raw Kubernetes family into its own catalog module ([#45](https://github.com/open-platform-model/catalog_opm/issues/45)) ([e92248f](https://github.com/open-platform-model/catalog_opm/commit/e92248fd6bde8483244339a752e69bb66ff3cdf2))

## [2.0.0-alpha.4](https://github.com/open-platform-model/catalog_opm/compare/v2.0.0-alpha.3...v2.0.0-alpha.4) (2026-08-18)


### ⚠ BREAKING CHANGES

* remove dead *Defaults definitions

### Features

* remove dead *Defaults definitions ([eab9b12](https://github.com/open-platform-model/catalog_opm/commit/eab9b12201258913e807c31bed309987b47ea945))

## [2.0.0-alpha.3](https://github.com/open-platform-model/catalog_opm/compare/v2.0.0-alpha.2...v2.0.0-alpha.3) (2026-08-11)


### Bug Fixes

* **transformers:** updateStrategy guards — daemonset emission and optional rollingUpdate ([#37](https://github.com/open-platform-model/catalog_opm/issues/37)) ([9ea5927](https://github.com/open-platform-model/catalog_opm/commit/9ea5927c7bbe85564f6504bcf6eca728e2b78a86))

## [2.0.0-alpha.2](https://github.com/open-platform-model/catalog_opm/compare/v2.0.0-alpha.1...v2.0.0-alpha.2) (2026-08-10)


### ⚠ BREAKING CHANGES

* consolidate the first-party catalogs and adopt versioned filing ([#34](https://github.com/open-platform-model/catalog_opm/issues/34))

### Features

* consolidate the first-party catalogs and adopt versioned filing ([#34](https://github.com/open-platform-model/catalog_opm/issues/34)) ([8a5c484](https://github.com/open-platform-model/catalog_opm/commit/8a5c484303e359466484f9c150133643aab9af0b))

## [2.0.0-alpha.1](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.9...v2.0.0-alpha.1) (2026-08-10)


### ⚠ BREAKING CHANGES

* author the catalog against core v2 on the module major v2 ([#30](https://github.com/open-platform-model/catalog_opm/issues/30))

### Features

* author the catalog against core v2 on the module major v2 ([#30](https://github.com/open-platform-model/catalog_opm/issues/30)) ([38ae2f1](https://github.com/open-platform-model/catalog_opm/commit/38ae2f19018f9537971c500db22114f601865bf4))

## [1.0.0-alpha.9](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.8...v1.0.0-alpha.9) (2026-08-08)


### Bug Fixes

* **transformers:** emit the declared updateStrategy ([#27](https://github.com/open-platform-model/catalog_opm/issues/27)) ([f74bbff](https://github.com/open-platform-model/catalog_opm/commit/f74bbff0846befa578db3554df5c616913ef26dd))

## [1.0.0-alpha.8](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.7...v1.0.0-alpha.8) (2026-08-07)


### Features

* **resources:** allow a container to claim several GPUs ([241b740](https://github.com/open-platform-model/catalog_opm/commit/241b7401421f3de9c4fcc6a151b56e4ba97106da))

## [1.0.0-alpha.7](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.6...v1.0.0-alpha.7) (2026-08-05)


### Features

* add the RuntimeClass trait ([ac40522](https://github.com/open-platform-model/catalog_opm/commit/ac40522bfba96b1c7b6a76decf69c63a64287094))

## [1.0.0-alpha.6](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.5...v1.0.0-alpha.6) (2026-07-28)


### Features

* port the NetworkPolicy trait from the experimental catalog ([#23](https://github.com/open-platform-model/catalog_opm/issues/23)) ([76fcca4](https://github.com/open-platform-model/catalog_opm/commit/76fcca4786c88466adf1b8e44dabd9584278f1b0))

## [1.0.0-alpha.5](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.4...v1.0.0-alpha.5) (2026-07-28)


### Features

* carry CRD annotations through to the emitted CustomResourceDefinition ([#21](https://github.com/open-platform-model/catalog_opm/issues/21)) ([72814e7](https://github.com/open-platform-model/catalog_opm/commit/72814e772665eaa5b7348ff27e2db0e9b365d091))

## [1.0.0-alpha.4](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.3...v1.0.0-alpha.4) (2026-07-28)


### Features

* workload fidelity — exact names, pod metadata/scheduling, mount propagation, HPA and PDB ([#19](https://github.com/open-platform-model/catalog_opm/issues/19)) ([64b376f](https://github.com/open-platform-model/catalog_opm/commit/64b376f3771dfd2ddd21b5988cc8a1cc4ed3858a))

## [1.0.0-alpha.3](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.2...v1.0.0-alpha.3) (2026-07-27)


### Bug Fixes

* emit exposedPort and non-TCP protocol on Services; carry CRD listKind + selectableFields ([#17](https://github.com/open-platform-model/catalog_opm/issues/17)) ([3c22f26](https://github.com/open-platform-model/catalog_opm/commit/3c22f26b2a42e77f47479536b5c1757f26e7c4bb))

## [1.0.0-alpha.2](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha.1...v1.0.0-alpha.2) (2026-07-27)


### Features

* exact-name ConfigMaps/Services and projected + external volume sources ([4e2c519](https://github.com/open-platform-model/catalog_opm/commit/4e2c51979584aa5159896d7cf304182e3dfa77fc))
* support resourceNames and nonResourceURLs in Role policy rules ([e46d110](https://github.com/open-platform-model/catalog_opm/commit/e46d1109228cba36bbcc635db9824ee807d161a3))

## [1.0.0-alpha.1](https://github.com/open-platform-model/catalog_opm/compare/v1.0.0-alpha...v1.0.0-alpha.1) (2026-07-06)


### Bug Fixes

* **blueprints:** hoist spec propagation guards to component level ([#13](https://github.com/open-platform-model/catalog_opm/issues/13)) ([81641e0](https://github.com/open-platform-model/catalog_opm/commit/81641e09ed81dfd45b7221319dcafbc895741af0))

## [1.0.0-alpha](https://github.com/open-platform-model/catalog_opm/compare/v0.6.0...v1.0.0-alpha) (2026-06-27)


### ⚠ BREAKING CHANGES

* **catalog-opm:** adopt core@v1 instance vocabulary, bump to @v1 ([#10](https://github.com/open-platform-model/catalog_opm/issues/10))

### Features

* **catalog-opm:** adopt core@v1 instance vocabulary, bump to [@v1](https://github.com/v1) ([#10](https://github.com/open-platform-model/catalog_opm/issues/10)) ([c0cd3ec](https://github.com/open-platform-model/catalog_opm/commit/c0cd3ecbb4aa92850f7d238a88a5c111c3d4d41a))

## [0.6.0](https://github.com/open-platform-model/catalog_opm/compare/v0.5.2...v0.6.0) (2026-06-17)


### Features

* support headless Services via expose clusterIP ([#8](https://github.com/open-platform-model/catalog_opm/issues/8)) ([0fee31e](https://github.com/open-platform-model/catalog_opm/commit/0fee31ecc9f02ccb4e9405607e4b4a0720831e42))

## [0.5.2](https://github.com/open-platform-model/catalog_opm/compare/v0.5.1...v0.5.2) (2026-06-17)


### Miscellaneous

* release 0.5.2 ([6dd070d](https://github.com/open-platform-model/catalog_opm/commit/6dd070df23fe15af5db8d5d5671e57ef6477e0b0))

## [0.5.1](https://github.com/open-platform-model/catalog_opm/compare/v0.5.0...v0.5.1) (2026-06-13)


### Bug Fixes

* **resources:** add resource concrete defaults ([#4](https://github.com/open-platform-model/catalog_opm/issues/4)) ([8bd9eb3](https://github.com/open-platform-model/catalog_opm/commit/8bd9eb38e80dff638963c9b84e37818ec0e74066))

## [0.5.0](https://github.com/open-platform-model/catalog_opm/compare/v0.4.0...v0.5.0) (2026-05-31)


### Features

* **cue:** require CUE language version v0.17 ([#2](https://github.com/open-platform-model/catalog_opm/issues/2)) ([52ba0ab](https://github.com/open-platform-model/catalog_opm/commit/52ba0ab570b5b5a9d9289c520abfae0e9ba23dd2))

## [0.4.0](https://github.com/open-platform-model/catalog_opm/compare/v0.3.0...v0.4.0) (2026-05-30)


### Features

* bootstrap catalog_opm with the OPM core catalog ([167887a](https://github.com/open-platform-model/catalog_opm/commit/167887a9787f77ddee36f0d2a0b748c9853eab53))
