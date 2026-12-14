# Déraciné PCVR roadmap

## Verified

- [x] Verify Index native pause using the left trackpad and Move-controller tracking.
- [x] Keep game-requested anisotropy to resolve the reported red tint. Disable pipeline cache preload and retain existing cache files.
- [x] Handle GPU buffer readbacks larger than the shared Vulkan staging buffer. Verify the fix with a desktop item-inspection replay.
- [x] Reproduce performance tests with named desktop routes and copied starting saves.
- [x] Build from pinned dependencies and package the executable with its source revision and checksum.
- [x] Offer Default, Balanced (200%), and Quality (300%) in Play. Both desktop routes completed and both presets displayed in the Index.
- [x] Verify the Graphics Options submenu and 9 m loading panel in the Index. Verify the opening-logo fast-forward with a local overlay and a copied save.
- [x] Run a 23-minute Quality session with the 1 GiB reserve and record the pool high-water marks. The longer-term allocation limit still needs coverage.

## Stable baseline

`v0.1.1` at `cd607f4` is the published launcher update. GitHub Actions ran the Windows launcher checks and verified the ZIP checksum and build attestation before publishing. The update clarifies headset output scale, adds a field-of-view dropdown, and lets players turn the desktop mirror off in VR. The extracted candidate completed the Balanced desktop route and delivered headset frames with the mirror off. A checkpoint save and reload on the final ZIP still need a live check. Balanced at 200% remains the recommended preset, and Quality at 300% remains experimental. [Release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.1.1) · [Verified build](https://github.com/mkrupo/DeracinePCVR/actions/runs/48996838233) · [Candidate checks](local-vr-progress.md#launcher-presentation-follow-up)

`v0.1.0` at `e5ed5c3` is the first quality-of-life release and the baseline for the earlier performance experiments. [Release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.1.0)

## Using prior measurements

The recorded tests identify places to look in the renderer and give us changes to compare against. Their timings come from one Windows PC running CUSA11919 01.00. Establish your own baseline from a save and route you can repeat. Keep the game version, settings, and frame range matched except where the test varies them. Record the build SHA, GPU, driver, runtime, cache state, and background load for each pass. Compare frame intervals with profiling and image capture off. [Record and replay a local route](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/docs/vr-replay.md)

The progress log gives the build and setup details available for each trial. Recordings, saves, and raw logs stay local. Some experimental revisions exist only in local checkouts. Use the release or source branch as your starting point and the archived results to guide what you measure next. [Measurements and experiment history](local-vr-progress.md)

| Prior trial | What to carry forward |
| --- | --- |
| Buffer staging for the large depth copies | Staging increased the measured wait at 300%. Use direct copies for the control and the shader depth-blit path as the existing candidate. [Depth-copy measurements](local-vr-progress.md#performance-experiments) |
| Higher compiler optimization and an SSA local-read shortcut | Both variants completed the replay, with no repeatable gain in the measured hitch. A new compiler, translator revision, or shader workload gives a reason to revisit them. [Pipeline hitch measurements](local-vr-progress.md#post-release-performance-measurements) |
| Depth image reuse | The 300% route benefited in an early experiment. At 200%, both run orders improved the median by less than 0.5 ms and had more intervals over 50 ms. Keep it opt-in and test a different heavy scene before promoting it. [300% results](local-vr-progress.md#draw-costs-at-300) · [200% results](local-vr-progress.md#post-release-performance-measurements) |
| Native 120 FPS | The trial reached roughly 120 FPS in light scenes. Sustaining that rate during gameplay and checking it in a headset remain open. [Cadence measurements](local-vr-progress.md#performance-experiments) |

## Performance experiments

| Change and measured control | Result | Status |
| --- | --- | --- |
| Shader depth blits at 300%, direct copies vs shader path | Wait associated with the two copies fell from 4.87 to 0.24 ms. Desktop gameplay stayed near 43 FPS in that comparison. | Preset feature. [Depth-copy measurements](local-vr-progress.md#performance-experiments) |
| Driver cache at Balanced, empty vs saved cache | The measured compilation hitch fell from 515 to 346 ms. Steady frame times stayed similar. | Opt-in on `vr-improvements`. [Cache measurements](local-vr-progress.md#vulkan-driver-pipeline-cache-experiment) |
| Preserve guest-page tracking at Balanced, off vs on | Desktop median fell from 20.62 to 18.03 ms, about 13%. | Experimental. [Matched replays](local-vr-progress.md#resource-preparation-by-render-scale) |
| Preserve guest-page tracking at Quality, off vs on | Desktop median fell from 24.24 to 20.76 ms and from 25.18 to 21.39 ms in reverse order, about 14–15%. | Experimental. [Matched replays](local-vr-progress.md#resource-preparation-by-render-scale) |
| Preserve guest-page tracking at Quality, night exterior | Heavy-window median fell from 46.21 to 42.60 ms and from 49.00 to 42.93 ms in reverse order, about 8–12%. The p95 moved in opposite directions between pairs. | Experimental. [Night exterior](local-vr-progress.md#music-hall-night-exterior) |

Each row has its own control. Presets enable shader depth blits on US 01.00, and the Vulkan driver cache is an opt-in launcher setting on development builds. The page-tracking results come from a separate experiment checkout. Use a single matched comparison to measure combined gains. The large-readback path and Quality memory reserve are stability changes.

For depth image reuse, check gains and visual equivalence on a heavy scene with separate timing and image-capture passes. Follow with a headset check. The existing item-inspection route can serve as one such check. [Item-inspection replay](local-vr-progress.md#gpu-buffer-readback-fix-and-validation)

1. **Reduce repeat-launch pipeline stalls.** The Vulkan driver cache shortened the Balanced desktop hitch from 515 ms to 346 ms. The Index verified saving and reloading during normal play. The opt-in launcher option passed Windows checks and desktop replays with the cache off, empty, and loaded. Measure cache growth through later chapters and check another driver before considering a broader default. [Cache measurements](local-vr-progress.md#vulkan-driver-pipeline-cache-experiment)
2. **Reduce item-inspection stalls.** Doubling the shader buffer stream removed the logged reuse wait in the Quality desktop trace, with mixed frame times and little change to steady delivery. A 64-byte staging readback spent about 63 ms in submission and waiting for earlier GPU work. Profile graphics command processing around the slow frames, then review any proposed readback change against the rules for preserving GPU writes during partial guest writes. [Inspection measurements](local-vr-progress.md#gpu-buffer-readback-fix-and-validation)
3. **Measure Quality guest pool stability.** Revisit the same outdoor areas at Quality with a cloned save. Record committed and returned pool bytes over repeated transitions with the same 1 GiB reserve as the live launcher. Verify a save and reload after the route. Add an explicit reserve option if using the replay harness, which currently disables it.
4. **Reduce steady draw costs.** Preserving page tracking across exact depth-alias replacements improved the early-route median at Quality in both run orders and at Balanced in one comparison. Item inspection reached the reading panel in both modes. The night exterior improved median time in both Quality run orders, with mixed pacing. Match a Balanced exterior pass and check headset pacing before promoting the change. Revisit native 120 FPS once heavy scenes sustain delivery at 60. [Resource measurements](local-vr-progress.md#resource-preparation-by-render-scale) · [Night exterior](local-vr-progress.md#music-hall-night-exterior)

The Vulkan cache exceeded the initial goal of cutting the Balanced hitch by 50 ms on desktop relaunch. Compare the same replay window, p95 frame time, and counts above 50 ms when evaluating further changes. Use the item-inspection route to track close-up stalls. The Windows runner can build and run those comparisons from copied saves. Use a short headset check when an experiment changes what players see or how they interact.

Use Balanced at 200% for routine performance comparisons. Use an explicit 100% in the same PS4 Pro mode as a low-load control when testing whether a stall depends on render size. The launcher’s Default follows existing game settings. Use Quality at 300% to test size-dependent rendering costs, guest pool pressure, and high-resolution image correctness. For faster iterations, use the shortest recorded route that reaches the affected event. The 5,776-frame Balanced cache replays took about 104 seconds from first flip to flip 5,776. At 60 FPS the same frame interval would take about 96 seconds, before startup and build time.

## Upstream and parallel work

Keep the release candidate on its own verification path. Run these trials in separate builds from one pinned baseline. [Branch and patch details](shadps4-backport-review.md)

1. **Follow the measured Quality costs.** About 10% of descriptor-cache misses had stale registration generations. Use s-ilent’s `CPU-02` to guide the split of overlap matching, recreation, and synchronization. Check both presets on our recorded route before adopting a change. Revisit their opt-in image pool if the late-chapter or inspection route shows a repeatable reuse benefit. [s-ilent’s performance ledger](https://github.com/s-ilent/DeracinePCVR/blob/main/docs/performance/target-ledger.md)
2. **Compare individual buffer and synchronization changes.** Stefan’s `optimizacion-modelo-barato` is worth comparing on the item-inspection route. Isolate buffer copying and synchronization from spectator changes. Check matching images and readback waits. Consider shadPS4 #5820 if we observe texture downloads during garbage collection. It addresses that path, while our inspection trace identified a small buffer readback. [Stefan’s branch diff](https://github.com/stefan0704/DeracinePCVR/compare/f6e23524b2e5813ed6fc6e5fdfb276c9e22a6794...b171b6ea993612b79a89678d7bcc6408a1ef933d) · [Texture downloads #5820](https://github.com/shadps4-emu/shadPS4/pull/5820)
3. **Run shader and AA correctness trials independently.** Test #5257 against the color LUT and menu fade with the verified anisotropy setting. For hard edges, capture the affected draw and its sample state first. If it exercises the changed registers, compare the baseline, #5668 reset defaults alone, and #5668 with #5655. [NaN handling #5257](https://github.com/shadps4-emu/shadPS4/pull/5257) · [Reset defaults #5668](https://github.com/shadps4-emu/shadPS4/pull/5668) · [Sample masks #5655](https://github.com/shadps4-emu/shadPS4/pull/5655)
4. **Reconcile with upstream in a separate integration branch.** Pin the target shadPS4 revision and inventory changes by subsystem. Review memory manager #5781 against the Quality pool findings and linker #5831 against startup and module loading. Carry the VR bridge and title fixes forward, then verify boot, save/reload, both replay presets, and headset presentation. [Memory manager #5781](https://github.com/shadps4-emu/shadPS4/pull/5781) · [Dynamic linker #5831](https://github.com/shadps4-emu/shadPS4/pull/5831)

## Native port feasibility

A conventional Windows/OpenXR port would need access to the original Unreal project and source, platform replacements for the PS4 integrations, and Windows-cooked content. Treat feasibility as a separate project. An original OpenXR test scene could measure the cost of the same stereo resolutions and compare frame pacing without depending on Déraciné assets. Continue the emulator work first for smoother Quality play. Its measured texture costs give us a specific target, and the 16.7 ms budget at 60 FPS still includes the cost of drawing both eyes. [Unreal build and cooking](https://dev.epicgames.com/documentation/en-us/unreal-engine/build-operations-cook-package-deploy-and-run?application_version=4.27) · [Matched replay measurements](local-vr-progress.md#resource-preparation-by-render-scale)

## CUSA11919 update compatibility

The headset-tested US game is CUSA11919 `APP_VER=01.00`. The `01.01` update completed a matched desktop replay into early gameplay with Default settings and a cloned 01.00 starting save. The EU edition (CUSA11747) remains unverified. [Desktop compatibility results](local-vr-progress.md#cusa11919-0101-desktop-compatibility)

1. Use the independently patched game copy and a separate emulator folder. Initial tutorial save creation and readback passed on desktop. Verify a later checkpoint earned on 01.01 and check headset stereo, Move input, native Options, and gameplay.
2. Balanced, Quality, logo skip, and cold/warm Vulkan driver cache passed separate desktop checks in an isolated 01.01 build. Verify the supported options together in the headset before broadening the production version gates. Keep cache files separated by game version. [Desktop feature results](local-vr-progress.md#cusa11919-0101-desktop-compatibility)

## Other planned features

- **Memory dialogue and animation skip.** During one play session, sections of a memory monologue advanced while the player moved. Capture one memory and check whether movement, a controller input, or the game's dialogue timing advances the lines. The current skip option covers the opening logos. For an eventual hold-to-fast-forward control, identify the animation's normal completion event and verify item award, quest progress, teleport, inventory, and save/reload.
- **Image quality.** Compare the loading panel at source resolution against the current downsample. Locate the draw behind the reported hard edges before testing the paired AA changes. Test any higher-resolution textures on visibly soft objects after guest memory use is understood.
- **Tracking boundaries.** Capture the exact warning and its timing on a reproducible route. Compare the view origin, the user’s seated position, and the game’s positioning response before changing recenter behavior.
- **In-game graphics controls.** Prototype an emulator-owned VR panel for live presentation controls such as sharpening. Check input focus and return to the native pause menu. Keep restart-required options in the launcher until a title-specific render-target resize path is verified.
- **Loading transition polish.** Explore an optional blue fade or particle effect inspired by the chronometer's chapter transition. Keep it a low-priority visual experiment and preserve the current loading behavior.

[Progress and measurements](local-vr-progress.md) · [Windows build and package](windows-build.md)
