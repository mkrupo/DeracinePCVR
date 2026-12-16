## US game support and rendering performance

- Support the complete US base game and its 01.01 update (CUSA11919). The EU edition is open for testing.
- Preserve guest-page tracking during eligible depth-image replacements to reduce CPU work. This applies when the same memory range is reused, across Default, Balanced, and Quality.
- Use shader-based depth copies automatically on compatible hardware with all three presets.
- Reuse large depth images at **Quality (300%)** to reduce allocation work. This saved about 2 ms at the median in matched classroom desktop replays on an RTX 4080. The pool can retain up to 256 MiB of idle GPU memory. Start with **Balanced** if you prefer smoother play.
- Choose **Default**, **Balanced (recommended)**, or **Quality** from the Play screen. **Options → Headset** contains the frame-rate cap, field of view, and loading-screen distance.
- The graphics cache is on by default for either supported US version, with an off switch in Options. Cache files are kept separate by game version, emulator build, GPU, and driver. Opening-logo skip is optional.

Both US versions passed desktop replays and short Valve Index sessions. Saving and reloading a newly reached 01.01 chapter checkpoint and longer playthroughs are follow-up tests.

Extract the Windows ZIP to a new folder and add your own game. For 01.01, select a complete extracted copy with the update applied. [Setup and controls](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/docs/playing.md) · [Download verification](https://github.com/mkrupo/DeracinePCVR/blob/vr-improvements/docs/windows-build.md)
