# 0021: Leave debug info out of everyday builds

Date: 2026-12-22
Status: Accepted

## Context

Cargo's `dev` profile adds full debug info to every package by default, including third-party ones. Most builds never go near a debugger, but all of them pay for it in disk space. Building envgen and its tests took 745 MiB with debug info and 465 MiB without it, in about the same time.

Every version bump also leaves the previous build of envgen in `target/`, and nothing removed it.

## Decision

- `[profile.dev]` sets `debug = 0`.
- `[profile.debugging]` has full debug info for envgen's own code. `[profile.profiling]` is a release build with line numbers.
- `make clean` removes envgen's own output in every profile and keeps compiled third-party packages. It uses `cargo clean -p envgen`, because the pinned Cargo 1.91.1 has no `cargo clean --workspace`.

## Consequences

- A panic still names its file and line. Other backtrace frames show only function names.
- To use a debugger, build with `cargo build --profile debugging`.
- The `release` profile and the published crate don't change.
