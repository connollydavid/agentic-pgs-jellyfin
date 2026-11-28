#!/bin/bash
# Server-side proof: stand up the integration branch, feed it a PGS-only title,
# and assert the compatible-subtitle (text) path end to end through the HTTP API.
set -uo pipefail

ROOT=/private/var/folders/vf/m58pfd450dxbnlpsdg09r_c00000gn/T/opencode/pgs-e2e
JF=/Users/dconnolly/dev/agentic-pgs-jellyfin/software/jellyfin/pgs-to-text
BASE=http://localhost:8096
CONVERTER=/Users/dconnolly/dev/agentic-pgs-jellyfin/software/FFmpeg/main/ffmpeg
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
        curl -s -w "\n[%{http_code}]" -X "$method" -H 'Authorization: MediaBrowser Client="proof", Device="script", DeviceId="proof-script", Version="1.0"' -H 'Content-Type: application/json' -d "$body" "$BASE$path"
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

R=$(api POST /Startup/Configuration '{"UICulture":"en-US","MetadataCountryCode":"US","PreferredMetadataLanguage":"en"}'); echo "   startup/config: $R"
R=$(api GET /Startup/User); echo "   startup/user (seed): $R"
R=$(api POST /Startup/User '{"Name":"admin","Password":"proof-password"}'); echo "   startup/user (set): $R"
R=$(api POST /Startup/Complete ''); echo "   startup/complete: $R"
note "startup wizard completed"

TOKEN=$(curl -s -X POST -H 'Authorization: MediaBrowser Client="proof", Device="script", DeviceId="proof-script", Version="1.0"' -H 'Content-Type: application/json' -d '{"Username":"admin","Pw":"proof-password"}' "$BASE/Users/AuthenticateByName" | jq -r .AccessToken)
[ "$TOKEN" != "null" ] && [ -n "$TOKEN" ] && echo "   PASS: authenticated" && PASS=$((PASS+1)) || { echo "   FAIL: authentication"; exit 1; }

note "configuring the subtitle converter"
ENC=$(api GET /System/Configuration/encoding)
echo "$ENC" | jq --arg p "$CONVERTER" '.SubtitleConverterPath = $p' > /tmp/enc.json
R=$(api POST /System/Configuration/encoding "$(cat /tmp/enc.json)"); echo "   encoding post: [$R]"
ENC2=$(api GET /System/Configuration/encoding)
expect "converter path persisted" "$CONVERTER" "$ENC2"

note "creating a library over the PGS title"
api -X POST 2>/dev/null || true
curl -s -X POST -H "Authorization: MediaBrowser Client=\"proof\", Device=\"script\", DeviceId=\"proof-script\", Version=\"1.0\", Token=\"$TOKEN\"" \
    "$BASE/Library/VirtualFolders?name=ProofMovies&collectionType=movies&paths=$ROOT/media&refreshLibrary=true" >/dev/null
sleep 8

ITEM_ID=""
for _ in $(seq 1 15); do
    ITEM=$(api GET "/Items?IncludeItemTypes=Movie&Recursive=true&Fields=MediaSources")
    ITEM_ID=$(echo "$ITEM" | jq -r '.Items[] | select(.Name == "TestMovie") | .Id' | head -1)
    [ -n "$ITEM_ID" ] && break
    sleep 4
done
[ -n "$ITEM_ID" ] && { echo "   PASS: item discovered ($ITEM_ID)"; PASS=$((PASS+1)); } || { echo "   FAIL: item not found"; api GET "/Items" | head -c 400; exit 1; }

MS_ID=$(echo "$ITEM" | jq -r '.Items[0].MediaSources[0].Id')
PGS_INDEX=$(echo "$ITEM" | jq -r '[.Items[0].MediaSources[0].MediaStreams[] | select(.Type == "Subtitle")][0].Index')
note "media source $MS_ID, PGS stream index $PGS_INDEX"

note "proof 1: PlaybackInfo resolves the bitmap stream to the client's text acceptance"
PB=$(api POST "/Items/$ITEM_ID/PlaybackInfo" '{"DeviceProfile":{"SubtitleProfiles":[{"Format":"pgssub","Method":"Encode"},{"Format":"vtt","Method":"Hls"}],"DirectPlayProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"h264"},{"Container":"mkv","Type":"Video","VideoCodec":"h264"}],"TranscodingProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"h264","Protocol":"hls"}],"MaxStreamingBitrate":500000},"MaxStreamingBitrate":500000,"MediaSourceId":"'$MS_ID'","SubtitleStreamIndex":'$PGS_INDEX'}')
echo "$PB" | jq -r '.MediaSources[0].MediaStreams[] | select(.Type == "Subtitle") | "   stream \(.Index): delivery=\(.DeliveryMethod)"'
DELIVERY=$(echo "$PB" | jq -r '.MediaSources[0].MediaStreams[] | select(.Index == '$PGS_INDEX') | .DeliveryMethod // "unset"')
expect "selected PGS stream delivered as Hls (not Encode)" "Hls" "$DELIVERY"
TURL=$(echo "$PB" | jq -r '.MediaSources[0].TranscodingUrl // empty')
expect "transcoding url carries SubtitleMethod=Hls" "SubtitleMethod=Hls" "$TURL"

note "proof 2: the VTT endpoint serves OCR text for the bitmap stream"
VTT=$(api GET "/Videos/$ITEM_ID/$MS_ID/Subtitles/$PGS_INDEX/Stream.vtt")
expect "vtt begins with WEBVTT" "WEBVTT" "$VTT"
expect "vtt carries the OCR line" "uplink is stable" "$VTT"

note "proof 3: the HLS master playlist advertises the converted track as a rendition"
M3U8=$(api GET "$TURL")
expect "master playlist has a subtitle rendition" 'TYPE=SUBTITLES' "$M3U8"
REND_URI=$(printf '%s' "$M3U8" | grep 'TYPE=SUBTITLES' | head -1 | sed 's/.*URI="\([^"]*\)".*/\1/')
case "$REND_URI" in /*) ;; *) REND_URI="/$REND_URI" ;; esac
[ -n "$REND_URI" ] && [ "$REND_URI" != "$M3U8" ] && { echo "   PASS: rendition uri present ($REND_URI)"; PASS=$((PASS+1)); } || { echo "   FAIL: no rendition uri"; FAIL=$((FAIL+1)); }
if [ -n "$REND_URI" ] && [ "$REND_URI" != "$M3U8" ]; then
    # Resolve the rendition URI relative to the master playlist's directory (HTTP rules).
TDIR="${TURL%%\?*}"
TDIR="${TDIR%/*}"
REND_PATH=${REND_URI#/}
SUBM3U8=$(api GET "$TDIR/$REND_PATH")
    expect "subtitle sub-playlist serves vtt segments" ".vtt" "$SUBM3U8"
fi

note "negative control: with the converter cleared, negotiation returns burn-in"
echo "$ENC" | jq '.SubtitleConverterPath = ""' > /tmp/enc-off.json
api POST /System/Configuration/encoding "$(cat /tmp/enc-off.json)" >/dev/null
PB2=$(api POST "/Items/$ITEM_ID/PlaybackInfo" '{"DeviceProfile":{"SubtitleProfiles":[{"Format":"pgssub","Method":"Encode"},{"Format":"vtt","Method":"Hls"}],"DirectPlayProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"h264"},{"Container":"mkv","Type":"Video","VideoCodec":"h264"}],"TranscodingProfiles":[{"Container":"mp4","Type":"Video","VideoCodec":"h264","Protocol":"hls"}],"MaxStreamingBitrate":500000},"MaxStreamingBitrate":500000,"MediaSourceId":"'$MS_ID'","SubtitleStreamIndex":'$PGS_INDEX'}')
DELIVERY2=$(echo "$PB2" | jq -r '.MediaSources[0].MediaStreams[] | select(.Index == '$PGS_INDEX') | .DeliveryMethod // "unset"')
expect "without the converter the PGS stream resolves Encode (today's behavior)" "Encode" "$DELIVERY2"
R=$(api POST /System/Configuration/encoding "$(cat /tmp/enc.json)"); echo "   encoding post: [$R]"

echo
echo "PROOF-DONE pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
