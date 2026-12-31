# Windows x64 build and releases

Install a published `DeracinePCVR-<version>-Windows-x64.zip` by extracting it to a new folder. GitHub Actions supplies the executable, launcher, and defaults in that ZIP. [Release downloads](https://github.com/mkrupo/DeracinePCVR/releases)

The matching `.zip.sha256` checks the download. `build-info.json` inside the ZIP identifies the source commit, executable digest, and pinned dependencies. With the GitHub CLI installed, verify that GitHub Actions produced the ZIP for this repository. [GitHub attestation guide](https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations)

```powershell
$zip = '.\DeracinePCVR-v0.4.0-Windows-x64.zip'
Get-FileHash $zip -Algorithm SHA256
gh attestation verify $zip --repo mkrupo/DeracinePCVR --signer-workflow mkrupo/DeracinePCVR/.github/workflows/build-windows.yml
```

Set `$zip` to the version you downloaded and compare the reported hash with the release's `.zip.sha256`.

## Build from source

Use a separate Windows Git checkout of `mkrupo/DeracinePCVR` at the desired release tag, or `vr-improvements` for development. Install Git, Python 3, and Visual Studio 2022 with the Desktop development with C++ workload, Clang tools, Windows SDK, and CMake tools for Windows. The verified build uses [Vulkan SDK 1.4.363.0](https://vulkan.lunarg.com/sdk/home/). Its installer sets `VULKAN_SDK` for a new command prompt.

From the checkout in a Windows command prompt, run

```bat
tools\build-windows.cmd
```

This produces `build/win-x64/shadPS4.exe` and `build/win-x64/build-info.json`. The executable embeds the source SHA and the manifest records that SHA, the executable's SHA-256, pinned dependencies, and the exact installed tool versions. `tools/fetch-submodules.py` checks out the revisions in `src/.gitmodules` and uses their recorded nested submodule commits. The recipe reproduces the source inputs. Binary bytes can vary with the installed compiler, Windows SDK, and build path.

The build also compiles `pcvr-setup.exe` with the Visual Studio x64 compiler. [Decoder source and build procedure](https://github.com/mkrupo/DeracinePCVR/tree/v0.3.1/tools/ooz) describe the pinned upstream inputs. The build manifest includes the helper and corresponding source archive digests. The included source archive can be rebuilt offline. Python is required for building from source only.

The published launcher and ZIP target Windows x64. The standalone helper also builds on x86-64 Linux with GCC and OpenSSL development headers. This fork configures its OpenXR host for Windows and Linux. Gameplay on Linux and headset support on macOS remain unverified.

For a standalone Windows ZIP, run this from Git Bash in the same checkout.

```bash
bash tools/make-release.sh "$(git rev-parse HEAD)"
```

The packager checks that `build-info.json` matches both the executable and the checkout, then uses the tracked launcher and defaults to create the ZIP and its checksum under `build/release/`. Extract the ZIP to a new folder for testing. Use your own game dump and local copies of any needed system modules.

Windows CI installs that SDK with its published checksum, uses the same recipe, and uploads `deracine-pcvr-windows-<source SHA>` for successful builds. When a maintainer pushes a version tag, CI builds and attests the versioned ZIP. The publishing job verifies the checksum and attestation before attaching the ZIP and checksum to the release. Versions ending in `-rc.N` publish as prereleases. [Windows CI workflow](https://github.com/mkrupo/DeracinePCVR/blob/main/.github/workflows/build-windows.yml)

Run the existing launcher test from Windows PowerShell for a check using synthetic data.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/tests/launcher-test.ps1
```

The Windows build runs these checks and `python -B tools/tests/loading_overlay_test.py` before compiling. For release validation, use a separate extraction of the exact ZIP for each game version. Start with packaged settings and a copy of the starting save. Verify launch, Continue, a new chapter save, normal quit and reload. Record the ZIP hash, build SHA and any overrides alongside the results. For mirror changes, check headset delivery with the mirror off and confirm desktop fallback.

For the optional US 01.00 recital fix, run `python tools/tests/recital_overlay_test.py build/win-x64/pcvr-setup.exe GAME_FOLDER` with a clean game copy. The test uses a temporary output folder. Verify Play prepares the fix by default and clearing it restores the original scene. On US 01.01 check that no recital file is generated. Check the stage on room entry and follow the character through the first movement.

## Mapped range cache

Starting with v0.2.1, the launcher enables the cache on Balanced and Quality for CUSA11919 01.00 and 01.01. Default leaves it off. To compare the same preset without the cache, add `env=SHADPS4_MAPPED_RANGE_CACHE=0` to `pc-vr/settings.txt` and restart. Remove the line to restore the preset. The emulator keeps this cache in memory. There is no cache file to delete.

## Loading screen setup

The [launcher](playing.md#enhanced-loading-screens) runs the bundled native tool after confirmation. The same command is available from the extracted Windows package.

```powershell
.\tools\vr\pcvr-setup.exe loading .\games\CUSA11919 .\pc-vr\user
```

The last argument is the existing PCVR user folder. Setup creates its `loading-overlay/` subdirectory. Setup checks the US metadata, source entries and generated hashes. A repeat run accepts identical files and refuses to replace other contents. The launcher checks the five hashes on launch. See [setup and rollback](playing.md#enhanced-loading-screens).

## Optional opening-logo skip

Use a complete extracted US 01.00 or merged 01.01 copy. Run this command from the extracted release, adjusting the game path if needed.

```powershell
.\tools\vr\pcvr-setup.exe logos .\games\CUSA11919 .\pc-vr\user
```

The generator checks the original widget assets and writes the overlay to `pc-vr/user/logo-overlay/`. Open **Options → Game** after adding the overlay. **Skip opening logos** starts unchecked. Choose **Done** to return to the launcher and **Play** to save your choice. The archive is exposed to the game only for a launch with the checkbox enabled. The generated archive stays local.

## Recovering from a stale pipeline cache

On US 01.00 and 01.01 the launcher enables the Vulkan driver cache by default. To test a suspected cache problem, turn off **Options → Game → Reuse graphics cache** and retry. To start fresh, close the game and move the matching `pc-vr/user/vk-driver-cache-CUSA11919-*.bin` file to a backup location. Its name includes the game version, source revision, GPU vendor and device IDs, and driver version. Re-enable the option and quit normally to save a new cache.

The older serialized pipeline cache lives under `pc-vr/user/cache/CUSA11919/`. The launcher disables its preload. Leave that folder, settings and saves in place when troubleshooting the driver cache.

### Windows movie decoder check

The pinned ffmpeg-core Windows archive contains FFmpeg 8.1.2 libraries and the
repository at that revision carries older headers. The Windows build fetches
[the matching upstream source](https://github.com/FFmpeg/FFmpeg/commit/38b88335f99e76ed89ff3c93f877fdefce736c13)
for headers and uses ffmpeg-core's generated platform configuration. Keep the
pins together when upgrading. The build runs `pcvr-movie-check.exe` without
arguments to compare five version numbers. A mismatch fails the build.

To exercise the movie decoder separately, pass the path to a local 1080p,
48 kHz stereo staff roll as its only argument. The checker decodes to memory,
compares packed audio with FFmpeg, converts video to NV12 and checks frame
counts. It does not launch the emulator or touch save data.
