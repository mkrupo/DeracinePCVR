#!/usr/bin/env python3
"""Stage optional loading effects from a private US 01.00 lab copy. Experimental."""

import argparse
import hashlib
from pathlib import Path
import struct
import tempfile

from pcvr_pak import oodle_decoder, pack_package, read_package

# Limit the prototype to the exact base-game metadata used in the replay trials.
SFO_HASH = "16bec4304a10b892ce16afb6645441b875445ee77e230d3734180bd05dfbd83a"
EFFECT = "GameProject/Content/Sfx/particle/16010_NowLoadingWatch_OverAllEffect"
LEVEL = "GameProject/Content/Maps/Master/m00/m00_90_00_00_PL"
EFFECT_HASHES = {
    ".uasset": "ddc1d98ac4bfc45dbcaeee9b2f1ddd6ba98f04a857957c61bfc760a9867aef29",
    ".uexp": "b976863bc7cd202ea312ce84a21e4d9520b150315315ec98044ef44d9d9d85dc",
}
LEVEL_HASHES = {
    ".umap": "b044dd74e8e3de4808d4a8d6a8d7066512278747ef737c547bbfcee70645af16",
    ".uexp": "4c4c5168a614982a03548609fe5f2ede35e42168348a5a91cb0d6080d0a75b34",
}
# X/Y components in five GPU sprite MiscScale vectors and three MiscBias vectors.
# Valid only after read_package has matched both files against the hashes above.
SIZE_OFFSETS = (39018, 40321, 41624, 41689, 42992, 43057, 44360, 44425)
DELAY_OFFSET = 2329


def build(pak, decoder, size, wait):
    overlays = {}
    if size != "original":
        if size not in ("1.6", "2.2"):
            raise ValueError("Unsupported sprite size")
        mount, files = read_package(pak, decoder, EFFECT, EFFECT_HASHES)
        data = bytearray(files[".uexp"])
        for offset in SIZE_OFFSETS:
            x, y = struct.unpack_from("<ff", data, offset)
            if not (0 < x == y < 1):
                raise ValueError("Unexpected sprite size")
            struct.pack_into("<ff", data, offset, x * float(size), y * float(size))
        files[".uexp"] = data
        overlays["gameproject-ps4_997_P.pak"] = pack_package(mount, EFFECT, files)

    if wait != "original":
        if wait not in ("1", "0.5"):
            raise ValueError("Unsupported loading delay")
        mount, files = read_package(pak, decoder, LEVEL, LEVEL_HASHES)
        data = bytearray(files[".uexp"])
        # Only the literal Delay near CheckLoadingType. Preserve fade and readiness logic.
        if struct.unpack_from("<f", data, DELAY_OFFSET) != (2.0,):
            raise ValueError("Unexpected loading delay")
        struct.pack_into("<f", data, DELAY_OFFSET, float(wait))
        files[".uexp"] = data
        overlays["gameproject-ps4_998_P.pak"] = pack_package(mount, LEVEL, files)
    return overlays


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game", type=Path, required=True, help="copied folder containing eboot.bin")
    parser.add_argument("--oodle", type=Path, required=True, help="locally installed 64-bit Oodle DLL")
    parser.add_argument("--size", choices=("original", "1.6", "2.2"), default="original")
    parser.add_argument("--wait", choices=("original", "1", "0.5"), default="original",
                        help="scripted delay in seconds")
    args = parser.parse_args()
    if args.size == args.wait == "original":
        parser.error("Choose --size or --wait. To restore defaults, move the trial folder aside.")
    game = args.game.resolve()
    directory = Path("gameproject/content/paks")
    try:
        if not (game / "eboot.bin").is_file():
            raise ValueError("Choose the extracted game folder")
        target = game.with_name(game.name + "-mods")
        if hashlib.sha256((game / "sce_sys/param.sfo").read_bytes()).hexdigest() != SFO_HASH:
            raise ValueError("This trial requires the tested CUSA11919 01.00 metadata")
        if any(game.with_name(game.name + suffix).exists() for suffix in ("-UPDATE", "-patch")):
            raise ValueError("Use a separate 01.00 copy without a mounted update")
        if target.exists() or target.is_symlink():
            raise ValueError(f"Existing mod folder left untouched: {target}")
        overlays = build(game / directory / "gameproject-ps4.pak", oodle_decoder(args.oodle),
                         args.size, args.wait)
        if any((game / directory / name).exists() for name in overlays):
            raise ValueError("A loading overlay is already present in the game copy")
        with tempfile.TemporaryDirectory(dir=game.parent) as temp:
            stage = Path(temp) / "trial"
            (stage / directory).mkdir(parents=True)
            for name, data in overlays.items():
                (stage / directory / name).write_bytes(data)
            stage.rename(target)
    except (OSError, ValueError, struct.error) as error:
        parser.exit(1, f"{error}\n")
    print(f"Trial active for this game copy. Move {target} aside to restore defaults.")


if __name__ == "__main__":
    main()
