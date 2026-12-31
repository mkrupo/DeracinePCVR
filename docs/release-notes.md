## Déraciné PCVR v0.4.1

- **Recital fix.** On clean US 01.00 copies the launcher prepares a local 61 MB file on first play to hide the extra character. [Restore the original scene](https://github.com/mkrupo/DeracinePCVR/blob/v0.4.1/docs/playing.md#recital-fix) under **Options → Game**.
- **Credits controls.** On supported US builds, press A or B on the right controller to skip the credits. Turning the stick cannot skip them. Holding the stick down no longer triggers a diagnostic capture by default.
- **Launcher.** Presets describe image quality and GPU cost. Graphics now includes the cache setting. Diagnostics and experimental settings are together under **Advanced**. Existing preferences still apply.

### Installation

- **First installation.** Extract the Windows ZIP into a new folder. Add your own game to `games/`, connect your headset and run **Play Deracine VR.bat**. [Setup guide](https://github.com/mkrupo/DeracinePCVR/blob/v0.4.1/docs/playing.md)
- **Updating.** Back up your saves before upgrading. Extract into a separate folder and follow [Update and keep saves](https://github.com/mkrupo/DeracinePCVR/blob/v0.4.1/docs/playing.md#update-from-an-earlier-release). Keep the old installation until you verify Continue.

### Verification and limitations

Valve Index testing confirmed the corrected US 01.00 recital and completion of the US 01.01 finale from an existing save on development builds. The duplicate character can still appear on 01.01. Reload after restart on 01.01 and EU compatibility remain unverified. The final A/B mapping passed automated tests and awaits headset confirmation.

[Previous release](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.4.0)
