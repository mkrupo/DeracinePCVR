# Windows x64 build and releases

Install a published `DeracinePCVR-<version>-Windows-x64.zip` by extracting it to a new folder. GitHub Actions supplies the executable, launcher, and defaults in that ZIP. [Release downloads](https://github.com/mkrupo/DeracinePCVR/releases)

The matching `.zip.sha256` checks the download. `build-info.json` inside the ZIP identifies the source commit, executable digest, and pinned dependencies. With the GitHub CLI installed, verify that GitHub Actions produced the ZIP for this repository. [GitHub attestation guide](https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations)

```powershell
Get-FileHash .\DeracinePCVR-v0.1.0-Windows-x64.zip -Algorithm SHA256
gh attestation verify .\DeracinePCVR-v0.1.0-Windows-x64.zip --repo mkrupo/DeracinePCVR --signer-workflow mkrupo/DeracinePCVR/.github/workflows/build-windows.yml
```

Compare the hash from the first command with the release's `.zip.sha256`. Substitute the version you downloaded in both commands.

## Build from source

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

Windows CI installs that SDK with its published checksum, uses the same recipe, and uploads `deracine-pcvr-windows-<source SHA>` for successful builds. Push an explicit version tag to build and attest the versioned ZIP. The publishing job verifies the checksum and attestation before attaching the two files to the release. Versions ending in `-rc.N` publish as prereleases. [Windows CI workflow](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/.github/workflows/build-windows.yml)

Run the existing launcher test from Windows PowerShell for a check using synthetic data.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/tests/launcher-test.ps1
```

The inherited executable was removed from the source branch after a clean Windows build and desktop replay. For launcher changes, verify the **Play** screen and the **Graphics**, **Headset**, **Game**, and **Desktop** pages. The launcher checks cover control bounds, setting restoration, and cancellation before Play. For a release, verify launch, Continue, save and quit, and reload from a separately extracted copy of the exact ZIP you intend to publish. The fork owner can switch the GitHub default branch after reviewing that candidate.

## Optional opening-logo skip

For CUSA11919 01.00, generate the local overlay from your extracted dump. Run the included tool from the Windows package directory with 64-bit Python and a compatible Oodle DLL already installed on your PC. Replace the example paths with your own.

```powershell
py -3 .\tools\vr\make-logo-overlay.py --game .\games\CUSA11919 --oodle "C:\path\to\oo2core_6_win64.dll" --user .\pc-vr\user
```

The generator checks the original widget assets and writes the overlay to `pc-vr/user/logo-overlay/`. Open **Options → Game** after adding the overlay. **Skip opening logos** starts unchecked. Choose **Done** to return to the launcher and **Play** to save your choice. The archive is exposed to the game only for a launch with the checkbox enabled. Game assets, the generated overlay, and the Oodle DLL stay local. [Generator](../tools/vr/make-logo-overlay.py)

## Recovering from a stale pipeline cache

Pipeline cache preload is disabled. If you suspect a stale cache after a startup crash, close the game and move `pc-vr/user/cache/CUSA11919` to a backup location once. Keep your settings and saves in place.
