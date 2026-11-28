# The server derives text capability from client evidence, not from declared bitmap profiles

- Status: accepted
- Scope: jellyfin
- Date: 2026-11-28

## Context and Problem Statement

[plan/0003](../plan/0003-full-subtitle-matrix/README.md) generalizes the
POC's conversion to the full subtitle matrix. The POC's negotiation keyed
the conversion policy on the client's declared profile: a client gets the
converted text path when its DeviceProfile declares a text format with the
Hls method. The device proof broke that key. The TV's own debug dump shows
Swiftfin tvOS 1.7.1 declares `pgssub` with method `Encode` (a legacy
default), selects the track after PlaybackInfo (`SubtitleStreamIndex: -1`),
and renders HLS WebVTT renditions natively through AVPlayer. The declared
bitmap profile is real but says nothing about text rendering: Encode
delivery (burn-in) is something every client can take, so declaring it
carries no information about what the client can *show*. Keying on
declarations alone misdelivers in both directions: a text-capable client
that declares Encode gets burn-in (the POC's bug), and a client that
declares Hls without meaning it would get converted text it cannot render.

The server needs a decision procedure for "can this client take this
subtitle as text" that survives dishonest and lazy declarations, and a
place to record what has actually been measured on real clients.

## Decision

The negotiation derives text capability from **evidence, in a strict
order of trust**: measured client identity first, declared text profiles
second, defaults last.

**1. The measured-client table.** The negotiation carries a small
compiled table of clients the project has measured on real hardware,
keyed by client name and version floor, each row stating the client's
true text delivery and selection idiom. The initial rows, from the POC's
device proof:

| client family | version floor | measured capability |
|---|---|---|
| Swiftfin (tvOS, iOS) | 1.7.0 | AVPlayer; text via HLS WebVTT renditions; selects client-side after PlaybackInfo (`SubtitleStreamIndex: -1`); ignores its own declared Encode entries |
| Jellyfin Web | any current | full text stack; VTT in the browser |

The table is data in one place with tests over it; new clients join by
being measured (the device-proof recipe in the milestone), never by
guessing. A client whose exact name matches but whose version is below
the floor falls through to the declaration path.

**2. The declaration path (unknown clients).** A client with no
measured row gets its declared profile honoured literally: text delivery
only when it declares a text format with the Hls or External method;
burn-in otherwise. This is today's behaviour, kept as the conservative
fallback.

**3. The reconciliation rules.** When identity and declaration disagree,
the measured row wins: a measured text-capable client that declares
bitmap-only (SwiftFin's `pgssub/Encode`) still gets the converted text
path. An unknown client that declares text gets text. No client is ever
denied a text path it can provably render, and none is handed a text
path it has not evidenced.

**4. The conversion gate.** The conversion policy from
[call/0003](0003-sidecar-subtitle-converter.md) (converter configured,
client accepts text, stream is a bitmap format the census marks
convertible) keeps its shape; "client accepts text" now means *evidence
under this decision* rather than *declared profile*. The raw-delivery
mask applies under the same evidence. The master playlist's rendition
advertisement is downstream of the negotiation: the request it serves
carries no DeviceProfile to re-derive evidence from, so the playlist
advertises converted renditions whenever the conversion policy is on
(the negotiation already gated the delivery that led there), keeping
PlaybackInfo, the manifest, and the transcode command on one story.

**Off by default.** The whole path still gates on the sidecar converter
being configured; with the field empty, behaviour is exactly today's.

## Consequences

- The StreamBuilder override, the rendition gates in DynamicHlsHelper,
  and the mask in MediaInfoHelper key off the capability resolver
  instead of the raw profile scan; the resolver is the one new unit,
  tested against the measured rows and the reconciliation rules.
- The POC's manual mask becomes a consequence of the evidence rules
  rather than a special case for one client.
- Unknown clients behave exactly as upstream Jellyfin behaves today,
  so the feature cannot regress a client the project has not measured.
- The measured rows make claims that only device proofs can earn; each
  new row names the milestone proof that measured it.
- The census (findings/codec-census.md) supplies the format classes the
  resolver needs; a format the census marks not-convertible never
  reaches the text path and degrades to burn-in honestly.
