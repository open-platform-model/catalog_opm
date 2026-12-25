## Context

The StatefulSet transformer mounted the claims that the PVC transformer renders. Kubernetes allows no later change of
a claim template.

## Goals / Non-Goals

**Goals:** one disk for each copy, also with one copy, with no setting; both majors on one Platform.

**Non-Goals:** any other breaking change; growing a disk through the catalog.

## Decisions

- One definition, `#OwnDisks`, read by both transformers, keyed on the match label that the StatefulSet transformer
  requires. A second sign would let a claim be left out without a template.
- Template labels: component name, instance name, volume key. No version, managed-by, instance UUID or annotation:
  each can change, and the template cannot.
- No `persistentVolumeClaimRetentionPolicy`: the Kubernetes default keeps the claims.
- Claims named to match the templates, rendered by OPM, were rejected: OPM would then prune them on a scale down.

## Risks / Trade-offs

- [A running application is refused until its disk is moved] -> the migration page.
- [A forced recreate starts an application on an empty disk] -> the migration page says to turn it off.
- [A size change is refused] -> the page gives the way: grow the claims, delete the StatefulSet, keep the pods.

## Durable decisions

The version segments move with each major, and the rules of a claim template: `references/authoring-rules.md`.
