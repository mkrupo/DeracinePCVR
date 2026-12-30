# Maintenance priorities

The current release is intended for maintenance. Prioritize reproducible defects and controlled comparisons. See [current findings and the trial archive](local-vr-progress.md) before repeating earlier experiments.

## Before a maintenance release

| Area | Evidence in development | Next check |
| --- | --- | --- |
| Recovery | [Index session and restored Continue](local-vr-progress.md#december-30-2026--index-chapter-completion) on US 01.00 | Start the packaged launcher with a copied home. Verify settings survive relaunch and Continue reaches playable input. |
| Headset | Index at 144 Hz on 107f7a6 | Check the newer launcher with the 512-draw setting recorded. Verify hand assignment on a fresh start and after Continue. |
| Performance | [Preset trials](archive/december-paired-trials.md) and [Quality timing](archive/quality-timing.md) on one RTX 4080 | Keep both renderer experiments opt-in. Repeat on other hardware before recommending defaults. |
| Packaging | Windows build and launcher checks run locally | Review release notes for the intended version before tagging. The existing notes describe v0.3.1. |

## Continued testing

1. **Check compatibility during normal play.** On a separate US 01.01 copy, earn a new chapter save, quit and verify Continue. Check a blue transition in the headset with enhanced loading on. Record the title version, headset, runtime and build SHA. EU CUSA11747 still needs its own baseline.
2. **Measure before shortening another wait.** Use the same save, direction, logo setting and cache state. Compare panel entry, first visible room, first accepted input and frame pacing after the fade. The previous streaming budget trials gave little reason to raise the defaults. Preserve clock and audio timing.
3. **Investigate a specific heavy scene or visual defect.** Match a [recorded view](vr-replay.md) and inspect captures first. For edge artifacts identify the draw and coverage state before revisiting [sample masks](shadps4-backport-review.md#targeted-shader-candidates). For CPU work separate range checks, lookup, upload, waits and descriptors. Establish reliable 60 FPS in the target scene before targeting 120 FPS.

Keep release evidence in the [progress log](local-vr-progress.md). Put long trial series under `docs/archive/` with links from the summary. Keep local saves, recordings, captures and host paths private.
