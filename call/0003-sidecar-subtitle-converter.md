# The server drives the fork's converter as a configured sidecar binary

- Status: accepted
- Scope: jellyfin
- Date: 2026-11-28

## Context and Problem Statement

[plan/0002](../plan/0002-server-pgs-to-text/README.md) integrates the ffmpeg
fork's bitmap-to-text subtitle conversion into the Jellyfin server. Two
deployment shapes were possible:

1. Replace or patch Jellyfin's ffmpeg (the `jellyfin-ffmpeg` binary) with the
   fork, so every transcode path carries the conversion features.
2. Configure a separate converter binary that the server shells only for
   subtitle conversion.

Jellyfin's ffmpeg carries the server's hardware-acceleration patches (QSV,
NVENC, VideoToolbox and the rest); the fork carries the subtitle conversion
work on a plain upstream base at `pgs7-8.1`. Neither contains the other. The
[converter contract](../plan/0002-server-pgs-to-text/findings/converter-contract.md)
shows the conversion is a standalone full-file pass driven by ordinary CLI
arguments, so the server does not need the converter inside its transcode
graph.

## Decision

The server drives the fork's ffmpeg as a **configured sidecar binary**: a new
encoding-options path field names the converter; when the field is empty the
feature is off and behaviour is exactly today's. The converter is invoked only
for subtitle conversion (bitmap to text), on demand, with results cached in the
subtitle cache the server already owns. The negotiation override (offering a
bitmap stream as text) fires only when all of these hold:

1. the server option names an existing, executable converter binary;
2. the client's device profile declares a text acceptance (for example
   `vtt` with method `Hls`, or `srt` with method `External`);
3. the stream is a bitmap format the converter can read.

Any failure in the conversion path degrades to today's behaviour (burn-in),
never to a dropped subtitle. The server's own hardware-accelerated ffmpeg is
never replaced.

## Consequences

- Good: no packaging change is required to adopt the feature (point the option
  at a built fork binary); the transcode graph is untouched; the feature is
  off by default and reversible per server.
- Bad: operators must provision the converter binary and its Tesseract
  language data themselves until upstream packaging picks it up; the server
  must validate the binary at use, not just at configuration.
- Upstream posture: the server change is proposed upstream as a pull request
  with the option defaulting to empty; the converter binary itself is built
  from the fork, whose packaging is that fork's own concern.
