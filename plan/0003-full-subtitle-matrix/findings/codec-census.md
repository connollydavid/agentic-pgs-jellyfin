# The subtitle codec census

**Task**: plan/0003#census-the-subtitle-codec-matrix. This document defines
what "100%" means operationally: every subtitle decoder the pinned fork
build ships appears here exactly once, classified, with a delivery
disposition. `codec-census.sh` gates the coverage both ways (no decoder
undispositioned, no row naming a decoder the fork does not ship).

**Build under census**: `software/FFmpeg/main/ffmpeg`, the pinned fork
worktree (`pgs7-8.1`, head `05e925dcf4`), built `--enable-gpl
--enable-version3 --enable-libtesseract --enable-libass --enable-libxml2
--enable-libzvbi --enable-libaribb24 --disable-doc --disable-ffplay
--disable-autodetect --enable-pthreads`. This milestone added the three
subtitle libraries (libxml2, zvbi, aribb24) to the build; the absences
recorded further down are closed by it. Override the binary with
`SUBTITLE_CONVERT_FFMPEG`.

## The classes

- **native-text**: the decoder emits text. The server delivers these as
  WebVTT through Jellyfin's existing text path (HLS rendition or external);
  conversion is never involved; burn-in is never the answer.
- **bitmap-convertible**: the decoder emits bitmaps and the fork's
  conversion pipeline (render to canvas via libass, OCR via Tesseract) reads
  them. The server converts on demand and delivers the converted track as a
  WebVTT rendition, per the POC policy (call/0003): advertised in the master
  playlist, raw delivery masked, failure degrading to burn-in, never a
  dropped subtitle.
- **not-convertible**: bitmap the pipeline cannot read, or whose fixture
  chain breaks before the OCR can be exercised. Burn-in is the only honest
  delivery. Empty at this revision: xsub's reclassification (a real DivX
  sample proved the OCR path) emptied the class.

## The matrix

| decoder | class | disposition |
|---|---|---|
| `ass` | native-text | styled text: two annotated deliveries under the conversion policy: the converted VTT (the fork's geometry annotation: align, the line's anchor edge, position, size from the \an/\pos overrides and the Style/Dialogue margins) and the burn-in (the full author styling: colors, fonts, outline, karaoke, motion, drawings, the parts WebVTT cannot represent per-cue). The converted rendition is annotated "(converted)" in the manifest. |
| `ssa` | native-text | styled text: the same two annotated deliveries as `ass` (the geometry-annotated conversion and the styling-faithful burn-in). |
| `srt` | native-text | WebVTT via the text path; never burn-in |
| `subrip` | native-text | WebVTT via the text path; never burn-in (same codec as `srt`, distinct decoder entry) |
| `webvtt` | native-text | passes through as VTT; never burn-in |
| `mov_text` | native-text | WebVTT via the text path; never burn-in |
| `cc_dec` | native-text | EIA-608/708 captions decode to text; WebVTT via the text path; never burn-in |
| `jacosub` | native-text | WebVTT via the text path; never burn-in |
| `microdvd` | native-text | WebVTT via the text path; never burn-in |
| `mpl2` | native-text | WebVTT via the text path; never burn-in |
| `pjs` | native-text | WebVTT via the text path; never burn-in |
| `realtext` | native-text | WebVTT via the text path; never burn-in |
| `sami` | native-text | WebVTT via the text path; never burn-in |
| `stl` | native-text | EBU STL; WebVTT via the text path; never burn-in |
| `subviewer` | native-text | WebVTT via the text path; never burn-in |
| `subviewer1` | native-text | WebVTT via the text path; never burn-in |
| `text` | native-text | raw text; WebVTT via the text path; never burn-in |
| `vplayer` | native-text | WebVTT via the text path; never burn-in |
| `libzvbi_teletextdec` | native-text | DVB teletext: the decoder emits bitmap by default and text or ASS under its `txt_format` option, so the text path serves it with the option set. Proven on a real Swedish broadcast capture (corpus/dvbteletext.ts: 20 cues of live teletext, Finnish content read through the decoder). No synthetic fixture is possible (no encoder exists). |
| `libaribb24` | native-text | ARIB STD-B24 captions decode to ASS text (`ff_ass_add_rect`); WebVTT via the text path; never burn-in. Proven on a real Japanese ISDB capture (corpus/channel21_clear.ts: live captions through the fork's demuxer and libaribb24, ruby annotations and gaiji symbols included; the decode's ass and srt outputs are in the corpus). |
| `pgssub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure (POC-proven end to end) |
| `dvbsub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure. Proven synthetically and on a real BBC broadcast capture (corpus/bbc-dvbsub.ts: 197 cues of live UK subtitles read through the fork's OCR). |
| `dvdsub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure |
| `xsub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure. Proven on a real DivX sample (corpus/transpxsub.avi: six test bitmaps at six alignments, all read cleanly through the fork's OCR). The fork still cannot GENERATE xsub fixtures (the AVI muxer collapses subtitle timing), so the synthetic round-trip gate substitutes the real sample when the corpus carries it. |

Fixture note: the fork encodes `pgssub`, `dvbsub` and `dvdsub`, and those
three round trip cleanly from its own fixtures. `xsub`'s only container is
AVI, whose muxer collapses subtitle timing before the decoder can read the
events; its row records the break.

## Named absences: decoders this build does not ship

**None.** The three absences recorded earlier this milestone (ttml,
dvb_teletext, arib_caption) are closed: the rebuild added libxml2, zvbi and
aribb24, and the fork gained the `libaribb24` and `libzvbi_teletextdec`
decoders. One correction to the earlier record: ttml was never a library
gap. FFmpeg has **no TTML decoder at all** (only an encoder and muxer), and
none is needed for delivery: TTML is XML text the player parses, so the
server serves it through the existing external text path untouched. It is
a text format in the negotiation's sense and never a conversion question.

## What 100% now means

Every decoder row above is dispositioned; the negotiation task must honour
the dispositions for every client. For an AVPlayer client (Theo's App Store
SwiftFin), the picture is: 20 native-text decoders delivered as WebVTT by
the text path, 4 bitmap decoders delivered as converted WebVTT renditions,
0 formats left with burn-in as the only answer, and no build absences. The
round-trip gate proves the bitmap conversions empirically, synthetically
for pgssub, dvbsub and dvdsub, and against a real DivX sample for xsub;
and the corpus carries real broadcast captures for dvbsub (the BBC, 197
cues) and dvb_teletext (the Swedish capture, 20 cues). The device proof
proves the picture on the living-room screen.
