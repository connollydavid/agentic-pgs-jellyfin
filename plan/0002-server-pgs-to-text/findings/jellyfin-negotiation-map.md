# Finding: the Jellyfin negotiation path

Read from [jellyfin/jellyfin](https://github.com/jellyfin/jellyfin) master at
pin `51a3e2d462f9417ab9302b07e220b3eceb503143` on 2026-11-28. Line numbers
resolve through the pinned links.

## Where a bitmap stream's delivery method is decided

`MediaBrowser.Model/Dlna/StreamBuilder.cs`
([at pin](https://github.com/jellyfin/jellyfin/blob/51a3e2d462f9417ab9302b07e220b3eceb503143/MediaBrowser.Model/Dlna/StreamBuilder.cs)):

- `GetSubtitleProfile` (line 1464) resolves the delivery for a stream. The
  first pass (lines 1476 to 1498) matches a client `SubtitleProfile` with the
  stream's exact codec and text-ness. For `pgssub`, SwiftFin's `Encode` entry
  matches here.
- The second pass (lines 1505 to 1527) allows converting to the profile's
  format, but only when `subtitleStream.IsTextSubtitleStream` (line 1527). A
  bitmap stream never enters this pass.
- The fallback (lines 1535 to 1541) returns `Method = SubtitleDeliveryMethod.Encode`,
  the burn-in default.
- `GetExternalSubtitleProfile` (line 1575) handles External and Hls; the Hls
  branch requires `subtitleStream.IsTextSubtitleStream` (line 1608), and the
  conversion branch (line 1629) again requires text-ness.
- PlaybackInfo calls it at lines 790 to 793 (direct play) and 825 to 828
  (transcode), writing `SubtitleDeliveryMethod` and `SubtitleFormat` onto the
  returned `MediaSourceInfo`.

This is the override site: the second pass's text-only gate and the Hls
branch's text-only gate are where an OCR-convertible bitmap stream may be
admitted, when a server policy and a converter are available.

## Where conversion would run

`MediaBrowser.MediaEncoding/Subtitles/SubtitleEncoder.cs`
([at pin](https://github.com/jellyfin/jellyfin/blob/51a3e2d462f9417ab9302b07e220b3eceb503143/MediaBrowser.MediaEncoding/Subtitles/SubtitleEncoder.cs)):
`GetSubtitles` dispatches on the requested format through the Nikse
SubtitleEdit parsers (`ISubtitleParser`). Image formats are unparseable and
fail. The class already shells out to ffmpeg for extraction
(`GetReadableFile`) and owns a keyed cache with meta sidecars; the OCR branch
extends this dispatch and reuses the cache pattern.

`MediaBrowser.Model/Dto/MediaStream.cs`: `SupportsSubtitleConversionTo` is the
convertibility matrix consulted by the StreamBuilder passes; text-only today.

## Where the client learns about tracks

- `Jellyfin.Api/Helpers/DynamicHlsHelper.cs`
  ([at pin](https://github.com/jellyfin/jellyfin/blob/51a3e2d462f9417ab9302b07e220b3eceb503143/Jellyfin.Api/Helpers/DynamicHlsHelper.cs)):
  `AddSubtitles` emits `EXT-X-MEDIA:TYPE=SUBTITLES` lines for streams where
  `IsTextSubtitleStream` (the `subtitleStreams` filter above it). The group is
  suppressed entirely when the resolved method is Encode. A converted PGS
  track must pass this filter and carry a URI to the per-stream subtitle
  playlist.
- `Jellyfin.Api/Controllers/SubtitleController.cs`: the graphical passthrough
  branches on the *requested* format (`IsPgsFormat` or `IsVobSubFormat`), so a
  `vtt` request for a PGS stream already routes to `EncodeSubtitles` and would
  succeed once `GetSubtitles` grows the OCR branch. The `X-TIMESTAMP-MAP`
  insertion (`addVttTimeMap`) already exists for HLS timestamp alignment.

## Burn-in path, for contrast

`MediaBrowser.Controller/MediaEncoding/EncodingHelper.cs`:
`ShouldEncodeSubtitle` fires on `SubtitleDeliveryMethod.Encode` (or the
always-burn user setting); the overlay filter is added to the transcode graph.
With the override resolving Hls instead, this path is skipped and the video
job stops carrying the subtitle filter.
