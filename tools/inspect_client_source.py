"""Record installed Forever build and hotfix cache provenance; optionally inspect a decoded SQLite export.

Read-only for client and database. BuildInfo is a decoder assertion, not proof
that every hotfix was applied. This tool never updates generated weights or data.
"""
from __future__ import annotations
import argparse
import csv
from contextlib import closing
import datetime as dt
import hashlib
import json
import re
import sqlite3
from pathlib import Path

TABLES = ("Item", "ItemSparse", "ItemEffect", "ItemXItemEffect", "ItemSet", "ItemSetSpell", "SpellEffect", "Talent")

def require(condition, reason):
    if not condition: raise ValueError(reason)

def fingerprint(path):
    before = path.stat()
    require(path.is_file() and before.st_size > 0, f"empty or missing file: {path.name}")
    with path.open("rb") as inp:
        digest = hashlib.file_digest(inp, "sha256").hexdigest()
    after = path.stat()
    require((before.st_size, before.st_mtime_ns) == (after.st_size, after.st_mtime_ns), f"file changed during fingerprint: {path.name}")
    return {"bytes": before.st_size, "sha256": digest, "modifiedUTC": dt.datetime.fromtimestamp(before.st_mtime,dt.timezone.utc).isoformat()}

def inspect_install(root, expected, locale):
    root = root.resolve(strict=True)
    require(re.fullmatch(r"[a-z]{2}[A-Z]{2}", locale), "invalid locale")
    info = root/".build.info"
    with info.open(encoding="utf-8-sig",newline="") as src:
        reader = csv.reader(src,delimiter="|")
        fields = [name.split("!",1)[0] for name in next(reader)]
        rows = [dict(zip(fields,row)) for row in reader]
    matches = [row for row in rows if row.get("Active")=="1" and row.get("Product")=="wowf"]
    require(len(matches)==1,"expected exactly one active wowf build")
    version = matches[0].get("Version", "")
    require(re.fullmatch(r"1\.60\.\d+\.\d+",version) and int(version.rsplit(".",1)[1])==expected,"installed wowf build mismatch")
    cache = root/"_forever_"/"Cache"/"ADB"/locale/"DBCache.bin"
    require(cache.resolve().is_relative_to(root), "cache outside installation")
    result = {"product":"wowf","version":version,"build":expected,"locale":locale,
              "buildInfo":fingerprint(info),"clientRoot":str(root),"hotfixCachePath":str(cache),
              "hotfixCache":fingerprint(cache) if cache.is_file() else None,
              "status":"installed-source-identified-not-decoded","automaticActionsReady":False}
    return result

def inspect_sqlite(path, version):
    path = path.resolve(strict=True)
    require(not Path(str(path)+"-wal").exists(), "SQLite has a WAL; close/checkpoint the exporter before inspection")
    meta = fingerprint(path)
    with closing(sqlite3.connect(path.as_uri()+"?mode=ro",uri=True)) as db:
        db.execute("PRAGMA query_only=ON")
        db.execute("PRAGMA trusted_schema=OFF")
        schema = {r[0] for r in db.execute("SELECT name FROM sqlite_schema WHERE type='table'")}
        require("BuildInfo" in schema,"decoded database lacks BuildInfo")
        rows = db.execute("SELECT Version, Product, HotfixPush FROM BuildInfo LIMIT 2").fetchall()
        require(len(rows)==1 and rows[0][0]==version and rows[0][1]=="wowf", "decoded build or product mismatch")
        push = rows[0][2]
        require(type(push) is int and push>0,"decoder reports no hotfix push; not a current hotfix-applied candidate")
        coverage = {table: db.execute(f'SELECT COUNT(*) FROM "{table}"').fetchone()[0] if table in schema else None for table in TABLES}
        require((coverage["Item"] or 0)>0 and (coverage["ItemSparse"] or 0)>0,"decoded item records missing")
    require(fingerprint(path)==meta,"decoded database changed during inspection")
    return {"path":str(path),"fingerprint":meta,"declaredHotfixPush":push,"tableRows":coverage,
            "missingOrEmptyTables":[t for t,count in coverage.items() if not count],
            "status":"decoded-candidate-pending-schema-and-hotfix-validation"}

def main(argv=None):
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--wow-root",type=Path,required=True)
    p.add_argument("--build",type=int,required=True)
    p.add_argument("--locale",default="enUS")
    p.add_argument("--extraction-log",type=Path)
    p.add_argument("--sqlite",type=Path)
    p.add_argument("--out",type=Path,required=True)
    args=p.parse_args(argv)
    try:
        receipt=inspect_install(args.wow_root,args.build,args.locale)
        if args.extraction_log:
            receipt["extractorLog"]={"path":str(args.extraction_log.resolve()),**fingerprint(args.extraction_log)}
        if args.sqlite:
            receipt["decodedExport"]=inspect_sqlite(args.sqlite,receipt["version"])
        with args.out.open("x",encoding="utf-8") as output:
            json.dump(receipt,output,indent=2,sort_keys=True); output.write("\n")
        print(f"Verified installed {receipt['version']}; hotfix cache {'present' if receipt['hotfixCache'] else 'missing'}; catalog not marked current.")
    except (OSError,ValueError,sqlite3.Error,StopIteration) as exc:
        p.exit(2,f"Source receipt rejected: {exc}\n")
    return 0

if __name__=="__main__": raise SystemExit(main())
