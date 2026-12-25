#!/usr/bin/env bash
set -euo pipefail

# default-check.sh — refuse `x | *d` where x is a field reference.
#
# WHY: in CUE the marked default wins over a concrete value that is not marked,
# so `spec.size | *"1Gi"` is always "1Gi": the value of the author is dropped
# without an error, and `cue vet` passes. Guard the field, or pick with a list:
#   [if x != _|_ {x}, d][0]
# A type as the other arm is right (`string | *"a"`, `c.#Name | *x`).
#
# Text only: one line at a time, comments and string contents left out.
# Run from the repo root. Usage: bash .tasks/default-check.sh <module_dir>

export LC_ALL=C

module="${1:?Usage: bash .tasks/default-check.sh <module_dir>}"

# scan prints "<line>:<text>" for each refused line on stdin.
scan() {
  perl -ne '
    BEGIN { $types = qr/^(?:string|int|uint|bool|number|bytes|float|null|true|false|_|u?int(?:8|16|32|64|128)|float(?:32|64)|rune)$/ }
    my $code = $_;
    $code =~ s/"(?:[^"\\]|\\.)*"/""/g;
    $code =~ s{//.*}{};
    my $ref = qr/[A-Za-z_#][A-Za-z0-9_#]*(?:\??\.[A-Za-z0-9_#]+|\[[^\[\]]*\])*/;
    my @arms;
    push @arms, $1 while $code =~ /(?:^|[:(\[,=&{])\s*($ref)\s*\|\s*\*/g;
    push @arms, $1 while $code =~ /\*\s*(?:""|-?[0-9][0-9.]*|true|false|\[\]|\{\})\s*\|\s*($ref)/g;
    for my $arm (@arms) {
      next if $arm =~ $types;
      next if $arm =~ /(?:^|\.)#[A-Z][A-Za-z0-9_]*$/;
      print "$.:$_";
      last;
    }
  '
}

# The check checks itself first: each line of the first list must be refused,
# and none of the second.
for bad in 'name: vol.name | *vName' 'accessModes: [volume.claim.accessMode | *"ReadWriteOnce"]' \
  'x: *"a" | spec.name' 'x: port | *80' 'x: (cfg["a"] | *1)'; do
  [ -n "$(printf '%s\n' "$bad" | scan)" ] || { echo "default-check: does not refuse: $bad" >&2; exit 1; }
done
for good in 'x: string | *"a"' 'x: *#names.dns.short | c.#ServiceNameType' 'x: [...] | *[]' \
  'x: bool | *true' 'x: *null | {...}' '// x: a.b | *"c"' 'x: "a.b | *c"' 'x: *"Opaque" | "kubernetes.io/tls"'; do
  [ -z "$(printf '%s\n' "$good" | scan)" ] || { echo "default-check: refuses: $good" >&2; exit 1; }
done

fail=0
while IFS= read -r -d '' file; do
  found="$(scan <"$file")"
  if [ -n "$found" ]; then
    printf '%s\n' "$found" | sed "s|^|FAIL: $file:|" >&2
    fail=1
  fi
done < <(find "$module" -name '*.cue' -not -path '*/cue.mod/*' -print0 | sort -z)

if [ "$fail" -ne 0 ]; then
  echo "A field reference as an arm beside a marked default: the default always wins." >&2
  exit 1
fi
echo "OK: no default hides a field reference."
