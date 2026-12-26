## Context

`#nameConstraint` fails without the name. The pods of a StatefulSet carry the label
`controller-revision-hash` with `<name>-<hash>`, and the hash has up to 10 digits.

## Goals / Non-Goals

**Goals:** refuse what a cluster refuses, and nothing that runs today.

**Non-Goals:** fewer findings for a volume without any source; the message of the Service name.

## Decisions

- The transformers refuse the length, not the schema.
- The StatefulSet limit is 54, not 52: 53 and 54 still start pods for some hashes.
- The stateful name constraint keeps the characters and drops the length.
- No schema of this change declares a default for `readOnly`: an author's own default must stay the only one.
- The advice on a long name is `metadata.resourceName`, which keeps the claims.

## Risks / Trade-offs

- [A StatefulSet of 55 characters or more that runs by a short hash is refused] -> at most 2 of 1000 hashes;
  the upgrade page says to stay on 4.10.1.

## Durable decisions

The home of a length limit, and the two traps of its message: `docs/name-constraints.md`.
