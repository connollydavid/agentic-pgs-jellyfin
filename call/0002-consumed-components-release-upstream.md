# The consumed components release in their upstreams

- Status: accepted
- Scope: jellyfin, FFmpeg
- Date: 2026-11-28

## Context and Problem Statement

The Where room carries two components this host consumes but does not
productize: the Jellyfin server (pinned at master `51a3e2d4`) and the ffmpeg
fork (branch `pgs7-8.1` at `a7ffc46c`). The lifecycle's release phase is
recurring per component and demands a receipt; yet neither component's
artifacts are built or shipped by this host. The host's work product for
[plan/0002](../plan/0002-server-pgs-to-text/README.md) is server-side
integration code that travels back to the components' own upstreams as pull
requests.

## Decision

Record the release phase for both components as a skip citing this decision,
for as long as this host ships no binary of theirs. No `deploy`, `artifact`,
`toolchain`, or `deps-bundle` lines are recorded for these components; a
reproducible-build recipe is owed only if this host starts shipping one of
them (for example a patched jellyfin-ffmpeg package).

## Consequences

- Good: the release lane tells the truth (no release exists here); the gate
  re-opens if the posture changes silently.
- Bad: anyone wanting a binary of the integrated server builds it themselves
  or waits for upstream packaging.
- Retire: the day this host ships a component binary, record a `done` release
  receipt with the full reproducible recipe and re-pin the artifact hash.
