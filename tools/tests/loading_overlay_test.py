"""Exercise the local loading generator without a game, decoder or Windows runtime."""

import importlib.util
from itertools import product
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
    def test_release_hashes_match_launcher(self):
        launcher = (TOOLS.parents[1] / "pc-vr/launch.ps1").read_text(encoding="utf-8-sig")
        for digest in loading.SFO_HASHES:
            self.assertIn(digest, launcher)
        offsets = [launcher.index(digest) for digest in loading.EXPECTED]
        self.assertEqual(len(set(offsets)), 5)
        self.assertEqual(offsets, sorted(offsets))

    def test_incomplete_release_fails_closed(self):
        with mock.patch.object(loading, "build", return_value={}), mock.patch.object(
            loading, "build_panel", return_value={}
        ), self.assertRaisesRegex(ValueError, "differ"):
            loading.prepare(None, None)

    def test_release_uses_user_folder_and_preserves_existing_files(self):
        with tempfile.TemporaryDirectory() as temp:
            game = Path(temp) / "game"
            user = Path(temp) / "user"
            user.mkdir()
            (game / "sce_sys").mkdir(parents=True)
            (game / "eboot.bin").touch()
            (game / "sce_sys/param.sfo").write_bytes(b"test")
            args = ["setup", "--game", str(game), "--oodle", "unused", "--user", str(user)]
            output = user / "loading-overlay"
            with mock.patch.object(sys, "argv", args), mock.patch.object(
                loading, "SFO_HASHES", {loading.hashlib.sha256(b"test").hexdigest()}
            ), mock.patch.object(loading, "oodle_decoder"), mock.patch.object(
                loading, "prepare", return_value={"example.pak": b"trial"}
            ), mock.patch("sys.stdout"), mock.patch("sys.stderr"):
                loading.main()
                loading.main()
                self.assertEqual((output / "example.pak").read_bytes(), b"trial")
                self.assertFalse((Path(temp) / "game-mods").exists())
                (output / "example.pak").write_bytes(b"other")
                with self.assertRaises(SystemExit):
                    loading.main()
                self.assertEqual((output / "example.pak").read_bytes(), b"other")

    def test_independent_controls(self):
        def read(pak, decoder, stem, hashes):
            data = bytearray(45000)
            if stem in (loading.EFFECT, loading.REVERSE):
                expected = loading.EFFECT_HASHES if stem == loading.EFFECT else loading.REVERSE_HASHES
                self.assertEqual(hashes, expected)
                for i in loading.SIZE_OFFSETS:
                    struct.pack_into("<ff", data, i, 0.25, 0.25)
            else:
                self.assertEqual(stem, loading.LEVEL)
                struct.pack_into("<f", data, loading.DELAY_OFFSET, 2.0)
            return b"", {".uexp": bytes(data)}

        with mock.patch.object(loading, "read_package", read), mock.patch.object(
            loading, "pack_package", lambda mount, stem, files: files[".uexp"]
        ):
            sizes = ("original", "1.6", "2.2")
            for size, past, wait in product(sizes, sizes, ("original", "1", "0.5")):
                with self.subTest(size=size, past=past, wait=wait):
                    files = loading.build(None, None, size, wait, past_size=past)
                    for suffix, factor in ((997, size), (996, past)):
                        name = f"gameproject-ps4_{suffix}_P.pak"
                        if factor == "original":
                            self.assertNotIn(name, files)
                            continue
                        expected = bytearray(45000)
                        for offset in loading.SIZE_OFFSETS:
                            value = float(factor) / 4
                            struct.pack_into("<ff", expected, offset, value, value)
                        self.assertEqual(files.pop(name), expected)
                    if wait != "original":
                        data = files.pop("gameproject-ps4_998_P.pak")
                        self.assertEqual(struct.unpack_from("<f", data, loading.DELAY_OFFSET),
                                         (float(wait),))
                    self.assertFalse(files)

    def test_unknown_content(self):
        with mock.patch.object(loading, "read_package", return_value=(b"", {".uexp": bytes(45000)})):
            with self.assertRaises(ValueError):
                loading.build(None, None, "original", "original", past_size="2.2")
            for size, wait in (("2.2", "original"), ("original", "0.5")):
                with self.assertRaises(ValueError):
                    loading.build(None, None, size, wait)

    def test_unknown_game_is_rejected_before_decoder(self):
        with tempfile.TemporaryDirectory() as temp:
            game = Path(temp) / "game"
            (game / "sce_sys").mkdir(parents=True)
            (game / "eboot.bin").touch()
            (game / "sce_sys/param.sfo").write_bytes(b"untested")
            args = ["trial", "--game", str(game), "--oodle", "unused", "--size", "1.6"]
            with mock.patch.object(sys, "argv", args), mock.patch.object(
                loading, "oodle_decoder"
            ) as decoder, mock.patch("sys.stderr"):
                with self.assertRaises(SystemExit) as result:
                    loading.main()
                self.assertEqual(result.exception.code, 1)
                decoder.assert_not_called()
            self.assertFalse((Path(temp) / "game-mods").exists())

    def test_past_only_cli(self):
        with tempfile.TemporaryDirectory() as temp:
            game = Path(temp) / "game"
            (game / "sce_sys").mkdir(parents=True)
            (game / "eboot.bin").touch()
            (game / "sce_sys/param.sfo").write_bytes(b"test")
            args = ["trial", "--game", str(game), "--oodle", "unused", "--past-size", "2.2"]
            name = "gameproject-ps4_996_P.pak"
            with mock.patch.object(sys, "argv", args), mock.patch.object(
                loading, "SFO_HASHES", {loading.hashlib.sha256(b"test").hexdigest()}
            ), mock.patch.object(loading, "oodle_decoder", return_value=None), mock.patch.object(
                loading, "build", return_value={name: b"reverse"}
            ) as build, mock.patch("sys.stdout"):
                loading.main()
            directory = Path("gameproject/content/paks")
            build.assert_called_once_with(game.resolve() / directory / "gameproject-ps4.pak",
                                          None, "original", "original", "2.2")
            target = Path(temp) / "game-mods" / directory
            self.assertEqual(list(target.iterdir()), [target / name])
            self.assertEqual((target / name).read_bytes(), b"reverse")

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
                loading, "SFO_HASHES", {loading.hashlib.sha256(b"test").hexdigest()}
            ), mock.patch.object(loading, "oodle_decoder") as decoder, mock.patch("sys.stderr") as err:
                with self.assertRaises(SystemExit) as result:
                    loading.main()
                self.assertEqual(result.exception.code, 1)
                self.assertIn("Existing mod folder", str(err.write.call_args))
                decoder.assert_not_called()
            self.assertEqual(existing.read_bytes(), b"private")


if __name__ == "__main__":
    unittest.main()
