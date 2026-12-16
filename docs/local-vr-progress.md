# Verification and performance findings

The published baseline is v0.2.0 at `408ecc2`. GitHub Actions built the Windows ZIP, verified its checksum and attestation, and published it with the checksum file. The tagged code matches the RC3 binaries tested on Index. [Published release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) · [Publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402)

These desktop timings came from one Windows PC. Use the same game version, build, save, scene, settings, and frame range when comparing a change. Replay completion confirms input delivery. Captures confirm what the game actually did. Test headset pacing separately. [Replay guide](vr-replay.md)

## Compatibility

| Version | Evidence |
| --- | --- |
| US CUSA11919 01.00 | Desktop and Index play, native Options with the left trackpad, Balanced and Quality, 9 m loading panel, opening-logo skip, and warm Vulkan cache tested. |
| US CUSA11919 01.01 | With Default settings, reached the same classroom as 01.00 on the 4,200-frame replay from copies of the early checkpoint. An empty save started the tutorial and created the initial save. A separate boot opened both saved data files from a copy. |
| EU CUSA11747 | Open for testing. The US presets and version-specific features remain gated. |

The 01.01 patch was applied to an independent US game copy. In isolated build `3bcc3d2`, Balanced and Quality reached the classroom at 1920 × 2160 and 2880 × 3240 per eye. A separate run used the logo overlay at Default. Both archives retained the same opening-logo widget entries. In build `9aba4b6`, the control showed the opening logos and the skip run reached calibration by frame 330. Two cache passes wrote and reopened the same 4,709,215-byte 01.01 cache. The older serialized pipeline preload stayed off.

The extracted `v0.2.0-rc.3` build (`caf7da5`) passed a short Index play session on US 01.01 at Quality. The tester reported that it looked and felt fine. SteamVR/OpenXR logs confirm 300% rendering, an actual depth-image reuse hit, and a driver cache write on exit. Logo skip, the 9 m loading panel, and mirror-off were active together. A newly earned checkpoint still needs checking. [Release and follow-up checks](roadmap.md#v020-release)

The equivalent US 01.00 run reached the early classroom. The tester saw brief flicker on the flower character from across the room, which cleared after teleporting near her and back, and slight warping during head turns. The log confirms active depth-image reuse and a cache write on exit.

The headset follow-up used the same executable, cloned checkpoint, graphics settings, and initial warm cache. Opening-logo skip was off in both runs. Logs confirmed image reuse off in A and an actual reuse hit in B. The tester saw no character flicker in either run and reported that warping was less prominent in both. The comparison showed no repeatable difference attributable to image reuse. The original symptoms remain open if they recur during play.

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

Build `66cc214` passed 422 launcher checks and completed cold and warm 4,200-frame replays with the Default preset on both US versions. Each cold run saved a 9,436,701-byte driver cache. Each warm run loaded its version-specific cache. These runs verified the release defaults with page tracking and shader depth copies enabled and logo skip left at its default. The local `v0.2.0-rc.2` ZIP and both headset test folders were verified against the executable digest in the build manifest.

The twelve preset replays and four cache replays inherited `copy_gpu_buffers=1` from the launcher fallback. The packaged settings explicitly set it to `0`. The tracking pairs kept the same value throughout. Follow-up Quality controls with the packaged buffer-copy setting reached the same classroom on both US versions.

## Performance experiments

| Change | Matched result | Interpretation |
| --- | --- | --- |
| Shader depth blits at Quality | Wait associated with two large depth copies fell from 4.87 to 0.24 ms. Gameplay stayed near 43 FPS in that comparison. | This removes a GPU wait. Other frame work still limits delivery. |
| Vulkan driver pipeline cache at Balanced | An empty-to-warm relaunch reduced a 515 ms compilation hitch to 346 ms. Steady timings stayed near 18 ms median and 25 ms p95. | Useful for repeated launches. Cache data is scoped to the game version, emulator build, GPU, and driver. |
| Keep page tracking across exact depth-image replacements, 01.00 Balanced | Early-room median fell from 20.62 to 18.03 ms. | Confirmed on the isolated experiment build `76dcb9a`. |
| Keep page tracking, 01.00 Quality | Early-room median fell from 24.24 to 20.76 ms and from 25.18 to 21.39 ms in reverse order. | Confirmed on `b7dcf05` and `76dcb9a`. |
| Keep page tracking, 01.00 Quality exterior | Heavy-window median fell from 46.21 to 42.60 ms and from 49.00 to 42.93 ms in reverse order. The p95 increased in the first pair and decreased in the second. | Confirmed on `261b24a` and `cb8ee35`. The headset still dropped frames outdoors. |

The early-room tracking comparisons used frames 3530–4620. The Quality exterior comparisons used frames 4317–4480, before captures at 4490 and 4570. The controls used the same executable and copied save as the enabled runs, with both pipeline caches, depth-image pool reuse, and the extra Quality reserve off. The exterior was about twice as draw-heavy as the earlier room. Original Balanced night replays consumed every input but stayed in the title menu, including a retry with longer waits. The Balanced and Quality runs contained byte-identical copies of the checkpoint. The missed Continue remains unexplained. A separate Balanced recording from the same night checkpoint is the next outdoor test.

The candidate carries forward exact-range tracking independently of preset. It only transfers existing watchers for clean, fully tracked, single-sample replacements covering the identical guest-memory range. A retained watcher helps when that path occurs. Default has its own measurements and should not inherit the 200% or 300% speedup estimates.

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

Both classroom pairs showed the same scene, and all enabled runs reused a 5760 × 3240 depth image. The night pair showed the same exterior with a different view. Intervals over 50 ms fell from eight to four in that window. The next candidate enables image reuse for Quality on both US versions. The pool can retain up to 256 MiB of idle Vulkan images. Headset pacing and longer sessions remain to be checked.

### Quality night exterior after v0.2.0

The frame-only pool-on replay shows where the pacing changes. Over frames 4317–4480, median desktop flip and guest handover intervals were 38.58 and 38.67 ms respectively. The longest flip interval was 61.33 ms, with a 59.14 ms handover interval for the same frame. The gap was already present when the frame reached the desktop presentation path.

An isolated profile at `c3f8c66` used the v0.2.0 renderer on US 01.00 at Quality with the same night checkpoint, both pipeline caches off, pool reuse on, and buffer copying off. Stereo captures verified the exterior at frames 4490 and 4570. In the slow window, resource binding measured about 16–19 ms per frame, vertex-buffer preparation about 4–5 ms, and graphics-pipeline lookup about 3.5–3.8 ms. Vulkan API calls measured about 2 ms in total. These are CPU-side timings with profiling enabled and can overlap. Use them to pick a target, then remeasure a candidate with frame-only logging.

A second profile at `cbc3482` reused the buffer and texture timing scopes from `8cd99db`. It reached the same exterior in both capture frames. The reporting intervals covering the slow window put resource-buffer binding at 12.06–14.85 ms per frame and resource-texture binding at 3.29–4.11 ms. Buffer binding is the first target for finer measurement. Distinguish guest range validation, cache lookup, upload or synchronization, and descriptor preparation before changing the binding path.

### Where to look next

- Higher compiler optimization and an SSA local-read shortcut did not produce repeatable gains on the startup hitch. The trace attributed most of the hitch to shader translation and Vulkan pipeline creation.
- At Quality, texture descriptor-cache misses and image bookkeeping contributed most of the measured increase over Balanced. The main work was resolving misses and retiring depth aliases, not sampler lookup.
- Earlier Balanced trials of depth-image reuse gained less than 0.5 ms at the median and had more intervals over 50 ms. The candidate enables it at Quality only.
- The standalone native 120 FPS trial reached its target in light scenes. Sustaining cadence through busy gameplay remains open.

## Stability and visual fixes

- Dedicated Vulkan staging handles readbacks larger than the shared download buffer. The item-inspection replay reproduced the original path and verified that the text panel appears. Even with the crash fixed, a single 64-byte readback waited about 63 ms on preceding GPU work. A larger shader buffer removed one specific reuse wait without improving steady timing.
- The extra 1 GiB Quality memory reserve supported a 23-minute live session. It addresses guest memory pressure. The matched benchmark pairs used zero reserve.
- Respecting the title’s anisotropy requests removed the observed red tint. The desktop mirror can be turned off in VR. The desktop window still provides fallback and a way to quit.

## Earlier investigations and credits

The original long-form measurements are available in [Git history](https://github.com/mkrupo/DeracinePCVR/blob/962755088051eb97edfb105332f933b44d722761/docs/local-vr-progress.md). Stefan’s [development notes](../DEVELOPMENT.md) and [handoff](../HANDOFF_V0.21.0.md) describe the inherited renderer and VR bridge. [Upstream and backport review](shadps4-backport-review.md) records independent work, branch comparisons, and patch candidates.
