#!/usr/bin/env python3
"""Prepare enhanced loading screens from your US copy of Déraciné."""

import argparse
import hashlib
from pathlib import Path
import struct
import tempfile

from loading_widget import build_panel
from pcvr_pak import oodle_decoder, pack_package, read_package

# Limit setup to the exact game metadata used in the replay trials.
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


def build(pak, decoder, size, wait, past_size="original", *, enhanced=False):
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
        # Halve world scale to keep the higher-density front panel at its original size.
        if enhanced:
            if data[10162:10174] != struct.pack("<fff", 0.05, 0.05, 0.05):
                raise ValueError("Unexpected panel scale")
            struct.pack_into("<fff", data, 10162, 0.025, 0.025, 0.025)
        # Keep the readiness check and fades intact.
        if struct.unpack_from("<f", data, DELAY_OFFSET) != (2.0,):
            raise ValueError("Unexpected loading delay")
        struct.pack_into("<f", data, DELAY_OFFSET, float(wait))
        files[".uexp"] = data
        overlays["gameproject-ps4_998_P.pak"] = pack_package(mount, LEVEL, files)
    return overlays


EXPECTED = (
    "09da57be7a851084a124ea786a0aa26b8c1deee4a348ce87a5baf3738ecace48",
    "0b4bf9911765be7b025bea5cc165c2f68db5967121970e03f2ed23ad00edebf8",
    "f65b686fdc82c9fac6877f3d5223a45909db3c2cd32edeefa1baa095fac3d1cc",
    "8f6c29205b21e757e6e422e45a8d2cfc5edadeb138c27353f887248702131adf",
    "204d80da03809f6d3da169089e7b3a3a24593f0ed60ed2802995f12a4704c2ca",
)


def prepare(pak, decoder):
    files = build(pak, decoder, "2.2", "0.5", "2.2", enhanced=True)
    files.update(build_panel(pak, decoder))
    expected = {f"gameproject-ps4_{n}_P.pak": sha for n, sha in enumerate(EXPECTED, 994)}
    if {name: hashlib.sha256(data).hexdigest() for name, data in files.items()} != expected:
        raise ValueError("Generated files differ from the tested loading screens")
    return files


def choose_inputs():
    from tkinter import Tk, filedialog, messagebox

    root = Tk()
    root.withdraw()
    game = filedialog.askopenfilename(title="Select your extracted Déraciné eboot.bin",
                                      filetypes=[("Game", "eboot.bin")])
    if not game or not messagebox.askokcancel(
        "Select a trusted Oodle decoder",
        "Next, select oo2core_*_win64.dll from a trusted local game installation. "
        "Setup will run code from that DLL. Do not select files from unknown sources."
    ):
        raise SystemExit("Setup cancelled.")
    dll = filedialog.askopenfilename(title="Select your local 64-bit Oodle decoder",
                                     filetypes=[("Oodle", "oo2core_*_win64.dll")])
    if not dll:
        raise SystemExit("Setup cancelled.")
    root.destroy()
    return Path(game).parent, Path(dll)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game", type=Path, help="extracted folder containing eboot.bin")
    parser.add_argument("--oodle", type=Path, help="trusted locally installed 64-bit Oodle DLL")
    parser.add_argument("--user", type=Path, help="destination pc-vr/user directory")
    trial = parser.add_argument_group("developer trials in a disposable game copy",
                                      "Any of these flags selects the separate -mods workflow.")
    for option in ("--size", "--past-size"):
        trial.add_argument(option, choices=("original", "1.6", "2.2"))
    trial.add_argument("--wait", choices=("original", "1", "0.5"))
    args = parser.parse_args()
    experimental = any((args.size, args.past_size, args.wait))
    if experimental and (args.user or all(x in (None, "original")
                                          for x in (args.size, args.past_size, args.wait))):
        parser.error("Choose a trial change and omit --user for disposable -mods trials.")
    if not args.game and not args.oodle and not experimental:
        args.game, args.oodle = choose_inputs()
    if not args.game or not args.oodle:
        parser.error("Supply both --game and --oodle.")
    game = args.game.resolve()
    directory = Path("gameproject/content/paks")
    try:
        if not (game / "eboot.bin").is_file():
            raise ValueError("Choose the extracted game folder")
        if hashlib.sha256((game / "sce_sys/param.sfo").read_bytes()).hexdigest() not in SFO_HASHES:
            raise ValueError("Expected the tested CUSA11919 01.00 or merged 01.01 metadata")
        if any(game.with_name(game.name + suffix).exists() for suffix in ("-UPDATE", "-patch")):
            raise ValueError("Use a complete game copy without a mounted update")
        mods = game.with_name(game.name + "-mods")
        if mods.exists() or mods.is_symlink():
            raise ValueError(f"Existing mod folder left untouched: {mods}")
        pak = game / directory / "gameproject-ps4.pak"
        decoder = oodle_decoder(args.oodle)
        if experimental:
            target = mods
            overlays = build(pak, decoder, args.size or "original", args.wait or "original",
                             args.past_size or "original")
        else:
            user = args.user or Path(__file__).resolve().parents[2] / "pc-vr/user"
            if not user.is_dir():
                raise ValueError("Choose the pc-vr/user folder of the new release")
            target = user / "loading-overlay"
            overlays = prepare(pak, decoder)
        if any((game / directory / name).exists() for name in overlays):
            raise ValueError("A loading overlay is already present in the game copy")
        if target.exists() or target.is_symlink():
            if not experimental and target.is_dir() and all(
                (target / name).is_file() and (target / name).read_bytes() == data
                for name, data in overlays.items()
            ):
                print("Enhanced loading screens are already installed.")
                return
            raise ValueError(f"Move the previous overlay aside first: {target}")
        with tempfile.TemporaryDirectory(dir=target.parent) as temp:
            stage = Path(temp) / "prepared"
            output = stage / directory if experimental else stage
            output.mkdir(parents=True)
            for name, data in overlays.items():
                (output / name).write_bytes(data)
            stage.rename(target)
    except (OSError, ValueError, struct.error, AttributeError) as error:
        parser.exit(1, f"{error}\n")
    if experimental:
        print(f"Trial active for this game copy. Move {target} aside to restore defaults.")
    else:
        print("Enhanced loading screens are ready. Change them in Options > Game.")


if __name__ == "__main__":
    main()
