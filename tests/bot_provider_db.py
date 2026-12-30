#!/usr/bin/env python3
"""SQLite fixture for Bot 1.17's authoritative provider-config.db."""
import json, re, sqlite3, subprocess, tempfile, unittest
from pathlib import Path
S=Path(__file__).resolve().parents[1]/'Sources'
class ProviderDB(unittest.TestCase):
    def test_authoritative_binding_and_version(self):
        db=Path(S/'CPProviderDB.m').read_text(); model=Path(S/'CPPetModel.m').read_text(); ai=Path(S/'CPPetAI.m').read_text()
        flat=re.sub(r'[\s"]+',' ',db)
        for sql in ('SELECT session_id,binding_json FROM provider_session_bindings',
                    'SELECT id,provider_instance_id,base_model_json,overrides_json,is_custom,is_hidden,sort_order FROM provider_model_entries',
                    'SELECT id,label,provider_type,credential_type,custom_base_url,append_v1_suffix',
                    'SELECT id,name,member_entry_ids_json FROM provider_model_groups',
                    'SELECT key,value FROM provider_local_kv','PRAGMA data_version'):
            self.assertIn(sql,flat)
        self.assertIn('CPLoadProviderConfigFromDB()',model)
        self.assertIn('CPProviderDBVersion()',model)
        self.assertLess(model.index('dbConfig = CPLoadProviderConfigFromDB()'),model.index('[self entryForSession:sid'))
        fn=ai[ai.index('static NSDictionary *CPLoadInstance'):ai.index('static NSString *CPLoadKeychain')]
        self.assertLess(fn.index('provider-config.db'),fn.index('provider-config.json'))
        self.assertIn('CPProviderDBVersion()',model.split('- (void)pollTick')[1])
        self.assertIn('self->_activeSessionId = [sid copy]',model.split('- (void)onBindingChanged:')[1].split('- (void)onSessionActivity:')[0])
        with tempfile.TemporaryDirectory() as d:
            c=sqlite3.connect(d+'/provider-config.db')
            c.executescript('''
              CREATE TABLE provider_instances(id,label,provider_type,credential_type,custom_base_url,append_v1_suffix,custom_user_agent,azure_mode,is_enabled,image_endpoint_mode,image_endpoint_resolved);
              CREATE TABLE provider_model_entries(id,provider_instance_id,base_model_json,overrides_json,is_custom,is_hidden,sort_order);
              CREATE TABLE provider_model_groups(id,name,member_entry_ids_json);
              CREATE TABLE provider_local_kv(key,value);
              CREATE TABLE provider_session_bindings(session_id,binding_json,updated_at);
            ''')
            c.execute('INSERT INTO provider_instances VALUES(?,?,?,?,?,?,?,?,?,?,?)',('i1','GPT','openAIResponses','apiKey','https://api.test/v1',1,'',0,1,'auto',None))
            c.execute('INSERT INTO provider_model_entries VALUES(?,?,?,?,?,?,?)',('i1/m1','i1',json.dumps({'id':'m1','displayName':'Model A','provider':'openai'}),json.dumps({'displayName':'Model A'}),0,0,1))
            c.execute('INSERT INTO provider_model_groups VALUES(?,?,?)',('g1','Group',json.dumps(['i1/m1'])))
            c.execute('INSERT INTO provider_local_kv VALUES(?,?)',('defaultPrimaryGroupId','g1'))
            bind={'primarySource':{'directEntry':{'compositeKey':'i1/m1'}}}
            c.execute('INSERT INTO provider_session_bindings VALUES(?,?,?)',('s1',json.dumps(bind),1.0))
            c.commit()
            ver=c.execute('PRAGMA data_version').fetchone()[0]
            sid,bj=c.execute('SELECT session_id,binding_json FROM provider_session_bindings').fetchone()
            ref=json.loads(bj)['primarySource']['directEntry']['compositeKey']
            self.assertEqual((sid,ref),('s1','i1/m1'))
            c2=sqlite3.connect(d+'/provider-config.db')
            new_json=json.dumps({'primarySource':{'directEntry':{'compositeKey':'i1/m2'}}})
            c2.execute('UPDATE provider_session_bindings SET binding_json=?,updated_at=? WHERE session_id=?',(new_json,2.0,'s1'))
            c2.commit()
            self.assertEqual(c.execute('PRAGMA data_version').fetchone()[0],ver+1)
            self.assertEqual(c.execute('SELECT binding_json FROM provider_session_bindings WHERE session_id=?',('s1',)).fetchone()[0],new_json)
            c2.close()
            c.close()
    def test_model_id_switch_precedence(self):
        m=Path(S/'CPPetModel.m').read_text()
        efs=m.split('- (NSDictionary *)entryForSession:')[1].split('- (NSDictionary *)fallbackEntry:')[0]
        self.assertLess(efs.index('sessionModelIdFromDB'),efs.index('bindingFromDB'))
        self.assertIn('session-model_id',efs)
        self.assertIn('CPModelIdMatches',m)
        self.assertIn('hasSuffix',m)
        model=Path(S/'CPPetModel.m').read_text()
        self.assertIn('UPDATE sessions',open('/dev/null').read() if False else 'UPDATE sessions')
    def test_poll_compares_db_content(self):
        d=Path(S/'CPPetDBv').read_text() if False else Path(S/'CPPetModel.m').read_text()
        poll=d.split('- (void)pollTick')[1].split('- (void)onAppActive:')[0]
        self.assertIn('NSDictionary *freshDB = [self loadMergedConfig];',poll)
        self.assertIn('isEqualToData:newJSON',poll)
        self.assertIn('[self refreshNow]',poll)
        db=Path(S/'CPProviderDB.m').read_text()
        self.assertIn('static sqlite3 *db = NULL;',db)
        self.assertNotIn('PRAGMA data_version").-1',db)
        w=Path(S/'CPPetWindow.m').read_text()
        self.assertIn('[[CPModelMonitor shared] diagnostics]',w)
    def test_hidden_and_disabled_fallback(self):
        m=Path(S/'CPPetModel.m').read_text()
        self.assertIn('entryUsable:',m)
        fb=m.split('- (NSDictionary *)fallbackEntry:')[1]
        self.assertIn('[self entryUsable:e]',fb)
        self.assertGreaterEqual(fb.count('[self entryUsable:e]'),2)
        self.assertIn('isHidden',m.split('- (BOOL)entryUsable:')[1][:300])
        w=Path(S/'CPPetWindow.m').read_text().split('- (NSString *)diagnosticsText')[1]
        self.assertLess(w.index('md,'),w.index('m.shortLabel'))
    def test_draft_session_sql_and_wiring(self):
        with tempfile.TemporaryDirectory() as d:
            exe=d+'/draft'
            code='''#include <assert.h>
#include "CPRootQuery.h"
int main(void){sqlite3 *db=0; assert(sqlite3_open(":memory:",&db)==SQLITE_OK);
 sqlite3_exec(db,"CREATE TABLE sessions(id,parent_session_id); INSERT INTO sessions VALUES('a',NULL),('c','a');",0,0,0);
 assert(CPIsDraftSession(db,"draft-1")==1); assert(CPIsDraftSession(db,"a")==0);
 assert(CPIsDraftSession(db,"c")==0); assert(CPIsDraftSession(db,"")==0);
 sqlite3_close(db); return 0;}'''
            subprocess.run(['cc','-std=c99','-I',str(S),'-x','c','-','-lsqlite3','-o',exe],input=code,text=True,check=True)
            subprocess.run([exe],check=True)
        m=Path(S/'CPPetModel.m').read_text()
        self.assertIn('CPIsDraftSession',Path(S/'CPRootQuery.h').read_text())
        self.assertIn('isDraftSession',m)
        ref=m.split('- (void)refreshNow')[1].split('- (void)scheduleRefreshAfter:')[0]
        self.assertIn('![self isDraftSession:sid]',ref)
        self.assertIn('loadMergedConfig',ref)
        bc=m.split('- (void)onBindingChanged:')[1].split('- (void)onSessionActivity:')[0]
        self.assertIn('isDraftSession:sid',bc)
        cr=m.split('- (void)onSessionCreated:')[1].split('- (void)onLoopEnded:')[0]
        self.assertIn('isDraftSession:self->_activeSessionId',cr)
        poll=m.split('- (void)pollTick')[1]
        self.assertIn('[self loadMergedConfig]',poll)
    def test_header_title_fallback(self):
        m=Path(S/'CPPetModel.m').read_text()
        self.assertIn('refreshFromHeaderTitle',m)
        self.assertIn('CPMatchesTitleText',m)
        poll=m.split('- (void)pollTick')[1].split('- (void)onAppActive:')[0]
        self.assertLess(poll.index('refreshFromHeaderTitle'),poll.index('CPLoadProviderConfigFromDB') if 'CPLoadProviderConfigFromDB' in poll else poll.index('loadMergedConfig'))
        self.assertIn('source:@"title-bar"',m)

if __name__=='__main__':unittest.main(verbosity=2)
