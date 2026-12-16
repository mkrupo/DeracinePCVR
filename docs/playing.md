# Play Déraciné on PC VR

Use 64-bit Windows 10 or 11, a Vulkan 1.3 GPU, 16 GB of RAM, and an OpenXR headset with two motion controllers. Supply your own game files. If the launcher requests the Microsoft Visual C++ x64 runtime, install it and reopen the launcher. [Microsoft runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe)

1. Extract the Windows release ZIP into its own folder. The ZIP contains the emulator and launcher.
2. Put the complete extracted game in `games/`, for example `games/CUSA11919/eboot.bin`. The launcher can also unpack a base-game PKG. For 01.01, apply the update to a copy of the complete US game and select that copy’s `eboot.bin`.
3. If you need PS4 system modules, place your own dumps under `pc-vr/user/sys_modules/`.
4. Start your headset and make its runtime active for OpenXR. Use SteamVR for Index or Vive, VDXR for Virtual Desktop, or the Meta Quest Link runtime for Link.
5. Run `Play Deracine VR.bat`, choose a preset, and click **Play**.

The launcher remembers your game path and settings. Keep a copy of `pc-vr/user/home/` when moving to a new installation.

## Controls

Use the triggers and grips to interact. Press both thumbsticks together to recenter. On Index, firmly press and release the left trackpad for the native Options menu. On Quest Touch, press the left Menu button. After the game saves, close its desktop window to quit.

## Presets and options

Balanced and Quality render at 1920 × 2160 and 2880 × 3240 per eye on the supported US game. Both send the headset an image at 75% of each rendered dimension by default, rounded by the renderer. Default uses the game’s own settings. Changing **Headset output scale** adjusts the image sent to OpenXR. **100%** sends the full rendered eye image.

Quality reuses compatible depth images to reduce GPU allocation work. This can retain up to 256 MiB of idle GPU memory. Balanced is the recommended starting preset.

| Options page | Settings |
| --- | --- |
| **Graphics** | Headset output scale, sharpening, edge smoothing, and the game’s MSAA limit. |
| **Headset** | Frame-rate cap, field of view, and loading-screen distance. Start with the 60 FPS cap. On Index, 120 Hz in SteamVR pairs evenly with it. Loading images appear at 9 m by default. |
| **Game** | Language, launcher startup, graphics cache, and optional opening-logo skip. The cache is on by default for both US versions. It saves when you quit normally and can reduce compilation hitches after relaunch. You can turn it off here. |
| **Desktop mirror** | Stereo, spectator views, or **Off while in VR**. Off skips the mirror on headset frames. The desktop window remains available for fallback and quitting. |

**Done** returns to the launcher. **Play** saves and applies changes. [Set up the optional logo skip](windows-build.md#optional-opening-logo-skip)

Use a separate installation folder when testing CUSA11747. Include the title ID, game version, headset, runtime, and build SHA from `build-info.json` in compatibility reports.
