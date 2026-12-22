# Déraciné PCVR roadmap

## v0.2.0 release

[Windows v0.2.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) at `408ecc2` supports CUSA11919 01.00 and 01.01. CUSA11747 remains open for testing. See [coverage and limitations](local-vr-progress.md#compatibility) and the [publishing run](https://github.com/mkrupo/DeracinePCVR/actions/runs/49901267402).

## v0.2.1 release checks

Use US 01.00 and a route verified with logo skip enabled for routine performance comparisons. Keep a short US 01.01 smoke check for release candidates and test affected versions when a change touches saves, logo skip, or another version-specific path.

[Local RC2 results](local-vr-progress.md#v021-release-candidate) cover both desktop presets and two US 01.00 Quality headset sessions with progression and relaunch. A newly earned US 01.01 chapter save followed by quit and reload remains unverified. Keep that limitation in the release notes. The local ZIP and any future CI package are separate builds.

## Picking up the loading experiments

Start with the [visual findings and timing table](local-vr-progress.md#loading-screen-experiments) and the [replay guide](vr-replay.md). The trial overrides are local. A fresh clone includes the evidence summary and reproduction parameters. It does not include game data, private recordings or experimental binaries.

1. **Compare one setting at a time in VR.** The player preferred 1.6× particles with a 1 s wait to the original. [The next comparisons](local-vr-progress.md#larger-particles-and-shorter-waits) isolate 2.2× particles and a 0.5 s wait. Check glare near the clock, flicker, clock audio, fades and chapter progression. Keep the two settings independently reversible. A global flare replacement could also change conversation scenes.
2. **For sharper text**, test glyph rendering at higher density while holding layout and apparent size fixed. A larger widget canvas and higher headset output alone gave little benefit. The clock already uses a 3D model. A different pose or blue aura would require checking each transition and is still a design idea.
3. **For shorter loads**, measure game readiness and animation completion together. Larger streaming budgets did not shorten the measured frame count. A change that only shifts a stall into the first gameplay frames is not a win.

## Deferred work

**Locate the visible edge.** Capture the responsible draw and its coverage state before testing sample masks with the reset fix. The [shader trials](shadps4-backport-review.md#targeted-shader-candidates) also identify which NaN changes still lack evidence.

Later work includes targeted upstream memory, linker and synchronization comparisons, live headset controls, seated tracking boundaries and dialogue progression. Establish steady 60 FPS in a matched heavy scene before pursuing native 120 FPS.

[Build and package](windows-build.md) · [Record and replay a route](vr-replay.md) · [Performance findings](local-vr-progress.md)
