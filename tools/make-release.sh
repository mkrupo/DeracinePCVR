#!/usr/bin/env bash
# Package a Windows build with the launcher and tracked defaults.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
version=${1:?usage: tools/make-release.sh <version> [path-to-shadps4.exe]}
emulator=${2:-build/win-x64/shadPS4.exe}
python=${PYTHON:-$(command -v python3 || command -v python)}

"$python" - "$version" "$emulator" <<'EOF'
import hashlib
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

version, executable = sys.argv[1:]
if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", version):
    raise SystemExit("Use a version containing only letters, numbers, dots, underscores or dashes.")

name = f"DeracinePCVR-{version}-Windows-x64"
output = Path("build/release")
output.mkdir(parents=True, exist_ok=True)
archive = output / f"{name}.zip"
files = (
    "Play Deracine VR.bat",
    "README.md",
    "LICENSE",
    "THIRD-PARTY-NOTICES.md",
    "games/PUT YOUR GAME HERE.txt",
    "pc-vr/launch.ps1",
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
        for path in files:
            data = subprocess.check_output(["git", "show", f"HEAD:{path}"])
            bundle.writestr(f"{name}/{path}", data)
        for directory in ("savedata", "trophy", "inputs"):
            bundle.writestr(f"{name}/pc-vr/user/home/1000/{directory}/", b"")
    staged_zip.replace(archive)
with archive.open("rb") as stream:
    digest = hashlib.file_digest(stream, "sha256").hexdigest()
archive.with_suffix(".zip.sha256").write_text(f"{digest}  {archive.name}\n", encoding="ascii")
print(archive)
EOF
