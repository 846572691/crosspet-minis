#!/usr/bin/env python3
"""Isolation and host-compatibility checks for the Minis Bot tweak."""
import unittest
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def src(name):return (R/'Sources'/name).read_text()
class Bot(unittest.TestCase):
    def test_filter(self):
        p=(R/'CrossPetMinisBot.plist').read_text()
        self.assertIn('"app.openminis.bot"',p)
        self.assertNotIn('com.openminis.app',p)
        self.assertFalse((R/'CrossPetMinis.plist').exists())
    def test_bootstrap(self):
        b=src('CPPetBootstrap.m')
        self.assertIn('[bid isEqualToString:@"app.openminis.bot"]',b)
        self.assertNotIn('com.openminis.app',b)
        self.assertNotIn('[bid hasPrefix:@"com.openminis."]',b)
        self.assertIn('CROSSPET_BOT_FORCE',b);self.assertIn('crosspetbot.debugForce',b)
    def test_package_names(self):
        self.assertIn('TWEAK_NAME = CrossPetMinisBot',(R/'Makefile').read_text())
        self.assertIn('PACKAGE_VERSION = 1.0.6',(R/'Makefile').read_text())
        c=(R/'control').read_text()
        self.assertIn('Package: com.crosspet.minisbot',c)
        self.assertIn('Version: 1.0.6',c)
        self.assertIn('firmware (>= 18.0)',c)
        self.assertIn('kPetVersion = @"1.0.6-bot"',src('CPPetWindow.m'))
        self.assertIn('@executable_path/Frameworks/CrossPetMinisBot.dylib',(R/'tools/inject_ipa.py').read_text())
    def test_shared_host_contract(self):
        model=src('CPPetModel.m');ai=src('CPPetAI.m')
        for key in ('MinisChat','provider-config.json','minis.db','sessionBindings','sessionDidUpdate','CPWorkPhaseNotification'):
            self.assertIn(key,model)
        for key in ('com.openminis.app.provider.','manual-oauth-token','api-key','provider-config.json','provider-config.db'):
            self.assertIn(key,ai)
    def test_no_mainline_conflict(self):
        for f in ('Makefile','control','CrossPetMinisBot.plist','README.md','Sources/CPPetBootstrap.m','tools/inject_ipa.py'):
            self.assertNotIn('com.crosspet.minis ', (R/f).read_text())
if __name__=='__main__':unittest.main(verbosity=2)
