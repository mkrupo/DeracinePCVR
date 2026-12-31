## Déraciné PCVR v0.4.0 RC1 · Local Windows candidate

This candidate targets recovery, credits playback and optional CPU and frame pacing improvements. The public download remains v0.3.1.

- The launcher verifies automatic save backups and keeps a settings recovery copy. A second launcher in the same installation is blocked. Crash logs and optional OpenXR cadence reports stay local.
- The Windows build uses matching FFmpeg 8.1.2 headers and libraries. It checks linked versions before producing the build manifest. Movie playback now handles resampler errors and converts stereo planar float audio directly.
- **Options → Graphics → Reuse memory range checks** reduced CPU time in a demanding outdoor replay on one RTX 4080. Classroom results were mixed. **Send work to the GPU earlier** reduced desktop submission delay. Both options start off. Neither guarantees a frame rate.
- Quality now uses 100% headset output, 0.2 sharpening and an eight-sample MSAA limit. Balanced retains 75%, 0.35 and four samples. Set output scale, sharpening and MSAA to Preset to adopt the new values. Existing numeric overrides are preserved. Start with Balanced on slower GPUs.

### Testing and known issues

Extract the ZIP into a new directory. Keep the existing installation intact and use a copy of your home folder. See the [player guide](playing.md) for setup and recovery.

On US 01.00 the player reached the recital across multiple development builds. A duplicated character in the recital, abrupt lighting boundaries in the school and outdoor slowdowns remain under investigation. Offline movie decoding does not verify the transition back to the title screen. Verify that transition and reload before treating the finale as complete. No full playthrough on this single build, EU support or new US 01.01 chapter save is claimed.

## Earlier release · v0.3.1 integrated loading screen setup

**Options → Game → Enhanced loading screens** now starts setup directly from the launcher. The Windows release includes an offline setup tool based on the open-source ooz decoder. No Python installation, separate DLL or additional download is required. Declining setup leaves the original screens available. Existing v0.3.0 overlays remain compatible.

The enhancements introduced in v0.3.0 increase the resolution of the date display, enlarge the blue and gold particles and shorten two scripted waits. Clock and audio playback rates remain unchanged. Actual time to gameplay varies by scene.

**Graphics presets** now set the MSAA limit to eight samples on Quality and four on Balanced and Default. Manual selections take precedence. **Original (game depth)** uses the game’s stereo presentation. The default loading panel remains at 9 m.

### First installation

1. Extract **DeracinePCVR-v0.3.1-Windows-x64.zip** into a new folder.
2. Place your complete game dump in `games/` as a folder containing `eboot.bin` or as a base-game PKG. US CUSA11919 01.00 and merged 01.01 are supported.
3. Start the OpenXR runtime, run **Play Deracine VR.bat**, choose a preset and click **Play**.

### Updating from an earlier release

Close the game and back up `pc-vr/user/home/` or your custom save directory. Extract the ZIP separately and copy the contents of the old home into the new `pc-vr/user/home/`. Transfer any required system modules, fonts and existing `logo-overlay/` or `loading-overlay/` folders under `pc-vr/user/`. Select the same game and reapply your preferences. Retain the previous installation until you verify Continue and reload.

### Optional loading enhancements

Select **Options → Game → Enhanced loading screens** and click **Set up**. The launcher verifies the selected game and creates five files in `pc-vr/user/loading-overlay/`. Game files and saves remain unchanged. Uncheck the option to restore the original screens. Select **Done → Play** to save the preference.

The loading configuration was tested on a headset with US 01.00 and by desktop replay on both US versions. A new 01.01 chapter save and reload and EU compatibility remain unverified.

[Player guide](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.1/docs/playing.md) · [Download verification](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.1/docs/windows-build.md) · [Test coverage](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.1/docs/local-vr-progress.md)
