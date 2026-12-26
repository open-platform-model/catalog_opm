package schemas

import (
	"encoding/json"
	"math"
	"strconv"
	"strings"
)

// #NormalizeCPU normalizes CPU input to Kubernetes canonical form.
//   number: interpreted as whole/fractional cores (2 → "2", 0.5 → "500m", 2.5 → "2500m")
//   string: millicores or cores, normalized ("2000m" → "2", "0.5" → "500m", "2" → "2")
//
// Note: "in" is a regular (non-hidden) field so that if-guards evaluate correctly
// when the definition is unified from outside this package.
#NormalizeCPU: {
	in:  number | string
	out: string

	// WHY one path over the text of the value: the interpolation applies the
	// author's own default, also in a union such as number | string | *2, where
	// a branch for each type reads a default of the other type and fails.
	let text = "\(in)"

	// A number is rounded to the nearest millicore. A string of cores is
	// rounded up, as Kubernetes does. The JSON of the value tells which one it
	// is, also for the default of a union.
	let exact = [
		if text =~ "m$" {strconv.Atoi(strings.TrimSuffix(text, "m"))},
		strconv.ParseFloat(text, 64) * 1000,
	][0]
	let m = [
		if !strings.HasPrefix(json.Marshal(in), "\"") {math.Round(exact)},
		math.Ceil(exact),
	][0]
	if math.Mod(m, 1000) == 0 {
		out: strconv.FormatInt(div(m, 1000), 10)
	}
	if math.Mod(m, 1000) != 0 {
		out: strconv.FormatInt(m, 10) + "m"
	}
}

// A memory quantity as a string: a number with a binary or decimal unit. A
// bare number of bytes is not taken, because the number 4 here means 4 GiB.
#MemoryPattern: #"^[0-9]+(\.[0-9]+)?([KMGTPE]i|[kMGTPE])$"#

// #NormalizeMemory normalizes memory input to Kubernetes binary format.
//   number: interpreted as GiB (4 → "4Gi", 0.5 → "512Mi")
//   string: passthrough, a number with a unit ("256Mi", "4Gi", "512M")
//
// Note: "in" is a regular (non-hidden) field so that if-guards evaluate correctly
// when the definition is unified from outside this package.
#NormalizeMemory: {
	in:  number | string
	out: string & =~#MemoryPattern
	if (in & number) != _|_ {
		if math.Remainder(in, 1) == 0 {
			out: "\(math.Round(in))Gi"
		}
		if math.Remainder(in, 1) != 0 {
			out: "\(math.Round(in*1024))Mi"
		}
	}
	if (in & string) != _|_ {
		out: in & =~#MemoryPattern
	}
}
