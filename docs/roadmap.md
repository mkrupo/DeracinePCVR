# Déraciné PCVR roadmap

## Verified

- [x] Index native pause using the left trackpad, move-controller tracking, and the 6 m loading panel on a Valve Index.
- [x] Keep game-requested anisotropy to resolve the reported red tint. Disable pipeline cache preload and retain existing cache files.
- [x] Handle GPU buffer readbacks larger than the shared Vulkan staging buffer. Verify the fix with a desktop item-inspection replay.
- [x] Reproduce performance tests with named desktop routes and copied starting saves.
- [x] Build from pinned dependencies and package the executable with its source revision and checksum.
- [x] Offer Default, Balanced (200%), and Quality (300%) in Play. Both desktop routes completed and both presets displayed in the Index.
- [x] Verify the Graphics Options submenu and 9 m loading panel in the Index. Verify the opening-logo fast-forward with a local overlay and a copied save.
- [x] Run a 23-minute Quality session with the 1 GiB reserve and record the pool high-water marks. The longer-term allocation limit still needs coverage.

## Stable baseline

`v0.1.0` at `e5ed5c3` is the published quality-of-life release. GitHub Actions built the Windows ZIP, ran the launcher checks, and verified the checksum and build attestation before publishing. Balanced at 200% is the recommended preset, and Quality at 300% is experimental. Use this release as the comparison point for future changes. [Release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.1.0) · [Verified build](https://github.com/mkrupo/DeracinePCVR/actions/runs/48903554734)

## Next release

`v0.1.1` is the proposed launcher update. It covers the clarified headset output scale, field-of-view dropdown, and optional desktop mirror. Candidate `c0706b7` passed the Windows launcher suite and Balanced desktop route. The extracted candidate delivered headset frames with the mirror off. Verify Continue, a checkpoint save, and reload on the extracted candidate. A push to `vr-improvements` builds a Windows artifact for review. A version-tag push publishes the verified ZIP. [Candidate checks](local-vr-progress.md#launcher-presentation-follow-up) · [Release workflow](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/.github/workflows/build-windows.yml)

## Performance experiments

Depth image reuse remains opt-in. The Balanced desktop baseline finished in both run orders. Reuse lowered the median by less than 0.5 ms, and the longest stall persisted. Before promoting reuse, verify a benefit on `wilted-flower-read-check` (grip frame 4755, recenter frame 4821), compare matching images in a separate capture, and check headset presentation. [Measurements](local-vr-progress.md#post-release-performance-measurements)

1. **Reduce shader translation time.** The finer Balanced trace measured 204.41 ms in translation, including 75.28 ms for SSA preparation and rewriting. An early return for local definitions still reserved the predecessor search's stack frame and delivered no measured gain. Isolate that search and check the emitted code before replaying the same shader permutations with a frame-only control. Clang `-O3` saved about 1% in the measured translation batch and remains an experiment. Vulkan graphics pipeline creation is the next major cost after translation. Keep startup preload disabled. [Trace measurements](local-vr-progress.md#post-release-performance-measurements)
2. **Attribute item-inspection stalls.** Use `wilted-flower-read-check` to inspect flips 4826, 4828, and 4832. The trace places the large readbacks at 4828 and a separate Vulkan timeline wait around 4832. The slow intervals showed no matching pipeline-creation burst. Trace wait callers and semaphore ticks in `vk_master_semaphore.cpp` and `vk_scheduler.cpp`. Use the same readback settings and preserve synchronization. Compare timing with diagnostics off.
3. **Measure Quality guest pool stability.** Revisit the same outdoor areas at Quality with a cloned save. Record committed and returned pool bytes over repeated transitions with the same 1 GiB reserve as the live launcher. Verify a save and reload after the route. Add an explicit reserve option if using the replay harness, which currently disables it.
4. **Profile steady close-up draw costs.** Split existing `BindResources` measurements into buffer, texture, and DMA time before optimizing the largest cost. Verify changes with matching eyes and profiling disabled. Revisit native 120 FPS once the measured heavy scenes sustain reliable delivery at 60.

A useful first target is a repeatable reduction of around 50 ms in the roughly half-second Balanced hitch. Compare the same replay window, p95 frame time, and counts above 50 ms. Use the item-inspection route to track close-up stalls. The Windows runner can build and run those comparisons from copied saves. Use a short headset check when an experiment changes what players see or how they interact.

## Other planned features

- **In-game animation skip.** Start with one reproducible animation after taking a glass item from an NPC. Identify its game event and the normal completion path. Prototype hold-to-fast-forward only while that animation is active. Verify that the item is awarded once, the quest advances, teleport and inventory recover, and save and reload retain progress.
- **Image quality.** Compare the loading panel at source resolution against the current downsample. Locate the draw behind the reported hard edges before testing the paired AA changes. Test any higher-resolution textures on visibly soft objects after guest memory use is understood.
- **Tracking boundaries.** Capture the exact warning and its timing on a reproducible route. Compare the view origin, the user’s seated position, and the game’s positioning response before changing recenter behavior.
- **In-game graphics controls.** Prototype an emulator-owned VR panel for live presentation controls such as sharpening. Check input focus and return to the native pause menu. Keep restart-required options in the launcher until a title-specific render-target resize path is verified.

[Progress and measurements](local-vr-progress.md) · [Windows build and package](windows-build.md)
