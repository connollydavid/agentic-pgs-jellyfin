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
  delivery. One format sits here with the exact break recorded in its row;
  it leaves on a working fixture chain.

## The matrix

| decoder | class | disposition |
|---|---|---|
| `ass` | native-text | WebVTT via the text path; never burn-in |
| `ssa` | native-text | WebVTT via the text path; never burn-in |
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
| `libaribb24` | native-text | ARIB STD-B24 captions decode to ASS text (`ff_ass_add_rect`); WebVTT via the text path; never burn-in. No encoder exists, so no synthetic fixture is possible; the decode path is upstream-stock and the proof defers to a real broadcast sample. |
| `libzvbi_teletextdec` | native-text | DVB teletext: the decoder emits bitmap by default and text or ASS under its `txt_format` option, so the text path serves it with the option set. No encoder exists, so no synthetic fixture is possible; proof defers to a real broadcast sample. |
| `pgssub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure (POC-proven end to end) |
| `dvbsub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure |
| `dvdsub` | bitmap-convertible | convert on demand (OCR) to a WebVTT rendition; raw delivery masked; burn-in only on conversion failure |
| `xsub` | not-convertible | burn-in fallback. The OCR pipeline is codec-agnostic after decode, but the fixture chain breaks before it: the AVI muxer (xsub's only container) collapses subtitle timing to pts~0, and the xsub decoder then drops or garbles the packets, so no clean fixture can be produced to prove conversion. Reclassify when a working fixture chain exists (an upstream avi/xsub timing fix, or a known-good DivX sample in the corpus). |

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
the text path, 3 bitmap decoders delivered as converted WebVTT renditions,
1 format (xsub) with burn-in as the honest fallback until a fixture chain
can prove conversion, and no build absences left. The round-trip gate
proves the three bitmap conversions empirically; the device proof proves
the picture on the living-room screen.
