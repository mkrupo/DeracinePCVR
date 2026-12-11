# Windows x64 build

Use a separate Windows Git checkout of `mkrupo/DeracinePCVR` on `vr-improvements`. Install Git, Python 3, and Visual Studio 2022 with the Desktop development with C++ workload, Clang tools, Windows SDK, and CMake tools for Windows. The verified build uses [Vulkan SDK 1.4.363.0](https://vulkan.lunarg.com/sdk/home/). Its installer sets `VULKAN_SDK` for a new command prompt.

From the checkout in a Windows command prompt, run

```bat
tools\build-windows.cmd
```

This produces `build/win-x64/shadPS4.exe` and `build/win-x64/build-info.json`. The executable embeds the source SHA and the manifest records that SHA, the executable's SHA-256, pinned dependencies, and the exact installed tool versions. `tools/fetch-submodules.py` checks out the revisions in `src/.gitmodules` and uses their recorded nested submodule commits. The recipe reproduces the source inputs. Binary bytes can vary with the installed compiler, Windows SDK, and build path.

For a standalone Windows ZIP, run this from Git Bash in the same checkout.

```bash
bash tools/make-release.sh "$(git rev-parse HEAD)"
```

The packager checks that `build-info.json` matches both the executable and the checkout, then uses the tracked launcher and defaults to create the ZIP and its checksum under `build/release/`. Extract the ZIP to a new folder for testing. Use your own game dump and local copies of any needed system modules.

Windows CI installs that SDK with its published checksum, uses the same recipe, and uploads `deracine-pcvr-windows-<source SHA>` for successful builds of `vr-improvements`. The Actions artifact contains the Windows ZIP and its SHA-256. [Windows CI workflow](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/.github/workflows/build-windows.yml)

Run the existing launcher test from Windows PowerShell for a check using synthetic data.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/tests/launcher-test.ps1
```

For repository maintenance, verify a clean build and run it against the isolated desktop replay before retiring the legacy executable. A GitHub default-branch change can follow once the SHA-labelled build is available and the fork owner has reviewed it.
