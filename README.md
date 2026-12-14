# Déraciné PCVR

Play FromSoftware’s PSVR adventure on Windows with an OpenXR headset and two motion controllers. This fork adds rendering and stability fixes, higher-resolution presets, and a launcher for headset and graphics options.

[Download for Windows](https://github.com/mkrupo/DeracinePCVR/releases) · [Setup and controls](docs/playing.md) · [Build and verify a release](docs/windows-build.md)

![Déraciné PCVR gameplay](docs/screenshots/deracine_vr_gameplay.jpg)

## Start playing

1. Extract the Windows ZIP into its own folder.
2. Put your own Déraciné dump in `games/`. Use the complete extracted folder containing `eboot.bin` or a base-game PKG.
3. Start your headset runtime and run `Play Deracine VR.bat`. Choose **Balanced (recommended)** to start, then click **Play**.

The next release targets **US Déraciné (CUSA11919) 01.00 and 01.01**. The update has passed desktop gameplay and feature checks. The release headset and checkpoint checks are tracked in the roadmap. The EU edition (CUSA11747) is open to testers. [Compatibility and release checks](docs/roadmap.md#next-release)

| Preset | What it does |
| --- | --- |
| **Default** | Uses the game’s own render settings. |
| **Balanced (recommended)** | Uses 200% render scale for a sharper image. |
| **Quality** | Uses 300% render scale. Busy scenes can feel less fluid. |

Open **Options** for headset output, frame-rate cap, opening logos, and desktop mirror controls.

## Project

[Release roadmap](docs/roadmap.md) · [Performance findings](docs/local-vr-progress.md) · [Contributor workflow](AGENTS.md) · [License and credits](THIRD-PARTY-NOTICES.md)

Built on Stefan’s Déraciné adaptation, bigmak94’s AstroQuest OpenXR bridge, and shadPS4. [Déraciné upstream](https://github.com/stefan0704/DeracinePCVR) · [AstroQuest](https://github.com/bigmak94/AstroQuest) · [shadPS4](https://github.com/shadps4-emu/shadPS4)
