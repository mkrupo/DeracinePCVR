#!/usr/bin/env python3
"""Build a local opening-logo overlay from a supported CUSA11919 game dump."""

import argparse
import ctypes
import hashlib
from pathlib import Path
import struct
import tempfile


PAK_MAGIC = b"\xe1\x12\x6f\x5a"
PAK_FOOTER = struct.Struct("<B4sIqq20s")
PAK_ENTRY = struct.Struct("<qqqI20sBI")
WIDGET = "GameProject/Content/Script/Global/Menu/Title/OpeningLogo_Widget"
WIDGET_HASHES = {
    ".uasset": "1f32f79ad1ee10b5cc1058390566674c4a0eb9f8adb57840df2071008de90dd3",
    ".uexp": "af74fadc05ba9b8aa14baf0fd8f157158801cc7ed275509089ec8e5d1adf199d",
}
ORIGINAL_CALL = bytes.fromhex(
    "1c e6 ff ff ff 01 14 00 00 00 1e 00 00 00 00 1d 01 00 00 00 24 00 1e 00 00 80 3f 16"
)
OVERLAY_NAME = "gameproject-ps4_999_P.pak"


def fstring(value):
    return struct.pack("<i", len(value) + 1) + value + b"\0"


def read_widget(pak_path, decompress):
    with pak_path.open("rb") as pak:
        pak.seek(-PAK_FOOTER.size, 2)
        footer_offset = pak.tell()
        secure, magic, version, offset, size, digest = PAK_FOOTER.unpack(pak.read())
        if (secure or magic != PAK_MAGIC or version != 4 or
                not (0 < offset < footer_offset and 0 < size <= 16 * 1024**2) or
                offset + size != footer_offset):
            raise ValueError("Expected a supported CUSA11919 PS4 archive")
        pak.seek(offset)
        index = pak.read(size)
        mount = fstring(b"../../../")
        if hashlib.sha1(index).digest() != digest or not index.startswith(mount):
            raise ValueError("Archive index checksum or mount point did not match")

        widget = {}
        for extension, expected in WIDGET_HASHES.items():
            filename = fstring((WIDGET + extension).encode("ascii"))
            if index.count(filename) != 1:
                raise ValueError(f"Expected exactly one logo widget {extension} entry")
            entry = index.index(filename) + len(filename)
            position, packed_size, raw_size, method = struct.unpack_from("<qqqI", index, entry)
            blocks, start, end = struct.unpack_from("<Iqq", index, entry + 48)
            encrypted = index[entry + 68]
            if (method != 4 or blocks != 1 or encrypted or start != position + 73 or
                    not (0 <= position < start < end <= offset) or
                    end - start != packed_size or not (0 < packed_size < raw_size <= 65536)):
                raise ValueError("Logo archive entry layout did not match")
            pak.seek(start)
            data = decompress(pak.read(packed_size), raw_size)
            if hashlib.sha256(data).hexdigest() != expected:
                raise ValueError(f"Logo widget {extension} hash did not match the supported US builds")
            widget[extension] = data
    return mount, widget


def make_overlay(pak_path, decompress):
    mount, widget = read_widget(pak_path, decompress)
    script = widget[".uexp"]
    if script.count(ORIGINAL_CALL) != 1:
        raise ValueError("Expected exactly one logo animation call")
    # Keep the original callback and all other arguments. Accelerate only the logo animation.
    speed_at = script.index(ORIGINAL_CALL) + len(ORIGINAL_CALL) - 5
    widget[".uexp"] = script[:speed_at] + struct.pack("<f", 1024.0) + script[speed_at + 4:]
    payload = bytearray()
    index = bytearray(mount + struct.pack("<i", len(widget)))
    for extension, data in widget.items():
        entry = PAK_ENTRY.pack(len(payload), len(data), len(data), 0, hashlib.sha1(data).digest(), 0, 0)
        payload.extend(entry)
        payload.extend(data)
        index.extend(fstring((WIDGET + extension).encode("ascii")))
        index.extend(entry)
    footer = PAK_FOOTER.pack(0, PAK_MAGIC, 4, len(payload), len(index), hashlib.sha1(index).digest())
    return bytes(payload + index + footer)


def oodle_decoder(dll):
    library = ctypes.CDLL(str(dll.resolve()))
    decompress = library.OodleLZ_Decompress
    ptr, size, enum = ctypes.c_void_p, ctypes.c_ssize_t, ctypes.c_int
    decompress.argtypes = [ptr, size, ptr, size, enum, enum, enum, ptr, size, ptr, ptr, ptr, size, enum]
    decompress.restype = size

    def decode(source, raw_size):
        output = ctypes.create_string_buffer(raw_size)
        written = decompress(source, len(source), output, raw_size, 1, 0, 0, None, 0,
                             None, None, None, 0, 3)
        if written != raw_size:
            raise ValueError("The installed Oodle decoder could not read the logo widget")
        return output.raw

    return decode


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
