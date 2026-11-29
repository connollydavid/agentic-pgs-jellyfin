#!/bin/sh
# VTT fidelity gate for plan/0003#make-the-vtt-output-faithful.
#
# Runs the full fork pipeline on a zero-based fixture: text -> bitmap
# (PGS) -> OCR text -> WebVTT (the alignment annotated into the cue
# settings), then asserts the output against the
# committed golden file: the cue timings must survive exactly and no ASS
# override tags may reach the VTT cues.  The fixture starts at zero so
# the pipeline's input rebase is a no-op and the comparison is direct.
#
# Timing fidelity is earned by two fork fixes (plan/0003): the OCR path
# flushes the buffered run when a CLEAR (a blank subtitle event) arrives,
# and the encode loop passes blank events through instead of dropping
# them into the end-of-stream flush.  Before those, every cue ended at a
# flat 5-second fallback.
set -eu

host_root=$(cd "$(dirname "$0")/../../.." && pwd)
ffmpeg_bin=${SUBTITLE_CONVERT_FFMPEG:-"$host_root/software/FFmpeg/main/ffmpeg"}
golden="$host_root/plan/0003-full-subtitle-matrix/findings/vtt-golden.vtt"

if [ ! -x "$ffmpeg_bin" ]; then
    echo "fork ffmpeg not found at $ffmpeg_bin" >&2
    echo "build the pinned fork with libtesseract and libass, or set SUBTITLE_CONVERT_FFMPEG" >&2
    exit 1
fi
if [ ! -f "$golden" ]; then
    echo "golden vtt not found at $golden" >&2
    exit 1
fi

workdir=$(mktemp -d "${TMPDIR:-/tmp}/vtt-golden.XXXXXX")
trap 'rm -rf "$workdir"' EXIT

cat > "$workdir/source.srt" <<'CUES'
1
00:00:00,000 --> 00:00:02,500
The satellite is in orbit.

2
00:00:03,000 --> 00:00:05,000
Nobody believed the readings.

3
00:00:06,250 --> 00:00:08,750
Until the sky answered.
CUES

# text -> bitmap (the fork's conversion encoder)
"$ffmpeg_bin" -y -hide_banner -loglevel error \
    -i "$workdir/source.srt" -s 1920x1080 -c:s pgssub "$workdir/fixture.sup"

# bitmap -> text (the fork's OCR; the server's converter path)
"$ffmpeg_bin" -y -hide_banner -loglevel error \
    -i "$workdir/fixture.sup" -map 0:s:0 -c:s srt "$workdir/recovered.srt"

# srt -> vtt (the downstream conversion the profile targets)
"$ffmpeg_bin" -y -hide_banner -loglevel error \
    -i "$workdir/recovered.srt" -c:s webvtt "$workdir/recovered.vtt"

# No ASS override tags may reach a VTT cue.
if grep -q '{\\' "$workdir/recovered.vtt"; then
    echo "FAIL: ASS override tags leaked into the VTT" >&2
    exit 1
fi

# The whole VTT must match the golden: timings and words, byte for byte.
if diff -u "$golden" "$workdir/recovered.vtt"; then
    echo "vtt golden gate: timings exact, cues clean"
else
    echo "FAIL: the VTT drifted from the golden (see diff above)" >&2
    exit 1
fi
