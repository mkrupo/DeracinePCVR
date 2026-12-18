# Déraciné PCVR roadmap

## v0.2.0 release

[Windows v0.2.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) at `408ecc2` supports CUSA11919 01.00 and 01.01. CUSA11747 remains open for testing. See [coverage and limitations](local-vr-progress.md#compatibility) and the [publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402).

## After the release

Use US 01.00 and a route verified with logo skip enabled for routine performance comparisons. Keep a short US 01.01 smoke check for release candidates and test affected versions when a change touches saves, logo skip, or another version-specific path.

1. **Reduce buffer preparation work.** Both presets missed the 60 FPS budget in the [published exterior comparison](local-vr-progress.md#balanced-night-exterior-on-the-published-zip). The [repeat probe](local-vr-progress.md#repeated-buffer-preparation) found matching upload bytes across shader stages and unresolved write hazards. Keep actual guest byte reads. If revisiting the [mapped range cache](local-vr-progress.md#mapped-range-cache-trial), first isolate its frame-time effect by switching it on only after the exterior view settles. Check the crash separately before enabling it during ordinary play.
2. **Verify normal play.** Check Continue, a newly earned 01.01 chapter save, quit and reload from the released ZIP. Track guest memory use and later-chapter stability on both US versions.
3. **Locate the visible edge.** Capture the responsible draw and its coverage state before testing sample masks with the reset fix. The [shader trials](shadps4-backport-review.md#targeted-shader-candidates) also identify which NaN changes still lack evidence.

Later work includes targeted upstream memory, linker and synchronization comparisons, live headset controls, loading image quality, seated tracking boundaries and dialogue progression. Establish steady 60 FPS in a matched heavy scene before pursuing native 120 FPS.

[Build and package](windows-build.md) · [Record and replay a route](vr-replay.md) · [Performance findings](local-vr-progress.md)
