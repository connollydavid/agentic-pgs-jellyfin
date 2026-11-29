# 0003 full subtitle matrix

**Status: cut**; active goal since 2026-11-28

## Why

The POC (plan/0002) proved one conversion end to end: PGS became OCR text,
then WebVTT, then AVPlayer's native picker, attested on the household's
Apple TV. The
POC also surfaced the three gaps this milestone closes:

1. **The matrix is wider than what the POC exercised.** The fork's conversion
   surface (libass render, Tesseract OCR, palette infrastructure) was proven
   on PGS alone. FFmpeg decodes a dozen subtitle codecs; every bitmap one
   that reaches a client today forces burn-in, the most expensive transcode.
2. **The negotiation trusts declared profiles, which lie by omission.**
   SwiftFin 1.7.1 declares `pgssub/Encode` alongside `vtt/Hls` and sends
   `SubtitleStreamIndex: -1`, selecting client-side after PlaybackInfo. The
   declared profile overstates bitmap support and understates the text path;
   the POC needed a manual mask to close the gap. Detection must derive what
   the client can actually render, not parrot what it declares.
3. **The converted VTT is not yet faithful.** The fork leaks `{\an2}` ASS
   position tags into SRT and stretches cue ends to the next event;
   tolerable in the POC, not the 100% picture.

The bar, operationally: **every subtitle codec Jellyfin can serve reaches an
AVPlayer client (Theo's App Store SwiftFin) as WebVTT through the HLS
rendition path or as embedded text: never burn-in, never dropped**, with
the server deriving that delivery from detected client capability.

Serves [Theo](../../cast/theo.md) (pick any track, it looks like every other
text track), [Noor](../../cast/noor.md) (one configuration, every format
dispositioned, nothing special-cased per client by hand), and
[Sable](../../cast/sable.md) (the matrix is provable per format, per client).

## Findings

Written as the tasks produce them; each is evidence for its receipt.

- `findings/codec-census.md`: the matrix, every decodable subtitle codec
  with its class and its delivery disposition.
- `findings/client-detection.md`: the detection design, the signals, trust
  model, the per-client policy table; feeds `call/0004`.
- `findings/device-matrix-proof.md`: the Apple TV attestation across the
  matrix.

## Build sequence

### Census the subtitle codec matrix {#census-the-subtitle-codec-matrix}

- verify: plan/0003-full-subtitle-matrix/findings/codec-census.sh
- inputs: plan/0003-full-subtitle-matrix/findings/codec-census.md

Enumerate every subtitle codec the fork decodes (`ffmpeg -codecs`, decoder
list at the pinned fork build); classify each as native-text,
bitmap-convertible, or not-convertible; state the delivery disposition per
class. The script fails unless every decodable subtitle codec appears with a
disposition; this task defines what "100%" means operationally.

### Prove fork round trips per format {#prove-fork-round-trips-per-format}

- depends: #census-the-subtitle-codec-matrix
- verify: plan/0003-full-subtitle-matrix/findings/matrix-roundtrips.sh
- inputs: plan/0003-full-subtitle-matrix/findings/matrix-roundtrips.sh

For every bitmap-convertible format from the census: a fixture, a conversion
through the fork's ffmpeg, an assertion that text comes back clean. Extends
the POC's spike round trip into a matrix runner. A format that cannot round
trip comes out of the census as not-convertible; the census and this task
must agree.

### Design the client detection {#design-the-client-detection}

- depends: #census-the-subtitle-codec-matrix
- verify: attested call/0004
- inputs: plan/0003-full-subtitle-matrix/findings/client-detection.md

The sophisticated detection design: the signals available server-side (auth
claims `Client`/`Device`/`DeviceId`/`Version`; the DeviceProfile's declared
SubtitleProfiles and `EnableSubtitlesInManifest`; the declared-vs-actual
divergence the POC measured), what is authoritative versus inferred, and the
per-client policy table that turns detection into delivery. Recorded as
`call/0004` (MADR) before any implementation.

### Implement the client detection {#implement-the-client-detection}

- depends: #design-the-client-detection
- verify: dotnet test software/jellyfin/pgs-to-text/tests/Jellyfin.Model.Tests/Jellyfin.Model.Tests.csproj --filter ClientTextCapability
- inputs: plan/0003-full-subtitle-matrix/patches/0005-resolve-client-text-capability-from-evidence-in-trus.patch

Client capability resolution on the `pgs-to-text` branch: reconcile the
declared profile with client identity and version into the policy table's
answer. Tests name the filter `ClientDetection` and encode the POC's
measured facts (SwiftFin 1.7.1 tvOS declares `pgssub/Encode` yet renders
`vtt/Hls`; `SubtitleStreamIndex: -1` means client-side selection).

### Negotiate the full matrix {#negotiate-the-full-matrix}

- depends: #implement-the-client-detection, #prove-fork-round-trips-per-format
- verify: dotnet test software/jellyfin/pgs-to-text/tests/Jellyfin.Model.Tests/Jellyfin.Model.Tests.csproj --filter SubtitleMatrix
- inputs: plan/0003-full-subtitle-matrix/patches/0006-negotiate-the-full-subtitle-matrix-across-the-census.patch

StreamBuilder and the rendition advertisement disposition every format in the
census per the detection policy: convert, mask, pass through, or fall back.
The invariant under test: an AVPlayer client is never left with burn-in as
the only delivery for a format the census marks convertible.

### Make the VTT output faithful {#make-the-vtt-output-faithful}

- depends: #prove-fork-round-trips-per-format
- verify: plan/0003-full-subtitle-matrix/findings/vtt-golden.sh
- inputs: plan/0003-full-subtitle-matrix/findings/vtt-golden.sh

Fork-side fidelity: stop the `{\an2}` ASS-tag leak into text output, end the
cue-stretch-to-next-event behaviour, and fix the styling/positioning policy
per format (what survives into VTT cues). Golden VTT files assert the output;
the runner runs from the host root against the pinned fork build.

### Prove the matrix on the device {#prove-the-matrix-on-the-device}

- depends: #negotiate-the-full-matrix, #make-the-vtt-output-faithful
- verify: attested operator
- inputs: plan/0003-full-subtitle-matrix/findings/device-matrix-proof.md

The Apple TV proof across the matrix: every convertible format renders as
VTT through AVPlayer's native picker; the negative control (a format outside
the conversion policy) behaves as the policy says. Noor plays; Sable writes
the exact steps and collects the evidence into `device-matrix-proof.md`.

### Export and close {#export-and-close}

- depends: #prove-the-matrix-on-the-device
- verify: plan/0003-full-subtitle-matrix/findings/close-gate.sh
- inputs: plan/0003-full-subtitle-matrix/findings/close-gate.sh

The three jellyfin suites green, both patch exports refreshed (the jellyfin
series for the PR, the fork's format-patches for ffmpeg-devel), the upstream
posture updated, and `goal complete`. The close inherits plan/0002's OWED
row: the mechanical closure needs host-lifecycle#46/#49 and #50 landed first.
