import unittest,re,collections
from pathlib import Path
S=Path(__file__).resolve().parents[1]/'Sources'
def read(n):return (S/n).read_text()
m=read('CPPetMenu.m'); w=read('CPPetWindow.m')
class MenuChecks(unittest.TestCase):
    def test_avoid_symbol_and_switch(self):
        rows=[l for l in m.splitlines() if 'initWithTitle:@"智能避让"' in l]
        self.assertEqual(len(rows),1); r=rows[0]
        for k in ('symbol:@"arrow.up.left.and.arrow.down.right"','action:@"avoid"','color:self.accent','crosspet.avoidDisabled'): self.assertIn(k,r)
        self.assertNotIn('@"arrow.up.left.and.down.right"',m)
        for a in (w,read('CPAvoidance.inc'),read('CPArchive.m')):self.assertIn('@"crosspet.avoidDisabled"',a)
    def test_avoid_fallback(self):
        body=m.split('@implementation CPPetGroupRow')[1].split('@end')[0]
        self.assertRegex(body,r'if\s*\(!icon && \[action isEqualToString:@"avoid"\]\)\s*\{\s*icon = \[UIImage systemImageNamed:@"arrow.up.and.down"\];')
        self.assertIn('initWithImage:icon',body)
    def test_merge_artifacts(self):
        for f in S.iterdir():
            self.assertNotRegex(f.read_text(),r'(?m)^(?:<{7}|>{7}|\|{7}|={7})(?:\s|$)',str(f))
    def test_included_controller_methods(self):
        text=w.split('@implementation CPPetController\n',1)[1].split('@end',1)[0]
        text=re.sub(r'#include "(\w+\.inc)"',lambda p:read(p[1]),text)
        defs=re.findall(r'(?m)^-\s*\([^)]*\)\s*([^;{}]+)\{',text)
        names=[''.join(re.findall(r'(\w+:)',sig)) or sig.strip() for sig in defs]
        self.assertGreater(len(names),80)
        self.assertFalse([k for k,v in collections.Counter(names).items() if v>1])
        print('Expanded CPPetController method signatures:',len(names))
if __name__=='__main__':unittest.main(verbosity=2)
