# Déraciné PCVR

Play FromSoftware’s PlayStation VR adventure on Windows with an OpenXR headset and two motion controllers.

[**Download for Windows**](https://github.com/mkrupo/DeracinePCVR/releases/latest) · [Upgrade and keep your saves](docs/playing.md#update-from-an-earlier-release) · [Controls](docs/playing.md#controls) · [Known issues](docs/playing.md#known-issues)

![Inside the school in Déraciné VR](docs/screenshots/deracine_vr_gameplay.jpg)

## What this fork adds

- A Windows launcher with graphics presets, headset controls and [shorter loading screens](docs/playing.md#enhanced-loading-screens).
- Higher rendering resolutions with adjustable headset output, sharpening and anti-aliasing.
- [Automatic save backups](docs/playing.md#checkpoints-and-diagnostics) and protection against launching the same installation twice.

## Getting started

You’ll need 64-bit Windows 10 or 11, a Vulkan 1.3 GPU, 16 GB of RAM and your own PS4 dump of Déraciné. **No game files are included.** The US edition (CUSA11919, 01.00) has the most testing. [Other versions and setup details](docs/playing.md)

1. Extract the Windows ZIP into a new folder. Put your extracted game folder containing `eboot.bin` or your base-game PKG in `games/`.
2. Connect your headset and controllers. Make SteamVR, Virtual Desktop (VDXR) or Meta Quest Link your active OpenXR runtime.
3. Run **Play Deracine VR.bat**, choose **Balanced** and click **Play**. Press both thumbsticks together to recenter.

## Choose a preset

| Preset | When to use it |
| --- | --- |
| Default | Keep the game’s own render resolution. This is the initial setting. |
| **Balanced** | Recommended starting point for a sharper image. |
| Quality | Try the highest resolution and 100% headset output if you have GPU headroom. |
| Performance | Try lower anti-aliasing and no desktop mirror if Balanced stutters. Experimental. |

[Compare settings](docs/playing.md#presets-and-options) · [Release notes](docs/release-notes.md)

## Help improve the game

[Report a problem](https://github.com/mkrupo/DeracinePCVR/issues) with your game version, headset, runtime, GPU, preset and steps to reproduce it. Please keep game files and saves private.

[What to test next](docs/roadmap.md) · [Contributing](CONTRIBUTING.md) · [Windows build guide](docs/windows-build.md)

This fork builds on [Stefan’s Déraciné adaptation](https://github.com/stefan0704/DeracinePCVR), [bigmak94’s AstroQuest OpenXR bridge](https://github.com/bigmak94/AstroQuest) and [shadPS4](https://github.com/shadps4-emu/shadPS4). [License and credits](THIRD-PARTY-NOTICES.md)
