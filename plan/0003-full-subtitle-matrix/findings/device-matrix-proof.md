# Procedure: prove the matrix on an Apple TV

The end-to-end acceptance for
[plan/0003](../README.md)'s `prove-the-matrix-on-the-device` task. The
setup is done: the server is running the matrix build with the converter
configured, and the fixtures are in the library.

## The fixtures

**MatrixTest.mkv** (60s, 1080p h264 test pattern + silent AAC), seven
subtitle tracks, covering the matrix classes:

| track (picker name) | codec | census class | expected on the TV |
|---|---|---|---|
| SRT text track | subrip | native-text | clean text via the stock text path |
| ASS styled text / SSA styled text | ass / ssa | styled-text, annotated `(converted)` | clean text with the geometry the fork annotates into the VTT cue settings |
| WebVTT text | webvtt | native-text | clean text (already VTT, served untouched) |
| PGS bitmap track | PGSSUB | bitmap-convertible | clean text via the fork's OCR (the POC's proven path) |
| DVB bitmap track | DVBSUB | bitmap-convertible | clean text via the fork's OCR |
| DVD bitmap track | DVDSUB | bitmap-convertible | clean text via the fork's OCR |

Eighteen cues over 60 seconds (the same three sentences every 10 seconds,
at :00/:03/:06.25 of each block). The cue timings are exact: the text
appears on the cue's start and disappears at the cue's own end, never 5
seconds late, never overlapping the next cue.

**MatrixTTML.mp4** (60s), one embedded TTML track. The renderer gate
applies: with the TTML track selected the server refuses the direct play
(AVPlayer renders nothing for embedded text — measured on this Mac with
`avtextcheck.swift`, zero subtitle options in the item's media
selection) and transcodes with the converted VTT rendition instead. The
picker lists the TTML track as `(converted)`; selecting it must show
clean text.

**transpxsub.avi** (60s), one real DivX xsub track. The no-selection
delivery applies: playback transcodes and the xsub conversion is
advertised in the picker even with no track pre-selected; selecting it
must show clean text.

## The steps

1. On the Apple TV, open SwiftFin; the server is at `192.168.21.74:8096`
   (admin / proof-password).
2. Play **MatrixTest**. Open the subtitle picker: all seven tracks above
   should be listed, the styled ones annotated `(converted)`.
3. For each track in turn: select it, watch the first 20 seconds, and
   note (a) does text render, (b) is it clean (no garbage, no raw tags
   like `{\an2}`), (c) does the text disappear at the right time (about
   2.5s after it appears, before the next cue).
4. Play **MatrixTTML**: select the TTML track, watch the first 20
   seconds. The playback must transcode (a spinner at start is
   expected) and the text must render. A direct play with no subtitle
   at all is the failure this guard exists for.
5. Play **transpxsub**: start it with no subtitle selected, open the
   picker (the xsub conversion must be listed), select it, and watch.
   The previous run lost the subtitles here entirely.
6. The negative control is the SRT track's *pass-through* behaviour
   (text served untouched by the converter) plus any track that fails
   the picker's legibility (a track missing from the list is a finding).
7. For the label surface: note what each picker row literally shows on
   the TV (a photo of the picker is fine). This Mac cannot observe the
   OS's own synthesis — whether tvOS appends anything from the
   `LANGUAGE` attribute alongside our `NAME` is exactly what this step
   attests (see findings/label-surface.md).

## The attestation

The operator's answer ("all tracks render, timings right" or the list of
failures) is recorded as the task's receipt. L's server-side proof
covers the composition mechanically (36/36): all tracks masked to
`method=Hls` in PlaybackInfo for the measured SwiftFin client, every
rendition advertised in the master playlist, the bitmap and TTML
renditions serving WebVTT with the fixture's words, the gate firing
under the operator's real profile shape while the web client keeps its
direct play, and the unselected-convertible delivery resolving HLS.
