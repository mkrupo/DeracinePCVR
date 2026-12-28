"""Rebuild the US loading panel at twice the pixel density.

These offsets and property layouts are specific to the two hash-checked exports.
Never call the transforms on arbitrary Unreal packages.
"""

from collections import Counter
import re
import struct

from pcvr_pak import pack_package, read_package

FRONT = "GameProject/Content/Script/Global/Menu/NowLoading/NowLoadingFront"
PANEL = {
    ".uasset": "f1a6177170dd6864970ec482878ba7186335f9791c1179d7d2bdc490c801ddf6",
    ".uexp": "65a682384968ef09da2866a0479acabbf74d7f95405fc2cd85b9cb3c7cb918be",
}
WIDGET = {
    ".uasset": "a25082d7c8fee01c163fadc1cc93dc6e1e4488aaa33bcae78cdd2a22a9469f45",
    ".uexp": "98b347ca38121e0ba58afec4f4b12181d9083accb37f190861cc51e3d289f4a7",
}


def require(condition):
    if not condition:
        raise ValueError("Unexpected loading widget layout")


def read_names(header, count, offset):
    names = []
    for _ in range(count):
        size, = struct.unpack_from("<i", header, offset)
        start = offset + 4
        if size < 0:
            end = start - 2 * size
            names.append(header[start:end - 2].decode("utf-16le"))
        else:
            end = start + size
            names.append(header[start:end - 1].decode("utf-8"))
        offset = end + 4  # name hash
    return names, offset


def shorten_hold(data):
    # Move the closing keys together. Preserve intervals within the animated exit.
    groups = (
        (9.25, {"020000": 16}),
        (9.499999046325684, {"000000": 4}),
        (9.5, {"020000": 212}),
        (11.0, {"020000": 244, "000000": 52, "000001": 44}),
    )
    for time, expected in groups:
        pattern = re.escape(struct.pack("<f", time))
        offsets = [match.start() for match in re.finditer(pattern, data)]
        require(Counter(data[i - 3:i].hex() for i in offsets) == expected)
        for offset in offsets:
            struct.pack_into("<f", data, offset, time - 1.5)


def double_float(data, offset):
    value, = struct.unpack_from("<f", data, offset)
    struct.pack_into("<f", data, offset, value * 2)


def resize_widget(header, data):
    count, start, _, _, exports, table = struct.unpack_from("<6i", header, 41)
    names, end = read_names(header, count, start)
    require((count, end, len(header), len(data)) == (313, 8275, 44335, 234656))

    def prop(name, kind):
        return struct.pack("<4I", names.index(name), 0, names.index(kind), 0)

    # Add Size to the name table for the ten font overrides. Some arrow slots
    # omit a default extent. It must become explicit when the canvas doubles.
    size_entry = bytes.fromhex("0500000053697a6500b26733eb")
    font_size = struct.pack("<6IBi", count, 0, names.index("IntProperty"), 0, 4, 0, 0, 48)
    terminator = struct.pack("<II", 202, 0)
    insertions = {}
    changed = set()
    curves = {}
    for number in range(1, exports + 1):
        row = table + (number - 1) * 104
        key = names[struct.unpack_from("<I", header, row + 16)[0]]
        length, offset = struct.unpack_from("<qq", header, row + 28)
        offset -= len(header)
        section = data[offset:offset + length]
        if key == "MovieScene2DTransformSection":
            require(44 <= number <= 63)
            # Scale translation values and tangents, including duplicate curves.
            original = bytes(section[142:223])
            for start in (142, 169, 196):
                for field in (0, 4, 12):
                    double_float(data, offset + start + field)
            curves[original] = bytes(data[offset + 142:offset + 223])
        if key == "CanvasPanelSlot":
            for name in ("Left", "Top", "Right", "Bottom"):
                index = section.find(prop(name, "FloatProperty"))
                if index >= 0:
                    double_float(data, offset + index + 25)

        if number in (26, 27, 28, 29, 30, 31, 36, 37):
            require(key == "CanvasPanelSlot")
            name, value = ("Bottom", 60.0) if number in (29, 31) else ("Right", 200.0)
            layout = offset + section.index(prop("LayoutData", "StructProperty"))
            margins = offset + section.index(prop("Offsets", "StructProperty"))
            require(prop(name, "FloatProperty") not in section)
            pos = margins + 49 + struct.unpack_from("<I", data, margins + 16)[0] - 8
            require(data[pos:pos + 8] == terminator)
            insertions[pos] = struct.pack("<6IBf", names.index(name), 0,
                                          names.index("FloatProperty"), 0, 4, 0, 0, value)
            for field in (layout, margins):
                old, = struct.unpack_from("<i", data, field + 16)
                struct.pack_into("<i", data, field + 16, old + len(font_size))
            changed.add(number)
        if 243 <= number <= 252:
            font = offset + section.index(struct.pack("<6I", 135, 0, 272, 0, 70, 0))
            pos = font + 49 + 62
            require(data[pos:pos + 8] == terminator)
            struct.pack_into("<i", data, font + 16, 70 + len(font_size))
            insertions[pos] = font_size
            changed.add(number)

    require(sum(data.count(old) for old in curves) == 20)
    for old, new in curves.items():
        data[:] = data.replace(old, new)
    shorten_hold(data)

    # Export positions include the header. Each inserted property occupies 29 bytes.
    require(len(changed) == len(insertions) == 18)
    for number in range(1, exports + 1):
        row = table + (number - 1) * 104 + 28
        length, offset = struct.unpack_from("<qq", header, row)
        shift = sum(len(tag) for pos, tag in insertions.items() if pos < offset - len(header))
        struct.pack_into("<qq", header, row, length + (len(font_size) if number in changed else 0),
                         offset + len(size_entry) + shift)
    for pos in sorted(insertions, reverse=True):
        data[pos:pos] = insertions[pos]
    for field in (24, 61, 69, 73, 165, 169, 189):
        old, = struct.unpack_from("<I", header, field)
        require(old >= end)
        shift = len(size_entry) + (len(font_size) * len(insertions) if field == 169 else 0)
        struct.pack_into("<I", header, field, old + shift)
    struct.pack_into("<i", header, 41, count + 1)
    header[end:end] = size_entry


def build_panel(pak, decoder):
    overlays = {}
    for suffix, stem, hashes in ((994, FRONT + "Widget", WIDGET), (995, FRONT + "_BP", PANEL)):
        mount, files = read_package(pak, decoder, stem, hashes)
        header = bytearray(files[".uasset"])
        data = bytearray(files[".uexp"])
        if suffix == 994:
            resize_widget(header, data)
        else:
            require(struct.unpack_from("<ii", data, 1804) == (1920, 1200))
            struct.pack_into("<ii", data, 1804, 3840, 2400)
        overlays[f"gameproject-ps4_{suffix}_P.pak"] = pack_package(
            mount, stem, {".uasset": header, ".uexp": data}
        )
    return overlays
