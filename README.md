# Déraciné PCVR

Déraciné PCVR adapts FromSoftware’s PlayStation VR title for Windows, OpenXR headsets and two motion controllers. This fork adds higher-resolution rendering, performance and stability fixes, and a Windows launcher.

[Download the latest Windows release](https://github.com/mkrupo/DeracinePCVR/releases/latest) · [Installation](docs/playing.md) · [Update an existing installation](docs/playing.md#update-from-an-earlier-release) · [Controls](docs/playing.md#controls)

**v0.4.0** adds [save protection, full-resolution Quality output and optional performance controls](docs/playing.md#changes-in-v040). A Valve Index player completed the US 01.00 campaign across development builds, including credits and return to the title screen on RC1. [Test coverage and remaining visual issues](docs/release-notes.md#test-coverage-and-limitations)

![Déraciné PCVR gameplay](docs/screenshots/deracine_vr_gameplay.jpg)

## Getting started

1. Extract the Windows ZIP into a new folder. Place your complete game dump in `games/`, either as an extracted folder containing `eboot.bin` or as a base-game PKG.
2. Start the OpenXR runtime and run **Play Deracine VR.bat**. Select a graphics preset and click **Play**. **Default** retains the game’s render settings. **Balanced** is recommended for higher resolution. **Quality** increases GPU demand.

**Optional loading enhancements** are available under **Options → Game**. The launcher can prepare them directly from the selected game after confirmation. The Windows package includes the setup tool. No separate software or download is required for this step. [Setup and restoration](docs/playing.md#enhanced-loading-screens)

**Compatibility** · US CUSA11919 01.00 or 01.01. For 01.01, merge the update into a complete copy. Saving and reloading a newly completed chapter on 01.01 remains unverified. EU CUSA11747 has not been tested. [Presets and output resolutions](docs/playing.md#presets-and-options)

## Contributing

[Report an issue](https://github.com/mkrupo/DeracinePCVR/issues) or submit a pull request against `vr-improvements`. The `main` branch tracks stable releases. The [contribution guide](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.1/CONTRIBUTING.md) covers development, manual verification and reproducible performance comparisons.

## Project

[Build and verification](docs/windows-build.md) · [v0.3.1 development workflow](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.1/AGENTS.md) · [v0.3.1 test evidence](https://github.com/mkrupo/DeracinePCVR/blob/v0.3.1/docs/local-vr-progress.md) · [License and credits](THIRD-PARTY-NOTICES.md)

This fork builds on [Stefan’s Déraciné adaptation](https://github.com/stefan0704/DeracinePCVR), [bigmak94’s AstroQuest OpenXR bridge](https://github.com/bigmak94/AstroQuest) and [shadPS4](https://github.com/shadps4-emu/shadPS4).
