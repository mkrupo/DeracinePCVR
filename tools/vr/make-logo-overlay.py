#!/usr/bin/env python3
"""Build a local opening-logo overlay from a supported CUSA11919 game dump."""

import argparse
from pathlib import Path
import struct
import tempfile

from pcvr_pak import oodle_decoder, pack_package, read_package


WIDGET = "GameProject/Content/Script/Global/Menu/Title/OpeningLogo_Widget"
WIDGET_HASHES = {
    ".uasset": "1f32f79ad1ee10b5cc1058390566674c4a0eb9f8adb57840df2071008de90dd3",
    ".uexp": "af74fadc05ba9b8aa14baf0fd8f157158801cc7ed275509089ec8e5d1adf199d",
}
ORIGINAL_CALL = bytes.fromhex(
    "1c e6 ff ff ff 01 14 00 00 00 1e 00 00 00 00 1d 01 00 00 00 24 00 1e 00 00 80 3f 16"
)
OVERLAY_NAME = "gameproject-ps4_999_P.pak"


def make_overlay(pak_path, decompress):
    mount, widget = read_package(pak_path, decompress, WIDGET, WIDGET_HASHES)
    script = widget[".uexp"]
    if script.count(ORIGINAL_CALL) != 1:
        raise ValueError("Expected exactly one logo animation call")
    # Keep the original callback and all other arguments. Accelerate only the logo animation.
    speed_at = script.index(ORIGINAL_CALL) + len(ORIGINAL_CALL) - 5
    widget[".uexp"] = script[:speed_at] + struct.pack("<f", 1024.0) + script[speed_at + 4:]
    return pack_package(mount, WIDGET, widget)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game", type=Path, required=True, help="directory containing eboot.bin")
    parser.add_argument("--oodle", type=Path, required=True, help="path to a locally installed 64-bit Oodle DLL")
    parser.add_argument("--user", type=Path, required=True, help="pc-vr/user directory of the new release")
    args = parser.parse_args()
    base_pak = args.game / "gameproject/content/paks/gameproject-ps4.pak"
    out = args.user / "logo-overlay" / OVERLAY_NAME
    try:
        if not (args.game / "eboot.bin").is_file() or not args.user.is_dir():
            raise ValueError("Select the extracted game and PCVR user directories")
        overlay = make_overlay(base_pak, oodle_decoder(args.oodle))
        out.parent.mkdir(exist_ok=True)
        if out.exists():
            if out.read_bytes() != overlay:
                raise ValueError(f"Another file exists at {out}")
        else:
            with tempfile.NamedTemporaryFile(dir=out.parent, delete=False) as pending:
                temp = Path(pending.name)
                try:
                    pending.write(overlay)
                    pending.close()
                    temp.rename(out)
                finally:
                    temp.unlink(missing_ok=True)
    except (OSError, ValueError, struct.error) as error:
        parser.exit(1, f"{error}\n")
    print(f"Logo overlay ready at {out}")


if __name__ == "__main__":
    main()
