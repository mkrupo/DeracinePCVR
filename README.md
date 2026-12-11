# Déraciné - PC VR

**Déraciné (PlayStation 4 / PlayStation VR)** adapted for PC VR via OpenXR, running on a specialized fork of the [shadPS4](https://github.com/shadps4-emu/shadPS4) emulator.

![Déraciné PCVR Gameplay](docs/screenshots/deracine_vr_gameplay.jpg)

Play FromSoftware's PSVR adventure with any modern PC VR headset:
- **Meta Quest 3 / Quest 2 / Quest Pro** (via Virtual Desktop VDXR or Meta Quest Link / AirLink)
- **Valve Index / HTC Vive** (via SteamVR OpenXR runtime)
- **Bigscreen Beyond, Pimax**, or any standard PC VR headset with an active OpenXR runtime.

> **NO GAME FILES ARE INCLUDED OR DISTRIBUTED.** You must provide your own legally dumped copy of *Déraciné* (CUSA11919, CUSA10860, CUSA09051, or CUSA11833) from your own PlayStation 4.

---

## Screenshots

| In-Game VR Gameplay | Quest 3 + Virtual Desktop (90 FPS / Ultra) |
| :---: | :---: |
| ![Gameplay](docs/screenshots/deracine_vr_gameplay.jpg) | ![Performance](docs/screenshots/deracine_vr_performance.jpg) |

---

## Acknowledgements & Credits

This project is directly built upon the pioneering VR and OpenXR architecture created by **bigmak94** in **[AstroQuest](https://github.com/bigmak94/AstroQuest)** (the PC VR and Quest adaptation of *ASTRO BOT Rescue Mission*), as well as the work of the **[shadPS4 emulator project](https://github.com/shadps4-emu/shadPS4)**.

Special thanks and full credit to:
- **[bigmak94 / AstroQuest](https://github.com/bigmak94/AstroQuest)**: For designing and implementing the Vulkan-to-OpenXR presentation pipeline (`openxr_host.cpp`, `vk_vr_exporter.cpp`), PSVR reprojection, optical tangents, and head-tracking bridge for shadPS4.
- **[shadPS4 Development Team](https://github.com/shadps4-emu/shadPS4)**: For developing the open-source PS4 emulator.

**Déraciné PC VR** extends this foundation by:
1. Implementing full **PlayStation Move motion controller emulation** (`libSceMove` and `libSceVrTracker`), as *Déraciné* strictly requires two Move controllers.
2. Mapping modern VR motion controllers (Meta Quest Touch, Valve Index Knuckles) to dual 6DoF Move controllers with haptic feedback.
3. Adding support and fixes for **Unreal Engine 4** under PSVR emulation.

---

## Requirements

1. **PC**:
   - Windows 10 or 11 (64-bit).
   - Dedicated GPU with Vulkan 1.3 support.
   - 16 GB RAM.
   - [Microsoft Visual C++ Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe).
2. **VR Headset & OpenXR Runtime**:
   - **Virtual Desktop**: Ensure Virtual Desktop Streamer is active on PC with VDXR set as OpenXR runtime (recommended at 120 Hz).
   - **SteamVR**: Set SteamVR as active OpenXR runtime in SteamVR Settings > OpenXR.
   - **Meta Quest Link**: Set Meta Quest Link as active runtime in Oculus Desktop App Settings > General.
3. **Motion Controllers**:
   - Two VR motion controllers (Meta Quest Touch, Valve Index Knuckles, Vive Wands).

---

## Source and executable

`vr-improvements` is the development branch of [mkrupo/DeracinePCVR](https://github.com/mkrupo/DeracinePCVR), based on Stefan's Déraciné PCVR source at `f6e2352`.

Extract the SHA-labelled Windows artifact for the revision you want to play. Its `build-info.json` identifies the executable and source. For local builds, see the [Windows build instructions](docs/windows-build.md).

## How to Play

1. **Place your game dump** in the `games` folder:
   - Either the extracted game folder (e.g. `games\CUSA11919\` containing `eboot.bin`, `gameproject\`, etc.)
   - Or your dumped `.pkg` package file (the launcher will automatically offer to unpack it).
2. **Start your VR headset** and connect to your PC.
3. **Run `Play Deracine VR.bat`**:
   - Choose the frame-rate cap and field of view. For CUSA11919 01.00, the graphics menu offers **Default** for your existing settings, **Balanced (200%)** for a lower render load, and **Quality (300%)** for more detail. Both presets use PS4 Pro rendering, the depth shader, and the 6 m loading panel. The settings take effect at startup.
   - With **Default** selected, edit `resolution` in `pc-vr/settings.txt` to set the output eye width. The two higher render presets generate a temporary emulator-side `Engine.ini`. The game dump and its `Engine.ini` are used as input.
   - Press **Play**.
4. Put on your headset and pick up both motion controllers.

After reaching an in-game save point, close the desktop game window to exit. If a stale pipeline cache is suspected after a startup crash, close the game and move `pc-vr\user\cache\CUSA11919` to a backup location once. The launcher disables pipeline-cache preload.

## Graphics presets

Start with **Balanced (200%)** for steadier motion. It renders the game at 1920 × 2160 per eye. **Quality (300%)** renders at 2880 × 3240 per eye for finer detail and takes longer to draw. On the recorded desktop route, median frame time was 18.04 ms at 200% and 22.77 ms at 300%. The game is slow-paced, so Quality can be a worthwhile trade-off if you prefer the sharper image. Close interactions can still feel uneven.

Open **Graphics Options** to adjust headset output scale, sharpening, edge smoothing, the game's MSAA limit, and loading screen depth. Headset output scale controls the size of the image sent to OpenXR. The preset controls the game's internal render scale. The MSAA control caps the sample count requested by the game. Choose **Play** to save changes and apply them at startup.

Both presets were checked on a Valve Index. **Quality is experimental.** Selecting it in the launcher adds 1 GiB to the emulated memory pool. A 23-minute Index test ran without a logged allocation failure with this reserve. More demanding routes can still exhaust the pool. Balanced is the recommended preset for the first quality-of-life release.

### Optional opening-logo skip

For CUSA11919 01.00, a local overlay can accelerate the opening studio logos while preserving the game’s setup and title-screen transition. The launcher offers **Skip opening logos** when it finds the expected overlay. The checkbox starts unchecked. The loading screens remain part of the game.

To create the overlay, run the included script with 64-bit Python on Windows. Provide the directory containing your own `eboot.bin` and the path to a compatible 64-bit Oodle DLL already installed on your PC. Substitute your paths in this example.

```powershell
py -3 .\tools\vr\make-logo-overlay.py --game .\games\CUSA11919 --oodle "C:\path\to\oo2core_6_win64.dll" --user .\pc-vr\user
```

The script verifies the original assets and writes the overlay under `pc-vr/user/logo-overlay/`. The Windows ZIP includes the generator. Game assets, the generated overlay, and the Oodle DLL stay local.

---

## Controls Mapping (PlayStation Move -> VR Controllers)

*Déraciné* strictly requires two motion controllers:

| PS Move Controller | Quest Touch / Index Knuckles | Function in Déraciné |
|---|---|---|
| **Move Button (T)** | Grip / Primary Trigger | Interact, inspect memories, time watch |
| **Trigger** | Index Trigger | Grab items, confirm menu selections |
| **Face Buttons** | A / B (Right), X / Y (Left) | Cross, Circle, Square, Triangle |
| **Options / Start** | Quest Touch: left Menu. Valve Index: press the left trackpad firmly, then release. | In-game pause and options |
| **Tracking** | 6DoF OpenXR Aim & Grip Poses | Hand position and orientation |

---

## Development & Technical Details

[Roadmap](docs/roadmap.md) tracks feature status, dependencies, and upcoming tests. [Local VR progress](docs/local-vr-progress.md) records measured results. [Development history](DEVELOPMENT.md) and [Stefan's v0.21.0 handoff](HANDOFF_V0.21.0.md) describe the inherited renderer and controller changes.

