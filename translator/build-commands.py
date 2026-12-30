"""Translate and link both production commands into a fresh directory."""

import argparse
from pathlib import Path

from units import build_command


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("translator", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("-O", choices=("0", "2"), default="0")
args = parser.parse_args()
args.output.mkdir(parents=True)
for name in ("cfe", "cod"):
    program, _ = build_command(args.translator.resolve(), name, args.output, "-O" + args.O)
    print(program, flush=True)
