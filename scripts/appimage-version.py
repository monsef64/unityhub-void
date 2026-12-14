#!/usr/bin/env python3
"""Read package.json version from an Electron ASAR archive."""
import json
import struct
import sys

path = sys.argv[1]
with open(path, "rb") as archive:
    first = archive.read(8)
    if len(first) != 8:
        raise SystemExit("Invalid ASAR header")
    header_size = struct.unpack("<I", first[4:])[0]
    tree = json.loads(archive.read(header_size))
    data_offset = 8 + header_size

    def walk(files):
        for name, entry in files.items():
            if entry.get("files"):
                yield from walk(entry["files"])
            elif name == "package.json" and "offset" in entry:
                archive.seek(data_offset + int(entry["offset"]))
                yield json.loads(archive.read(int(entry["size"])))

    package = next(walk(tree.get("files", {})), None)
    if not package or not package.get("version"):
        raise SystemExit("No package version found in ASAR")
    print(package["version"])
