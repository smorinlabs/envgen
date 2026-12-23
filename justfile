# envgen — Environment File Generator CLI
# Thin wrapper over Makefile (single source of truth per ADR-0012).

default:
    @just --list

# Run all checks (core, msrv, security)
[group('workflow')]
check:
    make check

# Run core checks (rust, yaml fixtures, json schema, actionlint, package contents)
[group('quality')]
check-core:
    make check-core

# Run Rust checks (clippy, fmt --check, tests)
[group('quality')]
check-rust:
    make check-rust

# Run MSRV verification
[group('quality')]
check-msrv:
    make check-msrv

# Run security/dependency checks (cargo-audit, cargo-machete, typos)
[group('security')]
check-security:
    make check-security

# Remove envgen's own build output; compiled third-party packages stay
[group('workflow')]
clean:
    make clean

# Validate commit messages ahead of origin/main against Conventional Commits (matches conventional-commits.yml)
[group('quality')]
verify-commits:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! git rev-parse --verify origin/main >/dev/null 2>&1; then
        echo "[verify-commits] origin/main not found; skipping."
        exit 0
    fi
    if ! git rev-parse --verify -q HEAD >/dev/null; then
        echo "[verify-commits] HEAD has no commits; skipping."
        exit 0
    fi
    ahead="$(git rev-list --count "origin/main..HEAD")"
    if [ "$ahead" -eq 0 ]; then
        echo "[verify-commits] No commits ahead of origin/main; skipping."
        exit 0
    fi
    pattern='^(build|chore|ci|docs|feat|fix|perf|refactor|revert|test)(\([a-zA-Z0-9._/-]+\))?(!)?: .+'
    failed=0
    while IFS=$'\t' read -r sha subject; do
        [ -z "$sha" ] && continue
        if ! grep -Eq "$pattern" <<<"$subject"; then
            echo "ERROR: commit $sha does not match Conventional Commits: $subject" >&2
            failed=1
        fi
    done < <(git log --no-merges --format='%h%x09%s' "origin/main..HEAD")
    if [ "$failed" -ne 0 ]; then
        exit 1
    fi
    echo "[verify-commits] Verified $ahead commit(s) ahead of origin/main."

# Run local CI parity checks for the current OS (override via LOCAL_CI_OS_OVERRIDE=Linux|Darwin; pass --dry-run to preview)
[group('workflow')]
[positional-arguments]
ci-local *args:
    #!/usr/bin/env bash
    set -euo pipefail
    dry_run=0
    for arg in "$@"; do
        case "$arg" in
            --dry-run) dry_run=1 ;;
            *) echo "Unknown option for ci-local: $arg (supported: --dry-run)" >&2; exit 2 ;;
        esac
    done
    raw_os="${LOCAL_CI_OS_OVERRIDE:-$(uname -s)}"
    case "$raw_os" in
        Darwin|darwin|macOS|macos) target_os="macos" ;;
        Linux|linux)               target_os="linux" ;;
        *) echo "Unsupported OS for ci-local: ${raw_os}" >&2; exit 1 ;;
    esac
    echo "[ci-local] target_os=${target_os}"
    if [ "$dry_run" -eq 1 ]; then
        echo "[ci-local] DRY RUN (${target_os}):"
        if [ "$target_os" = "macos" ]; then
            echo "  just check-rust"
            echo "  just verify-commits"
            echo "  [ci-local] SKIP (Linux-only): check-core (yaml-fixtures, schema, lint-actions, package-contents), check-msrv, check-security"
        else
            echo "  just check-core"
            echo "  just check-msrv"
            echo "  just check-security"
            echo "  just verify-commits"
        fi
        exit 0
    fi
    command -v make >/dev/null 2>&1 || { echo "ERROR: make not found on PATH." >&2; exit 1; }
    command -v cargo >/dev/null 2>&1 || { echo "ERROR: cargo not found. Install Rust from https://rustup.rs/." >&2; exit 1; }
    cargo fmt --version >/dev/null 2>&1 || { echo "ERROR: rustfmt not found. Run: make install-rust-tools" >&2; exit 1; }
    cargo clippy --version >/dev/null 2>&1 || { echo "ERROR: clippy not found. Run: make install-rust-tools" >&2; exit 1; }
    if [ "$target_os" = "macos" ]; then
        just check-rust
        just verify-commits
        echo "[ci-local] SKIP (Linux-only): check-core (yaml-fixtures, schema, lint-actions, package-contents), check-msrv, check-security"
    else
        make check-tools-core check-tools-msrv check-tools-security
        just check-core
        just check-msrv
        just check-security
        just verify-commits
    fi
