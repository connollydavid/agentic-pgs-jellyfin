# MEMORY.md

## Session Log

- 2026-11-28 — Bring-up day. The entrance shim installed the toolset
  (host-lifecycle 0.50.0 + host-lint 0.18.1, digest-checked against the host
  install manifest) and scaffolded the rooms. Two findings recorded:
  (1) `host-lifecycle init` prefixes `agentic-` itself, so passing a name
  already normalized by install.sh produced `agentic-agentic-pgs-jellyfin`;
  renamed to `agentic-pgs-jellyfin` (no git history moved; the scaffold
  commit was amended pre-publication). (2) The host repo's install manifest
  is behind the template it names: the manifest pins template-revision
  `44b4c84` with lifecycle v0.50.0, while the scaffold stamped `45e8d85`
  (which pins lifecycle v0.64.1, the release the flow needs for `install`,
  `goal`, `entrance`, `reconcile`). L replaced the PATH binary with the
  v0.64.1 darwin-arm64 release (sha256
  `bd563cb9d1fa3c95e89f5dcd41f26d1b67137a22f998074a3301a308b87a919b`); the
  install receipt on this machine still records the v0.50.0 install.sh set.
- 2026-11-28 — Bring-up continued to the completeness gate. Carried the spine
  verbatim from host-template at 45e8d85 (AGENTS.md, STRUCTURE.md, CLAUDE.md,
  call/0000, cast/, plan/ seed, link-skills.sh); wired the template and four
  tool submodules at the template's own pins; embedded host-lint and
  host-lifecycle in the Where room at those pins, materialized, and installed
  the commit gate (host-lint v0.24.1 darwin-arm64 release binary, sha
  `4c085f3891c51960f53e6a4820b7ba29e3df696a193e962a2ff39c33eb349867`,
  verified against the canonical hash; waiver call/0001). Recorded the
  bring-up phase receipts (verify still owed), the derived-inventory
  exclusions, and the harness doors. `validate`, `book --check`,
  `refs --check` (3 advisory bare tokens in the verbatim spine, left as
  carried), `reconcile`, and the prose audit are all clean; the naming sweep
  reports 7 advisory notes, all in verbatim template text, left as carried.
  One gap remains: both components declare `kani:` rungs upstream, so the
  gate requires host-prove on PATH, and this machine has no Rust toolchain
  (host-prove v0.3.0 publishes only a linux-musl binary) — the operator
  decides whether to install one. No remote is configured; every commit is
  local and unpushed.
