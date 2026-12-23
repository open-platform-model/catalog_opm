## Why

The TLS and TCP route transformers render `gateway.networking.k8s.io/v1alpha2`. The standard channel of
Gateway API does not serve that version: 1.5.1 and 1.6.0 serve TLSRoute at `v1` only, and 1.6.0 serves
TCPRoute at `v1` only. The API server refuses the object.

## What Changes

- Both transformers render `v1`.
- A TLS route without `hostnames` does not render, because `v1` requires the field.
- The doc comments of the two traits name the Gateway API version that the cluster needs.

## Before / After

**Before**

```cue
output: apiVersion: "gateway.networking.k8s.io/v1alpha2"
```

**After**

```cue
output: apiVersion: "gateway.networking.k8s.io/v1"
```

## Impact

The schemas of the two traits do not change. A cluster with an older Gateway API must upgrade it first:
1.5 for TLS routes, 1.6 for TCP routes. No module of the fleet uses either trait. Release class: `fix`.

## User stories

- As a module author, I want my TLS and TCP routes in a version that the cluster serves, so that the
  apply succeeds.

## Enhancement

None.
