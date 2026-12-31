"""Build the runtime-only LibForeverGear release ZIP from the TOC manifest.

The archive contains one top-level LibForeverGear/ folder with the TOC, every
Lua file it lists, and the MIT LICENSE. Development files (docs, tests, tools,
catalog JSON, Git metadata, local caches) are excluded.
"""
from __future__ import annotations

import hashlib
import json
import re
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ADDON = "LibForeverGear"


def parse_toc():
    toc = ROOT / f"{ADDON}.toc"
    lines = toc.read_text(encoding="ascii").splitlines()
    meta = {}
    body = []
    for line in lines:
        stripped = line.strip()
        if not stripped:
            continue
        if stripped.startswith("##"):
            match = re.match(r"##\s*([^:]+):\s*(.*)", stripped)
            if match:
                meta[match.group(1).strip()] = match.group(2).strip()
        elif stripped.startswith("#"):
            continue
        else:
            body.append(stripped)
    return meta, body


def core_version():
    text = (ROOT / "Core.lua").read_text(encoding="utf-8")
    match = re.search(r'^Lib\.VERSION\s*=\s*"([^"]+)"', text, re.M)
    assert match, "Core.lua does not declare Lib.VERSION"
    return match.group(1)


def build():
    meta, body = parse_toc()
    version = meta.get("Version")
    assert version, "TOC is missing ## Version:"
    assert core_version() == version, "TOC and Core.lua versions differ"
    assert meta.get("Interface") == "16001", "unexpected Interface value"

    files = [f"{ADDON}.toc", *body, "LICENSE"]
    assert len(files) == len(set(files)), "duplicate manifest entries"
    for name in body:
        assert name.endswith(".lua"), f"unexpected TOC body entry: {name}"
        assert "\\" not in name and not name.startswith("/") and ".." not in Path(name).parts, name
    for name in files:
        path = ROOT / name
        assert path.is_file() and path.stat().st_size > 0, f"missing or empty runtime file: {name}"

    out_dir = ROOT / "dist"
    out_dir.mkdir(exist_ok=True)
    archive = out_dir / f"{ADDON}-{version}.zip"
    expected = {f"{ADDON}/{name}" for name in files}
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zf:
        for name in files:
            zf.write(ROOT / name, f"{ADDON}/{name}")

    hashes = {}
    with zipfile.ZipFile(archive) as zf:
        assert set(zf.namelist()) == expected, "archive entries do not match the manifest"
        assert zf.testzip() is None, "archive integrity check failed"
        for name in files:
            entry = f"{ADDON}/{name}"
            data = zf.read(entry)
            source = (ROOT / name).read_bytes()
            assert data == source, f"archived content differs from source: {name}"
            hashes[name] = hashlib.sha256(data).hexdigest()

    manifest = {
        "addon": ADDON,
        "version": version,
        "interface": meta["Interface"],
        "archive": archive.name,
        "archiveBytes": archive.stat().st_size,
        "archiveSHA256": hashlib.sha256(archive.read_bytes()).hexdigest(),
        "files": hashes,
    }
    (out_dir / f"{ADDON}-{version}.sha256.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    print(f"Verified {archive.relative_to(ROOT)} ({archive.stat().st_size} bytes, {len(files)} files)")
    print(f"SHA-256 {manifest['archiveSHA256']}")
    return archive


if __name__ == "__main__":
    build()
