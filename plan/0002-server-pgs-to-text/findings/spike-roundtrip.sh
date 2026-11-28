#!/bin/sh
# Spike: prove the fork's subtitle conversion round trip on a generated fixture.
# Text (SRT) to bitmap (SUP via the fork's PGS encoder), then bitmap back to
# text via the fork's Tesseract OCR, then compare the recovered text.
#
# Expects the converter binary built from the pinned fork worktree. Override
# the location with SUBTITLE_CONVERT_FFMPEG.
set -eu

host_root=$(cd "$(dirname "$0")/../../.." && pwd)
ffmpeg_bin=${SUBTITLE_CONVERT_FFMPEG:-"$host_root/software/FFmpeg/main/ffmpeg"}

if [ ! -x "$ffmpeg_bin" ]; then
    echo "converter not found at $ffmpeg_bin" >&2
    echo "build the pinned fork with libtesseract and libass, or set SUBTITLE_CONVERT_FFMPEG" >&2
    exit 1
fi

workdir=$(mktemp -d "${TMPDIR:-/tmp}/pgs-roundtrip.XXXXXX")
trap 'rm -rf "$workdir"' EXIT

cat > "$workdir/source.srt" <<'CUES'
1
00:00:01,000 --> 00:00:03,500
The satellite is in orbit.

2
00:00:04,000 --> 00:00:06,000
Nobody believed the readings.

3
00:00:07,250 --> 00:00:09,750
Until the sky answered.
CUES

echo "== text to bitmap (sup) =="
"$ffmpeg_bin" -y -hide_banner -loglevel error \
    -i "$workdir/source.srt" \
    -s 1920x1080 \
    -c:s pgssub "$workdir/roundtrip.sup" || {
    echo "text-to-bitmap failed; captured above" >&2; exit 1; }

echo "== bitmap to text (ocr) =="
"$ffmpeg_bin" -y -hide_banner -loglevel error \
    -i "$workdir/roundtrip.sup" \
    -map 0:s:0 -c:s srt "$workdir/roundtrip.srt" || {
    echo "bitmap-to-text failed; captured above" >&2; exit 1; }

echo "== compare recovered text =="
# The words are the assertion. Drop cue numbers, timing lines, and ASS
# override tags, then compare.  (A bare `sed -n 's///p'` strip is vacuous:
# with -n it emits only substituted lines, so both sides come out empty and
# the diff can never fail.  Found by plan/0003's matrix runner.)
strip_to_words() {
    grep -vE '^[0-9]+$' "$1" \
        | grep -vE '^[0-9][0-9]:' \
        | sed 's/{\\[^}]*}//g' \
        | grep -vE '^[[:space:]]*$'
}
strip_to_words "$workdir/source.srt" > "$workdir/source.text"
strip_to_words "$workdir/roundtrip.srt" > "$workdir/roundtrip.text"
if diff -u "$workdir/source.text" "$workdir/roundtrip.text"; then
    echo "round trip clean"
else
    echo "recovered text differs from source; see diff above" >&2
    exit 1
fi
