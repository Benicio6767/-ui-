# NExisUI 3.12.2 Developer Kit

This is a version-pinned, English-language API reference plus optional
validation tooling for LLM-assisted and human development. It does not modify,
include or replace the NExisUI runtime.

| File | Purpose |
|---|---|
| api.json | Machine-readable receiver-specific methods, signatures, source references, options and confidence |
| llms.txt | Concise context to give to an LLM first |
| types.luau | Exported Luau type aliases for tooling and autocomplete |
| examples.md | Ten practical client-side recipes |
| api-validation.py | Local script linter; Python 3.9+ standard library only |
| APIValidation.luau | Optional explicit Luau runtime contract checks |
| tests/test_validation.py | Self-contained linter unit tests |

## Human or LLM workflow

1. Give the LLM llms.txt and the relevant objects from api.json. Use examples.md
   instead of pasting the entire runtime for ordinary construction tasks.
2. Ask for code targeting v3.12.2 exactly and using the actual receiver methods.
3. Run the linter before installing the generated script.
4. Test behavior and rendering using the actual Roblox LocalScript/runtime.

The catalog includes 608 receiver/method entries (including inherited static
methods and returned controllers), of which 258 have reviewed contracts.
Source-indexed methods have declaration locations but deliberately unknown
types, optionality and returns. Dynamic controller types are marked open when
their method index is incomplete. The SHA-256 identifies the runtime release
used to build this reference.

## Static lint

~~~sh
python api-validation.py my_tool.luau
python api-validation.py my_tool.luau --json
python api-validation.py my_tool.luau --receiver window=UI --receiver section=Panel
python tests/test_validation.py
~~~

The linter does not execute the script. It checks dot/colon call style, unknown
method names on known receivers, reviewed argument counts, obvious literal
argument types and known option capitalization mistakes. It discovers common
single-variable receiver assignments and chained factory returns. Explicit
receiver hints help for dynamically created objects. Unresolved calls and
source-indexed signatures are not fully validated.

It is a conservative tokenizer-based check, not a complete Luau parser,
semantic analyzer, security scanner or test of actual behavior. Nested scopes,
dynamic dispatch, multiple-return assignments, type casts, interpolated strings
and arbitrary computed arguments can limit inference or yield false positives.
Confirm any diagnostic against the matching runtime source. Warnings can be
made fatal with --warnings-as-errors. Exit code is 1 on errors and 0 otherwise.

## Type-only module

Place the actual NExisUI runtime and the type module in ReplicatedStorage
(e.g. runtime named NExisUI, type module named NExisUITypes).

~~~lua
--!strict
local Types = require(game.ReplicatedStorage.NExisUITypes)
local NExisUI: Types.Module = require(game.ReplicatedStorage.NExisUI) :: any
local ui: Types.UI = NExisUI.new({title="Tool", size=Vector2.new(800,520)})
local panel: Types.Panel = ui:Dock("Controls",{side="center"})
local slider: Types.NumberControl = panel:Slider("Amount",0,100,20,print,1)
slider:Set(30)
~~~

The module exports type aliases and returns an empty table. Do not use it as
the runtime. Advanced source-indexed signatures intentionally use variadic
any; they are not precise type contracts. Roblox Studio Luau type analysis
is required to confirm toolchain-specific type diagnostics.

## Optional runtime validation

Install APIValidation.luau as a separate ModuleScript (e.g. APIValidation).
Checks are opt-in: they do not monkey-patch the runtime and never invoke a
widget callback. Only reviewed contracts are checked.

~~~lua
local Validator = require(game.ReplicatedStorage.APIValidation)
local NExisUI = require(game.ReplicatedStorage.NExisUI)
local ok, reason = Validator.CheckVersion(NExisUI)
assert(ok, reason)
local ui = NExisUI.new({title="Checked tool"})
local panel = ui:Dock("Controls",{side="center"})
local callback = function(value) print(value) end
Validator.AssertCall("Panel", "Slider", "Amount", 0, 100, 20, callback, 1)
local present, err = Validator.CheckReceiver(panel, "Panel", "Slider")
assert(present, err)
local slider = panel:Slider("Amount", 0, 100, 20, callback, 1)
~~~

CheckCall returns true or false plus an English diagnostic. AssertCall raises
on error. CheckReceiver checks the presence of a function without calling it.
These checks are supplemental, not a full validator of all runtime state or
deep option table structures.

## Verification scope
The static linter was run against the v3.12.2 demo (459 known calls, 363 reviewed
arity checks, 175 unresolved calls, zero diagnostics) and the included examples.
Eight unit tests passed. All ten example recipes were constructed under the existing Lua 5.4 Roblox API mock, and the runtime validation module passed positive and negative contract checks there. The optional tests/runtime-check.luau can also be run in Roblox Studio after installing both modules. The type module was not compiled by a real Luau type checker; actual Studio rendering and behavior are not validated by this SDK.
