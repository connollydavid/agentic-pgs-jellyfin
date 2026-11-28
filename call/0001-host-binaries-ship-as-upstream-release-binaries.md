# The host-* gate binaries ship as upstream release binaries until a local reproducible build exists

- Status: accepted
- Scope: host-lint, host-lifecycle
- Date: 2026-11-28

## Context and Problem Statement

This host's Where room carries the two host-* binaries it gates and receipts:
`host-lint` (the commit gate, pinned at the commit host-template 45e8d85 pins for
its own `tools/host-lint` submodule) and `host-lifecycle` (the generator). The
reproducible-build rule in the spine records the build recipe, toolchain, and
deployed artifact hash per component, so that a clean rebuild from the pin
equals what is deployed.

This machine has no Rust toolchain installed, and no container runtime was
consulted. The binaries deployed here are the upstream GitHub releases of the
pinned tags, downloaded over TLS from the official repositories:

- `host-lint` v0.24.1 (tag `v0.24.1` resolves to the pin `db4a0d2026596ac21c3e089bf11d3738fb2d3b78`),
  darwin-arm64 asset, sha256
  `4c085f3891c51960f53e6a4820b7ba29e3df696a193e962a2ff39c33eb349867`,
  placed at `target/release/host-lint` in the canonical worktree.
- `host-lifecycle` v0.64.1 (tag `v0.64.1` resolves to the pin `e43bfd7e9d2997c769906897d58dddd072e703c4`),
  darwin-arm64 asset, sha256
  `bd563cb9d1fa3c95e89f5dcd41f26d1b67137a22f998074a3301a308b87a919b`,
  installed at `~/.local/bin/host-lifecycle`.

A release binary is not a byte-reproducible artifact of a recorded local
toolchain, so the stanza carries this waiver instead of a `toolchain` pin.

## Decision

Carry `repro-waiver` on `host-lint` (the gate provider, whose artifact this
host deploys) citing this decision, and record the downloaded release binary
as the interim `artifact`. `host-lifecycle` records no artifact here (it has
no local consumer; it is the tool on PATH).

## Consequences

- Good: the gate runs from the exact upstream build of the pinned tag; the
  recipe records the interim provenance honestly instead of a build recipe
  nobody ran.
- Bad: reproducibility is not proven; `software --verify-build` warns and
  skips the rebuild comparison for `host-lint` while this waiver stands.
- Retire this waiver when a local reproducible build exists: install a Rust
  toolchain (the template anchors on `rust:1.95.0`), build from the pin in the
  canonical worktree, record `toolchain`/`build`, and re-pin the artifact hash.
