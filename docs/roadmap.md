# Déraciné PCVR roadmap

## Verified

- [x] Index native pause using the left trackpad, move-controller tracking, and the 6 m loading panel on a Valve Index.
- [x] Keep game-requested anisotropy to resolve the reported red tint. Disable pipeline cache preload and retain existing cache files.
- [x] Verify the flower pickup and item description on desktop and handle oversized GPU readbacks without the previous crash.
- [x] Reproduce performance tests with named desktop routes and copied starting saves.
- [x] Build from pinned dependencies and package the executable with its source revision and checksum.
- [x] Offer Default, Balanced (200%), and Quality (300%) in Play. Windows launcher checks passed, both desktop routes completed, and both presets displayed in the Index. The longer Quality session hit a guest allocation failure at the outdoor gate.

## In order

1. **Outdoor checkpoint and stable release.** Revisit the copied outdoor checkpoint at Quality with the opt-in 1 GiB reserve and measure pool usage through several transitions. Compare repeat visits for growth, then verify save, quit, and reload. Build and verify the exact artifact intended for the first stable release on the fork.
2. **Graphics settings in the launcher.** The submenu and Balanced recommendation are implemented. Verify the Windows layout, preset restoration, overrides, and both Cancel paths before packaging. Prototype a game-specific opening-logo skip and verify startup and Continue before adding a checkbox. Let the user opt in through local settings.
3. **Close-up performance.** Keep depth image reuse opt-in while checking the outdoor route and VR frame pacing. Attribute the flower reading queues and Vulkan waits using the saved replay. Compare frame times and matching images before changing defaults. Revisit native 120 FPS only after the heavier scenes sustain a useful cadence at 60.
4. **Image quality.** Compare rendering the 6 m loading panel at source resolution against the current downsample. Locate the draw behind the reported hard edges before testing the paired AA changes. Test any higher-resolution textures on a small set of visibly soft objects after guest memory use is understood.
5. **In-game controls.** Prototype an emulator-owned VR panel for live presentation controls such as sharpening. Check input focus and return to the native pause menu. Use the launcher for restart-required controls until a title-specific render-target resize path is verified.

[Progress and measurements](local-vr-progress.md) · [Windows build and package](windows-build.md)
