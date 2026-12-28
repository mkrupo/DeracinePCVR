# Archive · v0.2.0, v0.2.1 and pre-v0.3.0 trials

> **Historical record through `d029190`.** Trial commands, private builds and outstanding checks describe the dates below. For current defaults and remaining work use [current findings](../local-vr-progress.md) and [maintenance priorities](../roadmap.md). In particular, L supersedes F through J. Use [release setup](../playing.md#enhanced-loading-screens) for normal play.

The previous published baseline was v0.2.0 at `408ecc2`. GitHub Actions built the Windows ZIP, verified its checksum and attestation, and published it with the checksum file. Only documentation changed between the Index candidate `caf7da5` and the tag. The GitHub ZIP is a separate build. [Published release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) · [Publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402)

These desktop timings came from one Windows PC. Use the same game version, build, save, scene, settings, and frame range when comparing a change. Replay completion confirms input delivery. Captures confirm what the game actually did. Test headset pacing separately. [Replay guide](../vr-replay.md)

## v0.2.1 release candidate

`0c1da53` enables mapped range reuse through the launcher on Balanced and Quality for the two verified US builds. The [fixed-view tests](#mapped-range-cache-trial) saved roughly 1.2–1.7 ms at the median on the test PC. Heavy scenes can still miss 60 FPS. Guest byte copies retain their original validation and lock. All presets include `c89f1f6`, which preserves the original mapping type when protection changes merge adjacent areas.

Earlier local RC1 `6861c81` used an explicit cache override. Two US 01.00 Quality OpenXR sessions ran with the cache active at 300% and 75% output. Both exited normally and wrote driver caches. The player reported chapter progression after relaunch. This does not cover US 01.01 chapter progression or the repackaged candidate.

Local v0.2.1-rc.2 ZIP from `3b078bd`, SHA-256 `fc619b18f2db74e176f9a1885ad41c78a7e21a9f59468f6cf1926735b34c3f43`. All 430 launcher checks passed, including Default and the cache opt-out. The archive passed CRC, tracked-file and executable digest checks. Separate desktop extractions ran on the RTX 4080 with NVIDIA 621.47, 4x MSAA limit, 75% output, frame logging, copied checkpoints and initially empty Vulkan driver caches. Neither run set a manual mapped range override. Both logged the cache enabled, saved a driver cache and preserved the copied game and system saves.

1. US 01.01 Balanced, logos shown, 4200 frames. Frame 4130 showed the classroom.
2. US 01.00 Quality, logo skip, 4820 frames on the fixed night route. Captures at 4530 and 4750 matched the earlier exterior viewpoint. The test wrapper stopped early. The emulator continued through the final input and a separate monitor closed the lab window and verified the results. The wrapper exit is unverified.

The same RC2 ZIP also passed two player-reported US 01.00 Quality headset sessions on the RTX 4080 with NVIDIA 621.47. Both logs identify `3b078bd`, OpenXR focus, 2880 × 3240 base resolution per eye, 2160 × 2432 output, a 9 m panel, logo skip and automatic mapped range reuse. The local profile requested 8x MSAA. The first run started without a driver cache and saved 13,774,793 bytes. The relaunch seeded exactly that size and wrote 13,815,571 bytes on exit. The last periodic frame reports were at 491 and 100 seconds respectively.

The tester reported successful play and relaunch. The copied profile advanced from stage `15_20` before testing to `16_10` after both runs. No snapshot between sessions establishes which run wrote the new stage. US 01.01 headset progression on RC2 remains open.

See [loading screen experiments](#loading-screen-experiments) for the separate visual and timing trials. None of those changes shipped in RC2.

## Compatibility

| Version | Evidence |
| --- | --- |
| US CUSA11919 01.00 | Desktop and Index play, native Options with the left trackpad, Balanced and Quality, 9 m loading panel, opening-logo skip, and warm Vulkan cache tested. |
| US CUSA11919 01.01 | Default reached the same classroom as 01.00 from copies of the early checkpoint (`18ba444`, frame 3900 of 4200). From an empty save, `add343e` started the tutorial and created game and system data. A separate boot (`ff4e011`) opened both files read-only from a copy. |
| EU CUSA11747 | Open for testing. The US presets and version-specific features remain gated. |

The 01.01 patch was applied to an independent US game copy. In isolated build `3bcc3d2`, Balanced and Quality reached the classroom at 1920 × 2160 and 2880 × 3240 per eye. A separate run used the logo overlay at Default. Both archives retained the same opening-logo widget entries. Two `3bcc3d2` cache passes wrote and reopened the same 4,709,215-byte 01.01 cache with serialized pipeline preload off. In build `9aba4b6`, the control showed the opening logos and the skip run reached calibration by frame 330.

The extracted `v0.2.0-rc.3` build (`caf7da5`) passed a short Index play session on US 01.01 at Quality. The tester reported that it looked and felt fine. SteamVR/OpenXR logs confirm 300% rendering, an actual depth-image reuse hit, and a driver cache write on exit. Logo skip, the 9 m loading panel, and mirror-off were active together. A newly earned checkpoint still needs checking. [Release and follow-up checks](https://github.com/mkrupo/DeracinePCVR/blob/408ecc2803675d57e3683ab9862a7045b795263f/docs/roadmap.md#v020-release)

The US 01.00 RC3 Quality run with logos shown reached the early classroom. The tester saw brief flicker on the flower character from across the room, which cleared after teleporting near her and back, and slight warping during head turns. The log confirms active depth-image reuse, mirror-off, a 9 m panel and a cache write on exit.

The headset follow-up used the same executable, cloned checkpoint, graphics settings, and initial warm cache. Opening-logo skip was off in both runs. Logs confirmed image reuse off in A and an actual reuse hit in B. The tester saw no character flicker in either run and reported that warping was less prominent in both. The comparison showed no repeatable difference attributable to image reuse. The original symptoms remain open if they recur during play.

### Published ZIP desktop checks

On December 17, 2026 the downloaded Windows ZIP matched the [GitHub attestation](https://github.com/mkrupo/DeracinePCVR/attestations/82482797) (SHA-256 `b5c281cf4a1f7c3a7f42f4d28fa6ee16fa228faad088d50f8c4e64c7934fe172`). Each extraction's executable matched its manifest at `408ecc2`. Tests ran on Windows 11 Enterprise, RTX 4080, NVIDIA 621.47.

Four separate extractions ran the 4,200-frame early classroom route with cloned starting saves. The launcher used packaged Default graphics, `resolution=2160`, GPU buffer copying off, logos shown, driver cache on and serialized preload off. Overrides selected the independent game copy, desktop replay without a headset, logging and captures. Both eyes showed the classroom at frame 4130 in all four runs. The base eye was 1248 × 1404 and the output target was 2160 × 2432. The logs show depth tracking transfers.

| Run order | Cold cache saved | Warm cache loaded | Warm cache saved |
| --- | ---: | ---: | ---: |
| US 01.01 cold → warm | 9,436,701 bytes | 9,436,701 bytes | 9,436,701 bytes |
| US 01.00 cold → warm | 8,612,764 bytes | 8,612,764 bytes | 9,494,319 bytes |

These are compatibility checks. A separate build ran during part of testing. Each warm run received the matching cold cache. The copied game saves stayed unchanged, so normal 01.01 chapter progression and reload remain open.

### Balanced night exterior on the published ZIP

On the same machine, US 01.00 ran the original 4,636-frame night route with logo skip, Balanced first and Quality second. Both caches and GPU buffer copying were off. A build was running concurrently. Balanced stayed at the menu and Quality missed the expected view. Exclude both runs from exterior timings.

With compilation finished, a separate 5,780-frame replay used the same copied night checkpoint, Balanced, logos shown, 60 FPS cap, four-sample ceiling, 0.35 sharpening, game-requested anisotropy, tracking on, both caches off, GPU buffer copying off and no pool or reserve. It used the early recording through frame 2644 and the original night recording from frame 1501 onward, renumbered by +1144. Both eyes showed the arches at 5634 and 5714. The 164 flip intervals ending at 5461–5624 measured 40.93 ms median and 47.28 ms p95.

On December 18, the published ZIP at `408ecc2` repeated that route in both preset orders on the same RTX 4080 and NVIDIA 621.47. Quality used its shipped depth-image pool and 1 GiB guest reserve. Both presets used the same per-preset output scale, showed logos and ran with both pipeline caches and GPU buffer copying off. The four starting profile files remained byte-identical across extractions. Each replay completed and both eyes showed the exterior at frames 5634 and 5714. The first Balanced pass had a slightly different camera pose. The reverse-order pair matched at both captures. Timings use frame-only flip intervals ending at 5461–5624.

| Run order | Balanced median / p95 | Quality median / p95 | Balanced / Quality intervals over 50 ms |
| --- | ---: | ---: | ---: |
| Balanced → Quality | 38.00 / 44.17 ms | 40.08 / 44.66 ms | 2 / 2 |
| Quality → Balanced | 38.24 / 43.00 ms | 40.03 / 44.26 ms | 1 / 3 |

Quality added 1.8–2.1 ms to the median in these pairs. The earlier Balanced pass was slower than either Quality pass, so treat the gap as specific to these runs. Both presets exceeded the 16.7 ms frame budget for 60 FPS in the heavy segment. This leaves shared work such as buffer preparation as the priority for follow-up.

## v0.2.0 candidate desktop checks

Build `b248e96` completed all twelve 4,200-frame classroom replays on Windows 11 with an RTX 4080 and NVIDIA 621.47. Each preset used the same copied checkpoint with page tracking off and on. Both pipeline caches were off. The 01.00 pairs ran off first and the 01.01 pairs ran on first. Timings cover frames 3530–4110. Stereo captures at frame 4130 matched the intended scene.

| US version | Preset | Median off → on | p95 off → on |
| --- | --- | --- | --- |
| 01.00 | Default | 18.69 → 18.36 ms | 22.28 → 21.50 ms |
| 01.01 | Default | 18.96 → 19.21 ms | 22.32 → 22.24 ms |
| 01.00 | Balanced | 19.64 → 18.52 ms | 23.60 → 22.33 ms |
| 01.01 | Balanced | 20.19 → 18.17 ms | 24.09 → 21.91 ms |
| 01.00 | Quality | 24.36 → 19.68 ms | 29.76 → 24.51 ms |
| 01.01 | Quality | 24.36 → 20.58 ms | 29.71 → 25.18 ms |

Build `66cc214` passed 422 launcher checks and completed cold and warm 4,200-frame replays with the Default preset on both US versions. Each cold run saved a 9,436,701-byte driver cache. Each warm run loaded its version-specific cache. This build enabled eligible shader depth copies for Default as well as Balanced and Quality. Logo skip stayed off. The local `v0.2.0-rc.2` ZIP and both headset test folders were verified against the executable digest in the build manifest.

**Coverage limit.** The twelve tracking runs and four cache runs used `resolution=game` and inherited `copy_gpu_buffers=1` from the launcher. The ZIP sets `resolution=2160` and `copy_gpu_buffers=0`. The differences were constant within each tracking pair. These runs cover candidate settings only. Follow-up Quality controls with the packaged buffer-copy setting reached the same classroom on both US versions.

## Performance experiments

| Change | Matched result | Interpretation |
| --- | --- | --- |
| Shader depth blits at Quality (`abcefc6`) | Wait associated with two large depth copies fell from 4.87 to 0.24 ms. Gameplay stayed near 43 FPS in that comparison. | This shortened a GPU wait. Other frame work still limits delivery. |
| Vulkan driver pipeline cache at Balanced (`ad3f8d9`) | An empty-to-warm relaunch reduced the longest stall in frames 3300–3450 from 515 ms to 346 ms. Steady timings stayed near 18 ms median and 25 ms p95. | Useful for repeated launches. Cache data is scoped to the game version, emulator build, GPU, and driver. |
| Keep page tracking across exact depth-image replacements, 01.00 Balanced | Early-room median fell from 20.62 to 18.03 ms. | Confirmed on the isolated experiment build `76dcb9a`. |
| Keep page tracking, 01.00 Quality | Early-room median fell from 24.24 to 20.76 ms and from 25.18 to 21.39 ms in reverse order. | Confirmed on `b7dcf05` and `76dcb9a`. |
| Keep page tracking, 01.00 Quality exterior | Heavy-window median fell from 46.21 to 42.60 ms and from 49.00 to 42.93 ms in reverse order. The p95 increased in the first pair and decreased in the second. | Confirmed on `261b24a` and `cb8ee35`. The headset still dropped frames outdoors. |

The early-room tracking comparisons used frames 3530–4620. The Quality exterior comparisons used frames 4317–4480, before captures at 4490 and 4570. The controls used the same executable and copied save as the enabled runs, with both pipeline caches, depth-image pool reuse, and the extra Quality reserve off. The exterior was about twice as draw-heavy as the earlier room. Original Balanced night replays consumed every input but stayed in the title menu, including a retry with longer waits. The Balanced and Quality runs contained byte-identical copies of the checkpoint. The missed Continue remains unexplained.

Version 0.2.0 enables exact-range tracking on all three supported US presets. It only transfers existing watchers for clean, fully tracked, single-sample replacements covering the identical guest-memory range. A retained watcher helps when that path occurs. Default has its own measurements and should not inherit the 200% or 300% speedup estimates.

### Renderer switches at Quality

On candidate `66cc214`, the 01.00 classroom ran at 300% with the candidate’s shader depth blits and page tracking, both pipeline caches off, and game-requested anisotropy. All five runs reached the classroom at frame 4130. The table gives desktop flip median and p95 in milliseconds over frames 3530–4110. The game version is US 01.00 except for the final control.

| Run order | Buffer copying | Depth-image pool | Median / p95 |
| --- | --- | --- | --- |
| Control | Off | Off | 20.30 / 24.46 |
| Buffer copying | On | Off | 19.74 / 24.15 |
| Pool | Off | On | 17.79 / 22.56 |
| Repeat control | Off | Off | 19.87 / 24.62 |
| 01.01 control | Off | Off | 19.80 / 24.45 |

The pool reused a 5760 × 3240 depth image and saved 2.08–2.51 ms at the median against the two 01.00 controls. The buffer-copy difference was close to control drift. This switch measurement does not cover Stefan’s associated synchronization and streaming changes.

The same build ran five 4,636-frame night replays at Quality on US 01.00 from copies of the original night checkpoint, with logo skip matching the recording. The frames at 4490 and 4570 show the exterior arches in every run. The combined run reached the same exterior with a different view at those frames. Timings cover frames 4317–4480, before the image dumps.

| Run order | Buffer copying | Depth-image pool | Median / p95 (ms) | Frames over 50 ms |
| --- | --- | --- | --- | --- |
| Control | Off | Off | 39.08 / 45.84 | 0 |
| Pool | Off | On | 38.41 / 43.38 | 0 |
| Combined | On | On | 37.95 / 43.08 | 0 |
| Buffer copying | On | Off | 39.86 / 45.41 | 1 |
| Repeat control | Off | Off | 41.00 / 46.27 | 4 |

Pool reuse improved the exterior p95 by 2.46–2.89 ms against the controls. Both switches were active together. The combined result was within 0.46 ms of the pool-only median with a different view, so an added benefit remains unverified.

The Quality-only launcher default was tested in the isolated build `dc3c211` on the same RTX 4080 and NVIDIA 621.47 driver. The pool-on runs used the launcher default and the off runs used the explicit override. Both pipeline caches and GPU buffer copying were off. The trials used the same frame windows as above.

| Route | Order | Median off → on | p95 off → on |
| --- | --- | --- | --- |
| US 01.00 night exterior | On → off | 40.72 → 38.58 ms | 49.70 → 45.67 ms |
| US 01.00 classroom | On → off | 20.42 → 18.27 ms | 25.78 → 24.24 ms |
| US 01.01 classroom | Off → on | 20.13 → 18.27 ms | 25.59 → 23.43 ms |

Both classroom pairs showed the same scene, and all enabled runs reused a 5760 × 3240 depth image. The night pair showed the same exterior with a different view. Intervals over 50 ms fell from eight to four in that window. Version 0.2.0 enables reuse by default at Quality only (`42d09b9`). The 256 MiB limit applies to idle Vulkan images. Sustained headset pacing remains open.

### Quality night exterior after v0.2.0

The frame-only `dc3c211` run above and two subsequent isolated profiles used US 01.00, RTX 4080, NVIDIA 621.47, Quality, the same 4,636-frame night route and checkpoint, logo skip, image reuse and the 1 GiB guest reserve. Both pipeline caches and GPU buffer copying were off. Stereo captures show the exterior at 4490 and 4570. Timings use 164 consecutive intervals ending at frames 4317–4480.

| Run order | Flip median / p95 (ms) | Handover median (ms) |
| --- | --- | --- |
| `dc3c211` frame-only | 38.58 / 45.67 | 38.67 |
| `c3f8c66` v0.2.0 renderer with call timers | 41.25 / 48.49 | 41.37 |
| `cbc3482` additional buffer and texture timers from `8cd99db` | 40.19 / 47.04 | 40.14 |

The longest frame-only flip interval was 61.33 ms at frame 4338. The handover interval for that frame was already 59.14 ms. Use the frame-only pass for pacing comparisons.

The profiler reported roughly once per second. These CPU wall times can overlap. In `c3f8c66`, the main reports showed about 16–19 ms per frame for resource binding, 4–5 ms for vertex buffers, 3.5–3.8 ms for pipeline lookup and 2 ms for the instrumented Vulkan calls. The report crossing frame 4480 measured 13.25 ms for resource binding.

In `cbc3482`, the six reports logged just before flips 4338 through 4466 showed interval averages of 12.06–14.85 ms per frame for buffers and 3.29–4.11 ms for textures. The next report crossed the end of the window and included frame 4490, averaging 9.90 and 2.57 ms. Both scopes are inside resource binding. Actual descriptor submission happens later. The measurements identify a large CPU cost without establishing a possible frame-time saving or the extra cost of Quality over Balanced.

### Resource buffer measurements

On December 17, 2026, isolated experiment `1c4e38f` added timers to `408ecc2`. Both Windows builds passed 426 launcher checks. The experiment repeated the US 01.00 Quality night setup above on the same RTX 4080 and NVIDIA 621.47 after compilation finished. The settings files matched the earlier profiles byte for byte. All three 4,636-frame passes reached the exterior arches in both eyes at 4490 and 4570, with some camera variation.

| Run order, frames 4317–4480 | Flip median / p95 | Handover median | Flips over 50 ms |
| --- | ---: | ---: | ---: |
| Frame-only | 37.76 / 44.68 ms | 37.59 ms | 0 |
| Sampled profile | 40.13 / 45.39 ms | 40.17 ms | 1 |
| Frame-only repeat | 39.22 / 43.75 ms | 39.40 ms | 1 |

The GPU command thread accumulated CPU wall time in four 41-frame groups, ending each frame at the successful HMD submission for that replay ID. It sampled about one in sixteen calls to `BindBuffers` and timed a disjoint group at the outer scope only. Each inner timer pauses its parent. Estimates scale sampled work by the ratio of total to sampled stage calls within each group. Of 381,889 sampled descriptors, 318,431 took the first-pass stream shortcut.

| Operation | Instrumented estimate per frame |
| --- | ---: |
| Sparse guest reads and copies, including mapping checks | 10.28 ms |
| Guest range validation (`ClampRangeSize`) | 4.90 ms |
| GPU modification queries and buffer lookup | 1.31 + 0.16 ms |
| Stream setup and commit, excluding sparse copies and waits | 1.20 ms |
| Synchronization and barrier preparation | 0.61 + 0.17 ms |
| Descriptor preparation | 1.63 ms |
| Remaining acquisition and other stage work | 1.63 + 2.13 ms |

Descriptor submission across buffers and textures took a separate 1.48 ms. No DMA synchronization was recorded. Sampled stream waits and staging overhead each averaged under 0.01 ms. **Probe cost is substantial.** The detailed buckets scale to 24.00 ms against 13.40 ms for the outer-only sample. Use the ranking to select a follow-up, and use frame-only runs to judge pacing.

The follow-up experiment `43b4c32` timed only `MemoryManager::CopySparseMemory` and `ClampRangeSize` on about one in 32 stages. The same setup, frame range and stereo checkpoints reproduced the exterior. Flip median / p95 was 38.32 / 43.23 ms and handover median was 38.33 ms. The detailed total fell to 16.39 ms against 13.18 ms for the outer-only sample.

Sparse copies ranked first again at 9.55 ms per frame (about 31,239 calls and 34.1 MB), followed by range checks at 3.78 ms (about 37,439 calls). Subtracting the measured empty interval of 22.8 ns per call gives rough estimates of 8.84 and 2.93 ms. This correction cannot remove all probe overhead. Both experiments are local only. Neither changes renderer behavior.

Next, separate mapping and lock costs from actual copying in `src/src/core/memory.cpp`. Preserve gap zero-fill, adjacent mappings and concurrent mapping changes. Check any candidate against frame-only controls and both eye captures before drawing performance conclusions.

Isolated profiler `6f5b19e` continues from `43b4c32`. It reused the US 01.00 Quality night setup above. In frames 4317–4480, it estimated 30,684 calls and 33.46 MB copied per frame. The exclusive buckets per frame were 2.22 ms acquiring the shared lock, 1.72 ms finding the initial VMA, 1.40 ms copying bytes, 5.54 ms releasing the lock, and 2.38 ms in remaining sparse work. No gap fills were sampled. Each bucket includes probe cost, with a 23.1 ns empty interval. The extra probes raised the estimated sparse cost from about 9.55 to 13.26 ms, so use this breakdown to rank work.

Isolated experiment `4983984` uses one map lookup and directly handles requests that fit in a single VMA. It holds the same shared lock through the copy or zero fill and retains the multi-VMA traversal. A host test exercised guard pages, adjacent VMAs, gaps, range boundaries, and concurrent map removal. AddressSanitizer and UndefinedBehaviorSanitizer passed in that harness with leak detection disabled. A synthetic Linux benchmark saved about 8–12 ns per copy at a fixed 1,120-byte size.

| Frame-only order at `4983984` | Median / p95 | Flips over 50 ms |
| --- | ---: | ---: |
| Lookup off | 42.06 / 51.40 ms | 11 |
| Lookup on | 38.26 / 45.28 ms | 4 |
| Lookup on | 39.56 / 45.21 ms | 0 |
| Lookup off | 39.04 / 49.64 ms | 6 |

Both orders reached the exterior in both eyes at 4490 and 4570. The first pair showed matching views. The final control showed a different view of the same arches. Median improved in one pair and increased slightly in the reverse pair. The p95 improved in both. The lookup change remains experimental.

Isolated experiment `4952d06` skipped the last reader's notification when no writers were waiting for the guest VMA mutex. Writers still wait for all readers, and writer unlock continues waking readers. Host checks covered timed and untimed waits, reader priority, and concurrent guest remapping with guard pages. The Windows build passed 426 launcher checks. The four frame-only replays used the same US 01.00 Quality night setup, driver, and frame window.

| Frame-only order at `4952d06` | Median / p95 | Flips over 50 ms |
| --- | ---: | ---: |
| Skip wakeup on | 41.00 / 47.59 ms | 4 |
| Skip wakeup off | 40.75 / 48.31 ms | 7 |
| Skip wakeup off | 38.40 / 47.51 ms | 7 |
| Skip wakeup on | 39.65 / 48.53 ms | 4 |

Both settings reached the same exterior. The two enabled runs matched one camera view, and the two controls matched another. Earlier stock controls reproduced both views, so this variation predates the lock change. The median increased in both orders and the p95 changed in opposite directions. The difference in counts over 50 ms is inconclusive with the view mismatch. Keep the wakeup change isolated. Stabilize the exterior viewpoint or require matching frame evidence before using this route for smaller performance comparisons.

### Fixed-view night exterior

Experiment `ab10751` replayed the original Quality night inputs through frame 4490, then held that pose with zero device velocities and released buttons through 4820. It used the same US 01.00 checkpoint, RTX 4080 with NVIDIA 621.47, Quality settings, logo skip, image reuse, and guest reserve. Both pipeline caches and GPU buffer copying were off.

Both runs reached the same view in both eyes at frames 4530 and 4750. The 164 frame-only intervals ending at 4581–4744 measured 34.89 / 37.37 and 33.99 / 37.24 ms median / p95. This is a new stationary workload. Its timings have their own baseline. Use the same held view and compare both captures when evaluating a renderer change.

Isolated Windows build `f4a55ca` ran the single-lookup path first and its control second with the same settings, checkpoint, and frame window. Both stereo checkpoints matched visually. The candidate measured 36.11 / 46.22 ms median / p95 with three intervals over 50 ms. The control measured 33.65 / 36.31 ms with zero over 50 ms. This pair used one run order and cannot isolate a regression. The earlier comparisons also gave mixed medians, so the lookup shortcut stays experimental. The last-reader wakeup shortcut also stays experimental.

### Repeated buffer preparation

On December 18, isolated Windows build `d350321` ran a frame-only control followed by a counter pass on the same US 01.00 fixed exterior with logo skip, Quality, `resolution=game`, the image pool and guest reserve enabled, and both pipeline caches and GPU buffer copying off. Both completed 4,820 frames and showed the same exterior in both eyes at 4530 and 4750. The control measured 34.58 / 37.03 ms median / p95. Measure performance changes against frame-only controls.

The probe sampled 28,958 of 468,056 draw or dispatch resource bindings over frames 4581–4744. Within each binding, 68,300 of 340,437 read-only range validations (20.1%) repeated the exact address and requested length. For actual CPU uploads to the stream buffer, 65,814 of 282,876 calls (23.3%) repeated the address, length and storage versus uniform path. These accounted for 35.2% of the sampled uploaded bytes. The counter records matching addresses. Any reuse would need to account for intervening writes, remaps, uniform padding and Vulkan stream lifetime.

Follow-up `ffb8234` completed the same route with matching stereo captures and reproduced the draw-wide rates. Within a single shader stage, 7,487 of 340,610 validations (2.2%) and 4,991 of 283,012 uploads (1.8%) repeated, accounting for 2.7% of uploaded bytes. Most of the opportunity is between stages of the same draw. The same 164 frames included 10,660 direct compute dispatches with a valid pipeline, of which zero had an empty group dimension. Stefan’s zero-group guard therefore has no work to remove in this window.

Isolated probe `0bc79e0` compared the bytes already uploaded for 61,792 cross-stage repeats, including uniform padding, on the same Quality route and frame window. Both stereo checkpoints matched. All compared contents matched their first upload. The global guest mapping generation changed or was unstable during 454 comparisons. No repeated range overlapped a recorded writable buffer, storage image, color, depth or stencil range. The conservative filter excluded 61,777 comparisons for unresolved writes such as attachment metadata or DMA, leaving 15 comparisons clear of recorded blockers. Instrumentation raised the median to 127.47 ms and changes the conditions in which writes can race. The byte matches establish an observation in this run. They leave content reuse and asynchronous guest write visibility unverified.

### Mapped range cache trial

Isolated `f6a89a8` used the existing generation-checked guest validation cache to remember positive containment within one mapped VMA. Guest byte copies continued validating and reading under their normal shared lock. A Linux host harness passed boundary, overflow, owner, and concurrent invalidation checks under AddressSanitizer and UndefinedBehaviorSanitizer. These checks cover the cache helper.

The off → on Windows pair used the same US 01.00 Quality fixed exterior, checkpoint, driver, and settings as above. Both 4,820-frame passes reached the exterior. Frame-only median / p95 was 33.99 / 37.76 ms off and 30.52 / 33.48 ms on. The camera angles differed at both stereo checkpoints. The enabled run averaged about 138 fewer draws per frame near the measurement window, so the pair cannot establish a frame-time gain. The attempted reverse order at `1021b87` used the same renderer source and crashed in `nvoglv64.dll` at replay frame 3539 with the cache enabled. It ended before the control started. The cache remains experimental and the driver crash cause is unconfirmed.

Validation mode at `5d653dc` checked proposed hits against the mapped VMA under the lock when the mapping generation remained the same. It always returned the original calculation. All 4,820 frames completed with no mismatch or crash, and both stereo checkpoints matched the off pass. This covered validation mode only. The following runs measured the enabled path.

Isolated build `532fa72` left the cache off through the first exterior capture, then switched within each 4,820-frame run. The two runs used off → on → on → off and on → off → off → on over frames 4581–4744. The comparison omits the first five intervals per 41-frame block, leaving 72 intervals per cache state in each run. Both stereo views stayed fixed within each run. The runs landed at different camera angles before the first switch, while the cache was still off in both.

| Run order | Flip median / p95 off → on | Handover median off → on |
| --- | ---: | ---: |
| Off → on → on → off | 31.99 / 33.48 → 30.60 / 33.09 ms | 31.91 → 30.74 ms |
| On → off → off → on | 33.61 / 35.05 → 32.15 / 33.93 ms | 33.64 → 32.26 ms |

The cache saved about 1.4 ms at the median in both fixed views. Both runs completed without a crash. This measures a gain in the stationary exterior. The earlier driver crash preceded this activation window, so these runs could not test that failure.

A same-build off → on retest left the selected state active from startup. Both passes completed the route, including the frame that had crashed, and both stereo checkpoints matched across passes. In frames 4581–4744 the median / p95 went from 33.77 / 35.59 ms to 32.60 / 34.54 ms. The earlier crash did not recur in this pair. See [RC2 checks](#v021-release-candidate) for subsequent headset and Balanced coverage.

Balanced build `7147e11` used the same US 01.00 night checkpoint and the verified logos-shown menu prefix, then held the exterior pose from frame 5634 through 5964. Both caches and GPU buffer copying were off, and the Quality pool and reserve were inactive. Both gate orders finished, and stereo views were stationary at frames 5674 and 5894 within each run. As in the Quality test, each run settled at a different camera angle before its first switch. Cache phases covered frames 5725–5888, with 72 intervals per cache state after dropping the first five per 41-frame block.

| Balanced run order | Flip median / p95 off → on | Handover median off → on |
| --- | ---: | ---: |
| Off → on → on → off | 31.79 / 34.13 → 30.12 / 33.13 ms | 31.93 → 30.03 ms |
| On → off → off → on | 34.18 / 37.97 → 32.89 / 36.38 ms | 34.15 → 32.87 ms |

Balanced saved 1.29–1.67 ms at the median in this workload. These were desktop runs with activation limited to the stationary exterior.

With the cache active from startup, `b1d118d` completed the separate 4,200-frame Balanced classroom replay and reached the classroom at 4130. The item-inspection route finished in both cache states at `41f756c`, but the captures were dark after the pickup. Those runs omitted the recorded view reset. With that notification restored at frame 4821, build `e6d967c` completed both 5,003-frame passes. The inspection panel appeared in both eyes at 4910 and 4980 with the cache off and on. These replays cover startup, the classroom, and item inspection. Sustained headset play is still open.

On December 22, the isolated `e6d967c` headset trial ran US 01.00 at Balanced from the copied night checkpoint on the Valve Index and RTX 4080. The OpenXR session reached focused, and the log confirms 200% render scale, logo skip, and the mapped range cache active from startup. The tester reported that it looked and felt normal. The run lasted 1 minute 36 seconds, included roughly 40 seconds under gameplay load, and exited normally. It wrote an 11,938,681-byte Vulkan driver cache. The busiest five-second report near the end averaged 23.9 rendered FPS. This is a short live smoke check without a matched cache-off run.

A separate US 01.01 desktop smoke check at `ea05769` completed all 4,200 frames at Balanced with the mapped range cache active from startup. Both pipeline caches and GPU buffer copying were off. Both eyes showed the same opening-room viewpoint as the published ZIP check at 4130. This covers startup on the updated game. Longer play and chapter progression with the candidate remain open.

## Loading screen experiments

**Status.** The 9 m panel is in the launcher. Everything below was tested separately from RC2. The diagnostic commits are local identifiers and may be absent from a clone. No game assets, saves, overlays or raw traces are required to read these findings. Use a separate game copy and a copied checkpoint for any reproduction.

### What draws the image

- **Depth.** In `src/src/core/vr/openxr_host.cpp`, search for `panel.pose.position.z`. OpenXR shows one half of a finished side-by-side image to both eyes. Increasing the distance also increases the physical width and height in proportion. This changes perceived depth while preserving angular size and pixel count.
- **Stars.** The US 01.00 loading clock actor `o2070_LoadingClock_BP` references both `Sfx/particle/16010_NowLoadingWatch_OverAllEffect` and `16011_NowLoadingWatch_OverAllEffect_Reverse`. Their materials reference `Sfx/tex/flare` (128 × 128) and `Sfx/tex/flare_soft` (256 × 256). The point sizes observed below make larger texture files a low priority. A global material edit could affect unrelated scenes.
- **Clock and date.** The shared level `Maps/Master/m00/m00_90_00_00_PL` references the clock actor and `NowLoadingFront_BP`. The clock already uses a skeletal mesh. `NowLoadingFrontWidget` references text blocks, `MgsFont_Caption` and a separate second-hand icon. A single background replacement cannot improve all three. Other loading variants and game versions may use different paths.

### Visual trials

US 01.00, RTX 4080, NVIDIA 621.47, Quality at 300%, 75% output unless stated, 60 FPS cap, 8x MSAA limit, logo skip, mapped range reuse, depth image reuse and Vulkan driver cache on. Serialized preload and GPU buffer copying were off.

1. **Headset output.** SteamVR build `2d8f51a` used stage `15_20` and identical 11,002,409-byte cache seeds. Normal 2160 × 2432 per eye ran first, then 2880 × 3248 on panels only. Both returned to normal gameplay output. The tester saw at most a slight improvement. From accepted panel to first successful stereo submission, pre-menu took 10.846 and 10.840 s, Continue 23.049 and 22.625 s. Leave the swapchain alone.
2. **Widget canvas.** Desktop build `2f2d815` used the first 3,700 inputs of the Quality night recording from a copy of stage `15_20` with a 10,492,462-byte driver cache seed. After a normal signal trace, changing only DrawSize from 1920 × 1200 to 3840 × 2400 removed the usual rise in 1920 × 1200 target binds during Continue. The date and time looked unchanged. Mean absolute green-channel differences in the 5760 × 3240 left capture at x 1080–1709, y 1920–2089 were 0.012, 0.115 and 0.280 on a 0–255 scale at frames 2000, 2350 and 2610. Capture schedules and profiling differed. A new trial needs higher glyph rasterization density at the same apparent size, including both date positions during animation.
3. **Particle size.** The same desktop build, route and seed ran a fresh control followed by a local 1.6× particle size trial. Only the first two components of the five GPU emitters’ `MiscScale` and three present `MiscBias` vectors changed in effect 16010. This scales the rendered points without replacing the texture. Captures were at 640, 760, 880, 2350 and 3400. Both replays completed and preserved the copied saves.

At frame 760, count eight-connected regions with blue above 16 in the left half of the 5760 × 3240 left capture, excluding the top 80 rows. Both runs had 260 regions. Median bounding boxes grew from 3 × 3 to 4 × 4 pixels. At blue above 128, total bright pixels rose from 244 to 946. At frame 880 the lower threshold gave 360 and 361 regions respectively. At 2350, stars beside the clock also grew. These snapshots establish a shared effect and increased brightness. They cannot establish reduced flicker, sharper lettering or improved headset comfort.

### Where loading time goes

To reproduce the timing probe, timestamp transitions of `hmd_frame.is_2d_sbs` at entry to `Presenter::PrepareHmdFrame` in `src/src/video_core/renderer_vulkan/vk_presenter.cpp`. Use the monotonic flip clock and frame ID. Measure from the first 2D frame to the next stereo frame. Sample cumulative guest file reads every 30 frames and at transitions. Read durations on different threads can overlap. A return to stereo can precede a visible scene, so check the captures as well. Desktop and headset endpoints differ.

The following desktop pairs used the same `2f2d815` setup and seeded cache as the widget trial. Each changed both `s.AsyncLoadingTimeLimit` and `s.LevelStreamingActorsUpdateTimeLimit` in the isolated game copy, then restored normal settings for the control. The generated engine configuration confirmed the requests. Both runs in the first pair captured frame 3400. The second pair also captured 2610 and 2730.

| Run order | Pre-menu intervals | Continue frames | Continue intervals | Continue seconds |
| --- | ---: | --- | ---: | ---: |
| 8 ms | 627 | 1552–2809 | 1257 | 23.869 |
| Normal | 627 | 1553–2810 | 1257 | 24.192 |
| 2 ms | 626 | 1552–3362 | 1810 | 31.945 |
| Normal | 626 | 1552–2810 | 1258 | 23.733 |

At 8 ms, bulk reads ended roughly four seconds earlier with no change in interval count. At 2 ms the panel lasted longer and both eyes were still black at 3400. A separate 2 ms signal trace showed the exterior by 3680. Both normal controls needed separate checks after their wrappers exited. Completion logs, captures, cache writes and copied saves were verified. The timing is consistent with both scripted waits and a loading dependency. A quiet file trace cannot identify the last readiness event.

**Shader stalls.** The normal signal trace spanned Continue frames 1550–2809. Over the final 60 flip intervals (3.624 s), GPU command processor shader and graphics pipeline spans covered 1.065 s after merging overlaps. Within 969 ms of shader compilation, 859 ms went into translation, including 322 ms for SSA preparation and rewrite and 240 ms for early IR passes. The largest flip gap ended at 2786 and lasted 930 ms. Use [compile trace analysis](../vr-replay.md#attribute-the-baseline-hitch) with `--start-frame 1551 --end-frame 2809` for that gap. The slower streaming trace had only 137 shader modules in its final 60 intervals versus 545 normally. Compare matching shader inputs and viewpoints before attributing changes to compilation. See the [earlier trials](#earlier-experiments) before revisiting SSA.

### One-second delay trial

The loading level's event graph contains a literal 2.0 s `Delay` near `CheckLoadingType` as well as separate fade-related delays. For the timing trials, the only level change was the literal duration in a temporary local override of `m00_90_00_00_PL`. The two particle trials used the effect settings described above. No playback rate, sound file, fade configuration or readiness check was edited. Do not assume that this wait is disposable or that it controls every transition.

Run order below includes the particle comparison above. Each run used `2f2d815`, the same 3,700 inputs, copied stage `15_20`, cache seed and five capture frames. Each completed with unchanged copied saves. The last capture showed the snowy exterior. The last column uses flip timestamps from Continue through 60 intervals before the first stereo frame, excluding the variable burst of compilation near the end.

| Local condition | Opening frames | Seconds | Continue frames | Seconds | Continue excluding last 60 intervals (s) |
| --- | --- | ---: | --- | ---: | ---: |
| Original, 2 s | 444–1070 | 10.842 | 1552–2811 | 24.618 | 20.118 |
| Larger particles, 2 s | 441–1067 | 10.850 | 1552–2813 | 24.091 | 20.121 |
| Original particles, 2.5 s | 442–1098 | 11.359 | 1552–2843 | 24.126 | 20.650 |
| Original particles, 1 s | 442–1009 | 9.835 | 1552–2751 | 23.314 | 19.138 |
| Larger particles, 1 s | 441–1006 | 9.809 | 1553–2752 | 22.986 | 19.124 |

Adding half a second added 30 opening and 32 Continue intervals. Reducing the delay by one second removed 59 and 60 intervals respectively. The longer setting still had a shorter total Continue time than the control, illustrating why a single wall-time comparison can mislead. Budget about one second per observed panel on this route. This does not show faster asset loading.

### Larger particles and shorter waits

Two private headset trials ran in order on RC2 `3b078bd`, US 01.00, stage `16_10`, Quality, RTX 4080, NVIDIA 621.47, 9 m panel, 8x MSAA limit, logo skip, 75% output and identical 13,815,571-byte driver cache seeds. A used the original settings. B used 1.6× particle size and the 1 s delay. Both reached OpenXR focus and saved the driver cache on exit. The player preferred B and described the transition as smoother. Both variables changed together. Periodic headset reports span multiple scenes and cannot establish a frame pacing gain.

**Texture scope.** The two flare materials are also referenced by `Sfx/particle/02020_ConversationSpirit_Loop`. A global texture substitution can change other scenes. For custom artwork, isolate the material reference in the loading effect first and check the new sprite at its final pixel footprint. The 128 × 128 flare is stored as PF_DXT5 and the 256 × 256 soft flare as PF_DXT1 in the US 01.00 copy. No texture replacement was tested.

December 23 follow-up in the separate desktop build `2f2d815` used the same US 01.00 Quality setup, RTX 4080, NVIDIA 621.47, 10,492,462-byte seed, stage `15_20`, 3,700 inputs and five captures as the one-second trial. One pass per condition ran in the order shown. All three reached the snowy exterior at frame 3400 and preserved the copied saves. Durations use 2D entry to stereo. The last column stops 60 flips before stereo.

| Test | Size and wait | Opening frames | Seconds | Continue frames | Seconds | Continue excluding last 60 intervals (s) |
| --- | --- | --- | ---: | --- | ---: | ---: |
| B repeat | 1.6×, 1 s | 442–1007 | 9.801 | 1552–2752 | 22.875 | 19.108 |
| C | 2.2×, 1 s | 440–1007 | 9.827 | 1551–2752 | 22.893 | 19.132 |
| D | 2.2×, 0.5 s | 440–977 | 9.309 | 1551–2722 | 22.987 | 18.630 |

At frame 760, the same blue threshold of 16 gave median 4 × 4 points in B and 5 × 5 in C. Pixels above 128 increased from 724 to 1,445. Opening flip p95 was 18.26 and 18.34 ms respectively. Check glare before choosing a larger size. D removed 30 intervals from each panel relative to C, but the variable final stall offset the gain on Continue. Time from Continue through 120 flips after stereo was 25.085 s in C and 25.410 s in D. These single passes cannot establish a consistent end-to-end benefit.

The tester ran C then D on RC2 `3b078bd` using separate US 01.00 Quality copies of stage `16_10`, RTX 4080, NVIDIA 621.47, 75% output, 8x MSAA limit, logo skip, 9 m panel and matching 13,815,571-byte cache seeds. Both logs confirm OpenXR focus and cache writes. The tester preferred D’s shorter wait, heard no audio issue and had no clear preference between the two particle sizes. These sessions used temporary lab overlays, separate from the stock RC2 settings.

### Loading overlay prototype

**Local v0.3.0 exploration, outside the v0.2.1 release.** From a source checkout, use a separate US 01.00 or fully merged 01.01 game copy with no sibling update or mod folder, a copied save and a trusted locally installed 64-bit Oodle DLL. Close the game before changing settings. Example for the half-second wait with both directions at 2.2×, using Windows PowerShell with Python 3.

```powershell
py -3 .\tools\vr\make-loading-overlay.py --game .\games\CUSA11919 --oodle "C:\path\to\oo2core_6_win64.dll" --size 2.2 --past-size 2.2 --wait 0.5
```

Use `--size` for opening and future particles, `--past-size` for reverse particles and `--wait` for the shared scripted wait. Omitted options retain the original behavior. Earlier commands that specify only `--size` still leave the reverse effect alone. Particle choices are `1.6` and `2.2`, delay choices are `1` and `0.5` seconds. The generator verifies the tested game metadata and requested entries. It creates a sibling folder named after the game folder with `-mods` appended. Every launcher using that game path will see those files. To revert or run another trial, move the generated folder aside before the next launch. Keep generated files private. No game archive needs editing.

The diagnostic build `2f2d815` found both files through the existing mod directory lookup. Using the same US 01.00 desktop route and seed as the B–D comparison, the 1.6× and 0.5 s combination measured 9.342 s at frames 441–980 and 22.531 s at 1553–2723. Frame 760 showed 4 × 4 median points. Frame 3400 showed the snowy exterior. The copied save matched after 3,700 inputs. Separately, all size and wait combinations matched the earlier individual files byte for byte where enabled. The logo generator retained its original output. The first prototype refused an existing mod folder and only accepted US 01.00.

#### Past and future particles

On December 23, two desktop runs from the published v0.2.1 ZIP (`cb6caba`) used private overlays, US 01.00, a copied stage `16_20` save, RTX 4080, NVIDIA 621.47, Quality 300%, 100% output setting, 8× MSAA limit, 60 FPS cap and logo skip. Each fresh extraction started without a saved Vulkan driver cache. OS and vendor caches were uncontrolled. Both ran the same 3,700 inputs through Continue into the library and preserved the copied save. D ran first (2.2× opening and future, 0.5 s wait). The next run also applied 2.2× to effect 16011.

At frame 2350 the median width of gold points rose from 2 to 4 pixels (133 and 138 regions). At frame 760 the opening median was 5 pixels in both. Use the first 2880 columns of the 5760 × 3240 left source, rows 0–1879, excluding columns 1050–1789. Count eight-connected regions with red above 50 and both dimensions at most 30 pixels. This measures a different threshold from the earlier blue comparison. Runtime benefit and headset readability remain unmeasured.

The three files from `--size 2.2 --past-size 2.2 --wait 0.5` matched the replay files byte for byte from both US copies. Unit tests cover the 27 combinations. A 01.01 reverse transition still needs a play check.

#### Clock and date density

The loading mesh `o2070` references the same `i0500_Inst` body material as the item model `i0500`. The two meshes reference different glass materials. The loading glass `i0500_glass` references 2048 × 2048 color, mask, normal and roughness maps. The 256 × 256 flare does not determine dial detail. Texture dimensions alone cannot establish the resolution of the face in the rendered image. Leave shared materials alone.

The desktop trials below used the same US 01.00 stage, ZIP, hardware, settings, cache policy and 3,700 inputs as the two-color run above. Both effects stayed at 2.2× and the wait at 0.5 s. Capture source frames 1900, 2100, 2350 and 2600 plus frame 3400 after the panel. `Presenter::PrepareHmdFrame` reads back the source before final headset composition. `openxr_host.cpp` uses half the swapchain width and the full height on one panel visible to both eyes. Desktop captures cannot verify headset sharpness.

1. In a separate lab overlay, change `NowLoadingFront_BP` DrawSize to 3840 × 2400 and halve the front actor root scale in `m00_90_00_00_PL` from 0.05 to 0.025. Double the canvas slot offsets and dimensions in `NowLoadingFrontWidget`, including both copies of the layout. Set the ten text block font sizes explicitly to 48. Frame 1900 shifted the date by about 355 source pixels.
2. Repeat the two-color control with unchanged typography. Scaling only the horizontal position keys and tangents in the 20 transform sections in the next trial left the same offset.
3. In the final trial scale the corresponding 20 compiled curve copies as well. Keep key times, other transform channels and audio unchanged. All four runs completed and preserved the copied saves. At frame 2350 the two time labels occupied x 720–986 and 1247–1512 in the control, 718–987 and 1245–1514 in the final trial. Count columns with at least 11 green values above 105 in rows 2010–2079 of the left half, grouping gaps up to 40 columns and ignoring groups of 20 columns or fewer.

In rows 1915–2086 of that half, keep eight-connected regions larger than 120 pixels with green above 75. At frame 2350 mean green in the selection rose from 135.0 to 150.5 on a 0–255 scale. Mean green gradient magnitude (central differences) fell from 51.3 to 48.4. This threshold can include particles and ornamentation. The result supports a brightness change. It leaves perceived sharpness open.

This lab overlay modifies the same level as the wait setting. A future generator must compose the two changes before packing. It also needs separate verification of the larger widget package. The particle tool only handles single-block entries.

#### Empty Vulkan driver cache comparison

The two US copies had identical effect and level entries, including their export data. After verifying both pairs of hashes, a trial accepted the merged 01.01 metadata as well. These four desktop runs used diagnostic `2f2d815` in the order shown, RTX 4080, NVIDIA 621.47, Quality at 300%, 75% output, 8x MSAA limit, logo skip, mapped range reuse and fresh user folders with no saved Vulkan driver cache. The OS and vendor caches were not cleared. Each run replayed the same 3,700 inputs from a copy of the US 01.00 stage `15_20` save and preserved the copied files. Frame 3400 showed the snowy exterior in each run.

| US build and condition | Opening frames | Seconds | Continue frames | Seconds | Continue through 120 more flips (s) |
| --- | --- | ---: | --- | ---: | ---: |
| 01.00 original | 441–1066 | 11.009 | 1551–2809 | 24.377 | 26.657 |
| 01.00 D | 441–978 | 9.526 | 1550–2718 | 22.612 | 24.960 |
| 01.01 original | 442–1068 | 11.002 | 1550–2810 | 24.870 | 27.287 |
| 01.01 D | 443–977 | 9.535 | 1551–2719 | 22.961 | 25.468 |

D used 2.2× particles and a 0.5 s wait. The original ran first in both pairs, and the final stalls vary. The observed reduction persisted 120 flips beyond stereo. These runs do not establish when the player first gains control or validate new chapter saves.

A subsequent US 01.00 stress replay used D with both streaming budgets reduced to 2 ms and the earlier 10,492,462-byte driver cache seed. With the same desktop build, hardware and route, pre-menu ran from frame 441 to 979 (9.368 s) and Continue from 1551 to 3429 (31.904 s). Frame 3680 showed the snowy exterior. The copied save still matched. A shorter scripted delay did not prevent the panel extending under slower streaming. Do not promise a fixed saving.

**Open questions after the snow route.** Test a chapter transition and reload in the headset, especially on 01.01. Verify tick, fades and the first visible interactive scene. For a larger reduction, timestamp the last level-ready event and animation completion against the first interactive frame. The level references `IsLevelVisible` through `IsAllLoadingLevelLoading` and also checks `IsAnimEnd`. The exact order of completion is unmeasured.

#### Does the date animation hold up Continue?

Yes on the US 01.00 stage `16_20` library replay. The level delay and the date animation are separate. The [earlier delay test](#one-second-delay-trial) varied the literal near `CheckLoadingType`. All five runs below kept that delay at 0.5 s, the original text layout, both particle sizes at 2.2× and the usual playback rate. They used separate game and save copies, without editing audio, fade settings or level readiness logic.

December 28, 2026. Private diagnostic build `2f2d815` (ZIP SHA-256 `ea85484cf312c6ae4f402ea979509125d2088330c4f845ed338bf95283798612`), RTX 4080, NVIDIA 621.47, Quality 300%, 75% output target, 8× MSAA limit, 60 FPS cap, logo skip, mapped range reuse and depth reuse. Each desktop extraction started without a saved Vulkan driver cache. OS and vendor caches were uncontrolled. Replay the first 3,700 inputs of the Quality night recording from the library checkpoint. Time by flip timestamps from 2D entry to stereo, also stopping 60 intervals earlier to reduce the effect of variable stalls. Runs are in order within each table.

First, change only the four 11 s playback upper bounds in `NowLoadingFrontWidget` to 12 s. Keep all keys in place. Capture frames 2350, 2600, 2850, 3400 and 3680.

| Playback end | Opening frames | Continue frames | Continue (s) | Excluding last 60 (s) |
| --- | --- | --- | ---: | ---: |
| 11 s | 439–975 | 1552–2732 | 21.348 | 18.787 |
| 12 s | 439–974 | 1550–2794 | 22.067 | 19.764 |

An extra second added 64 Continue intervals and removed one opening interval. In both runs frame 2850 was dark despite stereo output. The 11 s control recorded another 434 MB in the first 240 flips after stereo versus 112 MB in the earlier snowy exterior control (1553–2810). This prompted a second streaming test on the library route.

For the second batch, shorten the hold between the 7 s color key and the 9.5 s horizontal movement. Move the 9.5 and 11 s key times to 8 and 9.5 s respectively, including compiled copies and corresponding section and playback bounds. Preserve the final 1.5 s movement duration. Compare against original widget timing and then try the short version with both streaming budgets at 8 ms. Capture 2350, 2510, 2850, every 60 frames from 2970 to 3450, 3550 and 3680.

| Condition | Continue frames | Continue (s) | Excluding last 60 (s) | MB read in next 240 flips | Flip p95 over next 400 (ms) |
| --- | --- | ---: | ---: | ---: | ---: |
| Short hold | 1550–2638 | 20.205 | 17.215 | 413.8 | 24.77 |
| Original hold | 1552–2731 | 21.364 | 18.752 | 433.0 | 24.15 |
| Short hold with 8 ms budgets | 1552–2639 | 19.894 | 17.232 | 422.2 | 24.96 |

The shorter hold removed 91 intervals and 1.159 s through stereo in this pair. Both normal-budget captures were dark at 2850 and the room was recognizable at 2970. At frame 2970 the short trial was brighter (23.0% versus 8.5% of samples above 25 green, sampling every eighth row and column in the first 2880 columns of the 5760 × 3240 left source). Frame 2970 arrived 25.884 and 25.574 s after panel entry respectively. Earlier stereo does not establish earlier control or an exact visible-time saving. With 8 ms budgets, the longest stretch of unchanged sampled read bytes during Continue grew from 390 to 600 intervals. Post-panel read volume and pacing were similar and the room was still dark at 2850. Keep normal streaming budgets.

All five replays completed and preserved the copied saves. One pass per condition, no headset or audio evidence, no other stages or 01.01 timing verification. This is a private experiment. Keep the 0.5 s level delay and the shortened date hold separate in reports. Before integration compare the normal and shorter holds in the headset, including clock synchronization and both date directions. Measure fade onset at a finer interval and first response to an input before claiming faster play.

#### Combined hold and typography trials

On December 28 the tester liked F’s denser text and found G’s timing acceptable, with a possible left-side particle issue on G. Both headset logs show OpenXR focus and two 9 m panel entries and a 5760 × 3248 swapchain. The particle overlay hashes match. In private desktop captures at frame 2350 the F and G variants had respectively 69/64 and 72/73 small regions to the left/right of the clock. Use red above 50, eight-connected components at most 30 × 30, source rows 900–1879 and columns 700–1039 and 1744–2083. These snapshots cannot rule out a transient headset artifact.

December 29, private overlays on published `cb6caba`. US 01.00 stage `16_20`, library Continue, 3,700 inputs, RTX 4080, NVIDIA 621.47, Quality 300%, 100% output, 60 FPS cap, 8× MSAA limit, sharpening 0.35, logo skip, both particle directions 2.2× and level delay 0.5 s. Fresh extractions without saved Vulkan driver caches, OS and vendor caches uncontrolled. Run order was initial H+I, initial J, F, corrected H+I and corrected J. Each replay completed and preserved the copied saves.

- **H+I** combines G’s shorter date hold with 5760 × 3600 DrawSize, original world scale divided by three, font size 72 and tripled slot dimensions, offsets, horizontal keys and tangents including the compiled copies. Initial captures at 1900, 2100, 2350, 2440, 2510 and 3400. Add 2260, 2320, 2340 and 2360 for the corrected pair.
- **J** uses identical files and capture frames with `antialias=0`. The launcher sets `SHADPS4_RESOLVE_AA`, affecting both the blit helper and presenter for the entire test session. MSAA and sharpening settings stay fixed. A headset preference would still need a separate panel-only test before changing any defaults.
- **F** retains 2× density and the original 11 s animation. Capture 2350, 2410, 2430, 2440, 2450, 2470 and 3400 to check the outgoing date during its later movement.

In the initial pair at 1900 the [same source mask](#clock-and-date-density) spanned x 1153–1629 in both new runs, versus 1154–1628 in the prior F capture. H+I mean green rose from F’s 151.5 to 156.2 while mean gradient fell from 50.09 to 47.71. The source precedes headset processing. Neither those numbers nor the desktop mirror establish a headset improvement.
**Superseded timing variant.** G and the initial pair left the outgoing 6:00 p.m. visible after the date vanished (2350). In F at the corresponding point (2440) the time had faded. Matching only 9.5 and 11.0 s missed four 9.499999046325684 s opacity keys and 16 single 9.25 s transform keys across the authored and compiled data. Move those keys earlier by the same 1.5 s, retaining their interpolation. This shifts the opacity keys to just before 8 s. Do not reuse the original shortened widget. In the left source rectangle x 1650–2149, y 2010–2079 at frame 2350, pixels above 75 green fell from 3,055 in the first H+I to 25 in corrected H+I and 85 in corrected J. F at 2440 had 26. The library comparison covers the gold transition. Check the blue direction, timing and headset readability separately.

#### Original and restored arrow layout

The tester saw little difference in loading text between H+I and J, with a possible sharpness gain in J’s menu. Keep the usual edge smoothing. The previous density checks missed part of the layout. Arrow_Past and Arrow_Future have nested slots with inherited dimensions. Scaling only explicitly stored offsets shifted the past arrow right and up, and compressed it vertically. In the 5760 × 3240 left source the original 32-pixel arrow became about 16 pixels high at 2× and 11 at 3×. F, H+I and J are superseded.

On December 29, 2026 compare two separate US 01.00 game copies with published v0.2.1 `cb6caba`. K uses unmodified loading assets and waits. L combines the corrected shorter animation, 0.5 s level delay, 2.2× particles in both directions and 2× typography. On top of the earlier 2× changes, explicitly set the missing widths to 200 for both arrow containers and their text slots, and the missing heights to 60 for the two second-hand images. Preserve the center anchors, alignment and direction. Leave clock model, materials and audio files unchanged.

Replay order was L then K on copied stage `16_20`, followed by L then K on copied `15_20`. Each ran the first 3,700 inputs of the Quality night recording in a fresh desktop extraction without a saved Vulkan driver cache. OS and vendor caches were uncontrolled. RTX 4080, NVIDIA 621.47, Quality 300%, 100% output, 60 FPS cap, 8× MSAA limit, sharpening 0.35, default smoothing, 9 m panel preference and logo skip in both. The reference isolates loading content under the same PCVR renderer. It cannot establish an exact match to the original console presentation.

| Condition | Capture frames |
| --- | --- |
| K | 760, 1990, 2190, 2350, 2440, 2500, 2530, 2690, 3400 |
| L | 760, 1900, 2100, 2260, 2320, 2350, 2510, 3400 |

All four runs finished with unchanged save contents. Compare K frame 2440 to L frame 2260. In the first half of each 5760 × 3240 left source, search for the highest green-channel Pearson correlation over shifts of ±8 columns and ±6 rows. Use rows 1990–2023, columns 1074–1185 for the past and 1594–1705 for the future. Best L shifts were (0, 0) and (−1, 0) pixels respectively, with correlations of 0.921 and 0.943. In both directions the main arrow component spanned rows 1991–2022 at green above 60. This verifies sampled layout, not pixel identity or the full animation. The face spans roughly 250 source pixels. Compare hand movement, ticking, fade and readability in the headset before integration. No headset audio comparison or US 01.01 check was performed for this pair.

## Earlier experiments

- Startup hitch. Shader translation and Vulkan pipeline creation dominated the trace. Higher compiler optimization (`f4e307b`) and SSA shortcuts (`ae51a4e`, `a614736`) gave no repeatable gain.
- Render scale. On the earlier US 01.00 baseline (`8cd99db`, twelve 120-frame reports), Balanced → Quality buffer preparation averaged 6.39 → 6.34 ms while textures rose from 3.28 to 5.42 ms. Later traces linked the increase to descriptor misses and image bookkeeping, including depth-alias retirement.
- Balanced pool reuse. Both orders at `8bca4a0` gained under 0.5 ms at the median and had more intervals over 50 ms.
- Native cadence. The 1,500-frame headless calibration replays reached 60.0 and 119.9 FPS median in light scenes. Busy gameplay and in-headset 120 FPS remain unverified.

## Stability and visual fixes

- Dedicated Vulkan staging handles readbacks larger than the shared download buffer. The item-inspection replay reproduced the original path and verified that the text panel appears. Even with the crash fixed, a single 64-byte readback waited about 63 ms on preceding GPU work. A larger shader buffer removed one specific reuse wait without improving steady timing.
- The extra 1 GiB Quality memory reserve supported a 23-minute live session. It addresses guest memory pressure. The early tracking experiments used zero reserve. The later Quality candidate and night profiles used 1 GiB.
- Respecting the title’s anisotropy requests removed the observed red tint. The desktop mirror can be turned off in VR. The desktop window still provides fallback and a way to quit.

## Earlier investigations and credits

See the [v0.2.0 candidate checklist](https://github.com/mkrupo/DeracinePCVR/blob/408ecc2803675d57e3683ab9862a7045b795263f/docs/roadmap.md#v020-release) for the pre-publication record and the [original long-form measurements](https://github.com/mkrupo/DeracinePCVR/blob/962755088051eb97edfb105332f933b44d722761/docs/local-vr-progress.md). Stefan’s [development notes](../../DEVELOPMENT.md) and [handoff](../../HANDOFF_V0.21.0.md) describe the inherited renderer and VR bridge. [Upstream and backport review](../shadps4-backport-review.md) records independent work, branch comparisons, and patch candidates.
