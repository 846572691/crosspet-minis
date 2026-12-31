#!/usr/bin/env python3
"""Native rule/SQLite tests and source-wiring checks. No UIKit runtime required."""
import os, subprocess, tempfile, unittest
from pathlib import Path
S=Path(__file__).resolve().parents[1]/'Sources'
def src(f):return (S/f).read_text()
NATIVE=r'''
#include <assert.h>
#include <stdio.h>
#include "CPEditRules.h"
#include "CPRootQuery.h"
#include "CPUsageLedger.h"
#include "CPCompanionRules.h"
static void run(sqlite3 *db,const char *sql){assert(sqlite3_exec(db,sql,0,0,0)==SQLITE_OK);}
static int latest(sqlite3 *db,const char *id){
    sqlite3_stmt *s=NULL; int ok=0;
    assert(sqlite3_prepare_v2(db,CPLatestRootQuery(CPLineage(db)),-1,&s,NULL)==SQLITE_OK);
    if(sqlite3_step(s)==SQLITE_ROW)ok=!strcmp((const char*)sqlite3_column_text(s,0),id);
    sqlite3_finalize(s);return ok;
}
int main(int argc,char **argv){
    assert(argc==3); const char *which=argv[1];sqlite3 *db=NULL,*other=NULL;
    assert(sqlite3_open(argv[2],&db)==SQLITE_OK);
    if(!strcmp(which,"editor")){
        for(int mask=0;mask<64;++mask){
            bool admitted=CPAllowEdit(mask&1,mask&2,mask&4,mask&8,mask&16,mask&32);
            assert(admitted==(mask==(2+4+16+32)));
        }
    }else if(!strcmp(which,"retry")){
        unsigned long gen=6; int calls=0;
        if(CPValidReview(1,0,6,gen,1)) ++calls;
        ++gen; if(CPValidReview(0,0,6,gen,1))++calls;
        ++gen; if(CPValidReview(1,0,6,gen,1))++calls;
        assert(calls==1 && !CPValidReview(1,1,8,gen,1) && !CPValidReview(1,0,8,gen,0));
        assert(CPValidReview(1,0,8,gen,1));
    }else if(!strcmp(which,"roots")){
        run(db,"CREATE TABLE sessions(id,updated_at,parent_session_id);INSERT INTO sessions VALUES('a',1,NULL),('b',2,''),('child',3,'a');");
        assert(CPIsRoot(db,"child")==0 && CPIsRoot(db,"a")==1 && latest(db,"b"));
        run(db,"DELETE FROM sessions WHERE id='b'");assert(latest(db,"a"));
        run(db,"DELETE FROM sessions WHERE id='a'");assert(!latest(db,"child"));
    }else if(!strcmp(which,"legacy")){
        assert(CPLineage(db)==-1 && CPIsRoot(db,"bad")==-1 && !CPLatestRootQuery(-1));
        run(db,"CREATE TABLE sessions(id,updated_at);INSERT INTO sessions VALUES('a',1);");
        assert(CPLineage(db)==0 && CPIsRoot(db,"a")==1 && CPIsRoot(db,"gone")==0 && latest(db,"a"));
    }else if(!strcmp(which,"poll")){
        run(db,"CREATE TABLE sessions(id,updated_at,parent_session_id);INSERT INTO sessions VALUES('a',1,NULL);CREATE TABLE messages(tokens);INSERT INTO messages VALUES(80);");
        assert(sqlite3_open(argv[2],&other)==SQLITE_OK);int v=CPDataVersion(db);assert(v>=0);
        run(other,"BEGIN;UPDATE messages SET tokens=110;");assert(CPDataVersion(db)==v);
        run(other,"COMMIT");assert(CPDataVersion(db)!=v && latest(db,"a"));
        v=CPDataVersion(db);assert(CPDataVersion(db)==v);sqlite3_close(other);
    }else if(!strcmp(which,"late")){
        run(db,"CREATE TABLE messages(session_id,id,role,sort_order,created_at,token_usage);INSERT INTO messages VALUES('a','earlier','assistant',10,7,110),('a','tail','assistant',11,7,123),('b','other','assistant',10,7,111),('a','old','assistant',9,2,100),('a','skip','user',8,7,999);");
        CPReceipt r={0};CPDelta d=CPApplyReceipt(&r,80,1,0);assert(d.credit && d.tokens==80);
        for(int pass=0;pass<2;pass++){
            sqlite3_stmt *s=NULL;assert(CPPrepareEarlier(db,"a",8,35-24,5,&s)==SQLITE_OK);
            assert(sqlite3_step(s)==SQLITE_ROW && !strcmp((const char*)sqlite3_column_text(s,0),"earlier"));
            d=CPApplyReceipt(&r,sqlite3_column_int64(s,1),0,0);assert(d.tokens==(pass?0:30) && !d.credit && !d.failure);
            assert(sqlite3_step(s)==SQLITE_DONE);sqlite3_finalize(s);
        }
        assert(!CPApplyReceipt(&r,90,1,0).tokens && r.paid==110);
        CPReceipt failed={0};assert(CPApplyReceipt(&failed,0,1,1).failure);assert(!CPApplyReceipt(&failed,50,1,0).credit);
    }else if(!strcmp(which,"focus")){
        assert(!CPFocusDue(-1,1,1,1)); assert(CPFocusDue(-1,1,1,0));
        assert(!CPFocusDue(1,1,1,0) && !CPFocusDue(0,0,1,0));assert(CPFocusXP(1)==1);
    }else return 2;
    assert(sqlite3_close(db)==SQLITE_OK);return 0;
}'''
class Native(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory();cls.addClassCleanup(cls.tmp.cleanup)
        cls.exe=Path(cls.tmp.name)/'fixture'
        subprocess.run([os.environ.get('CC','cc'),'-std=c99','-Wall','-Wextra','-Werror','-I',str(S),'-x','c','-','-lsqlite3','-lm','-o',str(cls.exe)],input=NATIVE.encode(),check=True)
    def check(self,which): subprocess.run([str(self.exe),which,str(self.exe)+which+'.db'],check=True)
    def test_editor_matrix(self):self.check('editor')
    def test_cancel_reenable(self):self.check('retry')
    def test_child_and_deleted(self):self.check('roots')
    def test_legacy_and_missing(self):self.check('legacy')
    def test_commit_without_updated_at(self):self.check('poll')
    def test_late_usage_only_once(self):self.check('late')
    def test_focus_dismissal(self):self.check('focus')

class Wiring(unittest.TestCase):
    def test_editor(self):
        p=src('CPPrompt.inc');w=src('CPPetWindow.m')
        for event in ('UITextViewTextDidEndEditingNotification','UITextFieldTextDidEndEditingNotification','UIApplicationWillResignActiveNotification'):self.assertIn(event,w)
        for marker in ('_editSession','_undoEpoch==_editEpoch','epoch!=s->_editEpoch','NSTextStorageDidProcessEditingNotification','isSecureTextEntry','markedTextRange'):
            self.assertIn(marker,p)
    def test_write_ack(self):
        p=src('CPPrompt.inc').split('- (BOOL)handleDoubleTapPromptOptimizer')[1]
        self.assertLess(p.index('if (![self cp_writeText:orig'),p.index('已还原'))
        self.assertLess(p.index('if (!wrote)'),p.index('已优化 ✨'))
    def test_review_only(self):
        a=src('CPPetAI.m');self.assertEqual(a.count('review:review completion:completion'),3)
        self.assertIn('review:nil',a);self.assertIn('[self.task cancel]',a);self.assertIn('CPAutoTipChanged',src('CPPetMenu.m'))
    def test_model_before_phase(self):
        m=src('CPPetModel.m').split('- (void)applyLedgerEvents:')[1]
        self.assertLess(m.index('[self refreshNow]'),m.index('postNotificationName:CPWorkPhaseNotification'))
        self.assertNotIn('dispatch_async',m.split('if (changedModel) {')[1].split('- (void)scheduleRefreshAfter:')[0])
    def test_start_settles_first(self):
        c=src('CPCompanion.inc').split('- (void)startFocus:')[1].split('- (void)checkFocus')[0]
        self.assertLess(c.index('[self checkFocus]'),c.index('if (_focusEnd)'))
if __name__=='__main__':unittest.main(verbosity=2)
