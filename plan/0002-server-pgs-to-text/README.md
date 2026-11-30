# 0002 server pgs to text
**Status:**; abandoned 2026-11-28 (owed; see PLAN.md)

Deliver PGS (image) subtitles as text subtitles to unmodified App Store
clients, by teaching the Jellyfin server to convert bitmap subtitle streams
with the OCR pipeline in [connollydavid/FFmpeg](https://github.com/connollydavid/FFmpeg)
(branch `pgs7-8.1`), and to advertise the converted track in PlaybackInfo and
in the HLS manifest. The operator has fixed one scope rule: **all work is
server-side**. SwiftFin ships from the Apple App Store; its source is read for
facts, never modified.

- **Who**: [Noor](../../../cast/noor.md), the homelab server operator, and
  [Theo](../../../cast/theo.md), the Apple TV viewer. [Sable](../../../cast/sable.md)
  keeps the verification lanes honest. Drafted by operator delegation; open to
  revision.
- **What**: the behavioural spec lands with the jellyfin component (`.allium`),
  referenced here by path and pin once authored. The fork's FATE suite plus a
  committed round-trip script cover the converter itself.
- **Why**: the decisions are recorded in `call/`; the load-bearing ones are
  listed under [integration decisions](#record-the-integration-decisions) below.

## The problem

A Blu-ray rip carries PGS subtitles: timed pictures, not characters. When Theo
picks such a track on an Apple TV, the Jellyfin server cannot give the player
anything it can render, so it burns the pictures into every video frame. Burn-in
forces a full video transcode at the server, which on Noor's low-power box
drops to a few frames per second and stutters, or fails outright on 4K. The
client meanwhile offers no text-subtitle experience at all: no system styling,
no accessibility sizes, no native selection idiom.

The ffmpeg fork removes the technical blocker: bitmap subtitles can be converted
to text (SRT, WebVTT) by OCR, and text can be rendered back to bitmaps. What is
missing is the bridge: the server's negotiation logic treats bitmap streams as
burn-in-only, exposes no converter, and advertises nothing a text-only client
can use. This milestone builds that bridge and proves it on the real client.

## The ffmpeg fork inventory

Branch `pgs7-8.1`, head `a7ffc46c`, 28 commits on upstream base `6e7c3efe`
(master, late March 2026). Grouped by area:

| Area | Commits | What it gives the server |
| --- | --- | --- |
| PGS encoder | `58a04aea` encoder, `c894a7c7` PDS palette delta, `be8610f8` SUP muxer, `120a788e` HDMV timing, `310cc9e6` force_all, `7a46e213` CDB rate control | Write PGS/SUP; needed for text-to-bitmap and for test-fixture generation |
| Text to bitmap | `cd536caf` `ff_sub_render_*` (libass), `1da11bf6` conversion pipeline, `92f629b7` event lookahead window, `64f2ed7c` forced_style matching, `cde0718b` forced disposition bridge | Render text subs as bitmaps; the fixture direction of the round trip |
| Bitmap to text | `45e1c927` `ff_sub_ocr_*` (Tesseract), `a7ffc46c` conversion wired into fftools | The server's conversion path: PGS to SRT/VTT |
| Palette and quantization | `0453211d` region-weighted, `deb59a03` ELBG move, `3f394ec7` Median Cut, `1fa3113b` palettegen rewire, `183847f6` ELBG backend, `735dc99a` GIF RGBA, `f58665ed` sub utilities to lavu, `d8595f2f` OkLab move, `5ecbc662` NeuQuant API, `eec2ebe6` palette mapping extract, `f2331528` paletteuse rewire | Quality infrastructure under the conversions |
| Tests | `858a2a32` FATE wiring, `fb1768a9`, `823048df`, `d1dff761`, `a070649a` PGS FATE | Idiomatic verification at the fork level |

The fork needs no development here. It is consumed: built with
`--enable-libtesseract --enable-libass --enable-gpl`, pinned, and driven from
the server as a separate process.

## The client contract (read, never modified)

SwiftFin's source declares per-engine subtitle profiles in
[MediaPlayerType+AVPlayer.swift](https://github.com/jellyfin/Swiftfin/blob/main/Shared/Objects/MediaPlayerType/MediaPlayerType%2BAVPlayer.swift)
and [MediaPlayerType+MPV.swift](https://github.com/jellyfin/Swiftfin/blob/main/Shared/Objects/MediaPlayerType/MediaPlayerType%2BMPV.swift).
The App Store build's AVPlayer engine declares:

| Method | Formats |
| --- | --- |
| Embed | `cc_dec`, `ttml` |
| Encode (burn-in) | `dvbsub`, `dvdsub`, `pgssub`, `xsub` |
| Hls | `vtt` |

The MPV engine declares `pgssub` under both Embed and Encode, plus external
`subrip`, `ass`, `vtt`. The facts that make a server-side bridge viable:

1. The client explicitly declares it accepts **WebVTT over HLS** for the
   AVPlayer engine, and external SubRip for MPV.
2. The client also declares `pgssub` as Encode, which is why the server burns
   in today: the profile resolution prefers the bitmap-format match.
3. During HLS playback, AVPlayer populates its native subtitle picker from
   `EXT-X-MEDIA:TYPE=SUBTITLES` renditions in the master playlist
   ([jellyfin/Swiftfin#1853](https://github.com/jellyfin/Swiftfin/issues/1853)
   records this requirement).

So the server can advertise a converted track without any client change: the
client asked for text-over-HLS already; the server simply has to be able to
honour that wish when the source stream is a bitmap.

## The negotiation gap

In jellyfin master (`51a3e2d4`), the places that decide a bitmap stream's fate:

- `MediaBrowser.Model/Dlna/StreamBuilder.cs`, `GetSubtitleProfile`: the
  conversion branches only consider streams where
  `subtitleStream.IsTextSubtitleStream` is true; a PGS stream falls through to
  the `Method = Encode` fallback. This is the policy override point.
- `MediaBrowser.Model/Dto/MediaStream.cs`,
  `SupportsSubtitleConversionTo`: the convertibility matrix; text-only today.
- `MediaBrowser.MediaEncoding/Subtitles/SubtitleEncoder.cs`,
  `GetSubtitles`: dispatches on format through the Nikse SubtitleEdit parsers;
  image formats are unparseable and throw. This is the conversion insertion
  point, next to the existing ffmpeg extraction path and its cache.
- `Jellyfin.Api/Controllers/SubtitleController.cs`: graphical formats are
  served raw from disk; a `vtt` request for a PGS stream reaches the encoder
  and fails today.
- `Jellyfin.Api/Helpers/DynamicHlsHelper.cs`, `AddSubtitles`: renditions are
  emitted for `IsTextSubtitleStream` sources only; a converted PGS track must
  appear here for AVPlayer's picker.

## Workstreams

Designed in advance, per the operator's instruction. Each has an exit that a
later task or a receipt can check.

- **A: Fork spike.** Build the fork with Tesseract on this machine, prove the
  round trip SRT to SUP to SRT, and record the exact CLI contract. Exit: the
  committed spike script runs green and its output is hashed.
- **B: Negotiation.** Widen `StreamBuilder` and the convertibility matrix so a
  bitmap stream can resolve to the client's declared text method when the
  server policy and converter availability allow. Exit: model tests green.
- **C: Conversion service.** OCR dispatch inside `SubtitleEncoder`, with the
  cache, configuration, and language-data handling. Exit: media-encoding tests
  green, cache observed on disk.
- **D: Advertisement.** Rendition emission in the HLS master playlist and
  PlaybackInfo delivery metadata for converted tracks. Exit: API tests green,
  golden playlist asserted.
- **E: Proof.** End-to-end on a real Apple TV with the App Store client:
  PGS-only title, native text subtitles, no burn-in session on the dashboard.
  Exit: operator attestation recorded in the milestone.
- **F: Posture.** Deployment shape and upstream contribution recorded as
  `call/` decisions; packaging upstream is proposed, never blocked on.

## Test plan, by level

| Level | Suite | Idiom |
| --- | --- | --- |
| Converter (fork) | existing PGS FATE tests, plus the committed round-trip script over a generated SUP | `fate` and a shell script the gate re-runs |
| Model (negotiation) | `StreamBuilder` profile resolution with the override on and off, client profiles copied from SwiftFin's declarations | xUnit facts in the server's model test project |
| Encoding (service) | `SubtitleEncoder` dispatch to the converter, cache key and invalidation, argument generation, failure when the converter is absent | xUnit with a mocked process runner |
| API (advertisement) | rendition lines in a golden master playlist; controller routing of a `vtt` request for a PGS stream | xUnit against the controllers |
| End to end | real device, App Store client, dashboard observation | manual, operator-attested |

## Research questions

The findings folder answers these as they close; each is tied to a task.

1. What is the fork's exact CLI contract for bitmap-to-text conversion, and
   what preprocessing does it apply before OCR?
2. Does the round trip preserve cue timing within tolerance, and what does OCR
   quality look like on rendered Blu-ray-style frames?
3. What does the server need at runtime: Tesseract language data layout,
   fonts for the text-to-bitmap direction, and how the converter binary is
   located without replacing Jellyfin's hardware-accelerated ffmpeg?
4. Where exactly does the policy override sit so that a client which declares
   only Encode for bitmaps keeps burn-in, while SwiftFin's text acceptance is
   honoured?
5. How do converted cues align with the HLS timeline, given the existing
   `X-TIMESTAMP-MAP` handling in `SubtitleController`?
6. What is the cache design: key, invalidation on file change, disk footprint,
   and pre-extraction versus on-demand conversion?
7. What are the failure modes: missing language data, low-confidence OCR,
   forced-narrative tracks, and the server's transcode-reason reporting?
8. What is the upstream posture for jellyfin/jellyfin and for jellyfin-ffmpeg
   packaging, given the fork is not upstream?

## Build sequence

### Pin the sources {#pin-the-sources}

- verify: host-lifecycle software --check .
- inputs: .host-software

### Build the fork and prove the round trip {#build-the-fork-and-prove-the-round-trip}

- depends: #pin-the-sources
- verify: plan/0002-server-pgs-to-text/findings/spike-roundtrip.sh
- inputs: plan/0002-server-pgs-to-text/findings/spike-roundtrip.sh

### Capture the client contract {#capture-the-client-contract}

- verify: attested operator
- inputs: plan/0002-server-pgs-to-text/findings/swiftfin-client-contract.md

### Map the negotiation path {#map-the-negotiation-path}

- depends: #pin-the-sources
- verify: attested operator
- inputs: plan/0002-server-pgs-to-text/findings/jellyfin-negotiation-map.md

### Record the integration decisions {#record-the-integration-decisions}

- depends: #build-the-fork-and-prove-the-round-trip
- depends: #capture-the-client-contract
- depends: #map-the-negotiation-path
- verify: attested call/0003
- inputs: plan/0002-server-pgs-to-text/findings/converter-contract.md

### Widen negotiation for convertible bitmap streams {#widen-negotiation-for-convertible-bitmap-streams}

- depends: #record-the-integration-decisions
- verify: dotnet test software/jellyfin/pgs-to-text/tests/Jellyfin.Model.Tests --filter StreamBuilder
- inputs: plan/0002-server-pgs-to-text/findings/jellyfin-negotiation-map.md

### Add the OCR conversion service {#add-the-ocr-conversion-service}

- depends: #record-the-integration-decisions
- verify: dotnet test software/jellyfin/pgs-to-text/tests/Jellyfin.MediaEncoding.Tests --filter SubtitleEncoder
- inputs: plan/0002-server-pgs-to-text/findings/converter-contract.md

### Advertise converted tracks {#advertise-converted-tracks}

- depends: #widen-negotiation-for-convertible-bitmap-streams
- depends: #add-the-ocr-conversion-service
- verify: dotnet test software/jellyfin/pgs-to-text/tests/Jellyfin.Api.Tests --filter DynamicHls
- inputs: plan/0002-server-pgs-to-text/findings/jellyfin-negotiation-map.md

### Prove it on an Apple TV {#prove-it-on-an-apple-tv}

- depends: #advertise-converted-tracks
- verify: attested operator
- inputs: plan/0002-server-pgs-to-text/findings/e2e-apple-tv-checklist.md

### Draft the upstream posture {#draft-the-upstream-posture}

- depends: #prove-it-on-an-apple-tv
- verify: attested operator
