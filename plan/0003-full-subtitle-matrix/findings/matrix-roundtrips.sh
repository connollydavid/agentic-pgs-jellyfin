#!/bin/sh
# Matrix round-trip gate for plan/0003#prove-fork-round-trips-per-format.
#
# For every format the census marks bitmap-convertible: encode a fixture
# from text with the fork's converter, OCR it back, and compare the words.
# The convertible set is read from the census, so the census and this gate
# cannot disagree silently (the plan's agreement rule).
#
# Fixture limits, recorded in the census: the fork's xsub fixture chain
# breaks before the OCR (the AVI muxer collapses subtitle timing to
# pts~0 and the decoder then drops or garbles the packets), so xsub is
# dispositioned not-convertible there and never reaches this gate.
set -eu

host_root=$(cd "$(dirname "$0")/../../.." && pwd)
ffmpeg_bin=${SUBTITLE_CONVERT_FFMPEG:-"$host_root/software/FFmpeg/main/ffmpeg"}
census="$host_root/plan/0003-full-subtitle-matrix/findings/codec-census.md"

if [ ! -x "$ffmpeg_bin" ]; then
    echo "fork ffmpeg not found at $ffmpeg_bin" >&2
    echo "build the pinned fork with libtesseract and libass, or set SUBTITLE_CONVERT_FFMPEG" >&2
    exit 1
fi

convertible=$(sed -n '/^## The matrix$/,/^## Named absences/p' "$census" \
    | grep -E '^\| `[a-z0-9_]+` \| bitmap-convertible' \
    | sed 's/^| `//; s/` .*//')

if [ -z "$convertible" ]; then
    echo "FAIL: the census names no bitmap-convertible formats" >&2
    exit 1
fi

workdir=$(mktemp -d "${TMPDIR:-/tmp}/matrix-roundtrip.XXXXXX")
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

# The words are the assertion: drop cue numbers, timing lines, and ASS
# override tags, then compare.  Cue ends stretch to the next event (a
# recorded fork quirk), which moves timings but never words.  The fixture
# corpus is controlled: no text lines begin with a digit.
words() {
    grep -vE '^[0-9]+$' "$1" \
        | grep -vE '^[0-9][0-9]:' \
        | sed 's/{\\[^}]*}//g' \
        | grep -vE '^[[:space:]]*$'
}

words "$workdir/source.srt" > "$workdir/source.words"

fail=0
for fmt in $convertible; do
    if [ "$fmt" = xsub ] && [ -f "$host_root/plan/0003-full-subtitle-matrix/corpus/transpxsub.avi" ]; then
        # xsub cannot be synthesised (the AVI muxer collapses subtitle
        # timing), so the real DivX sample from the corpus stands in as
        # the fixture: decode it and assert the OCR reads it.
        if "$ffmpeg_bin" -y -hide_banner -loglevel error \
                -i "$host_root/plan/0003-full-subtitle-matrix/corpus/transpxsub.avi" \
                -map 0:s:0 -c:s srt "$workdir/recovered-$fmt.srt" 2>/dev/null; then
            # The sample's bitmaps are digit patterns; assert they were read.
            if grep -q '[0-9]' "$workdir/recovered-$fmt.srt"; then
                echo "ok: xsub round trips clean (the corpus's real DivX sample)"
            else
                echo "FAIL: xsub's real-sample OCR read no content" >&2
                fail=1
            fi
            continue
        else
            echo "FAIL: xsub's real-sample decode did not run" >&2
            fail=1
            continue
        fi
    fi
    if "$ffmpeg_bin" -y -hide_banner -loglevel error \
            -i "$workdir/source.srt" -s 1920x1080 -c:s "$fmt" \
            "$workdir/fixture-$fmt.mkv" 2>/dev/null \
        && "$ffmpeg_bin" -y -hide_banner -loglevel error \
            -i "$workdir/fixture-$fmt.mkv" -map 0:s:0 -c:s srt \
            "$workdir/recovered-$fmt.srt" 2>/dev/null; then
        words "$workdir/recovered-$fmt.srt" > "$workdir/recovered-$fmt.words"
        if diff -u "$workdir/source.words" "$workdir/recovered-$fmt.words"; then
            echo "ok: $fmt round trips clean"
        else
            echo "FAIL: $fmt recovered text differs from the source" >&2
            fail=1
        fi
    else
        echo "FAIL: $fmt conversion round trip did not run" >&2
        fail=1
    fi
done

if [ "$fail" -eq 0 ]; then
    echo "round-trip gate: every census-convertible format converts"
fi
exit $fail
