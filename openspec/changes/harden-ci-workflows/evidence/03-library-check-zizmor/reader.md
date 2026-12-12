# Reader notes: cargo zizmor 1.33.1

Written by the session on 2026-12-12, from the sheet and from the GitHub API. No separate reader
agent ran: the session that wrote this plan could start none.

- Flags of the sheet: none.
- Look-alike name: none found. The crate and the GitHub project `zizmorcore/zizmor` share the name,
  and the release file of this change comes from that GitHub project.
- Newest stable release: v1.33.1 of 2026-11-22 is the newest release on 2026-12-12, and it is 20
  days old, so it is past a seven-day wait.
- Security reports: the project has one published advisory (2026-07-21, medium: debug logging
  prints the GitHub credentials that it was given). The scan of this change runs offline, with no
  token and no debug logging, and before the registry login of its job, so the advisory does not
  reach it. No `SECURITY.md` stands at the root of the repository or under `.github/`.
- The release file of v1.33.1 for linux amd64 has the sha256
  `3e6a301c7a820a2501915f5a9de8c0486da82bdec7965f068477538a98743d43`: the download gave it, and the
  GitHub API states the same digest for the release asset. The API lists two attestations for it.
- Scorecard and dependencies are unknown on the sheet. The change runs the prebuilt release file,
  checked against a committed sha256, and builds nothing from the crate.
