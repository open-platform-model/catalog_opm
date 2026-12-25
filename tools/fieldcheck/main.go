// Command fieldcheck fails on a setting that a member accepts and no output
// carries. The fixtures in src/transformers/every_field_fixtures.cue hold the
// inputs, the accepted exceptions and the refusals.
package main

import (
	"encoding/base64"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"path"
	"slices"
	"sort"
	"strings"

	"cuelang.org/go/cue"
	"cuelang.org/go/cue/cuecontext"
	"cuelang.org/go/cue/load"
)

// sentinel marks a text that only its own field holds, so that it counts
// wherever it appears in an output. Every other value needs its key too.
const sentinel = "zz"

func main() {
	module := flag.String("module", "../../src", "the CUE module root")
	flag.Parse()
	problems, err := run(*module)
	if err != nil {
		fmt.Fprintln(os.Stderr, "fieldcheck:", err)
		os.Exit(1)
	}
	for _, p := range problems {
		fmt.Fprintln(os.Stderr, "FAIL:", p)
	}
	if len(problems) > 0 {
		os.Exit(1)
	}
	fmt.Println("OK: every setting is rendered, refused or listed with a reason.")
}

func run(module string) ([]string, error) {
	ctx := cuecontext.New()
	build := func(pkg string) (cue.Value, error) {
		inst := load.Instances([]string{pkg}, &load.Config{Dir: module, Tags: []string{"fixtures"}})[0]
		if inst.Err != nil {
			return cue.Value{}, inst.Err
		}
		v := ctx.BuildInstance(inst)
		return v, v.Err()
	}
	catalog, err := build(".")
	if err != nil {
		return nil, fmt.Errorf("load the catalog: %w", err)
	}
	fixtures, err := build("./transformers")
	if err != nil {
		return nil, fmt.Errorf("load the fixtures: %w", err)
	}

	// Every setting that the spec of a member accepts.
	schema := map[string]bool{}
	for _, kind := range []string{"#resources", "#traits", "#blueprints"} {
		it, err := catalog.LookupPath(cue.ParsePath(kind)).Fields()
		if err != nil {
			return nil, fmt.Errorf("%s: %w", kind, err)
		}
		for it.Next() {
			walkSchema(it.Value().LookupPath(cue.ParsePath("spec")), nil, schema)
		}
	}

	if os.Getenv("DUMP") != "" {
		for p := range schema {
			fmt.Println("S", p)
		}
	}

	var exempt map[string]string
	if err := fixtures.LookupPath(cue.ParsePath("#Unrendered")).Decode(&exempt); err != nil {
		return nil, fmt.Errorf("#Unrendered: %w", err)
	}
	used := map[string]bool{}
	excused := func(p string) bool {
		found := false
		for pattern := range exempt {
			if matches(pattern, p) {
				used[pattern], found = true, true
			}
		}
		return found
	}

	var problems []string
	set := map[string]bool{}
	it, err := fixtures.LookupPath(cue.ParsePath("#EveryField")).Fields()
	if err != nil {
		return nil, fmt.Errorf("#EveryField: %w", err)
	}
	for it.Next() {
		name := it.Selector().String()
		var in, out any
		if err := decode(it.Value(), "in", &in); err != nil {
			return nil, fmt.Errorf("%s input: %w", name, err)
		}
		if err := decode(it.Value(), "out", &out); err != nil {
			return nil, fmt.Errorf("%s output: %w", name, err)
		}
		index := outputs{keyed: map[string]bool{}}
		index.add("", out)
		for _, l := range leaves(in, nil, "", schema) {
			set[canonical(l.path)] = true
			// An empty text is a setting that is off.
			if l.value != "" && !index.holds(l) && !excused(canonical(l.path)) {
				problems = append(problems, fmt.Sprintf("%s: %s = %s is in no output", name, l.path, l.value))
			}
		}
	}

	for s := range schema {
		if p := canonical(s); !covered(p, set) && !excused(p) {
			problems = append(problems, fmt.Sprintf("%s: no fixture of #EveryField sets it", p))
		}
	}
	for pattern := range exempt {
		if !used[pattern] {
			problems = append(problems, fmt.Sprintf("#Unrendered %q excuses nothing: remove it", pattern))
		}
	}

	refusals, err := fixtures.LookupPath(cue.ParsePath("#Refused")).Fields()
	if err != nil {
		return nil, fmt.Errorf("#Refused: %w", err)
	}
	for refusals.Next() {
		r := refusals.Value()
		done := r.LookupPath(cue.ParsePath("render")).
			FillPath(cue.MakePath(cue.Def("component")), r.LookupPath(cue.ParsePath("component"))).
			LookupPath(cue.ParsePath("output"))
		want, err := r.LookupPath(cue.ParsePath("names")).String()
		if err != nil {
			return nil, fmt.Errorf("%s: names: %w", refusals.Selector(), err)
		}
		err = done.Validate(cue.Concrete(true))
		switch {
		case err == nil:
			problems = append(problems, fmt.Sprintf("%s: the render accepts it", refusals.Selector()))
		case !strings.Contains(fmt.Sprint(err), want):
			problems = append(problems, fmt.Sprintf("%s: the refusal does not name %q: %v", refusals.Selector(), want, err))
		}
	}
	sort.Strings(problems)
	return slices.Compact(problems), nil
}

func decode(v cue.Value, field string, into *any) error {
	data, err := v.LookupPath(cue.ParsePath(field)).MarshalJSON()
	if err != nil {
		return err
	}
	return json.Unmarshal(data, into)
}

// canonical spells the one path of a setting that several places of a spec
// accept: a blueprint holds the settings of its traits, sidecar and init
// containers are containers, and a volume mount embeds a volume.
func canonical(p string) string {
	steps := strings.Split(p, ".")
	if strings.HasSuffix(steps[0], "Workload") && len(steps) > 1 {
		steps = steps[1:]
	}
	if (steps[0] == "initContainers" || steps[0] == "sidecarContainers") && len(steps) > 2 {
		steps = append([]string{"container"}, steps[2:]...)
	}
	mount := []string{"mountPath", "subPath", "readOnly", "mountPropagation", "name"}
	if len(steps) > 3 && steps[1] == "volumeMounts" && !slices.Contains(mount, steps[3]) {
		steps = append([]string{"volumes", "*"}, steps[3:]...)
	}
	return strings.Join(steps, ".")
}

// walkSchema records the path of every scalar that v accepts. A map key and a
// list index read as "*". A struct that names no field is passed through as it
// is written, so it is one setting.
func walkSchema(v cue.Value, at []string, found map[string]bool) {
	if len(at) > 12 {
		return
	}
	record := func() {
		if len(at) > 0 {
			found[strings.Join(at, ".")] = true
		}
	}
	if op, args := v.Expr(); op == cue.OrOp && v.IncompleteKind()&cue.StructKind != 0 {
		for _, a := range args {
			walkSchema(a, at, found)
		}
		return
	}
	kind := v.IncompleteKind()
	if kind == cue.BottomKind {
		// A struct whose comprehensions wait for a value reads as bottom.
		kind = cue.StructKind
	}
	switch kind {
	case cue.StructKind:
		n := 0
		it, err := v.Fields(cue.Optional(true))
		if err == nil {
			for it.Next() {
				// A field typed _|_ is one that a disjunction arm forbids.
				if forbidden(it.Value()) {
					continue
				}
				n++
				walkSchema(it.Value(), append(slices.Clone(at), it.Selector().Unquoted()), found)
			}
		}
		if p := v.LookupPath(cue.MakePath(cue.AnyString)); p.Exists() && p.IncompleteKind() != cue.TopKind {
			n++
			walkSchema(p, append(slices.Clone(at), "*"), found)
		}
		if n == 0 {
			record()
		}
	case cue.ListKind:
		if item, ok := itemOf(v); ok {
			walkSchema(item, append(slices.Clone(at), "*"), found)
			return
		}
		record()
	default:
		record()
	}
}

// itemOf returns the type of a list's items. A list written as a conjunction,
// such as [_, ...] & [...T], names it on one side only.
func itemOf(v cue.Value) (cue.Value, bool) {
	item := v.LookupPath(cue.MakePath(cue.AnyIndex))
	if item.Exists() && item.IncompleteKind() != cue.TopKind {
		return item, true
	}
	if first := v.LookupPath(cue.MakePath(cue.Index(0))); first.Exists() && first.IncompleteKind() != cue.TopKind {
		return first, true
	}
	if op, args := v.Expr(); op == cue.AndOp {
		for _, a := range args {
			if item, ok := itemOf(a); ok {
				return item, true
			}
		}
	}
	return cue.Value{}, false
}

func forbidden(v cue.Value) bool {
	err := v.Err()
	return err != nil && strings.Contains(err.Error(), "explicit error")
}

type leaf struct {
	path, key, value string
}

// leaves lists the scalars of an input. A key that the schema does not name at
// its place is a map key and reads as "*" in the path. The key of a leaf is the
// name the author wrote, and a list item takes the key of its list.
func leaves(v any, at []string, key string, schema map[string]bool) []leaf {
	var out []leaf
	switch t := v.(type) {
	case map[string]any:
		for k, child := range t {
			step := k
			if !named(schema, append(slices.Clone(at), k)) {
				step = "*"
			}
			out = append(out, leaves(child, append(slices.Clone(at), step), k, schema)...)
		}
	case []any:
		for _, child := range t {
			out = append(out, leaves(child, append(slices.Clone(at), "*"), key, schema)...)
		}
	default:
		out = append(out, leaf{strings.Join(at, "."), key, fmt.Sprint(t)})
	}
	return out
}

func named(schema map[string]bool, at []string) bool {
	p := strings.Join(at, ".")
	for s := range schema {
		if s == p || strings.HasPrefix(s, p+".") {
			return true
		}
	}
	return false
}

func covered(p string, set map[string]bool) bool {
	for s := range set {
		if s == p || strings.HasPrefix(s, p+".") || strings.HasPrefix(p, s+".") {
			return true
		}
	}
	return false
}

// matches reports whether pattern names p. "*" stands for one step, and a
// trailing "**" for any rest.
func matches(pattern, p string) bool {
	pp, ps := strings.Split(pattern, "."), strings.Split(p, ".")
	if last := len(pp) - 1; pp[last] == "**" {
		if len(ps) < last {
			return false
		}
		pp, ps = pp[:last], ps[:last]
	}
	if len(pp) != len(ps) {
		return false
	}
	for i := range pp {
		if ok, _ := path.Match(pp[i], ps[i]); !ok {
			return false
		}
	}
	return true
}

// alias names the output keys that carry an input key of another name.
var alias = map[string][]string{
	"accessMode":     {"accessModes"},
	"automountToken": {"automountServiceAccountToken"},
	"backendPort":    {"port"},
	"count":          {"replicas"},
	"exposedPort":    {"port", "nodePort"},
	"hostIpc":        {"hostIPC"},
	"hostPid":        {"hostPID"},
	"max":            {"maxReplicas"},
	"pullPolicy":     {"imagePullPolicy"},
	"min":            {"minReplicas"},
	"mode":           {"route.opmodel.dev/tls-mode"},
	"preStopCommand": {"command"},
	"runtimeClass":   {"runtimeClassName"},
	"scheduleCron":   {"schedule"},
	"size":           {"storage"},
	"storageClass":   {"storageClassName"},
	"targetPort":     {"containerPort"},
}

type outputs struct {
	keyed map[string]bool // "key=value"
	texts []string
}

func (o *outputs) add(key string, v any) {
	switch t := v.(type) {
	case map[string]any:
		for k, child := range t {
			o.texts = append(o.texts, k)
			o.add(k, child)
		}
	case []any:
		for _, child := range t {
			o.add(key, child)
		}
	default:
		o.keyed[strings.ToLower(key+"="+fmt.Sprint(t))] = true
		if s, ok := t.(string); ok {
			o.texts = append(o.texts, s)
		}
	}
}

func (o *outputs) holds(l leaf) bool {
	if strings.Contains(l.value, sentinel) {
		encoded := base64.StdEncoding.EncodeToString([]byte(l.value))
		return slices.ContainsFunc(o.texts, func(s string) bool {
			return strings.Contains(s, l.value) || s == encoded
		})
	}
	for _, k := range append([]string{l.key}, alias[l.key]...) {
		if o.keyed[strings.ToLower(k+"="+l.value)] {
			return true
		}
	}
	return false
}
