"""Private integration check. Run with a built helper and a clean US 01.00 folder."""

from hashlib import sha256
from pathlib import Path
import subprocess
import sys
import tempfile


EXPECTED = "17395881022b285e4a5992cb682011980b4531f7d53fa347c95548fbae2f32da"


def check(helper, game):
    with tempfile.TemporaryDirectory(prefix="recital check ") as tmp:
        user = Path(tmp)
        overlay = user / "recital-overlay" / "gameproject-ps4_1000_P.pak"

        def run(mode, success):
            result = subprocess.run([helper, mode, game, user], capture_output=True)
            if result.returncode != (0 if success else 1):
                raise RuntimeError(f"{mode} returned {result.returncode}: {result.stderr!r}")

        run("check-recital", False)
        if list(user.iterdir()):
            raise RuntimeError("Verification created files")
        run("recital", True)
        if sha256(overlay.read_bytes()).hexdigest() != EXPECTED:
            raise RuntimeError("Output differs from the headset-tested overlay")
        modified = overlay.stat().st_mtime_ns
        run("check-recital", True)
        run("recital", True)
        if overlay.stat().st_mtime_ns != modified:
            raise RuntimeError("Setup rewrote a verified file")
        with overlay.open("r+b") as output:
            byte = output.read(1)[0]
            output.seek(0)
            output.write(bytes([byte ^ 1]))
        damaged = sha256(overlay.read_bytes()).digest()
        run("check-recital", False)
        run("recital", False)
        if sha256(overlay.read_bytes()).digest() != damaged:
            raise RuntimeError("Setup overwrote a modified file")
        overlay.unlink()
        overlay.parent.rmdir()
        run("check-recital", False)
        run("recital", True)
        run("check-recital", True)
        print("Recital setup, verification, reuse, corruption and reinstall passed.")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("usage: recital_overlay_test.py HELPER GAME_FOLDER")
    check(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
