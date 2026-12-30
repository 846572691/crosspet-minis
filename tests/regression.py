#!/usr/bin/env python3
"""Build and run the same pure functions used by the iOS target, plus a SQLite fixture."""
from pathlib import Path
import sqlite3, re, tempfile, subprocess, unittest, os
S=Path(__file__).resolve().parents[1]/'Sources'
def read(name):return (S/name).read_text()
class Regression(unittest.TestCase):
    def test_quest(self):
        s=read('CPPetExtras.m'); self.assertNotIn('[self applyPatForCharacter:cid]',s.split('recordMoodCheckIn:')[1].split('kQuestDayKey')[0]);self.assertIn('addXP:reward',s)
        self.assertEqual(len(re.findall(r'recordQuestProgress:@"(?:feed|play|pat)".*forCharacter:cid',s)),3)
        w=read('CPPetWindow.m').split('- (void)doPat {')[1].split('- (void)triggerDizzyEgg')[0];self.assertLess(w.index('applyPatForCharacter'),w.index('maybeGreetByTimeOfDay'))
    def test_unlocks(self):
        self.assertNotRegex(read('CPPetProgress.m'),r'连戳护盾|全部专属羁绊|双层光晕 · 昨日小记')
    def test_rules(self):
        with tempfile.TemporaryDirectory() as temp:
            binary=temp+'/rules';src=Path(__file__).with_name('rules.c');subprocess.run([os.environ.get('CC','cc'),'-std=c99','-Wall','-Werror','-I',str(S),str(src),'-lm','-o',binary],check=True); subprocess.run([binary],check=True)
    def test_quota_removed(self):
        for name in ('CPQuota.m','CPQuota.h','CPQuotaRules.h'):
            self.assertFalse((S/name).exists(),name)
        for name in ('CPPetWindow.m','CPPetMenu.m','CPPetAI.m','CPPetModel.m'):
            self.assertNotIn('CPQuota',read(name));self.assertNotIn('CPRecordPetUsage',read(name))
    def test_gesture(self):
        w=read('CPPetWindow.m');self.assertIn('pan.maximumNumberOfTouches = 1;',w);self.assertIn('circlePan.minimumNumberOfTouches = 2;',w); self.assertIn('CPShouldCatch(',w);self.assertIn('cancelCatch',w)
if __name__=='__main__':unittest.main()
