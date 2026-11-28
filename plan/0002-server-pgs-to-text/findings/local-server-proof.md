# Finding: local server proof, end to end

Established 2026-11-28 on this machine. A live Jellyfin server (the
integration branch, `dotnet run` from the `pgs-to-text` worktree, Jellyfin
13.0.0) was stood up with a real PGS-carrying title and driven through its
HTTP API by `proof.sh` (the transcript below is that script's output). Final
tally: **pass=11 fail=0**.

## The fixture

A genuine PGS title was fabricated with the fork's text-to-bitmap direction:
a 14-second testsrc clip plus a tone, muxed with a PGS stream rendered from a
three-cue SRT (canvas 640x360). ffprobe confirms `Stream #0:2(eng):
hdmv_pgs_subtitle (pgssub)`. The library scan (with ffprobe built beside the
converter) discovered the item.

## What the live server proved

1. **Configuration**: `GET/POST /System/Configuration/encoding` persists
   `SubtitleConverterPath`; the negotiation honors it.
2. **Negotiation (the override)**: a PlaybackInfo request carrying the
   SwiftFin AVPlayer profile shape (bitmap burn-in entry alongside a
   `vtt`/Hls acceptance) resolves the selected PGS stream with
   **`delivery=Hls`**, and the returned `TranscodingUrl` carries
   **`SubtitleMethod=Hls`**. The negative control (converter path cleared)
   resolves the same stream **`Encode`** (today's behavior, preserved).
3. **Conversion (the OCR path)**: `GET
   /Videos/{id}/{ms}/Subtitles/2/Stream.vtt` returned `WEBVTT` text carrying
   the OCR'd line ("uplink is stable"). The server's log shows the live
   sidecar run, cached under the subtitle cache:
   `ffmpeg -nostdin -y -i TestMovie.mkv -map 0:2 -c:s srt .../2.ocr.srt`.
4. **Advertisement (the renditions)**: the HLS master playlist carries
   `EXT-X-MEDIA:TYPE=SUBTITLES` with a per-stream URI; the subtitle
   sub-playlist serves VTT segments
   (`stream.vtt?CopyTimestamps=true&AddVttTimeMap=true...`).

## Defects the proof caught (fixed in the worktree)

- `EncodingOptionsDto` and `ConfigurationMapper` dropped the new option on
  the API surface; the round trip now persists it.
- `StreamInfo` re-resolves subtitle delivery for the response's per-stream
  metadata; it now carries `EnableImageSubtitleConversion` (set at build
  time) so the second resolution agrees with the first.

## Quality observations carried forward

- The fork extends a cue's end to the next event (the bitmap model clears
  whole display sets); cue timing on conversion therefore stretches. Acceptable
  for dialogue; noted for research question 2.
- The OCR path emits `{\an2}` ASS position tags into the SRT; players
  tolerate them, and the WebVTT conversion carries the position.
- The proof harness resolves the master playlist's rendition URI relative to
  the playlist's own directory; HTTP resolution rules and the route shape
  both require that.

## Remaining operator proof

The physical Apple TV session (App Store SwiftFin, AVPlayer picker, dashboard
observation) is prepared in
[e2e-apple-tv-checklist.md](e2e-apple-tv-checklist.md) and stays
operator-attested; this document proves the server side of that same chain.
