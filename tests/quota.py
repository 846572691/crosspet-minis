#!/usr/bin/env python3
"""Offline fixtures: exercise the exact SQL literals and production C rules."""
import os, re, sqlite3, subprocess, tempfile, unittest
from pathlib import Path

TESTS = Path(__file__).resolve().parent
SOURCES = TESTS.parent / 'Sources'
SOURCE = (SOURCES / 'CPQuota.m').read_text()
SQL = dict(re.findall(r'const char \*(\w+)="(SELECT [^"]+)";', SOURCE))

class Quota(unittest.TestCase):
    def test_rules(self):
        with tempfile.TemporaryDirectory() as d:
            exe = Path(d) / 'quota'
            subprocess.run([os.getenv('CC', 'cc'), '-std=c99', '-Wall', '-Wextra', '-Werror',
                            '-I', SOURCES, TESTS / 'quota.c', '-lm', '-o', exe], check=True)
            subprocess.run([exe], check=True)

    def test_account_and_unknown(self):
        db = sqlite3.connect(':memory:')
        db.execute('CREATE TABLE messages(token_usage,created_at,provider_instance_id,session_id,role)')
        db.executemany('INSERT INTO messages VALUES(?,?,?,?,?)', [
            ('old', 9, 'a', 's', 'assistant'), ('begin', 10, 'a', 's', 'assistant'),
            ('foreign', 11, 'b', 's', 'assistant'), (None, 12, 'a', 's', 'assistant'),
            ('blank', 13, ' ', 's', 'assistant'), ('empty', 14, '', 's', 'assistant'),
            ('null', 15, None, 's', 'assistant'), (None, 16, None, 's', 'user'),
            ('another', 17, 'a', 't', 'assistant'), ('end', 18, 'a', 's', 'assistant')])
        db.execute('PRAGMA query_only=ON')
        def values(mode, *args):
            return {v for v, _ in db.execute(SQL[mode], (10, 18, *args))}
        self.assertEqual(values('account', 'a'), {'begin', None, 'another'})
        self.assertEqual(values('account', 'b'), {'foreign'})
        self.assertFalse(values('account', 'c'))
        self.assertEqual(values('unknown'), {'blank', 'empty', 'null'})
        db.close()

    def test_legacy(self):
        db = sqlite3.connect(':memory:')
        db.execute('CREATE TABLE messages(token_usage,created_at,session_id,role)')
        db.execute("INSERT INTO messages VALUES('x',10,'s','assistant')")
        with self.assertRaises(sqlite3.OperationalError):
            db.execute(SQL['account'], (10,18,'a'))
        self.assertEqual(db.execute(SQL['session'], (10,18,'s')).fetchall(), [('x',10)])
        db.close()

if __name__ == '__main__':
    unittest.main()
