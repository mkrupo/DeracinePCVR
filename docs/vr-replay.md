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

## Compare depth image reuse

Run both orders with the same build and game copy. The harness clones the starting save for each pass, checks the expected eye size, and verifies a reuse hit in the enabled pass. The timing report uses matched flip intervals and includes median, p95, counts over 50 ms, and the longest interval. For the baseline route it also reports the longest interval around frames 3300–3450.

```powershell
$replay = @("--lab", "D:\lab", "--installation", "D:\game-install", "--build", "D:\build-checkout", "--game", "D:\lab\game-copy\CUSA11919")
python tools/vr/replay.py @replay compare-depth-reuse baseline --graphics balanced --both-orders
```

With a launcher preset, the harness skips the temporary test `Engine.ini` in the game copy. Omitting `--graphics` preserves the legacy 300% comparison. The replay sets the guest pool reserve to zero for timing consistency.

Capture corresponding eyes and desktop output in separate runs when checking visual equivalence. For the flower reading route, use the matching recorded recenter.

```powershell
python tools/vr/replay.py @replay compare-depth-reuse wilted-flower-read-check --graphics balanced --recenter-frame 4821 --evidence-only --evidence-frames 4780 4910 4980
```

## Attribute the baseline hitch

Use a Windows build with the compile trace and record the Balanced baseline with signal tracing. Analyze its log on any host with Python.

```powershell
python tools/vr/replay.py @replay measure baseline --graphics balanced --trace-signals
python tools/vr/replay.py --lab D:\lab analyze-compile-trace D:\lab\capture\pc-vr\user\log\shad_log.txt
```

The report selects the longest flip gap around frames 3300–3450. It matches shader modules and graphics pipeline constructors on the GPU command processor to their enclosing graphics lists. Spans are clipped to the selected gap, and covered time counts overlaps once. New traces show time inside shader translation, SPIR-V emission, shader module creation, and the Vulkan graphics pipeline creation call. Translation checkpoints break out decoding, control flow, SSA, user data flattening, resource tracking, and other IR passes. These measurements and shader patch lookup are included in their enclosing spans. Older traces still report the enclosing spans. The remaining gap includes other work and waits. Repeat the timing pass with frame-only logging before comparing performance.

## Queue desktop experiments from WSL

Start the runner once in a signed-in Windows desktop session. It reads desktop jobs from the experiment directory on the shared drive and executes them sequentially. Leave the window open between jobs. Press Ctrl+C while it is idle to stop it.

```powershell
python tools/vr/desktop-jobs.py --lab D:\lab serve --installation D:\game-install --game D:\lab\game-copy\CUSA11919
```

Submit jobs and check their status from WSL using the same experiment directory. Supply the name of a clean `windows-build-*` checkout directly under that directory and its full Git SHA. Add `--build-first` when the checkout needs a Windows build. The replay verifies the Windows build manifest and executable before starting.

```bash
lab=/mnt/d/lab
checkout=windows-build-compile-trace
revision=$(git -C "$lab/$checkout" rev-parse HEAD)
python3 -B tools/vr/desktop-jobs.py --lab "$lab" submit balanced-pipeline-hitch \
  --build "$checkout" --revision "$revision" --build-first
python3 -B tools/vr/desktop-jobs.py --lab "$lab" status
```

The runner supports the Balanced baseline, both depth-reuse orders, and the pipeline trace followed by its frame-only control. It waits for a running game to close. Replays use the separate game copy and clone the named route's starting save. Job logs and results are in `desktop-jobs/` under the experiment directory. If Windows closes the runner during a job, inspect its `.running` request and log before submitting a fresh job. Recordings and headset checks still use the headset in person.
