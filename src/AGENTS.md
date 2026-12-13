# Emulator source contributor instructions

Follow the [fork workflow](../AGENTS.md) for branch, Git identity, builds, and verification. Use the existing shadPS4 conventions and `.clang-format` for code in this directory.

- Prefer a general fix when the affected emulation behavior is shared. Scope Déraciné-specific behavior by title and version where appropriate.
- For a shadPS4 backport, record the upstream commit, check the fork's VR and cache behavior, and validate the affected path with a copied save.
