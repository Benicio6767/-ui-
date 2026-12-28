#!/usr/bin/env python3
"""Non-executing API lint for ordinary Luau scripts, NExisUI 3.12.2.
Not a Lua parser/typechecker. Infer simple named receivers; use --receiver for
dynamic values. Unknown/ambiguous receivers are deliberately not validated.
"""
import argparse
import json
import pathlib
import re
import sys
from dataclasses import dataclass

HERE = pathlib.Path(__file__).resolve().parent
API = json.loads((HERE / "api.json").read_text(encoding="utf-8"))
CLASSES = API["classes"]
NATIVE = {"TextBox", "TextButton", "TextLabel", "GuiObject", "Instance", "Frame"}
FACTORY_TYPES = set(CLASSES) | NATIVE
ALIASES = set(API["notSupportedAliases"])
TYPE_OPTIONS = {
    "NotificationMessage": {"string", "table"},
    "MenuProvider": {"table", "function"},
    "TabOrString": {"table", "string"},
    "TabOptionsOrBoolean": {"table", "boolean"},
    "AppearanceOrString": {"table", "string"},
    "ButtonStyleOrString": {"table", "string"},
    "VersionProvider": {"string", "function"},
    "MenuEntries": {"table"},
}
TOKEN = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|[A-Za-z_][A-Za-z_0-9]*|(?:0[xX][0-9A-Fa-f]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|\.\.\.|==|~=|<=|>=|[^\s]', re.S)

@dataclass
class Token:
    value: str
    line: int

def tokenize(source):
    result=[]
    line=1
    previous=0
    for m in TOKEN.finditer(source):
        line += source[previous:m.start()].count("\n")
        token=m.group()
        if not token.startswith("--"):
            result.append(Token(token,line))
        line += token.count("\n")
        previous=m.end()
    return result

def calls(tokens):
    for i in range(len(tokens)-3):
        a,b,c,d=(x.value for x in tokens[i:i+4])
        if re.fullmatch(r'[A-Za-z_]\w*',a) and b in (':','.') and re.fullmatch(r'[A-Za-z_]\w*',c) and d=='(':
            if i and tokens[i-1].value in {'.',':','function'}:continue
            yield i,a,b,c

def first_return(entry):
    r=entry["returnType"].split(",")[0].rstrip("?")
    return r if r in FACTORY_TYPES else None

def chain_return(tokens, i, target):
    # Advance over the argument list and any immediately chained method calls.
    end=i+3
    while target:
        depth=0
        for j in range(end,len(tokens)):
            v=tokens[j].value
            if v=='(':depth+=1
            elif v==')':
                depth-=1
                if depth==0:break
        else:return None
        if j+3>=len(tokens) or tokens[j+1].value not in ('.',':') or tokens[j+3].value!='(':return target
        n=tokens[j+2].value
        entry=CLASSES.get(target,{}).get('methods',{}).get(n)
        if not entry:return None
        target=first_return(entry);end=j+3
    return None

def infer(tokens,manual):
    # Iterate because manager -> UI -> Tab -> Panel -> controller. Ambiguous
    # names get no binding; explicit CLI mapping overrides the heuristic.
    candidates={"NExisUI":{"Module"}}
    for name,typ in manual.items():candidates[name]={typ}
    for _ in range(12):
        changed=False
        for i,r,sep,n in calls(tokens):
            owner=candidates.get(r,set())
            if len(owner)!=1:continue
            typ=next(iter(owner))
            e=CLASSES.get(typ,{}).get('methods',{}).get(n)
            if not e or i<2 or tokens[i-1].value!="=":continue
            name=tokens[i-2].value
            if not re.fullmatch(r'[A-Za-z_]\w*',name) or name in manual:continue
            if i>=3 and tokens[i-3].value in ('.',':'):continue
            target=chain_return(tokens,i,first_return(e))
            if not target:continue
            old=candidates.setdefault(name,set())
            if target not in old:old.add(target);changed=True
        if not changed:break
    return {k:next(iter(v)) for k,v in candidates.items() if len(v)==1}

def split_args(tokens,start):
    """Conservative delimiter scanner. Skip arity when constructs cannot be resolved."""
    stack=['('];blocks=[];args=[];current=[]
    pairs={')':'(',']':'[','}':'{'}
    for tok in tokens[start+1:]:
        v=tok.value
        if v in ('(', '[', '{'):stack.append(v)
        elif v in pairs:
            if not stack or stack[-1]!=pairs[v]:return None
            stack.pop()
            if not stack:
                if blocks:return None
                if current:args.append(current)
                return args
        elif v in {'function','if','for','while','repeat'}:
            blocks.append(v)
        elif v=='do':
            if not blocks or blocks[-1] not in {'for','while'}:blocks.append('do')
        elif v=='end':
            if blocks:blocks.pop()
            else:return None
        elif v=='until':
            if blocks and blocks[-1]=='repeat':blocks.pop()
            else:return None
        elif v==',' and len(stack)==1 and not blocks:
            if not current:return None
            args.append(current);current=[];continue
        current.append(tok)
    return None

def literal(arg):
    if not arg:return None
    v=arg[0].value
    if len(arg)==1:
        if v in ('true','false'):return 'boolean'
        if v=='nil':return 'nil'
        if v.startswith(('"',"'")) or re.match(r'^\[=*\[',v):return 'string'
        if re.fullmatch(r'\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|0[xX][0-9A-Fa-f]+',v):return 'number'
    if v=='-' and len(arg)==2 and literal(arg[1:])=='number':return 'number'
    if v=='{' and arg[-1].value=='}':return 'table'
    if v=='function' and arg[-1].value=='end':return 'function'
    if v in {'Color3','Vector2','UDim2','UDim'} and len(arg)>3 and arg[1].value=='.' and arg[3].value=='(' and arg[-1].value==')':return v
    if v=='Enum' and len(arg)==5 and arg[1].value=='.' and arg[3].value=='.':return 'EnumItem'
    return None

def expected_types(t):
    if t in TYPE_OPTIONS:return TYPE_OPTIONS[t]
    if t in API['optionSchemas'] or t in ('ManagerOptions','GroupOptions','LoadOptions'):return {'table'}
    if t in ('number','boolean','string','table','function','Color3','Vector2','UDim2','UDim','EnumItem'):return {t}
    return None

def lint(source,manual=None):
    tokens=tokenize(source)
    bindings=infer(tokens,manual or {})
    diagnostics=[];checked=0;unknown=0;arity_checked=0
    def issue(line,code,msg,level='error'):
        diagnostics.append({'line':line,'severity':level,'code':code,'message':msg})
    for i,r,sep,n in calls(tokens):
        typ=bindings.get(r)
        if not typ:
            unknown+=1;continue
        checked+=1
        line=tokens[i].line
        if typ in NATIVE:
            if n in {'Get','Set','SetOptions'}:issue(line,'NATIVE_OBJECT',f'{r} is a native {typ}, not a value controller. Use instance properties (e.g. TextBox.Text).')
            continue
        entry=CLASSES[typ]['methods'].get(n)
        if not entry:
            level='warning' if typ in API['openTypes'] and n not in ALIASES else 'error'
            issue(line,'UNKNOWN_METHOD',f'{typ}{sep}{n} is not in the v3.12.2 catalog.',level)
            continue
        if sep not in entry.get('acceptedCalls',[entry['call']]):
            issue(line,'CALL_STYLE',f'Use {r}{entry["call"]}{n}, not {r}{sep}{n}.');continue
        if entry['confidence']!='reviewed':continue
        args=split_args(tokens,i+3)
        if args is None:continue
        # Final arbitrary calls may expand to more values. Do not enforce a lower
        # arity bound for such expressions; explicit literals remain checkable.
        expandable=bool(args and (args[-1][-1].value==')' or args[-1][0].value=='...') and literal(args[-1]) is None)
        if len(args)>entry['maxArgs'] or (len(args)<entry['minArgs'] and not expandable):
            issue(line,'ARITY',f'{typ}{sep}{n} expects {entry["minArgs"]}..{entry["maxArgs"]} arguments, got {len(args)}. {entry["signature"]}')
        else:arity_checked+=1
        for a,p in zip(args,entry['parameters']):
            actual=literal(a);expected=expected_types(p['type'])
            if actual=='nil' and p['optional']:continue
            if actual is not None and expected and actual not in expected:
                issue(a[0].line,'ARG_TYPE',f'{typ}{sep}{n}: {p["name"]} expects {p["type"]}, got {actual}.')
            # Detect common constructor key mistakes without rejecting extensions.
            if actual=='table' and p['type'] in API['optionSchemas']:
                allowed=API['optionSchemas'][p['type']]['keys']
                mapping={k.lower():k for k in allowed}
                depth=0
                for j,tok in enumerate(a[:-1]):
                    v=tok.value
                    if v in ('{','(','['):depth+=1
                    elif v in ('}',')',']'):depth-=1
                    elif depth==1 and a[j+1].value=='=' and v.lower() in mapping and mapping[v.lower()]!=v:
                        issue(tok.line,'OPTION_CASE',f'{p["type"]}: use {mapping[v.lower()]!r} instead of {v!r}.','warning')
    return {'version':API['version'],'checkedCalls':checked,'checkedArity':arity_checked,'unresolvedCalls':unknown,'receivers':bindings,'diagnostics':diagnostics}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('script',type=pathlib.Path,nargs='+')
    parser.add_argument('--receiver',action='append',default=[],metavar='NAME=TYPE',help='Explicit receiver type, e.g. panel=Panel')
    parser.add_argument('--json',action='store_true')
    parser.add_argument('--warnings-as-errors',action='store_true')
    args=parser.parse_args();manual={}
    for item in args.receiver:
        name,sep,typ=item.partition('=')
        if not sep or typ not in FACTORY_TYPES:parser.error('Invalid receiver: '+item)
        manual[name]=typ
    failed=False;reports=[]
    for path in args.script:
        try:r=lint(path.read_text(encoding='utf-8-sig'),manual)
        except OSError as e:parser.error(str(e))
        r['file']=str(path);reports.append(r)
        failed|=any(d['severity']=='error' or args.warnings_as_errors for d in r['diagnostics'])
        if not args.json:
            for d in r['diagnostics']:print(f'{path}:{d["line"]}: {d["severity"]} [{d["code"]}] {d["message"]}')
            print(f'{path}: checked {r["checkedCalls"]} calls; {r["checkedArity"]} reviewed arities; {r["unresolvedCalls"]} unresolved calls (not checked).')
    if args.json:print(json.dumps(reports,indent=2))
    return int(failed)
if __name__=='__main__':sys.exit(main())
