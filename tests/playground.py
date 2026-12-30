#!/usr/bin/env python3
"""Offline: exercise the target's C helpers and check Objective-C integration contracts."""
import os, re, subprocess, tempfile, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[1] / 'Sources'
a = (S / 'CPArchive.m').read_text()
e = (S / 'CPPetExtras.m').read_text()
p = (S / 'CPPetProgress.m').read_text()


def function(source, name):
    return re.search(r'^static \w+ ' + name + r'\(.*?^}', source, re.M | re.S)[0]


class Playground(unittest.TestCase):
    def test_native_rules(self):
        c = '''#include <math.h>
#include <string.h>
#include <assert.h>
#include <stdbool.h>
typedef long NSInteger;
typedef unsigned long NSUInteger;
typedef bool BOOL;
#define NO false
''' + function(e, 'CPStat') + function(e, 'CPElapsedHours') + function(a, 'CPFieldCount') + r'''
#define F(s) CPFieldCount((const unsigned char *)(s), sizeof(s)-1)
int main(void) {
    double h=82, m=88, en=90;
    for (int i=1; i<=360; ++i) {
        double dt = CPElapsedHours(i*10, i*10+10);
        h=CPStat(h,82,-4*dt); m=CPStat(m,88,-2*dt); en=CPStat(en,90,3*dt);
    }
    assert(fabs(h-78)<1e-9 && fabs(m-86)<1e-9 && fabs(en-93)<1e-9);
    assert(CPElapsedHours(0,500)==0 && CPElapsedHours(100,1)==0);
    assert(CPStat(99,82,15)==100 && CPStat(2,90,-10)==0);
    assert(CPStat(CPStat(20,82,-1000),82,24)==24);
    assert(CPStat(NAN,88,-2)==86 && CPStat(INFINITY,90,0)==90);
    assert(F("{\"values\":{\"q\":{\"k\":1},\"a\":[\"x:y\\\"}\"]}}") == 4);
    assert(F("{\"k\":1,\"k\":1}")==2 && F("{\"k\":1}")==1);
    assert(F("[[[[]]]]")==-1 && F("{\"k\":")==-1 && F("{}\0x")==-1);
    assert(F("{\"bad\\")==-1 && F("\"abc")==-1 && F("}{")==-1);
    unsigned char many[513]; memset(many,':',sizeof many);
    assert(CPFieldCount(many,512)==512 && CPFieldCount(many,513)==-1);
    return 0;
}'''
        with tempfile.TemporaryDirectory() as d:
            exe = Path(d) / 'rules'
            subprocess.run([os.environ.get('CC','cc'), '-std=c99','-Wall','-Werror','-x','c','-','-lm','-o',exe], input=c.encode(),check=True)
            subprocess.run([exe],check=True)

    def test_whitelist(self):
        for forbidden in ('dictionaryRepresentation','setPersistentDomain','crosspet.mem.', 'crosspet.ai.', 'crosspet.nickname',
                          'crosspet.mood.', 'crosspet.focus.', 'crosspet.diary.', 'crosspet.petDays.', 'crosspet.monthPet.',
                          'crosspet.tokenFeed.', 'tokensToday', 'totalTokens', 'tokenCarry', 'sessionId', 'NSURLSession',
                          'crosspet.monthBudget.', 'CPBudgetMap', 'budgets', 'CC_SHA256'):
            self.assertNotIn(forbidden,a)
        for needed in ('!rules[key]', 'CPValidGroups(values)', 'CPValidValue(values[key]', 'CPBool(v)', 'CPQuestData',
                       'CPCharacterCatalog.allCharacterIds','crosspet.avoidDisabled',
                       'CPFileMax', 'S_ISREG', 'O_NOFOLLOW', 'fields == CPFieldCount'):
            self.assertIn(needed,a)

    def test_confirmation_undo(self):
        flow = a.split('- (void)confirmDocument:')[1].split('- (void)openPicker')[0]
        self.assertLess(flow.index('CPImportPlan'), flow.index('确认恢复'))
        self.assertLess(flow.index('确认恢复'),flow.index('CPSnapshot(plan)'))
        self.assertLess(flow.index('CPSnapshot(plan)'),flow.index('CPApply(plan)'))
        self.assertEqual(flow.count('CPApply(old)'),2)
        self.assertNotIn('addXP:',a)
        for s in ('UTTypeJSON','documentPickerWasCancelled:', 'presentationControllerDidDismiss:', '[prev makeKeyWindow]',
                  'CPActiveArchive = nil','stopAccessingSecurityScopedResource','removeItemAtURL:_temporary'):
            self.assertIn(s,a)

    def test_care(self):
        shop = e.split('- (NSString *)redeemItem:')[1].split('#pragma')[0]
        for s in ('@5, @10, @15, @30', 'balance.integerValue < cost', 'recordDiaryEvent:', 'NSIntegerMax - xp', '>= 100'):
            self.assertIn(s,shop)
        self.assertNotIn('recordQuestProgress:',shop)
        self.assertEqual(shop.count('addXP:'),1)
        self.assertIn('CPDayKey(now, -1)',e)
        self.assertIn('oldToday ?: @[]',e)
        self.assertIn('NSCalendarUnitDay value:offset',e)
        self.assertIn('MIN(7, days)',e)
        self.assertIn('hist.reverseObjectEnumerator',e)
        self.assertIn('setDouble:value',e)
        self.assertNotIn('hours >= 0.25',e)

    def test_notifications(self):
        self.assertEqual(p.count('postNotificationName:@"CPInteractionXP"'),1)
        xp = p.split('*)addXP:')[1].split('*)addSessionXPForCharacter:')[0]
        for reason in ('meal','focus','box','quest'):
            self.assertIn('reason isEqual:@"'+reason+'"',xp)
        self.assertIn('isEqual:@"quest"] ? amount : 0',xp)
        self.assertEqual(xp.count('checkAchievementsForCharacter:'),1)
        self.assertIn('if (fresh.count) [self notifyInteraction:cid levels:@[] reward:0 achievements:fresh]',p)

if __name__ == '__main__':
    unittest.main()
