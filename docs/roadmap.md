# Déraciné PCVR roadmap

## v0.2.0 release

[Windows v0.2.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) at `408ecc2` supports CUSA11919 01.00 and 01.01. CUSA11747 remains open for testing. See [coverage and limitations](local-vr-progress.md#compatibility) and the [publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402).

## v0.2.1 release checks

Use US 01.00 and a route verified with logo skip enabled for routine performance comparisons. Keep a short US 01.01 smoke check for release candidates and test affected versions when a change touches saves, logo skip, or another version-specific path.

1. **Check the packaged candidate.** Verify that the launcher enables the mapped range cache on Balanced and Quality without a manual override. Confirm Default leaves it off. See the [candidate evidence](local-vr-progress.md#v021-release-candidate).
2. **Check normal play on the final ZIP.** Continue, earn a chapter save, quit and reload from a copy. US 01.01 progression remains unverified. Keep the published v0.2.0 ZIP available for rollback.

## Deferred work

**Locate the visible edge.** Capture the responsible draw and its coverage state before testing sample masks with the reset fix. The [shader trials](shadps4-backport-review.md#targeted-shader-candidates) also identify which NaN changes still lack evidence.

Later work includes targeted upstream memory, linker and synchronization comparisons, live headset controls, loading image quality, seated tracking boundaries and dialogue progression. Establish steady 60 FPS in a matched heavy scene before pursuing native 120 FPS.

[Build and package](windows-build.md) · [Record and replay a route](vr-replay.md) · [Performance findings](local-vr-progress.md)
