"""Build only in fresh roots. Keep the receipt and the verified executable together."""

import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def key(data):
    return hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()


def files(directory):
    return sorted(p for p in directory.rglob("*") if p.is_file())


def inputs():
    paths = [Path(name) for name in ("lean-toolchain", "lakefile.toml", "Main.lean")]
    if Path("lake-manifest.json").exists():
        paths.append(Path("lake-manifest.json"))
    return paths + files(Path("Seed"))


def configuration(prefix):
    # The small lake and lean launchers depend on shared libraries, headers,
    # compiled modules, clang and the linker in the resolved distribution.
    tools = {str(p.relative_to(prefix)): digest(p)
             for part in ("bin", "include", "lib") for p in files(prefix / part)}
    return {
        "inputs": {str(p): digest(p) for p in inputs()},
        "recipe": digest(Path(__file__)),
        "pin": Path("lean-toolchain").read_text().strip(),
        "host": [platform.system(), platform.machine(), *platform.libc_ver()],
        "toolchain": key(tools),
        "prefix": str(prefix),
        "lean": subprocess.check_output([prefix / "bin/lean", "--version"], text=True).strip(),
        "lake": subprocess.check_output([prefix / "bin/lake", "--version"], text=True).strip(),
    }


def build(root, prefix, config):
    for name in config["inputs"]:
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(name, path)
    env = {"HOME": str(root), "PATH": str(prefix / "bin") + os.pathsep + os.defpath,
           "LC_ALL": "C"}
    subprocess.run([prefix / "bin/lake", "build"], cwd=root, env=env, check=True)
    return root / ".lake/build/bin/cod-lean"


def translate(entry, seeds, source):
    pair = []
    for seed in seeds:
        output = subprocess.check_output([seed, ".", entry])
        if pair and output != source.read_bytes():
            raise SystemExit(f"clean builds disagree on {entry}")
        source.write_bytes(output)
        pair.append(digest(source))
    return pair


def valid_pair(pair):
    return isinstance(pair, list) and len(pair) == 2 and all(
        isinstance(value, str) and re.fullmatch("[0-9a-f]{64}", value) for value in pair)


def complete(receipt, config):
    compared = receipt["translations"]
    return (receipt["config"] == config
            and re.fullmatch("[0-9a-f]{40}|[0-9a-f]{64}", receipt["revision"])
            and valid_pair(receipt["builds"])
            and isinstance(compared, dict) and compared
            and all(valid_pair(pair) and pair[0] == pair[1] for pair in compared.values()))


def restore(entry, config, seed):
    try:
        receipt = json.loads((entry / "receipt.json").read_text())
        if key(receipt) != (entry / "checksum").read_text() or not complete(receipt, config):
            return None
        shutil.copy(entry / "cod-lean", seed)
        if digest(seed) == receipt["builds"][0] and os.access(seed, os.X_OK):
            return receipt
    except (OSError, ValueError, KeyError, TypeError, IndexError):
        pass
    return None


def publish(entry, receipt, seed):
    entry.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=entry.parent) as stage:
        ready = Path(stage) / "ready"
        ready.mkdir()
        shutil.copy(seed, ready / "cod-lean")
        if digest(ready / "cod-lean") != receipt["builds"][0]:
            raise SystemExit("seed changed during publication")
        (ready / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
        (ready / "checksum").write_text(key(receipt))
        if entry.exists():
            entry.rename(Path(stage) / "old")
        ready.rename(entry)


def verify(revision, cache, run):
    pin = Path("lean-toolchain").read_text().strip()
    prefix = Path(subprocess.check_output(
        ["elan", "run", pin, "lean", "--print-prefix"], text=True).strip())
    config = configuration(prefix)
    entry = cache / key(config)
    print("toolchain", pin, prefix, config["lean"], config["lake"])
    print("seed key", entry.name)
    seed = Path("../cod-lean").resolve()
    receipt = restore(entry, config, seed)
    if receipt is not None:
        print("reusing clean builds from", receipt["revision"], *receipt["builds"])
        print("original comparison", receipt["translations"])
        run([seed])
        return

    print("no matching verified seed, building twice")
    seeds = [build(Path("..", name).resolve(), prefix, config) for name in ("first", "second")]
    builds = [digest(seed) for seed in seeds]
    print("clean builds", *builds)
    translations = run(seeds)
    evidence = {"revision": revision, "config": config, "builds": builds,
                "translations": translations}
    if not complete(evidence, config):
        raise SystemExit("incomplete comparison")
    print("paired translations", translations)
    publish(entry, evidence, seeds[0])
    print("published", entry)
