#!/usr/bin/env python3
"""Stage optional loading effects from a private US lab copy. Experimental."""

import argparse
import hashlib
from pathlib import Path
import struct
import tempfile

from pcvr_pak import oodle_decoder, pack_package, read_package

# Limit the prototype to the exact game metadata used in the replay trials.
SFO_HASHES = {
    "16bec4304a10b892ce16afb6645441b875445ee77e230d3734180bd05dfbd83a",  # 01.00
    "6bba04381eb272a2b1cb8796654fa2226e504527bf1eeef6cd1829e64b233299",  # 01.01 merged
}
EFFECT = "GameProject/Content/Sfx/particle/16010_NowLoadingWatch_OverAllEffect"
LEVEL = "GameProject/Content/Maps/Master/m00/m00_90_00_00_PL"
EFFECT_HASHES = {
    ".uasset": "ddc1d98ac4bfc45dbcaeee9b2f1ddd6ba98f04a857957c61bfc760a9867aef29",
    ".uexp": "b976863bc7cd202ea312ce84a21e4d9520b150315315ec98044ef44d9d9d85dc",
}
REVERSE = "GameProject/Content/Sfx/particle/16011_NowLoadingWatch_OverAllEffect_Reverse"
REVERSE_HASHES = {
    ".uasset": "96652c55267f5b5be9548600491120cfc73f24b2f283e3d945892e8986fd070e",
    ".uexp": "ed3dabeb803933339de3fcfb6f2df1421f2257710a8598ae790e48495d991954",
}
LEVEL_HASHES = {
    ".umap": "b044dd74e8e3de4808d4a8d6a8d7066512278747ef737c547bbfcee70645af16",
    ".uexp": "4c4c5168a614982a03548609fe5f2ede35e42168348a5a91cb0d6080d0a75b34",
}
# X/Y components in five GPU sprite MiscScale vectors and three MiscBias vectors.
# Valid only after read_package has matched both files against the hashes above.
SIZE_OFFSETS = (39018, 40321, 41624, 41689, 42992, 43057, 44360, 44425)
DELAY_OFFSET = 2329


def build(pak, decoder, size, wait, past_size="original"):
    overlays = {}
    for factor, stem, hashes, suffix in (
        (size, EFFECT, EFFECT_HASHES, 997),
        (past_size, REVERSE, REVERSE_HASHES, 996),
    ):
        if factor == "original":
            continue
        if factor not in ("1.6", "2.2"):
            raise ValueError("Unsupported sprite size")
        mount, files = read_package(pak, decoder, stem, hashes)
        data = bytearray(files[".uexp"])
        for offset in SIZE_OFFSETS:
            x, y = struct.unpack_from("<ff", data, offset)
            if not (0 < x == y < 1):
                raise ValueError("Unexpected sprite size")
            struct.pack_into("<ff", data, offset, x * float(factor), y * float(factor))
        files[".uexp"] = data
        overlays[f"gameproject-ps4_{suffix}_P.pak"] = pack_package(mount, stem, files)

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
    for option, direction in (("--size", "opening and future"), ("--past-size", "past")):
        parser.add_argument(option, choices=("original", "1.6", "2.2"), default="original",
                            help=f"particle size multiplier for {direction} transitions")
    parser.add_argument("--wait", choices=("original", "1", "0.5"), default="original",
                        help="scripted delay in seconds")
    args = parser.parse_args()
    if args.size == args.past_size == args.wait == "original":
        parser.error("Choose --size, --past-size or --wait. "
                     "Move the trial folder aside to restore defaults.")
    game = args.game.resolve()
    directory = Path("gameproject/content/paks")
    try:
        if not (game / "eboot.bin").is_file():
            raise ValueError("Choose the extracted game folder")
        target = game.with_name(game.name + "-mods")
        if hashlib.sha256((game / "sce_sys/param.sfo").read_bytes()).hexdigest() not in SFO_HASHES:
            raise ValueError("This trial requires the tested CUSA11919 01.00 or 01.01 metadata")
        if any(game.with_name(game.name + suffix).exists() for suffix in ("-UPDATE", "-patch")):
            raise ValueError("Use a complete game copy without a mounted update")
        if target.exists() or target.is_symlink():
            raise ValueError(f"Existing mod folder left untouched: {target}")
        overlays = build(game / directory / "gameproject-ps4.pak", oodle_decoder(args.oodle),
                         args.size, args.wait, args.past_size)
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
