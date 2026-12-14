# Déraciné PCVR

Play FromSoftware’s PSVR adventure on Windows with an OpenXR headset and two motion controllers.

[Quick start](#quick-start) · [Graphics settings](#graphics-settings) · [What changed](#what-changed-in-this-fork) · [Project references](#project-references)

> **Balanced (200%)** is the recommended starting preset for CUSA11919 01.00.

![Déraciné PCVR gameplay](docs/screenshots/deracine_vr_gameplay.jpg)

## Quick start

You’ll need 64-bit Windows 10 or 11, a Vulkan 1.3 GPU, 16 GB of RAM, an OpenXR headset with two controllers, and your own PS4 dump of Déraciné. Game files and PS4 system modules are supplied by the player. Install the [Microsoft Visual C++ x64 runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe) if the launcher requests it.

1. Extract the Windows ZIP into a new folder. Its `build-info.json` identifies the executable and source. [Windows downloads and verification](docs/windows-build.md).
2. Put the extracted game folder or your dumped PKG in `games/`. The launcher can unpack the PKG. For an extracted copy, the layout is `games/CUSA11919/eboot.bin`.
3. Start your headset and make its runtime active for OpenXR. Use SteamVR for Index and Vive, VDXR for Virtual Desktop, or the Meta Quest Link runtime for Link.
4. Run `Play Deracine VR.bat`. On **CUSA11919 01.00**, choose **Balanced (200%)** and click **Play**. The frame-rate cap defaults to **60 FPS**. **120 Hz** is a practical Index starting point for that cap.

**Controls.** Use the triggers and grips to interact. Press both thumbsticks together to recenter.

**Pause and quit.** On Index, press the left trackpad firmly and release. On Quest Touch, press the left Menu button. Once the game saves, close its desktop window to quit.

The headset-tested game is **US Déraciné (CUSA11919, APP_VER 01.00)**. The US 01.01 update reached early gameplay on desktop with Default settings and passed initial tutorial save creation and readback. Headset and later checkpoint checks are pending. The EU edition (CUSA11747) remains unverified. The graphics presets, optional opening-logo skip, and Vulkan driver cache require US 01.00. If you need system modules, place your own dumps under `pc-vr/user/sys_modules/`. [01.01 desktop test](docs/local-vr-progress.md#cusa11919-0101-desktop-compatibility)

## Graphics settings

| Preset | What you get |
| --- | --- |
| **Default** | Uses your existing game settings and automatic headset output sizing. |
| **Balanced (200%)** | Recommended. **1920 × 2160** game render size per eye and **1440 × 1632** headset output at the preset scale. |
| **Quality (300%)** | Experimental. **2880 × 3240** game render size per eye and **2160 × 2432** headset output at the preset scale. Heavy scenes can feel less fluid. Quality reserves an extra 1 GiB of guest memory. |

Open **Options → Graphics** to tune what you see. **Headset** contains the frame-rate cap and field of view, **Game** contains language and startup settings, and **Desktop mirror** controls the window. **Off while in VR** skips the desktop render and presentation for frames handed to the headset. The window stays open and can show fallback frames when a headset frame is unavailable. **Done** returns to the Play screen. **Play** saves and applies your choices.

| Option | What it changes |
| --- | --- |
| **Headset output scale** | Scales each dimension of the current render before it goes to OpenXR. Balanced and Quality use **Preset (75%)**. **100% of game render size** sends the full rendered eye image, with dimensions rounded for the renderer. **Automatic** can use a larger output size from the existing resolution setting. |
| **Headset sharpening** | Makes fine details stand out. Try a lower setting if object outlines look too harsh. |
| **Game MSAA limit** | Caps the multisampling requested by the game. A lower cap can reduce GPU work at the cost of rougher edges where the game uses MSAA. |
| **Headset edge smoothing** | Smooths jagged edges in the presented image. Leave it at the preset or existing setting for your first run. |
| **Loading screen depth** | Adjusts how far away loading images appear. The default is **9 m**. Choose **Original** to use the game's original presentation. |

On development builds that offer it, **Options → Game → Reuse Vulkan driver cache** can reduce hitches on relaunch with CUSA11919 01.00. It starts off and saves when you close the desktop window normally. The cache is local to the emulator build, GPU, and driver. [Cache measurements](docs/local-vr-progress.md#vulkan-driver-pipeline-cache-experiment)

## What changed in this fork

- **Cleaner graphics.** Preserving the game’s anisotropic filtering requests resolved the red tint seen in the tested menus and surfaces.
- **Higher-resolution presets and more control.** The presets apply PS4 Pro render scale at startup through a temporary emulator-side configuration. A shader path reduces synchronization waits for two large depth copies in the tested CUSA11919 01.00 route. The headset output size remains independently adjustable. [Performance measurements](docs/local-vr-progress.md#performance-experiments)
- **Stability fixes.** The Vulkan renderer uses dedicated staging memory for GPU-to-CPU buffer transfers that exceed its shared download buffer. The launcher includes Stefan’s pipeline-cache startup fix and keeps existing cache files.
- **Optional opening-logo skip.** Add a local overlay to unlock **Options → Game → Skip opening logos**. It fast-forwards the studio logos while the game completes its startup. [Set up the logo skip](docs/windows-build.md#optional-opening-logo-skip).

GitHub Actions builds Windows release ZIPs with a source SHA, a checksum, and a build attestation. [Releases](https://github.com/mkrupo/DeracinePCVR/releases) [Playback tests and measurements](docs/local-vr-progress.md) · [Release roadmap](docs/roadmap.md)

## Project references

| Topic | Reference |
| --- | --- |
| Build, package, and optional setup | [Windows build guide](docs/windows-build.md) |
| Testing and local workflow | [Agent instructions](AGENTS.md) · [Named desktop replays](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/docs/vr-replay.md) |
| Performance investigations | [Prior trials and current priorities](docs/roadmap.md#using-prior-measurements) |
| Upstream branches and patch candidates | [Upstream and backport review](docs/shadps4-backport-review.md) |
| Renderer and OpenXR history | [Development notes](DEVELOPMENT.md) · [Stefan’s historical handoff](HANDOFF_V0.21.0.md) |
| Licensing | [GPL license](LICENSE) · [Third-party notices](THIRD-PARTY-NOTICES.md) |

This fork builds on Stefan’s Déraciné adaptation at `f6e2352`, bigmak94’s AstroQuest OpenXR and PSVR bridge, and the shadPS4 emulator. Render-scale testing also drew on s-ilent’s parallel Déraciné work. [Stefan’s source revision](https://github.com/stefan0704/DeracinePCVR/commit/f6e23524b2e5813ed6fc6e5fdfb276c9e22a6794) · [AstroQuest](https://github.com/bigmak94/AstroQuest) · [shadPS4](https://github.com/shadps4-emu/shadPS4) · [s-ilent’s render settings notes](https://github.com/s-ilent/DeracinePCVR/blob/main/docs/psvr-morpheus-ue4-settings.md)
