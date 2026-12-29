# Third-party notices

Déraciné PCVR is licensed under GPL-2.0-or-later. See [LICENSE](LICENSE). Stefan’s [Déraciné PCVR](https://github.com/stefan0704/DeracinePCVR) builds on the OpenXR and VR work of [bigmak94’s AstroQuest](https://github.com/bigmak94/AstroQuest) and the [shadPS4 emulator project](https://github.com/shadps4-emu/shadPS4). Their source files retain their copyright and license notices.

## Windows PCVR build

| Part | License | Source |
| --- | --- | --- |
| Emulator `shadps4.exe` and the Déraciné launcher | GPL-2.0-or-later | `src/`, `pc-vr/launch.ps1`, and `Play Deracine VR.bat` in this repository |
| Libraries built into the emulator, including SDL3, fmt, Boost, glslang, sirit, Vulkan Memory Allocator, zlib-ng, xxHash, and FFmpeg core | See the license in each source directory | `src/externals/` and the projects listed in [src/.gitmodules](src/.gitmodules) |
| Khronos OpenXR loader 1.1.63 | Apache-2.0 | [OpenXR-SDK](https://github.com/KhronosGroup/OpenXR-SDK), vendored in `src/externals/openxr-sdk/` |
| Noto Sans and Noto Sans CJK UI fonts | SIL Open Font License 1.1 | `src/src/imgui/renderer/fonts/` |
| Standalone `pcvr-setup.exe` overlay decoder | GPL-3.0-or-later | Copyright 2016 Powzix. [Pinned ooz source](https://github.com/powzix/ooz/tree/05038060aa68f9187ae9923b2388ca8db40e58d1). The adapter replaces the command line and platform header. Source, license and offline build instructions are included in `tools/vr/ooz-source.zip`. |
| PkgTool and LibOrbisPkg 0.2.231 | LGPL-3.0 | [maxton/LibOrbisPkg v0.2](https://github.com/maxton/LibOrbisPkg/releases/tag/v0.2). The unmodified tools and their license are in `pc-vr/pkgtool/`. |

Install the Microsoft [Visual C++ Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe) separately. For the source of the GPL and LGPL parts of a Windows release, use its source revision and the dependency sources listed above. A copy of the exact source used is available for three years from each release by opening an issue in the release repository.

The Windows packages contain the emulator, launcher, and their dependencies. Obtain the Déraciné game and any PS4 system files from your own console.
