# Play Déraciné on PC VR

Use 64-bit Windows 10 or 11, a Vulkan 1.3 GPU, 16 GB of RAM, and an OpenXR headset with two motion controllers. Supply your own game files. If the launcher requests the Microsoft Visual C++ x64 runtime, install it and reopen the launcher. [Microsoft runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe)

1. Extract the Windows release ZIP into its own folder. The ZIP contains the emulator and launcher.
2. Put the complete extracted game in `games/`, for example `games/CUSA11919/eboot.bin`. The launcher can also unpack a base-game PKG. For 01.01, apply the update to a copy of the complete US game and select that copy’s `eboot.bin`.
3. If you need PS4 system modules, place your own dumps under `pc-vr/user/sys_modules/`.
4. Start your headset and make its runtime active for OpenXR. Use SteamVR for Index or Vive, VDXR for Virtual Desktop, or the Meta Quest Link runtime for Link.
5. Run `Play Deracine VR.bat`, choose a preset, and click **Play**.

## Game versions

Use **US CUSA11919 01.00** if available. US 01.01 needs a merged update. A player finished the finale on a copied US 01.00 save. Reload after restarting remains unverified. EU CUSA11747 is untested. Keep different versions in separate folders.

[Controls](#controls) · [Graphics settings](#presets-and-options) · [Known issues](#known-issues) · [Save backups](#checkpoints-and-diagnostics)

## Update from an earlier release

1. Close the game. Back up the entire `pc-vr/user/home/` folder, or the custom home directory if you configured one.
2. Extract the new ZIP separately. Copy the contents of the old home into the new `pc-vr/user/home/`. Copy any required system modules, fonts and previously generated `logo-overlay/` or `loading-overlay/` folders under `pc-vr/user/`. Leave the new launcher, configuration and caches in place.
3. Select the same game and reapply your preferred options. Keep the old folder until you have checked **Continue**, quit normally and reloaded. Saves in separate folders do not sync.

## Recital fix

On a clean US 01.00 installation, **Play** automatically prepares a 61 MB file in `pc-vr/user/recital-overlay/` to hide a duplicate character in the final scene. The launcher verifies it on each launch. The game files and saves stay unchanged. Keep this generated file private.

For the original scene, clear **Options → Game → Fix duplicate character in recital** and choose **Done → Play**. After quitting, you can delete the generated folder to reclaim space. Turning the option back on prepares the file again.

If verification fails, the original scene remains active. Move the generated folder aside and retry with an unmodified US 01.00 copy. Other game versions skip this feature.

## Enhanced loading screens

This optional setting renders dates at twice the resolution, enlarges the blue and gold particles and shortens the scripted wait and date hold. The original clock and ticking retain their playback rates. The game works without this feature.

### One-time setup

1. Use a complete extracted US game. If you have a PKG, let the launcher unpack it first.
2. Open **Options → Game**, select **Enhanced loading screens** and click **Set up**. The Windows ZIP includes the setup tool. No Python installation, separate DLL or network connection is required.
3. Once the option is checked, select **Done → Play**. The game uses the prepared screens on subsequent launches.

### What changes on disk

The launcher runs `tools/vr/pcvr-setup.exe` once. It verifies the selected game’s metadata, reads the compressed loading assets and generates five small archives in `pc-vr/user/loading-overlay/`. Setup writes these files immediately after confirmation. The original game files and saves remain unchanged. The **Setup guide** link opens this page on GitHub.

### Restore the original loading screens

Uncheck **Options → Game → Enhanced loading screens** and select **Done → Play**. The next launch uses the original visuals and timing. Check the box again to reuse the prepared files. Viewing distance and opening logos have separate controls.

To remove the generated files completely, close the game and move `pc-vr/user/loading-overlay/` out of the installation. Keep `pc-vr/user/home/` in place.

### Troubleshooting

If setup fails, verify the game version and use a complete US copy without sibling `-mods`, `-UPDATE` or `-patch` folders. Old trial mods can affect the game independently. To replace a damaged overlay, close the game and move the existing `loading-overlay/` folder aside. [Standalone and command-line setup](windows-build.md#loading-screen-setup)

## Controls

Use the triggers and grips to interact. Press both thumbsticks together to recenter. On Index, firmly press and release the left trackpad for the native Options menu. On Quest Touch, press the left Menu button. After the game saves, close its desktop window to quit.

If the hands appear reversed, hold down the left thumbstick alone for about 0.7 seconds, then release it. The left controller should vibrate briefly. Repeat to switch back. This only changes the current session.

## Presets and options

The ZIP starts on **Default**. For a sharper image, try **Balanced** first. On either supported US version, the preset controls the game’s render size. **Options → Graphics → Headset output scale** controls the image sent to OpenXR.

| Preset | Game per eye | OpenXR per eye | Output | Sharpening | MSAA cap |
| --- | --- | --- | --- | --- | --- |
| Default | Chosen by the game, e.g. 1248 × 1404 | Automatic, e.g. 2160 × 2432 with the ZIP’s configured width of 2160 | Auto | 0.35 | 4× |
| Balanced | 1920 × 2160 | 1440 × 1632 | 75% | 0.35 | 4× |
| Quality | 2880 × 3240 | 2880 × 3248 | 100% | 0.2 | 8× |
| Performance (experimental) | 1920 × 2160 | 1440 × 1632 | 75% | 0.35 | 2× |

Performance uses Balanced’s render size, locks output to 75%, caps MSAA at two samples and switches the desktop mirror off during headset play. Returning to another preset restores your saved choices. The gain depends on the scene and hardware.

**Use desktop mirror colors in the headset** under **Options → Advanced** applies the desktop input color handling to the headset. The result can look brighter, especially in dark rooms. Leave this off for the familiar v0.3.1 appearance. This option does not change the game’s lighting or textures.

**Reuse memory range checks** in **Options → Advanced** is experimental and off by default. It works independently of the US graphics preset and keeps the original copy and locking rules. It remembers where a read fits without storing the game data. Disable it if you see rendering problems.

**Send work to the GPU earlier** in **Options → Advanced** is an experimental US option. It lets the GPU start at a render pass boundary after 512 draws. It is off by default. Try it if motion feels uneven in a scene that runs close to 60 fps. Disable it if you notice extra stutters or rendering errors. The option takes effect at launch. `flushDraws` in the session summary records the selected threshold.

**Log headset frame delivery every 10 seconds** in **Options → Advanced** adds counts to `pc-vr/diagnostics/latest.json` after quitting. `xrFreshPerSecond` counts newly copied frames submitted per second over complete reports, including loading screens. `xrReused` counts submissions with the previous image. Empty submissions, failed frame ends and gaps in predicted display times are separate. `xrMinHz` and `xrMaxHz` summarize the OpenXR predicted display periods sampled at report boundaries. These can differ from the requested game rate. The headset compositor may generate additional frames. Very short sessions may have no complete report.

**Game MSAA limit** follows the preset by default. Quality allows up to eight samples, Balanced and Default up to four. Actual use depends on the game and GPU. A manual selection persists across Default, Balanced and Quality. Select **Preset** to restore automatic limits.

Quality sends **100%** of each rendered dimension with 0.2 sharpening. Balanced sends **75%** with 0.35 sharpening. Choose **75%** on Quality if headset output is too demanding. Manual scale and sharpening values remain in effect across preset changes. Choose **Preset** for each to restore the profile values. The renderer rounds output dimensions up to multiples of 16. Quality also reuses compatible depth images and can retain up to 256 MiB of idle GPU memory.

| Options page | Settings |
| --- | --- |
| **Graphics** | Headset output scale, sharpening, edge smoothing, the game’s MSAA limit and graphics cache. The cache can reduce stutter on subsequent runs. |
| **Headset** | Frame-rate cap, field of view, and loading-screen distance. Start with the 60 FPS cap. On Index, 120 Hz in SteamVR pairs evenly with it. Loading images appear at 9 m by default. **Original (game depth)** uses the game’s stereo images without a fixed panel distance. |
| **Game** | Language, launcher startup, enhanced loading screens, recital fix and optional opening-logo skip. |
| **Desktop mirror** | Stereo, spectator views, or **Off while in VR**. Off skips the mirror on headset frames. The desktop window remains available for fallback and quitting. |
| **Backups** | Automatic checkpoints, manual backups and the backup folder. |
| **Advanced** | Headset frame logging, session export and experimental performance and color options. |

**Done** returns to the launcher. **Play** saves and applies changes. To restore a hidden launcher, set `menu=1` in `pc-vr/settings.txt`. [Set up the optional logo skip](windows-build.md#optional-opening-logo-skip)

Use a separate installation folder when testing CUSA11747. Include the title ID, game version, headset, runtime, and build SHA from `build-info.json` in compatibility reports.

## Checkpoints and diagnostics

**Options → Backups** controls automatic ZIPs of the entire local `pc-vr/user/home` tree.
The launcher checks for a Déraciné chapter and system file, then verifies each archived
file against its source digest before keeping the new ZIP. Identical consecutive states
share a checkpoint. Automatic rotation keeps 20 under `pc-vr/Save backups/Automatic`.
**Back up now** writes a permanent copy under `Manual`. Both buttons use the saved
location immediately. Set `backup_folder` in settings to an absolute path on another
drive for protection against disk failure. Use a separate folder per installation.
These archives can contain other profiles. Keep them private.

To restore, close the launcher and game, extract to a temporary directory, move your
current home to a new name, then copy the extracted home under pc-vr/user. Check that
home/1000 is present before launching. Keep the previous copy until Continue succeeds.

Only one launcher per installation can run. When replacing settings or updating config.json
the launcher keeps the previous file with a .previous suffix. To undo a change, close
the game and launcher, preserve the current file, then copy the previous file back.

**Options → Advanced → Export session summary** writes a limited report to `pc-vr/diagnostics/share.json`.
Review it before sharing. Local crash directories contain private raw logs.
A failed or interrupted session does not trigger a post-play checkpoint.

## Known issues

- **School lighting** can change abruptly across a hallway, especially on distant floors. The headset color option changes the whole image. Leave it off if rooms look washed out or tinted.
- **Outdoor scenes** can slow down even on fast GPUs. Try Balanced or Performance. Lower resolution may have little effect when the CPU limits the frame rate.

<details>
<summary>Final scene (spoilers)</summary>

If Yuliya appears twice or floats, check the [recital fix](#recital-fix). During the credits, press **A or B on the right controller** to skip. The stick no longer sends the skip command. Wait for the voice line after the credits.

</details>

[Report a problem](https://github.com/mkrupo/DeracinePCVR/issues) with the room and viewing direction. Mention whether the issue appears in one eye, both eyes or the desktop mirror.

## Changes in v0.4.1

See the [release notes](release-notes.md) for the recital correction, credits controls and launcher changes.

## Changes in v0.4.0

Check the source revision in
`build-info.json` when reporting results.

| Change since v0.3.1 | Starting setting | What to expect |
| --- | --- | --- |
| [Automatic save backups](#checkpoints-and-diagnostics) | On | Verified local ZIPs before play and after a normal exit when saves are present. Keep a separate backup before upgrading. |
| Launcher protection | On | One session per installation, recovery copies for settings and a local session report. |
| [Reuse memory range checks](#presets-and-options) | Off | Small CPU savings in a demanding outdoor view on one PC. Little change in a classroom. |
| Send work to the GPU earlier | Off | Reduced one part of the rendering delay in desktop tests. No consistent frame rate increase. |
| Performance preset | Optional | Lower sampling and mirror costs. Start with Default or Balanced if unsure. |
| Mirror color processing in headset | Off | Optional brighter appearance. Turn it off if shadows look washed out or tinted. |
| OpenXR cadence logging | Off | Counts new and repeated images. A 144 Hz headset can show the same game frame several times. |

For a useful comparison, keep the same save, viewpoint, headset refresh
rate and output scale. Change one option per launch. Check both eyes,
hand alignment and movement before comparing frame counts.
