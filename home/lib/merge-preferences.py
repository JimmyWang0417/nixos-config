"""Merge public preferences into writable application files at HM activation."""

import json
import os
from pathlib import Path
import stat
import sys
from tempfile import NamedTemporaryFile


def unique_object(pairs):
    obj = dict(pairs)
    if len(obj) != len(pairs):
        raise ValueError("duplicate JSON key")
    return obj


def merge_json(original, defaults, *keys):
    seed_bytes = Path(defaults).read_bytes()
    if original is None:
        return seed_bytes
    seed = json.loads(seed_bytes)
    data = json.loads(original, object_pairs_hook=unique_object)
    if not isinstance(data, dict):
        raise ValueError("expected a JSON object")
    # Python considers True == 1. The applications distinguish their types.
    if all(type(data.get(k)) is type(seed[k]) and data[k] == seed[k] for k in keys):
        return original
    data.update({k: seed[k] for k in keys})
    return (
        json.dumps(data, ensure_ascii=False, indent=2, allow_nan=False) + "\n"
    ).encode()


def merge_flags(original, *flags):
    required = {flag.partition("=")[0]: flag for flag in flags}
    seen = set()
    lines = []
    for line in (original or b"").decode().splitlines(keepends=True):
        name = line.strip().partition("=")[0]
        if name not in required:
            lines.append(line)
        elif name not in seen:
            lines.append(
                line if line.strip() == required[name] else required[name] + "\n"
            )
            seen.add(name)
    for name, flag in required.items():
        if name not in seen:
            if lines and not lines[-1].endswith("\n"):
                lines.append("\n")
            lines.append(flag + "\n")
    return "".join(lines).encode()


def apply(target, mode, *args):
    path = Path.home() / target
    if any(parent.is_symlink() for parent in path.parents):
        return
    try:
        info = path.lstat()
    except FileNotFoundError:
        info = None
        original = None
    else:
        if not stat.S_ISREG(info.st_mode):
            return
        original = path.read_bytes()

    merge = {"--json": merge_json, "--flags": merge_flags}[mode]
    try:
        updated = merge(original, *args)
    except (ValueError, RecursionError):
        # Never log application data, including fragments of malformed JSON.
        print(f"Skipping invalid preferences: {path}", file=sys.stderr)
        return
    if updated == original:
        return

    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    prefix = f".{path.name}.orion-"
    with NamedTemporaryFile(dir=path.parent, prefix=prefix, delete=False) as output:
        temp = Path(output.name)
        try:
            output.write(updated)
            output.flush()
            if info is None:
                # Another process may have created the file since the first read.
                try:
                    os.link(temp, path)
                except FileExistsError:
                    pass
                return

            # Keep a separate 0600 copy, even if the application rewrites its
            # old file descriptor. Never replace a previous backup.
            with NamedTemporaryFile(
                dir=path.parent, prefix=prefix, suffix=".bak", delete=False
            ) as backup:
                backup.write(original)
                backup.flush()
                os.fsync(backup.fileno())
            try:
                current = path.lstat()
            except FileNotFoundError:
                return
            if (
                os.path.samestat(info, current)
                and current.st_ctime_ns == info.st_ctime_ns
            ):
                temp.replace(path)
            else:
                print(
                    f"Skipping concurrently changed preferences: {path}",
                    file=sys.stderr,
                )
        finally:
            temp.unlink(missing_ok=True)


if __name__ == "__main__":
    apply(*sys.argv[1:])
