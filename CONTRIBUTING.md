# Contributing to Déraciné PCVR

I aim to keep the released build stable. If you want to take the project further, you’re welcome to fork it, fix a bug, try an improvement or [open an issue](https://github.com/mkrupo/DeracinePCVR/issues). Small corrections and reports from different headsets are useful too.

## Send a change

Fork this repository, branch from `vr-improvements` and open a focused pull request against that branch. Keep `main` for releases. Agent-assisted contributions are welcome. Read the changes yourself, credit any work you adapt and explain what you verified. See the [build guide](docs/windows-build.md) and [contributor workflow](AGENTS.md).

## Show what happened

- **Bug report** — Include the release or source SHA, game region and version, preset, headset and runtime, GPU and driver, and the shortest steps that reproduce the problem.
- **Gameplay or rendering** — Revisit the same checkpoint before and after the change. Inspect both eyes at the same event. For changes to headset presentation, tracking, sound or controls, check them in the headset. If you need someone else to test, say which checks remain open.
- **Performance** — Use a [repeatable route](docs/vr-replay.md#reference-scenes), match settings and cache state, and report the frame window, order, median and slow frames. Check the scene visually in a separate pass. A replay can finish in the menu.
- **Docs or tools** — Check links or run the relevant tests. No headset session is needed for a spelling fix.

Keep game files, keys, saves, raw tracking recordings and full logs private. Share a description, measurements or a short redacted excerpt. Check paths, account names and image metadata before posting.
