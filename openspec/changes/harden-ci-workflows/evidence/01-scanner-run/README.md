# The scanner on today's tree

Run on 2026-12-12 in a worktree of `main` at `1dbaa13`, with zizmor 1.33.1 (the release file for
linux amd64, checked against its sha256). Outside tool: this folder shows what the scanner reports.

```sh
zizmor --offline --no-progress .                      # regular-before.txt, exit code in regular-before.exit
zizmor --offline --no-progress --persona pedantic .   # pedantic-before.txt
zizmor --offline --no-progress --persona auditor .    # auditor-before.txt
```

## The default level: 11 findings, exit 14

| Audit | Where | What it is |
| --- | --- | --- |
| `template-injection` | `ci.yml:108`, `branch-publish.yml:93`, `release.yml:92`, `:233`, `:322` | The token and the actor stand in the text of the registry login script |
| `github-app` | `release.yml:48` | The release App token names no permission, so it holds every permission of the installation |
| `unpinned-uses` | `docs.yml:96`, `:111`, `:164`, `release.yml:366` | The docs-kit `publish.yml` is called by release tag |
| `dangerous-triggers` | `cascade-gates.yml:17` | The workflow runs on `pull_request_target` |

Against the list of 2026-10-27: every finding was on it. The list marked the trigger of
`cascade-gates.yml` as "after GA"; the scanner reports it at the default level, so the plan must
fix it or except it.

## The stricter levels: 22 more, all of low severity

- `template-injection` at low severity, six: the five lines above, and `release.yml:180`
  (`github.repository` in the text of a script).
- `undocumented-permissions`, twelve: a permission with no comment that says why.
- `concurrency-limits`, four: a workflow with no concurrency group.

The auditor level reports the same 33 findings as the pedantic level.
