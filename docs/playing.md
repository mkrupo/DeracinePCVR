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

The ZIP starts on **Default**. For a sharper image, try **Balanced** first. On either supported US version, the preset controls the game’s render size. **Options → Graphics → Headset output scale** controls the image sent to OpenXR.

| Preset | Game render size per eye | OpenXR size per eye with preset output |
| --- | --- | --- |
| Default | Chosen by the game, e.g. 1248 × 1404 | Automatic, e.g. 2160 × 2432 with the ZIP’s configured width of 2160 |
| Balanced | 1920 × 2160 | 1440 × 1632 |
| Quality | 2880 × 3240 | 2160 × 2432 |

Balanced and Quality use 75% of each rendered dimension. Choose **100%** to send the full rendered size. The renderer rounds output dimensions up to multiples of 16. Quality also reuses compatible depth images and can retain up to 256 MiB of idle GPU memory.

| Options page | Settings |
| --- | --- |
| **Graphics** | Headset output scale, sharpening, edge smoothing, and the game’s MSAA limit. |
| **Headset** | Frame-rate cap, field of view, and loading-screen distance. Start with the 60 FPS cap. On Index, 120 Hz in SteamVR pairs evenly with it. Loading images appear at 9 m by default. |
| **Game** | Language, launcher startup, graphics cache, and optional opening-logo skip. The cache is on by default for both US versions. It saves when you quit normally and can reduce compilation hitches after relaunch. You can turn it off here. |
| **Desktop mirror** | Stereo, spectator views, or **Off while in VR**. Off skips the mirror on headset frames. The desktop window remains available for fallback and quitting. |

**Done** returns to the launcher. **Play** saves and applies changes. [Set up the optional logo skip](windows-build.md#optional-opening-logo-skip)

Use a separate installation folder when testing CUSA11747. Include the title ID, game version, headset, runtime, and build SHA from `build-info.json` in compatibility reports.
