import base64
import copy
import json
import tempfile
import unittest
from pathlib import Path
from validate_evidence import Invalid, make_report, rating_curve, read_records, validate_capture


def sample():
    return {"schema": 1, "source": "wow-client-observation", "build": 71619, "version": "1.60.1", "interface": 16001,
            "libraryVersion": "0.2.1", "class":"HUNTER", "level":40, "mode":"capture", "attempted":1, "skipped":{},
            "items":[{"id":100,"itemString":"item:100:0:0:0:0:0:1","name":"Test Item","quality":2,"itemLevel":40,
                      "requiredLevel":30,"classID":2,"subclassID":2,"equipLoc":"INVTYPE_RANGED","bindType":2,"setID":0,
                      "stats":{"ITEM_MOD_AGILITY_SHORT":9},"origin":"equipped","slot":18,"spellID":0,
                      "weapon":{"min":10,"max":30,"speed":2,"dps":10,"displayDps":10}}],
            "ratings":[{"key":"CR_HIT_MELEE","index":6,"samples":[{"rating":n,"bonus":n/10} for n in (0,10,20,40,100)]}]}


def encode(c):
    return "AGE1:"+base64.b64encode(json.dumps(c).encode()).decode()


class EvidenceTests(unittest.TestCase):
    def test_capture(self):
        c=validate_capture(sample(),71619)
        report=make_report([("hash",c)],71619,{"items":{"100":{}},"meta":{"sourceBuild":70938}})
        self.assertFalse(report["automaticActionsReady"])
        self.assertEqual(report["baselineComparison"]["observedIDsPresent"],["100"])
        self.assertEqual(report["ratingCurves"][0]["ratingPerBonusUnit"],10)

    def test_stale_and_identity(self):
        with self.assertRaises(Invalid): validate_capture(sample(),70938)
        c=sample(); c["items"][0]["id"]=101
        with self.assertRaises(Invalid): validate_capture(c,71619)

    def test_reject_extra_and_bad_values(self):
        for key,value in (("character","not allowed"),("attempted",True),("level",61)):
            c=sample(); c[key]=value
            with self.assertRaises(Invalid): validate_capture(c,71619)
        c=sample(); c["items"][0]["stats"]["unknown"]=float("inf")
        with self.assertRaises(Invalid): validate_capture(c,71619)
        c=sample(); c["items"][0]["weapon"]["dps"]=11
        with self.assertRaises(Invalid): validate_capture(c,71619)

    def test_nonlinear_and_unknown(self):
        r=sample()["ratings"][0]; r["samples"][2]["bonus"]=5
        self.assertEqual(rating_curve(r)["status"],"nonlinear-or-zero")
        r["samples"].pop(); self.assertEqual(rating_curve(r)["status"],"incomplete")

    def test_savedvariables_never_executed(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/"AutoGear.lua"
            p.write_text('AutoGearDB = { ["character"] = "ignored" }\nAutoGearEvidenceDB = "'+encode(sample())+'"\nerror("must never run")\n')
            result=list(read_records(p))
            self.assertEqual(len(result),1)
            self.assertEqual(result[0][1]["build"],71619)
            p.write_text('AutoGearEvidenceDB = "'+encode(sample())+'"\nAutoGearEvidenceDB = "'+encode(sample())+'"\n')
            with self.assertRaises(Invalid): list(read_records(p))

    def test_same_id_variant_and_divergence(self):
        a=sample(); b=copy.deepcopy(a); b["items"][0]["itemString"]="item:100:0:0:0:0:0:2"
        c=copy.deepcopy(a); c["items"][0]["stats"]["ITEM_MOD_AGILITY_SHORT"]=8
        report=make_report([("1",a),("2",b),("3",c)],71619)
        self.assertEqual(report["distinctBaseIDs"],1)
        self.assertEqual(report["distinctExactLinks"],2)
        self.assertEqual(report["divergentExactLinks"],[a["items"][0]["itemString"]])

if __name__ == "__main__": unittest.main()
