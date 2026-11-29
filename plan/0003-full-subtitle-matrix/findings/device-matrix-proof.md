# Procedure: prove the matrix on an Apple TV

The end-to-end acceptance for
[plan/0003](../README.md)'s `prove-the-matrix-on-the-device` task. The
setup is done: the server is running the matrix build with the converter
configured, and the 60-second fixture **MatrixTest** is in the library.

## The fixture

`MatrixTest.mkv` (60s, 1080p h264 test pattern + silent AAC), four
subtitle tracks, one per matrix class:

| track (picker name) | codec | census class | expected on the TV |
|---|---|---|---|
| SRT text track | subrip | native-text | clean text via the stock text path |
| PGS bitmap track | PGSSUB | bitmap-convertible | clean text via the fork's OCR (the POC's proven path) |
| DVB bitmap track | DVBSUB | bitmap-convertible | clean text via the fork's OCR (new this milestone) |
| DVD bitmap track | DVDSUB | bitmap-convertible | clean text via the fork's OCR (new this milestone) |

Eighteen cues over 60 seconds (the same three sentences every 10 seconds,
at :00/:03/:06.25 of each block). The cue timings are exact: the text
appears on the cue's start and disappears at the cue's own end — never 5
seconds late, never overlapping the next cue.

## The steps

1. On the Apple TV, open SwiftFin; the server is at `192.168.21.74:8096`
   (admin / proof-password).
2. Play **MatrixTest**.
3. Open the subtitle picker: all four tracks above should be listed.
4. For each track in turn: select it, watch the first 20 seconds, and
   note (a) does text render, (b) is it clean (no garbage, no raw tags
   like `{\an2}`), (c) does the text disappear at the right time (about
   2.5s after it appears, before the next cue).
5. The negative control is the SRT track's *pass-through* behaviour
   (text served untouched by the converter) plus any track that fails
   the picker's legibility (a track missing from the list is a finding).

## The attestation

The operator's answer ("all four render, timings right" or the list of
failures) is recorded as the task's receipt. L's server-side proof
already covers: all four tracks masked to `method=Hls` in PlaybackInfo
for the measured SwiftFin client, all four renditions advertised in the
master playlist, and the DVB track's VTT serving with exact timings
through the server's own conversion chain.
