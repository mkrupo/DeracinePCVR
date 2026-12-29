# Play Déraciné on PC VR

Use 64-bit Windows 10 or 11, a Vulkan 1.3 GPU, 16 GB of RAM, and an OpenXR headset with two motion controllers. Supply your own game files. If the launcher requests the Microsoft Visual C++ x64 runtime, install it and reopen the launcher. [Microsoft runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe)

1. Extract the Windows release ZIP into its own folder. The ZIP contains the emulator and launcher.
2. Put the complete extracted game in `games/`, for example `games/CUSA11919/eboot.bin`. The launcher can also unpack a base-game PKG. For 01.01, apply the update to a copy of the complete US game and select that copy’s `eboot.bin`.
3. If you need PS4 system modules, place your own dumps under `pc-vr/user/sys_modules/`.
4. Start your headset and make its runtime active for OpenXR. Use SteamVR for Index or Vive, VDXR for Virtual Desktop, or the Meta Quest Link runtime for Link.
5. Run `Play Deracine VR.bat`, choose a preset, and click **Play**.

## Update from an earlier release

1. Close the game. Back up the entire `pc-vr/user/home/` folder, or the custom home directory if you configured one.
2. Extract the new ZIP separately. Copy the contents of the old home into the new `pc-vr/user/home/`. Copy any required system modules, fonts and previously generated `logo-overlay/` or `loading-overlay/` folders under `pc-vr/user/`. Leave the new launcher, configuration and caches in place.
3. Select the same game and reapply your preferred options. Keep the old folder until you have checked **Continue**, quit normally and reloaded. Saves in separate folders do not sync.

## Enhanced loading screens

This optional setting renders dates at twice the resolution, enlarges the blue and gold particles and shortens the scripted wait and date hold. The original clock and ticking retain their playback rates. The game works without this feature.

### One-time setup

1. Install 64-bit Python 3 if necessary. Use a complete extracted US game. If you have a PKG, let the launcher unpack it first.
2. In v0.3.1, open **Options → Game** and select **Enhanced loading screens**. Review the description and click **Choose DLL…**. In v0.3.0, close the game, run **Set up loading screens.bat** and select the extracted game’s `eboot.bin`.
3. Select a trusted 64-bit Oodle decoder from a game you have installed. Search its installation folder for `oo2core_*_win64.dll`, for example `oo2core_6_win64.dll`. The decoder decompresses the source files. Setup loads the DLL as executable code, so use a trusted installation and avoid standalone DLL downloads. If you do not have a compatible decoder, cancel setup.
4. After verification, the option appears checked. Select **Done → Play** to save your preference.

### What changes on disk

Setup reads the selected game’s metadata and loading assets, verifies their hashes and writes five small archives to `pc-vr/user/loading-overlay/`. This happens when you select the DLL. The game files and saves remain unchanged. The decoder and generated files stay local. The **Setup guide** link opens this page on GitHub.

### Restore the original loading screens

Uncheck **Options → Game → Enhanced loading screens** and select **Done → Play**. The next launch uses the original visuals and timing. Check the box again to reuse the prepared files. Viewing distance and opening logos have separate controls.

To remove the generated files completely, close the game and move `pc-vr/user/loading-overlay/` out of the installation. Keep `pc-vr/user/home/` in place.

### Troubleshooting

If setup fails, verify the game version and use a complete US copy without sibling `-mods`, `-UPDATE` or `-patch` folders. Old trial mods can affect the game independently. To replace a damaged overlay, close the game and move the existing `loading-overlay/` folder aside. [Standalone and command-line setup](windows-build.md#loading-screen-setup)

## Controls

Use the triggers and grips to interact. Press both thumbsticks together to recenter. On Index, firmly press and release the left trackpad for the native Options menu. On Quest Touch, press the left Menu button. After the game saves, close its desktop window to quit.

## Presets and options

The ZIP starts on **Default**. For a sharper image, try **Balanced** first. On either supported US version, the preset controls the game’s render size. **Options → Graphics → Headset output scale** controls the image sent to OpenXR.

| Preset | Game render size per eye | OpenXR size per eye with preset output |
| --- | --- | --- |
| Default | Chosen by the game, e.g. 1248 × 1404 | Automatic, e.g. 2160 × 2432 with the ZIP’s configured width of 2160 |
| Balanced | 1920 × 2160 | 1440 × 1632 |
| Quality | 2880 × 3240 | 2160 × 2432 |

**Game MSAA limit** follows the preset by default. Quality allows up to eight samples, Balanced and Default up to four. Actual use depends on the game and GPU. A manual selection persists across presets. Select **Preset** to restore automatic limits.

Balanced and Quality use 75% of each rendered dimension. Choose **100%** to send the full rendered size. The renderer rounds output dimensions up to multiples of 16. Quality also reuses compatible depth images and can retain up to 256 MiB of idle GPU memory.

| Options page | Settings |
| --- | --- |
| **Graphics** | Headset output scale, sharpening, edge smoothing, and the game’s MSAA limit. |
| **Headset** | Frame-rate cap, field of view, and loading-screen distance. Start with the 60 FPS cap. On Index, 120 Hz in SteamVR pairs evenly with it. Loading images appear at 9 m by default. **Original (game depth)** uses the game’s stereo images without a fixed panel distance. |
| **Game** | Language, launcher startup, enhanced loading screens, graphics cache and optional opening-logo skip. The cache is on by default for both US versions. It saves when you quit normally and can reduce compilation hitches after relaunch. You can turn it off here. |
| **Desktop mirror** | Stereo, spectator views, or **Off while in VR**. Off skips the mirror on headset frames. The desktop window remains available for fallback and quitting. |

**Done** returns to the launcher. **Play** saves and applies changes. To restore a hidden launcher, set `menu=1` in `pc-vr/settings.txt`. [Set up the optional logo skip](windows-build.md#optional-opening-logo-skip)

Use a separate installation folder when testing CUSA11747. Include the title ID, game version, headset, runtime, and build SHA from `build-info.json` in compatibility reports.
