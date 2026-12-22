## Rendering performance and memory stability

- **Balanced and Quality** now reuse validated memory ranges on US CUSA11919 01.00 and 01.01. Matched desktop tests in a busy night exterior saved about 1.2–1.7 ms per frame at the median on an RTX 4080. Heavy scenes can still fall below 60 FPS.
- **All presets** preserve the original memory mapping type when protection changes merge adjacent regions. Default keeps range reuse off.
- Loading visuals, audio and timing are unchanged. The experimental loading options remain outside this release.

The release candidate passed desktop replays on both US versions and headset play with progression and relaunch on 01.00. A new 01.01 chapter save and reload remain unverified. The EU edition is still open for testing.

Extract the ZIP to a new folder. Back up `pc-vr/user/home/` before moving saves and select your own game files. For 01.01, use a complete extracted copy with the update applied.

[Setup and controls](https://github.com/mkrupo/DeracinePCVR/blob/v0.2.1/docs/playing.md) · [Download verification](https://github.com/mkrupo/DeracinePCVR/blob/v0.2.1/docs/windows-build.md) · [Test coverage](https://github.com/mkrupo/DeracinePCVR/blob/v0.2.1/docs/local-vr-progress.md#v021-release-candidate)
