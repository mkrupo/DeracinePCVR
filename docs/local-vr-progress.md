# Verification and performance findings

[Play and update](playing.md) · [Build](windows-build.md) · [Replay](vr-replay.md) · [Maintenance priorities](roadmap.md)

## v0.3.1 launcher integration

`4fecaf9` adds in-menu preparation for the selected game. `b12a4c5` adds a confirmation dialog, a link to the [setup guide](playing.md#enhanced-loading-screens) and a visible restoration instruction. The emulator and five generated files are unchanged from v0.3.0. The installed files persist independently of the preference saved by **Play**.

In `bf3f636`, the packaged `msaa=preset` setting resolves to an eight-sample limit at Quality and four otherwise. Explicit limits take precedence. This is a ceiling in `vk_instance.cpp`. Actual sampling depends on the game and device. In `openxr_host.cpp`, zero selects the original stereo projection. Positive distances use a head-relative quad.

On December 29, 2026 the Windows launcher suite passed 486 checks. Eight generator tests passed. A separate Windows test exercised the Options button, declined setup, cancelled file selection, generated all five files from US 01.00, disabled them in the same dialog, saved and re-enabled them after reopening. The test supplied confirmation and the decoder path programmatically. A visual inspection of the rendered Game tab and confirmation dialog covered one Windows display scale.

## v0.3.0 loading screens

The launcher in `6a5d56d` selects the L configuration after local setup. `ee0a658` exposes the files to the game. With the game closed, generate the files using [the included tool](windows-build.md#loading-screen-setup). Repeating setup accepts identical files. Launch with and without **Enhanced loading screens** and check for `Déraciné loading overlay enabled` at Core info level. Keep the logo option and panel distance fixed.

| Local PAK suffix | Change from stock |
| --- | --- |
| 994 | Double the front widget’s typography and layout dimensions, including omitted arrow extents. Move the closing keys 1.5 s earlier while preserving their spacing. |
| 995 and 998 | Render the front panel at 3840 × 2400 and halve its world scale. Reduce the separate level delay from 2 s to 0.5 s. |
| 996 and 997 | Scale the gold and blue particle dimensions by 2.2×. Leave shared flare textures alone. |
| 999 | Independent optional opening-logo skip, unchanged. |

All five loading files must match the pinned digests. Both US source copies produced byte-for-byte matches to L on December 29, 2026. Setup requires a trusted local Oodle decoder. The Windows ZIP contains the generator. No game files or decoder are distributed. Use the existing trial flags only on disposable copies as they create a sibling `-mods` folder outside the launcher’s control.

**Headset evidence.** The player approved L on US 01.00 Quality with the v0.2.1 executable and local trial files. The retained session covers the gold transition. The blue comparison is desktop evidence. The [matched layout checks](archive/through-v021.md#original-and-restored-arrow-layout) found the same 32-pixel arrow height in sampled frames for both directions. The original clock mesh, materials, animation rate and audio remain in use. The release restores emulator-default edge smoothing across the session. The old ZIP forced it off.

**Timing limit.** The [library experiment](archive/through-v021.md#does-the-date-animation-hold-up-continue) shortened the date hold with the level delay already at 0.5 s. Stereo resumed 1.159 s earlier in one pair. Both samples were still dark at frame 2850. Do not add the two authored reductions together as a measured speedup. Time to first input remains unmeasured.

### Integrated desktop checks

December 29, 2026 · Local Windows build `6a5d56d`, ZIP SHA-256 `9e9f1b27d4f837049d9c867ad680ac4f9591de7b96e88fa38598f41f8722cab0`. The published ZIP is a separate CI build. RTX 4080, NVIDIA 621.47, Quality 300%, 100% output, 8× MSAA limit, 0.35 sharpening, default smoothing, 60 FPS cap, 9 m preference and logo skip. Fresh extractions without saved driver caches. OS and vendor caches uncontrolled.

Replay the [3,700-input Continue sequence](vr-replay.md#reference-scenes) with copied checkpoints. Run order was 01.00 past, 01.00 future, merged 01.01 past, then 01.00 past with the option off and again with one invalid file. All five completed with unchanged copied game saves. The first three logged activation. The last two used stock screens while keeping logo skip. Check frame 760, enhanced 2260/2350 or stock 2440/2530, and the indoor room or snowy exterior at 3400. These are scene checks with image readbacks, unsuitable for timing comparisons.

The final setup hint in `fbf1ab1` passed the Windows launcher suite (447 checks). Eight Python tests cover generation, failure and preservation of existing files. The player tested the L configuration before integration. No headset run of the final ZIP is recorded here.

**Published package.** [Windows v0.3.0](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.3.0), `57825ef`, ZIP SHA-256 `e869e6491e719172331e20b76d27acbde80c1565b4a542b7087fa0ac7d5f9f1f`. A separate extraction repeated the US 01.00 past run above with identical settings, captures and starting checkpoint, a fresh driver cache and uncontrolled OS and vendor caches. All 3,700 inputs completed, both overlays activated and the copied game save remained unchanged.

## Compatibility

| Game | Evidence and limits |
| --- | --- |
| US CUSA11919 01.00 | Desktop comparisons and Index play. Progression and relaunch on the [v0.2.1 candidate](archive/through-v021.md#v021-release-candidate). |
| US CUSA11919 01.01 | Complete merged copy. [Earlier desktop, save creation and short headset tests](archive/through-v021.md#compatibility). A newly earned chapter save followed by quit and reload remains open. |
| EU CUSA11747 | Untested. US-specific options stay gated. |

## Where to resume

| Question | Evidence |
| --- | --- |
| Why are heavy scenes still slow? | [Quality night profile](archive/through-v021.md#quality-night-exterior-after-v020), [buffer scopes](archive/through-v021.md#resource-buffer-measurements), [fixed view](archive/through-v021.md#fixed-view-night-exterior). Avoid adding nested timers. |
| What shipped before v0.3.0? | [v0.2.0 renderer and cache checks](archive/through-v021.md#performance-experiments), [v0.2.1 mapped range reuse](archive/through-v021.md#mapped-range-cache-trial). The latter saved roughly 1.2–1.7 ms at the median in the stationary night exterior on one RTX 4080. |
| Which loading trials failed or overlapped? | [Panel and streaming trials](archive/through-v021.md#loading-screen-experiments), [date fade correction](archive/through-v021.md#combined-hold-and-typography-trials), [arrow layout](archive/through-v021.md#original-and-restored-arrow-layout). |
| Which renderer patches warrant another look? | [Dated upstream review](shadps4-backport-review.md) and [earlier investigations](archive/through-v021.md#earlier-investigations-and-credits). |
