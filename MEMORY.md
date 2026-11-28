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
