"""Build the separate x86-64 decoder and package its corresponding source."""

from hashlib import sha256
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
from urllib.request import urlopen
from zipfile import ZipFile, ZIP_DEFLATED

HERE = Path(__file__).resolve().parent
REVISION = "05038060aa68f9187ae9923b2388ca8db40e58d1"
URL = f"https://raw.githubusercontent.com/powzix/ooz/{REVISION}/"
SOURCES = {
    "kraken.cpp": "20c48a30db54efa7681f8c9c674f2a16f081373872d033885a6fdf244b9cff01",
    "bitknit.cpp": "6e448d52fe485032e8b7aaf3efff2f0efd6394c776d0c6b14f91d2e1d286ed73",
    "lzna.cpp": "8fc3fa71d814918f4a286d076c38a155ae8d93375281d796e2feba8ab866c712",
}


def source(name):
    local = HERE / name
    if local.is_file():
        data = local.read_bytes()
    else:
        for attempt in range(3):
            try:
                with urlopen(URL + name, timeout=30) as response:
                    data = response.read(1024 * 1024)
                break
            except OSError:
                if attempt == 2:
                    raise
                time.sleep(2)
    if sha256(data).hexdigest() != SOURCES[name]:
        raise ValueError(f"Unexpected upstream source for {name}")
    return data


def build(output):
    output = output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    windows = os.name == "nt"
    binary = output / ("pcvr-setup.exe" if windows else "pcvr-setup")
    with tempfile.TemporaryDirectory(dir=output) as temp:
        stage = Path(temp)
        with ZipFile(stage / "ooz-source.zip", "w", ZIP_DEFLATED) as bundle:
            for name in ("build.py", "COPYING", "README.md", "stdafx.h", "overlay.cpp", "entries.h"):
                data = (HERE / name).read_bytes()
                bundle.writestr(name, data)
                (stage / name).write_bytes(data)
            for name in SOURCES:
                data = source(name)
                bundle.writestr(name, data)
                if name == "kraken.cpp":
                    # Retain the decoder. Exclude the CLI, compressor and DLL loader.
                    data = data[:data.index(b"void error(const char *s, const char *curfile")]
                (stage / name).write_bytes(data)
        files = ["overlay.cpp", *SOURCES]
        if windows:
            args = ["cl.exe", "/nologo", "/std:c++20", "/EHsc", "/O2", "/MT", "/DNDEBUG",
                    "/D_CRT_SECURE_NO_WARNINGS", "/Fe:pcvr-setup.exe", *files]
        else:
            args = ["g++", "-std=c++20", "-O2", "-fno-strict-aliasing", "-DNDEBUG",
                    "-o", "pcvr-setup", *files, "-lcrypto"]
        subprocess.run(args, cwd=stage, check=True)
        (stage / binary.name).replace(binary)
        (stage / "ooz-source.zip").replace(output / "ooz-source.zip")
    return binary


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python build.py OUTPUT_DIRECTORY")
    print(build(Path(sys.argv[1])))
