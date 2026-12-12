# Facts from outside the tree

Read on 2026-12-12 with read-only calls of the GitHub API (`gh api`, `gh pr diff`, `gh run list`,
`gh release list`). Nothing was written.

## The required check of `main`

The repository ruleset of `main` (id 24450739) requires one status check, `Validate catalog`. It
also requires a pull request, with no approval, and refuses a deletion and a force push. The
classic branch protection names the same check. `Validate catalog` is the job `ci` of
`.github/workflows/ci.yml`. The job also runs on the release branch, where `release.yml`
dispatches it.

So a scan that must hold a pull request back runs as steps of that job. A job of its own would
report, and would not block a merge.

## The open pull requests that touch workflows

| Pull request | What it changes | This change |
| --- | --- | --- |
| 182, Dependabot | The `uses:` line of the App token step, `release.yml:48`, to v3.4.0 | Adds four lines at the end of the `with:` block of that step, three lines below. It does not edit the `uses:` line. |
| 181, Dependabot | The `uses:` line of Setup Go in `branch-publish.yml` and `ci.yml`, to v7.1.0 | Edits no Setup Go step. |

Whichever merges first, the other needs at most a rebase.

## The App token step that names its scope

The action `actions/create-github-app-token` at the pinned commit `64ab729a` (v3.3.0) takes the
inputs `owner`, `repositories` and one `permission-<name>` input for each permission of an App
(read in its `action.yml` at that commit).

`library` has used this form in its release workflow since 2026-10-04 (its commit `58f81515`):

```yaml
          owner: ${{ github.repository_owner }}
          repositories: ${{ github.event.repository.name }}
          permission-contents: write
          permission-pull-requests: write
```

Since then `library` cut three releases through release-please with that token (v1.0.0-beta.8 on
2026-10-08, beta.9 on 2026-10-09, beta.10 on 2026-10-23), and none of its last 30 release runs
failed. So release-please works with these two permissions: it pushes the release branch, opens
and labels the release pull request, and makes the tag and the release.

The release job of this repo does one thing more with the token: it pushes the commit that
advances the version to the release branch. That push changes one CUE file and no workflow file,
so `contents: write` covers it. No run has shown this yet.

## The repository

`open-platform-model/catalog_opm` is public, and its default branch is `main`.
