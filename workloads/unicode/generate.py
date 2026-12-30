"""Refresh the packed character tables in pcl and the Lean seed from Unicode 18.0.0."""

import argparse
import hashlib
from pathlib import Path
import re


TABLE = Path(__file__).resolve().parents[2] / "bundled/pcl/CharacterData.cod"
SEED = TABLE.parents[2] / "Seed/CharacterData.lean"
CORE = "09c928886a178fcafd93c29e4bd59073a058e5a100b716d425cb563ab50f68c9"
CATEGORIES = "d6b151d2d40ee9b1876d26f417980f45ffae47b6055ccf7203cb31f07a030f94"


def ranges(path, digest):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"expected Unicode 18.0.0 input at {path}")
    for line in data.decode().splitlines():
        fields = line.partition("#")[0].split(";")
        if len(fields) >= 2:
            ends = fields[0].strip().split("..")
            yield fields[1].strip(), range(int(ends[0], 16), int(ends[-1], 16) + 1)


def classes(ucd):
    # CoD v0.11.1 Source, Unicode names and operator characters.
    # Following only = 1, initial and following = 2, symbol = 3.
    codes = bytearray(0x110000)
    ignored = set(map(ord, "∀∃℩⊥"))
    for prop, points in ranges(ucd / "DerivedCoreProperties.txt", CORE):
        if prop == "Default_Ignorable_Code_Point":
            ignored.update(points)
        if prop in ("XID_Start", "XID_Continue"):
            for p in points:
                codes[p] = 2 if prop == "XID_Start" else max(1, codes[p])
    codes[ord("_")] = 2
    for prop, points in ranges(ucd / "extracted/DerivedGeneralCategory.txt", CATEGORIES):
        if prop in ("Sm", "Sc", "Sk", "So", "Pd", "Po"):
            for p in points:
                if p >= 128 and codes[p] == 0:
                    codes[p] = 3
    for c in r"!$%&*+-/:<=>\|·":
        codes[ord(c)] = 3
    for p in ignored:
        codes[p] = 0
    return bytes(codes)


def pack(codes):
    # One byte per page number and two bits per class, stored as A..P digits.
    pages = {}
    index = bytearray()
    for start in range(0, len(codes.rstrip(b"\0")), 128):
        page = codes[start:start + 128]
        index.append(pages.setdefault(page, len(pages)))
    digits = "ABCDEFGHIJKLMNOP"
    directory = "".join(digits[n >> 4] + digits[n & 15] for n in index)
    body = "".join(digits[4 * a + b] for page in pages for a, b in zip(page[::2], page[1::2]))
    return directory, body


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ucd", type=Path)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    index, body = pack(classes(args.ucd))
    update(parser, args.write, TABLE, [
        (r"(?<=point >= )\d+", str(len(index) * 64)),
        (r'(?<=page_index\(")[A-P]+', index),
        (r'(?<=digit\(")[A-P]+', body),
    ])
    update(parser, args.write, SEED, [
        (r'(?<=def pages := ")[A-P]+', index),
        (r'(?<=def pairs := ")[A-P]+', body),
    ])


def update(parser, write, path, replacements):
    original = path.read_text()
    updated = original
    for pattern, replacement in replacements:
        updated, count = re.subn(pattern, replacement, updated)
        if count != 1:
            raise ValueError(f"expected one occurrence of {pattern} in {path}")
    if write:
        path.write_text(updated)
    elif original != updated:
        parser.error(f"regenerate {path} with --write")


if __name__ == "__main__":
    main()
