import os, subprocess, tempfile, re, unittest
from pathlib import Path
S=Path(__file__).resolve().parents[1]/'Sources'
def src(n):return (S/n).read_text()
w=src('CPPetWindow.m'); m=src('CPPetMenu.m'); p=src('CPPrompt.inc'); c=src('CPCompanion.inc')
class Companion(unittest.TestCase):
    def test_rules(self):
        with tempfile.TemporaryDirectory() as d:
            exe=Path(d)/'companion'
            subprocess.run([os.environ.get('CC','cc'),'-std=c99','-I',S,'-Wall','-Wextra','-Werror','-x','c','-','-lm','-o',exe],check=True,input=b'''
#include <assert.h>
#include "CPCompanionRules.h"
int main(void) {
 assert(!CPFocusXP(0) && !CPFocusXP(181) && CPFocusXP(1)==1);
 assert(CPFocusXP(25)==5 && CPFocusXP(45)==9 && CPFocusXP(180)==30);
 assert(CPFocusDue(-0.2,1,1,0) && CPFocusDue(0,1,1,0));
 assert(!CPFocusDue(1,1,1,0) && !CPFocusDue(-1,0,1,0) && !CPFocusDue(-1,1,0,0) && !CPFocusDue(-1,1,1,1));
 assert(CPAvoidY(405,172,42)==223 && CPAvoidY(60,236,42)==42);
 assert(CPReadingX(0,100,390)==-65 && CPReadingX(270,100,390)==355);
 return 0;
}''');subprocess.run([exe],check=True)
    def test_routes(self):
        for a in ('focus','focus_stop','redeem','mode_dance','mode_follow','mode_sleep','fireworks','export_save','import_save','avoid','game_dice','game_coin'):
            self.assertIn('@"'+a+'"',m);self.assertIn('@"'+a+'"',w)
        for item in ('biscuit','tea','energy','box'):
            self.assertIn('@"'+item+'"',m);self.assertIn('@"'+item+'"',src('CPPetExtras.m'))
        for game in ('rps','dice','coin'):
            self.assertIn('applyPlayForCharacter',w.split('@"game_'+game+'"')[1].split('else if ([action')[0])
        for a in ('__shop','__focus','__sub_ach','__sub_mood'):
            self.assertGreaterEqual(m.count('@"'+a+'"'),2)
    def test_prompt(self):
        for notification in ['UITextFieldTextDidChangeNotification','UITextViewTextDidChangeNotification']:
            self.assertIn(notification,w)
        self.assertIn('BOOL autoTipOn = YES;',p);self.assertIn('scheduledTimerWithTimeInterval:2.2',p)
        self.assertIn('[self clearPromptContext]',w.split('- (void)onModelChanged:')[1].split('- (NSString *)lineForPose:')[0]);self.assertIn('_undoInput==input',p)
        self.assertIn('s->_activeInput!=input',p);self.assertIn('ogen != s->_promptOptGen',p)
    def test_no_drift(self):
        a=src('CPAvoidance.inc');self.assertNotIn('[self savePosition]',a)
        self.assertIn('if (_avoiding) return;',w.split('- (void)savePosition')[1][:120]);self.assertIn('_manualPlacement=_keyboardVisible',src('CPGestures.inc'))
    def test_focus_once(self):
        x=c.split('- (void)checkFocus')[1].split('- (void)focusDialog')[0];self.assertLess(x.index('removeObjectForKey:'),x.index('addXP:'))
        self.assertIn('@"cid":cid',c);self.assertIn('if (_focusEnd) return CPPetStateIdle;',w)
    def test_reward_routing(self):
        r=src('CPRewards.inc');self.assertNotIn('consumeTokensForSession',w+r);self.assertIn('@"CPSettledTurn"',w);self.assertIn('charIdForInfo:info',r)
        self.assertIn('if (credit)',r);self.assertIn('&& !failed',r);self.assertIn('CPQuotaStart();',w)
    def test_ledger_route(self):
        model=src('CPPetModel.m'); ledger=src('CPUsageLedger.m')
        for token in ('CPUsageLedger.h','observeSession:','isRootSession:','CPWorkPhaseNotification','CPUserPromptNotification','CPSettledTurnNotification'):
            self.assertIn(token,model)
        self.assertIn('!failed && !r->credited',src('CPUsageLedger.h'))
        self.assertIn('settle:YES',model);self.assertIn('dispatch_queue_create',model)
        self.assertNotIn('postNotificationName:CPModelBusyNotification',model)
        self.assertIn('onUserPrompt:',w);self.assertIn('CPUserPrompt',w)
        self.assertIn('_busyUntil=error?0:CFAbsoluteTimeGetCurrent()+600',c)
        self.assertIn('asking',ledger);self.assertIn('user_ask',ledger)
        self.assertIn('CPUsageLedger.h',model)
if __name__=='__main__':unittest.main()
