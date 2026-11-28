# Finding: the SwiftFin client contract

Read from [jellyfin/Swiftfin](https://github.com/jellyfin/Swiftfin) at `main`
on 2026-11-28. The client is App Store software: this document is a record of
what it declares, never a change to it.

## Per-engine subtitle profiles

`Shared/Objects/MediaPlayerType/MediaPlayerType+AVPlayer.swift`
([at main](https://github.com/jellyfin/Swiftfin/blob/main/Shared/Objects/MediaPlayerType/MediaPlayerType%2BAVPlayer.swift),
`_avPlayerSubtitleProfiles`, lines 151 to 168):

| Method | Formats |
| --- | --- |
| Embed | `cc_dec`, `ttml` |
| Encode | `dvbsub`, `dvdsub`, `pgssub`, `xsub` |
| Hls | `vtt` |

`Shared/Objects/MediaPlayerType/MediaPlayerType+MPV.swift`
([at main](https://github.com/jellyfin/Swiftfin/blob/main/Shared/Objects/MediaPlayerType/MediaPlayerType%2BMPV.swift),
`_mpvSubtitleProfiles`): Embed carries `ass`, `pgssub`, `subrip`, `vtt`;
External carries `subrip`, `ass`, `vtt`; Encode carries the bitmap formats and
`vtt`.

## What the server can rely on

1. The AVPlayer engine declares **WebVTT over HLS** (`vtt` with method Hls).
   This is the Apple TV text-subtitle idiom: AVPlayer populates its native
   picker from `EXT-X-MEDIA:TYPE=SUBTITLES` renditions and renders WebVTT with
   the system's styling and accessibility settings.
2. The same engine declares `pgssub` with method Encode, which is why the
   server burns PGS in today: the bitmap-format match wins over the text
   acceptance.
3. `Shared/Extensions/JellyfinAPI/DeviceProfile.swift` (`canPlay`,
   lines 144 to 150) shows selection is driven by the profile entries, so the
   server resolving a PGS stream to `vtt`/Hls is honoured without client
   changes.
4. Two client-side override modes exist and the server must survive both:
   force-burn-in (all formats with method Encode) and the Dolby Vision MPV
   filter (Encode, or External limited to `subrip` and `vtt`).
5. AVPlayer requires the rendition entries in the master playlist;
   [jellyfin/Swiftfin#1853](https://github.com/jellyfin/Swiftfin/issues/1853)
   records that playback-track switching depends on the HLS recreation logic.
