# Déraciné PCVR roadmap

## Verified

- [x] Index native pause using the left trackpad, move-controller tracking, and the 6 m loading panel on a Valve Index.
- [x] Keep game-requested anisotropy to resolve the reported red tint. Disable pipeline cache preload and retain existing cache files.
- [x] Verify the flower pickup and item description on desktop and handle oversized GPU readbacks without the previous crash.
- [x] Reproduce performance tests with named desktop routes and copied starting saves.
- [x] Build from pinned dependencies and package the executable with its source revision and checksum.
- [x] Offer Default, Balanced (200%), and Quality (300%) in Play. Both desktop routes completed and both presets displayed in the Index.
- [x] Verify the Graphics Options submenu and 9 m loading panel in the Index. Verify the opening-logo fast-forward with a local overlay and a copied save.
- [x] Run a 23-minute Quality session with the 1 GiB reserve and record the pool high-water marks. The longer-term allocation limit still needs coverage.

## Stable baseline

`v0.1.0` at `e5ed5c3` is the published quality-of-life release. GitHub Actions built the Windows ZIP, ran the launcher checks, and verified the checksum and build attestation before publishing. Balanced at 200% is the recommended preset, and Quality at 300% is experimental. Use this release as the comparison point for future changes. [Release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.1.0) · [Verified build](https://github.com/mkrupo/DeracinePCVR/actions/runs/48903554734)

## Performance experiments

1. **Measure depth image reuse at Balanced.** Extend `tools/vr/replay.py` so `compare-depth-reuse` accepts the same graphics presets as `measure`. Preserve the legacy 300% comparison for existing callers. Run the 5,776-frame baseline with reuse off and on, then repeat in reverse order. Use the same binary and a copied starting save across all four passes. Confirm 1920 × 2160 per eye, the full route, and actual reuse hits in the enabled runs. Report median and 95th-percentile flip time, intervals over 50 ms, and the large hitch around frames 3300–3450. Check the 5,003-frame `wilted-flower-read-check` with grip frame 4755 and recenter frame 4821 before promoting reuse. Capture matched images in a separate pass. Keep the setting opt-in until the gain repeats and a headset run checks presentation.
2. **Measure pipeline compilation around the baseline hitch.** In six archived baseline runs, the same burst of 79 graphics-pipeline creations fell around a 510–570 ms interval near frames 3300–3450. The logged creation timings total 156.8–226.8 ms and exclude earlier shader module work. Add opt-in timestamps in `vk_pipeline_cache.cpp` around pipeline creation and module compilation, and correlate the events with command-list timing in `amdgpu/liverpool.cpp`. If disabled shader patch lookup accounts for a meaningful share, test skipping its filesystem probes when both patching and collection are off. Keep startup preload disabled.
3. **Attribute the flower stalls independently.** Check flips 4826, 4828, and 4832. The trace places the large readbacks at 4828 and a separate Vulkan timeline wait around 4832. The slow intervals showed no matching pipeline-creation burst. Trace wait callers and semaphore ticks in `vk_master_semaphore.cpp` and `vk_scheduler.cpp`. Use the same readback settings and preserve synchronization. Compare timing with diagnostics off.
4. **Measure Quality guest pool stability.** Revisit the same outdoor areas at Quality with a cloned save. Record committed and returned pool bytes over repeated transitions with the same 1 GiB reserve as the live launcher. Verify a save and reload after the route. Add an explicit reserve option if using the replay harness, which currently disables it.
5. **Profile steady close-up draw costs.** Split existing `BindResources` measurements into buffer, texture, and DMA time before optimizing the largest cost. Verify changes with matching eyes and profiling disabled. Revisit native 120 FPS once the measured heavy scenes sustain reliable delivery at 60.

## Other planned features

- **In-game animation skip.** Start with one reproducible animation after taking a glass item from an NPC. Identify its game event and the normal completion path. Prototype hold-to-fast-forward only while that animation is active. Verify that the item is awarded once, the quest advances, teleport and inventory recover, and save and reload retain progress.
- **Image quality.** Compare the loading panel at source resolution against the current downsample. Locate the draw behind the reported hard edges before testing the paired AA changes. Test any higher-resolution textures on visibly soft objects after guest memory use is understood.
- **Tracking boundaries.** Capture the exact warning and its timing on a reproducible route. Compare the view origin, the user’s seated position, and the game’s positioning response before changing recenter behavior.
- **In-game graphics controls.** Prototype an emulator-owned VR panel for live presentation controls such as sharpening. Check input focus and return to the native pause menu. Keep restart-required options in the launcher until a title-specific render-target resize path is verified.

[Progress and measurements](local-vr-progress.md) · [Windows build and package](windows-build.md)
