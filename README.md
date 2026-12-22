# Déraciné PCVR

Play FromSoftware’s PSVR adventure on Windows with an OpenXR headset and two motion controllers. This fork adds rendering and stability fixes, higher-resolution presets, and a launcher for headset and graphics options.

[Download for Windows](https://github.com/mkrupo/DeracinePCVR/releases) · [Setup and controls](docs/playing.md) · [Build and verify a release](docs/windows-build.md)

![Déraciné PCVR gameplay](docs/screenshots/deracine_vr_gameplay.jpg)

## Start playing

1. Extract the Windows ZIP into its own folder.
2. Put your own Déraciné dump in `games/`. Use the complete extracted folder containing `eboot.bin` or a base-game PKG.
3. Start your headset runtime and run `Play Deracine VR.bat`. The ZIP starts on **Default**. We recommend selecting **Balanced** for your first session, then clicking **Play**.

**[Version 0.2.1](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.2.1).** Balanced and Quality now reuse validated memory ranges to reduce CPU work in busy scenes. A memory protection fix also applies to Default. Loading visuals and timing are unchanged. [Test results and limits](docs/local-vr-progress.md#v021-release-candidate)

This release supports **US Déraciné (CUSA11919) 01.00 and 01.01**. The release candidate passed desktop checks on both versions and headset play on 01.00. Chapter progression on 01.01 remains unverified. The EU edition (CUSA11747) is open to testers. [Compatibility and test coverage](docs/local-vr-progress.md#compatibility)

| Preset | What it does |
| --- | --- |
| **Default** | Uses the game’s own render settings. |
| **Balanced (recommended)** | Uses 200% render scale for a sharper image. |
| **Quality** | Uses 300% render scale. Busy scenes can feel less fluid. |

Balanced and Quality send 75% of each rendered dimension to OpenXR by default. Change **Headset output scale** under **Options → Graphics**. Options also includes the frame-rate cap, opening logos, and desktop mirror controls.

## Project

[Release roadmap](docs/roadmap.md) · [Performance findings](docs/local-vr-progress.md) · [Loading experiments](docs/local-vr-progress.md#loading-screen-experiments) · [Contributor workflow](AGENTS.md) · [License and credits](THIRD-PARTY-NOTICES.md)

Built on Stefan’s Déraciné adaptation, bigmak94’s AstroQuest OpenXR bridge, and shadPS4. [Déraciné upstream](https://github.com/stefan0704/DeracinePCVR) · [AstroQuest](https://github.com/bigmak94/AstroQuest) · [shadPS4](https://github.com/shadps4-emu/shadPS4)
