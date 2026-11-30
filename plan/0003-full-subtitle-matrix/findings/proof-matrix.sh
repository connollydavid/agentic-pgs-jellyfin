#!/bin/bash
# Integration test: the full server-side matrix contract over HTTP.
#
# Preconditions (the workflow's job): a FRESH server data directory, the
# server booting on localhost:8096 with the main ffmpeg, the fork's
# converter binary built, and the MatrixTest fixture generated next to a
# TestMovie-less media dir (the IT creates the library itself).
#
#   MATRIX_MEDIA_DIR   the media dir holding MatrixTest.mkv (required)
#   CONVERTER          the fork's ffmpeg path (required)
#
# The assertions: the wizard seeds, the converter configures, all four
# subtitle tracks resolve method=Hls for the measured SwiftFin client,
# the master playlist advertises all four renditions, the converted DVB
# and DVD renditions serve VTT with the fixture's words and timings, and
# with the converter cleared the bitmap tracks fall back to burn-in.
set -uo pipefail

BASE=http://localhost:8096
CONVERTER=${CONVERTER:?set CONVERTER to the fork ffmpeg}
MEDIA_DIR=${MATRIX_MEDIA_DIR:?set MATRIX_MEDIA_DIR to the dir holding MatrixTest.mkv}
PASS=0
FAIL=0

note() { echo "== $*"; }
expect() { # expect <desc> <needle> <haystack>
    if printf '%s' "$3" | grep -qF "$2"; then
        echo "   PASS: $1"
        PASS=$((PASS+1))
    else
        echo "   FAIL: $1"
        echo "   (wanted: $2)"
        FAIL=$((FAIL+1))
    fi
}
TOKEN=""

api() { # api <method> <path> [body]
    local method=$1 path=$2 body=${3:-}
    if [ -n "$TOKEN" ]; then
        if [ -n "$body" ]; then
            curl -s -X "$method" -H "Authorization: MediaBrowser Client=\"proof\", Device=\"script\", DeviceId=\"proof-script\", Version=\"1.0\", Token=\"$TOKEN\"" \
                -H 'Content-Type: application/json' -d "$body" "$BASE$path"
        else
            curl -s -X "$method" -H "Authorization: MediaBrowser Client=\"proof\", Device=\"script\", DeviceId=\"proof-script\", Version=\"1.0\", Token=\"$TOKEN\"" "$BASE$path"
        fi
    else
        curl -s -X "$method" -H 'Authorization: MediaBrowser Client="proof", Device="script", DeviceId="proof-script", Version="1.0"' -H 'Content-Type: application/json' -d "$body" "$BASE$path"
    fi
}

wait_up() {
    for _ in $(seq 1 90); do
        if curl -s "$BASE/System/Info/Public" | grep -q Version; then return 0; fi
        sleep 2
    done
    echo "server did not come up"; exit 1
}

note "waiting for the server"
wait_up
note "server is up"

# The wizard: idempotent on an already-configured server.
api POST /Startup/Configuration '{"UICulture":"en-US","MetadataCountryCode":"US","PreferredMetadataLanguage":"en"}' >/dev/null
api GET /Startup/User >/dev/null
api POST /Startup/User '{"Name":"admin","Password":"proof-password"}' >/dev/null
api POST /Startup/Complete '' >/dev/null
note "startup wizard completed"

TOKEN=$(curl -s -X POST -H 'Authorization: MediaBrowser Client="proof", Device="script", DeviceId="proof-script", Version="1.0"' -H 'Content-Type: application/json' -d '{"Username":"admin","Pw":"proof-password"}' "$BASE/Users/AuthenticateByName" | jq -r .AccessToken)
[ "$TOKEN" != "null" ] && [ -n "$TOKEN" ] && echo "   PASS: authenticated" && PASS=$((PASS+1)) || { echo "   FAIL: authentication"; exit 1; }

note "configuring the subtitle converter"
ENC=$(api GET /System/Configuration/encoding)
echo "$ENC" | jq --arg p "$CONVERTER" '.SubtitleConverterPath = $p' > /tmp/enc-matrix.json
api POST /System/Configuration/encoding "$(cat /tmp/enc-matrix.json)" >/dev/null
ENC2=$(api GET /System/Configuration/encoding)
expect "converter path persisted" "$CONVERTER" "$ENC2"

note "creating a library over the matrix fixture"
curl -s -X POST -H "Authorization: MediaBrowser Client=\"proof\", Device=\"script\", DeviceId=\"proof-script\", Version=\"1.0\", Token=\"$TOKEN\"" \
    "$BASE/Library/VirtualFolders?name=MatrixMovies&collectionType=movies&paths=$MEDIA_DIR&refreshLibrary=true" >/dev/null
sleep 8

ITEM_ID=""
MS_ID=""
for _ in $(seq 1 40); do
    ITEM=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources")
    ITEM_ID=$(echo "$ITEM" | jq -r '.Items[] | select(.Name == "MatrixTest") | .Id' | head -1)
    [ -n "$ITEM_ID" ] && break
    sleep 6
done
[ -n "$ITEM_ID" ] && { echo "   PASS: item discovered ($ITEM_ID)"; PASS=$((PASS+1)); } || { echo "   FAIL: item not found"; api GET "/Items" | head -c 400; exit 1; }
MS_ID=$(echo "$ITEM" | jq -r '[.Items[] | select(.Id == "'$ITEM_ID'")][0].MediaSources[0].Id')

USER_ID=$(api GET /Users/Me | jq -r .Id)

# The measured-client shape: Swiftfin tvOS 1.7.1 (the device proof's client),
# a bitmap burn-in entry alongside the text acceptance, client-side selection.
TV_BODY='{"DeviceProfile":{"SubtitleProfiles":[{"Format":"pgssub","Method":"Encode"},{"Format":"vtt","Method":"Hls"}],"TranscodingProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"hevc,h264,mpeg4","AudioCodec":"aac,ac3","Protocol":"hls","EnableSubtitlesInManifest":true,"MinSegments":2,"BreakOnNonKeyFrames":true}],"MaxStreamingBitrate":51116411},"MaxStreamingBitrate":51116411,"MediaSourceId":"'$MS_ID'","SubtitleStreamIndex":-1,"UserId":"'$USER_ID'"}'

note "proof 1: PlaybackInfo resolves every track for the measured client"
PB=$(api POST "/Items/$ITEM_ID/PlaybackInfo" "$TV_BODY")
TRACKS=$(echo "$PB" | jq -r '[.MediaSources[0].MediaStreams[] | select(.Type == "Subtitle")] | length')
expect "every subtitle track resolved (srt ass ssa webvtt pgs dvb dvd)" "7" "$TRACKS"
for t in 0 1 2 3 4 5 6; do
    METHOD=$(echo "$PB" | jq -r '[.MediaSources[0].MediaStreams[] | select(.Type == "Subtitle")]['"$t"'] | .DeliveryMethod // "unset"')
    expect "track $t delivered as Hls (never burn-in)" "Hls" "$METHOD"
done

note "proof 2: the master playlist advertises every rendition"
TURL=$(echo "$PB" | jq -r '.MediaSources[0].TranscodingUrl // empty')
M3U8=$(api GET "$TURL")
RENDITIONS=$(printf '%s' "$M3U8" | grep -c 'TYPE=SUBTITLES')
expect "every subtitle rendition advertised (the full matrix)" "7" "$RENDITIONS"
expect "the plain rows disambiguate by codec (the one load-bearing case)" "English (SUBRIP)" "$M3U8"
expect "the transcribed rows name their step" "English (transcribed, PGSSUB)" "$M3U8"
expect "the converted rows name their step" "English (converted, ASS styled text)" "$M3U8"
expect "the probe-normalized rows disambiguate by their own title" "English (converted, SSA styled text)" "$M3U8"

note "proof 3: a converted bitmap rendition serves VTT with the fixture's words"
TDIR="${TURL%%\?*}"; TDIR="${TDIR%/*}"
for NAME_IDX in "DVBSUB:3" "DVDSUB:4"; do
    NAME=${NAME_IDX%%:*}; IDX=${NAME_IDX##*:}
    REND_URI=$(printf '%s' "$M3U8" | grep "$NAME" | head -1 | sed 's/.*URI="\([^"]*\)".*/\1/')
    REND_PATH=${REND_URI#/}
    SUBURL="$TDIR/$REND_PATH"
    SUBPATH="${SUBURL%%\?*}"
    SUBDIR="${SUBPATH%/*}"
    SUBM3U8=$(api GET "$SUBURL")
    # The segment is relative to the sub-playlist's own directory (HTTP
    # rules); the m3u8 lines end CRLF, so strip the carriage returns.
    SEG=$(printf '%s' "$SUBM3U8" | tr -d '\r' | grep -E '^stream\.vtt' | head -1)
    VTT=$(api GET "$SUBDIR/$SEG")
    expect "$NAME rendition serves WEBVTT" "WEBVTT" "$VTT"
    expect "$NAME VTT carries the fixture's words" "Nobody believed the readings" "$VTT"
    if printf '%s' "$VTT" | grep -q '{\\'; then
        echo "   FAIL: $NAME VTT carries raw ASS override tags"
        FAIL=$((FAIL+1))
    else
        echo "   PASS: $NAME VTT is free of ASS override tags"
        PASS=$((PASS+1))
    fi
done

note "proof 4: the gated TTML play's rendition serves converted WebVTT"
# The renderer gate (the Apple TV operator run's failure 1) forces the
# MatrixTTML direct play into the transcode; its TTML rendition must then
# actually serve WebVTT — ffmpeg has no TTML decoder, so the server copies
# the raw XML and parses it in-process.
TTML_ITEM=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '.Items[] | select(.Name == "MatrixTTML") | .Id' | head -1)
if [ -n "$TTML_ITEM" ]; then
    TTML_MS=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '.Items[] | select(.Id == "'$TTML_ITEM'") | .MediaSources[0].Id')
    TTML_IDX=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '[.Items[] | select(.Id == "'$TTML_ITEM'")][0].MediaSources[0].MediaStreams[] | select(.Codec == "ttml") | .Index')
    TPB=$(api POST "/Items/$TTML_ITEM/PlaybackInfo" '{"DeviceProfile":{"DirectPlayProfiles":[{"Container":"mp4,m4v","AudioCodec":"aac,ac3,alac,eac3,flac","VideoCodec":"h264,mpeg4,hevc","Type":"Video"}],"SubtitleProfiles":[{"Format":"ttml","Method":"Embed"},{"Format":"vtt","Method":"Hls"}],"TranscodingProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"hevc,h264,mpeg4","AudioCodec":"aac,ac3","Protocol":"hls","EnableSubtitlesInManifest":true,"MinSegments":2,"BreakOnNonKeyFrames":true}],"MaxStreamingBitrate":51116411},"MaxStreamingBitrate":51116411,"MediaSourceId":"'$TTML_MS'","SubtitleStreamIndex":'$TTML_IDX',"UserId":"'$USER_ID'"}')
    TTURL=$(echo "$TPB" | jq -r '.MediaSources[0].TranscodingUrl // empty')
    expect "the gated TTML play delivers the renditions" "SubtitleMethod=Hls" "$(printf '%s' "$TTURL" | grep -oE 'SubtitleMethod=[A-Za-z]+' | head -1)"
    TM3U8=$(api GET "$TTURL")
    TREND_URI=$(printf '%s' "$TM3U8" | grep "Subtitles/$TTML_IDX/" | head -1 | sed 's/.*URI="\([^"]*\)".*/\1/')
    TREND_PATH=${TREND_URI#/}
    TDIR="${TTURL%%\?*}"; TDIR="${TDIR%/*}"
    TSUBM3U8=$(api GET "$TDIR/$TREND_PATH")
    # The segment is relative to the sub-playlist's own directory (HTTP
    # rules); the m3u8 lines end CRLF, so strip the carriage returns.
    TSEG=$(printf '%s' "$TSUBM3U8" | tr -d '\r' | grep -E '^stream\.vtt' | head -1)
    TSUBPATH="${TDIR}/$TREND_PATH"
    TSUBPATH="${TSUBPATH%%\?*}"
    TSUBDIR="${TSUBPATH%/*}"
    TVTT=$(api GET "$TSUBDIR/$TSEG")
    expect "the TTML rendition serves WEBVTT" "WEBVTT" "$TVTT"
    expect "the TTML rendition carries the fixture's words" "The satellite is in orbit" "$TVTT"
fi

note "negative control: with the converter cleared, bitmap negotiation returns burn-in"
echo "$ENC" | jq '.SubtitleConverterPath = ""' > /tmp/enc-matrix-off.json
api POST /System/Configuration/encoding "$(cat /tmp/enc-matrix-off.json)" >/dev/null
PB2=$(api POST "/Items/$ITEM_ID/PlaybackInfo" "$TV_BODY")
PGS_DELIVERY2=$(echo "$PB2" | jq -r '[.MediaSources[0].MediaStreams[] | select(.Type == "Subtitle")][1] | .DeliveryMethod // "unset"')
expect "without the converter the bitmap stream resolves Encode (today's behavior)" "Encode" "$PGS_DELIVERY2"
TURL2=$(echo "$PB2" | jq -r '.MediaSources[0].TranscodingUrl // empty')
M3U8_2=$(api GET "$TURL2")
ANN2=$(printf '%s' "$M3U8_2" | grep -c '(converted)' || true)
expect "without the converter the styled renditions do not claim converted" "0" "$ANN2"
api POST /System/Configuration/encoding "$(cat /tmp/enc-matrix.json)" >/dev/null

note "device-failure guards (the Apple TV operator run's findings)"

# Failure 1: the MatrixTTML direct play lost the selected TTML track —
# AVPlayer renders nothing for text embedded in a direct-played file.
# The renderer-capability gate must force the transcode with the
# renditions instead.
TTML_ITEM=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '.Items[] | select(.Name == "MatrixTTML") | .Id' | head -1)
if [ -n "$TTML_ITEM" ]; then
    TTML_MS=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '.Items[] | select(.Id == "'$TTML_ITEM'") | .MediaSources[0].Id')
    TTML_IDX=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '[.Items[] | select(.Id == "'$TTML_ITEM'")][0].MediaSources[0].MediaStreams[] | select(.Codec == "ttml") | .Index')
    TPB=$(api POST "/Items/$TTML_ITEM/PlaybackInfo" '{"DeviceProfile":{"DirectPlayProfiles":[{"Container":"mp4,m4v","AudioCodec":"aac,ac3,alac,eac3,flac","VideoCodec":"h264,mpeg4,hevc","Type":"Video"},{"Container":"mov","AudioCodec":"aac,ac3,alac,eac3,mp3,pcm_s16be,pcm_s16le,pcm_s24be,pcm_s24le","VideoCodec":"h264,mjpeg,mpeg4,hevc","Type":"Video"}],"SubtitleProfiles":[{"Format":"cc_dec","Method":"Embed"},{"Format":"ttml","Method":"Embed"},{"Format":"pgssub","Method":"Encode"},{"Format":"xsub","Method":"Encode"},{"Format":"vtt","Method":"Hls"}],"TranscodingProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"hevc,h264,mpeg4","AudioCodec":"aac,ac3","Protocol":"hls","EnableSubtitlesInManifest":true,"MinSegments":2,"BreakOnNonKeyFrames":true}],"MaxStreamingBitrate":51116411},"MaxStreamingBitrate":51116411,"MediaSourceId":"'$TTML_MS'","SubtitleStreamIndex":'$TTML_IDX',"UserId":"'$USER_ID'"}')
    TTML_STATIC_URL=$(echo "$TPB" | jq -r '.MediaSources[0].TranscodingUrl // ""')
    TTML_STATIC_COUNT=$(printf '%s' "$TTML_STATIC_URL" | grep -c 'Static=true' || true)
    expect "the selected TTML track does NOT direct-play on the AVPlayer client (the renderer cannot embed-render)" "0" "$TTML_STATIC_COUNT"
    TTML_METHOD=$(printf '%s' "$TTML_STATIC_URL" | grep -oE "SubtitleMethod=[A-Za-z]+" | head -1 | cut -d= -f2)
    expect "the gated TTML play delivers the HLS renditions instead" "Hls" "$TTML_METHOD"
fi

# Failure 2: the transpxsub playback with nothing selected — SubtitleMethod
# was Encode (burn-in of nothing), so the picker offered no conversions.
# With a convertible bitmap track and no selection, the delivery is HLS.
XSUB_ITEM=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '.Items[] | select(.Name == "transpxsub") | .Id' | head -1)
if [ -n "$XSUB_ITEM" ]; then
    XSUB_MS=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources" | jq -r '.Items[] | select(.Id == "'$XSUB_ITEM'") | .MediaSources[0].Id')
    XPB=$(api POST "/Items/$XSUB_ITEM/PlaybackInfo" '{"DeviceProfile":{"SubtitleProfiles":[{"Format":"pgssub","Method":"Encode"},{"Format":"xsub","Method":"Encode"},{"Format":"vtt","Method":"Hls"}],"TranscodingProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"hevc,h264,mpeg4","AudioCodec":"aac,ac3","Protocol":"hls","EnableSubtitlesInManifest":true,"MinSegments":2,"BreakOnNonKeyFrames":true}],"MaxStreamingBitrate":51116411},"MaxStreamingBitrate":51116411,"MediaSourceId":"'$XSUB_MS'","SubtitleStreamIndex":-1,"UserId":"'$USER_ID'"}')
    XMETHOD=$(echo "$XPB" | jq -r '.MediaSources[0].TranscodingUrl // "NONE"' | grep -oE "SubtitleMethod=[A-Za-z]+" | head -1 | cut -d= -f2)
    expect "the unselected convertible track delivers HLS (the renditions are advertised)" "Hls" "$XMETHOD"
    XM3U8=$(api GET "$(echo "$XPB" | jq -r '.MediaSources[0].TranscodingUrl')")
    XREND=$(printf '%s' "$XM3U8" | grep -c 'TYPE=SUBTITLES')
    expect "the xsub rendition is advertised with no selection" "1" "$XREND"
fi

echo
echo "MATRIX-IT-DONE pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
