# Maintenance after v0.3.0

The project can rest here. Use the [release guide](playing.md) for normal play. Reopen development for a reproducible issue or a comparison that answers a specific question. See [current findings and the trial archive](local-vr-progress.md) before repeating earlier experiments.

1. **Check compatibility during normal play.** On a separate US 01.01 copy, earn a new chapter save, quit and verify Continue. Check a blue transition in the headset with enhanced loading on. Record the title version, headset, runtime and build SHA. EU CUSA11747 still needs its own baseline.
2. **Measure before shortening another wait.** Use the same save, direction, logo setting and cache state. Compare panel entry, first visible room, first accepted input and frame pacing after the fade. The previous streaming budget trials gave little reason to raise the defaults. Preserve clock and audio timing.
3. **Investigate a specific heavy scene or visual defect.** Match a [recorded view](vr-replay.md) and inspect captures first. For edge artifacts identify the draw and coverage state before revisiting [sample masks](shadps4-backport-review.md#targeted-shader-candidates). For CPU work separate range checks, lookup, upload, waits and descriptors. Establish reliable 60 FPS in the target scene before targeting 120 FPS.

Keep release evidence in the [progress log](local-vr-progress.md). Put long trial series under `docs/archive/` with links from the summary. Keep local saves, recordings, captures and host paths private.
