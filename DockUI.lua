-- DockUI v0.5.0 | Original client-side Roblox Studio UI
-- Place this ModuleScript in ReplicatedStorage; require from a LocalScript.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local DockUI, Tab, Panel = {}, {}, {}
DockUI.__index, Tab.__index, Panel.__index = DockUI, Tab, Panel

local P = {
	Graphite = { background="#111316", toolbar="#191C20", panel="#202429", field="#171A1E",
		border="#373D45", text="#E7EAEE", muted="#9AA3AE", accent="#81B4FB", ink="#101820", good="#80C7A3" },
	Mono = { background="#111111", toolbar="#191919", panel="#222222", field="#171717",
		border="#3C3C3C", text="#EEEEEE", muted="#AAAAAA", accent="#D4D4D4", ink="#151515", good="#A4C7B0" },
	Light = { background="#E7EAEE", toolbar="#F9FAFB", panel="#FFFFFF", field="#EFF1F4",
		border="#CCD2DA", text="#20262E", muted="#5A6674", accent="#3069AE", ink="#FFFFFF", good="#247854" },
}

local SIDES = {"left", "center", "right", "bottom"}
local SIDE_SET = {left=true, center=true, right=true, bottom=true, top=true, floating=true}
local HEADER, GAP, PAD = 32, 8, 9
local function offset(x,y) return UDim2.fromOffset(x,y) end
local function size(x,y) return UDim2.new(1,x,0,y) end
local function make(class, props, parent)
	local obj = Instance.new(class)
	if obj:IsA("GuiObject") then obj.BorderSizePixel = 0 end
	for key, value in pairs(props or {}) do obj[key] = value end
	obj.Parent = parent
	return obj
end
local function finite(value, fallback)
	if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return fallback end
	return value
end
local function call(callback, ...)
	if type(callback) ~= "function" then return end
	local ok, err = pcall(callback, ...)
	if not ok then warn("[DockUI] " .. tostring(err)) end
end
local function pointer(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end
local function starts(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function validSide(side, fallback)
	return SIDE_SET[side] and side or fallback or "center"
end
local function list(parent, gap, direction)
	return make("UIListLayout", {Padding=UDim.new(0,gap), FillDirection=direction or Enum.FillDirection.Vertical,
		SortOrder=Enum.SortOrder.LayoutOrder}, parent)
end
local function inset(parent,padding)
	local d = UDim.new(0,padding)
	make("UIPadding",{PaddingLeft=d,PaddingRight=d,PaddingTop=d,PaddingBottom=d},parent)
end
local function keyName(key)
	return key == Enum.KeyCode.Unknown and "None" or key.Name
end

-- Every color is bound to a semantic token, per UI instance.
function DockUI:_paint(obj, property, token)
	local entries = self.colors[obj]
	if not entries then
		entries = {}
		self.colors[obj] = entries
	end
	entries[property] = token
	obj[property] = self.palette[token]
end
function DockUI:_frame(parent, props, token)
	local obj = make("Frame",props,parent)
	if token then self:_paint(obj,"BackgroundColor3",token) end
	return obj
end
function DockUI:_stroke(obj, token)
	local line = make("UIStroke",{Thickness=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border},obj)
	self:_paint(line,"Color",token or "border")
	return line
end
function DockUI:_text(parent, text, props, token)
	local obj = make("TextLabel",{
		BackgroundTransparency=1, Text=tostring(text), TextSize=14,
		Font=Enum.Font.BuilderSans, TextXAlignment=Enum.TextXAlignment.Left,
		TextTruncate=Enum.TextTruncate.AtEnd,
	},parent)
	for k,v in pairs(props or {}) do obj[k]=v end
	self:_paint(obj,"TextColor3",token or "text")
	return obj
end
function DockUI:_button(parent, text, props, token)
	local obj = make("TextButton",{Text=tostring(text), TextSize=14, Font=Enum.Font.BuilderSansMedium,
		AutoButtonColor=true, BackgroundTransparency=0, TextTruncate=Enum.TextTruncate.AtEnd},parent)
	for k,v in pairs(props or {}) do obj[k]=v end
	self:_paint(obj,"BackgroundColor3",token or "field")
	self:_paint(obj,"TextColor3",token == "accent" and "ink" or "text")
	return obj
end
function DockUI:_scroll(parent, props)
	local obj = make("ScrollingFrame", {
		BackgroundTransparency=1, CanvasSize=UDim2.new(), ScrollBarThickness=4,
		ScrollingDirection=Enum.ScrollingDirection.Y, ClipsDescendants=true,
	},parent)
	for k,v in pairs(props or {}) do obj[k]=v end
	self:_paint(obj,"ScrollBarImageColor3","border")
	return obj
end
function DockUI:_connect(signal, fn)
	local connection = signal:Connect(fn)
	table.insert(self.connections, connection)
	return connection
end
function DockUI:SetTheme(name)
	local definition = P[name]
	if not definition then return false end
	self.theme = name
	self.palette = {}
	for token, value in pairs(definition) do self.palette[token] = Color3.fromHex(value) end
	for obj, entries in pairs(self.colors) do
		if obj.Parent then
			for prop, token in pairs(entries) do obj[prop] = self.palette[token] end
		else
			self.colors[obj] = nil
		end
	end
	return true
end
function DockUI:_begin(input, onMove, onEnd)
	if self.gesture or not starts(input) then return false end
	self.gesture = {input=input, start=pointer(input), move=onMove, finish=onEnd}
	return true
end
function DockUI:_raise(panel)
	self.floatOrder = self.floatOrder + 1
	panel.frame.ZIndex = self.floatOrder
end
function DockUI:_cancelGesture()
	local g = self.gesture
	if not g then return end
	self.gesture = nil
	call(g.finish, g.last or g.start, true)
end

-- Window/toolbars -------------------------------------------------------------
function DockUI.new(options)
	options = options or {}
	local player = Players.LocalPlayer
	assert(player,"DockUI.new must be called on the client")
	local parent = options.parent or player:WaitForChild("PlayerGui")
	local name = options.name or "DockUI"
	local existing = parent:FindFirstChild(name)
	if existing then existing:Destroy() end
	local self = setmetatable({
		name=name, title=tostring(options.title or "DockUI"), connections={}, colors={},
		tabs={}, byTab={}, bindings={}, stats={}, unloadCallbacks={}, floatOrder=12, fps=0,
		locked=false, visible=true, unloaded=false, requestedSize=options.size or Vector2.new(1020,660),
		minimizeKey=options.minimizeKey or Enum.KeyCode.RightShift,
	},DockUI)
	self:SetTheme(P[options.theme] and options.theme or "Graphite")
	self.gui = make("ScreenGui",{Name=name,ResetOnSpawn=false,IgnoreGuiInset=false,DisplayOrder=20,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling},parent)
	self.root = self:_frame(self.gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
	self.main = self:_frame(self.root,{Active=true,ClipsDescendants=true},"background")
	self:_stroke(self.main)
	local bar=self:_frame(self.main,{Size=size(0,38),Active=true},"toolbar")
	self.titleBar=self:_button(bar,self.title,{Position=offset(0,0),Size=size(-116,38),
		BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextSize=16,Font=Enum.Font.BuilderSansBold})
	inset(self.titleBar,10)
	local lock=self:_button(bar,"Lock",{Position=UDim2.new(1,-116,0,4),Size=offset(62,30)})
	local hide=self:_button(bar,"—",{Position=UDim2.new(1,-50,0,4),Size=offset(46,30)})
	lock.Activated:Connect(function() self:SetLocked(not self.locked) end)
	hide.Activated:Connect(function() self:SetVisible(false) end)
	self.lockButton=lock
	self.tabList=self:_scroll(self.main,{Position=offset(0,39),Size=size(0,38),
		ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=2})
	local strip=list(self.tabList,4,Enum.FillDirection.Horizontal)
	inset(self.tabList,4)
	strip:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		self.tabList.CanvasSize=offset(strip.AbsoluteContentSize.X+8,0)
	end)
	self.workspace=self:_frame(self.main,{Position=offset(8,82),Size=UDim2.new(1,-16,1,-112),
		BackgroundTransparency=1,ClipsDescendants=true})
	local footer=self:_frame(self.main,{Position=UDim2.new(0,0,1,-25),Size=size(0,25)},"toolbar")
	self.status=self:_text(footer,"", {Position=offset(9,0),Size=size(-40,25),TextSize=12},"muted")
	self.resizeGrip=self:_button(footer,"╱",{Position=UDim2.new(1,-27,0,0),Size=offset(27,25)})
	self.restore=self:_button(self.root,self.title,{AnchorPoint=Vector2.new(1,0),
		Position=UDim2.new(1,-12,0,12),Size=offset(130,34),Visible=false},"accent")
	self.restore.Activated:Connect(function() self:SetVisible(true) end)
	self.toasts=self:_frame(self.root,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-12,1,-12),
		Size=UDim2.new(0.85,0,0,180),BackgroundTransparency=1,ZIndex=100})
	make("UISizeConstraint",{MaxSize=Vector2.new(310,180)},self.toasts)
	local toastList=list(self.toasts,5)
	toastList.VerticalAlignment=Enum.VerticalAlignment.Bottom

	self.titleBar.InputBegan:Connect(function(input)
		if self.locked then return end
		local start=self.main.Position
		self:_begin(input,function(_,delta)
			if self.locked then return end
			self:_moveWindow(start.X.Offset+delta.X,start.Y.Offset+delta.Y)
		end)
	end)
	self.resizeGrip.InputBegan:Connect(function(input)
		if self.locked then return end
		local w,h=self.main.AbsoluteSize.X,self.main.AbsoluteSize.Y
		self:_begin(input,function(_,delta)
			if self.locked then return end
			self.requestedSize=Vector2.new(w+delta.X,h+delta.Y)
			self:_fit(false)
		end)
	end)

	self:_connect(UIS.InputChanged,function(input)
		local g=self.gesture
		if not g then return end
		local mouse=g.input.UserInputType==Enum.UserInputType.MouseButton1
			and input.UserInputType==Enum.UserInputType.MouseMovement
		if not mouse and input~=g.input then return end
		g.last=pointer(input)
		call(g.move,g.last,g.last-g.start)
	end)
	self:_connect(UIS.InputEnded,function(input)
		local g=self.gesture
		if not g then return end
		if input~=g.input and not (g.input.UserInputType==Enum.UserInputType.MouseButton1
			and input.UserInputType==Enum.UserInputType.MouseButton1) then return end
		self.gesture=nil
		call(g.finish,pointer(input),false)
	end)
	self:_connect(UIS.WindowFocusReleased,function() self:_cancelGesture() end)
	self:_connect(UIS.InputBegan,function(input, processed)
		if input.UserInputType~=Enum.UserInputType.Keyboard then return end
		if self.listening then
			local bind=self.listening
			self.listening=nil
			if input.KeyCode~=Enum.KeyCode.Escape then
				bind:Set(input.KeyCode==Enum.KeyCode.Backspace and Enum.KeyCode.Unknown or input.KeyCode)
			else bind:Refresh() end
			return
		end
		if processed or UIS:GetFocusedTextBox() then return end
		if input.KeyCode==self.minimizeKey then self:SetVisible(not self.visible); return end
		for _, bind in ipairs(self.bindings) do
			if bind.button.Parent and bind.key~=Enum.KeyCode.Unknown and bind.key==input.KeyCode then call(bind.callback) end
		end
	end)
	self:_connect(self.root:GetPropertyChangedSignal("AbsoluteSize"),function()
		self:_fit(self.needsCenter==true)
	end)
	self:_connect(self.workspace:GetPropertyChangedSignal("AbsoluteSize"),function()
		for _,tab in ipairs(self.tabs) do tab:RequestLayout() end
	end)
	local frames,elapsed=0,0
	self:_connect(RunService.RenderStepped,function(dt)
		frames=frames+1; elapsed=elapsed+dt
		if elapsed<0.5 then return end
		self.fps=math.floor(frames/elapsed+0.5); frames=0; elapsed=0
		self:_updateStatus()
		for i=#self.stats,1,-1 do
			local stat=self.stats[i]
			if not stat.label.Parent then table.remove(self.stats,i)
			elseif self.visible and stat.panel.tab==self.current and stat.panel.frame.Visible and not stat.panel.collapsed then
				local ok,value=pcall(stat.get)
				stat.label.Text=ok and tostring(value) or "Unavailable"
			end
		end
	end)
	self.gui.Destroying:Connect(function() self:_cleanup() end)
	self.home=self:Tab("Home")
	self.needsCenter=true
	self:_fit(true)
	return self
end
function DockUI:_fit(center)
	if self.unloaded then return end
	local v=self.root.AbsoluteSize
	if v.X<=1 or v.Y<=1 then return end
	local maxW,maxH=math.max(1,v.X-16),math.max(1,v.Y-16)
	local w=math.clamp(finite(self.requestedSize.X,1020),math.min(340,maxW),maxW)
	local h=math.clamp(finite(self.requestedSize.Y,660),math.min(240,maxH),maxH)
	self.main.Size=offset(w,h)
	local pos=self.main.Position
	self:_moveWindow(center and (v.X-w)/2 or pos.X.Offset,center and (v.Y-h)/2 or pos.Y.Offset,w,h)
	self.needsCenter=false
end
function DockUI:_moveWindow(x,y,w,h)
	local v=self.root.AbsoluteSize
	w=w or self.main.AbsoluteSize.X; h=h or self.main.AbsoluteSize.Y
	self.main.Position=offset(math.clamp(x,0,math.max(0,v.X-w)),math.clamp(y,0,math.max(0,v.Y-h)))
end
function DockUI:Center() self:_fit(true) end
function DockUI:SetLocked(value)
	self.locked=value==true
	if self.locked then self:_cancelGesture() end
	self.lockButton.Text=self.locked and "Unlock" or "Lock"
	self:_updateStatus()
end
function DockUI:SetVisible(value)
	self.visible=value==true
	if not self.visible then self:_cancelGesture() end
	self.main.Visible=self.visible
	self.restore.Visible=not self.visible
end
function DockUI:_updateStatus()
	if self.unloaded then return end
	local n=self.current and #self.current.panels or 0
	local text=string.format("%d FPS   |   %d panels   |   %s", self.fps,n,self.locked and "Layout locked" or "Drag headers to dock")
	if self.status.Text~=text then self.status.Text=text end
end
function DockUI:Notify(message,seconds)
	if self.unloaded then return end
	local box=self:_frame(self.toasts,{Size=size(0,44)},"panel")
	self:_stroke(box)
	self:_text(box,message,{Position=offset(9,0),Size=size(-18,44),TextWrapped=true})
	task.delay(math.max(0.1,finite(seconds,3)),function() if box.Parent then
		for _,obj in ipairs(box:GetDescendants()) do self.colors[obj]=nil end
		self.colors[box]=nil
		box:Destroy()
	end end)
end
function DockUI:OnUnload(callback) table.insert(self.unloadCallbacks,callback) end
function DockUI:_cleanup()
	if self.unloaded then return end
	self.unloaded=true; self.gesture=nil; self.listening=nil
	for _,c in ipairs(self.connections) do c:Disconnect() end
	table.clear(self.connections)
	for _,callback in ipairs(self.unloadCallbacks) do task.spawn(call,callback) end
	table.clear(self.unloadCallbacks)
	table.clear(self.colors)
end
function DockUI:Unload()
	if self.unloaded then return end
	self:_cleanup()
	self.gui:Destroy()
end

-- Tabs and docking ------------------------------------------------------------
function DockUI:Tab(name)
	name=tostring(name)
	if self.byTab[name] then return self.byTab[name] end
	local button=self:_button(self.tabList,name,{Size=offset(math.clamp(#name*8+24,78,168),28)})
	local page=self:_frame(self.workspace,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
	local tab=setmetatable({ui=self,name=name,button=button,page=page,panels={},byId={},zones={},hints={},nextSerial=0},Tab)
	tab.floating=self:_frame(page,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=4})
	tab.overlay=self:_frame(page,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=5,Visible=false})
	table.insert(self.tabs,tab)
	self.byTab[name]=tab
	button.Activated:Connect(function() self:SelectTab(tab) end)
	self:SelectTab(self.current or tab)
	return tab
end
function DockUI:SelectTab(tab)
	if type(tab)=="string" then tab=self.byTab[tab] end
	if not tab or tab.ui~=self then return end
	if self.current~=tab then self:_cancelGesture() end
	self.current=tab
	for _,t in ipairs(self.tabs) do
		local active=t==tab
		t.page.Visible=active
		self:_paint(t.button,"BackgroundColor3",active and "accent" or "field")
		self:_paint(t.button,"TextColor3",active and "ink" or "muted")
	end
	tab:_layout()
	self:_updateStatus()
end
function DockUI:Section(title, options) return self.home:Section(title,options) end
function DockUI:Dock(title, options) return self.home:Dock(title,options) end

function Tab:_clampFloat(panel)
	local v=self.page.AbsoluteSize
	if v.X<=1 or v.Y<=1 then return end
	local w=math.clamp(panel.floatW,math.min(210,v.X),v.X)
	local h=math.clamp(panel.floatH,math.min(110,v.Y),v.Y)
	panel.x=math.clamp(panel.x,0,math.max(0,v.X-w))
	panel.y=math.clamp(panel.y,0,math.max(0,v.Y-(panel.collapsed and HEADER or h)))
	panel.frame.Position=offset(panel.x,panel.y)
	panel.frame.Size=offset(w,panel.collapsed and HEADER or h)
end
function Tab:_nextOrder(side)
	local n=0
	for _,p in ipairs(self.panels) do if p.side==side then n=math.max(n,p.order) end end
	return n+1
end
function Tab:Dock(title, options)
	options=options or {}
	if type(options)=="string" then options={side=options} end
	assert(type(options)=="table","Dock options must be a table")
	title=tostring(title)
	local id=tostring(options.id or title)
	assert(id~="_dockTree" and not self.byId[id],"Reserved or duplicate dock ID: "..id)
	local ui=self.ui
	local side=validSide(options.side)
	self.nextSerial=self.nextSerial+1
	local panel=setmetatable({tab=self,ui=ui,id=id,title=title,side=side,
		lastSide=side~="floating" and side or "center",order=self:_nextOrder(side),
		serial=self.nextSerial,x=finite(options.x,48),y=finite(options.y,44),
		floatW=math.max(100,finite(options.width,340)),floatH=math.max(80,finite(options.height,300)),
		maxDockH=math.max(110,finite(options.maxDockHeight,360)),
		minDockH=math.max(HEADER+24,finite(options.minDockHeight,HEADER+24)),
		collapsed=false,items=0},Panel)
	panel.frame=ui:_frame(self.floating,{Name=id,Size=offset(340,300),ClipsDescendants=true,Active=true},"panel")
	ui:_stroke(panel.frame)
	local header=ui:_frame(panel.frame,{Size=size(0,HEADER)},"toolbar")
	panel.header=ui:_button(header,title,{Size=size(-101,HEADER),BackgroundTransparency=1,
		TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.BuilderSansBold})
	inset(panel.header,8)
	panel.pinButton=ui:_button(header,"P",{Position=UDim2.new(1,-99,0,3),Size=offset(30,26),TextSize=13})
	panel.pinButton.Activated:Connect(function() if not ui.locked then panel:SetAutoHide(not panel.autoHidden) end end)
	panel.dockButton=ui:_button(header,"↗",{Position=UDim2.new(1,-66,0,3),Size=offset(30,26),TextSize=15})
	panel.collapse=ui:_button(header,"−",{Position=UDim2.new(1,-33,0,3),Size=offset(30,26),TextSize=16})
	panel.body=ui:_scroll(panel.frame,{Position=offset(0,HEADER),Size=UDim2.new(1,0,1,-HEADER)})
	inset(panel.body,PAD)
	panel.list=list(panel.body,7)
	panel.grip=ui:_button(panel.frame,"╱",{AnchorPoint=Vector2.new(1,1),Position=UDim2.fromScale(1,1),Size=offset(22,20),ZIndex=3})
	panel.list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() panel:_measure() end)
	panel.dockButton.Activated:Connect(function()
		if ui.locked then return end
		if panel.side=="floating" then panel:Dock(panel.lastSide) else panel:Float() end
	end)
	panel.collapse.Activated:Connect(function() panel:SetCollapsed(not panel.collapsed) end)
	panel.header.InputBegan:Connect(function(input) panel:_drag(input) end)
	panel.grip.InputBegan:Connect(function(input)
		if ui.locked or panel.side~="floating" or panel.collapsed then return end
		local w,h=panel.frame.AbsoluteSize.X,panel.frame.AbsoluteSize.Y
		ui:_raise(panel)
		ui:_begin(input,function(_,delta)
			panel.floatW=math.max(210,w+delta.X);panel.floatH=math.max(110,h+delta.Y)
			self:_clampFloat(panel)
		end)
	end)
	panel.frame.InputBegan:Connect(function(input)
		if starts(input) and panel.side=="floating" then ui:_raise(panel) end
	end)
	self.byId[id]=panel;table.insert(self.panels,panel)
	if side=="floating" then ui:_raise(panel) end
	panel:_refresh()
	self:_layout()
	ui:_updateStatus()
	return panel
end
function Tab:Section(title, options)
	-- Compatibility with the old size names; explicit dock options are recommended.
	if options=="small" then options={side="left"}
	elseif options=="wide" then options={side="center"}
	elseif options=="full" then options={side="bottom"} end
	return self:Dock(title,options)
end
function Panel:_refresh()
	self.dockButton.Text=self.side=="floating" and "↙" or "↗"
	if self.pinButton then self.pinButton.Text=self.autoHidden and "U" or "P" end
	self.collapse.Text=self.collapsed and "+" or "−"
	self.body.Visible=not self.collapsed
	self.grip.Visible=self.side=="floating" and not self.collapsed
	self.body.Size=UDim2.new(1,0,1,-HEADER-(self.side=="floating" and 20 or 0))
end
function Panel:_measure()
	local content=self.list.AbsoluteContentSize.Y+PAD*2
	self.body.CanvasSize=offset(0,content)
	if self.side=="floating" then return end
	local h=math.clamp(HEADER+content,self.minDockH,math.max(self.minDockH,self.maxDockH))
	self.frame.Size=size(-5,self.collapsed and HEADER or h)
end
function Panel:Float(x,y,w,h)
	if self.side~="floating" then
		self.lastSide=self.side
		local p=self.frame.AbsolutePosition-self.tab.page.AbsolutePosition
		self.x,self.y=p.X,p.Y
	end
	self.x=finite(x,self.x);self.y=finite(y,self.y)
	self.floatW=math.max(100,finite(w,self.floatW));self.floatH=math.max(80,finite(h,self.floatH))
	self.side="floating";self.frame.Parent=self.tab.floating
	self.ui:_raise(self)
	self:_refresh();self.tab:_layout()
	return self
end
function Panel:SetCollapsed(v)
	self.collapsed=v==true
	self:_refresh();self.tab:_layout()
	return self
end
function Panel:Destroy()
	if self.destroyed then return end
	local tab,ui=self.tab,self.ui
	ui:_cancelGesture()
	self.destroyed=true
	tab.byId[self.id]=nil
	local i=table.find(tab.panels,self)
	if i then table.remove(tab.panels,i) end
	for _,obj in ipairs(self.frame:GetDescendants()) do ui.colors[obj]=nil end
	ui.colors[self.frame]=nil
	for n=#ui.bindings,1,-1 do
		local bind=ui.bindings[n]
		if bind.button:IsDescendantOf(self.frame) then
			if ui.listening==bind then ui.listening=nil end
			table.remove(ui.bindings,n)
		end
	end
	for n=#ui.stats,1,-1 do
		if ui.stats[n].panel==self then table.remove(ui.stats,n) end
	end
	self.frame:Destroy()
	tab:_layout();ui:_updateStatus()
end
function Panel:Fill()
	self.minDockH=math.max(self.minDockH,280)
	self:_measure()
	return self
end
-- Widgets --------------------------------------------------------------------
function Panel:_row(h)
	self.items=self.items+1
	return self.ui:_frame(self.body,{Size=size(-5,h),LayoutOrder=self.items,BackgroundTransparency=1})
end
function Panel:Label(text)
	local row=self:_row(20)
	local a=self.ui:_text(row,text,{Size=UDim2.fromScale(1,1),TextWrapped=true,TextTruncate=Enum.TextTruncate.None,
		AutomaticSize=Enum.AutomaticSize.Y},"muted")
	a.Size=size(0,0)
	a:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() row.Size=size(-5,math.max(20,a.AbsoluteSize.Y)) end)
	return a
end
function Panel:Button(text, callback, style)
	local row=self:_row(30)
	local b=self.ui:_button(row,text,{Size=UDim2.fromScale(1,1)},style=="primary" and "accent" or "field")
	self.ui:_stroke(b,style=="primary" and "accent" or "border")
	if style=="dotted" then b.BackgroundTransparency=1 end
	b.Activated:Connect(function() call(callback) end)
	return b
end
function Panel:Toggle(text, default, callback)
	local ui=self.ui
	local row=self:_row(26)
	ui:_text(row,text,{Size=size(-54,26)})
	local b=ui:_button(row,"",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.fromScale(1,.5),Size=offset(46,22)})
	local knob=ui:_frame(b,{Size=offset(16,16),Position=offset(3,3)},"text")
	local control={value=false}
	function control:Set(value,silent)
		local v=value==true
		local changed=v~=self.value;self.value=v
		ui:_paint(b,"BackgroundColor3",v and "accent" or "field")
		ui:_paint(knob,"BackgroundColor3",v and "ink" or "muted")
		knob.Position=offset(v and 27 or 3,3)
		if changed and not silent then call(callback,v) end
		return self
	end
	function control:Get() return self.value end
	b.Activated:Connect(function() control:Set(not control.value) end)
	control:Set(default,true)
	return control
end
function Panel:Slider(text, min, max, default, callback, step)
	min=finite(min,0);max=math.max(min,finite(max,100));step=math.max(.000001,finite(step,1))
	local ui=self.ui;local row=self:_row(43)
	ui:_text(row,text,{Size=size(-74,20)})
	local shown=ui:_text(row,"",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(70,20),
		TextXAlignment=Enum.TextXAlignment.Right},"muted")
	local hit=ui:_button(row,"",{Position=offset(0,23),Size=size(0,20),BackgroundTransparency=1})
	local track=ui:_frame(hit,{Position=offset(0,7),Size=size(0,6)},"field")
	local fill=ui:_frame(track,{Size=UDim2.fromScale(0,1)},"accent")
	local knob=ui:_frame(track,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(0,.5),Size=offset(12,14)},"text")
	local control={}
	function control:Set(n,silent)
		n=math.clamp(finite(n,min),min,max)
		n=n==max and max or math.clamp(min+math.floor((n-min)/step+.5)*step,min,max)
		local changed=self.value~=n;self.value=n
		local alpha=max>min and (n-min)/(max-min) or 0
		fill.Size=UDim2.fromScale(alpha,1);knob.Position=UDim2.fromScale(alpha,.5)
		shown.Text=string.format("%.6g",n)
		if changed and not silent then call(callback,n) end
		return self
	end
	function control:Get() return self.value end
	local function follow(p)
		local alpha=math.clamp((p.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
		control:Set(min+(max-min)*alpha)
	end
	hit.InputBegan:Connect(function(input)
		if ui:_begin(input,follow,function()
			self.body.ScrollingEnabled=true
			for _,zone in pairs(self.tab.zones) do zone.ScrollingEnabled=true end
		end) then
			self.body.ScrollingEnabled=false
			for _,zone in pairs(self.tab.zones) do zone.ScrollingEnabled=false end
			follow(pointer(input))
		end
	end)
	control:Set(default,true)
	return control
end
function Panel:Dropdown(text, options, default, callback)
	options=options or {}
	local ui=self.ui;local row=self:_row(54)
	ui:_text(row,text,{Size=size(0,20)})
	local head=ui:_button(row,"",{Position=offset(0,23),Size=size(0,30)})
	ui:_stroke(head)
	local choices=ui:_frame(row,{Position=offset(0,57),Size=size(0,0),BackgroundTransparency=1,Visible=false})
	list(choices,3)
	local open=false
	local control={value=nil}
	local function refresh()
		head.Text=(control.value==nil and "Select..." or tostring(control.value))..(open and "  ^" or "  v")
		local h=#options*28+math.max(0,#options-1)*3
		choices.Size=size(0,h);choices.Visible=open
		row.Size=size(-5,open and 57+h or 54)
	end
	function control:Set(value,silent)
		if value==nil or not table.find(options,value) then return self end
		local changed=self.value~=value;self.value=value
		open=false;refresh()
		if changed and not silent then call(callback,value) end
		return self
	end
	function control:Get() return self.value end
	for i,option in ipairs(options) do
		local b=ui:_button(choices,option,{Size=size(0,28),LayoutOrder=i})
		b.Activated:Connect(function() control:Set(option) end)
	end
	head.Activated:Connect(function() open=not open;refresh() end)
	control:Set(default~=nil and default or options[1],true)
	if control.value==nil then control:Set(options[1],true) end
	refresh()
	return control
end
function Panel:Input(text, placeholder, callback)
	local ui=self.ui;local row=self:_row(56)
	ui:_text(row,text,{Size=size(0,20)})
	local box=make("TextBox",{Position=offset(0,23),Size=size(0,32),Text="",PlaceholderText=tostring(placeholder or ""),
		Font=Enum.Font.BuilderSans,TextSize=14,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,
		ClipsDescendants=true},row)
	ui:_paint(box,"BackgroundColor3","field");ui:_paint(box,"TextColor3","text");ui:_paint(box,"PlaceholderColor3","muted")
	ui:_stroke(box);inset(box,6)
	box.FocusLost:Connect(function(enter) call(callback,box.Text,enter) end)
	return box
end
function Panel:Keybind(text, default, callback)
	local ui=self.ui;local row=self:_row(28)
	ui:_text(row,text,{Size=size(-110,28)})
	local b=ui:_button(row,"",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(104,28)})
	ui:_stroke(b)
	local bind={key=default or Enum.KeyCode.Unknown,button=b,callback=callback}
	function bind:Refresh() b.Text=keyName(self.key) end
	function bind:Set(key) self.key=key;self:Refresh();return self end
	function bind:Get() return self.key end
	bind:Refresh()
	b.Activated:Connect(function()
		if ui.listening then ui.listening:Refresh() end
		ui.listening=bind;b.Text="Press a key"
	end)
	table.insert(ui.bindings,bind)
	return bind
end
function Panel:Stat(name,get)
	local row=self:_row(24)
	self.ui:_text(row,name,{Size=UDim2.new(.5,0,1,0)},"muted")
	local value=self.ui:_text(row,"...",{Position=UDim2.fromScale(.5,0),Size=UDim2.fromScale(.5,1),
		TextXAlignment=Enum.TextXAlignment.Right,Font=Enum.Font.BuilderSansMedium})
	table.insert(self.ui.stats,{label=value,get=get,panel=self})
	return value
end
function Panel:Badge(text,kind)
	local row=self:_row(23)
	return self.ui:_text(row,text,{Size=UDim2.fromScale(1,1),Font=Enum.Font.BuilderSansMedium},kind=="ok" and "good" or "accent")
end
function Panel:Question(question,answer)
	local row=self:_row(30)
	local ui=self.ui;local open=false
	local b=ui:_button(row,"> "..question,{Size=size(0,29),TextXAlignment=Enum.TextXAlignment.Left})
	local a=ui:_text(row,answer,{Position=offset(0,34),Size=size(0,0),AutomaticSize=Enum.AutomaticSize.Y,
		TextWrapped=true,TextTruncate=Enum.TextTruncate.None,Visible=false},"muted")
	local function resize() row.Size=size(-5,open and (34+math.max(20,a.AbsoluteSize.Y)) or 30) end
	a:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	b.Activated:Connect(function() open=not open;a.Visible=open;b.Text=(open and "v " or "> ")..question;resize() end)
	return b
end
function Panel:Hub(name,icon)
	self:Badge(name)
	if icon then
		local row=self:_row(54)
		make("ImageLabel",{Image="rbxassetid://"..tostring(icon),Size=offset(54,54),BackgroundTransparency=1},row)
	end
	return self
end
function Panel:Game()
	self:Label(game.Name);self:Stat("Place ID",function() return game.PlaceId end)
	return self
end

-- Serializable layout. No remote requests, executor APIs, or filesystem access.
function DockUI:GetLayout()
	local data={version=1,theme=self.theme,activeTab=self.current and self.current.name,
		window={x=self.main.Position.X.Offset,y=self.main.Position.Y.Offset,w=self.requestedSize.X,h=self.requestedSize.Y},tabs={}}
	for _,tab in ipairs(self.tabs) do
		local t={}
		data.tabs[tab.name]=t
		for _,p in ipairs(tab.panels) do
			t[p.id]={side=p.side,lastSide=p.lastSide,order=p.order,x=p.x,y=p.y,w=p.floatW,h=p.floatH,collapsed=p.collapsed}
		end
	end
	return data
end
function DockUI:ApplyLayout(data)
	if type(data)~="table" or data.version~=1 then return false end
	self:_cancelGesture()
	if P[data.theme] then self:SetTheme(data.theme) end
	if type(data.window)=="table" then
		local w=data.window
		self.requestedSize=Vector2.new(finite(w.w,self.requestedSize.X),finite(w.h,self.requestedSize.Y))
		self:_fit(false);self:_moveWindow(finite(w.x,0),finite(w.y,0))
	end
	if type(data.tabs)=="table" then
		for _,tab in ipairs(self.tabs) do
			local entries=data.tabs[tab.name]
			if type(entries)=="table" then
				for id,v in pairs(entries) do
					local p=tab.byId[id]
					if p and type(v)=="table" then
						p.side=validSide(v.side,p.side);p.lastSide=validSide(v.lastSide,"center")
						if p.lastSide=="floating" then p.lastSide="center" end
						p.order=finite(v.order,p.order);p.x=finite(v.x,p.x);p.y=finite(v.y,p.y)
						p.floatW=math.max(100,finite(v.w,p.floatW));p.floatH=math.max(80,finite(v.h,p.floatH))
						p.collapsed=v.collapsed==true;p:_refresh()
						if p.side=="floating" then self:_raise(p) end
					end
				end
				tab:_layout()
			end
		end
	end
	if type(data.activeTab)=="string" then self:SelectTab(data.activeTab) end
	return true
end
-- Advanced docking engine v0.2.0 ---------------------------------------------
-- Binary split tree and tab stacks. Model is independent of the GUI objects.
local Tree = {}
function Tree.stack(id) return {kind="stack", ids={id}, active=id} end
function Tree.find(node,id)
	if not node then return nil end
	if node.kind=="stack" then return table.find(node.ids,id) and node or nil end
	return Tree.find(node.a,id) or Tree.find(node.b,id)
end
function Tree.first(node)
	if not node then return nil end
	if node.kind=="stack" then return node end
	return Tree.first(node.a)
end
function Tree.remove(node,id)
	if not node then return nil end
	if node.kind=="stack" then
		local i=table.find(node.ids,id)
		if i then table.remove(node.ids,i) end
		if #node.ids==0 then return nil end
		if not table.find(node.ids,node.active) then node.active=node.ids[math.min(i or 1,#node.ids)] end
		return node
	end
	node.a=Tree.remove(node.a,id);node.b=Tree.remove(node.b,id)
	return node.a and node.b and node or node.a or node.b
end
function Tree.replace(node,target,new)
	if node==target then return new end
	if node and node.kind=="split" then
		node.a=Tree.replace(node.a,target,new);node.b=Tree.replace(node.b,target,new)
	end
	return node
end
function Tree.insert(root,target,id,side,ratio)
	if not root then return Tree.stack(id) end
	if side=="center" then
		local leaf=target and Tree.first(target) or Tree.first(root)
		table.insert(leaf.ids,id);leaf.active=id
		return root
	end
	target=target or root
	local leaf=Tree.stack(id)
	local before=side=="left" or side=="top"
	ratio=math.clamp(finite(ratio,.30),.12,.88)
	local node={kind="split",axis=(side=="left" or side=="right") and "x" or "y",
		ratio=before and ratio or 1-ratio,a=before and leaf or target,b=before and target or leaf}
	return Tree.replace(root,target,node)
end
function Tree.copy(node)
	if not node then return nil end
	if node.kind=="stack" then
		local ids={};for i,id in ipairs(node.ids) do ids[i]=id end
		return {kind="stack",ids=ids,active=node.active}
	end
	return {kind="split",axis=node.axis,ratio=node.ratio,a=Tree.copy(node.a),b=Tree.copy(node.b)}
end
function Tree.decode(node,tab,seen,depth)
	if type(node)~="table" or depth>60 then return nil end
	if node.kind=="stack" then
		local ids={}
		if type(node.ids)=="table" then for _,id in ipairs(node.ids) do
			if type(id)=="string" and tab.byId[id] and not seen[id] then
				seen[id]=true;table.insert(ids,id)
			end
		end end
		if #ids==0 then return nil end
		return {kind="stack",ids=ids,active=table.find(ids,node.active) and node.active or ids[1]}
	elseif node.kind=="split" then
		local a=Tree.decode(node.a,tab,seen,depth+1)
		local b=Tree.decode(node.b,tab,seen,depth+1)
		if not a or not b then return a or b end
		return {kind="split",axis=node.axis=="y" and "y" or "x",ratio=math.clamp(finite(node.ratio,.5),.12,.88),a=a,b=b}
	end
	return nil
end

DockUI.VERSION="0.2.0"
local basicTab=DockUI.Tab
function DockUI:Tab(name)
	local t=basicTab(self,name)
	if not t.treeHost then
		for _,zone in pairs(t.zones) do zone.Visible=false end
		t.treeHost=self:_frame(t.page,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2})
		t.views={};t.rects={}
		t.rail=self:_frame(t.page,{Size=offset(115,0),BackgroundTransparency=0,ZIndex=3,Visible=false},"toolbar")
		list(t.rail,3);t.railButtons={}
		t.preview=self:_frame(t.overlay,{BackgroundTransparency=.67,Visible=false},"accent")
		self:_stroke(t.preview,"accent")
		t.previewText=self:_text(t.preview,"",{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,Font=Enum.Font.BuilderSansBold})
		for _,hint in pairs(t.hints) do hint.frame.Visible=false end
		t:_layout()
	end
	return t
end

-- Reuse stack/split views; create only when a node appears.
local function discard(ui,obj)
	for _,child in ipairs(obj:GetDescendants()) do ui.colors[child]=nil end
	ui.colors[obj]=nil;obj:Destroy()
end
function Tab:_stackView(node)
	local ui=self.ui
	local frame=ui:_frame(self.treeHost,{ClipsDescendants=true},"panel")
	ui:_stroke(frame)
	local tabs=ui:_scroll(frame,{Size=size(0,26),ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=2})
	local l=list(tabs,2,Enum.FillDirection.Horizontal)
	l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() tabs.CanvasSize=offset(l.AbsoluteContentSize.X,0) end)
	local body=ui:_frame(frame,{Position=offset(0,27),Size=UDim2.new(1,0,1,-27),BackgroundTransparency=1,ClipsDescendants=true})
	return {frame=frame,tabs=tabs,body=body,buttons={},stack=true}
end
function Tab:_splitView(node)
	local ui=self.ui
	local grip=ui:_button(self.treeHost,"",{ZIndex=3},"border")
	grip.InputBegan:Connect(function(input)
		if ui.locked then return end
		local r=self.rects[node]
		if not r then return end
		local start=node.ratio
		local span=node.axis=="x" and r.w or r.h
		ui:_begin(input,function(_,delta)
			local d=node.axis=="x" and delta.X or delta.Y
			node.ratio=math.clamp(start+d/math.max(1,span-5),.12,.88)
			self:RequestLayout()
		end)
	end)
	return {frame=grip}
end
function Tab:_syncRail()
	local count=0
	for _,p in ipairs(self.panels) do
		if p.autoHidden then
			count=count+1
			local b=self.railButtons[p]
			if not b then
				b=self.ui:_button(self.rail,p.title,{Size=size(0,28)})
				self.railButtons[p]=b
				b.Activated:Connect(function()
					for _,other in ipairs(self.panels) do if other~=p and other.autoHidden then other.peek=false end end
					p.peek=not p.peek
					if p.peek then p.x=119;p.y=4;self.ui:_raise(p) end
					self:_layout()
				end)
			end
			b.LayoutOrder=count
		end
	end
	for p,b in pairs(self.railButtons) do if not p.autoHidden or p.destroyed then discard(self.ui,b);self.railButtons[p]=nil end end
	self.rail.Visible=count>0
	return count>0 and 119 or 0
end
function Tab:_layout()
	if not self.treeHost or self.ui.unloaded then return end
	local area=self.page.AbsoluteSize
	if area.X<=1 or area.Y<=1 then return end
	local rail=self:_syncRail()
	self.rail.Size=offset(115,area.Y)
	local keep={}
	self.rects={}
	local function visit(node,x,y,w,h)
		if not node then return end
		self.rects[node]={x=x,y=y,w=w,h=h}
		keep[node]=true
		local view=self.views[node]
		if node.kind=="stack" then
			if not view then view=self:_stackView(node);self.views[node]=view end
			view.frame.Position=offset(x,y);view.frame.Size=offset(w,h)
			local stacked=#node.ids>1
			view.tabs.Visible=stacked
			view.body.Position=offset(0,stacked and 27 or 0)
			view.body.Size=UDim2.new(1,0,1,stacked and -27 or 0)
			for i,id in ipairs(node.ids) do
				local p=self.byId[id]
				if p and p.side~="floating" then
					local b=view.buttons[id]
					if not b then
						b=self.ui:_button(view.tabs,p.title,{Size=offset(math.clamp(#p.title*8+18,68,150),25)})
						view.buttons[id]=b
						b.Activated:Connect(function() node.active=id;self:_layout() end)
					end
					b.LayoutOrder=i
					self.ui:_paint(b,"BackgroundColor3",node.active==id and "accent" or "field")
					self.ui:_paint(b,"TextColor3",node.active==id and "ink" or "text")
					p.frame.Parent=view.body;p.frame.Position=offset(0,0)
					p.frame.Size=p.collapsed and size(0,HEADER) or UDim2.fromScale(1,1)
					p.frame.ZIndex=1;p.frame.Visible=node.active==id
				end
			end
			for id,b in pairs(view.buttons) do if not table.find(node.ids,id) then discard(self.ui,b);view.buttons[id]=nil end end
		else
			if not view then view=self:_splitView(node);self.views[node]=view end
			local span=node.axis=="x" and w or h
			local space=math.max(0,span-5)
			local min=math.min(100,space*.35)
			local a=math.clamp(math.floor(space*node.ratio),min,math.max(min,space-min))
			local b=math.max(0,space-a)
			if node.axis=="x" then
				view.frame.Position=offset(x+a,y);view.frame.Size=offset(5,h)
				visit(node.a,x,y,a,h);visit(node.b,x+a+5,y,b,h)
			else
				view.frame.Position=offset(x,y+a);view.frame.Size=offset(w,5)
				visit(node.a,x,y,w,a);visit(node.b,x,y+a+5,w,b)
			end
		end
	end
	visit(self.tree,rail,0,math.max(0,area.X-rail),area.Y)
	-- Move detached panels before deleting stale views.
	for _,p in ipairs(self.panels) do
		if p.side=="floating" then
			p.frame.Parent=self.floating;p.frame.Visible=not p.autoHidden or p.peek==true
			self:_clampFloat(p)
		end
	end
	for node,view in pairs(self.views) do
		if not keep[node] then
			-- Panels may temporarily be unassigned during creation/restore.
			if view.body then for _,p in ipairs(self.panels) do
				if p.frame.Parent==view.body then p.frame.Parent=self.floating;p.frame.Visible=false end
			end end
			discard(self.ui,view.frame);self.views[node]=nil
		end
	end
end
function Tab:_attach(panel,side,target,ratio)
	side=side or "center"
	if side~="left" and side~="right" and side~="top" and side~="bottom" and side~="center" then side="center" end
	self.tree=Tree.remove(self.tree,panel.id)
	if target and not Tree.find(self.tree,target.active or "") then target=nil end
	if not target and self.tree then
		for _,p in ipairs(self.panels) do
			if p~=panel and p.side==side then
				local n=Tree.find(self.tree,p.id)
				if n then target=n;side="center";break end
			end
		end
	end
	-- The first center panel splits off a separate main region from an existing side.
	if not target and side=="center" and self.tree then side="right";ratio=ratio or .70 end
	self.tree=Tree.insert(self.tree,target,panel.id,side,ratio)
end
local oldDock=Tab.Dock
function Tab:Dock(title,options)
	local p=oldDock(self,title,options)
	if p.side~="floating" then self:_attach(p,p.side) end
	self:_layout()
	return p
end
local oldMeasure=Panel._measure
function Panel:_measure()
	if not self.tab.treeHost then return oldMeasure(self) end
	self.body.CanvasSize=offset(0,self.list.AbsoluteContentSize.Y+PAD*2)
end
function Panel:Dock(side,order)
	if side=="floating" then return self:Float() end
	side=side=="top" and "top" or validSide(side)
	self.autoHidden=false;self.peek=false
	self.side=side;self.lastSide=side;self.order=finite(order,self.order)
	self.tab:_attach(self,side);self:_refresh();self.tab:_layout()
	return self
end
function Panel:Split(target,side,ratio)
	assert(target and target.tab==self.tab and target~=self,"Target must belong to same tab")
	local t=self.tab
	local leaf=Tree.find(t.tree,target.id)
	if not leaf then return self end
	side=side=="top" and "top" or validSide(side)
	if side=="floating" then side="center" end
	self.autoHidden=false;self.peek=false;self.side=side;self.lastSide=side
	t:_attach(self,side,leaf,ratio);self:_refresh();t:_layout()
	return self
end
function Panel:StackWith(target) return self:Split(target,"center") end
local oldFloat=Panel.Float
function Panel:Float(...)
	self.tab.tree=Tree.remove(self.tab.tree,self.id)
	self.autoHidden=false;self.peek=false
	return oldFloat(self,...)
end
function Panel:SetAutoHide(value)
	if value then
		self:Float();self.autoHidden=true;self.peek=false
	elseif self.autoHidden then
		self.autoHidden=false;self:Dock(self.lastSide)
	end
	self:_refresh();self.tab:_layout()
	return self
end
local oldDestroy=Panel.Destroy
function Panel:Destroy()
	self.tab.tree=Tree.remove(self.tab.tree,self.id)
	self.autoHidden=false
	oldDestroy(self)
end
-- Drop targets: edge zones split the entire tree; individual stack zones split/merge.
function Tab:_hit(at)
	local p=at-self.page.AbsolutePosition
	local v=self.page.AbsoluteSize
	if p.X<0 or p.Y<0 or p.X>v.X or p.Y>v.Y then return nil end
	local edge=math.min(34,v.X*.08,v.Y*.12)
	local root=self.tree
	if not root then return {side="center",x=0,y=0,w=v.X,h=v.Y} end
	if p.X<edge then return {side="left",root=true,x=0,y=0,w=v.X*.3,h=v.Y} end
	if p.X>v.X-edge then return {side="right",root=true,x=v.X*.7,y=0,w=v.X*.3,h=v.Y} end
	if p.Y<edge then return {side="top",root=true,x=0,y=0,w=v.X,h=v.Y*.3} end
	if p.Y>v.Y-edge then return {side="bottom",root=true,x=0,y=v.Y*.7,w=v.X,h=v.Y*.3} end
	for n,r in pairs(self.rects) do
		if n.kind=="stack" and r.w>0 and r.h>0 and p.X>=r.x and p.X<=r.x+r.w and p.Y>=r.y and p.Y<=r.y+r.h then
			local cx=(p.X-r.x)/r.w;local cy=(p.Y-r.y)/r.h
			local t={node=n,x=r.x,y=r.y,w=r.w,h=r.h}
			if cy<.16 then t.side="center"
			elseif cx<.19 then t.side="left";t.w=r.w*.3
			elseif cx>.81 then t.side="right";t.x=r.x+r.w*.7;t.w=r.w*.3
			elseif cy>.81 then t.side="bottom";t.y=r.y+r.h*.7;t.h=r.h*.3
			elseif math.abs(cx-.5)<.16 and math.abs(cy-.5)<.18 then
				t.side="center";t.x=r.x+r.w*.25;t.y=r.y+r.h*.25;t.w=r.w*.5;t.h=r.h*.5
			else return nil end
			return t
		end
	end
end
function Tab:_preview(target)
	self.overlay.Visible=target~=nil
	self.preview.Visible=target~=nil
	if target then
		self.preview.Position=offset(target.x,target.y);self.preview.Size=offset(target.w,target.h)
		self.previewText.Text=target.side=="center" and "STACK" or ("SPLIT "..string.upper(target.side))
	end
end
function Panel:_drag(input)
	local t,ui=self.tab,self.ui
	if ui.locked then return end
	local moved=false
	local initial=self.frame.AbsolutePosition-t.page.AbsolutePosition
	local startTree=Tree.copy(t.tree)
	local startSide=self.side;local oldX,oldY=self.x,self.y
	local origin=initial
	local startPointer=pointer(input)-t.page.AbsolutePosition
	local fraction=math.clamp((startPointer.X-initial.X)/math.max(1,self.frame.AbsoluteSize.X),0,1)
	ui:_begin(input,function(at,delta)
		if not moved then
			if delta.Magnitude<5 then return end
			moved=true
			if startSide~="floating" then
				self:Float(initial.X,initial.Y)
				origin=Vector2.new(startPointer.X-fraction*math.min(self.floatW,t.page.AbsoluteSize.X),initial.Y)
			else ui:_raise(self) end
		end
		self.x=origin.X+delta.X;self.y=origin.Y+delta.Y;t:_clampFloat(self);t:_preview(t:_hit(at))
	end,function(at,cancel)
		t:_preview(nil)
		if not moved then if self.side=="floating" then ui:_raise(self) end;return end
		if cancel then
			self.side=startSide;self.x=oldX;self.y=oldY;t.tree=startTree;self:_refresh();t:_layout();return
		end
		local target=t:_hit(at)
		if target then
			self.side=target.side;self.lastSide=target.side;self.autoHidden=false;self.peek=false
			if target.root then t.tree=Tree.insert(t.tree,t.tree,self.id,target.side,.3)
			elseif target.node then t.tree=Tree.insert(t.tree,target.node,self.id,target.side,.3)
			else t.tree=Tree.stack(self.id) end
			self:_refresh();t:_layout()
		end
	end)
end
local oldGet=DockUI.GetLayout
function DockUI:GetLayout()
	local data=oldGet(self);data.version=2
	for _,t in ipairs(self.tabs) do
		data.tabs[t.name]._dockTree=Tree.copy(t.tree)
		for _,p in ipairs(t.panels) do data.tabs[t.name][p.id].autoHidden=p.autoHidden==true end
	end
	return data
end
local oldApply=DockUI.ApplyLayout
function DockUI:ApplyLayout(data)
	if type(data)~="table" or (data.version~=1 and data.version~=2) then return false end
	local legacy={version=1,theme=data.theme,window=data.window,tabs=data.tabs,activeTab=data.activeTab}
	if not oldApply(self,legacy) then return false end
	for _,t in ipairs(self.tabs) do
		local entries=type(data.tabs)=="table" and data.tabs[t.name] or nil
		if type(entries)=="table" then
			local seen={}
			t.tree=Tree.decode(entries._dockTree,t,seen,0)
			for _,p in ipairs(t.panels) do
				local record=entries[p.id]
				p.autoHidden=type(record)=="table" and record.autoHidden==true
				p.peek=false
				if seen[p.id] then p.side=p.side=="floating" and "center" or p.side;p.autoHidden=false
				elseif p.side~="floating" then t:_attach(p,p.side) end
				p:_refresh()
			end
			t:_layout()
		end
	end
	return true
end

-- Component suite v0.3.0 ------------------------------------------------------
DockUI.VERSION="0.3.0"
function Panel:Separator()
	local row=self:_row(5)
	self.ui:_frame(row,{Position=offset(0,2),Size=size(0,1)},"border")
	return row
end
function Panel:Toolbar(actions)
	local row=self:_row(30)
	local layout=list(row,4,Enum.FillDirection.Horizontal)
	for i,a in ipairs(actions or {}) do
		local b=self.ui:_button(row,a.text or a[1],{Size=UDim2.new(1/math.max(1,#actions),-4,1,0),LayoutOrder=i})
		b.Activated:Connect(function() call(a.callback or a[2]) end)
	end
	return row
end
function Panel:SearchBox(placeholder,onChange)
	local row=self:_row(32)
	local box=make("TextBox",{Size=UDim2.fromScale(1,1),PlaceholderText=placeholder or "Search...",Text="",
		ClearTextOnFocus=false,Font=Enum.Font.BuilderSans,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},row)
	self.ui:_paint(box,"BackgroundColor3","field");self.ui:_paint(box,"TextColor3","text")
	self.ui:_paint(box,"PlaceholderColor3","muted");self.ui:_stroke(box);inset(box,6)
	box:GetPropertyChangedSignal("Text"):Connect(function() call(onChange,box.Text) end)
	return box
end
function Panel:MultiSelect(text,options,defaults,callback)
	local ui=self.ui;local row=self:_row(53)
	ui:_text(row,text,{Size=size(0,20)})
	local head=ui:_button(row,"",{Position=offset(0,23),Size=size(0,30)})
	local container=ui:_frame(row,{Position=offset(0,57),Size=size(0,0),Visible=false,BackgroundTransparency=1})
	list(container,3)
	local selected={};local buttons={};local open=false
	local control={}
	function control:Get()
		local result={};for _,v in ipairs(options) do if selected[v] then table.insert(result,v) end end
		return result
	end
	local function refresh()
		head.Text=tostring(#control:Get()).." selected "..(open and "^" or "v")
		container.Visible=open
		local h=#options*28+math.max(0,#options-1)*3
		container.Size=size(0,h);row.Size=size(-5,open and 57+h or 53)
		for v,b in pairs(buttons) do
			b.Text=(selected[v] and "[x] " or "[ ] ")..tostring(v)
			ui:_paint(b,"TextColor3",selected[v] and "accent" or "text")
		end
	end
	function control:Set(values,silent)
		table.clear(selected)
		for _,v in ipairs(values or {}) do if table.find(options,v) then selected[v]=true end end
		refresh()
		if not silent then call(callback,self:Get()) end
		return self
	end
	for i,v in ipairs(options) do
		local b=ui:_button(container,tostring(v),{Size=size(0,28),LayoutOrder=i});buttons[v]=b
		b.Activated:Connect(function() selected[v]=not selected[v];refresh();call(callback,control:Get()) end)
	end
	head.Activated:Connect(function() open=not open;refresh() end)
	control:Set(defaults,true)
	return control
end
function Panel:RangeSlider(text,min,max,default,callback,step)
	min=finite(min,0);max=math.max(min,finite(max,100));step=math.max(.000001,finite(step,1))
	local control={low=min,high=max}
	local a,b
	local function quant(v) return math.clamp(min+math.floor((math.clamp(finite(v,min),min,max)-min)/step+.5)*step,min,max) end
	function control:Get() return self.low,self.high end
	function control:Set(lo,hi,silent)
		lo=quant(lo);hi=quant(hi)
		self.low,self.high=math.min(lo,hi),math.max(lo,hi)
		a:Set(self.low,true);b:Set(self.high,true)
		if not silent then call(callback,self.low,self.high) end
		return self
	end
	a=self:Slider(text.." / minimum",min,max,min,function(v) control:Set(math.min(v,control.high),control.high) end,step)
	b=self:Slider(text.." / maximum",min,max,max,function(v) control:Set(control.low,math.max(v,control.low)) end,step)
	control:Set(default and default[1] or min,default and default[2] or max,true)
	return control
end
function Panel:ColorPicker(text,default,callback)
	local ui=self.ui
	local row=self:_row(30)
	ui:_text(row,text,{Size=size(-50,30)})
	local swatch=ui:_frame(row,{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(44,30)})
	ui:_stroke(swatch)
	local control={value=default or Color3.fromRGB(128,128,128)}
	local sliders={}
	function control:Get() return self.value end
	function control:Set(color,silent)
		self.value=color;swatch.BackgroundColor3=color
		sliders[1]:Set(color.R*255,true);sliders[2]:Set(color.G*255,true);sliders[3]:Set(color.B*255,true)
		if not silent then call(callback,color) end
		return self
	end
	local function changed()
		control:Set(Color3.fromRGB(sliders[1]:Get(),sliders[2]:Get(),sliders[3]:Get()))
	end
	for i,name in ipairs({"Red","Green","Blue"}) do sliders[i]=self:Slider(name,0,255,128,changed) end
	control:Set(control.value,true)
	return control
end
function Panel:ComboBox(text,options,default,callback)
	local control={}
	local row=self:_row(54)
	self.ui:_text(row,text,{Size=size(0,20)})
	local box=make("TextBox",{Position=offset(0,23),Size=size(0,30),Text=tostring(default or ""),
		PlaceholderText="Type or select",ClearTextOnFocus=false,Font=Enum.Font.BuilderSans,TextSize=14},row)
	self.ui:_paint(box,"BackgroundColor3","field");self.ui:_paint(box,"TextColor3","text");self.ui:_stroke(box)
	local selection=self:Dropdown("Suggestions",options,default,function(v) control:Set(v) end)
	function control:Get() return box.Text end
	function control:Set(v,silent) box.Text=tostring(v or "");selection:Set(v,true);if not silent then call(callback,box.Text) end;return self end
	box.FocusLost:Connect(function() control:Set(box.Text) end)
	return control
end
-- Pooled rows: number of Instances is limited by viewport, not dataset length.
function Panel:VirtualList(items,options)
	options=options or {};local ui=self.ui
	local row=self:_row(math.max(60,finite(options.height,180)))
	local scroll=ui:_scroll(row,{Size=UDim2.fromScale(1,1)})
	local stride=math.max(18,finite(options.rowHeight,28))
	local pool={}
	local data=items or {};local control={}
	local lastFirst,lastVisible,pending
	local function refresh(force)
		if not scroll.Parent then return end
		local visible=math.max(1,math.ceil(scroll.AbsoluteSize.Y/stride)+2)
		local first=math.max(1,math.floor(scroll.CanvasPosition.Y/stride)+1)
		local needed=math.min(visible,#data)
		if not force and lastFirst==first and lastVisible==needed then return end
		lastFirst,lastVisible=first,needed
		for i=1,needed do
			local entry=pool[i]
			if not entry then
				local b=ui:_button(scroll,"",{Size=size(-5,stride-2),TextXAlignment=Enum.TextXAlignment.Left})
				entry={button=b,index=0};pool[i]=entry
				b.Activated:Connect(function() if data[entry.index]~=nil then call(options.onSelect,data[entry.index],entry.index) end end)
			end
			local index=first+i-1;entry.index=index
			entry.button.Visible=data[index]~=nil
			if data[index]~=nil then
				entry.button.Position=offset(0,(index-1)*stride)
				local ok,value=pcall(options.format or tostring,data[index],index)
				entry.button.Text=ok and tostring(value) or "Unavailable"
				if options.render then call(options.render,entry,data[index],index) end
			end
		end
		for i=needed+1,#pool do pool[i].button.Visible=false end
	end
	function control:SetItems(values)
		data=values or {};scroll.CanvasSize=offset(0,#data*stride)
		scroll.CanvasPosition=Vector2.new(0,0);refresh(true);return self
	end
	function control:GetItems() return data end
	local function schedule()
		if pending then return end;pending=true
		task.defer(function() pending=false;refresh(false) end)
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(schedule)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
	control:SetItems(data)
	return control
end
function Panel:DataTable(columns,rows,options)
	options=options or {}
	local ui=self.ui
	local count=math.max(1,#columns)
	local header=self:_row(26)
	for i,c in ipairs(columns) do
		local cell=ui:_text(header,c,{Position=UDim2.fromScale((i-1)/count,0),
			Size=UDim2.new(1/count,-4,1,0),Font=Enum.Font.BuilderSansBold},"accent")
	end
	return self:VirtualList(rows,{height=options.height or 180,rowHeight=options.rowHeight,onSelect=options.onSelect,
		format=function() return "" end,
		render=function(entry,data)
			if not entry.cells then
				entry.cells={}
				for i=1,count do
					local cell=ui:_text(entry.button,"",{Position=UDim2.new((i-1)/count,3,0,0),Size=UDim2.new(1/count,-6,1,0)})
					entry.cells[i]=cell
				end
			end
			for i,cell in ipairs(entry.cells) do
				local value=data[i];cell.Text=value==nil and "" or tostring(value)
			end
		end})
end
function Panel:TreeView(nodes,callback,options)
	local expanded={};local rows={};local control={}
	local function flatten(list,depth)
		if depth>40 then return end
		for _,node in ipairs(list or {}) do
			table.insert(rows,{node=node,depth=depth})
			if node.children and expanded[node] then flatten(node.children,depth+1) end
		end
	end
	flatten(nodes,0)
	local virtual=self:VirtualList(rows,{height=options and options.height or 200,
		format=function(entry)
			local n=entry.node
			return string.rep("  ",entry.depth)..(n.children and (expanded[n] and "v " or "> ") or "- ")..tostring(n.text or n.name or n.id)
		end,onSelect=function(entry)
			if entry.node.children then expanded[entry.node]=not expanded[entry.node]
				rows={};flatten(nodes,0);control.list:SetItems(rows)
			else call(callback,entry.node) end
		end})
	control.list=virtual
	function control:SetNodes(newNodes) nodes=newNodes or {};expanded={};rows={};flatten(nodes,0);virtual:SetItems(rows);return self end
	return control
end
function Panel:Graph(text,capacity,options)
	options=options or {};capacity=math.clamp(math.floor(finite(capacity,48)),2,200)
	self:Label(text)
	local row=self:_row(math.max(40,finite(options.height,100)))
	local chart=self.ui:_frame(row,{Size=UDim2.fromScale(1,1),ClipsDescendants=true},"field")
	local bars={};local values={};local control={}
	for i=1,capacity do bars[i]=self.ui:_frame(chart,{AnchorPoint=Vector2.new(0,1),Visible=false},"accent") end
	local function render()
		local lo,hi=finite(options.min,math.huge),finite(options.max,-math.huge)
		for _,v in ipairs(values) do if options.min==nil then lo=math.min(lo,v) end;if options.max==nil then hi=math.max(hi,v) end end
		for i,b in ipairs(bars) do
			local v=values[i];b.Visible=v~=nil
			if v then
				local h=hi>lo and math.clamp((v-lo)/(hi-lo),0,1) or .5
				b.Position=UDim2.fromScale((i-1)/capacity,1);b.Size=UDim2.new(1/capacity,-1,h,0)
			end
		end
	end
	function control:Push(value)
		table.insert(values,finite(value,0));if #values>capacity then table.remove(values,1) end;render();return self
	end
	function control:Clear() table.clear(values);render();return self end
	return control
end
function DockUI:Tooltip(target,text)
	local tip
	local function hide() if tip then discard(self,tip);tip=nil end end
	target.MouseEnter:Connect(function()
		hide()
		local pos=target.AbsolutePosition-self.root.AbsolutePosition;local v=self.root.AbsoluteSize
		tip=self:_frame(self.root,{Size=offset(math.min(260,math.max(90,#tostring(text)*7)),34),
			Position=offset(math.clamp(pos.X,0,math.max(0,v.X-260)),math.clamp(pos.Y+target.AbsoluteSize.Y+3,0,math.max(0,v.Y-34))),ZIndex=150},"toolbar")
		self:_stroke(tip);self:_text(tip,text,{Size=size(-12,34),Position=offset(6,0),TextWrapped=true})
	end)
	target.MouseLeave:Connect(hide);target.Destroying:Connect(hide)
	return hide
end
function DockUI:Modal(title,message,actions)
	if self.modal and self.modal.Parent then discard(self,self.modal) end
	self:_cancelGesture()
	local shade=self:_frame(self.root,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),
		BackgroundTransparency=.35,ZIndex=200,Active=true})
	self.modal=shade
	local modal=self:_frame(shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.85,0,0,170)},"panel")
	make("UISizeConstraint",{MaxSize=Vector2.new(430,170)},modal);self:_stroke(modal)
	self:_text(modal,title,{Position=offset(12,6),Size=size(-24,28),Font=Enum.Font.BuilderSansBold,TextSize=17})
	self:_text(modal,message,{Position=offset(12,40),Size=size(-24,72),TextWrapped=true})
	local buttons=self:_frame(modal,{Position=UDim2.new(0,12,1,-44),Size=size(-24,32),BackgroundTransparency=1})
	list(buttons,5,Enum.FillDirection.Horizontal)
	local options=actions or {{text="OK"}}
	local function close() if shade.Parent then discard(self,shade) end;if self.modal==shade then self.modal=nil end end
	for i,a in ipairs(options) do
		local b=self:_button(buttons,a.text or "OK",{LayoutOrder=i,Size=UDim2.new(1/#options,-5,1,0)},i==1 and "accent" or "field")
		b.Activated:Connect(function() close();call(a.callback) end)
	end
	return close
end
function DockUI:ContextMenu(target,actions)
	local menu
	local function close() if menu and menu.Parent then discard(self,menu) end;menu=nil end
	target.InputBegan:Connect(function(input)
		if input.UserInputType~=Enum.UserInputType.MouseButton2 then return end
		close()
		local p=pointer(input)-self.root.AbsolutePosition;local v=self.root.AbsoluteSize
		local h=math.max(28,#actions*30+4)
		menu=self:_frame(self.root,{Position=offset(math.clamp(p.X,0,math.max(0,v.X-170)),math.clamp(p.Y,0,math.max(0,v.Y-h))),
			Size=offset(170,h),ZIndex=190},"toolbar");inset(menu,2);list(menu,2);self:_stroke(menu)
		for i,a in ipairs(actions) do
			local b=self:_button(menu,a.text,{Size=size(0,28),LayoutOrder=i})
			b.Activated:Connect(function() close();call(a.callback) end)
		end
	end)
	self.contextMenus=self.contextMenus or {}
	self.contextMenus[target]={close=close,inside=function(p)
		if not menu or not menu.Parent then return false end
		local a=menu.AbsolutePosition;local b=menu.AbsoluteSize
		return p.X>=a.X and p.Y>=a.Y and p.X<=a.X+b.X and p.Y<=a.Y+b.Y
	end}
	if not self.contextConnection then
		self.contextConnection=self:_connect(UIS.InputBegan,function(input)
			if starts(input) then
				local p=pointer(input)
				for _,entry in pairs(self.contextMenus) do if not entry.inside(p) then entry.close() end end
			end
		end)
	end
	target.Destroying:Connect(function()
		close();self.contextMenus[target]=nil
	end)
	return close
end

-- Design system v0.4.0 -------------------------------------------------------
DockUI.VERSION="0.4.0"
P.Slate={background="#0F141B",toolbar="#18212C",panel="#222D39",field="#111922",
	border="#3A4A5C",text="#E3ECF5",muted="#A4B5C7",accent="#70C6E8",ink="#0D1820",good="#78D8B1"}
P.Amber={background="#151416",toolbar="#201D20",panel="#2B282B",field="#181619",
	border="#51474C",text="#F0E9E8",muted="#B7A9AA",accent="#F5B566",ink="#21170D",good="#90D4AC"}
local DENSITY={Compact={gap=4,padding=6},Normal={gap=7,padding=9},Comfortable={gap=11,padding=13}}
local ICONS={add="+",remove="-",close="x",check="✓",arrowRight=">",arrowDown="v",
	expand="↗",dock="↙",pin="P",settings="≡",search="?",menu="...",refresh="↻",lock="L"}
local baseNew=DockUI.new
function DockUI.new(options)
	options=options or {}
	local ui=baseNew(options)
	ui:SetDensity(options.density or "Normal")
	ui:SetAnimations(options.animations~=false)
	if options.fontScale then ui:SetFontScale(options.fontScale) end
	return ui
end
function DockUI:RegisterTheme(name,tokens)
	assert(type(name)=="string" and name~="","Theme name required")
	assert(type(tokens)=="table","Theme tokens required")
	self.customThemes=self.customThemes or {}
	local result={}
	for key,default in pairs(P.Graphite) do
		local value=tokens[key] or default
		local ok,color=pcall(function() return type(value)=="string" and Color3.fromHex(value) or value end)
		if not ok or typeof(color)~="Color3" then return false,"Invalid color: "..key end
		result[key]=color
	end
	self.customThemes[name]=result
	return true
end
local setBuiltIn=DockUI.SetTheme
function DockUI:SetTheme(name)
	local theme=self.customThemes and self.customThemes[name]
	if not theme then return setBuiltIn(self,name) end
	self.theme=name;self.palette={}
	for key,color in pairs(theme) do self.palette[key]=color end
	for obj,entries in pairs(self.colors) do
		if obj.Parent then
			for prop,token in pairs(entries) do obj[prop]=self.palette[token] end
		else self.colors[obj]=nil end
	end
	return true
end
function DockUI:GetThemes()
	local t={}
	for name in pairs(P) do table.insert(t,name) end
	for name in pairs(self.customThemes or {}) do if not P[name] then table.insert(t,name) end end
	table.sort(t);return t
end
function DockUI:SetDensity(mode)
	if not DENSITY[mode] then return false end
	self.density=mode
	local tokens=DENSITY[mode]
	for _,tab in ipairs(self.tabs or {}) do for _,panel in ipairs(tab.panels) do
		panel.list.Padding=UDim.new(0,tokens.gap)
		local pad=panel.body:FindFirstChildOfClass("UIPadding")
		if pad then
			local value=UDim.new(0,tokens.padding)
			pad.PaddingLeft=value;pad.PaddingRight=value;pad.PaddingTop=value;pad.PaddingBottom=value
		end
		panel:_measure()
	end end
	return true
end
local designDock=Tab.Dock
function Tab:Dock(title,options)
	local panel=designDock(self,title,options)
	if self.ui.density then
		local tokens=DENSITY[self.ui.density]
		panel.list.Padding=UDim.new(0,tokens.gap)
		local pad=panel.body:FindFirstChildOfClass("UIPadding")
		if pad then local v=UDim.new(0,tokens.padding);pad.PaddingLeft=v;pad.PaddingRight=v;pad.PaddingTop=v;pad.PaddingBottom=v end
	end
	return panel
end
function Panel:_measure()
	local d=DENSITY[self.ui.density or "Normal"]
	self.body.CanvasSize=offset(0,self.list.AbsoluteContentSize.Y+d.padding*2)
end
local designButton=DockUI._button
function DockUI:_button(parent,text,props,token)
	local obj=designButton(self,parent,text,props,token)
	if obj.BackgroundTransparency<1 then
		local idle=obj.BackgroundTransparency
		local animation
		obj.MouseEnter:Connect(function()
			if self.motionEnabled==false then return end
			if animation then animation:Cancel() end
			animation=game:GetService("TweenService"):Create(obj,TweenInfo.new(.12),{BackgroundTransparency=math.min(.3,idle+.14)})
			animation:Play()
		end)
		obj.MouseLeave:Connect(function()
			if animation then animation:Cancel() end
			obj.BackgroundTransparency=idle
		end)
	end
	return obj
end
function DockUI:SetAnimations(enabled) self.motionEnabled=enabled~=false end
local designPaint=DockUI._paint
function DockUI:_paint(obj,property,token)
	designPaint(self,obj,property,token)
	if property=="TextColor3" and (obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton")) then
		self.baseText=self.baseText or setmetatable({},{__mode="k"})
		if not self.baseText[obj] then self.baseText[obj]=obj.TextSize end
		obj.TextSize=math.max(9,math.floor(self.baseText[obj]*(self.fontScale or 1)+.5))
	end
end
function DockUI:SetFontScale(scale)
	self.fontScale=math.clamp(finite(scale,1),.8,1.25)
	for obj,base in pairs(self.baseText or {}) do
		if obj.Parent then obj.TextSize=math.max(9,math.floor(base*self.fontScale+.5)) end
	end
end
function DockUI:GetDesignTokens()
	local colors={};for k,v in pairs(self.palette) do colors[k]=v end
	local density=DENSITY[self.density or "Normal"]
	return {colors=colors,spacing={gap=density.gap,padding=density.padding},fontScale=self.fontScale or 1}
end
function Panel:IconButton(icon,text,callback,style)
	local symbol=ICONS[icon] or ""
	return self:Button(symbol~="" and (symbol.."  "..text) or text,callback,style)
end
local getDesignLayout=DockUI.GetLayout
function DockUI:GetLayout()
	local data=getDesignLayout(self);data.design={density=self.density,fontScale=self.fontScale or 1};return data
end
local applyDesignLayout=DockUI.ApplyLayout
function DockUI:ApplyLayout(data)
	if not applyDesignLayout(self,data) then return false end
	if type(data.design)=="table" then
		self:SetDensity(data.design.density)
		self:SetFontScale(data.design.fontScale)
	end
	if self.customThemes and self.customThemes[data.theme] then self:SetTheme(data.theme) end
	return true
end

-- Runtime performance & lifecycle v0.5.0 --------------------------------------
DockUI.VERSION="0.5.0"
-- Defer viewport/divider invalidation to one layout pass per scheduler turn.
function Tab:RequestLayout()
	if self.pendingLayout or self.ui.unloaded then return end
	self.pendingLayout=true
	task.defer(function()
		self.pendingLayout=false
		if not self.ui.unloaded then self:_layout() end
	end)
end
local performLayout=Tab._layout
function Tab:_layout()
	if not self.treeHost or self.ui.unloaded then return end
	if self.ui.current~=self then self.layoutDirty=true;return end
	self.layoutDirty=false
	self.ui.metrics=self.ui.metrics or {layoutPasses=0,layoutMs=0,styleWrites=0}
	local start=os.clock()
	performLayout(self)
	local m=self.ui.metrics
	m.layoutPasses=m.layoutPasses+1;m.layoutMs=(os.clock()-start)*1000
end
-- Semantic style cache avoids rewriting properties after each split adjustment.
local paintStyled=DockUI._paint
function DockUI:_paint(obj,property,token)
	local entries=self.colors[obj]
	local value=self.palette[token]
	if entries and entries[property]==token and obj[property]==value then return end
	paintStyled(self,obj,property,token)
	self.metrics=self.metrics or {layoutPasses=0,layoutMs=0,styleWrites=0}
	self.metrics.styleWrites=self.metrics.styleWrites+1
end
function DockUI:GetDiagnostics()
	local m=self.metrics or {}
	local conn=0;for _,c in ipairs(self.connections) do if c.Connected~=false then conn=conn+1 end end
	local panels,views=0,0
	for _,tab in ipairs(self.tabs) do panels=panels+#tab.panels;for _ in pairs(tab.views or {}) do views=views+1 end end
	return {fps=self.fps,layoutPasses=m.layoutPasses or 0,lastLayoutMs=m.layoutMs or 0,
		styleWrites=m.styleWrites or 0,connections=conn,panels=panels,views=views}
end
function DockUI:_forgetConnection(connection)
	connection:Disconnect()
	local i=table.find(self.connections,connection)
	if i then table.remove(self.connections,i) end
end

return DockUI
