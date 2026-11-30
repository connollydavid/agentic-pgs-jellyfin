# The picker label surface (in design)

What the ten-foot UI shows for a rendition row, and the constraint that
fits it. Companion to the renderer gate and the two-forms policy.

## Measured

- The row is the master playlist's `EXT-X-MEDIA` `NAME` string. The
  device run's labels came straight from the manifest; the current
  strings (codec jargon, `Default`, `Undefined`, a malformed
  `de-xx;02` language tag raw) are all ours to shape.
- Apple's own streams label rows with the language plus at most one
  parenthetical word (`English`, `English SDH`). The picker row is a
  single focused line and truncates long strings.
- This Mac's AVFoundation will not materialize HLS media-selection
  groups (the sync and async APIs both return empty even for Apple's
  reference streams), so whether tvOS synthesizes anything from the
  `LANGUAGE` attribute alongside `NAME` is observable on the device
  only. The device attestation records what each row literally shows.

## The scheme (proposed)

| class | row |
|---|---|
| plain text (subrip, webvtt, mov_text) | `English` |
| styled or TTML, converted form | `English (converted)` |
| bitmap-convertible, transcribed | `English (transcribed)` |
| unusable language tag | `Subtitles (transcribed)` |

Language first (the viewer's actual choice), one type word in
parentheses second, codec strings never, except the collision rule:
when two rows would render identically, append the codec *inside* the
parentheses (`English (converted, ASS)`), so the type word survives
the collision; the one case where the jargon is load-bearing. The
decision is recorded as
[call/0005](../../call/0005-tv-scale-rendition-labels.md).

The honest limit, recorded so nobody rediscovers it: the picker cannot
offer the burn-in form as a second row. SwiftFin selects client-side
and never re-requests with `Encode` (measured, plan/0002), so for
styled and TTML tracks the converted rendition is the only
client-selectable form; the burn-in delivery applies when a client's
profile declares it. The label states which form the row is; it cannot
create a choice the client will not make.
