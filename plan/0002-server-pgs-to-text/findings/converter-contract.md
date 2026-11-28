# Finding: the converter contract

Established on this machine (darwin, arm64, 8 cores) on 2026-11-28, from the
pinned fork worktree at `software/FFmpeg/main` (pin `a7ffc46c`). The spike
script is `spike-roundtrip.sh` beside this document; the gate re-runs it.

## Build recipe

```
./configure --enable-gpl --enable-libtesseract --enable-libass \
    --disable-doc --disable-ffplay --disable-autodetect --enable-pthreads
make -j8 ffmpeg
```

- The build needs `tesseract`, `libass`, and `pkgconf` (Homebrew here). Brew's
  tesseract ships only `eng` and `osd` language data; other languages need
  `tesseract-lang` (a server-packaging question for the implementation).
- `make -j` without a number means unlimited jobs and exhausts the process
  table; the job count must be bounded (8 here).
- The configure summary confirms the fork's surface is compiled in: the `ocr`
  filter, `subtitle_ocr.c`, `subtitle_render.c`, the `sup` demuxer and muxer,
  and the `pgs_frame_merge` bitstream filter. License: GPL version 2 or later.

## The CLI contract

Text to bitmap (the fixture direction):

```
ffmpeg -i source.srt -s 1920x1080 -c:s pgssub out.sup
```

- The PGS encoder **requires a canvas size** for text-to-bitmap conversion
  (`Canvas size required for text to bitmap subtitle conversion (use -s WxH)`).
  The server must always pass the canvas; 1920x1080 is the Blu-ray default.
- Rendering goes through libass (0.17.5), which used the CoreText font
  provider on this machine and picked Arial for the default style.

Bitmap to text (the server's direction):

```
ffmpeg -i roundtrip.sup -map 0:s:0 -c:s srt out.srt
```

- The OCR path engages through the ordinary subtitle encode path: no extra
  flag was needed for this conversion. The Tesseract language data comes from
  the installed data directory (`eng` present).

## Round-trip result

Three cues, roughly 8.5 seconds of dialogue: the recovered SRT's text matched
the source exactly, and the script's timing-strip diff is clean. Caveats the
server integration must not ignore:

1. The fixture is easy OCR (large, high-contrast, machine-rendered text).
   Real Blu-ray PGS is smaller, anti-aliased, and often italic; quality
   thresholds and preprocessing remain open (research question 2).
2. The conversion is a full-file pass: the cue timings come from the PGS
   presentation timestamps, so the HLS timeline alignment question (research
   question 5) is about segment boundaries, not about the conversion itself.
3. The canvas size is a per-job parameter the server owns; the conversion
   command the server builds must thread the video resolution through.
