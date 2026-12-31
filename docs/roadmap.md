# What to test for v0.4.1 and beyond

## Quick checks

1. **Check credits input in the [candidate](local-vr-progress.md#december-31-2026--v041-candidate).** Verify ordinary turns during play. At the credits prompt, hold the right stick to the right for two seconds. Playback should continue. Press A or B on the right controller to skip. Check the following voice line and return to the title.
2. **Check US 01.01 progression.** The finale completed on a copied US 01.00 save. Restart and check the completion status in Load Game. Record whether progress and controls survive. EU CUSA11747 needs a separate first-launch test.
3. **Compare headset colors.** Use the same dorm doorway and direction with mirror color processing off and on. Record tint and shadow detail separately from distant floor lighting. A second headset would help.

## Investigations

- **School lighting.** The [upstairs corridor comparison](local-vr-progress.md#school-capture-interpretation) showed the haze boundary before sharpening. Capture the downstairs floor or music hall ceiling at a known position. Compare with original PSVR footage before testing a shader change.
- **Outdoor slowdown.** Repeat a fixed outdoor view on a second PC. Compare Balanced and Quality, then toggle one experiment at a time. Record fresh frames and slow frames separately from headset refresh.

[How to report results](../CONTRIBUTING.md) · [Repeatable desktop tests](vr-replay.md) · [Previous measurements](local-vr-progress.md)

## Developer notes

1. **Measure before shortening another wait.** Use the same save, direction, logo setting and cache state. Compare panel entry, first visible room, first accepted input and frame pacing after the fade. The previous streaming budget trials gave little reason to raise the defaults. Preserve clock and audio timing.
2. **Investigate a specific heavy scene or visual defect.** Match a [recorded view](vr-replay.md) and inspect captures first. For edge artifacts identify the draw and coverage state before revisiting [sample masks](shadps4-backport-review.md#targeted-shader-candidates). For CPU work separate range checks, lookup, upload, waits and descriptors. Establish reliable 60 FPS in the target scene before targeting 120 FPS.

Keep release evidence in the [progress log](local-vr-progress.md). Put long trial series under `docs/archive/` with links from the summary. Keep local saves, recordings, captures and host paths private.
