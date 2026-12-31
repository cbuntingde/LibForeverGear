import sqlite3
from contextlib import closing
import tempfile
import unittest
from pathlib import Path
from inspect_client_source import inspect_install, inspect_sqlite

class SourceTests(unittest.TestCase):
    def test_install(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/'.build.info').write_text('Active!DEC:1|Version!STRING:0|Product!STRING:0\n1|1.60.1.71619|wowf\n1|12.0.1.12345|wow\n')
            cache=root/'_forever_'/'Cache'/'ADB'/'enUS'/'DBCache.bin'; cache.parent.mkdir(parents=True); cache.write_bytes(b'test')
            receipt=inspect_install(root,71619,'enUS')
            self.assertEqual(receipt['hotfixCache']['bytes'],4)
            self.assertFalse(receipt['automaticActionsReady'])
            with self.assertRaises(ValueError): inspect_install(root,70938,'enUS')
            with self.assertRaises(ValueError): inspect_install(root,71619,'../evil')
    def test_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'test.db'
            with closing(sqlite3.connect(path)) as db:
                db.executescript("CREATE TABLE BuildInfo(Version, Product, HotfixPush); INSERT INTO BuildInfo VALUES ('1.60.1.71619','wowf',0); CREATE TABLE Item(id); INSERT INTO Item VALUES (1); CREATE TABLE ItemSparse(id); INSERT INTO ItemSparse VALUES (1);")
                db.commit()
            with self.assertRaises(ValueError): inspect_sqlite(path,'1.60.1.71619')
            with closing(sqlite3.connect(path)) as db:
                db.execute('UPDATE BuildInfo SET HotfixPush=123'); db.commit()
            self.assertIn('ItemEffect',inspect_sqlite(path,'1.60.1.71619')['missingOrEmptyTables'])
            with self.assertRaises(ValueError): inspect_sqlite(path,'1.60.1.70938')

if __name__=='__main__': unittest.main()
