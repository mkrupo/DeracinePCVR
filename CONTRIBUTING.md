# Contributing to Déraciné PCVR

Contributions may include compatibility reports, bug fixes, performance improvements, documentation and new features. Use [GitHub Issues](https://github.com/mkrupo/DeracinePCVR/issues) to report defects or discuss changes that affect compatibility or default behavior.

## Pull requests

Fork the repository, create a branch from `vr-improvements` and submit a focused pull request against that branch. The `main` branch tracks stable releases. Describe the change, credit any work adapted from other projects and document the verification performed. Agent-assisted contributions are accepted. Contributors remain responsible for reviewing the changes and reporting any limitations.

## Verification

- **Defects** — Include the release or source revision, game region and version, graphics preset, headset, runtime, GPU, driver and steps to reproduce the issue.
- **Gameplay and rendering** — Compare the same checkpoint before and after the change. Inspect both eyes at the same event. Verify headset presentation, tracking, audio and controller changes on physical hardware. Identify any checks that still require another tester.
- **Performance** — Use a [repeatable route](docs/vr-replay.md#reference-scenes), match settings and cache state, and report frame ranges, run order, median and 95th percentile. Verify the scene visually in a separate pass. Input completion alone cannot establish that the intended scene loaded.
- **Documentation and tooling** — Validate affected links, commands and tests.

Keep game files, keys, saves, raw tracking recordings and full logs private. Provide scene descriptions, measurements or redacted excerpts. Review account names, file paths and image metadata before publication.

[Contributor workflow](AGENTS.md) · [Build guide](docs/windows-build.md) · [Prior measurements](docs/local-vr-progress.md)
