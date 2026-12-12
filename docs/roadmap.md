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

## First quality-of-life release

1. Verify the simplified Play screen and its four Options pages on Windows. Cover saved settings, keyboard navigation, and both Cancel paths before tagging the release.
2. From the extracted candidate, check Default, the recommended Balanced preset, startup with the local logo skip, Continue, save and quit, and reload. Keep Quality labeled experimental. The optional logo generator is included as source, and the game overlay stays local.
3. Build the approved source on GitHub Actions. Verify the packaged ZIP, checksum, and build attestation before calling the first stable release ready.

## After the first release

1. **Guest pool stability.** Compare repeat visits to the same outdoor areas at Quality. Determine whether memory returns to the pool after a scene unload and where the resource demand grows. Capture the save and scene at any later allocation failure.
2. **Close-up performance.** Keep depth image reuse opt-in while checking the outdoor route and VR frame pacing. Attribute the flower reading queues and Vulkan waits using the recorded replay. Compare frame times and matching images before changing defaults. Revisit native 120 FPS once heavier scenes sustain a useful cadence at 60.
3. **In-game animation skip.** Start with one reproducible animation after taking a glass item from an NPC. Identify its game event and the normal completion path. Prototype hold-to-fast-forward only while that animation is active. Verify that the item is awarded once, the quest advances, teleport and inventory recover, and save and reload retain progress.
4. **Image quality.** Compare the loading panel at source resolution against the current downsample. Locate the draw behind the reported hard edges before testing the paired AA changes. Test any higher-resolution textures on visibly soft objects after guest memory use is understood.
5. **Tracking boundaries.** Capture the exact warning and its timing on a reproducible route. Compare the view origin, the user’s seated position, and the game’s positioning response before changing recenter behavior.
6. **In-game graphics controls.** Prototype an emulator-owned VR panel for live presentation controls such as sharpening. Check input focus and return to the native pause menu. Keep restart-required options in the launcher until a title-specific render-target resize path is verified.

[Progress and measurements](local-vr-progress.md) · [Windows build and package](windows-build.md)
