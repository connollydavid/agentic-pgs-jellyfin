#!/bin/sh
# Generate the matrix fixture: a 60-second MKV carrying one track per
# subtitle class (plan/0003's census): subrip (native text), ass / ssa
# (styled text), webvtt (native text), PGSSUB / DVBSUB / DVDSUB
# (bitmap-convertible), 18 cues at exact timings.
#
#   usage: matrix-fixture.sh <output.mkv>
#
#   FFMPEG_MAIN      the main ffmpeg (video encode + mux; needs libx264)
#   FFMPEG_CONVERTER the fork's ffmpeg (text-to-bitmap subtitle conversion)
set -eu

OUT=${1:?usage: matrix-fixture.sh <output.mkv>}
FFMPEG_MAIN=${FFMPEG_MAIN:-/opt/homebrew/bin/ffmpeg}
FFMPEG_CONVERTER=${FFMPEG_CONVERTER:-/Users/dconnolly/dev/agentic-pgs-jellyfin/software/FFmpeg/main/ffmpeg}

workdir=$(mktemp -d "${TMPDIR:-/tmp}/matrix-fixture.XXXXXX")
trap 'rm -rf "$workdir"' EXIT

# The proven three-cue text, repeated in six 10-second blocks: 18 cues
# over 60 seconds.  The fixture starts at zero so the pipeline's input
# rebase is a no-op and cue timings compare directly.
python3 - "$workdir/source.srt" <<'EOF'
import sys
lines = []
n = 1
for k in range(6):
    base = k * 10
    for off_start, off_end, text in [
        (0.0, 2.5, "The satellite is in orbit."),
        (3.0, 5.0, "Nobody believed the readings."),
        (6.25, 8.75, "Until the sky answered."),
    ]:
        s = base + off_start
        e = base + off_end
        def ts(t):
            h = int(t // 3600); m = int((t % 3600) // 60); sec = t % 60
            sec_i = int(sec); ms = round((sec - sec_i) * 1000)
            return f"{h:02d}:{m:02d}:{sec_i:02d},{ms:03d}"
        lines.append(f"{n}\n{ts(s)} --> {ts(e)}\n{text}\n")
        n += 1
open(sys.argv[1], "w").write("\n".join(lines) + "\n")
EOF

# One bitmap intermediate per convertible format, rendered by the fork
# (text-to-bitmap is fork-only; the main ffmpeg cannot do it).
for fmt in pgssub dvbsub dvdsub; do
    "$FFMPEG_CONVERTER" -y -hide_banner -loglevel error \
        -i "$workdir/source.srt" -s 1920x1080 -c:s "$fmt" \
        "$workdir/sub-$fmt.mkv"
done

# The styled-text intermediates: ass and ssa re-encoded from the same
# srt, and the webvtt passthrough. Text-to-text, either ffmpeg can.
for fmt in ass ssa webvtt; do
    "$FFMPEG_MAIN" -y -hide_banner -loglevel error \
        -i "$workdir/source.srt" -c:s "$fmt" \
        "$workdir/sub-$fmt.mkv"
done

# The 60-second video: a test pattern (burn-in would visibly bake text
# into the pattern) and silent stereo audio.
"$FFMPEG_MAIN" -y -hide_banner -loglevel error \
    -f lavfi -i "testsrc2=size=1920x1080:rate=30" \
    -f lavfi -i "anullsrc=channel_layout=stereo:sample_rate=48000" \
    -t 60 -c:v libx264 -pix_fmt yuv420p -profile:v main -preset medium -crf 20 \
    -c:a aac -b:a 128k "$workdir/video.mp4"

# The mux: video, audio, then seven subtitle tracks in picker order.
"$FFMPEG_MAIN" -y -hide_banner -loglevel error \
    -i "$workdir/video.mp4" -i "$workdir/source.srt" \
    -i "$workdir/sub-ass.mkv" -i "$workdir/sub-ssa.mkv" -i "$workdir/sub-webvtt.mkv" \
    -i "$workdir/sub-pgssub.mkv" -i "$workdir/sub-dvbsub.mkv" -i "$workdir/sub-dvdsub.mkv" \
    -map 0:v -map 0:a -map 1:0 -map 2:0 -map 3:0 -map 4:0 -map 5:0 -map 6:0 -map 7:0 \
    -c:v copy -c:a copy -c:s copy \
    -metadata:s:s:0 language=eng -metadata:s:s:0 title="SRT text track" \
    -metadata:s:s:1 language=eng -metadata:s:s:1 title="ASS styled text" \
    -metadata:s:s:2 language=eng -metadata:s:s:2 title="SSA styled text" \
    -metadata:s:s:3 language=eng -metadata:s:s:3 title="WebVTT text" \
    -metadata:s:s:4 language=eng -metadata:s:s:4 title="PGS bitmap track" \
    -metadata:s:s:5 language=eng -metadata:s:s:5 title="DVB bitmap track" \
    -metadata:s:s:6 language=eng -metadata:s:s:6 title="DVD bitmap track" \
    "$OUT"

echo "fixture written: $OUT"
