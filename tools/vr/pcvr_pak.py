"""Read hash-pinned single-block game entries and assemble small local PAK v4 overlays."""

import ctypes
import hashlib
import struct

PAK_MAGIC = b"\xe1\x12\x6f\x5a"
PAK_FOOTER = struct.Struct("<B4sIqq20s")
PAK_ENTRY = struct.Struct("<qqqI20sBI")


def fstring(value):
    return struct.pack("<i", len(value) + 1) + value + b"\0"


def read_package(pak_path, decompress, stem, hashes):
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

        files = {}
        for extension, expected in hashes.items():
            filename = fstring((stem + extension).encode("ascii"))
            if index.count(filename) != 1:
                raise ValueError(f"Expected exactly one {stem}{extension} entry")
            entry = index.index(filename) + len(filename)
            position, packed_size, raw_size, method = struct.unpack_from("<qqqI", index, entry)
            blocks, start, end = struct.unpack_from("<Iqq", index, entry + 48)
            encrypted = index[entry + 68]
            if (method != 4 or blocks != 1 or encrypted or start != position + 73 or
                    not (0 <= position < start < end <= offset) or
                    end - start != packed_size or not (0 < packed_size < raw_size <= 256 * 1024)):
                raise ValueError("Archive entry layout did not match")
            pak.seek(start)
            data = decompress(pak.read(packed_size), raw_size)
            if hashlib.sha256(data).hexdigest() != expected:
                raise ValueError(f"Unexpected contents for {stem}{extension}")
            files[extension] = data
    return mount, files


def pack_package(mount, stem, files):
    payload = bytearray()
    index = bytearray(mount + struct.pack("<i", len(files)))
    for extension, data in files.items():
        entry = PAK_ENTRY.pack(len(payload), len(data), len(data), 0, hashlib.sha1(data).digest(), 0, 0)
        payload.extend(entry)
        payload.extend(data)
        index.extend(fstring((stem + extension).encode("ascii")))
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
            raise ValueError("The installed Oodle decoder could not read a package entry")
        return output.raw

    return decode
