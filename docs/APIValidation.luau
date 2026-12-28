-- NExisUI v3.12.2 | standalone runtime contract validator.
-- This module never executes UI methods or changes the library.
-- Use CheckCall / AssertCall explicitly before invoking generated calls.
local Validation = {Version = "3.12.2"}
local contracts = {
 ["Animation"] = {
 },
 ["BooleanControl"] = {
  ["Get"] = {min=0, max=0, signature="BooleanControl:Get() -> boolean", args={}},
  ["Set"] = {min=1, max=2, signature="BooleanControl:Set(value: boolean, silent?: boolean) -> BooleanControl", args={{name="value", types={"boolean"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
 },
 ["Chart"] = {
 },
 ["CheckboxControl"] = {
  ["Get"] = {min=0, max=0, signature="CheckboxControl:Get() -> any", args={}},
  ["Set"] = {min=1, max=2, signature="CheckboxControl:Set(value: any, silent?: boolean) -> CheckboxControl", args={{name="value", types={}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="CheckboxControl:SetEnabled(value: boolean) -> CheckboxControl", args={{name="value", types={"boolean"}, optional=false}}},
 },
 ["ChoiceControl"] = {
  ["Get"] = {min=0, max=0, signature="ChoiceControl:Get() -> any", args={}},
  ["Set"] = {min=1, max=2, signature="ChoiceControl:Set(value: any, silent?: boolean) -> ChoiceControl", args={{name="value", types={}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="ChoiceControl:SetEnabled(value: boolean) -> ChoiceControl", args={{name="value", types={"boolean"}, optional=false}}},
 },
 ["ColorControl"] = {
  ["Close"] = {min=0, max=1, signature="ColorControl:Close(reason?: string) -> any", args={{name="reason", types={"string"}, optional=true}}},
  ["Destroy"] = {min=0, max=0, signature="ColorControl:Destroy() -> any", args={}},
  ["Get"] = {min=0, max=0, signature="ColorControl:Get() -> Color3,number", args={}},
  ["GetFavorites"] = {min=0, max=0, signature="ColorControl:GetFavorites() -> table", args={}},
  ["GetHex"] = {min=0, max=1, signature="ColorControl:GetHex(includeAlpha?: boolean) -> string", args={{name="includeAlpha", types={"boolean"}, optional=true}}},
  ["GetRecent"] = {min=0, max=0, signature="ColorControl:GetRecent() -> table", args={}},
  ["IsOpen"] = {min=0, max=0, signature="ColorControl:IsOpen() -> boolean", args={}},
  ["Open"] = {min=0, max=0, signature="ColorControl:Open() -> any", args={}},
  ["Randomize"] = {min=0, max=1, signature="ColorControl:Randomize(silent?: boolean) -> ColorControl", args={{name="silent", types={"boolean"}, optional=true}}},
  ["RemoveFavorite"] = {min=1, max=1, signature="ColorControl:RemoveFavorite(index: number) -> boolean", args={{name="index", types={"number"}, optional=false}}},
  ["Reset"] = {min=0, max=1, signature="ColorControl:Reset(silent?: boolean) -> ColorControl", args={{name="silent", types={"boolean"}, optional=true}}},
  ["SaveFavorite"] = {min=0, max=0, signature="ColorControl:SaveFavorite() -> ColorControl", args={}},
  ["Set"] = {min=1, max=3, signature="ColorControl:Set(color: Color3, silent?: boolean, preserveRainbow?: boolean) -> ColorControl", args={{name="color", types={"Color3"}, optional=false},{name="silent", types={"boolean"}, optional=true},{name="preserveRainbow", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="ColorControl:SetEnabled(value: boolean) -> ColorControl", args={{name="value", types={"boolean"}, optional=false}}},
  ["SetHSV"] = {min=3, max=4, signature="ColorControl:SetHSV(h: number, s: number, v: number, silent?: boolean) -> ColorControl", args={{name="h", types={"number"}, optional=false},{name="s", types={"number"}, optional=false},{name="v", types={"number"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetHex"] = {min=1, max=2, signature="ColorControl:SetHex(hex: string, silent?: boolean) -> any", args={{name="hex", types={"string"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetMode"] = {min=1, max=1, signature="ColorControl:SetMode(mode: string) -> any", args={{name="mode", types={"string"}, optional=false}}},
  ["SetRGB"] = {min=3, max=4, signature="ColorControl:SetRGB(r: number, g: number, b: number, silent?: boolean) -> ColorControl", args={{name="r", types={"number"}, optional=false},{name="g", types={"number"}, optional=false},{name="b", types={"number"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetRainbow"] = {min=1, max=2, signature="ColorControl:SetRainbow(enabled: boolean, period?: number) -> any", args={{name="enabled", types={"boolean"}, optional=false},{name="period", types={"number"}, optional=true}}},
  ["SetTransparency"] = {min=1, max=2, signature="ColorControl:SetTransparency(value: number, silent?: boolean) -> ColorControl", args={{name="value", types={"number"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["Toggle"] = {min=0, max=0, signature="ColorControl:Toggle() -> ColorControl", args={}},
 },
 ["ComboBoxControl"] = {
  ["Close"] = {min=0, max=0, signature="ComboBoxControl:Close() -> ComboBoxControl", args={}},
  ["Get"] = {min=0, max=0, signature="ComboBoxControl:Get() -> string", args={}},
  ["IsOpen"] = {min=0, max=0, signature="ComboBoxControl:IsOpen() -> boolean", args={}},
  ["Open"] = {min=0, max=1, signature="ComboBoxControl:Open(query?: string) -> ComboBoxControl", args={{name="query", types={"string"}, optional=true}}},
  ["Set"] = {min=1, max=2, signature="ComboBoxControl:Set(value: string, silent?: boolean) -> ComboBoxControl", args={{name="value", types={"string"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="ComboBoxControl:SetEnabled(value: boolean) -> ComboBoxControl", args={{name="value", types={"boolean"}, optional=false}}},
  ["SetOptions"] = {min=1, max=1, signature="ComboBoxControl:SetOptions(values: table) -> ComboBoxControl", args={{name="values", types={"table"}, optional=false}}},
 },
 ["Component"] = {
 },
 ["ComponentContext"] = {
 },
 ["ContextMenuHandle"] = {
 },
 ["DataTableControl"] = {
 },
 ["DrawList"] = {
 },
 ["DrawShape"] = {
 },
 ["DropdownControl"] = {
  ["Close"] = {min=0, max=0, signature="DropdownControl:Close() -> DropdownControl", args={}},
  ["Get"] = {min=0, max=0, signature="DropdownControl:Get() -> any", args={}},
  ["IsOpen"] = {min=0, max=0, signature="DropdownControl:IsOpen() -> boolean", args={}},
  ["Open"] = {min=0, max=0, signature="DropdownControl:Open() -> DropdownControl", args={}},
  ["Set"] = {min=1, max=2, signature="DropdownControl:Set(value: any, silent?: boolean) -> DropdownControl", args={{name="value", types={}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="DropdownControl:SetEnabled(value: boolean) -> DropdownControl", args={{name="value", types={"boolean"}, optional=false}}},
  ["SetOptions"] = {min=1, max=2, signature="DropdownControl:SetOptions(values: table, silent?: boolean) -> DropdownControl", args={{name="values", types={"table"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
 },
 ["ExtensionContext"] = {
 },
 ["FloatingGroup"] = {
 },
 ["Form"] = {
 },
 ["Glyph"] = {
 },
 ["Interaction"] = {
 },
 ["KeybindControl"] = {
  ["Get"] = {min=0, max=0, signature="KeybindControl:Get() -> EnumItem", args={}},
  ["Refresh"] = {min=0, max=0, signature="KeybindControl:Refresh() -> any", args={}},
  ["Set"] = {min=1, max=1, signature="KeybindControl:Set(key: EnumItem) -> KeybindControl", args={{name="key", types={"EnumItem"}, optional=false}}},
 },
 ["Layout"] = {
 },
 ["ListBoxControl"] = {
  ["Get"] = {min=0, max=0, signature="ListBoxControl:Get() -> any", args={}},
  ["Set"] = {min=1, max=2, signature="ListBoxControl:Set(value: any, silent?: boolean) -> ListBoxControl", args={{name="value", types={}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetItems"] = {min=1, max=2, signature="ListBoxControl:SetItems(values: table, silent?: boolean) -> ListBoxControl", args={{name="values", types={"table"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
 },
 ["Manager"] = {
  ["ApplyWorkspace"] = {min=1, max=1, signature="Manager:ApplyWorkspace(data: table) -> boolean,any", args={{name="data", types={"table"}, optional=false}}},
  ["Cascade"] = {min=0, max=0, signature="Manager:Cascade() -> any", args={}},
  ["CloseWindow"] = {min=1, max=1, signature="Manager:CloseWindow(id: string) -> boolean", args={{name="id", types={"string"}, optional=false}}},
  ["CreateWindow"] = {min=1, max=3, signature="Manager:CreateWindow(id: string, options?: WindowOptions, builder?: function) -> UI", args={{name="id", types={"string"}, optional=false},{name="options", types={"table"}, optional=true},{name="builder", types={"function"}, optional=true}}},
  ["Destroy"] = {min=0, max=0, signature="Manager:Destroy() -> any", args={}},
  ["Focus"] = {min=1, max=1, signature="Manager:Focus(id: string) -> boolean", args={{name="id", types={"string"}, optional=false}}},
  ["GetWindow"] = {min=1, max=1, signature="Manager:GetWindow(id: string) -> UI?", args={{name="id", types={"string"}, optional=false}}},
  ["GetWorkspace"] = {min=0, max=0, signature="Manager:GetWorkspace() -> table", args={}},
  ["Tile"] = {min=0, max=0, signature="Manager:Tile() -> boolean", args={}},
 },
 ["Module"] = {
  ["ContrastRatio"] = {min=2, max=2, signature="Module.ContrastRatio(a: Color3, b: Color3) -> number", args={{name="a", types={"Color3"}, optional=false},{name="b", types={"Color3"}, optional=false}}},
  ["CreateSignal"] = {min=0, max=0, signature="Module.CreateSignal() -> Signal", args={}},
  ["DecodeConfig"] = {min=1, max=1, signature="Module.DecodeConfig(json: string) -> any,string?", args={{name="json", types={"string"}, optional=false}}},
  ["DecodeLayout"] = {min=1, max=1, signature="Module.DecodeLayout(json: string) -> table?,string?", args={{name="json", types={"string"}, optional=false}}},
  ["EncodeConfig"] = {min=1, max=1, signature="Module.EncodeConfig(value: any) -> string?,string?", args={{name="value", types={}, optional=false}}},
  ["EncodeLayout"] = {min=1, max=1, signature="Module.EncodeLayout(data: table) -> string?,string?", args={{name="data", types={"table"}, optional=false}}},
  ["GetEnvironmentCapabilities"] = {min=0, max=0, signature="Module.GetEnvironmentCapabilities() -> table", args={}},
  ["IsIdentifier"] = {min=1, max=1, signature="Module.IsIdentifier(value: any) -> boolean", args={{name="value", types={}, optional=false}}},
  ["PlayIntro"] = {min=0, max=1, signature="Module.PlayIntro(options?: table) -> boolean,string?", args={{name="options", types={"table"}, optional=true}}},
  ["RegisterComponent"] = {min=2, max=2, signature="Module:RegisterComponent(name: string, builder: function) -> any", args={{name="name", types={"string"}, optional=false},{name="builder", types={"function"}, optional=false}}},
  ["ValidateLayout"] = {min=1, max=1, signature="Module.ValidateLayout(data: table) -> table?,string?", args={{name="data", types={"table"}, optional=false}}},
  ["new"] = {min=0, max=1, signature="Module.new(options?: WindowOptions) -> UI", args={{name="options", types={"table"}, optional=true}}},
  ["newManager"] = {min=0, max=1, signature="Module.newManager(options?: ManagerOptions) -> Manager", args={{name="options", types={"table"}, optional=true}}},
 },
 ["MultiSelectControl"] = {
  ["Clear"] = {min=0, max=1, signature="MultiSelectControl:Clear(silent?: boolean) -> MultiSelectControl", args={{name="silent", types={"boolean"}, optional=true}}},
  ["Close"] = {min=0, max=0, signature="MultiSelectControl:Close() -> MultiSelectControl", args={}},
  ["Get"] = {min=0, max=0, signature="MultiSelectControl:Get() -> table", args={}},
  ["IsOpen"] = {min=0, max=0, signature="MultiSelectControl:IsOpen() -> boolean", args={}},
  ["Open"] = {min=0, max=0, signature="MultiSelectControl:Open() -> MultiSelectControl", args={}},
  ["SelectAll"] = {min=0, max=1, signature="MultiSelectControl:SelectAll(silent?: boolean) -> MultiSelectControl", args={{name="silent", types={"boolean"}, optional=true}}},
  ["Set"] = {min=1, max=2, signature="MultiSelectControl:Set(values: table, silent?: boolean) -> MultiSelectControl", args={{name="values", types={"table"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="MultiSelectControl:SetEnabled(value: boolean) -> MultiSelectControl", args={{name="value", types={"boolean"}, optional=false}}},
  ["SetOptions"] = {min=1, max=2, signature="MultiSelectControl:SetOptions(values: table, silent?: boolean) -> MultiSelectControl", args={{name="values", types={"table"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
 },
 ["NodeCanvas"] = {
 },
 ["Notification"] = {
  ["Dismiss"] = {min=0, max=1, signature="Notification:Dismiss(immediate?: boolean) -> any", args={{name="immediate", types={"boolean"}, optional=true}}},
  ["SetPaused"] = {min=1, max=1, signature="Notification:SetPaused(value: boolean) -> Notification", args={{name="value", types={"boolean"}, optional=false}}},
  ["Update"] = {min=1, max=2, signature="Notification:Update(text: string, newDuration?: number) -> boolean", args={{name="text", types={"string"}, optional=false},{name="newDuration", types={"number"}, optional=true}}},
 },
 ["NumberControl"] = {
  ["Get"] = {min=0, max=0, signature="NumberControl:Get() -> number", args={}},
  ["Set"] = {min=1, max=2, signature="NumberControl:Set(value: number, silent?: boolean) -> NumberControl", args={{name="value", types={"number"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
 },
 ["NumberEditor"] = {
  ["Get"] = {min=0, max=0, signature="NumberEditor:Get() -> number", args={}},
  ["Set"] = {min=1, max=2, signature="NumberEditor:Set(value: number, silent?: boolean) -> NumberEditor", args={{name="value", types={"number"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="NumberEditor:SetEnabled(value: boolean) -> NumberEditor", args={{name="value", types={"boolean"}, optional=false}}},
 },
 ["Panel"] = {
  ["ActionToolbar"] = {min=1, max=2, signature="Panel:ActionToolbar(actions: MenuEntries, options?: table) -> ToolbarController", args={{name="actions", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["Badge"] = {min=1, max=2, signature="Panel:Badge(text: string, kind?: string) -> TextLabel", args={{name="text", types={"string"}, optional=false},{name="kind", types={"string"}, optional=true}}},
  ["Button"] = {min=1, max=4, signature="Panel:Button(text: string, callback?: function, style?: ButtonStyleOrString, icon?: string) -> TextButton,WidgetStyle?", args={{name="text", types={"string"}, optional=false},{name="callback", types={"function"}, optional=true},{name="style", types={"table","string"}, optional=true},{name="icon", types={"string"}, optional=true}}},
  ["ButtonGroup"] = {min=1, max=2, signature="Panel:ButtonGroup(actions: table, options?: table) -> TextButton[]", args={{name="actions", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["Chart"] = {min=1, max=2, signature="Panel:Chart(title: string, options?: table) -> Chart", args={{name="title", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["Checkbox"] = {min=1, max=4, signature="Panel:Checkbox(text: string, default?: any, callback?: function, config?: table) -> CheckboxControl", args={{name="text", types={"string"}, optional=false},{name="default", types={}, optional=true},{name="callback", types={"function"}, optional=true},{name="config", types={"table"}, optional=true}}},
  ["ColorPicker"] = {min=2, max=4, signature="Panel:ColorPicker(text: string, default: Color3, callback?: function, options?: table) -> ColorControl", args={{name="text", types={"string"}, optional=false},{name="default", types={"Color3"}, optional=false},{name="callback", types={"function"}, optional=true},{name="options", types={"table"}, optional=true}}},
  ["ComboBox"] = {min=2, max=5, signature="Panel:ComboBox(text: string, options: table, default?: string, callback?: function, config?: table) -> ComboBoxControl", args={{name="text", types={"string"}, optional=false},{name="options", types={"table"}, optional=false},{name="default", types={"string"}, optional=true},{name="callback", types={"function"}, optional=true},{name="config", types={"table"}, optional=true}}},
  ["Component"] = {min=1, max=3, signature="Panel:Component(name: string, props?: table, options?: table) -> Component", args={{name="name", types={"string"}, optional=false},{name="props", types={"table"}, optional=true},{name="options", types={"table"}, optional=true}}},
  ["DataTable"] = {min=2, max=3, signature="Panel:DataTable(columns: table, rows: table, options?: table) -> DataTableControl", args={{name="columns", types={"table"}, optional=false},{name="rows", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["Destroy"] = {min=0, max=0, signature="Panel:Destroy() -> any", args={}},
  ["Detach"] = {min=0, max=4, signature="Panel:Detach(x?: number, y?: number, w?: number, h?: number) -> Panel", args={{name="x", types={"number"}, optional=true},{name="y", types={"number"}, optional=true},{name="w", types={"number"}, optional=true},{name="h", types={"number"}, optional=true}}},
  ["Dock"] = {min=0, max=2, signature="Panel:Dock(side?: string, order?: number) -> Panel", args={{name="side", types={"string"}, optional=true},{name="order", types={"number"}, optional=true}}},
  ["DockOutside"] = {min=1, max=2, signature="Panel:DockOutside(edge: string, along?: number) -> Panel", args={{name="edge", types={"string"}, optional=false},{name="along", types={"number"}, optional=true}}},
  ["DockScreen"] = {min=1, max=2, signature="Panel:DockScreen(edge: string, along?: number) -> Panel", args={{name="edge", types={"string"}, optional=false},{name="along", types={"number"}, optional=true}}},
  ["DragNumber"] = {min=4, max=6, signature="Panel:DragNumber(text: string, min: number, max: number, default: number, callback?: function, step?: number) -> NumberEditor", args={{name="text", types={"string"}, optional=false},{name="min", types={"number"}, optional=false},{name="max", types={"number"}, optional=false},{name="default", types={"number"}, optional=false},{name="callback", types={"function"}, optional=true},{name="step", types={"number"}, optional=true}}},
  ["Dropdown"] = {min=2, max=4, signature="Panel:Dropdown(text: string, options: table, default?: any, callback?: function) -> DropdownControl", args={{name="text", types={"string"}, optional=false},{name="options", types={"table"}, optional=false},{name="default", types={}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["Float"] = {min=0, max=4, signature="Panel:Float(x?: number, y?: number, w?: number, h?: number) -> Panel", args={{name="x", types={"number"}, optional=true},{name="y", types={"number"}, optional=true},{name="w", types={"number"}, optional=true},{name="h", types={"number"}, optional=true}}},
  ["Form"] = {min=1, max=2, signature="Panel:Form(schema: table, options?: table) -> Form", args={{name="schema", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["GetContentContainer"] = {min=0, max=0, signature="Panel:GetContentContainer() -> GuiObject", args={}},
  ["GetFrame"] = {min=0, max=0, signature="Panel:GetFrame() -> GuiObject", args={}},
  ["GetHeaderContainer"] = {min=0, max=0, signature="Panel:GetHeaderContainer() -> GuiObject", args={}},
  ["IconButton"] = {min=2, max=4, signature="Panel:IconButton(icon: string, text: string, callback?: function, style?: ButtonStyleOrString) -> TextButton,WidgetStyle?", args={{name="icon", types={"string"}, optional=false},{name="text", types={"string"}, optional=false},{name="callback", types={"function"}, optional=true},{name="style", types={"table","string"}, optional=true}}},
  ["Input"] = {min=1, max=3, signature="Panel:Input(text: string, placeholder?: string, callback?: function) -> TextBox", args={{name="text", types={"string"}, optional=false},{name="placeholder", types={"string"}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["InputNumber"] = {min=4, max=6, signature="Panel:InputNumber(text: string, min: number, max: number, default: number, callback?: function, step?: number) -> NumberEditor", args={{name="text", types={"string"}, optional=false},{name="min", types={"number"}, optional=false},{name="max", types={"number"}, optional=false},{name="default", types={"number"}, optional=false},{name="callback", types={"function"}, optional=true},{name="step", types={"number"}, optional=true}}},
  ["Keybind"] = {min=1, max=3, signature="Panel:Keybind(text: string, default?: EnumItem, callback?: function) -> KeybindControl", args={{name="text", types={"string"}, optional=false},{name="default", types={"EnumItem"}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["Label"] = {min=1, max=1, signature="Panel:Label(text: string) -> TextLabel", args={{name="text", types={"string"}, optional=false}}},
  ["ListBox"] = {min=2, max=5, signature="Panel:ListBox(text: string, items: table, default?: any, callback?: function, options?: table) -> ListBoxControl", args={{name="text", types={"string"}, optional=false},{name="items", types={"table"}, optional=false},{name="default", types={}, optional=true},{name="callback", types={"function"}, optional=true},{name="options", types={"table"}, optional=true}}},
  ["LiveStat"] = {min=2, max=3, signature="Panel:LiveStat(name: string, get: function, interval?: number) -> TextLabel,UpdateJob", args={{name="name", types={"string"}, optional=false},{name="get", types={"function"}, optional=false},{name="interval", types={"number"}, optional=true}}},
  ["MenuBar"] = {min=1, max=1, signature="Panel:MenuBar(menus: MenuEntries) -> ToolbarController", args={{name="menus", types={"table"}, optional=false}}},
  ["MenuButton"] = {min=2, max=3, signature="Panel:MenuButton(text: string, actions: MenuEntries, icon?: string) -> any", args={{name="text", types={"string"}, optional=false},{name="actions", types={"table"}, optional=false},{name="icon", types={"string"}, optional=true}}},
  ["MountNative"] = {min=0, max=1, signature="Panel:MountNative(properties?: table) -> GuiObject", args={{name="properties", types={"table"}, optional=true}}},
  ["MultiSelect"] = {min=2, max=4, signature="Panel:MultiSelect(text: string, options: table, defaults?: table, callback?: function) -> MultiSelectControl", args={{name="text", types={"string"}, optional=false},{name="options", types={"table"}, optional=false},{name="defaults", types={"table"}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["NodeCanvas"] = {min=0, max=1, signature="Panel:NodeCanvas(options?: table) -> NodeCanvas", args={{name="options", types={"table"}, optional=true}}},
  ["PropertyGrid"] = {min=1, max=3, signature="Panel:PropertyGrid(properties: table, callback?: function, options?: table) -> PropertyControl", args={{name="properties", types={"table"}, optional=false},{name="callback", types={"function"}, optional=true},{name="options", types={"table"}, optional=true}}},
  ["RadioGroup"] = {min=2, max=4, signature="Panel:RadioGroup(text: string, options: table, default?: any, callback?: function) -> ChoiceControl", args={{name="text", types={"string"}, optional=false},{name="options", types={"table"}, optional=false},{name="default", types={}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["RangeSlider"] = {min=3, max=6, signature="Panel:RangeSlider(text: string, min: number, max: number, default?: table, callback?: function, step?: number) -> RangeControl", args={{name="text", types={"string"}, optional=false},{name="min", types={"number"}, optional=false},{name="max", types={"number"}, optional=false},{name="default", types={"table"}, optional=true},{name="callback", types={"function"}, optional=true},{name="step", types={"number"}, optional=true}}},
  ["ReturnToWindow"] = {min=0, max=1, signature="Panel:ReturnToWindow(side?: string) -> Panel", args={{name="side", types={"string"}, optional=true}}},
  ["SegmentedControl"] = {min=2, max=4, signature="Panel:SegmentedControl(text: string, options: table, default?: any, callback?: function) -> ChoiceControl", args={{name="text", types={"string"}, optional=false},{name="options", types={"table"}, optional=false},{name="default", types={}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["Separator"] = {min=0, max=0, signature="Panel:Separator() -> any", args={}},
  ["SetChrome"] = {min=1, max=1, signature="Panel:SetChrome(options: table) -> Panel", args={{name="options", types={"table"}, optional=false}}},
  ["SetContextMenu"] = {min=1, max=2, signature="Panel:SetContextMenu(actions: MenuProvider, options?: table) -> ContextMenuHandle", args={{name="actions", types={"table","function"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["SetDragHandle"] = {min=0, max=1, signature="Panel:SetDragHandle(handle?: GuiObject) -> any", args={{name="handle", types={}, optional=true}}},
  ["SetTitle"] = {min=1, max=1, signature="Panel:SetTitle(title: string) -> boolean", args={{name="title", types={"string"}, optional=false}}},
  ["Slider"] = {min=4, max=6, signature="Panel:Slider(text: string, min: number, max: number, default: number, callback?: function, step?: number) -> NumberControl", args={{name="text", types={"string"}, optional=false},{name="min", types={"number"}, optional=false},{name="max", types={"number"}, optional=false},{name="default", types={"number"}, optional=false},{name="callback", types={"function"}, optional=true},{name="step", types={"number"}, optional=true}}},
  ["Split"] = {min=1, max=3, signature="Panel:Split(target: Panel, side?: string, ratio?: number) -> Panel", args={{name="target", types={}, optional=false},{name="side", types={"string"}, optional=true},{name="ratio", types={"number"}, optional=true}}},
  ["StackWith"] = {min=1, max=1, signature="Panel:StackWith(target: Panel) -> Panel", args={{name="target", types={}, optional=false}}},
  ["Stat"] = {min=2, max=2, signature="Panel:Stat(name: string, get: function) -> TextLabel", args={{name="name", types={"string"}, optional=false},{name="get", types={"function"}, optional=false}}},
  ["Toggle"] = {min=1, max=3, signature="Panel:Toggle(text: string, default?: boolean, callback?: function) -> BooleanControl", args={{name="text", types={"string"}, optional=false},{name="default", types={"boolean"}, optional=true},{name="callback", types={"function"}, optional=true}}},
  ["Toolbar"] = {min=1, max=2, signature="Panel:Toolbar(actions: MenuEntries, options?: table) -> Frame,ToolbarController", args={{name="actions", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["TreeView"] = {min=1, max=3, signature="Panel:TreeView(nodes: table, callback?: function, options?: table) -> TreeControl", args={{name="nodes", types={"table"}, optional=false},{name="callback", types={"function"}, optional=true},{name="options", types={"table"}, optional=true}}},
  ["UseStandardContent"] = {min=0, max=0, signature="Panel:UseStandardContent() -> Panel", args={}},
  ["VirtualList"] = {min=1, max=2, signature="Panel:VirtualList(items: table, options?: table) -> VirtualListControl", args={{name="items", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
 },
 ["Popup"] = {
 },
 ["PropertyControl"] = {
  ["Get"] = {min=1, max=1, signature="PropertyControl:Get(id: string) -> any", args={{name="id", types={"string"}, optional=false}}},
  ["GetValues"] = {min=0, max=0, signature="PropertyControl:GetValues() -> table", args={}},
  ["Set"] = {min=2, max=3, signature="PropertyControl:Set(id: string, value: any, silent?: boolean) -> any", args={{name="id", types={"string"}, optional=false},{name="value", types={}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetValues"] = {min=1, max=2, signature="PropertyControl:SetValues(values: table, silent?: boolean) -> PropertyControl", args={{name="values", types={"table"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
 },
 ["RangeControl"] = {
  ["Get"] = {min=0, max=0, signature="RangeControl:Get() -> number,number", args={}},
  ["Set"] = {min=2, max=3, signature="RangeControl:Set(low: number, high: number, silent?: boolean) -> RangeControl", args={{name="low", types={"number"}, optional=false},{name="high", types={"number"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=1, max=1, signature="RangeControl:SetEnabled(value: boolean) -> RangeControl", args={{name="value", types={"boolean"}, optional=false}}},
 },
 ["ResponsiveLayout"] = {
 },
 ["Scope"] = {
 },
 ["Signal"] = {
 },
 ["StateStore"] = {
 },
 ["Tab"] = {
  ["Destroy"] = {min=0, max=0, signature="Tab:Destroy() -> boolean", args={}},
  ["Dock"] = {min=1, max=2, signature="Tab:Dock(title: string, options?: DockOptions) -> Panel", args={{name="title", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["GetPanel"] = {min=1, max=1, signature="Tab:GetPanel(id: string) -> Panel?", args={{name="id", types={"string"}, optional=false}}},
  ["Section"] = {min=1, max=2, signature="Tab:Section(title: string, options?: DockOptions) -> Panel", args={{name="title", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["SetIcon"] = {min=1, max=1, signature="Tab:SetIcon(name: string) -> Tab", args={{name="name", types={"string"}, optional=false}}},
  ["SetPinned"] = {min=1, max=1, signature="Tab:SetPinned(value: boolean) -> Tab", args={{name="value", types={"boolean"}, optional=false}}},
  ["SubTab"] = {min=1, max=3, signature="Tab:SubTab(name: string, options?: TabOptionsOrBoolean, icon?: string) -> Tab", args={{name="name", types={"string"}, optional=false},{name="options", types={"table","boolean"}, optional=true},{name="icon", types={"string"}, optional=true}}},
 },
 ["TabGroup"] = {
  ["GetSubTab"] = {min=1, max=1, signature="TabGroup:GetSubTab(name: string) -> Tab?", args={{name="name", types={"string"}, optional=false}}},
  ["Select"] = {min=1, max=1, signature="TabGroup:Select(name: TabOrString) -> boolean", args={{name="name", types={"table","string"}, optional=false}}},
  ["SetExpanded"] = {min=1, max=1, signature="TabGroup:SetExpanded(value: boolean) -> TabGroup", args={{name="value", types={"boolean"}, optional=false}}},
  ["SubTab"] = {min=1, max=3, signature="TabGroup:SubTab(name: string, options?: TabOptionsOrBoolean, icon?: string) -> Tab", args={{name="name", types={"string"}, optional=false},{name="options", types={"table","boolean"}, optional=true},{name="icon", types={"string"}, optional=true}}},
 },
 ["ToolbarController"] = {
  ["GetChecked"] = {min=1, max=1, signature="ToolbarController:GetChecked(id: any) -> any", args={{name="id", types={}, optional=false}}},
  ["SetActions"] = {min=1, max=1, signature="ToolbarController:SetActions(actions: table) -> ToolbarController", args={{name="actions", types={"table"}, optional=false}}},
  ["SetChecked"] = {min=2, max=3, signature="ToolbarController:SetChecked(id: any, value: boolean, silent?: boolean) -> boolean", args={{name="id", types={}, optional=false},{name="value", types={"boolean"}, optional=false},{name="silent", types={"boolean"}, optional=true}}},
  ["SetEnabled"] = {min=2, max=2, signature="ToolbarController:SetEnabled(id: any, enabled: boolean) -> boolean", args={{name="id", types={}, optional=false},{name="enabled", types={"boolean"}, optional=false}}},
 },
 ["TreeControl"] = {
 },
 ["UI"] = {
  ["ApplyLayout"] = {min=1, max=1, signature="UI:ApplyLayout(data: table) -> boolean,string?", args={{name="data", types={"table"}, optional=false}}},
  ["AuditVisuals"] = {min=0, max=1, signature="UI:AuditVisuals(options?: table) -> table", args={{name="options", types={"table"}, optional=true}}},
  ["BindConfig"] = {min=2, max=3, signature="UI:BindConfig(key: string, control: any, kind?: string) -> any", args={{name="key", types={"string"}, optional=false},{name="control", types={}, optional=false},{name="kind", types={"string"}, optional=true}}},
  ["BindContextMenu"] = {min=2, max=3, signature="UI:BindContextMenu(target: GuiObject, actions: MenuProvider, options?: table) -> ContextMenuHandle", args={{name="target", types={}, optional=false},{name="actions", types={"table","function"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["Center"] = {min=0, max=0, signature="UI:Center() -> any", args={}},
  ["CheckVersion"] = {min=1, max=2, signature="UI:CheckVersion(latest: VersionProvider, notify?: boolean) -> boolean,string", args={{name="latest", types={"string","function"}, optional=false},{name="notify", types={"boolean"}, optional=true}}},
  ["CheckVersionInfo"] = {min=1, max=2, signature="UI:CheckVersionInfo(latest: VersionProvider, notify?: boolean) -> boolean,any", args={{name="latest", types={"string","function"}, optional=false},{name="notify", types={"boolean"}, optional=true}}},
  ["ClearNotifications"] = {min=0, max=0, signature="UI:ClearNotifications() -> number", args={}},
  ["Close"] = {min=0, max=0, signature="UI:Close() -> boolean", args={}},
  ["ClosePopup"] = {min=0, max=1, signature="UI:ClosePopup(reason?: string) -> any", args={{name="reason", types={"string"}, optional=true}}},
  ["ContextMenu"] = {min=2, max=3, signature="UI:ContextMenu(target: GuiObject, actions: MenuProvider, options?: table) -> function,ContextMenuHandle", args={{name="target", types={}, optional=false},{name="actions", types={"table","function"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["ContrastRatio"] = {min=2, max=2, signature="Module.ContrastRatio(a: Color3, b: Color3) -> number", args={{name="a", types={"Color3"}, optional=false},{name="b", types={"Color3"}, optional=false}}},
  ["CopyConfig"] = {min=0, max=0, signature="UI:CopyConfig() -> boolean,string?", args={}},
  ["CopyToClipboard"] = {min=1, max=1, signature="UI:CopyToClipboard(text: string) -> boolean,string?", args={{name="text", types={"string"}, optional=false}}},
  ["CreateDrawList"] = {min=1, max=2, signature="UI:CreateDrawList(parent: GuiObject, options?: table) -> DrawList", args={{name="parent", types={}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["CreateNative"] = {min=2, max=4, signature="UI:CreateNative(class: string, parent: Instance, properties?: table, styleRole?: string) -> Instance", args={{name="class", types={"string"}, optional=false},{name="parent", types={}, optional=false},{name="properties", types={"table"}, optional=true},{name="styleRole", types={"string"}, optional=true}}},
  ["CreateSignal"] = {min=0, max=0, signature="Module.CreateSignal() -> Signal", args={}},
  ["CreateState"] = {min=0, max=2, signature="UI:CreateState(initial?: table, name?: string) -> StateStore", args={{name="initial", types={"table"}, optional=true},{name="name", types={"string"}, optional=true}}},
  ["CreateWindow"] = {min=1, max=1, signature="UI:CreateWindow(options: CustomWindowOptions) -> Panel", args={{name="options", types={"table"}, optional=false}}},
  ["DecodeConfig"] = {min=1, max=1, signature="Module.DecodeConfig(json: string) -> any,string?", args={{name="json", types={"string"}, optional=false}}},
  ["DecodeLayout"] = {min=1, max=1, signature="Module.DecodeLayout(json: string) -> table?,string?", args={{name="json", types={"string"}, optional=false}}},
  ["Dock"] = {min=1, max=2, signature="UI:Dock(title: string, options?: DockOptions) -> Panel", args={{name="title", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["EnablePersistence"] = {min=0, max=1, signature="UI:EnablePersistence(options?: PersistenceOptions) -> UIOrFalse,string?", args={{name="options", types={"table"}, optional=true}}},
  ["EncodeConfig"] = {min=1, max=1, signature="Module.EncodeConfig(value: any) -> string?,string?", args={{name="value", types={}, optional=false}}},
  ["EncodeLayout"] = {min=1, max=1, signature="Module.EncodeLayout(data: table) -> string?,string?", args={{name="data", types={"table"}, optional=false}}},
  ["ExcludeConfig"] = {min=1, max=1, signature="UI:ExcludeConfig(control: any) -> any", args={{name="control", types={}, optional=false}}},
  ["ExportConfig"] = {min=0, max=0, signature="UI:ExportConfig() -> string?,string?", args={}},
  ["ExportLayout"] = {min=0, max=0, signature="UI:ExportLayout() -> string?,string?", args={}},
  ["FinishMotion"] = {min=0, max=1, signature="UI:FinishMotion(kind?: string) -> UI", args={{name="kind", types={"string"}, optional=true}}},
  ["GetAppearance"] = {min=0, max=0, signature="UI:GetAppearance() -> table", args={}},
  ["GetButtonWidthMode"] = {min=0, max=0, signature="UI:GetButtonWidthMode() -> string", args={}},
  ["GetCapabilities"] = {min=0, max=0, signature="UI:GetCapabilities() -> table", args={}},
  ["GetConfig"] = {min=1, max=2, signature="UI:GetConfig(key: string, default?: any) -> any", args={{name="key", types={"string"}, optional=false},{name="default", types={}, optional=true}}},
  ["GetEnvironmentCapabilities"] = {min=0, max=0, signature="Module.GetEnvironmentCapabilities() -> table", args={}},
  ["GetLayout"] = {min=0, max=0, signature="UI:GetLayout() -> table", args={}},
  ["GetMotionOptions"] = {min=0, max=0, signature="UI:GetMotionOptions() -> table", args={}},
  ["GetNotifications"] = {min=0, max=0, signature="UI:GetNotifications() -> Notification[]", args={}},
  ["GetPanel"] = {min=1, max=2, signature="UI:GetPanel(id: string, tabName?: string) -> Panel?", args={{name="id", types={"string"}, optional=false},{name="tabName", types={"string"}, optional=true}}},
  ["GetState"] = {min=1, max=1, signature="UI:GetState(name: string) -> StateStore?", args={{name="name", types={"string"}, optional=false}}},
  ["GetStorageStatus"] = {min=0, max=0, signature="UI:GetStorageStatus() -> StorageStatus", args={}},
  ["GetTab"] = {min=1, max=1, signature="UI:GetTab(name: string) -> Tab?", args={{name="name", types={"string"}, optional=false}}},
  ["GetTabGroup"] = {min=1, max=1, signature="UI:GetTabGroup(name: string) -> TabGroup?", args={{name="name", types={"string"}, optional=false}}},
  ["GetThemes"] = {min=0, max=0, signature="UI:GetThemes() -> string[]", args={}},
  ["GetVersion"] = {min=0, max=0, signature="UI:GetVersion() -> string", args={}},
  ["GetWindowRect"] = {min=0, max=0, signature="UI:GetWindowRect() -> WindowRect", args={}},
  ["ImportConfig"] = {min=1, max=2, signature="UI:ImportConfig(json: string, options?: LoadOptions) -> boolean,any", args={{name="json", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["ImportLayout"] = {min=1, max=1, signature="UI:ImportLayout(json: string) -> boolean,string?", args={{name="json", types={"string"}, optional=false}}},
  ["IsIdentifier"] = {min=1, max=1, signature="Module.IsIdentifier(value: any) -> boolean", args={{name="value", types={}, optional=false}}},
  ["IsMaximized"] = {min=0, max=0, signature="UI:IsMaximized() -> boolean", args={}},
  ["ListProfiles"] = {min=0, max=0, signature="UI:ListProfiles() -> string[]", args={}},
  ["Load"] = {min=0, max=2, signature="UI:Load(profile?: string, options?: LoadOptions) -> boolean,any", args={{name="profile", types={"string"}, optional=true},{name="options", types={"table"}, optional=true}}},
  ["Maximize"] = {min=0, max=0, signature="UI:Maximize() -> boolean", args={}},
  ["MenuBar"] = {min=1, max=1, signature="UI:MenuBar(menus: MenuEntries) -> ToolbarController", args={{name="menus", types={"table"}, optional=false}}},
  ["Minimize"] = {min=0, max=0, signature="UI:Minimize() -> boolean", args={}},
  ["Modal"] = {min=2, max=3, signature="UI:Modal(title: string, message: string, actions?: table) -> function", args={{name="title", types={"string"}, optional=false},{name="message", types={"string"}, optional=false},{name="actions", types={"table"}, optional=true}}},
  ["Notify"] = {min=1, max=3, signature="UI:Notify(message: NotificationMessage, seconds?: number, extra?: NotificationOptions) -> Notification?", args={{name="message", types={"string","table"}, optional=false},{name="seconds", types={"number"}, optional=true},{name="extra", types={"table"}, optional=true}}},
  ["OnUnload"] = {min=1, max=1, signature="UI:OnUnload(callback: function) -> any", args={{name="callback", types={"function"}, optional=false}}},
  ["OpenPerformanceWindow"] = {min=0, max=0, signature="UI:OpenPerformanceWindow() -> any", args={}},
  ["OpenPlayerBrowser"] = {min=0, max=1, signature="UI:OpenPlayerBrowser(options?: table) -> any", args={{name="options", types={"table"}, optional=true}}},
  ["OpenPopup"] = {min=2, max=3, signature="UI:OpenPopup(anchor: GuiObject, entries: MenuEntries, options?: table) -> Popup", args={{name="anchor", types={}, optional=false},{name="entries", types={"table"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["PlayIntro"] = {min=0, max=1, signature="Module.PlayIntro(options?: table) -> boolean,string?", args={{name="options", types={"table"}, optional=true}}},
  ["RegisterCommand"] = {min=3, max=4, signature="UI:RegisterCommand(id: string, title: string, callback: function, keywords?: string) -> any", args={{name="id", types={"string"}, optional=false},{name="title", types={"string"}, optional=false},{name="callback", types={"function"}, optional=false},{name="keywords", types={"string"}, optional=true}}},
  ["RegisterComponent"] = {min=2, max=2, signature="UI:RegisterComponent(name: string, builder: function) -> any", args={{name="name", types={"string"}, optional=false},{name="builder", types={"function"}, optional=false}}},
  ["RestoreWindow"] = {min=0, max=0, signature="UI:RestoreWindow() -> boolean", args={}},
  ["Save"] = {min=0, max=1, signature="UI:Save(profile?: string) -> boolean,string", args={{name="profile", types={"string"}, optional=true}}},
  ["ScheduleUpdate"] = {min=2, max=3, signature="UI:ScheduleUpdate(interval: number, callback: function, options?: table) -> UpdateJob", args={{name="interval", types={"number"}, optional=false},{name="callback", types={"function"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["Section"] = {min=1, max=2, signature="UI:Section(title: string, options?: DockOptions) -> Panel", args={{name="title", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["SelectTab"] = {min=1, max=1, signature="UI:SelectTab(tab: TabOrString) -> boolean", args={{name="tab", types={"table","string"}, optional=false}}},
  ["SetAccentColor"] = {min=1, max=1, signature="UI:SetAccentColor(color: Color3) -> boolean", args={{name="color", types={"Color3"}, optional=false}}},
  ["SetAnimations"] = {min=1, max=1, signature="UI:SetAnimations(enabled: boolean) -> any", args={{name="enabled", types={"boolean"}, optional=false}}},
  ["SetAppearance"] = {min=1, max=1, signature="UI:SetAppearance(value: AppearanceOrString) -> boolean,string?", args={{name="value", types={"table","string"}, optional=false}}},
  ["SetAutoSave"] = {min=1, max=1, signature="UI:SetAutoSave(enabled: boolean) -> boolean", args={{name="enabled", types={"boolean"}, optional=false}}},
  ["SetButtonWidthMode"] = {min=1, max=1, signature="UI:SetButtonWidthMode(mode: string) -> boolean,string?", args={{name="mode", types={"string"}, optional=false}}},
  ["SetConfig"] = {min=2, max=2, signature="UI:SetConfig(key: string, value: any) -> boolean,string?", args={{name="key", types={"string"}, optional=false},{name="value", types={}, optional=false}}},
  ["SetIconSize"] = {min=1, max=1, signature="UI:SetIconSize(n: number) -> any", args={{name="n", types={"number"}, optional=false}}},
  ["SetIconsEnabled"] = {min=1, max=1, signature="UI:SetIconsEnabled(enabled: boolean) -> any", args={{name="enabled", types={"boolean"}, optional=false}}},
  ["SetLocked"] = {min=1, max=1, signature="UI:SetLocked(value: boolean) -> any", args={{name="value", types={"boolean"}, optional=false}}},
  ["SetMotionEffect"] = {min=2, max=2, signature="UI:SetMotionEffect(kind: string, settings: table) -> any", args={{name="kind", types={"string"}, optional=false},{name="settings", types={"table"}, optional=false}}},
  ["SetMotionOptions"] = {min=1, max=1, signature="UI:SetMotionOptions(patch: table) -> any", args={{name="patch", types={"table"}, optional=false}}},
  ["SetMotionProfile"] = {min=1, max=1, signature="UI:SetMotionProfile(name: string) -> boolean,string?", args={{name="name", types={"string"}, optional=false}}},
  ["SetTheme"] = {min=1, max=1, signature="UI:SetTheme(name: string) -> boolean", args={{name="name", types={"string"}, optional=false}}},
  ["SetTitle"] = {min=1, max=1, signature="UI:SetTitle(title: string) -> UI", args={{name="title", types={"string"}, optional=false}}},
  ["SetUpdateBudget"] = {min=2, max=2, signature="UI:SetUpdateBudget(maxJobs: number, maxMs: number) -> any", args={{name="maxJobs", types={"number"}, optional=false},{name="maxMs", types={"number"}, optional=false}}},
  ["SetVisible"] = {min=1, max=1, signature="UI:SetVisible(value: boolean) -> any", args={{name="value", types={"boolean"}, optional=false}}},
  ["SetVisualPriority"] = {min=1, max=2, signature="UI:SetVisualPriority(enabled: boolean, order?: number) -> boolean", args={{name="enabled", types={"boolean"}, optional=false},{name="order", types={"number"}, optional=true}}},
  ["SetWindowPosition"] = {min=2, max=2, signature="UI:SetWindowPosition(x: number, y: number) -> UI", args={{name="x", types={"number"}, optional=false},{name="y", types={"number"}, optional=false}}},
  ["SetWindowSize"] = {min=2, max=2, signature="UI:SetWindowSize(width: number, height: number) -> UI", args={{name="width", types={"number"}, optional=false},{name="height", types={"number"}, optional=false}}},
  ["Supports"] = {min=1, max=1, signature="UI:Supports(feature: string) -> boolean", args={{name="feature", types={"string"}, optional=false}}},
  ["Tab"] = {min=1, max=3, signature="UI:Tab(name: string, options?: TabOptionsOrBoolean, icon?: string) -> Tab", args={{name="name", types={"string"}, optional=false},{name="options", types={"table","boolean"}, optional=true},{name="icon", types={"string"}, optional=true}}},
  ["TabGroup"] = {min=1, max=2, signature="UI:TabGroup(name: string, options?: GroupOptions) -> TabGroup", args={{name="name", types={"string"}, optional=false},{name="options", types={"table"}, optional=true}}},
  ["ToggleMaximized"] = {min=0, max=0, signature="UI:ToggleMaximized() -> boolean", args={}},
  ["Tooltip"] = {min=2, max=2, signature="UI:Tooltip(target: GuiObject, text: string) -> any", args={{name="target", types={}, optional=false},{name="text", types={"string"}, optional=false}}},
  ["Unload"] = {min=0, max=0, signature="UI:Unload() -> boolean", args={}},
  ["ValidateInvariants"] = {min=0, max=0, signature="UI:ValidateInvariants() -> boolean,table", args={}},
  ["ValidateLayout"] = {min=1, max=1, signature="Module.ValidateLayout(data: table) -> table?,string?", args={{name="data", types={"table"}, optional=false}}},
 },
 ["UpdateJob"] = {
 },
 ["VirtualListControl"] = {
 },
 ["WidgetStyle"] = {
 },
}
local kind = typeof or type
function Validation.CheckVersion(library)
 if type(library) ~= "table" then return false, "Expected NExisUI module table" end
 if library.VERSION ~= Validation.Version then
  return false, "Expected NExisUI "..Validation.Version.."; got "..tostring(library.VERSION)
 end
 return true
end
function Validation.CheckCall(className, method, ...)
 local class = contracts[className]
 if not class then return false, "Unknown receiver class: "..tostring(className) end
 local spec = class[method]
 if not spec then return false, "No reviewed contract for "..tostring(className)..":"..tostring(method).."; consult api.json" end
 local count = select("#", ...)
 if count < spec.min or count > spec.max then
  return false, "Expected "..spec.min..".."..spec.max.." arguments; got "..count..". "..spec.signature
 end
 for i=1,count do
  local value=select(i,...)
  local parameter=spec.args[i]
  if #parameter.types>0 and not (parameter.optional and value==nil) then
   local observed=kind(value);local match=false
   for _,expected in ipairs(parameter.types) do if expected==observed then match=true;break end end
   if not match then
    return false, "Argument "..i.." ("..parameter.name..") expects "..table.concat(parameter.types," or ").."; got "..observed..". "..spec.signature
   end
  end
 end
 return true
end
function Validation.AssertCall(className, method, ...)
 local ok, err = Validation.CheckCall(className, method, ...)
 if not ok then error(err, 2) end
 return true
end
function Validation.CheckReceiver(receiver, className, method)
 if not contracts[className] or not contracts[className][method] then
  return false, "No reviewed contract for receiver/method"
 end
 local ok, member = pcall(function() return receiver[method] end)
 if not ok or type(member) ~= "function" then
  return false, "Receiver does not expose "..tostring(method)
 end
 return true
end
return Validation
