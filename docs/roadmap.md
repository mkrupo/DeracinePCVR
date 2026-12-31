# What to test after v0.4.0

## Quick checks

1. **Check the release ZIP in a headset.** [Desktop checks](local-vr-progress.md#december-31-2026--published-v040-replay-checks) covered Continue and backup restoration. Verify hand assignment, recentering and settings after restarting. The release makes its brighter headset colors optional.
2. **Check US 01.01.** Complete a chapter, quit, then Continue. Record whether progress and controls survive. EU CUSA11747 needs a separate first-launch test.
3. **Compare headset colors.** Use the same dorm doorway and direction with mirror color processing off and on. Record tint and shadow detail separately from distant floor lighting. A second headset would help.

## Investigations

- **Finale spoilers.** The [integrated desktop test](local-vr-progress.md#december-31-2026--optional-recital-fix-spoilers) removed the duplicate in both eyes. On the packaged build, verify the seated character and first movement in a headset with the fix enabled. Confirm the option persists after reopening the launcher.
- **School lighting.** The [upstairs corridor comparison](local-vr-progress.md#school-capture-interpretation) showed the haze boundary before sharpening. Capture the downstairs floor or music hall ceiling at a known position. Compare with original PSVR footage before testing a shader change.
- **Outdoor slowdown.** Repeat a fixed outdoor view on a second PC. Compare Balanced and Quality, then toggle one experiment at a time. Record fresh frames and slow frames separately from headset refresh.

[How to report results](../CONTRIBUTING.md) · [Repeatable desktop tests](vr-replay.md) · [Previous measurements](local-vr-progress.md)

## Developer notes

1. **Measure before shortening another wait.** Use the same save, direction, logo setting and cache state. Compare panel entry, first visible room, first accepted input and frame pacing after the fade. The previous streaming budget trials gave little reason to raise the defaults. Preserve clock and audio timing.
2. **Investigate a specific heavy scene or visual defect.** Match a [recorded view](vr-replay.md) and inspect captures first. For edge artifacts identify the draw and coverage state before revisiting [sample masks](shadps4-backport-review.md#targeted-shader-candidates). For CPU work separate range checks, lookup, upload, waits and descriptors. Establish reliable 60 FPS in the target scene before targeting 120 FPS.

Keep release evidence in the [progress log](local-vr-progress.md). Put long trial series under `docs/archive/` with links from the summary. Keep local saves, recordings, captures and host paths private.
