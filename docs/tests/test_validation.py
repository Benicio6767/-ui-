import importlib.util
import pathlib
import re
import sys
import unittest
root=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("api_validation", root/"api-validation.py")
lint=importlib.util.module_from_spec(spec);sys.modules[spec.name]=lint;spec.loader.exec_module(lint)

class ApiTests(unittest.TestCase):
    def check(self,source):
        return lint.lint(source)
    def test_valid(self):
        source='''
        local ui = NExisUI.new({title="Demo", intro=false})
        local panel = ui:Tab("Home"):Dock("Controls", {side="center"})
        local toggle = panel:Toggle("Enabled", false, function(v) print(v, "hi") end)
        local slider = panel:Slider("Value", 0, 100, 5, function(v) if v>0 then print(v) end end, 1)
        slider:Set(20,true)
        toggle:Set(true)
        local dropdown = panel:Dropdown("Choice", {"A","B"}, "A", print)
        dropdown:Set("B")
        '''
        r=self.check(source)
        self.assertEqual(r['diagnostics'],[])
        self.assertEqual(r['receivers']['panel'],'Panel')
        self.assertGreaterEqual(r['checkedArity'],5)
    def test_wrong_aliases_and_arg_order(self):
        r=self.check('''
        local ui = NExisUI.new()
        ui:AddTab("Test")
        local panel = ui:Dock("A")
        panel:Slider("Amount", 0, 100, 20, 1, function(v) end)
        panel:Toggle("A", function() end, true)
        local input = panel:Input("Text","",print)
        input:Get()
        local manager = NExisUI.newManager()
        manager:CreateWindow({title="Missing ID"})
        ''')
        codes=[d['code'] for d in r['diagnostics']]
        self.assertIn('UNKNOWN_METHOD',codes)
        self.assertGreaterEqual(codes.count('ARG_TYPE'),5)
        self.assertIn('NATIVE_OBJECT',codes)
    def test_static_style_and_case(self):
        r=self.check('local ui=NExisUI.new({Title="Wrong case"}); NExisUI:new({})')
        self.assertEqual({d['code'] for d in r['diagnostics']},{'OPTION_CASE','CALL_STYLE'})
    def test_comments_and_strings(self):
        r=self.check('''
        local ui = NExisUI.new()
        -- ui:NoMethod()
        --[=[ ui:Bad() ]=]
        local x = [[ui:BadAgain()]]
        ui:Notify("ui:NoMethod()")
        ''')
        self.assertFalse(r['diagnostics'])
    def test_arity(self):
        r=self.check('local ui=NExisUI.new();local panel=ui:Dock("A");panel:Slider("Bad",0,100)')
        self.assertIn('ARITY',[d['code'] for d in r['diagnostics']])
    def test_dynamic_unresolved(self):
        r=self.check('unknown:Whatever(5)')
        self.assertFalse(r['diagnostics'])
        self.assertEqual(r['unresolvedCalls'],1)
    def test_docs(self):
        blocks=re.findall(r'~~~lua\n(.*?)\n~~~',(root/'examples.md').read_text(),re.S)
        self.assertEqual(len(blocks),10)
        combined='\n'.join([blocks[0]]+blocks[2:])
        for text in (combined,blocks[1]):
            self.assertFalse(self.check(text)['diagnostics'])
    def test_catalog(self):
        self.assertEqual(lint.API['version'],'3.12.2')
        for name,cls in lint.CLASSES.items():
            for method,e in cls['methods'].items():
                if e['confidence']=='reviewed':
                    self.assertLessEqual(e['minArgs'],e['maxArgs'])
                    self.assertEqual(e['maxArgs'],len(e['parameters']))

if __name__=='__main__':unittest.main(verbosity=2)
