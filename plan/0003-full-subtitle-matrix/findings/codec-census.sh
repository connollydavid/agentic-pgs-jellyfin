#!/bin/sh
# Census gate for plan/0003#census-the-subtitle-codec-matrix.
#
# Every subtitle decoder the pinned fork ships must have exactly one matrix
# row in codec-census.md, and every matrix row must name a decoder the fork
# actually ships. Any mismatch exits non-zero.
set -eu

host_root=$(cd "$(dirname "$0")/../../.." && pwd)
ffmpeg_bin=${SUBTITLE_CONVERT_FFMPEG:-"$host_root/software/FFmpeg/main/ffmpeg"}
census="$host_root/plan/0003-full-subtitle-matrix/findings/codec-census.md"

if [ ! -x "$ffmpeg_bin" ]; then
    echo "fork ffmpeg not found at $ffmpeg_bin" >&2
    echo "build the pinned fork with libtesseract and libass, or set SUBTITLE_CONVERT_FFMPEG" >&2
    exit 1
fi
if [ ! -f "$census" ]; then
    echo "census doc not found at $census" >&2
    exit 1
fi

decoders=$("$ffmpeg_bin" -hide_banner -decoders 2>/dev/null \
    | awk 'NF >= 3 && $1 ~ /^S/ && $2 != "=" {print $2}' | sort)

fail=0
count=0
for d in $decoders; do
    count=$((count + 1))
    rows=$(grep -c "^| \`$d\` " "$census" || true)
    if [ "$rows" -ne 1 ]; then
        echo "FAIL: decoder $d has $rows matrix rows in the census (want exactly 1)" >&2
        fail=1
    fi
done
echo "census: $count subtitle decoders checked"

matrix_section=$(sed -n '/^## The matrix$/,/^## Named absences/p' "$census")
for row in $(printf '%s\n' "$matrix_section" | grep -oE '^\| `[a-z0-9_]+` ' | tr -d '|` ' | sort -u); do
    if ! printf '%s\n' "$decoders" | grep -qx "$row"; then
        echo "FAIL: census row $row names no decoder the fork ships" >&2
        fail=1
    fi
done

if [ "$fail" -eq 0 ]; then
    echo "census gate: every fork subtitle decoder is dispositioned"
fi
exit $fail
