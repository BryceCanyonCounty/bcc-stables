"""Boot validation and manifest coverage; provider/natives remain isolated."""
import re
import unittest

from lupa.lua54 import LuaRuntime
from test_feather_boundary import ROOT

class BootTest(unittest.TestCase):
    def boot(self, database_failure=False, mysql_ready=True):
        lua=LuaRuntime(unpack_returned_tuples=True)
        lua.execute('''
            Stables={}; public={}; handlers={}; installed=false
            RegisterCommand=function() end
            AddEventHandler=function(name,handler) handlers[name]=handler end
            CreateThread=function(fn) boot=fn end
            GetResourceState=function() return 'started' end
            GetCurrentResourceName=function() return 'bcc-stables' end
            json={encode=function() return '{}' end}
            exports=setmetatable({
                ['feather-core']={AwaitReady=function() return {ok=true,value={state='ready'}} end,
                    GetCapabilities=function() return {ok=true,value={contract=1,state='ready'}} end},
                ['feather-assets']={AwaitReady=function() return {ok=true,value={state='ready'}} end,
                    GetCapabilities=function() return {ok=true,value={contract=1,state='ready'}} end}
            },{__call=function(_,name,fn) public[name]=fn end})
            DB={awaitReady=function() return mysqlReady end}
        ''')
        lua.execute((ROOT/'server/core/feather.lua').read_text(encoding='utf-8-sig'))
        lua.execute("Stables.Database={Start=function() if databaseFailure then return {ok=false,code='database_install_failed',message='Fixture refusal'} end; return {ok=true} end}; Stables.HorseController={Install=function() installed=true; return {ok=true,value=true} end}")
        lua.globals().databaseFailure=database_failure
        lua.globals().mysqlReady=mysql_ready
        lua.execute((ROOT/'server/core/boot.lua').read_text(encoding='utf-8-sig'))
        lua.globals().boot()
        return lua

    def test_installer_success_enables_runtime(self):
        lua=self.boot()
        self.assertTrue(lua.globals().installed)
        self.assertEqual(lua.globals().public.GetHealth()['value']['state'],'ready')

    def test_installer_failure_refuses_runtime(self):
        lua=self.boot(database_failure=True)
        self.assertFalse(lua.globals().installed)
        self.assertEqual(lua.globals().public.GetHealth()['value']['code'],'database_install_failed')

    def test_mysql_not_ready_refuses_runtime(self):
        lua=self.boot(mysql_ready=False)
        self.assertFalse(lua.globals().installed)

    def test_manifest_files_exist_and_compile(self):
        manifest=(ROOT/'fxmanifest.lua').read_text(encoding='utf-8-sig')
        self.assertNotIn('vorp',manifest.lower())
        self.assertNotIn('oxmysql',manifest.lower())
        lua=LuaRuntime()
        for section in ('shared_scripts','client_scripts','server_scripts'):
            body=re.search(section+r'\s*\{([^}]+)\}',manifest,re.S).group(1)
            for path in re.findall(r"'([^']+)'",body):
                if path.startswith('@'):
                    continue
                with self.subTest(path=path):
                    matches=list(ROOT.glob(path))
                    self.assertTrue(matches)
                    for file in matches:
                        lua.compile(file.read_text(encoding='utf-8-sig'),name=str(file))

    def test_manifest_initializes_tack_helpers_before_ui(self):
        manifest=(ROOT/'fxmanifest.lua').read_text(encoding='utf-8-sig')
        lua=LuaRuntime()
        lua.execute('Stables={};Citizen={InvokeNative=function() end}')
        for section in ('shared_scripts','client_scripts'):
            body=re.search(section+r'\s*\{([^}]+)\}',manifest,re.S).group(1)
            for path in re.findall(r"'([^']+)'",body):
                if path.startswith('config/tack/') or path in ('shared/tack.lua','client/tack/controller.lua'):
                    lua.execute((ROOT/path).read_text(encoding='utf-8-sig'))
                if path=='client/ui/preview.lua':
                    lua.execute("assert(Tack and #Tack.CatalogBySlot.saddle==175);assert(HorseAppearance and HorseAppearance.applyLoadout)")
                    lua.execute("assert(#Tack.CatalogBySlot.saddlecloth==66 and #Tack.CatalogBySlot.stirrups==54 and #Tack.CatalogBySlot.saddle_horn==67)")


if __name__=='__main__':
    unittest.main()
