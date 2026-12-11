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

The inherited executable was removed from the source branch after a clean Windows build and desktop replay. For a release, verify launch, Continue, save and quit, and reload from a separately extracted copy of the exact ZIP you intend to publish. The fork owner can switch the GitHub default branch after reviewing that candidate.

## Optional opening-logo skip

For CUSA11919 01.00, generate the local overlay from your extracted dump. Run the included tool from the Windows package directory with 64-bit Python and a compatible Oodle DLL already installed on your PC. Replace the example paths with your own.

```powershell
py -3 .\tools\vr\make-logo-overlay.py --game .\games\CUSA11919 --oodle "C:\path\to\oo2core_6_win64.dll" --user .\pc-vr\user
```

The generator checks the original widget assets and writes the overlay to `pc-vr/user/logo-overlay/`. The launcher shows **Skip opening logos** when it finds the expected file. It starts unchecked, and clicking **Play** saves your choice. The archive is exposed to the game only for a launch with the checkbox enabled. Game assets, the generated overlay, and the Oodle DLL stay local. [Generator](../tools/vr/make-logo-overlay.py)

## Recovering from a stale pipeline cache

Pipeline cache preload is disabled. If you suspect a stale cache after a startup crash, close the game and move `pc-vr/user/cache/CUSA11919` to a backup location once. Keep your settings and saves in place.
