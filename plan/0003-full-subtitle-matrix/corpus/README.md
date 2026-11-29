# The sample corpus

Real-world files backing the census's proofs. The sources:

- `transpxsub.avi`: samples.mplayerhq.hu, ffmpeg-bugs/trac/ticket3247
  (committed; the xsub proof stands in for the impossible synthetic
  fixture in the round-trip gate)
- `dvbteletext.ts`: samples.mplayerhq.hu, ffmpeg-bugs/trac/ticket4165
  (a Swedish broadcast; the teletext proof: 20 cues via txt_format=ass)
- `bbc-dvbsub.ts`: samples.mplayerhq.hu, sub/dvbsub
  (a live BBC capture; the dvbsub proof: 197 cues through the OCR)
- `dvbtextualsubtitles.ts`, `channel4-teletext.ts`, `teletextsubtitles.ts`,
  `loewe.ts`, `arib-captions.ts`: supplementary captures
  (dvbtextualsubtitles is character-string-mode dvbsub; the "TT" files
  are Time Team captures, not teletext; arib-captions.ts lacks the PMT
  data-component descriptors that the TS demuxer requires)

The large broadcast captures are deliberately not committed; the proof
outputs (the `*-ocr.srt` files) are.
