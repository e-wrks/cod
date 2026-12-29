"""Run strict native observers in the freshly extracted candidate."""

import argparse
import os
from pathlib import Path
import subprocess

from build_seed import translate, verify


EXPECTED = {
    "syntax": [76, 77, 78, 62, 58, 64],
    "worlds": [14, 10],
    "declarations": [478, 467, 478],
    "files": [0, 0, 1, 2, 2, 2],
    "sources": [478, Path("compiler/Syntax.cod").stat().st_size],
    "projects": [10],
    "roots": [],
}


def prepare(clients):
    if "projects" in clients:
        subprocess.run(["workloads/projects/prepare.sh", str(Path.cwd())], check=True)
    if "sources" in clients:
        edits = Path("编辑")
        edits.mkdir()
        (edits / "marks").write_bytes("a界!\r\n界🚀!".encode())
        state = Path("bundled/pcl/State.cod").read_bytes()
        (edits / "State.cod").write_bytes(state.replace(b"visible:GrammarMark", b"visible:"))
    if "files" in clients:
        Path("input").mkdir()
        Path("input/图.bin").write_bytes("a\0界🚀\r\n".encode())
        Path("input/empty").touch()
    if "roots" in clients:
        roots = set(Path("workloads").rglob("__main__.cod"))
        roots.update(Path("workloads").glob("*/*.cod"))
        roots.update(Path("workloads/booter").rglob("*.cod"))
        roots.update(Path("compiler").rglob("*.cod"))
        print("direct project reads", len(roots))
        with Path("__main__.cod").open("w") as f:
            print('using "./workloads/projects/Read.cod" in_roots', file=f)
            for path in sorted(roots):
                print(f'in_roots(".", "{path}", "bundled", true, "")', file=f)


def check(client, seeds):
    print("checking", client)
    entry = "__main__.cod" if client == "roots" else f"workloads/{client}/__main__.cod"
    source = Path("..", client + ".c").resolve()
    binary = source.with_suffix("")
    translations = translate(entry, seeds, source)
    cc = [os.environ.get("CC", "cc"), "-std=c11", "-Wall", "-Wextra", "-Werror", "-O0"]
    if client in ("syntax", "worlds"):
        cc.append(source)
    else:
        cc.extend(["-D_POSIX_C_SOURCE=200809L", "-include", source, "bundled/os/file/InputPosix.c"])
    subprocess.run(cc + ["-o", binary], check=True)
    actual = subprocess.check_output([binary], cwd="input" if client == "files" else ".")
    expected = b"".join(f"{v}\n".encode() for v in EXPECTED[client])
    if actual != expected:
        raise SystemExit(f"{entry} expected {expected!r}, got {actual!r}")
    return translations


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("revision")
    parser.add_argument("cache", type=Path)
    parser.add_argument("scope", choices=("routine", "frontend"))
    parser.add_argument("clients", nargs="*")
    args = parser.parse_args()
    if args.scope == "frontend" and args.clients:
        parser.error("frontend runs all readers")
    clients = list(EXPECTED) if args.scope == "frontend" else args.clients or ["projects"]
    if set(clients) - EXPECTED.keys():
        parser.error("available clients: " + ", ".join(EXPECTED))
    print("clients", *clients)
    prepare(clients)
    verify(args.revision, args.cache, lambda seeds: {c: check(c, seeds) for c in clients})


if __name__ == "__main__":
    main()
