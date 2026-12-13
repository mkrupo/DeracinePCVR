# Déraciné PCVR progress

Measurements and development history, starting from Déraciné PCVR v0.21.0-beta at `f6e2352`. Unless stated otherwise, tests use CUSA11919 01.00 on one Windows PC. The headset runs use a Valve Index at 120 Hz through SteamVR OpenXR. Individual sections describe the builds and settings at the time. See the [roadmap](roadmap.md) for release status, prior trial outcomes, and current priorities.

## Verified on the local installation

| Area | Result |
| --- | --- |
| Native pause menu | A firm press and release of the left Index trackpad opens Options. |
| Red rendering artifacts | Keeping the game's sampler with `aniso=1` removed the reported red tint in the headset. Commit `f866b27` changes the default setting. |
| Startup crash | The regular launcher is working with the user's locally dumped system modules and the pipeline cache disabled. |
| Desktop corner blocks | These are encoded frame markers in the desktop image. The X-button reading view works for letters. In-world text legibility remains open. |
| Saved Engine.ini | At 300%, the original PAK and a temporary saved game config produced 2880 × 3240 per eye and 2160 × 2432 per eye for presentation. The replay completed all 5,776 recorded frames. |
| Repeatable benchmarking | A recorded VR route can replay on the desktop from a cloned save. Commit `031ecd8` adds route support and `2b1cc2c` adds copy attribution to the GPU profiler. |
| Loading screens | The first Index trial found the 6 m panel more comfortable. A later headset run verified the 9 m setting that became the launcher default. |

## Performance experiments

| Experiment | Observation |
| --- | --- |
| 300% direct versus buffered depth copies | Median combined copy-associated wait rose from 5.1 ms to 7.3 ms through the buffer. Direct copies are the baseline. |
| 300% direct versus shader depth blits | The two copy-associated waits fell from 4.87 ms to 0.24 ms. Median first-command-to-flip time fell from 19.9 ms to 13.0 ms. Median desktop gameplay was about 43 FPS in both runs. The shader path in `abcefc6` is opt-in. |
| First native 60 versus 120 configuration comparison | At 150%, light-scene medians were 59.9 and 61.8 FPS. The 120 run peaked at 62 FPS and logged more draws per gameplay frame. Its gameplay median was 32.9 FPS versus 53.7 FPS for the control. |
| Native cadence follow-up | Both 1,500-frame calibration replays completed. Median was 60.0 FPS across 24 light timing windows for the control and 119.9 FPS across 11 for the 120 sequence. Both used the same widened Unreal frame-rate range and 120 Hz headless vblank. Native 120 gameplay and headset behavior remain pending. |
| 300% shader-blit headset trial | The tester reported sharp visuals and mostly smooth head turns and teleporting. Grabbing the wilted flower near the first character felt laggy. Across 12 focused headset timing samples, game delivery ranged from 28.2 to 59.1 FPS (median 38.9) and the headset presented at a median of 120 Hz. The three slowest scheduler windows averaged about 2,700 draws per frame and took 35 ms to receive the title’s command lists. The log lacks a marker for the flower interaction. |

The installation's `pc-vr-local-experiments/performance-captures` directory holds the raw timing and configuration snapshots. Search for run names ending in `engine-ini-route-replay`, `depth-shader-direct-route-replay`, `depth-shader-blit-route-replay`, or `cadence-*-route-replay`. Windows launchers and capture files live alongside the installation.

## Windows build audit

The inherited executable tracked in Git identified itself as `26e4a83`, while the installed beta and source baseline identify as `f6e2352`. A clean Windows build at `e9aeaf1` passed all 135 launcher checks. Its ZIP and embedded source SHA were verified before removing the inherited executable from the checkout. The build used Clang 19.1.5, CMake 3.31.6, Ninja 1.12.1, and Vulkan SDK 1.4.363.0.

The 300% branch replay `20261211-004534-276-2160px-ps4-pro-300pct-depth-shader-blit-branch-build-cpu-profile-route-replay` consumed all 5,776 frames and retained the 2880 × 3240 per-eye render size. The launcher switched pipeline caching off in the trial config, preserved a marker in `user/cache/CUSA11919`, and applied the replay's `Core.Vr` and `Lib.Hmd` log filters. The median was 44.5 FPS across 11 gameplay timing windows. These measurements came from a desktop replay.

## Frame-wait trace at 300%

The Windows build at `ed8b5dc` consumed all 5,776 recorded frames in `20261211-011811-608-2160px-ps4-pro-300pct-depth-shader-blit-branch-build-cpu-profile-frame-waits-route-replay` at 2880 × 3240 per eye. The gameplay-window median was 44.0 FPS. `SHADPS4_FRAME_WAIT_TRACE=1` records frame handovers and flips alongside synchronization waits of at least 1 ms.

At 38.0–38.7 FPS, the reprojection thread spent 82–83% of the two slow gameplay windows waiting on `SubmitEndOfFrameQueue`. In the 52.2 FPS window it spent about 55% there. The median handover followed the queue wake by about 0.04 ms in gameplay. Handover-to-flip was roughly 6 ms in both the slower and faster windows. The trace identifies where the reprojection consumer waits. Timing the production and delivery of the graphics event is needed to tell whether the title submits late, the GPU command processor reaches the end-of-pipe packet late, or the signal itself is delayed.

## End-of-frame signal trace

The Windows build at `d8abed5` completed the 5,776-frame 300% route in `20261211-012810-186-2160px-ps4-pro-300pct-depth-shader-blit-branch-build-cpu-profile-frame-signals-route-replay`. Median gameplay was 44.1 FPS. Two graphics event queues share the `SubmitEndOfFrameQueue` name. The timings below use the reprojection thread's wakes and match them to the enclosing graphics interrupt.

The end-of-frame command entered the graphics queue about 0.12 ms after the preceding end-of-frame interrupt in the slow 35 FPS window. It then waited a median 27.1 ms before the command processor started that list, compared with 19.5 ms at 52 FPS. The command's own processing took about 0.3 ms in both windows, and interrupt-to-wake took about 0.02 ms. The queue interval covers earlier work ahead of the marker. Attribute time within that interval before changing graphics scheduling.

## Work ahead of the end-of-frame command

The Windows build at `1c81f0b` completed the route in `20261211-151202-890-2160px-ps4-pro-300pct-depth-shader-blit-branch-build-cpu-profile-frame-signals-route-replay` at 2880 × 3240 per eye. Median gameplay was 43.5 FPS. In the 36.1 FPS and 49.7 FPS windows, preceding graphics lists spanned 99.2% of the end marker's queue residence. Median queue waits were 26.1 ms and 20.1 ms respectively. The list spans include any time those lists spent blocked. No individual tracked PM4 synchronization class accounted for a meaningful share of those steady windows at the 1 ms trace threshold.

## Draw costs at 300%

Windows build `2b24153` completed all 5,776 recorded frames in `20261211-152015-510-2160px-ps4-pro-300pct-depth-shader-blit-branch-build-cpu-profile-draw-costs-route-replay`. Both windows below used 2880 × 3240 per eye. Times are host wall time per frame. The scopes can overlap.

| Replay window | FPS | Draws per frame | Resource binding | Pipeline lookup | Vertex and index preparation | Depth alias recreation |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 65 s | 36.0 | 1,878 | 13.84 ms | 2.04 ms | 3.76 ms | 3.21 ms |
| 90 s | 49.0 | 966 | 9.74 ms | 1.12 ms | 2.09 ms | 3.13 ms |

Depth alias recreation occurred about twice per frame and took 3.13–3.50 ms in steady gameplay windows. The s-ilent fork observed lower allocation costs and higher rendered FPS with a bounded image pool in two comparisons that each used the same executable for both runs. Its desktop tests used a different scene and settings. [Performance ledger](https://github.com/s-ilent/DeracinePCVR/blob/main/docs/performance/target-ledger.md#5-target-summary) · [Image reuse validation](https://github.com/s-ilent/DeracinePCVR/blob/534e44d09dd6e9d02a62019c8388023c4d7f4d15/docs/performance/image-reuse-pool-validation.md)

The legacy depth reuse comparison stopped near desktop frame 80 in the control on `c383c3f` and `87e8879`. The latter exited with Windows C++ exception code `0xE06D7363`, and its log ended before the exception details. Neither run tested the enabled pool. The comparison now uses the named replay harness and the same executable for both passes, with frame intervals instead of per-draw and thread CPU profiling. It checks for actual pool hits and automatically saves a short synchronous log if an emulator run fails. The harness copies its current PowerShell launcher alongside the manifest-verified emulator from the build checkout.

Windows build `87e8879` completed both 5,776-frame baseline runs at 300%, with desktop output and depth shader blits enabled. The pool logged its first reuse of a 5760 × 3240 `D32SfloatS8Uint` image. Across the same 2,888 second-half replay frames, median desktop flip intervals fell from 22.57 to 19.84 ms and the 95th percentile from 30.03 to 27.05 ms. Intervals above 50 ms fell from 15 to 10. Both runs still had a roughly 0.51 s stall in the same part of the route. Runs ended in `baseline-depth-reuse-disabled` and `baseline-depth-reuse-enabled`.

Windows build `87e8879` completed both 5,003-frame flower reading replays at 300%, with the position reset at frame 4821. The item description and surrounding geometry looked consistent in both eyes at frames 4910 and 4980. The composed RGB images differed by a mean absolute 1.18–1.19 levels out of 255. The screenshots were captured after the timing windows.

| Phase | Reuse off median / p95 | Reuse on median / p95 |
| --- | ---: | ---: |
| Before grab | 27.82 / 36.22 ms | 19.83 / 31.85 ms |
| During grab | 33.68 / 36.85 ms | 32.01 / 33.67 ms |
| After grab, before reading | 31.32 / 36.38 ms | 28.31 / 30.66 ms |

From frames 4821 through 4860, elapsed time rose from 2.11 to 2.55 s and the longest desktop flip interval rose from 302 to 506 ms. The three dedicated readbacks took 50.7 ms with reuse off and 49.1 ms with reuse on. They all ran before flip 4828. The 506 ms stall ended at flip 4832, with most of that gap before handover.

Both reversed-order signal-trace runs at `87e8879` completed all 5,003 frames at 300%. The longest reading interval was 235 ms with reuse on and 242 ms with reuse off, both at flip 4832. Median grab intervals were 30.94 and 33.07 ms respectively. In both runs the end-of-frame marker spent about 98 ms queued, followed by 49–52 ms between starting that list and raising its interrupt. After the handover, a later graphics list included a 58–61 ms Vulkan timeline wait before the desktop flip. The three dedicated readbacks again took about 50 ms around flip 4828. The longer stall from the first reuse pass did not recur. Reuse remains opt-in for the headset trial.

In `20261211-180710-163199-loading-panel-headset-depth-reuse`, `87e8879` logged a reuse hit and two accepted 6 m panels. The eight focused gameplay samples ranged from 31.6 to 49.2 guest FPS, and the tester reported acceptable play with some remaining uneven motion. This was a live run with different head and hand movement from the control, so use the paired desktop traces for quantitative comparison.

## Follow-up from the headset trial

- An early 300% desktop profile collected Windows CPU time by emulator thread every five seconds with depth shader blits enabled. The replay consumed all 5,776 frames. In the 62–109 s section, the GPU command processor peaked at 34.3% of one logical CPU and the game render thread at 24.2%. The lowest gameplay window reached 30.1 FPS. These five-second averages cannot resolve short bursts or show where a thread was waiting.
- Some objects looked cut out against their surroundings. Keep the 300% render setting and compare presentation sharpening first. Capture an example for checking the scene’s shadows and lighting if sharpening has little effect.
- The star-like transition looked like a panel close to the eyes. `sceHmdReprojectionStart2dVr` logs UVs and field of view for the first 2D VR frames. The CPU replay confirmed calls to this path starting at frame 1169 with SBS UV scale `0.5/0.5`. Match the star graphic to those frames before trying a stereo depth change.

[Upstream backport review](shadps4-backport-review.md) records the shader NaN and sample-mask candidates.

## GPU buffer readback fix and validation

The Vulkan buffer cache used a shared 32 MiB download ring for GPU-to-CPU copies. A synchronous readback larger than the ring caused the mapping to return a null pointer, which the emulator tried to use. Commit `be7bec2` allocates dedicated staging memory when a transfer needs it. The fallback applies to any transfer through this buffer-cache path. The early-game flower pickup and inspection gave us a repeatable case to verify the fix.

The headset recording at `01d2300` crashed in a GPU buffer readback after the player picked up the flower and pressed A to read it. The recording preserved 4,823 complete frames, including the A press at frame 4821. The desktop check added 180 frames with the last pose held and A released. The original recording was preserved.

Windows build `3c27a90` replayed all 5,003 samples at 300%, with depth alias reuse off. The evidence pass shows the flower in the player's hand at frame 4780. The grip at frame 4755 is the timing anchor. The after window ends before the separate A press at +2.13 seconds. Values are median / 95th-percentile frame intervals in milliseconds.

| Phase | Samples | Handover | Desktop flip |
| --- | ---: | ---: | ---: |
| Before | 58 | 28.4 / 35.3 | 27.8 / 35.7 |
| Grab | 22 | 33.8 / 35.3 | 33.8 / 36.0 |
| After | 35 | 31.4 / 33.5 | 31.7 / 33.8 |

After A, two GPU readbacks of 37.38 MiB and 35.86 MiB used dedicated staging, and both desktop passes completed. The longest interval between desktop flips around the reading input was 213 ms.

The composed output from `3021098` shows the game's position-alignment warning at frames 4910 and 4980. At frame 4821 the live OpenXR session reset the tracking origin on the first Cross input, which came from the Index A press. The V1 recording contains the changed pose. The desktop replay needs the matching PS4 system notification to test the reading panel under the same conditions.

Windows build `07119f9` delivered that notification at frame 4821 and replayed all 5,003 samples. The composed frame at 4910 shows the flower description in both eyes. Both large readbacks completed again. This verifies the reading interaction on desktop from the recovered route.

In the earlier timing pass, the 213 ms flip interval ended at frame 4826. The large readbacks ran later, just before flip 4828, within a separate 191 ms interval. With the recenter event restored, Windows build `26175c6` completed all 5,003 replay samples and profiled three large readbacks around flip 4828. Total time was 50.0 ms across all three. Preparation and release accounted for 3.1 ms, submission and fence waits for 17.4 ms, and copying data back to guest memory for 29.5 ms. The latter includes any host memory invalidation. The replay also recorded flip intervals of 200 ms at frame 4826 and 239 ms at frame 4832, outside those three readbacks.

In both archived signal traces for this route, the GPU command processor spent 41–46 ms waiting on a Vulkan timeline in flip interval 4826 and 58–61 ms waiting in interval 4832. Those waits lasted about a quarter of each interval. The GPU graphics coroutine was active for 184–185 ms and 220–226 ms respectively, including the waits. Those traces did not identify the wait callers.

Windows build `cae8a84` added the wait's caller and semaphore ticks to the existing signal trace. A Quality desktop replay at 2880 × 3240 per eye on CUSA11919 01.00 consumed all 5,003 poses with recenter at frame 4821 and depth reuse disabled. The 203.63 ms interval at flip 4826 included 35.24 ms in `StreamBuffer::WaitPendingOperations`, which protects space still in use by the GPU. Flip 4828 took 187.61 ms, with 17.10 ms of timeline waits. The three oversized readbacks there took 49.03 ms including copies to guest memory. Flip 4832 took 255.48 ms, including 53.78 ms across two synchronous buffer readbacks. Neither readback logged the oversized allocation path at that flip.

The same build completed the route with frame-only logging. Intervals 4826, 4828, and 4832 were 222.81 ms, 210.74 ms, and 263.91 ms respectively. Both passes used the same executable and left the emulator's serialized pipeline preload disabled. The trace attributed the Vulkan waits, while the other time inside the GPU command processor still needs a breakdown.

Build `88f89d3` traced the request sizes on the same Quality route. In the 211.67 ms interval ending at flip 4826, a 2,848-byte request in `BufferCache::ObtainBuffer` waited 36.26 ms for the 64 MiB shader buffer stream. In the 255.23 ms interval at flip 4832, a readback using 64 bytes of staging space before a guest write took 63.83 ms to submit and wait, and 0.03 ms to copy to guest memory. The wait's target tick was three ticks ahead of the last known GPU tick. The small transfer still had to wait for earlier GPU work. The three oversized copies were again in the separate interval at 4828.

Both `88f89d3` passes completed. The frame-only repeat measured 231.57 ms, 205.83 ms, and 257.61 ms at the same three flips.

Build `843b243` compared the 64 and 128 MiB shader stream buffer sizes on the same Quality route. Both frame-only passes completed. At 128 MiB, the frame containing the original wait shortened by 11.09 ms, but the longest interval increased by 9.09 ms. The steady section showed similar frame times. That leaves the additional 64 MiB unproven as a general performance improvement.

| Shader stream capacity | Flip 4826 | Flip 4832 | Frames 4755–4900 p95 | Frames 3000–4700 median / p95 |
| --- | ---: | ---: | ---: | ---: |
| 64 MiB | 218.20 ms | 249.88 ms | 54.58 ms | 17.57 / 33.24 ms |
| 128 MiB | 207.11 ms | 258.97 ms | 47.31 ms | 17.63 / 32.84 ms |

A third run at 128 MiB completed with signal tracing. It logged no waits for the shader buffer stream. Flip 4826 still took 275.88 ms, with 255.63 ms in graphics work on the GPU command processor and no logged timeline wait. Flip 4832 took 271.48 ms and included a 64-byte staging readback with 62.49 ms in submission and waiting. Leave the 128 MiB setting in the experiment. Split the graphics command processing time before changing buffer sizing or readback synchronization.

## Presentation roadmap

The startup replay `20261211-164446-582960-baseline-loading-evidence` captured the stars at frame 1500 between 2D-VR calls. Its actual eye texture shows a horizontal offset of about 32 pixels across the two 2880-pixel-wide source views. The captured 2D image therefore carries a depth cue before the host presents it.

The opt-in `SHADPS4_XR_2D_PANEL_DISTANCE_M` preview presents one half of the title's side-by-side 2D frames to both eyes on a view-relative OpenXR quad. The preview uses 6 m, with the original field of view determining the angular size. The distance setting changes where the eyes converge while the headset optics retain their fixed focal distance. [OpenXR quad layers](https://registry.khronos.org/OpenXR/specs/1.1/man/html/XrCompositionLayerQuad.html) · [Vergence and accommodation in headsets](https://pmc.ncbi.nlm.nih.gov/articles/PMC11371868/)

Windows build `87e8879` tried the 6 m preview at 300% on CUSA11919 01.00 in two runs. SteamVR 2.19.6 timed out after 20 seconds waiting for the server connection, and OpenXR instance creation failed with `XR_ERROR_RUNTIME_FAILURE` in both runs. The 16:54 standby event was for a controller. During the second attempt, the SteamVR monitor reached Ready before the timeout, and the server later reported that it could not start a thread for the connection. The same SteamVR server process had accepted build `01d2300` earlier that day. Both previews ran on the desktop before any OpenXR layers could be submitted. Retry with a fresh SteamVR server before judging the panel.

A third run timed out on the original server. On the fourth run, OpenXR started a fresh SteamVR server while the desktop monitor was closed. The server detected a controller and returned `VRInitError_Init_HmdNotFound`. The emulator was still waiting for a headset when its log stopped. Confirm that SteamVR sees the Index independently before collecting more panel evidence.

A subsequent run of the installed launcher connected and displayed frames at 120 Hz. The separate preview remained blocked by the test copy's generated 300% `Engine.ini`. The replay harness now backs up and reuses an exact match to its generated profile. It preserves any other `Engine.ini`, locks the game copy during each session, and cleans up the generated profile after the emulator exits.

In `20261211-172304-228606-loading-panel-headset-preview`, Windows build `87e8879` recovered the test profile and removed it after exit. SteamVR accepted the 6 m panel at frames 1140 and 2405. The tester reported more comfortable transitions and some wobble near the flower. Across eight focused gameplay samples after entering play, guest delivery ranged from 29.2 to 45.9 FPS (median 39.7), and compositor delivery ranged from 115.2 to 120 Hz. This run lacks a pickup marker. Use the named flower route to measure that interaction.

The star frame contains 2880 × 3240 source pixels per eye, and the 0.75 presentation scale sends 2160 × 2432 to SteamVR. An offline bilinear round trip through those dimensions removed some bright peaks from the recorded frame. Compare source-size presentation for the 2D panel first, keeping the 6 m distance and gameplay output scale. The full headset path still needs that comparison. A new stereo star scene would require separate geometry, animation, and transition logic.

An emulator-owned graphics panel can share one settings interface with desktop controls and replay tooling. Presentation sharpening and mirror settings are candidates for live comparison. OpenXR output scale can also become a live setting, with a swapchain recreation when the size changes. The guest render percentage currently comes from the saved `Engine.ini` at startup, and the host MSAA limit is set during Vulkan initialization. A live guest render-scale control would need a title-specific hook and validation of resized scene targets.

The launcher now offers Default, Balanced at 200%, and Quality at 300% for CUSA11919 01.00. The two presets use PS4 Pro mode for the session, 75% OpenXR output scale, shader depth blits, and the 6 m panel. Depth image reuse remains separately opt-in. The emulator redirects the guest's `Engine.ini` lookup to a temporary copy that preserves other settings in ASCII or UTF-8 input files. Default follows the existing settings. Test the Windows candidate on both desktop profiles and verify one installation from its package before a stable release.

Windows candidate `6ba425a` passed all 163 launcher checks. Both presets completed the 5,776-frame desktop baseline. Balanced rendered at 1920 × 2160 per eye with a median desktop flip interval of 18.04 ms and a 95th percentile of 24.79 ms. Quality rendered at 2880 × 3240 per eye with 22.77 and 30.45 ms respectively, over the same 2,888 second-half frames. The packaged ZIP matched its SHA-256 sidecar and contained the source-matched executable.

The packaged candidate displayed both presets on the Index. During the longer Quality session, RenderThread 3 encountered a guest pool commit failure just before an access violation at `0x80ba79c44` near the outdoor gate. The follow-up accepts exact fits and logs the requested bytes, available pool budget, and total emulated direct memory on failure.

Windows build `7ddb588` passed the gate at Quality and reached further into the outdoor area. The same render-thread access violation recurred after about nine minutes. The failed request was 133.375 MiB with only 31.25 MiB left in the guest pool and 5,376 MiB of total guest direct memory. This was an actual shortfall of 102.125 MiB. The local run and copied checkpoint are archived under `20261211-222802-outdoor-quality-pool-failure`. The next isolated test opts into adding and reserving 256 MiB of emulated direct memory for pool commits on Quality. Check the outdoor area again before considering a stable release.

Windows build `800a87f` confirmed a 256 MiB reserve at Quality. In the outdoor session it ran out of pool space when RenderThread 3 requested 60.375 MiB with 38.4375 MiB free and 5,632 MiB of total direct memory. The same access violation immediately followed. The run is archived locally under `20261211-224512-outdoor-quality-256-pool-failure`. These two outdoor runs establish pool exhaustion at 300%. The rate of memory growth and the cause of the recurring shortfall still need measurement.

The next isolated Windows build can reserve 1,024 MiB for Quality through `SHADPS4_DERACINE_QUALITY_POOL_RESERVE=1024`. Its log reports each additional 128 MiB of peak usage and cumulative pool decommits. The default reserve remains zero for release candidates. The original 256 MiB trial is still selectable with `=1` or `=256`. Compare continued play across the outdoor area, then revisit the same area and save and quit. Several scene transitions and a completed save cycle are needed for the stable candidate.

Windows build `9125477` passed the WinForms checks for the Graphics Options dialog. These cover bounds, existing custom settings, settings staging, and cancellation. The options take effect on launch.

The opening-logo trial on Windows build `9125477` accelerated the logo widget’s animation at 1,024× while keeping its completion callback. The tester confirmed the skip on the Index and reached later gameplay from the copied checkpoint. Their settings were Quality (300%), 75% headset output scale, a 60 FPS cap, 0.35 sharpening, an 8-sample MSAA cap, default headset edge smoothing, and a 9 m loading panel. The runtime confirmed a 2160 × 2432 output per eye at a 120 Hz compositor refresh and accepted the 9 m panel at startup and on later transitions. The tester preferred 9 m to 6 m.

With the 1 GiB reserve, the run logged no pool allocation failure or access violation through the last frame sample at 1,385 seconds. About eight minutes in, the last logged high-water mark was 5,887.81 MiB in use with 384.13 MiB available. Cumulative decommits reached 14,403.31 MiB by that sample, showing substantial reuse. No further 128 MiB increase over the logged mark appeared in the remaining 15 minutes. A smaller peak increase could have gone unlogged. The copied save was updated during play. Long-session and repeat-visit stability remain open. The local archive `20261211-234109-quality-logo-skip-1gib` contains the run and its checkpoint.

The quality-of-life candidate keeps Default as the initial setting and recommends Balanced. The launcher defaults to a 9 m loading panel, with Original available as an override. It exposes the tested reserve when the user explicitly selects experimental Quality. The logo generator reproduced the exact headset-tested overlay from the owned dump. Packaging carries the generator and an unchecked preference. The candidate’s new virtual archive path still needs a Windows startup and Continue check.

Candidate `8bca4a0` passed the Windows launcher suite and finished the 5,776-frame Balanced desktop replay at 1920 × 2160 per eye. GitHub Actions also built, tested, and packaged this revision. The local test stopped after the desktop replay. Its Windows executable was subsequently packaged and checksum-verified. [GitHub Actions build](https://github.com/mkrupo/DeracinePCVR/actions/runs/48894801304)

The extracted `8bca4a0` candidate ran at Balanced for about 23 minutes on the Index. The log shows the opening-logo overlay enabled, 9 m loading panels, and a 120 Hz headset. The copied save was updated. Median game delivery was 53.0 FPS across 135 focused samples, each reporting 100% head tracking. The tester reported occasional out-of-bounds warnings. The log has no matching warning or exception, so a reproduction with a timestamp and the exact message is still needed. The run is archived locally under `20261212-0054-qol-balanced-headset`.

Build `fb5db25` passed the GitHub Windows build and launcher checks. The release branch did not start a publishing workflow. The first stable release will include the redesigned launcher and use the explicit version tag to trigger the hosted build and attestation. [GitHub Actions build](https://github.com/mkrupo/DeracinePCVR/actions/runs/48897990842)

The revised launcher at `1565a0e` passed all 356 Windows checks. The suite verifies the compact Play screen, the four Options pages, restoration of existing settings, and cancellation at both levels. The preview loads the same launcher script as the release source. This change uses the already tested emulator code.

## Post-release performance measurements

The Balanced desktop archive from `8bca4a0` contains 2,888 second-half flip intervals with a median of 18.008 ms and a p95 of 24.875 ms. Nine exceed 50 ms. The longest interval is 519.604 ms at frame 3364.

All four ordered reuse runs used the same `8bca4a0` Windows executable, confirmed by its SHA-256, with CUSA11919 01.00 at Balanced (200%, 1920 × 2160 per eye). Each finished the 5,776-frame baseline replay. Both enabled runs logged a reuse hit on a 3840 × 2160 depth image. The report uses 2,888 matched second-half flip intervals per run.

| Run order | Reuse | Median | p95 | Intervals above 50 ms | Longest |
| --- | --- | ---: | ---: | ---: | ---: |
| Off first | Off | 17.42 ms | 23.44 ms | 9 | 480.42 ms |
| Off first | On | 17.12 ms | 23.13 ms | 10 | 470.43 ms |
| On first | On | 17.15 ms | 23.09 ms | 12 | 491.85 ms |
| On first | Off | 17.59 ms | 23.34 ms | 10 | 476.50 ms |

Reuse lowered the median and p95 in both orders by less than 0.5 ms. It increased the count of intervals above 50 ms in both orders. The longest stall remained close to half a second. Reuse stays opt-in while work shifts to the stall. The comparison command can run both orders in one invocation.

Six archived baseline runs logged the same 79 graphics pipeline hashes and 140 shader compilation starts around a 510–570 ms hitch near frames 3300–3450. Existing pipeline timings sum to 156.8–226.8 ms in those intervals and exclude shader module compilation. The new signal trace adds monotonic shader and pipeline timestamps and measures patch lookup inside the shader span. The analyzer matches spans to the existing graphics lists and counts overlapping time once. Compile timing excerpts and synthetic analysis tests passed locally. A new Windows trace is needed to attribute the hitch.

The first reuse pair and the earlier Balanced archive logged the same 102 graphics pipeline hashes within four frames on each side of their longest flip interval. The longest interval itself contained 75 of those builds with reuse off and 78 with reuse on. This gives the timed trace a recurring batch to investigate in either reuse mode.

The Windows runner built `922cdc8` and completed the same 5,776-frame CUSA11919 01.00 Balanced route twice at 1920 × 2160 per eye with depth reuse disabled. The signal trace measured a 525.22 ms flip gap at frame 3368. Within that gap, 140 shader module spans accounted for 252.59 ms and 79 graphics pipeline constructors for 172.88 ms, for 425.47 ms combined. Patch lookup used 3.94 ms within the shader spans. The frame-only control still had a 480.37 ms gap at frame 3354. Its second-half median and p95 were 17.57 and 23.99 ms, compared with 18.03 and 25.01 ms in the signal trace. Prioritize shader translation, SPIR-V emission, and pipeline creation over patch lookup when profiling the next build.

The next trace (`faf73c9`) broke down its 473.73 ms stall into 203.46 ms of shader translation, 20.23 ms of SPIR-V emission, 3.21 ms of Vulkan shader module creation, and 128.25 ms inside Vulkan graphics pipeline creation. The frame-only control's longest stall was 488.61 ms. A separate Windows build (`f4e307b`) applied Clang `-O3` to 44 translator sources. Across 240 matching shader stage, hash, and permutation compilations in the same frame window, translation took 369.79 ms versus 374.02 ms for the standard build. The frame-only stall was 472.38 ms and the traced stall was 477.31 ms. Both builds completed both runs. The small translation difference and overlapping stall times leave the compiler flag as an experiment.

The finer signal trace (`a0f11dd`) measured 204.41 ms in translation within a 477.80 ms stall. SSA preparation and rewriting took 75.28 ms, early IR passes 57.03 ms, and structured IR generation 34.09 ms. User data flattening and resource tracking together took 16.18 ms. Both Balanced passes completed the 5,776-frame route. The frame-only control's longest stall was 471.33 ms, and its median and p95 were 17.61 and 23.70 ms.

An isolated early-return change for register definitions already present in the current IR block (`ae51a4e`) completed both passes. Across 240 matching compilations, SSA preparation and rewriting took 139.11 ms versus 138.66 ms, and translation took 378.71 ms versus 371.88 ms. The candidate's longest frame-only stall was 477.18 ms. The Windows scalar-register machine code still reserves 3,800 bytes of stack before testing for a local definition. The experiment stays separate. A follow-up can put the predecessor search in a separate function and check that local reads bypass its prologue before benchmarking again.

The follow-up (`a614736`) put the predecessor search in a separate function. The Windows object code showed that the local scalar-register read bypassed the function with the 3,800-byte stack frame. Both Balanced desktop passes completed. Across 240 matched shader compilations, SSA time was 144.28 ms versus 138.66 ms in the archived `a0f11dd` reference. The frame-only stall was 545.07 ms versus 471.33 ms. The tests showed no measured gain. Profile Vulkan graphics pipeline creation next, which took 128.75–159.60 ms in the two traced stalls.

## Vulkan driver pipeline cache experiment

Experimental Windows build `867151b` ran the 5,776-frame CUSA11919 01.00 Balanced route three times at 1920 × 2160 per eye with signals enabled. The first run saved 8,197,183 bytes from the Vulkan driver at frame 5600, outside the measured window. The second started with that device-matched cache. The third started with an empty cache again. All three kept the emulator's serialized pipeline preload disabled. [Vulkan cache data](https://docs.vulkan.org/refpages/latest/refpages/source/vkGetPipelineCacheData.html) · [Device compatibility header](https://docs.vulkan.org/refpages/latest/refpages/source/VkPipelineCacheHeaderVersionOne.html)

| Pass | Longest stall near frames 3300–3450 | Driver creation time for 138 matched graphics pipelines |
| --- | ---: | ---: |
| Empty cache with snapshot | 505.82 ms | 285.18 ms |
| Seeded cache | 335.59 ms | 26.55 ms |
| Empty cache repeat | 473.80 ms | 254.93 ms |

The seeded pass spent 14.40 ms creating graphics pipelines inside the longest stall. Its shader translation still took 202.09 ms in that interval. The test stores its cache in the replay folders and snapshots the driver data on a specific replay frame.

The frame-only repeat (`63d6c74`) used the same route, driver cache and renderer with signal tracing off. The longest interval near frames 3300–3450 fell from 530.18 ms with an empty cache to 338.70 ms with the seed. Both runs completed the route. Across frames 2889–5776, median frame time stayed near 18 ms, the 95th percentile stayed near 25 ms and both runs had seven intervals over 50 ms.

The opt-in play build `ad3f8d9` saves the Vulkan driver cache when the desktop window closes. It scopes the file to CUSA11919 01.00, the source revision, and the GPU and driver. Startup checks the compatibility header. All three Balanced desktop passes completed with the emulator's serialized pipeline preload disabled. Each pass saved 8,197,183 bytes on window close. The run with a deliberately altered header started with an empty cache and replaced the incompatible file.

| Cache at startup | Longest stall near frames 3300–3450 | Median | p95 |
| --- | ---: | ---: | ---: |
| Missing | 514.84 ms | 17.68 ms | 24.54 ms |
| Reused from previous launch | 346.38 ms | 17.95 ms | 24.96 ms |
| Rejected header | 480.98 ms | 17.66 ms | 25.04 ms |

The Index check on build `ad3f8d9` used CUSA11919 01.00, Balanced at 200%, 1920 × 2160 per eye in the game and 1440 × 1632 per eye in OpenXR. The first run saved 11,157,815 bytes on window close. The next loaded that same cache and saved 11,169,021 bytes. Both runs showed focused play at a median headset presentation rate of 120 Hz, with the emulator's serialized pipeline preload disabled. Across the 470 graphics pipeline IDs created once in each run, logged creation time totaled 1,872.9 ms with an empty cache and 258.6 ms on relaunch. The runs used the same executable and settings, from copies of the same starting save. Their manual routes and durations differed, so the overall frame rates do not establish a gameplay gain. Longer sessions and broader driver coverage remain open.

Windows build `533df25` passed 400 launcher checks, including the default off state, the title check, and restoring the saved checkbox. Three Balanced desktop replays completed the 1,950-frame loading route. With the option off, no driver cache was written. On the first enabled run, the launcher wrote 4,160,585 bytes. On relaunch it loaded and saved the same size. This build differs from the launcher candidate `67ea2f6` only in the experimental replay scripts.

The short startup replay wrote about 4.0 MiB, the full baseline route wrote 7.8 MiB, and the first Index run wrote 10.6 MiB. The Index relaunch added 11,206 bytes. These samples cover particular scenes on one GPU and driver. File growth depends on which pipelines the game encounters and how the driver stores their compiled data. The 64 MiB limit bounds a single cache file. A snapshot above the limit leaves the last saved file in place. Record the reported snapshot size after normal exits in later chapters before estimating full-game growth.

The regular local launcher at build `533df25` wrote a 15,474,994-byte (14.76 MiB) cache at the end of a Balanced session. This is a separate cache from the Index test at `ad3f8d9`. The normal log filter hides the cache load and save messages, and the log has no chapter marker to establish coverage. Game render scale and headset output scale share the cache for a given build, title version, GPU, and driver. New pipeline variants can add entries.

## Late-chapter Quality session

The player reached the next chapter on the local `v0.1.0` build (`e5ed5c3`) with CUSA11919 01.00, Quality at 300%, and a 60 FPS cap. They reported frame drops while looking from a window toward two characters on a roof near the music hall. Two focused samples late in the log measured title delivery at 21.7 and 35.1 FPS while the headset presented 115.1 and 120.0 pictures per second. The session has no scene marker to match those samples to the window. It provides a location to compare Balanced and Quality from a copied checkpoint, with GPU timing and title frame delivery recorded together.

The player also reported that sections of memory dialogue advanced while they moved. The launcher offers the opening-logo skip. There is no implemented dialogue or animation skip in this build. A short repeat of one memory would help distinguish input from the game's dialogue timing.

## Resource preparation by render scale

Windows build `8cd99db` ran the 5,776-frame baseline at Balanced (200%, 1920 × 2160 per eye) and Quality (300%, 2880 × 3240 per eye) on CUSA11919 01.00. The replay used the same saved starting state, kept depth image reuse and both pipeline caches disabled, and left the extra Quality guest pool reserve disabled. Each timing sample averages 120 presented frames. The Balanced and Quality windows align to within one HMD frame.

Across 12 busy windows around frames 3406–4845, the two presets generated nearly the same number of draw calls. Resource preparation times are host wall time per frame and can include waits. Buffer, texture, and DMA time are included in the total.

| Preset | Draw calls per frame | Total resource preparation | Buffers | Textures | DMA synchronization |
| --- | ---: | ---: | ---: | ---: | ---: |
| Balanced (200%) | 1,366 | 9.90 ms | 6.39 ms | 3.28 ms | 0.00 ms |
| Quality (300%) | 1,364 | 11.97 ms | 6.34 ms | 5.42 ms | 0.00 ms |

Texture preparation accounted for almost all of the increase in this scope. Buffers remained the largest part of preparation at both scales. Split texture preparation into image lookup and refresh, image views and layout transitions, and sampler preparation before choosing a renderer change.

Both presets made about 10,100 image lookups per frame across those same windows. Roughly 87% used the existing lookup shortcut at each scale, and about nine image registrations or removals occurred per frame in both runs. The follow-up measures how much time image lookups, view and layout preparation, and image refreshes take at each scale.

Both frame-only controls completed. In frames 3406–4845, the Balanced median and p95 were 21.50 and 28.84 ms. Quality measured 24.96 and 31.00 ms. With resource timers on, the same medians and p95s were 21.96 and 30.17 ms for Balanced, and 25.36 and 33.66 ms for Quality. The slower frame delivery at Quality persisted without the extra timers.

Windows build `9f7d09c` split the texture timers and completed two passes per preset with the same replay, settings, and executable. The tester reported another application running during the first pair. In frames 3493–4812, the first Balanced run measured 29.01 ms median, 42.22 ms p95, and 26 intervals over 50 ms. The repeated Balanced run measured 20.51 ms median, 27.65 ms p95, and three intervals over 50 ms. Quality measured 25.42 and 25.77 ms median across the two runs. The Balanced slowdown did not repeat, and host contention was not measured directly.

The repeated pair had 11 identical 120-frame windows spanning frames 3531–4850. Both presets submitted about 1,315 draws per frame. Balanced frame intervals had a median of 20.11 ms and p95 of 26.98 ms. Quality measured 25.32 ms and 32.30 ms. The times below average host wall time per frame within those windows.

| Scope | Balanced (200%) | Quality (300%) |
| --- | ---: | ---: |
| Buffer preparation | 5.76 ms | 5.97 ms |
| Texture preparation | 3.77 ms | 6.16 ms |
| Texture image lookup | 1.79 ms | 3.12 ms |
| Texture view and layout preparation | 1.15 ms | 2.19 ms |
| View lookup and image update, within the preceding row | 0.71 ms | 1.75 ms |
| Dirty image refresh across the texture cache | 0.05 ms | 0.06 ms |
| Sampler lookup | 0.16 ms | 0.16 ms |

Image lookup and view preparation accounted for most of the measured increase. Both lookup scopes were slower at Quality in every matched window of both pairs. View lookup includes image tracking and backing selection. Dirty refresh time was small, and sampler time was nearly unchanged in the repeat. Split cache hits from page-table searches, and image tracking from Vulkan view and backing work, before changing reuse or synchronization.

Windows build `1f16557` passed 400 launcher checks and completed both 5,776-frame passes on the same game copy and starting save. The 11 matched windows covered frames 3532–4851 at 1920 × 2160 and 2880 × 3240 per eye. Guest and driver pipeline caches, depth image reuse, and the extra Quality memory reserve were disabled. Balanced measured 20.59 ms median and 27.38 ms p95. Quality measured 25.58 ms and 33.50 ms with the additional timers on.

| Scope | Balanced (200%) | Quality (300%) |
| --- | ---: | ---: |
| Texture preparation | 4.41 ms | 6.80 ms |
| Texture image cache hits | 0.27 ms | 0.28 ms |
| Texture image cache misses | 1.61 ms | 2.91 ms |
| Image page-table scans, across all callers | 0.17 ms | 0.21 ms |
| Image tracking, last-use accounting, and refresh before view lookup | 0.56 ms | 1.60 ms |
| Vulkan view lookup and creation | 0.26 ms | 0.28 ms |

The miss path cost more at Quality in every matched window despite slightly fewer misses, about 1,508 versus 1,551 per frame. Image bookkeeping increased by about 1.04 ms per frame, while dirty image refresh accounted for just 0.06 ms at Quality across the texture cache. The scopes overlap. The next comparison needs to separate descriptor construction from image resolution on misses and distinguish time spent acquiring the texture-cache lock from page tracking and last-use updates.

## Launcher presentation follow-up

Candidate `c0706b7` shows the 75% headset output preset for Balanced and Quality, labels Default's automatic sizing, and describes 100% as the current game eye render size. A field-of-view list replaces the slider. The Desktop mirror page offers Off while in VR. The renderer skips the desktop pass when a local headset frame is available and falls back to stereo otherwise.

The source-matched Windows build passed 381 launcher checks and the 5,776-frame CUSA11919 01.00 Balanced desktop replay. The C++ spectator-view checks covered the mirror policy and fallback geometry. The local `v0.1.1-rc.1` ZIP and extracted executable matched their checksums. The headset check uses the extracted candidate and a copied save. Measure any performance benefit from mirror off separately.

The extracted candidate connected to the Index through SteamVR, requested 1440 × 1632 output per eye, took the local OpenXR path with the desktop mirror off, and submitted two accepted 9 m loading panels. The tester observed that the desktop window stayed black. The log also shows the fallback path after the headset stopped receiving game frames. The desktop window provides the normal quit action and a surface for fallback. A save and reload check is still pending.

A later CUSA11919 01.00 session on `533df25` used Balanced at 200% and 100% headset output. SteamVR allocated 3840 × 2160 stereo images, or 1920 × 2160 per eye. The tester reported a sharper image. Across 206 focused reports, the median title delivery was 50.4 FPS and the median headset rate was 120 Hz. The earlier Balanced run at 75% used 1440 × 1632 per eye and covered a different route, so the two sessions cannot isolate the performance cost of the output setting.

## Provenance

- The branch starts from Stefan's Déraciné PCVR source for the installed binary. The existing emulator and OpenXR code come through that history. Keep its license, copyright headers, and third-party notices with the source. [Pinned DeracinePCVR commit](https://github.com/stefan0704/DeracinePCVR/commit/f6e23524b2e5813ed6fc6e5fdfb276c9e22a6794) · [License](../LICENSE) · [Third-party notices](../THIRD-PARTY-NOTICES.md)
- The two-way depth shader experiment reuses this baseline's Vulkan blit helpers. The independent single-direction depth-pass result in `s-ilent/DeracinePCVR` provides a cross-check for the GPU timing finding. [Depth-copy measurements](https://github.com/s-ilent/DeracinePCVR/blob/main/docs/performance/target-ledger.md#gpu-01--depthscene-preservation-copies)
- The saved Engine.ini render-scale and frame-sequence tests were informed by the `s-ilent/DeracinePCVR` documentation. Its notes credit the StatikQuest launcher as the source of the Morpheus frame-sequence setting. [Saved render settings](https://github.com/s-ilent/DeracinePCVR/blob/main/docs/psvr-morpheus-ue4-settings.md) · [StatikQuest launcher](https://github.com/Jerware/StatikQuest/blob/main/pc-vr/launch.ps1)

When importing a patch, record its repository and commit in the new commit message and preserve its author and notices.
