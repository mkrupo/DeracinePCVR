## Déraciné PCVR v0.4.0 release candidate

### Changes since v0.3.1

- **Save recovery.** The launcher verifies automatic backups before play and after a normal exit. It keeps a settings recovery copy, prevents concurrent sessions in one installation and records local crash diagnostics.
- **Credits playback.** The Windows build now checks that its FFmpeg headers match the linked libraries. The movie player handles audio conversion failures and packs stereo audio directly.
- **Headset color.** The OpenXR pass respects how the GPU sampled each eye image. This corrects an extra darkening step on the fallback path. Thanks to [Abomination2169](https://github.com/Abomination2169/DeracinePCVR/commit/8fc5bf77b8dcce999e76954b54e813ba316691e6) for identifying the issue.
- **Quality** uses 300% internal rendering, 100% headset output, 0.2 sharpening and up to eight MSAA samples. **Balanced** retains 200%, 75%, 0.35 and four samples. **Performance** limits MSAA to two samples and disables the desktop mirror during headset play.
- **Optional performance controls.** Reuse memory range checks under Graphics to reduce some CPU work. Send work to the GPU earlier under Headset to try shorter presentation waits. Both start off. OpenXR cadence logging is available for comparisons.

### Installation and updates

Extract into a new folder. Supply your own game files. Start your OpenXR runtime and run **Play Deracine VR.bat**. Default is selected initially. Try Balanced first if you want a sharper image.

Keep the old installation. Back up your home folder and copy its contents into the new `pc-vr/user/home/`. Transfer any required system modules, fonts and existing loading or logo overlays. Select the same game and verify Continue. Manual graphics values take precedence. Choose **Preset** for output, sharpening and MSAA to follow the selected profile.

### Test coverage and limitations

US 01.00 reached the recital across multiple development builds. Offline decoding passed for all three staff roll files. Headset confirmation of the credits transition and return to menu is pending. A duplicated figure at the recital and abrupt indoor lighting changes remain under investigation. Demanding outdoor views can still run near 30 FPS on a high-end PC. No complete single-build playthrough, lower-end GPU benchmark, new US 01.01 chapter save or EU validation is claimed.

The ZIP includes the player guide in `docs/playing.md` and verification instructions in `docs/windows-build.md`.
