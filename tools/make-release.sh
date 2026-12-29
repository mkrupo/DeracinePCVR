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


def check_defaults(path, data):
    # The ZIP uses only tracked templates. Stop if anyone saved a local profile over one.
    if path == "pc-vr/settings.txt":
        if re.search(r"(?im)^\s*(game|env)\s*=", data.decode("utf-8-sig")):
            raise SystemExit("Remove local game and environment overrides from packaged settings.")
    elif path == "pc-vr/user/config.json":
        general = json.loads(data)["General"]
        if any(general[key] for key in ("home_dir", "font_dir", "install_dirs", "sys_modules_dir",
                                        "addon_install_dir")):
            raise SystemExit("Remove host paths from packaged defaults.")
    elif path == "pc-vr/user/users.json":
        users = json.loads(data)["Users"]["user"]
        for index, user in enumerate(users):
            name = "shadPS4" if index == 0 else f"shadPS4-{index + 1}"
            if (user["user_name"] != name or user["user_id"] != 1000 + index or
                    user["np_date_of_birth"] != "1994-01-01" or
                    any(value for key, value in user.items() if key.startswith("shadnet_"))):
                raise SystemExit("Restore the generic offline users before packaging.")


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
    "README.md",
    "docs/playing.md",
    "docs/screenshots/deracine_vr_gameplay.jpg",
    "docs/windows-build.md",
    "src/.gitmodules",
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
        bundle.write(build_info, f"{name}/build-info.json")
        for name_part in ("pcvr-setup.exe", "ooz-source.zip"):
            artifact = executable.with_name(name_part)
            if metadata.get(name_part) != sha256(artifact):
                raise SystemExit(f"Build manifest mismatch for {name_part}")
            bundle.write(artifact, f"{name}/tools/vr/{name_part}")
        for path in files:
            data = subprocess.check_output(["git", "show", f"HEAD:{path}"])
            check_defaults(path, data)
            bundle.writestr(f"{name}/{path}", data)
        for directory in ("savedata", "trophy", "inputs"):
            bundle.writestr(f"{name}/pc-vr/user/home/1000/{directory}/", b"")
    staged_zip.replace(archive)
digest = sha256(archive)
archive.with_suffix(".zip.sha256").write_bytes(f"{digest}  {archive.name}\n".encode("ascii"))
print(archive)
EOF
