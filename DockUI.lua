-- Install DockUI as ReplicatedStorage.DockUI and this script in StarterPlayerScripts.
local DockUI=require(game.ReplicatedStorage:WaitForChild("DockUI"))
local manager=DockUI.newManager({name="DemoWorkspace",theme="Graphite"})
local ui=manager:CreateWindow("main",{title="DockUI / Workstation",size=Vector2.new(1040,680)})
local overview=ui:Dock("Overview",{id="overview",side="center"})
overview:Label("Drag the panel header to float, split or stack. Drag a divider to resize. P pins a dock to the auto-hide rail.")
overview:Stat("FPS",function() return ui.fps end)
local controls=ui:Dock("Controls",{id="controls",side="right"})
controls:Toggle("Layout lock",false,function(v) ui:SetLocked(v) end)
controls:Slider("Preview value",0,100,50,function() end)
local logs=ui:Dock("Activity",{id="logs",side="bottom"})
logs:Input("Message","Send a local notification",function(t,enter) if enter then ui:Notify(t) end end)
local details=ui:Dock("Details",{id="details",side="floating",width=300,height=220})
details:Label("This panel can float, split, stack and auto-hide.")
overview:Button("Stack details with overview",function() details:StackWith(overview) end)
overview:Button("Split details below",function() details:Split(overview,"bottom",.35) end)
overview:Button("Float details",function() details:Float(120,80,300,230) end)
overview:Button("Auto-hide details",function() details:SetAutoHide(true) end)
local snap
controls:Button("Capture layout",function() snap=ui:GetLayout();ui:Notify("Captured") end)
controls:Button("Restore layout",function() if snap then ui:ApplyLayout(snap) end end)
controls:Button("Unload",function() ui:Unload() end,"dotted")
local advanced=ui:Tab("Settings")
local theme=advanced:Dock("Theme",{side="center"})
theme:Dropdown("Theme",{"Graphite","Mono","Light"},"Graphite",function(v) ui:SetTheme(v) end)
theme:Keybind("Notify",Enum.KeyCode.G,function() ui:Notify("Hello") end)

local widgets=ui:Tab("Components")
local form=widgets:Dock("Inputs",{side="center"})
form:ColorPicker("Accent preview",Color3.fromRGB(100,160,250),function() end)
form:RangeSlider("Range",0,100,{20,80},function() end)
form:MultiSelect("Channels",{"Alpha","Beta","Gamma"},{"Alpha"},function() end)
form:ComboBox("Preset",{"Low","Medium","High"},"Medium",function() end)
form:Separator()
form:Toolbar({{text="Apply",callback=function() ui:Notify("Applied") end},{text="Reset",callback=function() ui:Notify("Reset") end}})
local browser=widgets:Dock("Explorer",{side="left"})
browser:TreeView({{text="Workspace",children={{text="Camera"},{text="Objects"}}},{text="Settings",children={{text="Graphics"}}}},function(n) ui:Notify(n.text) end)
local tablePanel=widgets:Dock("Data",{side="right"})
local records={}
for i=1,1000 do records[i]={i,"Item "..i,i%3==0 and "Ready" or "Idle"} end
local dl=tablePanel:DataTable({"ID","Name","State"},records,{height=240,onSelect=function(item) ui:Notify(item[2]) end})
tablePanel:SearchBox("Filter...",function(q)
 local result={}
 for _,r in ipairs(records) do if string.find(string.lower(r[2]),string.lower(q),1,true) then table.insert(result,r) end end
 dl:SetItems(result)
end)
local graphPanel=widgets:Dock("Graph",{side="bottom"})
local graph=graphPanel:Graph("Sample history",40,{min=0,max=100,height=80})
for i=1,40 do graph:Push(50+math.sin(i*.35)*35) end
local action=graphPanel:Button("Open dialog",function() ui:Modal("Example","This is a local UI dialog.",{{text="OK"},{text="Cancel"}}) end)
ui:Tooltip(action,"Open a dialog")
ui:ContextMenu(action,{{text="Clear graph",callback=function() graph:Clear() end}})

local design=advanced:Dock("Design system",{side="right"})
design:Dropdown("Theme",ui:GetThemes(),"Graphite",function(v) ui:SetTheme(v) end)
design:Dropdown("Density",{"Compact","Normal","Comfortable"},"Normal",function(v) ui:SetDensity(v) end)
design:Slider("Font scale",.8,1.25,1,function(v) ui:SetFontScale(v) end,.05)
design:Toggle("Animations",true,function(v) ui:SetAnimations(v) end)
design:IconButton("refresh","Center",function() ui:Center() end)

local metrics=advanced:Dock("Diagnostics",{side="bottom"})
metrics:Stat("Layout passes",function() return ui:GetDiagnostics().layoutPasses end)
metrics:Stat("Last layout",function() return string.format("%.3f ms",ui:GetDiagnostics().lastLayoutMs) end)
metrics:Stat("Views",function() return ui:GetDiagnostics().views end)
metrics:Stat("Style writes",function() return ui:GetDiagnostics().styleWrites end)
metrics:Stat("Global connections",function() return ui:GetDiagnostics().connections end)

-- Session-only snapshots and manual data exchange, no storage service.
local persistence=ui:Tab("Layout"):Dock("Snapshots",{side="center",icon="layout-template"})
local localSnapshot
local function result(ok,err) ui:Notify(ok and "Done" or tostring(err or "Failed")) end
persistence:IconButton("copy","Capture snapshot",function() localSnapshot=ui:GetLayout();ui:Notify("Captured for this session") end,"primary")
persistence:IconButton("undo-2","Restore snapshot",function() if localSnapshot then result(ui:ApplyLayout(localSnapshot)) end end)
local exchange=persistence:Input("Layout JSON","Export or paste JSON",function() end)
persistence:IconButton("file-code","Export JSON",function()
 local json,err=ui:ExportLayout();if json then exchange.Text=json else result(false,err) end
end)
persistence:IconButton("arrow-down-left","Import JSON",function() result(ui:ImportLayout(exchange.Text)) end)
persistence:Label("Snapshots are held in memory. Copy exported JSON manually to keep it.")

-- Multiple windows + factory-backed dock transfer.
local multi=ui:Tab("Windows"):Dock("Workspace",{side="center"})
local function auxiliary()
 local existing=manager:GetWindow("aux")
 if existing then existing:SetVisible(true);return existing end
 return manager:CreateWindow("aux",{title="Tools / auxiliary",size=Vector2.new(420,380)},function(window)
  local info=window:Dock("Tools",{side="center"})
  info:Label("Independent window. Drag the title bar, resize or minimize.")
  info:Button("Tile windows",function() local ok,err=manager:Tile();if ok==false then window:Notify(err) end end)
  info:Button("Close window",function() manager:CloseWindow("aux") end)
 end)
end
multi:Button("Open auxiliary window",auxiliary,"primary")
multi:Toolbar({{text="Tile",callback=function() local ok,err=manager:Tile();if ok==false then ui:Notify(err) end end},
 {text="Cascade",callback=function() manager:Cascade() end}})
local workspaceSnapshot
multi:Button("Capture workspace",function() workspaceSnapshot=manager:GetWorkspace();ui:Notify("Captured") end)
multi:Button("Restore workspace",function() if workspaceSnapshot then result(manager:ApplyWorkspace(workspaceSnapshot)) end end)
local counter=0
manager:RegisterDockFactory("counter",function(panel,window)
 panel:Stat("Shared counter",function() return counter end)
 panel:Button("Increment",function() counter=counter+1 end)
 panel:Button("Transfer to other window",function()
  local dest=window.windowId=="main" and "aux" or "main"
  if dest=="aux" then auxiliary() end
  local moved,err=manager:TransferDock(panel,dest,"Windows")
  if not moved then window:Notify(err) end
 end)
end)
manager:CreateDock("main","Windows","Transferable",{id="counter",side="right"},"counter")

-- Command palette and undo/redo.
local nav=ui:Tab("Interaction"):Dock("Navigation",{side="center"})
nav:Label("Ctrl+P opens the command palette; Ctrl+Z and Ctrl+Y undo/redo layout changes.")
nav:Button("Open command palette",function() ui:OpenCommandPalette() end,"primary")
nav:Toolbar({{text="Undo",callback=function() ui:UndoLayout() end},{text="Redo",callback=function() ui:RedoLayout() end}})
nav:Button("Maximize / restore",function() ui:ToggleMaximized() end)
ui:RegisterCommand("open_layout","Open layout snapshots",function() persistence:Focus() end,"layout snapshot")
ui:EnableHistory(40)

local qa=ui:Tab("Diagnostics"):Dock("Runtime checks",{side="center"})
qa:Button("Validate docking tree",function()
 local ok,issues=ui:ValidateInvariants()
 ui:Notify(ok and "Dock tree valid" or table.concat(issues,"; "))
end)
qa:Button("Create temporary tab (batch)",function()
 local ok,err=ui:BatchLayout(function()
  local tab=ui:Tab("Temporary")
  if not tab.byId.test then tab:Dock("Temporary panel",{id="test",side="center"}):Label("Created in a batch") end
  ui:SelectTab(tab)
 end)
 if not ok then ui:Notify(err) end
end)
qa:Button("Delete temporary tab",function() local tab=ui.byTab.Temporary;if tab then tab:Destroy() end end)
qa:Stat("Version",function() return ui:GetVersion() end)
qa:Stat("Window size",function() local r=ui:GetWindowRect();return math.floor(r.w).." × "..math.floor(r.h) end)
qa:Button("Reset workspace size",function() ui:SetWindowSize(1020,660);ui:Center() end)
ui:Notify("DockUI "..ui:GetVersion().." ready")

-- v1.1.0: developer-created appearances exposed in a pinned settings tab.
ui:RegisterAppearance("Studio Soft",{
 preset="Soft",navigation="Left",header="Profile",
 windowRadius=14,panelRadius=8,controlRadius=6,indicatorRadius=10,
 sidebarWidth=148,windowPadding=7,dockGap=8,
})
ui:RegisterAppearance("Clean Desk",{
 preset="Borderless",navigation="Top",windowRadius=6,panelRadius=4,
 windowTransparency=.08,panelTransparency=.08,showStatus=false,
})
ui:SetIdentity({title="DockUI / Workstation",subtitle="Customizable workspace",avatar=true})
local appearance=ui:CreateAppearanceTab("Appearance",{pinned=true,preview=true,accent=true})
ui:RegisterCommand("appearance","Open appearance editor",function() ui:SelectTab(appearance) end,"style theme corner radius")
local about=ui:Tab("About",true)
local gameCard=about:Dock("Current experience",{side="center"})
gameCard:Game()
gameCard:Stat("Players",function() return #game:GetService("Players"):GetPlayers() end)
local profile=about:Dock("Identity",{side="right"})
profile:Profile()
profile:Hub("DockUI v1.1.0")
profile:Badge("Appearance engine ready","ok")
profile:ButtonGroup({
 {text="Square",callback=function() ui:SetAppearance("Square") end},
 {text="Rounded",callback=function() ui:SetAppearance("Rounded") end},
 {text="Sidebar",callback=function() ui:SetAppearance("Sidebar") end},
 {text="Custom",callback=function() ui:SetAppearance("Studio Soft") end,style="outline"},
})
ui:ResetHistory()

local iconTab=ui:Tab("Icons",{icon="image"})
local gallery=iconTab:Dock("Lucide icons",{icon="layout-grid",side="center"})
for _,name in ipairs({"house","settings","palette","pin","search","activity","folder","monitor","keyboard","gamepad-2","circle-check","triangle-alert"}) do
 gallery:IconButton(name,name,function() ui:Notify(name) end)
end
local iconOptions=iconTab:Dock("Icon settings",{icon="settings-2",side="right"})
iconOptions:Toggle("Show icons",true,function(v) ui:SetIconsEnabled(v) end)
iconOptions:Slider("Icon size",12,24,16,function(v) ui:SetIconSize(v) end)
