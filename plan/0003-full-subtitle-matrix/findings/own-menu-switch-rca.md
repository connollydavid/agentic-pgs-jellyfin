# The own-menu switch failure: round-2 RCA

The Apple TV operator run of 2026-11-30 and its root cause, traced to
the client's own source. Companion to the client contract's 1.7.1
read.

## What the device showed

SwiftFin's own subtitle menu, used mid-playback or before playback:

- MatrixTTML, TTML track selected (09:44): the renderer gate fired on
  the server (transcode + renditions). No rendition fetch ever reached
  the server. No playback-start report.
- transpxsub, xsub track selected (11:56): three re-negotiations, then
  the recreated player fetched the master playlist and video segments
  at 11:57:54 (the video played server-side), and the xsub rendition
  was never fetched. No text.
- MatrixTest, ASS track selected (14:09): correct Transcode+Hls URL
  built, then eight minutes of nothing - the master URL was never
  fetched. The video never played at all.
- MatrixTest, WebVTT track (16:33): a fresh play (no menu switch),
  played the full 61 seconds.

## The server's part, excluded

Every negotiation was correct on every attempt, and the very same
renditions serve HTTP 200 with correct cues from the failing server
itself (probed live during the RCA). The fork's converter, the gate,
the advertisement, the segmentation: all verified. The failure is
entirely in the client's recreation path.

## The root cause

The client contract's 1.7.1 read names the three links. The device
sessions show exactly the two failure shapes those links produce:

- The ASS attempt (no master fetch at all) is link 2's wedge: `prepare`
  awaits the legible-group load; when it never completes, `isReady`
  never happens, `play()` is never called, and AVPlayer fetches
  nothing - the item sits in `.preparing` until the user backs out.
- The transpxsub attempt (video plays, rendition never fetched) is
  link 1's silent loss: the index map skipped the subtitle streams, so
  no option was selected and AVPlayer fetched no rendition.

Both links sit behind SwiftFin's own menu, whose selection is a full
player recreation. The AVPlayer overlay picker avoids the recreation
entirely (it is AVFoundation's own selection inside the live player).

## The class, and what addresses it

The class is: **SwiftFin's own-menu track switching cannot reliably
attach an HLS rendition**, and the never-burn-in policy routes every
selected track through exactly that path. Upstream behaviour (burn-in
on switch) played, because a burned track needs no rendition
attachment. The policy's gain (never burn-in) and the client's cost
(the recreation path) meet here.

The server cannot distinguish a menu switch from a fresh play - the
requests are identical - so no server change can target the switch
alone. What the class needs is one of:

1. **Keep the policy; route the viewer to the overlay picker.** The
   fresh-play path and the overlay picker both work (the device proof
   of plan/0002 exercised them). The own menu stays broken upstream;
   the procedure and the operator's guidance say which surface to use.
   No code change.
2. **Deliver burn-in for SwiftFin on transcode** (the pre-policy
   behaviour): the switch plays, the viewer gets the author's styling,
   and the never-burn-in policy is given up for this client class. A
   policy decision, the operator's to make.
3. **Upstream fix in SwiftFin** (links 1-2 are client bugs with clear
   repro descriptions): the posture note gains the upstream
   contribution. Out of this project's hands; the record is the
   groundwork.

The discriminating on-device test, to know which link bit on each
attempt: select the track from the own menu, then note whether (i)
nothing plays at all (link 2's wedge), (ii) video plays with the
WRONG text attached (link 1's language fallback), or (iii) video plays
with no text (link 1's silent skip). Then open the AVPlayer overlay
picker for the same track and note whether the rendition attaches and
renders there.

## The harness round (2026-11-30, this Mac)

`findings/avharness.swift` executes the client's exact sequence
against the live server: AVPlayerItem on the master URL, play,
readyToPlay, then SwiftFin's `prepare` verbatim
(`loadMediaSelectionGroup(.audible/.legible)`) and its
`selectionOption` matching verbatim, with the device's stream indexes
and languages.

Results:

- **Our manifest, ASS-selected**: the item reaches readyToPlay in 1s
  and plays; `loadMediaSelectionGroup(.legible)` returns **nil** at
  readyToPlay and still nil after 5 seconds of playback, while the
  audible group loads (1 option). Every stream maps to NONE - the
  exact input that makes SwiftFin declare every Hls track "rebuild
  required" and route its own-menu switches through the recreation.
- **Apple's canonical bipbop 16x9 stream** (three subtitle renditions,
  DEFAULT=YES): **the same nil legible group**, audible group loads.
  The manifest is exonerated: in the client's eyes our playlist is
  indistinguishable from Apple's own; the nil group is this
  platform's behaviour, and on tvOS the group does load (the plan/0002
  device proof rendered renditions through the same URI shape).

What the harness pins down mechanically: SwiftFin's prepare-time
legible-group load is the single point of failure for the whole
subtitle attach path, and the recreation's `player.pause()` plus
no `play()` until prepare completes means a wedged prepare fetches
nothing at all - the ASS attempt's exact signature (correct URL built,
master playlist never requested, video never started). What remains
device-only: why the recreated item's group load wedged or served nil
on the Apple TV, which the on-device test above answers.

