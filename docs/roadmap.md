# Déraciné PCVR roadmap

## v0.2.0 release

Version 0.2.0 targets **CUSA11919 01.00 and 01.01**. CUSA11747 remains open for testing. The previous stable release was [v0.1.1](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.1.1).

- [x] Verify 01.01 on desktop from a 01.00 checkpoint and from a fresh tutorial save.
- [x] Exercise both render presets, logo skip, and version-specific cache save and reload in the isolated 01.01 feature build.
- [x] Build from pinned sources. Exercise all three presets on both versions with matching classroom replays on `b248e96`, then build `66cc214` and verify the final defaults.
- [x] Compare page tracking off and on with the same checkpoint and scene for all three presets on both versions.
- [x] Confirm that the final default configuration creates and reuses the graphics cache on both US versions and that opening logos remain optional.
- [x] Run a short Index session on US 01.01 from the extracted RC3 package at Quality with logo skip and mirror-off active. Verify depth-image reuse and a driver cache write in the log.
- [x] Compare the US 01.00 headset report with depth-image reuse off and on from the same checkpoint. The character flicker did not recur, and the head-turn effect was milder in both runs.
- [x] Build the local RC3 ZIP from `caf7da5`, verify the ZIP and executable checksums, and prepare the release notes.
- [x] Publish the GitHub-built Windows ZIP, checksum, and attestation for the `v0.2.0` tag. [Publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402)

[Build and package](windows-build.md) · [Record and replay a local route](vr-replay.md) · [Evidence and measurements](local-vr-progress.md)

## After the release

- [ ] Verify a new US 01.01 chapter checkpoint saves and reloads during normal play. Track later-chapter stability on both US versions.

1. **Improve Quality pacing.** The night exterior profile puts resource-buffer binding ahead of texture binding. Measure range validation, buffer lookup, upload and synchronization in that path, then use a frame-only replay to test any change. Capture a Balanced route from the same night checkpoint for comparison and track guest pool use through later chapters. [Exterior profile](local-vr-progress.md#quality-night-exterior-after-v020)
2. **Check rendering correctness.** Identify the draw state behind hard edges before testing shadPS4’s sample-mask and alpha-to-coverage changes with the associated reset fix. Evaluate NaN handling separately.
3. **Reconcile upstream changes in a separate build.** Compare targeted memory, linker, buffer, and synchronization changes before a broad update. [Upstream and backport review](shadps4-backport-review.md)
4. **Explore live headset controls and visual polish.** Test presentation controls in a separate VR panel before considering in-game render-scale changes. Investigate loading image quality, seated tracking boundaries, and whether memory dialogue can be advanced without losing progression.

The light-scene 120 FPS experiment remains available for research. Use a matched heavy scene to establish steady 60 FPS before evaluating sustained native 120 FPS. Benchmark and release claims come from identified scenes and builds. [Performance findings](local-vr-progress.md)
