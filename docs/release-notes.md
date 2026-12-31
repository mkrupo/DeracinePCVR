## v0.4.1 candidate

- **Recital fix.** On clean US 01.00 copies the launcher prepares a local 61 MB file on first play to hide the extra character. [Restore the original scene](playing.md#recital-fix) under **Options → Game**.
- **Credits controls.** On supported US builds, press A or B on the right controller to skip the credits. Turning the stick cannot skip them. Holding the stick down no longer triggers a diagnostic capture by default.
- **Launcher.** Presets describe image quality and GPU cost. Graphics now includes the cache setting. Diagnostics and experimental settings are together under **Advanced**. Existing preferences still apply.

[First-time setup](playing.md) · [Update and keep saves](playing.md#update-from-an-earlier-release)

## Déraciné PCVR v0.4.0

### Changes since v0.3.1

- **Save recovery.** The launcher verifies automatic backups before play and after a normal exit. It keeps a settings recovery copy, prevents concurrent sessions in one installation and records local crash diagnostics.
- **Credits playback.** The Windows build now checks that its FFmpeg headers match the linked libraries. The movie player handles audio conversion failures and packs stereo audio directly.
- **Headset color.** The original appearance remains the default. Try **Use mirror color processing in headset** under Graphics for a brighter alternative. Some rooms may appear washed out or tinted. Thanks to [Abomination2169](https://github.com/Abomination2169/DeracinePCVR/commit/8fc5bf77b8dcce999e76954b54e813ba316691e6) for the input encoding change.
- **Quality** uses 300% internal rendering, 100% headset output, 0.2 sharpening and up to eight MSAA samples. **Balanced** retains 200%, 75%, 0.35 and four samples. **Performance** limits MSAA to two samples and disables the desktop mirror during headset play.
- **Optional performance controls.** Reuse memory range checks under Graphics to reduce some CPU work. Send work to the GPU earlier under Headset to try shorter presentation waits. Both start off. OpenXR cadence logging is available for comparisons.

### Installation and updates

Extract into a new folder. Supply your own game files. Start your OpenXR runtime and run **Play Deracine VR.bat**. Default is selected initially. Try Balanced first if you want a sharper image.

Keep the old installation. Back up your home folder and copy its contents into the new `pc-vr/user/home/`. Transfer any required system modules, fonts and existing loading or logo overlays. Select the same game and verify Continue. Manual graphics values take precedence. Choose **Preset** for output, sharpening and MSAA to follow the selected profile.

### Test coverage and limitations

One player completed the US 01.00 campaign from start to finish on Valve Index across development builds. After a credits crash in earlier builds, the player resumed from the finale checkpoint on v0.4.0 RC1, saw the credits begin, heard the following dialogue and returned to the title menu. The session exited normally and the automatic backup matched the updated save.

A character can appear twice and float during the recital. Some indoor surfaces show abrupt lighting changes. Demanding outdoor views can still run near 30 FPS on a high-end PC. Testing did not cover a full campaign on one build, completion of every collectible, EU compatibility or earning and reloading a new chapter save on US 01.01.

The ZIP includes the player guide in `docs/playing.md` and verification instructions in `docs/windows-build.md`.
