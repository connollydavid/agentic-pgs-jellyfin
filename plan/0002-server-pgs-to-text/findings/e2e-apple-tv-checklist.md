# Procedure: prove it on an Apple TV

The end-to-end acceptance for
[plan/0002](../README.md). Every step is written so the operator can run the
session without reading the code; the evidence to collect is named per step.
Estimated time: 20 minutes.

## Setup (once)

1. Build the converter binary (the spike proved this recipe):

   ```
   cd software/FFmpeg/main
   ./configure --enable-gpl --enable-libtesseract --enable-libass --disable-doc --disable-ffplay --disable-autodetect --enable-pthreads
   make -j8 ffmpeg
   ```

   The binary lands at `software/FFmpeg/main/ffmpeg`.

2. Run the server from the integration branch:

   ```
   cd software/jellyfin/pgs-to-text
   dotnet build Jellyfin.Server -c Release
   dotnet run --project Jellyfin.Server -c Release
   ```

3. In the dashboard, Dashboard, Playback and Transcoding: set **Subtitle
   converter path** to the absolute path of `software/FFmpeg/main/ffmpeg`
   (the field is empty by default; empty keeps the feature off). Restart the
   server.

   The Tesseract language data must be reachable; Homebrew's tesseract ships
   `eng`. For other languages install `tesseract-lang`.

4. Pick a test title: a Blu-ray rip whose only subtitle is embedded PGS
   (`eng`), video H.264 or HEVC (so the only forced transcode reason would be
   the subtitle).

## Acceptance (the evidence to collect)

Run with the App Store SwiftFin on the Apple TV, AVPlayer engine (the
"Native" player in SwiftFin's settings):

1. Open the title, pick the PGS subtitle track from SwiftFin's track picker
   *before* pressing play.
2. Press play and open the native subtitle menu during playback.
   **Expected:** the PGS track appears in AVPlayer's own media-selection
   menu and renders as text with the system's caption styling. **Collect:** a
   photo of the native picker showing the track.
3. Check the dashboard's active playback session.
   **Expected:** the session transcodes (or remuxes) video, but the ffmpeg
   command line contains **no** `overlay`/`subtitles` filter against the PGS
   stream, and the `SubtitleMethod` in the request is `Hls`.
   **Collect:** the `FFmpeg.Transcode` log line showing the stream mapping
   (`Stream #0:...`) without a `pgssub` overlay.
4. Compare CPU against burn-in: play the same title with the subtitle
   converter path cleared (feature off) and the same track selected.
   **Expected:** burn-in, the overlay filter present, and visibly higher
   CPU. This contrast is the operator-visible proof the conversion path
   avoids the expensive pipeline.
5. Negative control: force burn-in from SwiftFin's player settings.
   **Expected:** burn-in happens even with the converter configured; the
   client's explicit choice wins.

## Recording the result

The task's verify is an operator attestation. When the session is done, say
so in conversation; the receipt is recorded as
`tasks --record plan/0002#prove-it-on-an-apple-tv --disposition done
--evidence "operator session <date>"` and the final task
([draft the upstream posture](../README.md#draft-the-upstream-posture)) is
unblocked.

## Known limits to observe honestly

- OCR quality on real Blu-ray frames is unproven on this fixture-only
  evidence; misreads are acceptable for acceptance, gibberish-everywhere is
  not (that would mean the preprocessing contract is wrong and reopens
  research question 2).
- The tvOS native picker's population depends on the rendition advertisement
  (jellyfin/Swiftfin#1853 documents the requirement); if the menu stays
  empty, the server's rendition emission is the first suspect, not the
  conversion.
