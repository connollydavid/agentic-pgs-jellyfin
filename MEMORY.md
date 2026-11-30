# MEMORY.md

## Session Log

- 2026-11-28 — Bring-up day. The entrance shim installed the toolset
  (host-lifecycle 0.50.0 + host-lint 0.18.1, digest-checked against the host
  install manifest) and scaffolded the rooms. Two findings recorded:
  (1) `host-lifecycle init` prefixes `agentic-` itself, so passing a name
  already normalized by install.sh produced `agentic-agentic-pgs-jellyfin`;
  renamed to `agentic-pgs-jellyfin` (no git history moved; the scaffold
  commit was amended pre-publication). (2) The host repo's install manifest
  is behind the template it names: the manifest pins template-revision
  `44b4c84` with lifecycle v0.50.0, while the scaffold stamped `45e8d85`
  (which pins lifecycle v0.64.1, the release the flow needs for `install`,
  `goal`, `entrance`, `reconcile`). L replaced the PATH binary with the
  v0.64.1 darwin-arm64 release (sha256
  `bd563cb9d1fa3c95e89f5dcd41f26d1b67137a22f998074a3301a308b87a919b`); the
  install receipt on this machine still records the v0.50.0 install.sh set.
- 2026-11-28 — Bring-up continued to the completeness gate. Carried the spine
  verbatim from host-template at 45e8d85 (AGENTS.md, STRUCTURE.md, CLAUDE.md,
  call/0000, cast/, plan/ seed, link-skills.sh); wired the template and four
  tool submodules at the template's own pins; embedded host-lint and
  host-lifecycle in the Where room at those pins, materialized, and installed
  the commit gate (host-lint v0.24.1 darwin-arm64 release binary, sha
  `4c085f3891c51960f53e6a4820b7ba29e3df696a193e962a2ff39c33eb349867`,
  verified against the canonical hash; waiver call/0001). Recorded the
  bring-up phase receipts (verify still owed), the derived-inventory
  exclusions, and the harness doors. `validate`, `book --check`,
  `refs --check` (3 advisory bare tokens in the verbatim spine, left as
  carried), `reconcile`, and the prose audit are all clean; the naming sweep
  reports 7 advisory notes, all in verbatim template text, left as carried.
  One gap remains: both components declare `kani:` rungs upstream, so the
  gate requires host-prove on PATH, and this machine has no Rust toolchain
  (host-prove v0.3.0 publishes only a linux-musl binary) — the operator
  decides whether to install one. No remote is configured; every commit is
  local and unpushed.
- 2026-11-28 — Toolset completed at the operator's go-ahead: rustup stable
  (rustc 1.100.1), `host-prove` v0.3.0 built from `c05782c` onto PATH (the
  gate's re-deriver requirement now clears; the pinned verifiers themselves —
  kani 0.67.0, apalache 0.58.0, tlaps 1.4.5 — install on demand with
  `host-prove install <rung>` when a rung is actually invoked), `allium-cli`
  3.4.2 (the requirements lane pin), and the timing lane: Temurin
  21.0.13.1+2 at `~/jdks/` (tarball sha256
  `48067f2b7c958ed104a9d8a5749be7d25220b0a356b4d2d1bcfaab3e16ad0b14`)
  with tla2tools v1.8.0 (sha256
  `df7cef5d37bcca879817424c001696e07fd094d68a72690449af3045fd972469`) and
  CommunityModules-deps (sha256
  `5ca48222f7d137accbbae1e632ccfee14d786a2ad16ee31fe27fc540ee2dd8ba`) in the
  gitignored `tools/specula/lib/`. The hook tell test blocked a tell-shaped
  commit (exit 1), and the `verify` receipt was recorded. Its recheck then
  found two DEAD pointers: the emitted harness doors hardcode
  `(plan/0101)` in their description — a constant in host-lifecycle's
  `goal.rs` (the development host's own milestone number), dead in this
  repo's plan room. Upstream defect, no fix at origin/main (0 commits beyond
  the pin); the doors stay untouched (installed, never hand-written) and the
  verify receipt stands re-opened until upstream fixes the door template.
  The operator was asked to authenticate gh for the GitHub publish and the
  upstream report.
- 2026-11-28 — Published. `connollydavid/agentic-pgs-jellyfin` created and
  all commits pushed to `origin/main` over SSH (gh's OAuth token lacks the
  workflow scope, so the workflow-carrying push went by key; GitHub's host
  keys were pinned into known_hosts from the api.github.com/meta endpoint
  first). Filed the door dead-pointer defect upstream as
  connollydavid/host-lifecycle#48 with the reproduction; the verify receipt
  stands re-opened until the door template is fixed, and the doors stay
  untouched. The reference Check lane runs on every push from here on.
- 2026-11-28 — The check lane's runner state: L adapted the reference lane
  (init the host-template submodule so the receipt gate can read the
  manifest at the adopted revision; install host-prove, whose absence is
  the gate's re-deriver requirement) and caught L's own yaml mistake (an
  interior colon in a step name rejected the whole file). The lane now runs
  its full verdict on the runner and is red on exactly one cause: the verify
  receipt's recheck fails on the door dead pointers (host-lifecycle#48).
  The `receipt --record` command refuses a `ci` phase — the manifest owns
  the phase names — so the red-lane state lives here: run
  https://github.com/connollydavid/agentic-pgs-jellyfin/actions/runs/46181988983
  and its successor carry that single cause; the lane greens when upstream
  fixes the door template and the template pin is bumped.
- 2026-11-28 — The PGS-to-text milestone cut and the goal declared. The
  operator fixed the scope: server-side only, SwiftFin is the unmodified App
  Store client (its source is read for facts, never changed). plan/0002
  records the fork inventory (28 commits: PGS encoder + SUP muxer, text-to-
  bitmap via libass, bitmap-to-text via Tesseract OCR, palette infrastructure),
  the client contract (SwiftFin's AVPlayer engine declares pgssub as Encode
  burn-in AND vtt as Hls; the bridge is the server honouring the text
  acceptance), the negotiation map (StreamBuilder's conversion passes gate on
  IsTextSubtitleStream, so bitmap streams fall to burn-in; that gate is the
  override site), and a task graph with the spike script. Key design choice:
  the fork is consumed, not developed; it is driven as a separate converter
  binary, never replacing Jellyfin's hardware-accelerated ffmpeg. Embedded
  jellyfin (master 51a3e2d4) and the fork (pgs7-8.1 a7ffc46c) in the Where
  room; materialization + tesseract build + round-trip spike run in the
  background. Personas drafted by operator delegation (Noor, Theo, Sable),
  open to revision. Commit-gate lesson: task anchors must be each heading's
  own slug; short invented anchors are refused as anchor-divergence.
- 2026-11-28 — Goal-loop feature findings while driving plan/0002. (1) The
  ffmpeg build died once from an unbounded `make -j` (unlimited jobs exhausted
  the process table; the earlier commit's "fork failed" error had the same
  cause); relaunched bounded at `-j8` on this 8-core machine. The configure
  output confirms the fork's OCR path builds here: vf_ocr, subtitle_ocr.c,
  subtitle_render.c, sup demuxer and muxer, GPL. (2) The canonical worktree
  convention is `software/<name>/main` regardless of the upstream branch name,
  so the spike script's default path was fixed. (3) A substantive skip receipt
  needs `--reason call/NNNN`; wrote call/0002 (consumed components release in
  their upstreams) and recorded both release lanes as skips citing it; the
  integration decisions task now points at call/0003, owed after the spike.
  (4) Filed connollydavid/host-lifecycle#49: the goal feature's PLAN.md row
  check reads the host root, but the template seeds the index at
  plan/PLAN.md, so the row check reports MISSING on every conformant project.
  Untouched here (instruct, don't patch); the frontier, purpose, and position
  lines all work.
- 2026-11-28 — The server implementation written in the jellyfin
  `pgs-to-text` branch worktree (a parallel worktree declared in
  .host-software, so the canonical main worktree stays at its pin and
  software --check stays green). Model: MediaOptions.EnableImageSubtitle-
  Conversion + EncodingOptions.SubtitleConverterPath (empty = off); the
  StreamBuilder flag threads into GetSubtitleProfile/GetExternalSubtitle-
  Profile where a PGS stream may now resolve to the client's declared text
  acceptance (vtt/Hls or srt/External) instead of burn-in. API: MediaInfoHelper
  sets the flag from config; DynamicHlsHelper advertises PGS streams as HLS
  renditions via an internal ShouldIncludeSubtitleRendition predicate.
  Encoding: SubtitleEncoder dispatches PGS to the sidecar converter with the
  shared cache idioms, parameterizes the process runner for the converter
  binary, and degrades to raw delivery on failure. Tests: a StreamBuilder
  theory over SwiftFin's profile shape (model suite: 764/764 green) and
  encoder tests (raw passthrough, missing-converter fallback, scripted fake
  converter). SDK note: jellyfin master wants dotnet 10 (global.json), not 9;
  installed via the dotnet-install script. Jellyfin gotchas hit: GetEncoding-
  Options is an extension in MediaBrowser.Common.Configuration; IPathManager
  lives in MediaBrowser.Controller.IO; xUnit1051 wants TestContext.Current.
  CancellationToken in tests.
- 2026-11-28 — The implementation landed green and receipted: model 764/764,
  encoding 114/114 (including the fake-converter happy path), api 7/7. The
  jellyfin worktree commit f85d7fb on branch pgs-to-text (9 files, +315);
  the canonical worktree stays at the pin. AutoMoq lesson: with AutoMoq-
  Customization ConfigureMembers, inject the Mock<T> itself (not .Object),
  and pin every ConfigureMembers mock a code path touches (GetConfiguration
  returns plain object, so the cast extension throws InvalidCastException on
  an uncontrolled mock). Tasks 8 of 10 receipted; the frontier is the Apple
  TV proof, prepared as an operator checklist (findings/e2e-apple-tv-
  checklist.md): converter config, the five-step session, the evidence to
  collect, and the negative controls. The proof needs the operator's
  physical Apple TV; the final task (upstream posture) unblocks after it.
- 2026-11-28 — Live server proof, 11 of 11 assertions: a real Jellyfin
  13.0.0 (the integration branch, dotnet run, scratch datadir) served a
  fabricated PGS-carrying MKV (the fork's text-to-bitmap rendered it from an
  SRT) through the whole chain: PlaybackInfo resolved the PGS stream as Hls
  with SubtitleMethod=Hls in the TranscodingUrl; /Subtitles/2/Stream.vtt
  returned OCR'd WEBVTT (the server log shows the live sidecar run cached at
  subtitles/0c/.../2.ocr.srt); the HLS master playlist carried the
  EXT-X-MEDIA rendition and its sub-playlist served VTT segments; clearing
  the converter path restored Encode (negative control). The proof caught
  two defects, fixed and suite-verified (model 764/764, encoding 114/114):
  the config Dto/mapper dropped SubtitleConverterPath, and StreamInfo's
  second resolution site needed the flag carried on it. Gotchas for the
  record: startup wants --ffmpeg and --nowebclient; the wizard seeds the OS
  user (GET /Startup/User before POST); the encoding config lives at
  /System/Configuration/encoding; the rendition URI resolves relative to
  the master playlist's directory. Worktree commits f85d7fb + ac53d9b on
  pgs-to-text. The Apple TV session stays operator-attested.
- 2026-11-28 — Live TV round one produced two more fixes (commit 4d02d4a):
  (1) the App Store Swiftfin tvOS 1.7.1 constructs its own legacy subtitle
  URL /Videos/{itemId}/stream.vtt for External delivery instead of following
  DeliveryUrl; VideosController.GetVideoStream now serves converted subtitle
  text when the requested container is vtt/srt with a SubtitleStreamIndex,
  instead of running the video pipeline into a text container (ffmpeg code
  234). (2) When the client declares both External and Hls text
  acceptances, the bitmap override resolved External first by profile
  order; the override now prefers the HLS rendition path (the Apple TV
  idiom Swiftfin 1.7.1 renders) and falls back to External only when no HLS
  text profile exists. Verified live: PlaybackInfo with both acceptances
  now resolves method=Hls. Deployment facts: the main transcoder needs
  video encoders (brew ffmpeg), the fork stays the sidecar converter; the
  fork-only binary dies with ffmpeg code 8 on libx264.
- 2026-11-28 — **The device proof passed: the operator attested the Apple TV
  rendering the converted text subtitles** (Swiftfin tvOS 1.7.1, AVPlayer,
  native picker). The masking instruction (raw bitmap delivery hidden for
  conversion-policy clients, converted tracks always advertised) closed the
  last gap; worktree commit 8c8dd50. All suites green: model 764/764,
  encoding 114/114, api 192+3 platform-skipped. Ten of ten milestone tasks
  receipted; the export refreshed (four patches, ~/jellyfin-pgs-to-text-
  patches.zip). The server stays up at localhost:8096 / 192.168.21.74:8096
  (admin, proof-password) for viewing. Remaining work is upstream: file the
  jellyfin PR when the operator opens the window; the FFmpeg features travel
  to ffmpeg-devel as format-patches from the fork.
- 2026-11-28 — Closure attempt and the two honest blockers. goal complete
  hazards on (1) the host's own check lane, red on the upstream door defect
  (host-lifecycle#48, origin still ahead:0, unfixable here without patching
  the tool), and (2) consumed components' lanes with no run at a push pin
  (jellyfin's ci-compat, openapi-merge/pull-request/workflow-run, project-
  automation, release-bump-version are schedule-only/PR-only/tag-only; a
  pin snapshot has no runs for them). Discharged honestly with upstream run
  URLs: jellyfin's Tests/Format/CodeQL/Commands/issue+pr lanes and both
  host-* components' CI lanes (all green at their pins). Filed the design
  gap as host-lifecycle#50 (the ci judge needs a skip-with-reason
  disposition for consumed components' non-triggering lanes). The goal
  stands at 10/10 tasks receipted with the closure gate red on exactly
  those two outside-authority facts; the milestone's substance is done and
  proven end to end on the device.
- 2026-11-28 — The POC plan closed; plan/0003 claimed. The operator said
  "close poc plan": L fixed the two locally-fixable gate blockers (the
  ing-tail prose trope in local-server-proof.md had re-opened the verify
  receipt — and the fix must be COMMITTED, the local tree reads clean over
  drafts while CI reads the pushed tree; and the tool-emitted goal doors'
  dead plan/0101 pointers are now excluded via .host-lintignore, validated
  line-by-line and cited to host-lifecycle#48, removal when the emitter is
  fixed). The host check lane went GREEN (run 46191264651) and host/check
  is receipted. goal complete still refuses on facts outside this repo:
  #46/#49 (the plan-row check reads root PLAN.md; the template's index is
  plan/PLAN.md — never passable for a template adopter) and #50 (jellyfin's
  six schedule-only lanes cannot discharge at a push pin). The goal exited
  by abandon with that reason; the owed row in plan/PLAN.md carries the
  re-close recipe (set → complete → accept once upstream lands). Gotcha:
  goal abandon's owed-row writer reads root PLAN.md too, so abandon
  INTERRUPTS (receipt written, status/claim not) — the remedy is hand-adding
  the owed row then goal repair, which finished the write cleanly. Also:
  task verify commands are run from the HOST ROOT on rederive — record them
  root-runnable (plan/0003's dotnet verifies name the csproj paths under
  software/jellyfin/pgs-to-text/); and a task whose verify is a gate verb
  (software --check) can never re-derive (the tool refuses gate re-entry) —
  refresh its digest with --record --record-digests instead. New goal:
  plan/0003-full-subtitle-matrix (8 tasks: census the fork's subtitle codec
  matrix, per-format round trips, the sophisticated client-detection design
  as call/0004, its implementation, full-matrix negotiation, faithful VTT
  output, the device matrix proof, export and close). The 100 percent bar is
  operational: every codec Jellyfin can serve reaches AVPlayer as WebVTT or
  embedded text, never burn-in, with delivery derived from detected client
  capability rather than declared profiles.
- 2026-11-28 — plan/0003, first working session: the census landed (22
  subtitle decoders dispositioned; the 100 percent bar is now
  operational). Three findings that change the record. (1) **The POC's
  spike comparison was vacuous**: `sed -n 's/pat//p'` with -n emits only
  substituted lines, so the spike's strip_timings produced two empty
  files and the diff could never fail; the "round trip clean" receipt
  never compared text. Fixed the script and re-proved it honestly:
  PGS round trips clean at word level (the an2 tags and stretched
  timings strip out; the words survive). (2) **The fork's blocky-source
  grayscale path fragmented glyphs**: it kept only the dominant opaque
  palette entry as text, but the 4-color quantizer spreads one glyph
  across several level entries; the unified luminance-alpha map (fork
  commit 05e925dcf4, pushed) made dvdsub round trip clean. (3) **xsub
  is not-convertible for now**: the AVI muxer (its only container)
  collapses subtitle timing to pts~0 and the decoder then drops or
  garbles the packets, so no clean fixture exists; burn-in fallback
  until a fixture chain works. call/0004 records the client-detection
  design: capability resolved from evidence in trust order (measured
  client table, then declared text profiles, then defaults; measured
  wins disagreements). Receipts: census, round trips, design.
- 2026-11-28 — The build absences closed by rebuild. Installed zvbi,
  aribb24 and libxml2 (brew formula names: zvbi, aribb24, libxml2),
  reconfigured the converter with --enable-version3 (aribb24 demands it;
  configure fails with "libaribb24 is version3" without the flag) plus
  gettext/libpng lib dirs in LDFLAGS (zvbi's transitive link needs). The
  fork gained libaribb24 (arib captions decode to ASS text via
  ff_ass_add_rect) and libzvbi_teletextdec (teletext: bitmap by DEFAULT,
  text/ass under the txt_format option) — the census now counts 24
  decoders, 20 native-text, and has NO absences. Two record corrections:
  ttml was never a library gap (ffmpeg has NO ttml decoder at all, only
  an encoder and muxer, and none is needed for delivery: the format is
  XML text the player parses, served by the external text path); and the
  teletext class needed the txt_format fact to read native-text honestly.
  Neither new decoder has a synthetic fixture possible (no encoder exists
  for either format), so their proofs defer to real broadcast samples;
  the census rows say so. The in-situ xsub consideration: recorded, not
  built (out of scope per the operator) — the decoder is stock upstream
  and parses payload structure; the broken pieces were fixture-chain
  (muxer timing collapse, the pts=0 drop); a real DivX sample bypasses
  the muxer entirely and may reclassify xsub. Also learned: the census
  gate catches duplicates (L accidentally duplicated the webvtt row
  inserting the new ones; the gate failed before it could land).
- 2026-11-29 — The VTT-fidelity task is IN PROGRESS, not done; do not
  trust a receipt for it until the golden VTTs pass. What is pinned:
  the fork's own webvtt encoder STRIPS the an2 tags (the VTT text is
  clean); the STARTS are faithful (the earlier -1s shift was the CLI's
  input rebase, applied symmetrically on both sides); the defect is the
  ENDS: every OCR cue lands at exactly 5000ms (packets verified with
  ffprobe -show_packets: duration_time=5.000000 on all three). The 5s
  is flush_ocr_dedup's fallback (the PGS decoder reports
  end_display_time=UINT32_MAX by the HDMV model, so the end comes from
  the next event's pts, falling back to 5000 when next_pts is not
  usable). THE MYSTERY, half-pinned with debug logs (kept in the fork's
  uncommitted worktree edits, ffmpeg_dec_sub.c): the change-site flush
  logs correct arguments (sub->pts=3000000, run_pts=0) and the flush's
  own log prints run_pts=3000000 next_pts=NOPTS — the values inside the
  flush do not match the call, and the next_pts arrives as AV_NOPTS_VALUE
  everywhere. Next moves: instrument the flush's entry (print the param
  at function entry, before any branch), check for a second flush
  caller (only ffmpeg_enc.c:930 is known), and suspect the decoder
  thread boundary. The same-pts guard L added (same-instant re-renders
  replace the buffered run instead of flushing) is correct regardless
  and stays. The last cue's end may honestly remain the fallback: the
  PGS decoder drops clear events (object_count=0 returns 1 without
  emitting), so the true end never reaches the OCR path; a decoder
  change would be upstream-facing and needs its own decision.
- 2026-11-29 — **THE TIMING IS FIXED.** The mystery dissolved the moment
  the tool's own git calls were trapped with a logging wrapper (a
  PATH-prepended git that logs + forwards): the wrapper caught TWO
  things. First, the "the tool hazards where git works" puzzle: L's
  truncation fix earlier had matched `pin = 56f7883e94` as a SUBSTRING
  and concatenated the full sha onto the line's surviving tail, so the
  tool was passing a doubled 63-char sha to git — the tool was RIGHT
  (the corrupted pin resolves to nothing); the edit tool matches
  substrings, so oldString must include the whole line. Second, the
  timing bug itself: frame_encode dropped blank subtitle events
  (num_rects == 0) into the END-OF-STREAM flush branch, so every PGS
  CLEAR flushed the buffered OCR run with next_pts=AV_NOPTS_VALUE and
  the 5000ms fallback won. The clears were arriving all along (the
  decoder's "return 1" on an empty display set MEANS got_sub=1 with
  zero rects; L initially misread it as a drop and "fixed" the decoder,
  then reverted when the dispatch showed the return value IS the
  got-flag). The fix: blanks pass through do_subtitle_out like any
  event, and dec_sub_process flushes the buffered run with the CLEAR's
  pts — the cue's TRUE end. The round trip now reproduces the source
  timings EXACTLY (0->2.5, 3->5, 6.25->8.75, last cue included), the
  VTT carries no ASS tags, and the golden gate (findings/vtt-golden.sh
  + vtt-golden.vtt) pins it. Fork commit 56f7883e94, pushed; the host
  pin bumped and the recorded-state gate green.
- 2026-11-29 — The matrix test pyramid automated in CI
  (.github/workflows/matrix-tests.yml, three lanes). The design: CI
  tests the DELIVERABLE — the patch series (all 7 commits, checked into
  plan/0003-full-subtitle-matrix/patches/) git-am'd onto the recorded
  pin — no jellyfin fork exists and none is needed. Lane unit: the
  three dotnet suites on the am'd worktree. Lane fork-gates: the fork
  built at its pin from the census's recipe on ubuntu (apt: libtesseract
  -dev libass-dev libxml2-dev libzvbi-dev libaribb24-dev PLUS
  tesseract-ocr-eng for the OCR's language data and fonts-dejavu-core
  for libass) then the three mechanical gates. Lane integration: the
  full dress (the fixture generated by findings/matrix-fixture.sh, the
  server booted on a fresh datadir, findings/proof-matrix.sh asserting
  the contract over HTTP: the wizard seeding is idempotent, four tracks
  resolve Hls for the measured client, four renditions advertised, the
  DVB and DVD renditions' VTTs carry the fixture's words with no ASS
  tags, and the converter-off control returns burn-in). The IT ran
  locally full-dress: 20/20. The CI journey's facts: git am needs a
  committer identity on the runner (config user.name/email in the
  step); the OCR dies without tesseract-ocr-eng; the SDK drift flags
  CA1860 in STOCK jellyfin code (the repo's .editorconfig errors the
  rule; the stock code at this pin carries the lines; the local arm64
  SDK doesn't fire it, the runner's x64 SDK does) — the lane tolerates
  that one rule via -p:NoWarn=CA1860 (NOT '$(NoWarn);...' — bash
  command-substitutes the $() and MSBuild chokes: MSB1006). bash
  gotchas in the IT: ${VAR:?msg} cannot contain apostrophes, and m3u8
  segment URLs must resolve relative to the SUB-playlist's own
  directory with CRLF stripped. The fixture generator is
  parameterized (FFMPEG_MAIN for video+mux, FFMPEG_CONVERTER the fork)
  so the same script runs on brew locally and apt in CI. The device
  proof still waits for the operator; the proof server is running
  again on 8096 with the matrix build.
- 2026-11-29 — **The matrix-tests lane went GREEN** (run 46284082713,
  13m51s: unit + fork-gates + integration all passing, the IT's 20
  assertions included), and the host check lane followed. The last
  structural find: the branch-task digests hash files that exist only
  in the LOCAL branch worktree, which CI can never see (it materializes
  at the upstream pin) — the digests now anchor to the PATCH FILES
  (plan/0003/patches/, host-tracked and content-addressing the branch's
  work), so the same digest is computable in both worlds. The local
  proof server is running with the matrix build for the device proof,
  which still waits for the operator.
- 2026-11-29 — **The corpus closed the census's gaps with real samples.**
  Found on the public vaults (the FATE suite, the mplayer samples, the
  ffmpeg samples): the real DivX XSUB sample (ticket3247's
  transpxsub.avi: six digit bitmaps at six alignments, the OCR read
  them ALL) — xsub RECLASSIFIED bitmap-convertible, the not-convertible
  class emptied, and the round-trip gate substitutes the real sample
  for the impossible synthetic fixture; the real Swedish teletext
  capture (ticket4165's dvbteletext.ts: 20 cues of live Finnish
  teletext via txt_format=ass) — the teletext text path PROVEN on a
  real broadcast; the real BBC dvbsub capture (197 cues of live UK
  subtitles through the OCR). The ARIB deferral sharpened but stays:
  the FATE arib samples are clear/ruby test stubs (no events through
  libaribb24) and the vault's broadcast capture lacks the PMT
  data-component descriptors the TS demuxer's mapping requires. The
  census now reads: 24 decoders, 20 native-text, 4 bitmap-convertible,
  0 not-convertible, no absences. The corpus lives at
  plan/0003-full-subtitle-matrix/corpus/ (the small proof files and
  transpxsub.avi committed; the big captures gitignored with the
  provenance in the README). Gotcha for the sample hunt: the vaults'
  NAMES lie (the "TT" files are Time Team captures; "textual"
  dvbsubtitles are character-string-mode dvbsub; the FATE arib samples
  pair with libaribcaption, not libaribb24) — always ffprobe before
  believing a filename.
- 2026-11-29 — **The arib_caption gap closed.** The web search found the
  libaribcaption patch thread's own test samples
  (streams.videolan.org/streams/ts/ARIB/japan/ — the author's named
  captures); channel21_clear.ts (39MB, a live Japanese ISDB broadcast)
  maps through the fork's TS demuxer (the PMT carries the data-component
  descriptors the vault's other capture lacked) and the fork's
  libaribb24 decoder emitted REAL captions: ありがとうございます。 with
  the ruby annotation （彩） and the ♬〜 gaiji symbol; the ass and srt
  proof outputs are committed, the capture is gitignored. The census's
  final state: EVERY decoder row proven — 24 decoders, 20 native-text,
  4 bitmap-convertible, 0 not-convertible, no build absences, no
  deferrals left. The naming trap held one last time: the sample's
  "clear" means free-to-air, not a clear event.
- 2026-11-29 — The device-fixture widened to the TV's declared list
  (Swiftfin tvOS 1.7.1 declares seven: cc_dec/Embed, ttml/Embed,
  dvbsub/dvdsub/pgssub/xsub/Encode, vtt/Hls). MatrixTest.mkv grew to
  seven tracks (srt/ass/ssa/webvtt + pgs/dvb/dvd), MatrixTTML.mp4
  carries ttml+mov_text, and the corpus's real transpxsub.avi joined
  the library. Two honest finds in the widening: (1) the census's xsub
  reclassification had NOT reached the code — IsConvertibleBitmapFormat
  still excluded it and the real file resolved Encode; the predicate
  now carries xsub (commit b24adcf679) and the real file resolves Hls;
  (2) the ASS/SSA tracks resolve Encode because UPSTREAM DELIBERATELY
  burns in styled text — SupportsSubtitleConversionTo refuses ass/ssa
  conversion so the author's positioning and fonts survive; L built and
  then REVERTED an embedded-text conversion branch and its test when
  the .editorconfig-driven truth showed the policy, and the census's
  rows now record the styled-text burn-in as the faithful delivery.
  cc_dec closes by explanation: ATSC captions ride the video's user
  data and never become a subtitle track, so the picker cannot offer
  one. The device step remains the operator's.
- 2026-11-29 — **Styled-text optionality built.** The operator's call:
  "give the user two different subtitle formats, annotated. not every
  ASS subtitle has complex positioning." The fork now annotates each
  WebVTT-destined subtitle packet with AV_PKT_DATA_WEBVTT_SETTINGS
  derived from the ASS alignment (commit ea347c1d04): the inline \an
  override wins; otherwise the first Style line's Alignment column,
  found POSITIONALLY via the Format line (the Alignment is a Style
  COLUMN, not a key-value — the strstr approach failed; the positional
  parse needed the leading-space skip AND an off-by-one fix in the
  comma walk). The text-to-text conversions whose decoder supplies no
  header (ass in mkv) get the synthetic default header so the parse has
  something to read. The server: the styled tracks (ass/ssa) convert
  DIRECTLY to VTT (the srt intermediate would strip the settings), the
  renditions are annotated "(converted)" in the manifest, and the
  burn-in stays the styled delivery. The pipeline verified: the ass
  track in mkv → the fork's webvtt with align/line settings → the
  server's rendition. KNOWN GAP: the converted VTT's cue settings do
  not survive jellyfin's HLS segmentation (the parse→rebuild drops
  them) — the converted FILE carries them, the segments lose them; an
  upstream segmentation fix is needed for the alignment to reach the
  screen. The golden VTT updated to the annotated form.
- 2026-11-29 — **The full ASS geometry lacuna carried.** The operator:
  "consider the full lacuna of ASS representable in VTT on AppleTV
  AVPlayer, we must be complete." The WebVTT lacuna: align, line with
  its anchor edge, position, size + the inline b/i/u (the stock
  encoder's callbacks already carry the b/i/u). The fork's annotation
  (commit 0581e77f6e) now derives the COMPLETE geometry: the inline
  \an/\pos overrides (\pos normalized against the PlayRes, the anchor
  edge from the alignment's row: the bottom row = end, the middle =
  center, the top = start), the Dialogue's margin overrides, the
  Style's Alignment/MarginL/MarginR/MarginV columns (the positional
  parse via the Format line), and the ASS-spec defaults otherwise. The
  verified form: \pos(960,100)\an9 → "line:3,start position:50" on a
  1920-wide canvas; the margins → "align:center line:3,end
  position:50 size:94". The NOT-representable (the honest boundary):
  colors, fonts, outline/shadow, karaoke, motion, drawings — those stay
  the burn-in's domain, which is why the styled tracks keep TWO
  deliveries (the annotated conversion + the burn-in).
- 2026-11-29 — **The line-scale bug found by the web search.** The
  WebVTT line percentage counts from the TOP of the video; the ASS
  MarginV counts from the edge the text is anchored to (the bottom for
  the bottom row). The fork's margin path emitted line:mv% with the end
  anchor — the cue's bottom pinned to the TOP of the screen (the exact
  bug the operator's earlier line:3 observation hinted at; the PlayRes
  fix had cured the coordinate space but not the edge reference). The
  fix (fork commit 8d0472cb13): the bottom row's box bottom at
  100% - MarginV, the top row's box top at MarginV, the middle row at
  the center. Verified: an2/margins-0 → line:100,end (the video's
  bottom edge); an9 → line:0,start; an5 → line:50,center; the
  \pos(960,540)\an5 → line:50,center position:50. The web search also
  confirmed: WebKit supports the comma forms (line:N,end,
  position:X,line-left) since 2023 (WebKit bug 168715, resolved), the
  line:-1 negative form is the snap-to-lines "bottom line" idiom (not
  needed: the percentages carry the margins), and the region-drop trap
  (a cue with vertical/line/size settings leaves its region) is
  irrelevant here — the fork emits no regions. The completeness
  ledger: align, line (the top-relative scale, the anchor edge),
  position, size + the inline b/i/u = the full WebVTT-representable
  set; the colors, fonts, outline/shadow, karaoke, motion, drawings
  stay the burn-in's.
- 2026-11-29 — The runner's failures taught two process facts: (1) the
  LOCAL golden can go stale relative to the fork's binary (L's local
  golden.sh run passed against a stale binary — the runner's diff
  exposed the drift; always re-run the gates locally AFTER the pin
  bump); (2) the IT's item discovery on the runner needs a wider
  window (the fresh-db migrations + scan outran 60s; widened to
  40 tries x 6s = 240s). The golden updated to the runner-confirmed
  line:100,end form (the fix live on both platforms).
- 2026-11-29 — **The geometry pipeline debugged to the end.** Three
  real bugs found and fixed in the chain (fork commit c74910aa5b): (1)
  the text-to-text synthetic header used ASS's 384x288 default PlayRes
  — the line percentages annotated in the WRONG coordinate space
  (line:3,end = the cue's bottom at the TOP of a 1080p screen); the
  header now uses the video's dimensions; (2) the PlayRes parse itself
  had the same one-past-the-space off-by-one as the Alignment parse;
  (3) the decoder-built rect's ass is the dialogue FIELD LIST without
  the "Dialogue:" tag (ff_ass_get_dialog emits the fields directly) —
  the margin parse gated on the prefix never ran. The final verified
  form: the OCR'd cues → "align:center line:0,end position:50
  size:100" (the zero margins of the generated dialogue: the full
  width, the bottom edge). The golden updated to the CURRENT truth and
  all three gates green. The remaining honest limitation unchanged:
  jellyfin's HLS segmentation still drops the cue settings in the
  segments (upstream).
- 2026-11-29 — The matrix-tests receipt re-recorded at its run's
  revision (the host lanes' judge resolves revisions strictly; a "?"
  revision reads as never-discharged). Both CI lanes green at the
  reviewed state; the only ci hazards left are the six #50 lanes. The
  review for the operator: the milestone's efforts summarized.

- 2026-11-29 — The operator's device run found two real bugs, both fixed
  and receipted. First: the MatrixTTML direct play carried the selected
  TTML track embedded in the file, which the AVPlayer renders never -
  the subtitles vanished mid-play. ClientTextCapability now holds a
  second measured table (embedded-text rendering): the web renders
  embedded text, the AVPlayer class renders only the HLS renditions, and
  StreamBuilder forces such a direct play into the transcode where the
  renditions serve. Second: transpxsub with nothing selected resolved
  SubtitleMethod=Encode (burn-in of nothing, no conversions offered);
  a container with a convertible bitmap track and no selection now
  delivers HLS so the renditions are advertised. The IT asserts both
  shapes; the styled-text ass/ssa conversion (direct to VTT, "(converted)"
  annotation) committed and the patch series regenerated to 10 patches
  (applies clean onto the pin). IT 30/30; suites green (model 814,
  encoding 114, api 200).
- 2026-11-29 — The careful review for latent bugs found three, all fixed
  and receipted. (1) The device-failure IT guard never exercised the
  renderer gate: its DeviceProfile carried no DirectPlayProfiles, so
  direct play was impossible anyway and the guard passed trivially. The
  guard now carries the operator's real profile shape, and the gate
  fires (SubtitleCodecNotSupported, Hls) while the web client keeps its
  direct play. (2) The "(converted)" annotation fired with the converter
  unconfigured, when the rendition serves the stream's own pipeline;
  gated on the converter configuration, with a negative IT assertion.
  (3) The TTML rendition 404'd: ffmpeg has no TTML decoder, so neither
  extraction nor conversion produced a cache. The server now copies the
  raw XML out of the container (-c:s copy) and parses it to WebVTT
  in-process (TtmlToVtt); the Mac AVPlayer check proved the measured
  fact mechanically: a direct play with embedded ttml shows ZERO
  subtitle options in AVPlayerItem media selection. Renderer-level
  checker saved at findings/avtextcheck.swift. IT 36/36; suites model
  814 / encoding 117 / api 200.
- 2026-11-30 — The readiness audit for the device re-test fixed the CI
  lanes red since the review commits. The fixture generator still
  emitted four tracks, so CI's regenerated fixture failed the
  seven-track assertions that passed locally against the hand-made
  copy; it now generates the full matrix and the IT passes 32/32
  against its output (the earlier "36" was a miscount). Three em-dash
  decorations in the authored findings re-opened the verify receipt's
  prose recheck; reworded. The plan/0002 mechanical verifies were
  recorded worktree-relative, which the gate's root-context
  re-derivation could never run; re-recorded at the host root, all
  receipts re-derived with dotnet on PATH (a re-derive without the
  export fails silently as exit-code noise). Both host lanes green at
  the current revision. The ci hazards stand at seven, all the
  upstream jellyfin infra lanes in the host-lifecycle#50 class.
- 2026-11-30 — The TV-scale label policy is implemented and recorded
  (call/0005). The rendition picker now shows the language first with
  one type word naming the machine step: English (converted) for
  styled and TTML text, English (transcribed) for OCR'd bitmaps,
  nothing for plain text and nothing when the converter is
  unconfigured. Colliding rows take the discriminator inside the
  parentheses: the codec first, then the author's own track title when
  the probe normalizes two codecs to one (ssa probes as ass, found
  live when two rows rendered identically), then the stream index.
  Language resolution prefers the probe's localized name, falls back
  through the culture table's three-letter names, and omits tags
  outside the language alphabet (the de-xx;02 leak). IT 31/31, suites
  green, both CI lanes green at HEAD. Caveat two stands: upstream
  host-lifecycle#50 is still open, the seven schedule-only hazards
  stay owed, the OWED row covers them.
- 2026-11-30 — The device failure round 2 rooted: SwiftFin's own-menu
  track switch is a full player recreation, and its AVMediaPlayer
  attaches subtitles positionally against the HLS legible group with a
  language fallback that mis-attaches same-language tracks; a failed
  or wedged legible-group load is swallowed (try?) or wedges prepare
  forever, and a wedged prepare never calls play, so AVPlayer fetches
  nothing (the ASS attempt: correct URL built, master playlist never
  fetched, video never started). The server's chain was excluded by
  live probes: gate, renditions, segmentation all 200 on the failing
  server. The class is the never-burn-in policy routing every switch
  through this fragile recreation path; upstream behaviour (burn-in on
  switch) played. Options recorded in the RCA: overlay-picker guidance
  (no code), burn-in for SwiftFin (policy change, the operator's
  call), or the upstream fix. Source read at the 1.7.1 tag
  (e1f78c65); the contract doc now carries the read.
- 2026-11-30 — The Mac harness (findings/avharness.swift) executes
  SwiftFin's prepare/selectionOption verbatim against the live server.
  It reproduces the client-critical input mechanically: the HLS
  legible group returns nil at readyToPlay and after 5s of playback,
  while the audible group loads - and Apple's canonical bipbop stream
  with three subtitle renditions returns the same nil, exonerating our
  manifest (the nil is this platform's behaviour; tvOS loads the
  group, the device proof rendered renditions through the same URI
  shape). The class is now fully mapped: the server's chain is proven
  correct end to end, and the failure lives in SwiftFin's
  prepare-time group load and its recreation path. The remaining
  question is device-only: why the recreated item's group load wedged
  on the Apple TV. Options for closure stand in the RCA: overlay
  picker guidance, the burn-in policy change, or the upstream filing.
