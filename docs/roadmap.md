# Déraciné PCVR roadmap

## v0.2.0 release

[Windows v0.2.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) at `408ecc2` supports CUSA11919 01.00 and 01.01. CUSA11747 remains open for testing. See [coverage and limitations](local-vr-progress.md#compatibility) and the [publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402).

## After the release

1. **Improve Quality pacing.** Investigate sparse guest reads and range checks from the [buffer measurements](local-vr-progress.md#resource-buffer-measurements). Judge any gain with frame-only timing. Verify Quality on the [Balanced exterior route](local-vr-progress.md#balanced-night-exterior-on-the-published-zip) before comparing presets.
2. **Verify normal play.** Check Continue, a newly earned 01.01 chapter save, quit and reload from the released ZIP. Track guest memory use and later-chapter stability on both US versions.
3. **Locate the visible edge.** Capture the responsible draw and its coverage state before testing sample masks with the reset fix. The [shader trials](shadps4-backport-review.md#targeted-shader-candidates) also identify which NaN changes still lack evidence.

Later work includes targeted upstream memory, linker and synchronization comparisons, live headset controls, loading image quality, seated tracking boundaries and dialogue progression. Establish steady 60 FPS in a matched heavy scene before pursuing native 120 FPS.

[Build and package](windows-build.md) · [Record and replay a route](vr-replay.md) · [Performance findings](local-vr-progress.md)
