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

## The 1.7.1 read (2026-11-30, source at the 1.7.1 tag)

Read from `jellyfin/Swiftfin` at tag 1.7.1 (commit `e1f78c65`), the
App Store build the household runs. The player is the new
`AVMediaPlayer` architecture (`MediaPlayerManager`/`MediaSession`),
and every subtitle selection is client-side:
`player.appliesMediaSelectionCriteriaAutomatically = false`.

Three load-bearing facts, each a fragile link in the own-menu switch
flow:

1. **Attach is positional, with a language fallback that mis-attaches.**
   `AVMediaPlayer.prepare` builds a `MediaTrackIndexMap` by matching
   MediaStreams to the HLS legible group. When
   `streams.count == group.options.count` the match is positional
   (stream at position N to rendition option at position N) - correct
   when the manifest advertises one rendition per stream in stream
   order, which ours does. When the counts differ it falls back to
   `AVMediaSelectionGroup.mediaSelectionOptions(...preferredLanguages:)`
   `.first`: with several same-language tracks this attaches **the
   first** language-matching option to **every** stream of that
   language - the wrong rendition, silently.
2. **A failed legible-group load is swallowed.** `prepare` does
   `try? await asset.loadMediaSelectionGroup(for: .legible)`: a thrown
   or never-completing group load is `nil`, the subtitle mapping is
   skipped, and playback proceeds with no subtitles. If the async load
   instead never completes, `prepare` awaits forever, `isReady` never
   becomes true, `play()` is never called - the player wedges in
   `.preparing` and **AVPlayer never even fetches the master
   playlist** (AVPlayer fetches HLS playlists lazily on play).
3. **The own-menu switch is a full recreation.** Selecting a track in
   SwiftFin's own menu re-requests PlaybackInfo (the server sees a
   fresh negotiation), tears the player down (`resetPlayback`,
   `player.stop()`), and loads a brand-new `AVPlayerItem` through the
   same prepare path. There is no in-player rendition switch on this
   surface; the AVPlayer overlay picker is the only in-player
   selection surface and it does not recreate anything.

Consequence for this milestone: the never-burn-in policy routes every
selected track through link 3 plus links 1-2. Under upstream
behaviour, switching a track re-negotiated to burn-in (Encode), which
needs no rendition attachment and always played. The device failure
round is the recreation path, not the server: the server-side chain
was verified end to end on the failing server itself (gate firing,
renditions serving HTTP 200 with correct cues).

