# Upstream posture: the matrix milestone's contributions

The plan for moving plan/0003's work into the projects that own it.
Nothing here blocks local use; everything awaits the operator's window.

## The Jellyfin server change

The unit is the **seven-patch series** (exported in the zip;
`plan/0003-full-subtitle-matrix/patches/` is the canonical copy the CI
tests). The PR shape against [jellyfin/jellyfin](https://github.com/jellyfin/jellyfin):

- **Title**: "Server-side bitmap-to-text subtitle conversion with
  census-based format coverage and evidence-derived client capability".
- **Body**: the problem (bitmap subtitles force burn-in, the most
  expensive transcode), the design (the configured sidecar converter
  from [call/0003](../../call/0003-sidecar-subtitle-converter.md); the
  capability resolver from [call/0004](../../call/0004-client-text-capability-detection.md)
  (measured clients first, declared profiles second, defaults last;
  the census's per-format dispositions), and the evidence (the suites,
  the three mechanical gates, the 20-assertion integration contract, the
  device attestations).
- **Tests**: the PR carries its own tests at every level: the matrix
  theories, the capability resolver's, the rendition gates', and the
  integration script can be pointed at any test instance.
- **The default-off switch**: `SubtitleConverterPath` empty keeps
  behaviour exactly upstream's; the measured-client table only affects
  clients that would otherwise be misdelivered.

The CI found one upstream fact the PR should name: the repo's
`.editorconfig` errors CA1860 while master's stock code carries flagged
lines, and the rule's firing is SDK-build-dependent. The PR's own code
carries none.

## The converter's changes (ffmpeg-devel)

The fork's two new commits travel to ffmpeg-devel as format-patches
(the `ffmpeg/` directory of the export) on top of the fork's conversion
feature series:

1. The luminance-alpha grayscale map: fixes 4-color sources' OCR
   fidelity (the quantizer spreads one glyph across level entries;
   dominant-entry extraction fragmented the strokes).
2. The clear-event timing: blank subtitle events are real decoded
   events (HDMV CLEARs). The converter passes them through and ends
   each OCR run at the clear's pts, so the bitmap-to-text round trip
   reproduces the source timings exactly, including the last cue.

Both are fftools-side (the conversion utility layer the fork added);
no core ffmpeg behaviour changes. The blank-event pass-through touches
the CLI's subtitle output path only.

## What the server PR must NOT claim

- It does not claim xsub conversion: the census records the fixture
  chain's break (the AVI muxer) and dispositions it as burn-in until a
  real sample proves it.
- It does not claim teletext/ARIB round trips: the decoders exist (the
  rebuild closed the absences) but no synthetic fixture is possible;
  the rows defer to real broadcast samples.
- It does not replace the hardware-accelerated ffmpeg path.

## The open operator steps

1. The matrix attestation on the Apple TV (the frontier task).
2. The PR filing when the upstream window opens; the fork's series to
   ffmpeg-devel by their mail process.
