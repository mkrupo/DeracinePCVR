# Déraciné PCVR

Play FromSoftware’s PSVR adventure on Windows with an OpenXR headset and two motion controllers. This fork adds rendering and stability fixes, higher-resolution presets, and a launcher for headset and graphics options.

[Download v0.3.0 for Windows](https://github.com/mkrupo/DeracinePCVR/releases/tag/v0.3.0) · [First setup](docs/playing.md) · [Update and keep your save](docs/playing.md#update-from-an-earlier-release) · [Controls](docs/playing.md#controls)

![Déraciné PCVR gameplay](docs/screenshots/deracine_vr_gameplay.jpg)

## Start playing

1. Extract the Windows ZIP into its own folder. Put your complete game dump in `games/` as an extracted folder containing `eboot.bin` or a base-game PKG.
2. Start your headset runtime and run **Play Deracine VR.bat**. The first launch uses **Default**. Try **Balanced** for a sharper image or **Quality** if you have GPU headroom.
3. For the new loading screens, close the game and run **Set up loading screens.bat** once. [What you need and how to switch back](docs/playing.md#enhanced-loading-screens)

**New in v0.3.0** · The loading dates render at twice the resolution, blue and gold particles are larger, and the transition spends less time waiting. The clock and ticking keep their original pace. These changes turn on after local setup. You can play with the original screens without installing anything extra.

**Compatibility** · US CUSA11919 01.00 or 01.01. For 01.01, merge the update into a complete copy. A new 01.01 chapter save and reload still need confirmation. EU CUSA11747 is unverified. [Settings and per-eye resolutions](docs/playing.md#presets-and-options)

## Contributing

Forks, fixes, experiments and [issue reports](https://github.com/mkrupo/DeracinePCVR/issues) are welcome. I aim to keep releases stable while others continue development. [How to contribute](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.0/CONTRIBUTING.md)

## Project

[Verify or build](docs/windows-build.md) · [Development workflow](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.0/AGENTS.md) · [Test evidence](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.0/docs/local-vr-progress.md) · [License and credits](THIRD-PARTY-NOTICES.md)

Built on Stefan’s Déraciné adaptation, bigmak94’s AstroQuest OpenXR bridge, and shadPS4. [Déraciné upstream](https://github.com/stefan0704/DeracinePCVR) · [AstroQuest](https://github.com/bigmak94/AstroQuest) · [shadPS4](https://github.com/shadps4-emu/shadPS4)
