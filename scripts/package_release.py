#!/usr/bin/env python3
"""Package the staged 云中札记.app as dist/云中札记-<version>.zip.

The archive mirrors the staged app only (no task data), keeps directory and
file modes, stores framework symlinks as symlinks, and uses UTF-8 names.
Older 云中札记-*.zip archives in dist/ are removed after the new archive passes
its integrity check.
"""

from __future__ import annotations

import os
import plistlib
import stat
import sys
import zipfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
APP = DIST / "云中札记.app"
INFO_PLIST = APP / "Contents" / "Info.plist"


def collect_entries(root: Path) -> list[tuple[Path, str, os.stat_result, bool]]:
    """Return a deterministic pre-order walk without following symlinks."""
    entries: list[tuple[Path, str, os.stat_result, bool]] = []

    def visit(path: Path, archive_name: str) -> None:
        info = path.lstat()
        if stat.S_ISLNK(info.st_mode):
            entries.append((path, archive_name, info, True))
            return
        if stat.S_ISDIR(info.st_mode):
            entries.append((path, archive_name + "/", info, False))
            for child in sorted(path.iterdir(), key=lambda item: item.name):
                visit(child, f"{archive_name}/{child.name}")
            return
        entries.append((path, archive_name, info, False))

    visit(root, root.name)
    return entries


def zip_info_for(path: Path, archive_name: str, info: os.stat_result) -> zipfile.ZipInfo:
    timestamp = time_localtime(info.st_mtime)
    zi = zipfile.ZipInfo(archive_name, date_time=timestamp)
    zi.create_system = 3  # Unix permissions and symlinks
    zi.external_attr = (info.st_mode & 0xFFFF) << 16
    return zi


def time_localtime(timestamp: float) -> tuple[int, int, int, int, int, int]:
    import time

    return time.localtime(timestamp)[:6]


def build_archive(app: Path, destination: Path) -> None:
    entries = collect_entries(app)
    with zipfile.ZipFile(destination, "w", allowZip64=True) as archive:
        for path, archive_name, info, is_symlink in entries:
            zi = zip_info_for(path, archive_name, info)
            if stat.S_ISDIR(info.st_mode):
                zi.compress_type = zipfile.ZIP_STORED
                archive.writestr(zi, b"")
            elif is_symlink:
                zi.compress_type = zipfile.ZIP_STORED
                archive.writestr(zi, os.readlink(path).encode("utf-8"))
            else:
                zi.compress_type = zipfile.ZIP_DEFLATED
                zi.compress_level = 9
                with path.open("rb") as source:
                    archive.writestr(zi, source.read())

    with zipfile.ZipFile(destination) as archive:
        bad = archive.testzip()
        if bad is not None:
            destination.unlink(missing_ok=True)
            raise RuntimeError(f"Zip integrity check failed at {bad}")
        tops = {item.filename.split("/", 1)[0] for item in archive.infolist()}
        if tops != {app.name}:
            destination.unlink(missing_ok=True)
            raise RuntimeError(f"Unexpected top-level archive entries: {sorted(tops)}")


def main() -> int:
    if not APP.is_dir() or not INFO_PLIST.is_file():
        print(f"Missing staged app: {APP}", file=sys.stderr)
        return 1

    with INFO_PLIST.open("rb") as handle:
        info = plistlib.load(handle)
    version = info.get("CFBundleShortVersionString")
    if not isinstance(version, str) or not version:
        print("Missing CFBundleShortVersionString in staged Info.plist", file=sys.stderr)
        return 1

    destination = DIST / f"云中札记-{version}.zip"
    temp = DIST / f".云中札记-{version}.zip.tmp"
    temp.unlink(missing_ok=True)
    build_archive(APP, temp)
    temp.replace(destination)

    for old in sorted(DIST.glob("云中札记-*.zip")):
        if old != destination:
            old.unlink()

    print(f"Packaged {destination} ({destination.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
