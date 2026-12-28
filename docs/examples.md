# NExisUI v3.12.2 — examples for language models

Each example is a client-side recipe. Examples marked "addition" use the
ui, tab and panel from example 1. Install the actual v3.12.2 runtime as
ReplicatedStorage.NExisUI; place executable code in a LocalScript.
The SDK is not a substitute runtime.

## 1. Single-window tool and input semantics
~~~lua
local NExisUI = require(game.ReplicatedStorage:WaitForChild("NExisUI"))
local ui = NExisUI.new({
    name = "ExampleTool",
    title = "Example / Workstation",
    size = Vector2.new(800, 520),
    theme = "Graphite",
    intro = false,
})
local tab = ui:Tab("Settings", {icon = "settings"})
local panel = tab:Dock("Controls", {id = "controls", side = "center"})
local config = {enabled = false, amount = 25, mode = "Basic"}
local enabled = panel:Toggle("Enabled", config.enabled, function(value)
    config.enabled = value
end)
local amount = panel:Slider("Amount", 0, 100, config.amount, function(value)
    config.amount = value
end, 5)
local mode = panel:Dropdown("Mode", {"Basic", "Advanced"}, config.mode, function(value)
    config.mode = value
end)
local input = panel:Input("Message", "Type a message", function(text, pressedEnter)
    if pressedEnter then ui:Notify(text, 3) end
end)
panel:Checkbox("Show details", true, print)
panel:ComboBox("Preset", {"Low", "Medium", "High"}, "Medium", print, {AllowCustom = false})
panel:MultiSelect("Channels", {"A", "B", "C"}, {"A"}, print)
panel:SegmentedControl("View", {"List", "Grid"}, "List", print)
panel:Keybind("Show status", Enum.KeyCode.G, function()
    ui:Notify("Amount: " .. tostring(amount:Get()))
end)
panel:Button("Reset", function()
    enabled:Set(false)
    amount:Set(25)
    mode:Set("Basic")
    input.Text = ""
end, "primary", "refresh")
panel:Stat("Current amount", function() return tostring(amount:Get()) end)
ui:SelectTab(tab)
ui:OnUnload(function() print("Tool unloaded") end)
~~~
Callback precedes slider step. Input is a TextBox, not a Get/Set controller.
Silent updates Set(value, true) suppress callbacks; update separate state too.

## 2. Managed windows
~~~lua
local NExisUI = require(game.ReplicatedStorage:WaitForChild("NExisUI"))
local manager = NExisUI.newManager({name = "ExampleWorkspace", theme = "Graphite", intro = false})
local main = manager:CreateWindow("main", {title = "Main", size = Vector2.new(700, 440)})
local panel = main:Dock("Actions", {id = "actions", side = "center"})
panel:Button("Open inspector", function()
    local existing = manager:GetWindow("inspector")
    if existing then manager:Focus("inspector"); return end
    manager:CreateWindow("inspector", {
        title = "Inspector", size = Vector2.new(350, 320),
    }, function(window)
        local content = window:Dock("Information", {id="info", side="center"})
        content:Label("A second managed main window.")
    end)
end)
panel:Button("Close workspace", function() manager:Destroy() end)
~~~

## 3. Subtabs and docking (addition)
~~~lua
local group = ui:TabGroup("Workspace", {icon = "folder", expanded = true})
local page = group:SubTab("Inspector", {icon = "eye"})
local first = page:Dock("Scene", {id="scene", side="left"})
local second = page:Dock("Details", {id="details", side="center"})
first:Label("Scene contents")
second:Label("Selected object")
first:Button("Stack", function() second:StackWith(first) end)
first:Button("Split", function() second:Split(first, "right", 0.4) end)
first:Button("Detach", function() second:Detach(80,80,320,240) end)
first:Button("Return", function() second:ReturnToWindow("center") end)
group:Select("Inspector")
~~~
Split targets must belong to the same tab. Panel identity survives placement changes.

## 4. Native custom window (addition)
~~~lua
local custom = ui:CreateWindow({
    Title="Custom inspector", Id="custom-inspector",
    Width=380, Height=240, Native=true, Detached=true,
    TitleBar=false, Background=true, Border=true,
    Draggable=true, Resizable=true, Dockable=true,
})
local content = custom:GetContentContainer()
local header = ui:CreateNative("TextLabel", content, {
    Position=UDim2.fromOffset(0,0), Size=UDim2.new(1,0,0,32),
    Text="Drag this header", BackgroundTransparency=1,
    TextColor3=Color3.fromRGB(235,235,235),
})
custom:SetDragHandle(header)
local close = ui:CreateNative("TextButton", content, {
    Position=UDim2.fromOffset(12,46), Size=UDim2.fromOffset(120,30),
    Text="Close",
})
close.Activated:Connect(function() custom:Destroy() end)
~~~
Native and standard widgets are separate surfaces. Native=false allows built-in
widgets; UseStandardContent destroys native content and restores the standard body.

## 5. Context menus and tables (addition)
~~~lua
local target = panel:Button("Right-click me", function() end)
ui:BindContextMenu(target, {
    {text="Inspect", icon="eye", callback=function() ui:Notify("Inspect") end},
    {separator=true},
    {text="Options", children={
        {text="Refresh", icon="refresh", callback=function() ui:Notify("Refreshed") end},
    }},
})
local list = panel:DataTable({
    {Id="name", Title="Name", Key=1},
    {Id="count", Title="Count", Key=2},
}, {{"Camera",1},{"Light",2},{"Folder",3}}, {
    MultiSelect=false,
    ContextMenu=function(ctx)
        return {{text="Inspect", icon="eye", callback=function()
            ui:Notify(tostring(ctx.Data[1]))
        end}}
    end,
})
list:Sort("count", true)
list:SetColumnWidth("name", 2)
~~~

## 6. Advanced color and number inputs (addition)
~~~lua
local color = panel:ColorPicker("Accent", Color3.fromRGB(100,160,250), function(value, transparency)
    print(value, transparency)
end, {Transparency=0})
local range = panel:RangeSlider("Interval", 0, 100, {10,80}, function(low, high)
    print(low,high)
end, 1)
panel:DragNumber("Offset", -100, 100, 0, print, 0.5)
panel:InputNumber("Count", 0, 50, 5, print, 1)
panel:ButtonGroup({
    {text="Random", callback=function() color:Randomize() end},
    {text="Rainbow", callback=function() color:SetRainbow(true,5) end},
    {text="Stop", callback=function() color:SetRainbow(false) end},
})
local selectedColor, transparency = color:Get()
local low, high = range:Get()
range:Set(20,40,true)
~~~

## 7. Notifications (addition)
~~~lua
local notice = ui:Notify({
    Title="Ready", Message="Workspace loaded.",
    Type="success", Duration=5,
})
notice:Update("All controls are ready.", 4)
local sticky = ui:Notify({Title="Review",Message="Check preferences.",Type="warning",Duration=0})
panel:Button("Dismiss warning", function() sticky:Dismiss() end)
panel:Button("Clear notifications", function() ui:ClearNotifications() end)
~~~

## 8. Persistence with stable IDs (addition)
~~~lua
ui:EnablePersistence({
    Namespace="ExampleTool", Profile="default",
    AutoSave=true, Debounce=1, MemoryOnly=true,
})
ui:BindConfig("enabled", enabled)
ui:BindConfig("amount", amount)
ui:BindConfig("mode", mode)
ui:SetConfig("preferences", {accent=Color3.fromRGB(80,140,220)})
local ok, result = ui:Load("default")
if not ok and result == "Profile not found" then
    local saved, backend = ui:Save("default")
    print(saved, backend)
elseif not ok then
    warn(result)
end
panel:Button("Save profile", function()
    local saved, backend = ui:Save("default")
    ui:Notify(saved and ("Saved: "..backend) or tostring(backend))
end)
panel:Button("Load profile", function()
    local loaded, err = ui:Load("default")
    if not loaded then ui:Notify(tostring(err)) end
end)
~~~
Build all controls before Load. MemoryOnly avoids filesystem writes. Never save
credentials. A failed load is not permission to overwrite an existing profile.

## 9. Responsive appearance and animation (addition)
~~~lua
ui:SetAppearance({navigation="Top", windowPadding=6, borderWidth=1})
ui:SetMotionProfile("Smooth")
ui:SetMotionEffect("Page", {
    Enabled=true, Mode="SlideFade", Duration=0.25,
    Direction="Auto", Distance=36, Easing="OutCubic",
})
ui:SetMotionOptions({Speed=1.15})
panel:Toggle("Animations", true, function(value) ui:SetAnimations(value) end)
local adaptive = ui:SetResponsiveLayout({
    {MaxWidth=640, Navigation="Top", Density="Compact"},
    {MaxWidth=900, Navigation="Left", Density="Normal"},
})
~~~

## 10. State and update scheduler (addition)
~~~lua
local state = ui:CreateState({count=0, enabled=true}, "example-state")
panel:StateLabel(state, "count", function(value) return "Count: "..tostring(value) end)
panel:Button("Increment", function() state:Set("count",state:Get("count")+1) end)
local label, job = panel:LiveStat("Clock", function() return os.clock() end, 0.5)
panel:Button("Pause clock", function() job:Pause() end)
panel:Button("Resume clock", function() job:Resume() end)
~~~

## Common mistakes

| Incorrect | Correct |
|---|---|
| NExisUI:new(options) | NExisUI.new(options) |
| ui:AddTab("Settings") | ui:Tab("Settings") |
| tab:AddSection("Options") | tab:Dock("Options", {side="center"}) |
| ui:Toggle(...) | panel:Toggle(...) |
| Slider(text,min,max,default,step,callback) | Slider(text,min,max,default,callback,step) |
| Input(...):Get() | TextBox.Text |
| ui:CreateWindow("id", opts) | manager:CreateWindow("id", opts) for a managed main window |
| ui:CheckVersion() | ui:CheckVersion("3.13.0",false) with a supplied candidate |
| size = UDim2.fromOffset(800,500) in new() | size = Vector2.new(800,500) |

Actual rendering, assets, pointer/touch interaction and platform-specific
behavior require testing in Roblox Studio/client.
