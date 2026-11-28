# Upstream posture: contributing the integration

The plan for moving this work into the projects that own it. Nothing here
blocks local use; everything here is a proposal awaiting the fork's own
release process.

## The Jellyfin server change (this patch series)

The four commits in `~/jellyfin-pgs-to-text-patches.zip` are the contribution
unit for [jellyfin/jellyfin](https://github.com/jellyfin/jellyfin). The PR
shape:

- **Title**: "Server-side bitmap-to-text subtitle conversion for clients that
  accept text".
- **Body**: the problem (PGS forces burn-in, the most expensive transcode),
  the design (a configured sidecar converter; the negotiation override gated
  on the client's declared text acceptance; rendition advertisement for
  converted tracks; the legacy `stream.vtt` route answered), the evidence
  (the round trip, the suites, the live device proof), and the feature being
  off by default (`SubtitleConverterPath` empty).
- **Tests first**: the PR carries its own tests at three levels; CI runs
  them unmodified.
- **Squash decision**: the four commits read as one feature with follow-up
  fixes; upstream preference decides squash versus series.

## The converter binary (connollydavid/FFmpeg, branch pgs7-8.1)

The fork's OCR conversion is what the server shells. Its path upstream:

- The conversion features are standalone (libass render, Tesseract OCR,
  palette infrastructure) and were built on an upstream base, so the same
  patch series can go to the FFmpeg mailing list (the fork is a mirror; the
  upstream process is `git format-patch` to ffmpeg-devel, not GitHub PRs).
- Packaging: until FFmpeg ships the features, the converter is built per
  deployment. A `jellyfin-ffmpeg` packaging PR (adding libtesseract + the
  conversion features to the Jellyfin ffmpeg builds) is the convenience path
  later; the server feature deliberately does not wait on it.
- A `deps-bundle`-style pinned artifact (a prebuilt converter with language
  data) is the distribution shape if the project decides to ship one.

## What the server PR must NOT claim

- It does not replace Jellyfin's hardware-accelerated ffmpeg.
- It does not convert VobSub (unproven scope).
- It does not guarantee OCR quality on all Blu-ray renders; the confidence
  question is a follow-up (research question 2 in the milestone).

## Local recording

The upstream posture is recorded in the milestone as task
`draft-the-upstream-posture` with this document as its evidence; the PRs
themselves are filed when the operator opens the upstream window.
