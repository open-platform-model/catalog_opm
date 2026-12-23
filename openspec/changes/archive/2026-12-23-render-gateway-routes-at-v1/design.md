## Context

The version of the rendered object belongs to the transformer, not to the trait contract. The fields that
the transformers render (`parentRefs`, `hostnames`, `rules[].backendRefs`) have the same shape in `v1`. One
rule is stricter: `v1` of TLSRoute requires `hostnames`. The trait keeps it optional.

## Goals / Non-Goals

**Goals:** both routes apply on a cluster with the standard channel of Gateway API 1.6.

**Non-Goals:** a choice of the version, and the move of the route traits to a provider.

## Decisions

- Render `v1` for both, with no option. `v1alpha2` of TCPRoute works only with the experimental channel.
- Refuse a TLS route without host names in the transformer, by a constraint on the value. A required field
  in `#TlsRouteSchema` would be a break of `tls-route@v1beta1`.

## Risks / Trade-offs

- [A cluster runs Gateway API below 1.5 or 1.6] -> the apply fails and names the missing kind version. The
  doc comments of the traits state the minimum.

## Durable decisions

None.
