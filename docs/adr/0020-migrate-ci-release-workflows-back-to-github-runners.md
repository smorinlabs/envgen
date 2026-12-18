# 0020: Migrate CI and release workflows back to GitHub-hosted runners
Date: 2026-12-17
Status: Accepted

Supersedes [ADR-0018](0018-migrate-ci-release-workflows-to-blacksmith-runners.md)
and [ADR-0019](0019-complete-blacksmith-migration-and-accept-the-release-dependency.md).

## Context

ADR-0018 and ADR-0019 moved CI, PR validation, Homebrew tap automation, and
release workflows from GitHub-hosted runners to Blacksmith runners
(`blacksmith-4vcpu-ubuntu-2404`, `blacksmith-6vcpu-macos-latest`,
`blacksmith-4vcpu-windows-2025`).

Because `smorinlabs/envgen` is a public repository, standard GitHub-hosted
runners (`ubuntu-24.04`, `windows-2025`, `macos-latest`) are free and unlimited
with 4 vCPU / 16 GB RAM on Linux and Windows and 3-core Apple Silicon on macOS.
Blacksmith bills per minute (rounded up per job) even on public repositories, so
keeping a public repository on Blacksmith incurs avoidable runner spend.

## Decision

Move all CI, PR validation, Homebrew tap, and release workflow jobs back to
free standard GitHub-hosted runners:

- Linux jobs: `blacksmith-4vcpu-ubuntu-2404` -> `ubuntu-24.04`
- macOS jobs: `blacksmith-6vcpu-macos-latest` -> `macos-latest`
- Windows jobs (`release.yml` build matrix): `blacksmith-4vcpu-windows-2025` -> `windows-2025`
- Remove `.github/actionlint.yaml`, which only existed to whitelist custom
  `blacksmith-*` labels for `actionlint`.
- Remove the Blacksmith outage runbook section from `RELEASING.md` and update
  the `publish-fallback.yml` comment accordingly.

Keep the `os` / `runner` separation in `release.yml`'s `verify` and `build`
matrices so step conditionals remain untouched and future runner changes stay
localized.

## Consequences

- CI and release jobs run at zero runner cost on GitHub's free public-repo
  standard runners.
- Eliminates the third-party Blacksmith GitHub App dependency and single point
  of failure documented in ADR-0019.
- macOS jobs run on GitHub's standard 3-core Apple Silicon runner rather than
  Blacksmith's 6-vCPU macOS runner, which may modestly increase macOS job wall
  clock time.

## References/links

- `.github/workflows/ci.yml`
- `.github/workflows/conventional-commits.yml`
- `.github/workflows/homebrew-tap-pr.yml`
- `.github/workflows/publish-fallback.yml`
- `.github/workflows/release.yml`
- `RELEASING.md`
- [ADR-0018](0018-migrate-ci-release-workflows-to-blacksmith-runners.md)
- [ADR-0019](0019-complete-blacksmith-migration-and-accept-the-release-dependency.md)
