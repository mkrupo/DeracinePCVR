# Verification and performance findings

[Play and update](playing.md) · [Build](windows-build.md) · [Replay](vr-replay.md) · [Maintenance priorities](roadmap.md)

## December 31, 2026 — v0.4.1 release checks

Local Windows RC2 at `dc5cb6f` passed the launcher and credits input tests. The ZIP and extracted executables matched their recorded hashes. The Linux input test also passed. A/B replaces the RC1 hold gesture. Physical verification below covers RC1 and the earlier integrated recital build. The release tree differs from RC2 only in documentation.

## December 31, 2026 — v0.4.1 candidate

Windows x64, unpublished RC1 at `1b2f401`, SHA-256 `bfc3e6810cd692ad51439d024e2f6454591f9e1c1aef9c980e8aa36bf0ee2a94`. Checked the archive, executable and setup helper against their recorded hashes. The launcher passed 665 checks. Inspected the main menu and six tabs at one Windows display scale. The C++ credits test passed on Windows and Linux, including a stick already held when playback starts, repeated seven-frame flicks, a one-second hold and a tracking gap.

US CUSA11919, RTX 4080, NVIDIA 621.47. Separate save copies, Quality, 100% requested output, 0.2 sharpening, 8× limit, 60 FPS cap, 1280 × 720 stereo mirror, original loading, logos skipped. Driver cache files, sparse reuse, earlier submission and mirror color off. Other caches uncontrolled. Desktop runs in order.

1. US 01.00, [recital probe](#december-31-2026--optional-recital-fix-spoilers), 4,050 inputs. With no saved preference the launcher created the expected archive and the game opened it. At frame 4,000 the extra performer was absent in both eyes and the seated figure remained.
2. US 01.01, unmodified US 01.00 pre-finale checkpoint, same Continue inputs. The game reached “Swivel left” by frame 3,650 without creating or opening the fix. This checks loading an existing save only.
3. US 01.00, two 900-input startup checks. Explicit opt-out created no file. An invalid existing file remained intact. Neither run loaded the fix.
4. US 01.00, recital probe, 3,500 Continue inputs followed by 8,850 recorded headset inputs with recentering at 4,112. The game opened `StaffRoll_NA.mp4` and logged activation of the credits guard. The movie was visible at frames 11,900 and 12,300. The replay ended at 12,350.

All five runs exited normally with verified starting backups and unchanged saves. Desktop replay uses recorded Move buttons, bypassing live stick mapping.

On Index, US 01.01 with the copied pre-finale save reached the credits. The player saw the duplicate as expected without the 01.00 fix. Quick turns preserved playback and a sustained right tilt skipped the movie. The player saw “All Chapters Complete” at the title screen before quitting. The 723-second session exited normally with both backups verified. Reload after restart remains unverified. Two stick clicks triggered GPU captures followed by 1,258 and 1,687 ms frame waits. The next revision moves skip to right A or B and requires `SHADPS4_XR_R3_DUMP=1` for the diagnostic shortcut. The new mapping still needs a headset check.

## December 31, 2026 — optional recital fix (spoilers)

Local Windows ZIP built from `1fa8370`, US CUSA11919 01.00. The packaged helper generated the [headset-tested overlay](#recital-comparison-spoilers) byte for byte. Windows and Linux x64 passed setup, reuse, corruption and reinstall checks. On Linux, changed map data, an invalid index, unknown metadata, a separate update and an extra PAK were rejected. Windows passed the launcher checks and 13 Python tests. The packaged Game tab saved the selection and the emulator opened the archive.

For a repeatable scene check, start from a disposable copy of the pre-finale checkpoint. The local probe selected stage `17_30` with the earlier inventory and flags. Use the same Continue inputs for 4,050 frames with original loading and logo skip. Compare both halves of the stereo mirror at frame 4,000. With the fix off an extra standing figure overlaps the center performers. With it on the extra figure is absent and the seated character remains. This checks the initial view only. For the full performance, use an unmodified pre-finale checkpoint.

RTX 4080, NVIDIA 621.47, Quality, requested 100% output, 0.2 sharpening, 8× cap, 60 FPS cap, 1280 × 720 mirror. Driver file cache, sparse reuse, earlier submission and mirror color off. Other caches uncontrolled. Run order was fix with logo skip, three 900-frame startup checks (logo skip alone, all three overlays, recital alone), then the matching 4,050-frame control with logo skip alone. All five exited normally with unchanged saves. On Valve Index the player confirmed one Yuliya and correct first movement on this integrated build. The 561-second session exited normally with both backups verified. This predates the new credits control.

## December 31, 2026 — published v0.4.0 replay checks

The [GitHub Windows ZIP](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.4.0) matched its published SHA-256 `70c1692426873708c727de6d1bf9be52db7183d33b5050b92ea20fbc28806428`. The local package and the public build use `db21d82` with the same dependency pins and CMake options. Their executables have different hashes. Both manifests matched their binaries. All files inside the two decoder source archives matched. Running the published helper twice reproduced the five enhanced loading files and the logo file.

US CUSA11919 01.00, Windows, RTX 4080, NVIDIA 621.47. Fresh desktop folders, separate game copy, automatic backups, Quality at 300%, requested output 100%, 8× cap, 60 FPS requested, sharpening 0.2 unless indicated. Sparse copy reuse, earlier GPU submission and mirror color were off. Driver cache files were disabled. OS and vendor cache state were uncontrolled. Captures used the 1280 × 720 stereo mirror. Runs in order:

1. A restored post-credits backup reached the “Swivel left” card after Continue with enhanced loading enabled. The automatic ZIP matched all four input files.
2. The 4,200-input classroom replay reached the birdcage and windows at 4130.
3. The 4,820-input fixed night replay showed the arches at 4530 and 4750. The 164 flip intervals ending at 4581–4744 measured 31.18 ms median and 33.12 ms p95. No interval exceeded 50 ms. This single capture run does not establish a performance change.
4. The [school comparison](#december-30-2026--finale-and-school-lighting) ran twice, at 0.2 sharpening and then zero, from the same modified test checkpoint. Both reached the corridor. The abrupt haze on the distant trim was visible before sharpening and remained in the mirror at zero. The same feature appears in the archived v0.3.1 view.
5. The unmodified pre-finale checkpoint reached June 1 midnight with the original transitions. The 4,820-input route ends before the interactive sequence leading to the recital. Repeating Continue with the post-credits copy and original transitions showed a gramophone, then the same instruction card. That card alone cannot identify the chapter.
6. Four menu trials (1,920 frames, then 2,440 frames each for the remaining three) adjusted controller aim and timing on copies of the restored post-credits save. The last trial opened Load game. At frames 1800–2420 the first slot showed “All Chapters Complete” and the other two showed “Empty”. No slot was selected for loading. New game and overwrite behavior remain untested.

All runs exited normally and preserved the copied saves. The separate Windows media test program built from the same revision decoded all three local credits files, each with 11,970 video and 18,704 audio frames. The subsequent private headset test below confirmed uninterrupted playback of the 399-second movie.

### Recital comparison (spoilers)

The player saw two copies of Yuliya on stage immediately on entering the room. One walked into the air and remained suspended. The upstairs doorway later in the sequence is a different moment. Compare the stage at entry and follow each figure through the first movement. The previous desktop replay ends before this scene. The US 01.00 finale event map has one scripted Yuliya. Its lighting map contains another skeletal mesh actor using the same model with a standalone animation. The private overlay added bHidden=true to the lighting map actor a07_0100_2. The other 1,432 exports remained byte-identical.

On December 31 the player repeated the finale from the same pre-finale checkpoint with that overlay on db21d82 and the headset settings below. The duplicate was gone and the player watched the entire credits sequence. The session exited normally after 821 seconds with both backups verified. This confirms the workaround on US 01.00 only. The overlay is absent from the published ZIP.

The published Windows build db21d82 reproduced the reported duplication on US 01.00, Index at 144 Hz, Quality 100% output, 60 FPS cap, original loading, mirror color and both performance experiments off. The desktop replay diverged before the recital. On the headset the credits panel appeared at frame 18643. A right turn sent Move Circle at 19687–19693. The playback stop warning followed frame 19801. RC1 also logged a right turn before stopping. An unintended skip is likely. Test with the right stick centered.

### School capture interpretation

At frames 5750, 6200 and 6310 each pair of raw L/R files was byte-identical and contained a 5760 × 3240 stereo image. Compare the two halves of one file. [The presenter](../src/src/video_core/renderer_vulkan/vk_presenter.cpp) reads the backing image before the eye pass and captures the composed output separately. The raw color channels do not represent perceived headset color.

For each eye, use the central 400 × 460 region of the 640 × 720 composed half and the corresponding 1800 × 2070 source region. Between the two v0.4.0 passes the mean absolute RGB differences ranged from 0.91 to 1.60 byte levels in the raw image and 4.05 to 4.69 in the mirror. The raw inputs already differed, so these numbers include scene variation. They cannot isolate the effect of sharpening. The downstairs floor, physical headset tint and original PSVR lighting remain unverified.

## December 31, 2026 — campaign completion

US CUSA11919 01.00, Index at 144 Hz, SteamVR, RTX 4080. The player completed
the story across development builds. On fbe2861 the player resumed at the
finale, saw the credits begin, heard the following voice and returned to the title
menu. Normal exit code 0 after 436 seconds. Both game and system data changed.
The post-session archive passed CRC verification and all four entries matched
the live home. This does not confirm a subsequent reload or all collectibles.

Quality, 100% output, 0.2 sharpening, 8× cap, 60 FPS requested, sparse reuse
and 512 draws enabled. Across 43 ten-second reports including transitions,
23,419 fresh, 37,311 repeated and 958 empty submissions, zero failed ends
and zero prediction gaps. This is not a matched performance comparison.

The recital figure appeared twice again. The player reported brighter
menus, a possible green tint in the dormitory and a brighter concert.
All 84 logged backing image samples were RGBA8 UNORM. The input flag
remained false. This does not establish the artistic intent or sampled
view encoding. Release defaults retain the previous headset response.
The RC1 path is available through the experimental mirror color option.

## December 31, 2026 — v0.4.0 RC1

Local Windows x64 candidate fbe2861, archive SHA-256
`3c34337b6f821598e42fceeb55d5e64f48416da63d81f45973d6395274b602ac`.
Windows passed 604 launcher checks, 11 Python tests and five linked movie
library checks. Eight Linux test programs passed. The previous internal
v0.3.2 candidate below used the same decoder. RC1 adds preset behavior and
a headset color correction. The public baseline at test time was v0.3.1.

The OpenXR pass now preserves the input encoding selected for the actual
eye views. This follows [Abomination2169's correction](https://github.com/Abomination2169/DeracinePCVR/commit/8fc5bf77b8dcce999e76954b54e813ba316691e6).
A log entry records mode changes. When the input is already encoded, this
change leaves the existing path alone. The fallback needs a headset check.
The separate native initialization fallback is excluded.

Quality requests 100% output, 0.2 sharpening and up to eight samples.
Balanced retains 75%, 0.35 and four. Previous manual choices take precedence.
The [four outdoor trials](archive/quality-timing.md#december-31--full-frame-intervals)
support keeping earlier submission optional. Review the whole frame as
well as the last queue interval.

## December 30, 2026 — finale and school lighting

On US 01.00, 107f7a6, Index at 144 Hz, Quality 300%, 100% output,
8× MSAA cap and sparse reuse, the launcher reported a normal exit after
6075 seconds. All four live files matched the automatic ZIP. Continue on
an unmodified copy reached the June 1 midnight sequence. Of 607 cadence
reports, 477 contained no empty submissions. Their median was 51.1 fresh
frames/s and 22 averaged below 35. Four prediction gaps and zero failed
frame ends across all reports. The log cannot locate the outdoor slowdown
or verify the earlier submission override.

The player reported abrupt fog boundaries in the daytime school. The map
defines blue indoor fog. For an isolated comparison, the lab changed the
stage and starting position fields on a disposable copy, retaining later
event flags. Normal replay inputs led from the infirmary past the clock to
the upstairs corridor. First cc768d9 (same emulator source as 107f7a6,
sparse on, 512 draws), then the published v0.3.1 executable ce41eb3
(both options off), with the same development launcher. RTX 4080, NVIDIA
621.47, Quality, 8× cap, 100% requested, stereo desktop, original depth
reuse, enhanced loading and skipped logos. Separate fresh folders, file
cache off, OS and vendor caches uncontrolled. Both preserved the copied
save. The same 6360-frame route showed similarly abrupt haze changes on
distant door trim in both builds. At frames 5750, 6200 and 6310 the mean
absolute RGB differences across each raw half ranged from 1.74 to 3.32
out of 255 after trimming 100 pixels horizontally and 150/180 vertically.
This does not resolve the reported downstairs floor or music hall ceiling
and is not a comparison with PS4 hardware. Harness on experiment/school-lighting.

**Output scale correction.** The desktop tests below record a requested
OpenXR size. Without a local XR frame the presenter renders to the desktop
mirror, 1280 × 720 in these school captures. They cannot establish the
headset cost of 75% versus 100%. The physical headset log confirms a
5760 × 3248 stereo swapchain during full-resolution gameplay.

## December 30, 2026 — local Windows candidate db5c0d4

Unpublished Windows x64 ZIP, SHA-256
`7810d94c9cb832f8b29ee7cebc53cb1914642dbc5f554f0a38a9867d6bab5c88`.
Verified the archive CRCs, build manifest, executable and helper digests,
and packaged templates against Git. The emulator source matches 107f7a6
and the launcher matches 0ebb8ef. Windows passed 598 launcher checks,
eight overlay tests and three replay tests. Seven C++ host test programs
passed on Linux. The packaged launcher still needs an Index session.

Two desktop repetitions of the [full Quality night setup](archive/quality-timing.md#full-quality-output-through-the-launcher)
with sparse reuse and 512 draws used the same route and copied checkpoint.
US 01.00, RTX 4080, driver 621.47, 100% output, 8× MSAA cap, no pipeline
file reuse. Compared each composed half at 4530 and 4750 with the first
0ebb8ef control using the [night comparison tool](vr-replay.md#comparing-held-night-views).
Three prior repeats differed by at most 0.94 gray levels against that control.
The first db5c0d4 run differed by up to 16.25 and showed a different arch
with 2699 draws in the last periodic sample. Excluded from timing comparisons.

The second matched visually, with maximum mean difference 0.896 and
2840 draws in the last sample. Frames 4581–4744 averaged 30.45 fps,
median 32.93 ms and p95 35.56 ms. No interval met the 60 fps budget.
Median handover-to-flip delay was 2.28 ms. This was slower than the
previous 32.17–32.57 fps runs with the same options. One matched run
cannot establish a regression. Both passes preserved the copied saves.
The comparison tool also passed synthetic checks for an isolated change
in the right eye, equal images, mismatched routes and invalid sizes.

## December 30, 2026 — Index chapter completion

US 01.00, 107f7a6, SteamVR OpenXR at 144 Hz, Quality at 100% output,
8x MSAA cap and sparse copy reuse. The player restarted after reversed
hands on the first launch, then completed the chapter and exited normally.
Neither log showed the live swap shortcut firing. The cause remains open.
The automatic ZIP passed CRC checks and all four restored files matched
the live save. Both game and system data had changed since the prior ZIP.

Across 12 and 31 ten-second reports, median fresh frames per second were
58.6 and 54.1 respectively. Zero failed frame ends and one prediction gap
in total. These mixed sessions include menus and loading. Build 107f7a6
does not identify the earlier GPU submission override in its summary,
so this playthrough cannot establish its effect.

The [desktop Continue check](vr-replay.md#checking-continue-after-a-chapter)
on dcab548 passed after restoring the automatic ZIP into a separate home.
Both eyes showed the transition at frame 2440 and the next chapter at
3400 and 4750. The player confirmed this was the chapter entrance.
The replay stood idle there. Movement, interaction and further progress
remain untested. With earlier submission enabled, both copied save hashes
stayed unchanged. All four live files still matched the ZIP after the run.

## December 30, 2026 — optional earlier GPU submission

[Results at 75% and 100% output](archive/quality-timing.md#earlier-gpu-submission).
The local Windows candidate 0ebb8ef exposes the existing 512-draw option
on supported US titles. Off by default. In the two full-output night pairs,
median handover-to-flip delay fell by 3.17 and 3.25 ms. No consistent FPS
gain. Headset and controller tests remain pending. The 598 Windows launcher
checks and eight overlay tests passed. Local ZIP SHA-256
`a445b8f4e3e9de62d713d3a61330f584c4c3115a091727056d9e8852398e14f3`.
The emulator source matches 107f7a6. No publication.

## December 30, 2026 — lock validation and pacing

[Quality timing report](archive/quality-timing.md) covers the four clean
Windows lock comparisons, early bounds checks, classroom timing and
independent CPU and GPU samples. Keep the original lock after mixed results.
[Writer contention measurements](archive/guest-writer-trials.md) include
the earlier instrumented builds. The optional refresh range summary on
0e9ad60 passed 573 Windows launcher checks including simulated 120 and
144 Hz reports. No physical headset test or display change.

## December 30, 2026 — follow-up on presets and headset play

[Paired comparisons and settings](archive/december-paired-trials.md) cover
the US 01.00 Windows runs on RTX 4080, NVIDIA 621.47. The local development
candidate 107f7a6 contains the maintenance work, default-off sparse bounds
reuse, optional cadence logging and the experimental Performance preset.
The launcher suite passed 569 Windows checks on d6c9551. Only test harness
and CI changes followed before 107f7a6. No publication.

The two lower presets saved 0.61–1.03 ms at the median with reuse in the
held night view. Neither reached 60 fps. All three reached about 60 fps in
the classroom with little change from reuse. Leave the option off by default.
Other upload candidates remain in local experiment branches. Seven C++ host
programs and eight overlay tests passed, plus two new trace tests. The
sanitizer runs cover isolated helpers with leak detection disabled.

On 107f7a6, 569 launcher checks and eight Python overlay tests passed on
Windows. The manifest guard rejected two requests before launch when a
launcher-only job skipped compilation. After building, the Quality night
verification run recorded 39,262,731 hits in the largest 44 million call
sample and zero mismatches. A second 4820-input run exercised the launcher
option, logged mode 1 and reached the arches in both eyes at 4530 and 4750.
Both runs preserved the copied checkpoint. The private local ZIP SHA-256 is
`e384a15fc4591e27aaa4d5aaf2ec007fddeb3c84aa5533dc9b7e03f34acd3e90`.
The [separate mapping lock experiment](archive/december-paired-trials.md#mapping-lock-trial)
saved 0.74–1.30 ms with reuse already active. It remains experimental.

### Earlier experimental headset session

The player ran 255e535 on US 01.00, SteamVR, 144 Hz reported, Quality
300%, 100% output, 8× MSAA limit, logo skip, enhanced loading, optional
shading and sparse reuse, batching off. Normal exit after 2342 seconds.
The 233 cadence reports had a median 540 fresh frames per approximately
ten seconds, zero failed frame ends and two prediction gaps. The launcher
verified the initial backup and observed unchanged save data on exit.
This provides one play observation without a matched control. Chapter
progression, save reload and headset validation on the new build remain open.

## December 30, 2026 — maintenance candidate and CPU experiments

Local only. Public v0.3.1 remains unchanged. Windows x64, US CUSA11919 01.00,
RTX 4080, NVIDIA 621.47. The independent clean build of ce41eb3 succeeded.
Maintenance candidate 47b45d7 passed 536 Windows launcher checks and eight Python
tests. The packaged ZIP SHA-256 is
`6ac4aae97884a4b4a29c841afcf3d781d4740413b7a220d180925d6b2c1a283d`.
The original launcher suite passed on the same worker. The experimental Windows
build 255e535 passed 550 launcher checks and eight Python tests. Both packages
passed archive, build digest and tracked launcher verification. Replays ran from
the corresponding build checkouts. No headset session or chapter progression
test of either new package was performed.

### Quality night workload

Original loading, logo skip, 75% output, 8x MSAA limit, 60 FPS requested, stereo
mirror, 1 GiB reserve and mapped range reuse. Fresh run folders, driver file
cache and pipeline cache disabled, vendor and OS caches uncontrolled. Same copied
checkpoint and 4,820 inputs. Median and nearest-rank p95 flip interval in ms for
164 intervals ending at 4581–4744. All completed night jobs checked the copied
MGS files. The first maintenance capture overlapped other GPU activity and was
used only for visual checks. Timings started after that activity stopped.

| Build and trial in run order | Median | p95 |
| --- | ---: | ---: |
| 47b45d7 maintenance | 32.41 | 35.80 |
| 0c6bfe8 sparse off | 32.04 | 35.75 |
| sparse on | 31.54 | 34.37 |
| sparse on | 31.85 | 34.37 |
| sparse off | 33.13 | 35.40 |
| 255e535 control | 32.56 | 34.11 |
| batch only | 32.64 | 35.70 |
| packed shading only | 32.68 | 36.41 |
| control | 32.65 | 34.13 |

A fixed input pose does not guarantee a fixed world view. Samples through 4490
include movement. Later device states are held constant. The same build with
all candidates off can show either framing of the arches. Separate captures
at 4530 and 4750 show two stable framings across runs. Final periodic draw
counts near 2,700 and 2,840 are useful indicators, not exact frame-window
measurements. The first sparse pair falls in different groups. Do not infer a
percentage gain from the table. The precise origin of the difference remains
unknown. Validate new changes with within-run switches and captures.

### Observations and decisions

- [BB-VR sparse copy reference](https://github.com/bldbrne-vr/bldbrne-vr/blob/7bf4faa9c871/source/src/core/memory.cpp).
  SHADPS4_SPARSE_COPY_CACHE=1 reuses positive bounds while holding the existing
  shared lock. The verify mode used original reads. The last periodic sample
  showed 38,183,521 hits in 42 million checks, zero mismatches. The Linux cache
  helper passed ASan and UBSan with leak detection disabled. This checks bounds
  and generation invalidation, not full emulator execution.
- [BB-VR grouped read reference](https://github.com/bldbrne-vr/bldbrne-vr/blob/7bf4faa9c871/source/src/video_core/renderer_vulkan/vk_rasterizer.cpp#L3047).
  SHADPS4_BATCH_UNIFORMS=1 reserves at most 64 KiB before locking for up to
  eight adjacent uniform reads. No clear win. Keep experimental.
- The diagnostic run saw 3,086,109 repeated small index ranges in 3,286,901
  eligible binds through 3.6 million binds. Repeated addresses do not establish
  identical bytes. Check write frequency, barriers and live tracking before
  promoting any ranges. Duplicate upload reuse and shadow streaming remain open.
- The inherited single-eye scene predicate missed the observed 5760 x 3240
  packed passes. The Quality option on 255e535 used a two-centre map with
  supported 2x2 rates over 49% of the map. No gain demonstrated. Check visual
  quality and UI in the headset before considering broader use. The inherited
  spatial FSR pass uses a different title's shader. No validated motion-vector
  and per-eye history path for temporal reconstruction was identified.
- The separate Balanced baseline on 255e535 completed 5,776 inputs at 1920 x
  2160 per eye with unchanged copied game and system data. This checks another
  route, not a second optimization comparison. The Performance preset and
  optional OpenXR cadence report still need physical testing. No timing
  governor or game clock change was applied to the renderer.

### Paired cache retest

Local diagnostic build 2ef89a1 switched sparse bounds reuse inside the stationary
night window. Both runs started with the optimization off. Captures at 4530 and
4750 bracketed the window and showed the same framing within each run. Logs
confirmed switches at flips 4580, 4621, 4662, 4703 and reset at 4744. Drop the
first five intervals of each 41-frame block for concurrent work already in flight.
Each state retains 72 intervals per run. Capture-enabled results belong to this
paired test only. Both runs completed with unchanged copied saves.

| Block order | Median off → on (ms) | p95 off → on (ms) | Handover median off → on (ms) |
| --- | ---: | ---: | ---: |
| Off, on, on, off | 31.93 → 30.84 | 34.10 → 32.51 | 31.69 → 30.78 |
| On, off, off, on | 32.49 → 31.96 | 35.81 → 34.94 | 32.27 → 31.53 |

These short comparisons support a modest improvement in this scene. The
optimization stays opt-in pending another workload and longer headset tests.
The switch markers confirm scheduling. Asynchronous queues, time-dependent
animation and changes within the window are still possible. Future comparisons
should include per-block draw counts and view transforms. Never use a matching
input file alone as evidence of equal work.

## Renderer checks after v0.3.1

On December 29, 2026 the published Windows ZIP and a local Release build of `ce41eb3` ran the [fixed night exterior](archive/through-v021.md#fixed-view-night-exterior) on US 01.00, RTX 4080, NVIDIA 621.47. Each run used a fresh extraction, the same copied checkpoint and 4,820 desktop inputs. Quality used the preset MSAA cap of eight, 75% output scale, stereo mirror, logo skip, original loading screens, mapped range cache and depth reuse. GPU buffer copying and the emulator pipeline cache were off. The Vulkan driver cache file started empty. OS and vendor caches were uncontrolled.

The local builds isolate the two renderer files from [Stefan’s buffer changes](https://github.com/stefan0704/DeracinePCVR/commit/b171b6ea993612b79a89678d7bcc6408a1ef933d). Each cell gives median / nearest-rank p95 flip time in ms for 164 intervals ending at frames 4581–4744. The published baseline measured 32.65 / 35.58. Local runs went down the table, then back up.

| Local build | Forward | Reverse |
| --- | ---: | ---: |
| Unchanged control | 32.50 / 35.63 | 32.80 / 35.11 |
| Vertex and index barrier checks (`1c73e5a`) | 32.15 / 35.08 | 33.09 / 36.08 |
| Restrict the initial lookup shortcut to unformatted uniform buffers (`d056563`) | 32.88 / 36.42 | 33.55 / 36.30 |

The first local control had one 64.56 ms interval. No other timed run exceeded 50 ms in the window. Both eyes showed the same exterior at frames 4530 and 4750. All runs preserved the copied game save. The barrier result reversed across passes and the lookup restriction was slower in both. Keep the release defaults. The desktop comparison cannot establish headset behavior, long-session stability or a fix for a different scene.

**Diagnostic only.** The first image counter was in `vk_runtime.cpp`, which is absent from this build’s Ninja graph. Discard its result. Local build `fdbc92c` counted the five image-barrier submission sites in `texture_cache/image.cpp`. Through flip 4820, 487,703 barriers in 482,809 nonempty batches included 151 multi-barrier batches and zero repeated image/subresource-range pairs within a batch. All 32,967 batches between flips 4580 and 4744 contained one barrier each. This gives no measured target for [shadPS4 #5652](https://github.com/shadps4-emu/shadPS4/pull/5652) here. Other Vulkan paths and dependencies across submissions were outside the count.

Between those same flips the probe counted 4,564,366 bindings that would lose the initial shortcut and 816,972 vertex plus 459,084 index requests that would gain a barrier check. A check need not emit a barrier. These counters sample concurrent work at flip boundaries. Exclude both diagnostic runs from timing comparisons. All three trial changes remain confined to the local experiment checkout.

## v0.3.1 launcher integration

`4fecaf9` adds in-menu preparation for the selected game. `b12a4c5` adds a confirmation dialog, a link to the [setup guide](playing.md#enhanced-loading-screens) and a visible restoration instruction. The emulator and five generated files are unchanged from v0.3.0. The installed files persist independently of the preference saved by **Play**.

In `bf3f636`, the packaged `msaa=preset` setting resolves to an eight-sample limit at Quality and four otherwise. Explicit limits take precedence. This is a ceiling in `vk_instance.cpp`. Actual sampling depends on the game and device. In `openxr_host.cpp`, zero selects the original stereo projection. Positive distances use a head-relative quad.

In `9a71845`, the native setup helper uses the [pinned open-source decoder](../tools/ooz/README.md). On December 29, 2026 both Windows x64 and Linux x86-64 builds generated byte-identical copies of the five L overlays and the optional logo overlay from US 01.00 and merged US 01.01. The comparison used the earlier Python implementation with a local decoder as the reference. The generator detected modified output and preserved it. The bundled source archive rebuilt offline on Windows. The Linux result covers setup only.

The Windows launcher passed 487 checks and the Python reference generator passed eight tests. A separate Windows test exercised the Options button, declined setup, confirmed setup, generated all five files from US 01.00, disabled them, saved and re-enabled them after reopening. Confirmation was scripted. The rendered Game tab and confirmation dialog were inspected at one Windows display scale.

## v0.3.0 loading screens

The launcher in `6a5d56d` selects the L configuration after local setup. `ee0a658` exposes the files to the game. With the game closed, generate the files using [the included tool](windows-build.md#loading-screen-setup). Repeating setup accepts identical files. Launch with and without **Enhanced loading screens** and check for `Déraciné loading overlay enabled` at Core info level. Keep the logo option and panel distance fixed.

| Local PAK suffix | Change from stock |
| --- | --- |
| 994 | Double the front widget’s typography and layout dimensions, including omitted arrow extents. Move the closing keys 1.5 s earlier while preserving their spacing. |
| 995 and 998 | Render the front panel at 3840 × 2400 and halve its world scale. Reduce the separate level delay from 2 s to 0.5 s. |
| 996 and 997 | Scale the gold and blue particle dimensions by 2.2×. Leave shared flare textures alone. |
| 999 | Independent optional opening-logo skip, unchanged. |

All five loading files must match the pinned digests. Both US source copies produced byte-for-byte matches to L on December 29, 2026. The v0.3.0 generator required a local Oodle DLL. The v0.3.1 helper replaces that dependency. The Python reference tools and trial flags remain in the source checkout. Trial flags create a sibling `-mods` folder outside launcher control. Use disposable copies only.

**Headset evidence.** The player approved L on US 01.00 Quality with the v0.2.1 executable and local trial files. The retained session covers the gold transition. The blue comparison is desktop evidence. The [matched layout checks](archive/through-v021.md#original-and-restored-arrow-layout) found the same 32-pixel arrow height in sampled frames for both directions. The original clock mesh, materials, animation rate and audio remain in use. The release restores emulator-default edge smoothing across the session. The old ZIP forced it off.

**Timing limit.** The [library experiment](archive/through-v021.md#does-the-date-animation-hold-up-continue) shortened the date hold with the level delay already at 0.5 s. Stereo resumed 1.159 s earlier in one pair. Both samples were still dark at frame 2850. Do not add the two authored reductions together as a measured speedup. Time to first input remains unmeasured.

### Integrated desktop checks

December 29, 2026 · Local Windows build `6a5d56d`, ZIP SHA-256 `9e9f1b27d4f837049d9c867ad680ac4f9591de7b96e88fa38598f41f8722cab0`. The published ZIP is a separate CI build. RTX 4080, NVIDIA 621.47, Quality 300%, 100% output, 8× MSAA limit, 0.35 sharpening, default smoothing, 60 FPS cap, 9 m preference and logo skip. Fresh extractions without saved driver caches. OS and vendor caches uncontrolled.

Replay the [3,700-input Continue sequence](vr-replay.md#reference-scenes) with copied checkpoints. Run order was 01.00 past, 01.00 future, merged 01.01 past, then 01.00 past with the option off and again with one invalid file. All five completed with unchanged copied game saves. The first three logged activation. The last two used stock screens while keeping logo skip. Check frame 760, enhanced 2260/2350 or stock 2440/2530, and the indoor room or snowy exterior at 3400. These are scene checks with image readbacks, unsuitable for timing comparisons.

The final setup hint in `fbf1ab1` passed the Windows launcher suite (447 checks). Eight Python tests cover generation, failure and preservation of existing files. The player tested the L configuration before integration. No headset run of the final ZIP is recorded here.

**Published package.** [Windows v0.3.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.3.0), `57825ef`, ZIP SHA-256 `e869e6491e719172331e20b76d27acbde80c1565b4a542b7087fa0ac7d5f9f1f`. A separate extraction repeated the US 01.00 past run above with identical settings, captures and starting checkpoint, a fresh driver cache and uncontrolled OS and vendor caches. All 3,700 inputs completed, both overlays activated and the copied game save remained unchanged.

## Compatibility

| Game | Evidence and limits |
| --- | --- |
| US CUSA11919 01.00 | Desktop comparisons and Index play. Progression and relaunch on the [v0.2.1 candidate](archive/through-v021.md#v021-release-candidate). |
| US CUSA11919 01.01 | Complete merged copy. [Earlier desktop, save creation and short headset tests](archive/through-v021.md#compatibility). A newly earned chapter save followed by quit and reload remains open. |
| EU CUSA11747 | Untested. US-specific options stay gated. |

## Where to resume

| Question | Evidence |
| --- | --- |
| Why are heavy scenes still slow? | [Quality night profile](archive/through-v021.md#quality-night-exterior-after-v020), [buffer scopes](archive/through-v021.md#resource-buffer-measurements), [fixed view](archive/through-v021.md#fixed-view-night-exterior). Avoid adding nested timers. |
| What shipped before v0.3.0? | [v0.2.0 renderer and cache checks](archive/through-v021.md#performance-experiments), [v0.2.1 mapped range reuse](archive/through-v021.md#mapped-range-cache-trial). The latter saved roughly 1.2–1.7 ms at the median in the stationary night exterior on one RTX 4080. |
| Which loading trials failed or overlapped? | [Panel and streaming trials](archive/through-v021.md#loading-screen-experiments), [date fade correction](archive/through-v021.md#combined-hold-and-typography-trials), [arrow layout](archive/through-v021.md#original-and-restored-arrow-layout). |
| Which renderer patches warrant another look? | [Dated upstream review](shadps4-backport-review.md) and [earlier investigations](archive/through-v021.md#earlier-investigations-and-credits). |

### Finale movie audio (6750075, local candidate)

The Index run on 107f7a6 reached the recital and switched to a 2D panel.
FFmpeg reported an invalid output channel layout and the AvAudioDecoder thread
then faulted with 0xc0000005. The old code called swr_init without checking
setup and also dereferenced failed frame conversions. All three staff roll
movies in the tested US 01.00 installation have 48 kHz stereo AAC (FLTP).
The candidate directly packs stereo FLTP into PCM16 and checks errors on
the remaining resampler path. The original layout rejection remains unexplained.

The Windows build succeeded. A host comparison of 2,097,160 synthetic samples
matched FFmpeg byte for byte. Run the boundary test from the repository root
with `c++ -std=c++20 -Isrc/src tools/tests/stereo_pcm_test.cpp -o /tmp/stereo-test && /tmp/stereo-test`.
Headset validation remains open. Check recital choreography separately, listen
for stereo audio through the roughly 6m39s credits, and check the return to
the menu and subsequent save state.

## December 31, 2026 — preliminary movie ABI test

6750075 crashed again after the recital. The resampler returned -22, so
the stereo path had not run. The old Windows dependency combined FFmpeg
7 headers with 8.1.2 libraries. On x64 the old AVFrame header reported
440 bytes, channel layout at 408 and sample rate at 192. The matching
header reports 424 bytes, layout at 384 and sample rate at 180. The
allocator in the linked Windows library requests 424 bytes. The old
layout can therefore read unrelated fields and write beyond the frame.

Local v0.3.2-rc1, source 9d60725, ZIP SHA-256
`0989fc8a3640e2fdf9ff38242c801518bf55988b90cb2c6eed1df9d6e25800c6`.
The Windows build passed 598 launcher checks, 11 Python tests and five
FFmpeg version comparisons. The [offline check](windows-build.md#windows-movie-decoder-check)
decoded each of the three movies from the US 01.00 installation through
EOF. Each yielded 18,704 AAC and 11,970 H.264 frames. Stereo output matched
FFmpeg byte for byte and NV12 conversion succeeded. This does not exercise
the guest player, headset, or completion save. Both prior attempts left
the same four home files. The repeated floating figure was visible before
movie playback and is tracked separately.

### Upstream context

The [startup experiment](https://github.com/Abomination2169/DeracinePCVR/blob/diagnostic/cxa-startup/DIAGNOSTIC-CXA.md)
adds three static initialization guards and a shutdown callback registration
for native fallback. It does not change movie playback. No import from
that branch is needed for this failure.

The [original discussion](https://www.reddit.com/r/PCVR/comments/1xohjml/)
suggested testing field of view, resolution, level of detail, streaming
and per-eye draw order. The [original handoff](../HANDOFF_V0.21.0.md)
attributes the face, flower and grape defects to unsynchronized morph
target writes and invalid shader arithmetic. This branch descends from
the November 9 fixes. Keep those protections in place. The hallway haze
and ceiling still need their own evidence.

### RC1 school comparison

Using the same copied US 01.00 school checkpoint and 6360-frame route as
the December 30 comparison, both fbe2861 runs at Quality completed normally.
RTX 4080, 621.47, 300% render, 100% requested output, 0.2 sharpening,
8× cap, sparse reuse, 512 draws, fresh desktop folders. Disabling shader
depth aliasing and allocation reuse together left the sharp haze edge
visible. Comparing the center 400 × 460 region of each composed 640 × 720
eye at frames 5750, 6200 and 6310 yielded mean absolute RGB differences
of 1.07–2.03 on a 0–255 scale. Keep depth reuse enabled on Quality.
No claim about the actual downstairs scene or headset output follows.

The intervening 200% run missed Continue. Its final samples showed 291
draws and 19 dispatches. Both eyes still showed the title menu. Exclude
this run. The replay now rejects that low-activity signature on the
6360-frame route. Always inspect the views before accepting a comparison.
