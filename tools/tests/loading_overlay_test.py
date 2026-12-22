"""Exercise the local loading prototype without a game, decoder or Windows runtime."""

import importlib.util
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest import mock

TOOLS = Path(__file__).resolve().parents[1] / "vr"
sys.path.insert(0, str(TOOLS))
spec = importlib.util.spec_from_file_location("loading", TOOLS / "make-loading-overlay.py")
loading = importlib.util.module_from_spec(spec)
spec.loader.exec_module(loading)


class LoadingTest(unittest.TestCase):
    def test_independent_controls(self):
        def read(pak, decoder, stem, hashes):
            data = bytearray(45000)
            if stem == loading.EFFECT:
                for i in loading.SIZE_OFFSETS:
                    struct.pack_into("<ff", data, i, 0.25, 0.25)
            else:
                self.assertEqual(stem, loading.LEVEL)
                struct.pack_into("<f", data, loading.DELAY_OFFSET, 2.0)
            return b"", {".uexp": bytes(data)}

        with mock.patch.object(loading, "read_package", read), mock.patch.object(
            loading, "pack_package", lambda mount, stem, files: files[".uexp"]
        ):
            for size in ("original", "1.6", "2.2"):
                for wait in ("original", "1", "0.5"):
                    with self.subTest(size=size, wait=wait):
                        files = loading.build(None, None, size, wait)
                        self.assertEqual(len(files), (size != "original") + (wait != "original"))
                        if size != "original":
                            data = files["gameproject-ps4_997_P.pak"]
                            for i in loading.SIZE_OFFSETS:
                                x, y = struct.unpack_from("<ff", data, i)
                                self.assertAlmostEqual(x, float(size) / 4)
                                self.assertEqual(y, x)
                        if wait != "original":
                            data = files["gameproject-ps4_998_P.pak"]
                            self.assertEqual(struct.unpack_from("<f", data, loading.DELAY_OFFSET),
                                             (float(wait),))

    def test_unknown_content(self):
        with mock.patch.object(loading, "read_package", return_value=(b"", {".uexp": bytes(45000)})):
            for size, wait in (("2.2", "original"), ("original", "0.5")):
                with self.assertRaises(ValueError):
                    loading.build(None, None, size, wait)

    def test_no_overwrite(self):
        with tempfile.TemporaryDirectory() as temp:
            game = Path(temp) / "game"
            (game / "sce_sys").mkdir(parents=True)
            (game / "eboot.bin").touch()
            (game / "sce_sys/param.sfo").write_bytes(b"test")
            target = Path(temp) / "game-mods"
            target.mkdir()
            existing = target / "keep"
            existing.write_bytes(b"private")
            args = ["trial", "--game", str(game), "--oodle", "unused", "--wait", "1"]
            with mock.patch.object(sys, "argv", args), mock.patch.object(
                loading, "SFO_HASH", loading.hashlib.sha256(b"test").hexdigest()
            ), mock.patch.object(loading, "oodle_decoder") as decoder, mock.patch("sys.stderr") as err:
                with self.assertRaises(SystemExit) as result:
                    loading.main()
                self.assertEqual(result.exception.code, 1)
                self.assertIn("Existing mod folder", str(err.write.call_args))
                decoder.assert_not_called()
            self.assertEqual(existing.read_bytes(), b"private")


if __name__ == "__main__":
    unittest.main()
