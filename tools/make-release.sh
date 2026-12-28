#!/usr/bin/env bash
# Package a Windows build with the launcher and tracked defaults.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
version=${1:?usage: tools/make-release.sh <version> [path-to-shadps4.exe]}
emulator=${2:-build/win-x64/shadPS4.exe}
python=${PYTHON:-$(command -v python3 || command -v python)}

"$python" - "$version" "$emulator" <<'EOF'
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

version, executable = sys.argv[1:]
if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", version):
    raise SystemExit("Use a version containing only letters, numbers, dots, underscores or dashes.")

def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


executable = Path(executable)
build_info = executable.with_name("build-info.json")
metadata = json.loads(build_info.read_text(encoding="utf-8"))
revision = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
if metadata["source_sha"] != revision or metadata["exe_sha256"] != sha256(executable):
    raise SystemExit("The executable and build-info.json must match the checkout and each other.")

name = f"DeracinePCVR-{version}-Windows-x64"
output = Path("build/release")
output.mkdir(parents=True, exist_ok=True)
archive = output / f"{name}.zip"
files = (
    "Play Deracine VR.bat",
    "Set up loading screens.bat",
    "README.md",
    "AGENTS.md",
    "DEVELOPMENT.md",
    "HANDOFF_V0.21.0.md",
    "docs/local-vr-progress.md",
    "docs/playing.md",
    "docs/roadmap.md",
    "docs/shadps4-backport-review.md",
    "docs/screenshots/deracine_vr_gameplay.jpg",
    "docs/screenshots/deracine_vr_performance.jpg",
    "docs/windows-build.md",
    "docs/vr-replay.md",
    "src/.gitmodules",
    "LICENSE",
    "THIRD-PARTY-NOTICES.md",
    "games/PUT YOUR GAME HERE.txt",
    "pc-vr/launch.ps1",
    "tools/vr/make-logo-overlay.py",
    "tools/vr/make-loading-overlay.py",
    "tools/vr/loading_widget.py",
    "tools/vr/pcvr_pak.py",
    "pc-vr/settings.txt",
    "pc-vr/pkgtool/LICENSE.txt",
    "pc-vr/pkgtool/LibOrbisPkg.dll",
    "pc-vr/pkgtool/PkgTool.exe",
    "pc-vr/pkgtool/README.txt",
    "pc-vr/user/config.json",
    "pc-vr/user/input_config/default.ini",
    "pc-vr/user/input_config/global.ini",
    "pc-vr/user/users.json",
)
with tempfile.TemporaryDirectory(dir=output) as temp:
    staged_zip = Path(temp) / archive.name
    with ZipFile(staged_zip, "w", ZIP_DEFLATED) as bundle:
        bundle.write(executable, f"{name}/pc-vr/shadps4.exe")
        bundle.write(build_info, f"{name}/build-info.json")
        for path in files:
            data = subprocess.check_output(["git", "show", f"HEAD:{path}"])
            bundle.writestr(f"{name}/{path}", data)
        for directory in ("savedata", "trophy", "inputs"):
            bundle.writestr(f"{name}/pc-vr/user/home/1000/{directory}/", b"")
    staged_zip.replace(archive)
digest = sha256(archive)
archive.with_suffix(".zip.sha256").write_bytes(f"{digest}  {archive.name}\n".encode("ascii"))
print(archive)
EOF
