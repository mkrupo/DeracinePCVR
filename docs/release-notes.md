## Déraciné PCVR v0.3.0 · Loading screens

The new loading screens render dates at twice the resolution, keep the direction arrows aligned and enlarge both blue and gold particles. A shorter date hold and a 0.5 s scripted wait leave the clock and ticking at their original pace. Actual time to gameplay varies by scene. Headset edge smoothing now follows the emulator default, on, and remains adjustable under **Options → Graphics**.

### First installation

1. Download **DeracinePCVR-v0.3.0-Windows-x64.zip** and extract it to a new folder.
2. Put your own complete game in `games/`. Use the folder containing `eboot.bin` or a base-game PKG. US CUSA11919 01.00 and merged 01.01 are supported.
3. Start your OpenXR runtime and run **Play Deracine VR.bat**. Try **Balanced** for a sharper image.

### Updating and keeping your save

Close the game, back up `pc-vr/user/home/` or your custom save location, and extract the ZIP separately. Copy the contents of the old home into the new `pc-vr/user/home/`. Bring your own system modules, fonts and optional logo overlay if used. Select the same game and reapply your settings. Keep the old folder until Continue and a fresh reload work.

### Enable the new screens

After extraction of the game, close it and run **Set up loading screens.bat** once. Select your game’s `eboot.bin` and a trusted local `oo2core_*_win64.dll`. Setup uses 64-bit Python 3 with Tk. Neither the game nor the decoder is included.

**Options → Game → Enhanced loading screens** starts checked after setup. Uncheck it and click **Done → Play** to restore original visuals and timing. Without setup the original screens work as usual. Opening-logo skip is independent.

Desktop replays covered both US versions. The loading configuration was tried in a headset on US 01.00. A new 01.01 chapter save and reload and the EU edition remain unverified.

[Player guide](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.0/docs/playing.md) · [Verify the download](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.0/docs/windows-build.md) · [Evidence and limits](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.0/docs/local-vr-progress.md)
