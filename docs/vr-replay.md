# Named VR replays

The Windows harness in [tools/vr](../tools/vr) uses a separate build, an independent copy of the CUSA11919 01.00 game, and a disposable copy of the starting save. Keep recordings, settings snapshots, copied saves, and images in the local experiment directory.

Create a local `vr-routes.json` in the experiment directory. Map a name such as `baseline` to an existing recording directory. Paths are relative to that experiment directory. Each recording needs `initial-home/`, `settings.txt`, and `vr-route.txt`. Existing V1 recordings can be used without converting them. The `list` command prints the available names and frame counts.

```powershell
python tools/vr/replay.py --lab D:\lab list
python tools/vr/replay.py --lab D:\lab --installation D:\game-install --build D:\build-checkout --game D:\lab\game-copy\CUSA11919 measure baseline
python tools/vr/replay.py --lab D:\lab --installation D:\game-install --build D:\build-checkout --game D:\lab\game-copy\CUSA11919 record-and-measure wilted-flower --starting-save-route baseline
```

For `wilted-flower`, continue from the cloned save, move to the character holding the wilted flower, stay still for about three seconds, grab the flower once, and hold it visibly in front of you for about five seconds. Close the game window to finish recording. The harness registers the new route and runs both desktop passes automatically. The name `baseline` continues to select the original route.

The timing pass measures consecutive frame intervals at guest handover and desktop flip. Windows relative to the final grip press are 2.0 to 0.5 seconds before, 0.25 seconds before to 0.5 seconds after, and 1 to 3 seconds after. The report lists sample counts, median, 95th percentile, and maximum. To target a different grip event in an existing recording, pass `--grab-frame` to `measure`.

The evidence pass saves both eye images before and after the grab. Check that the flower moves from the character to the player's hand before attributing the measurements to a successful pickup. The image readbacks run in their own pass so they cannot affect the reported frame times. Desktop flip cadence measures the emulator's presentation path. Headset presentation and tracking require a live check.

If a V1 recording includes a recenter confirmed by the live log, use `measure --recenter-frame <frame>` at the frame where the recorded pose changes origin. This delivers the reset notification to the game while preserving the recorded poses and buttons.
