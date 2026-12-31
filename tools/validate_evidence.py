"""Read AutoGear's explicit evidence payloads without evaluating SavedVariables Lua.

This is an observation report, not a generator input for rank data. Never marks
an entire snapshot current or assumes all items sharing a base ID are equivalent.
"""
from __future__ import annotations
import argparse
import base64
import hashlib
import json
import math
import re
from pathlib import Path

MAX_FILE = 32 * 1024 * 1024
MAX_RECORD = 262144
MAX_RECORDS = 8
PREFIX = "AGE1:"
TOKEN = re.compile(r"[A-Za-z0-9+/=]+(?:\.[A-Za-z0-9+/=]+)*")
ASSIGNMENT = re.compile(r'^\s*AutoGearEvidenceDB\s*=\s*"(AGE1:[A-Za-z0-9+/=.]+)"\s*;?\s*$', re.M)
RATING_KEYS = {"CR_DEFENSE_SKILL", "CR_DODGE", "CR_PARRY", "CR_BLOCK", "CR_HIT_MELEE", "CR_HIT_RANGED", "CR_HIT_SPELL",
               "CR_CRIT_MELEE", "CR_CRIT_RANGED", "CR_CRIT_SPELL", "CR_HASTE_MELEE", "CR_HASTE_RANGED", "CR_HASTE_SPELL",
               "CR_EXPERTISE", "CR_ARMOR_PENETRATION"}
SAMPLES = {0, 10, 20, 40, 100}
CLASSES = {"WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID"}

class Invalid(ValueError):
    pass

def require(condition, label):
    if not condition:
        raise Invalid(label)

def number(value, label, low=-1e9, high=1e9):
    require(type(value) in (int, float) and low <= value <= high and math.isfinite(value), label)
    return value

def integer(value, label, low=0, high=2147483647):
    require(type(value) in (int, float) and low <= value <= high and math.isfinite(value) and value == int(value), label)
    return int(value)

def string(value, label, limit=128):
    require(isinstance(value, str) and 0 < len(value) <= limit and not any(ord(c) < 32 for c in value), label)
    return value

def array(value, label, limit):
    if value == {}:  # empty Lua tables have ambiguous JSON representation
        value = []
    require(isinstance(value, list) and len(value) <= limit, label)
    return value

def object_(value, label, allowed):
    require(isinstance(value, dict) and set(value) <= allowed, label)
    return value

def unique_json(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, "duplicate JSON field")
        result[key] = value
    return result

def reject_constant(value):
    raise Invalid(f"non-finite JSON value: {value}")

def read_records(path):
    require(path.stat().st_size <= MAX_FILE, "input exceeds file limit")
    text = path.read_text(encoding="utf-8-sig")
    if text.strip().startswith(PREFIX):
        payload = text.strip()
    else:
        matches = ASSIGNMENT.findall(text)
        require(len(matches) == 1, "no unique AutoGearEvidenceDB string; capture and /reload first")
        payload = matches[0]
    encoded = payload.removeprefix(PREFIX)
    require(TOKEN.fullmatch(encoded) is not None, "invalid AGE1 payload")
    records = encoded.split(".")
    require(1 <= len(records) <= MAX_RECORDS, "capture count out of bounds")
    for record in records:
        require(len(record) <= MAX_RECORD, "capture too large")
        try:
            raw = base64.b64decode(record, validate=True)
            parsed = json.loads(raw, object_pairs_hook=unique_json, parse_constant=reject_constant)
        except (ValueError, UnicodeError, RecursionError) as exc:
            raise Invalid(f"invalid capture encoding: {exc}") from exc
        yield hashlib.sha256(raw).hexdigest(), parsed

ITEM_FIELDS = {"id", "itemString", "name", "quality", "itemLevel", "requiredLevel", "classID", "subclassID", "equipLoc",
               "bindType", "setID", "stats", "spellID", "unique", "limitCount", "limitID", "weapon", "origin", "slot", "bag"}

def validate_item(row):
    object_(row, "unexpected item fields", ITEM_FIELDS)
    item_id = integer(row.get("id"), "item id", 1)
    link = string(row.get("itemString"), "item string", 512)
    require(re.fullmatch(r"item:[0-9]+:[0-9:\-]*", link) and int(link.split(":")[1]) == item_id, "item identity mismatch")
    string(row.get("name"), "item name", 256)
    for k, limit in (("quality", 8), ("itemLevel", 10000), ("requiredLevel", 1000), ("subclassID", 100), ("bindType", 100), ("setID", 2147483647)):
        integer(row.get(k), k, 0, limit)
    require(integer(row.get("classID"), "classID") in (2, 4), "not gear")
    require(string(row.get("equipLoc"), "equipLoc", 64).startswith("INVTYPE_"), "equipLoc")
    origin = row.get("origin")
    require(origin in ("equipped", "bag", "linked"), "item origin")
    if origin == "equipped":
        integer(row.get("slot"), "equipment slot", 1, 18)
        require("bag" not in row, "equipped item bag")
    elif origin == "bag":
        integer(row.get("slot"), "bag slot", 1, 100)
        integer(row.get("bag"), "bag", 0, 4)
    else:
        require("slot" not in row and "bag" not in row, "linked item location")
    if "stats" in row:
        if row["stats"] == []:
            row["stats"] = {}
        require(isinstance(row["stats"], dict) and len(row["stats"]) <= 128, "stats map")
        for key, value in row["stats"].items():
            string(key, "stat key", 128)
            number(value, "stat value")
    if "spellID" in row:
        integer(row["spellID"], "spell ID")
    if "unique" in row:
        require(type(row["unique"]) is bool, "uniqueness")
        integer(row.get("limitCount"), "limit count", 0, 10000)
        integer(row.get("limitID"), "limit ID")
    else:
        require("limitCount" not in row and "limitID" not in row, "incomplete uniqueness")
    if "weapon" in row:
        require(row["classID"] == 2, "weapon data on armor")
        w = object_(row["weapon"], "weapon fields", {"min", "max", "speed", "dps", "displayDps"})
        low = number(w.get("min"), "min damage", 0)
        high = number(w.get("max"), "max damage", low)
        speed = number(w.get("speed"), "weapon speed", .5, 6)
        dps = number(w.get("dps"), "DPS", 0)
        shown = number(w.get("displayDps"), "display DPS", 0)
        require(abs(dps - (low+high)/(2*speed)) <= .001 and abs(dps-shown) <= .150001, "inconsistent weapon evidence")

def validate_rating(row):
    object_(row, "rating fields", {"key", "index", "samples", "equippedRating", "equippedBonus"})
    require(row.get("key") in RATING_KEYS, "rating key")
    integer(row.get("index"), "rating index", 1, 100)
    for key in ("equippedRating", "equippedBonus"):
        if key in row:
            number(row[key], key)
    row["samples"] = array(row.get("samples"), "rating samples", 5)
    seen = set()
    for sample in row["samples"]:
        object_(sample, "rating sample fields", {"rating", "bonus"})
        value = integer(sample.get("rating"), "sample input", 0, 100)
        require(value in SAMPLES and value not in seen, "unexpected or duplicate rating sample")
        seen.add(value)
        number(sample.get("bonus"), "sample bonus")

def validate_capture(c, expected_build):
    object_(c, "unexpected capture fields", {"schema", "source", "build", "version", "interface", "capturedAt", "locale", "libraryVersion",
        "mode", "class", "level", "spec", "armorTier", "items", "ratings", "skipped", "attempted"})
    require(integer(c.get("schema"), "schema") == 1 and c.get("source") == "wow-client-observation", "capture schema")
    require(integer(c.get("build"), "capture build", 1) == expected_build, "capture build mismatch")
    require(integer(c.get("interface"), "interface") == 16001, "client interface mismatch")
    require(string(c.get("version"), "client version", 32).startswith("1.60."), "client version")
    string(c.get("libraryVersion"), "library version", 32)
    require(c.get("class") in CLASSES and c.get("mode") in ("capture", "item"), "character context")
    integer(c.get("level"), "level", 1, 60)
    if "capturedAt" in c: integer(c["capturedAt"], "capture time", 1, 4102444800)
    if "locale" in c: string(c["locale"], "locale", 16)
    if "spec" in c: string(c["spec"], "spec", 64)
    if "armorTier" in c: integer(c["armorTier"], "armorTier", 1, 4)
    c["items"] = array(c.get("items"), "items", 120)
    c["ratings"] = array(c.get("ratings"), "ratings", len(RATING_KEYS))
    require(integer(c.get("attempted"), "attempted", 0, 120) >= len(c["items"]), "capture item count")
    if c.get("skipped") == []: c["skipped"] = {}
    require(isinstance(c.get("skipped"), dict) and len(c["skipped"]) <= 32, "skip counters")
    for key, count in c["skipped"].items():
        require(re.fullmatch(r"[a-z_]+", key), "skip reason")
        integer(count, "skip count", 1, 1000)
    for row in c["items"]: validate_item(row)
    for row in c["ratings"]: validate_rating(row)
    require(len({r["key"] for r in c["ratings"]}) == len(c["ratings"]), "duplicate rating category")
    if c["mode"] == "item":
        require(len(c["items"]) == 1 and c["items"][0]["origin"] == "linked", "explicit item capture")
    else:
        require(all(item["origin"] != "linked" for item in c["items"]), "unexpected link origin")
    return c

def rating_curve(row):
    """Report slope only if all five direct probe values agree within tolerance.

    Units are exactly the API's bonus units, not necessarily percentage points.
    This does not establish a cap, target-level interaction, or stat weight.
    """
    samples = {s["rating"]: s["bonus"] for s in row["samples"]}
    if set(samples) != SAMPLES:
        return {"status": "incomplete"}
    base = samples[0]
    slope = (samples[100] - base) / 100
    if slope <= 0 or any(abs(samples[k] - (base + k*slope)) > .005 for k in SAMPLES):
        return {"status": "nonlinear-or-zero"}
    return {"status": "linear-observed", "bonusPerRating": slope, "ratingPerBonusUnit": 1/slope, "zeroRatingBonus": base}

def make_report(captures, expected_build, old_catalog=None):
    observations = [item for _, c in captures for item in c["items"]]
    ids = {str(int(i["id"])) for i in observations}
    baseline_ids = set(old_catalog["items"]) if old_catalog else set()
    by_variant = {}
    for row in observations:
        # Compare exact item strings only; base-item catalog is not a variant authority.
        by_variant.setdefault(row["itemString"], set()).add(json.dumps({k: row[k] for k in ("stats", "weapon", "setID", "spellID") if k in row}, sort_keys=True))
    # Missing vs present evidence also counts as divergence, not a confirmed game change.
    curves = [{"captureSHA256": digest, "class": c["class"], "level": c["level"], "rating": row["key"],
               **rating_curve(row)} for digest, c in captures for row in c["ratings"]]
    report = {"schema": 1, "build": expected_build, "status": "partial-client-observations-only", "automaticActionsReady": False,
              "captures": len(captures), "gearObservations": len(observations), "distinctBaseIDs": len(ids),
              "distinctExactLinks": len(by_variant), "divergentExactLinks": sorted(k for k,v in by_variant.items() if len(v)>1),
              "ratingCurves": curves, "evidence": [{"sha256": h, "capture": c} for h,c in captures]}
    if old_catalog:
        report["baselineComparison"] = {"sourceBuild": old_catalog["meta"].get("sourceBuild"),
            "observedIDsPresent": sorted(ids & baseline_ids,key=int), "observedIDsAbsent": sorted(ids-baseline_ids,key=int),
            "note": "ID coverage only; absence is not proof of a newly introduced item and variants are not compared to base stats."}
    return report

def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True, action="append", help="AutoGear.lua SavedVariables or plain AGE1 text file; repeatable")
    parser.add_argument("--build", type=int, required=True, help="expected installed client build")
    parser.add_argument("--baseline", type=Path, help="optional earlier raw catalog JSON (base-ID coverage only)")
    parser.add_argument("--out", type=Path, required=True, help="new observation report JSON")
    args = parser.parse_args(argv)
    try:
        require(len(args.input) <= 16, "too many inputs")
        captures = {}
        for path in args.input:
            for digest, payload in read_records(path):
                captures[digest] = validate_capture(payload, args.build)
        require(captures, "no captures")
        baseline = None
        if args.baseline:
            require(args.baseline.stat().st_size <= MAX_FILE, "baseline too large")
            baseline = json.loads(args.baseline.read_text(encoding="utf-8"))
            require(isinstance(baseline.get("items"),dict) and isinstance(baseline.get("meta"),dict), "invalid baseline")
        report = make_report(list(captures.items()), args.build, baseline)
        # Exclusive create: never overwrite a SavedVariables, baseline or existing report.
        with args.out.open("x", encoding="utf-8") as out:
            json.dump(report, out, indent=2, ensure_ascii=False, allow_nan=False, sort_keys=True)
            out.write("\n")
        print(f"Validated {report['captures']} captures, {report['gearObservations']} gear observations, {len(report['ratingCurves'])} rating curves; partial only.")
        return 0
    except (OSError, ValueError, TypeError, KeyError, OverflowError) as exc:
        parser.exit(2, f"Evidence rejected: {exc}\n")

if __name__ == "__main__":
    raise SystemExit(main())
