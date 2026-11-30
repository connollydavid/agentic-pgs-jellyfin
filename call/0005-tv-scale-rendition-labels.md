# The rendition picker labels are TV-scale, not engineering labels

- Status: accepted
- Scope: jellyfin
- Date: 2026-11-30

## Context and Problem Statement

The HLS master playlist's `EXT-X-MEDIA` `NAME` strings are what the
native tvOS subtitle picker renders, and the current strings are
engineering output: codec identifiers (`SUBRIP`, `PGSSUB`, `MOV_TEXT`),
the census's class vocabulary (`bitmap track`, `styled text`), the
stock `Default` suffix, and a malformed language tag (`de-xx;02`)
shown raw next to the word `Undefined`. One label leaks the codec
acronym `ASS` onto a household screen. The viewer persona
([Theo](../cast/theo.md)) is ten-foot, low-patience, and wants the row
to look like every other text subtitle on tvOS; Apple's own streams
label rows with the language plus at most one parenthetical word
(`English SDH`), and the picker row truncates long strings.

The analysis and the constraint study live in
[findings/label-surface.md](../plan/0003-full-subtitle-matrix/findings/label-surface.md).

## Decision

The label is **the language first, one type word in parentheses
second, nothing else**:

| class | row |
|---|---|
| plain text (subrip, webvtt, mov_text) | `English` |
| styled or TTML, converted form | `English (converted)` |
| bitmap-convertible, transcribed | `English (transcribed)` |
| unusable or absent language tag | `Subtitles (transcribed)` |

- The type word names the machine step that produced the row, so a
  misbehaving row names the step to blame: the converter for
  `(converted)`, the OCR for `(transcribed)`, the source file for the
  bare language. This is also the two-forms annotation duty
  (call/0003, call/0004), said in the viewer's terms.
- The type word appears only when it is true: without the converter
  configured no word appears, because the rendition serves the
  stream's own pipeline.
- The language is the probe-resolved name when the probe supplied one,
  the raw tag resolved through the culture table when it did not, and
  omitted when the tag is not a language tag at all.
- When rows would collide (same language, same form), the
  discriminator is appended *inside* the parentheses, the one case
  where the jargon is load-bearing, and the type word survives: the
  codec first (`English (transcribed, PGSSUB)`), then the author's own
  track title when the probe normalizes two codecs to one (ssa probes
  as `ass`, so the codec cannot tell the rows apart:
  `English (converted, SSA styled text)`), then the stream index.

## Consequences

- Codec strings, `Default`/`Forced` text and raw language tags never
  reach the ten-foot UI. The `DEFAULT`/`FORCED` attributes carry their
  flags to the OS without the NAME repeating them.
- The honest limit stands recorded: the picker cannot offer the
  burn-in form as a second row (SwiftFin selects client-side and never
  re-requests with `Encode`), so the label states which form the row
  is; it cannot create a choice the client will not make.
- Whether tvOS synthesizes anything from the `LANGUAGE` attribute
  alongside `NAME` is observable on the device only; the
  device-proof procedure records the picker rows as part of the
  attestation.
