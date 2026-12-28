# Déraciné PCVR roadmap

## v0.2.1 stable

[Windows v0.2.1](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.1) enables mapped range reuse for Balanced and Quality and fixes memory protection handling for every preset. It retains the original loading visuals and timing. [v0.2.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.0) is the previous baseline.

[Local RC2 checks](local-vr-progress.md#v021-release-candidate) cover both supported US versions on desktop and two US 01.00 Quality headset sessions with progression and relaunch. Check a newly earned 01.01 chapter save followed by quit and reload. EU CUSA11747 remains open for testing. The CI package is a separate build.

Use US 01.00 and a route verified with logo skip enabled for routine performance comparisons. Keep a US 01.01 smoke check for release candidates.

## v0.3.0 exploration

Start with the [visual findings and timing table](local-vr-progress.md#loading-screen-experiments) and the [replay guide](vr-replay.md). The trial overrides are local. A fresh clone includes the evidence summary and reproduction parameters. It does not include game data, private recordings or experimental binaries.

1. **Validate the [loading prototype](local-vr-progress.md#loading-overlay-prototype).** The headset tester preferred the 0.5 s wait and heard no audio issue. There was no clear preference between 1.6× and 2.2× particles. Keep the controls independent and opt-in. Check both the blue and gold effects in the headset, including a real chapter transition and a cold start, before considering a launcher option. Global flare replacements could also change conversation scenes.
2. **For sharper text**, compare [corrected H+I and J](local-vr-progress.md#combined-hold-and-typography-trials) in the headset. Use F as the 2× reference. Avoid the superseded G timing overlay. Check both directions, the moving date labels and clipping before integrating it. A larger widget canvas and higher headset output alone gave little benefit. The clock already uses a 3D model. A different pose or blue aura would require checking each transition and is still a design idea.
3. **For shorter loads**, validate the [shorter date hold](local-vr-progress.md#does-the-date-animation-hold-up-continue) separately from the level delay. Check ticking and date movement in the headset. Measure first visible scene and first accepted input. Larger streaming budgets showed little benefit on the library route. A change that only shifts a stall into the first gameplay frames is not a win.

## Deferred work

**Locate the visible edge.** Capture the responsible draw and its coverage state before testing sample masks with the reset fix. The [shader trials](shadps4-backport-review.md#targeted-shader-candidates) also identify which NaN changes still lack evidence.

Later work includes targeted upstream memory, linker and synchronization comparisons, live headset controls, seated tracking boundaries and dialogue progression. Establish steady 60 FPS in a matched heavy scene before pursuing native 120 FPS.

[Build and package](windows-build.md) · [Record and replay a route](vr-replay.md) · [Performance findings](local-vr-progress.md)
