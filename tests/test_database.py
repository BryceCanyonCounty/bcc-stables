"""Actual clean-install startup module; MariaDB execution remains a live gate."""
import unittest
import re
import sqlite3
import uuid
from lupa.lua54 import LuaRuntime
from test_feather_boundary import ROOT

class DatabaseTest(unittest.TestCase):
    def setUp(self):
        self.lua=LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute('''Stables={Feather={Ok=function(v) return {ok=true,value=v} end,
            Error=function(c,m) return {ok=false,code=c,message=m} end,
            Call=function(r,m,p)
                if providerFailure or (m=='EnsureItemDefinitions' and seedFailure) then return {ok=false,code='provider_failed'} end
                if m=='EnsureItemDefinitions' then seeds=p.items end
                return {ok=true}
            end}}
            tables={}; writes=0; failAt=nil
            DB={exec=function(sql)
                writes=writes+1
                if writes==failAt then error('interrupted DDL') end
                local name=sql:match('CREATE TABLE IF NOT EXISTS `?([a-z_]+)')
                assert(name and name:sub(1,3)=='fs_',sql)
                assert(not sql:find('DROP',1,true) and not sql:find('ALTER',1,true))
                tables[name]=tables[name] or {playerRecord='unchanged'}
            end}
        ''')
        self.lua.execute((ROOT/'server/database.lua').read_text())

    def start(self): return self.lua.globals().Stables.Database.Start()

    def test_clean_install_and_repeat_preserve_data(self):
        result=self.start()
        self.assertTrue(result['ok'])
        self.assertEqual(result['value']['tables'],15)
        self.assertEqual(result['value']['itemDefinitions'],20)
        self.assertTrue(self.start()['ok'])
        self.assertEqual(self.lua.globals().tables.fs_horses.playerRecord,'unchanged')
        self.assertEqual(len(list(self.lua.globals().tables.keys())),15)
        self.assertIsNone(self.lua.globals().tables.fs_schema_migrations)

    def test_interrupted_ddl_can_be_retried(self):
        self.lua.globals().failAt=4
        self.assertFalse(self.start()['ok'])
        self.lua.globals().failAt=None
        self.assertTrue(self.start()['ok'])

    def test_provider_not_ready_performs_no_ddl(self):
        self.lua.globals().providerFailure=True
        self.assertFalse(self.start()['ok'])
        self.assertEqual(self.lua.globals().writes,0)

    def test_item_install_failure_refuses_startup_and_can_retry(self):
        self.lua.globals().seedFailure=True
        self.assertFalse(self.start()['ok'])
        self.lua.globals().seedFailure=False
        self.assertTrue(self.start()['ok'])

    def test_schema_has_final_columns_and_index_without_upgrade_sql(self):
        sql=(ROOT/'server/database.lua').read_text()
        for field in ('training_json','last_drink_at','fs_call_horse_state'):
            self.assertIn(field,sql)
        self.assertNotIn('fs_schema_migrations',sql)
        self.assertNotIn('ALTER TABLE',sql)
        self.assertNotIn('bcc_player_horses',sql)

    def schema_database(self):
        """Apply actual table/index definitions after translating only MariaDB syntax."""
        db=sqlite3.connect(':memory:')
        source=(ROOT/'server/database.lua').read_text()
        for sql in re.findall(r'\[=\[(CREATE TABLE.*?)\]=\]',source,re.S):
            name=re.search(r'CREATE TABLE IF NOT EXISTS `?([a-z_]+)',sql).group(1)
            indexes=[]
            def index(match):
                indexes.append((bool(match[1]),match[2],match[3]))
                return ''
            sql=re.sub(r'(UNIQUE\s+)?KEY\s+`?([a-z_]+)`?\s*\(([^)]+)\)\s*,?',index,sql)
            sql=re.sub(r'\)\s+ENGINE=.*$',')',sql,flags=re.S)
            sql=re.sub(r'CHARACTER SET \w+|COLLATE \w+|\bUNSIGNED\b|ON UPDATE CURRENT_TIMESTAMP','',sql)
            sql=re.sub(r"ENUM\([^)]*\)",'TEXT',sql)
            sql=re.sub(r',\s*\)',')',sql)
            db.execute(sql)
            for unique,key,columns in indexes:
                db.execute('CREATE '+('UNIQUE ' if unique else '')+'INDEX '+key+' ON '+name+' ('+columns+')')
        return db

    def test_all_final_tables_and_indexes_compile_without_missing_columns(self):
        db=self.schema_database()
        self.assertEqual(db.execute("SELECT COUNT(*) FROM sqlite_master WHERE type='table'").fetchone()[0],15)
        self.assertEqual(db.execute('PRAGMA foreign_key_check').fetchall(),[])
        db.close()

    def test_care_operation_itself_enforces_one_pending_job_and_one_effect(self):
        db=self.schema_database()
        insert="INSERT INTO fs_care_operations(operation_id,horse_id,character_id,fingerprint,record_json,state,revision) VALUES (?, 'horse','character','key','{}','prepared',0)"
        db.execute(insert,('first',))
        with self.assertRaises(sqlite3.IntegrityError): db.execute(insert,('second',))
        db.execute("UPDATE fs_care_operations SET state='applied',condition_revision=1 WHERE operation_id='first'")
        db.execute(insert,('second',))
        with self.assertRaises(sqlite3.IntegrityError):
            db.execute("UPDATE fs_care_operations SET state='applied',condition_revision=1 WHERE operation_id='second'")
        db.close()

    def test_purchase_and_call_lifecycle_on_the_consolidated_schema(self):
        from test_checkout import CheckoutTest
        from test_call_repository import GEN,EPOCH
        fixture=CheckoutTest();fixture.setUp()
        fixture.db.close()
        fixture.db=self.schema_database()
        fixture.db.row_factory=sqlite3.Row
        fixture.db.create_function('UUID',0,lambda:str(uuid.uuid4()))
        fixture.db.execute('PRAGMA foreign_keys=ON')
        try:
            quote=fixture.quote()['value']
            self.assertTrue(fixture.confirm(quote)['ok'])
            self.assertTrue(fixture.confirm(quote)['ok'])
            self.assertEqual(fixture.lua.globals().charges,1)
            lua=fixture.lua
            def batch(statements):
                results=[]
                for i in range(1,len(statements)+1):
                    statement=statements[i];params=statement['params']
                    args=[params[j] for j in range(1,params['n']+1)]
                    sql=statement['sql']
                    results.append(fixture.query(sql,*args) if sql.startswith('SELECT')
                                   else fixture.table({'affectedRows':fixture.execute(sql,*args)}))
                return lua.table_from(results)
            lua.globals().DB.batch=batch
            lua.execute('DB.stmt=function(sql,...) return {sql=sql,params=table.pack(...)} end')
            lua.execute((ROOT/'server/horse/call_repository.lua').read_text())
            repo=lua.globals().Stables.CallRepository
            session=lua.globals().session
            horse=lua.globals().Stables.OwnedRepository.ReadSelected(session)['value']
            self.assertTrue(repo.Reserve(session,horse,GEN,EPOCH)['ok'])
            observation=fixture.table(dict(generationId=GEN,observerId=GEN,netId=55,initialOwner=3,
                                           bucket=0,modelKey=horse['modelKey'],disappeared=True))
            self.assertTrue(repo.Bind(session,GEN,observation)['ok'])
            self.assertTrue(repo.BeginCleanup(session['characterId'],GEN)['ok'])
            self.assertTrue(repo.FinishCleanup(session['characterId'],GEN,observation)['ok'])
            self.assertTrue(repo.FinishCleanup(session['characterId'],GEN,observation)['ok'])
            self.assertEqual(fixture.db.execute('SELECT availability FROM fs_horses').fetchone()[0],'stored')
        finally:
            fixture.tearDown()

    def test_inventory_error_envelope_is_preserved_at_feather_boundary(self):
        self.lua.execute("Stables={};GetResourceState=function() return 'started' end;exports={inventory={Ensure=function() return {ok=false,error={code='denied',message='Catalog refused'}} end}}")
        self.lua.execute((ROOT/'server/core/feather.lua').read_text())
        result=self.lua.globals().Stables.Feather.Call('inventory','Ensure')
        self.assertEqual(result['code'],'denied')
        self.assertEqual(result['error']['message'],'Catalog refused')
