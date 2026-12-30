# Named VR replays

Run the Windows harness from a [source checkout](https://github.com/mkrupo/DeracinePCVR/tree/main/tools/vr), with a separate build, an independent game copy, and a disposable copy of the starting save. The examples use US 01.00. When testing 01.01, use its own fully updated game copy and verify that the same inputs reach the intended scene. Keep recordings, settings snapshots, copied saves, and images in the local experiment directory. [Measurements](local-vr-progress.md)

## Checking Continue after a chapter

For the local Windows runner, restore a verified backup into
`performance-captures/chapter-continue/initial-home` with `1000` directly
inside it. Under `chapter-continue`, supply a 4,820-frame `vr-route.txt`
that selects Continue then holds still with buttons released, and a
`pc-vr/user/logo-overlay` copy. The trial reuses the night recording's
settings and FOV. With the queue idle, set `night-candidate.txt` to
`chapter-continue` and run only `night-cache-capture`. Clear the selection
when the job finishes.

The check uses full Quality output, sparse copy reuse and earlier GPU
submission. It checks the hashes of the game and system save files.
Inspect both eyes at frames 760, 2440, 3400 and 4750 to confirm the
menu actually leads to gameplay. A completed input sequence alone cannot
establish this.

## Reference scenes

These are recipes for making your own comparisons. The repository includes the replay tools. V1 recordings store head and hand poses, velocities, buttons and triggers per frame. They contain no level or checkpoint. Use your own game and a copy of your own save. Keep recordings, home folders and headset calibration private.

| Scene | Starting point and action | What to inspect |
| --- | --- | --- |
| Early classroom | Continue an early classroom save with logos shown. | Confirm the room appears in both eyes. The reference ran 4,200 inputs and checked frame 4130. |
| Past, gold | Continue from the indoor checkpoint with the globe (`16_20`). | Watch the left arrow and the date and time fade, listen for regular ticking and check the room after loading. |
| Future, blue | Continue from the snowy exterior checkpoint (`15_20`). | Check the opposite arrow and date direction, particle coverage on both sides and the snowy exterior. |
| Night exterior | Continue after the music hall, face the outside arches and hold the view still for several seconds. | Capture the same arches in both eyes before and after a timing window. Record a separate menu sequence if the other preset misses Continue. |

The two [loading comparisons](archive/through-v021.md#original-and-restored-arrow-layout) used Quality, 100% output, logo skip and 3,700 inputs. Inspect the opening at 760, arrow around 2260 with enhancements or 2440 without, and the scene at 3400. The historical [night timing windows](archive/through-v021.md#mapped-range-cache-trial) were 4581–4744 at Quality with logo skip and 5725–5888 at Balanced with logos shown. Those windows used the original loading screens. Re-establish frame numbers from captures for every new recording or timing change.

## What the replay changes

The `tools/vr/replay.ps1` harness uses its own settings for recording and playback. It removes `skip_intro` and custom environment entries, sets 75% output, enables shader depth copies, and sets the extra guest reserve and depth-image reuse to zero. A depth-reuse comparison explicitly changes reuse between passes. The driver cache and GPU buffer copying depend on the input settings. Inspect the run’s `settings.txt` and `pc-vr/user/log/shad_log.txt` before comparing timings. Use a [separate ZIP extraction](windows-build.md#build-from-source) for release validation.

The harness copies neither local overlay folder. Use a logos-shown recording with this harness. For timing-sensitive routes recorded with logo skip or enhanced loading, launch a separate extracted ZIP with matching overlays, settings, copied home and `SHADPS4_REPLAY_VR_ROUTE`. Verify the overlay messages in the log. The [Quality night profiles](archive/through-v021.md#quality-night-exterior-after-v020) used that setting with the Quality reserve enabled. The original recording depends on logo skip. Keep a logos-shown recording for packaged-default checks. The old Balanced attempts using the Quality inputs stayed in the title menu.

The [later Balanced replay](archive/through-v021.md#balanced-night-exterior-on-the-published-zip) reached the arches with a different menu sequence and logos shown. Its evidence frames are 5634 and 5714. Keep its frame numbers separate from the original recording.

## Record a first route

In Windows PowerShell, start from a checkpoint near the scene you want to measure. Close the game, leave the headset runtime ready, and choose a new recording directory below an existing experiment directory. Fill in the three example paths for your installation, experiment directory, and [separate Windows build checkout](windows-build.md).

```powershell
$lab = 'D:\lab'
$installation = 'D:\game-install'
$build = 'D:\lab\windows-build-replay'
$game = "$lab\game-copy\CUSA11919"
$record = @{
    Installation = $installation
    Build = $build
    Game = "$game\eboot.bin"
    Run = "$lab\baseline-recording"
    StartingHome = "$installation\pc-vr\user\home"
    Settings = "$installation\pc-vr\settings.txt"
    GraphicsProfile = 'balanced'
}
& .\tools\vr\replay.ps1 @record
```

The recorder copies the starting save. Play through the scene once and close the game window normally. Register the resulting directory in `vr-routes.json` in the experiment directory. Use paths relative to that directory. Each recording needs `initial-home/`, `settings.txt`, and `vr-route.txt`.

```json
{
  "baseline": "baseline-recording"
}
```

Keep a local catalog of the scene and evidence frames for each route. Record the game version, starting save, preset, logo behavior, and any recenter frame that were verified together. A replay sends poses and buttons to the game. With a different save it can enter the tutorial or stay in a menu while consuming every input. Check the target scene before using its frame timings or carrying the route over to a different version or preset.

## Run a named route

Use `list` to check the available names and frame counts, and `measure` to replay a named route from its starting save. Existing V1 recordings can be used directly.

```powershell
python tools/vr/replay.py --lab D:\lab list
python tools/vr/replay.py --lab D:\lab --installation D:\game-install --build D:\build-checkout --game D:\lab\game-copy\CUSA11919 measure baseline --graphics balanced
python tools/vr/replay.py --lab D:\lab --installation D:\game-install --build D:\build-checkout --game D:\lab\game-copy\CUSA11919 record-and-measure wilted-flower --starting-save-route baseline
```

For `wilted-flower`, continue from the cloned save, move to the character holding the wilted flower, stay still for about three seconds, grab the flower once, and hold it visibly in front of you for about five seconds. Close the game window to finish recording. The harness registers the new route and runs both desktop passes automatically. The name `baseline` continues to select the original route.

The timing pass logs consecutive frame intervals at guest handover and desktop flip. For `wilted-flower` or an explicit `--grab-frame`, the interaction report lists sample counts, median, 95th percentile and maximum in three windows relative to the grab. These span 2.0 to 0.5 seconds before, 0.25 seconds before to 0.5 seconds after, and 1 to 3 seconds after. For a general route, add `--evidence-frames` to `measure` with the frame numbers to capture in a separate pass.

The evidence pass saves both eye images before and after the grab. Check that the flower moves from the character to the player's hand before attributing the measurements to a successful pickup. The image readbacks run in their own pass so they cannot affect the reported frame times. Desktop flip cadence measures the emulator's presentation path. Headset presentation and tracking require a live check.

If a V1 recording includes a recenter confirmed by the live log, use `measure --recenter-frame <frame>` at the frame where the recorded pose changes origin. This delivers the reset notification to the game while preserving the recorded poses and buttons.

## Shorter desktop comparisons

For a quick iteration, make a local copy of a recording and retain its header and poses from frame 1 through just after the event you need. Keep its original starting save, settings, and recorded field of view. Register the copy under a new name. Compare the same uninterrupted frame range on the full and shortened routes before adopting it. A route that starts closer to an interaction needs a matching checkpoint and a fresh recording from that state.

Use the early-room route for quick comparisons and a separate late-chapter route for heavy rendering. The night exterior after the music hall is one example. Start near the transition, stand still briefly once outside, then turn toward a recognizable landmark. Verify the scene in both runs before interpreting the timing. Keep opening-logo behavior consistent with the recording so the replay reaches the same menu and chapter.

Record which optimization and cache modes are active for every comparison. For a renderer A/B test, keep both pipeline caches in the same state and capture images outside the measured interval. For a cache test, compare an empty and a saved driver cache on the same build and route.

## Compare depth image reuse

Run both orders with the same build and game copy. The harness clones the starting save for each pass, checks the expected eye size, and verifies a reuse hit in the enabled pass. The timing report uses matched flip intervals and includes median, p95, counts over 50 ms, and the longest interval. For the baseline route it also reports the longest interval around frames 3300–3450.

```powershell
$replay = @("--lab", "D:\lab", "--installation", "D:\game-install", "--build", "D:\build-checkout", "--game", "D:\lab\game-copy\CUSA11919")
python tools/vr/replay.py @replay compare-depth-reuse baseline --graphics balanced --both-orders
```

With a launcher preset, the harness skips the temporary test `Engine.ini` in the game copy. Omitting `--graphics` selects the legacy 300% comparison, including the temporary file.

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

The stock runner supports `balanced-baseline`, `balanced-depth-reuse` (both orders) and `balanced-pipeline-hitch` (signal trace and frame-only control). It waits for a running game to close. Replays use the separate game copy and clone the named route’s starting save. Verify the actual preset and route in each run, especially on an experiment checkout that may redirect a recipe. Job logs and results are in `desktop-jobs/` under the experiment directory. If Windows closes the runner during a job, inspect its `.running` request and log before submitting a fresh job. Recordings and headset checks still use the headset in person.

## Comparing held night views

Identical input routes can end up facing different scenery. In the full
Quality night recordings the raw L and R captures can both contain the
same wide source. Check the left and right halves of the composed
`-replay-output.png` at 4530 and 4750. Verify the same arches, pillars
and visible trees before comparing times.

For completed night runs with reports and captures, install Pillow 9.1+
in the analysis environment and run the following from the source checkout.
Use a manually checked reference and one or more run directories.

```powershell
python tools/vr/compare-night.py D:\lab\reference D:\lab\repeat D:\lab\trial --max-mae 2
```

The tool requires matching route hashes and output dimensions. It splits
the composed image, reduces each view to 320 × 360 grayscale, trims eight
pixels from each edge and reports the mean absolute brightness difference
on a scale from 0 to 255. Without a threshold it only reports differences.
The example threshold flags this particular view for review with exit code
1 if any eye exceeds it. Calibrate with repeat runs of your own baseline.
Lighting, animation and rendering changes can also affect the score. Always
inspect flagged frames, and check full-resolution images for small defects.
