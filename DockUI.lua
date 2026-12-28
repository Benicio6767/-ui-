-- DockUI v1.3.0 | Original client-side Roblox Studio UI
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
	if existing then
		assert(existing:GetAttribute("DockUIOwned")==true or options.replaceExisting==true,"A GUI with this name already exists")
		existing:Destroy()
	end
	local self = setmetatable({
		name=name, title=tostring(options.title or "DockUI"), connections={}, colors={},
		tabs={}, byTab={}, bindings={}, stats={}, unloadCallbacks={}, floatOrder=12, fps=0,
		locked=false, visible=true, unloaded=false, requestedSize=options.size or Vector2.new(1020,660),
		minimizeKey=options.minimizeKey or Enum.KeyCode.RightShift,
	},DockUI)
	self:SetTheme(P[options.theme] and options.theme or "Graphite")
	self.gui = make("ScreenGui",{Name=name,ResetOnSpawn=false,IgnoreGuiInset=false,DisplayOrder=20,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling},parent)
	self.gui:SetAttribute("DockUIOwned",true)
	self.root = self:_frame(self.gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
	self.main = self:_frame(self.root,{Active=true,ClipsDescendants=true},"background")
	self:_stroke(self.main)
	local bar=self:_frame(self.main,{Size=size(0,38),Active=true},"toolbar")
	self.titleBar=self:_button(bar,self.title,{Position=offset(0,0),Size=size(-116,38),
		BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextSize=16,Font=Enum.Font.BuilderSansBold})
	inset(self.titleBar,10)
	local lock=self:_button(bar,"Lock",{Position=UDim2.new(1,-116,0,4),Size=offset(62,30)})
	local hide=self:_button(bar,"—",{Name="DockUIHide",Position=UDim2.new(1,-50,0,4),Size=offset(46,30)})
	lock.Activated:Connect(function() self:SetLocked(not self.locked) end)
	hide.Activated:Connect(function() self:SetVisible(false) end)
	self.lockButton=lock
	self.tabList=self:_scroll(self.main,{Position=offset(0,39),Size=size(0,38),
		ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=2})
	local strip=list(self.tabList,4,Enum.FillDirection.Horizontal)
	self.navStrip=strip
	inset(self.tabList,4)
	strip:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		self:_updateNavCanvas(self.tabList,strip)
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
		self.maximized=nil
		self:_begin(input,function(_,delta)
			if self.locked then return end
			self:_moveWindow(start.X.Offset+delta.X,start.Y.Offset+delta.Y)
		end)
	end)
	self.resizeGrip.InputBegan:Connect(function(input)
		if self.locked then return end
		local w,h=self.main.AbsoluteSize.X,self.main.AbsoluteSize.Y
		self.maximized=nil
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
		if self.manager and self.manager.active~=self then return end
		if self:_navKey(input,processed) then return end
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
		if self.maximized then
			local v=self.root.AbsoluteSize;self.requestedSize=Vector2.new(math.max(1,v.X-16),math.max(1,v.Y-16))
		end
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
			elseif stat.panel.frame.Visible and not stat.panel.collapsed and ((stat.panel.external and (self.visible or self.externalKeepVisible)) or (self.visible and stat.panel.tab==self.current)) then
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
		if panel.side=="floating" then
			if panel.external then ui:SelectTab(panel.tab) end
			panel:Dock(panel.lastSide)
		else panel:Float() end
	end)
	panel.collapse.Activated:Connect(function() panel:SetCollapsed(not panel.collapsed) end)
	panel.header.InputBegan:Connect(function(input) panel:_drag(input) end)
	panel.grip.InputBegan:Connect(function(input)
		if ui.locked or panel.side~="floating" or panel.collapsed then return end
		local w,h=panel.frame.AbsoluteSize.X,panel.frame.AbsoluteSize.Y
		ui:_raise(panel)
		ui:_begin(input,function(_,delta)
			panel.floatW=math.max(210,w+delta.X);panel.floatH=math.max(110,h+delta.Y)
			if panel.external then ui:_placeExternal(panel) else self:_clampFloat(panel) end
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
	for _,obj in ipairs(self.frame:GetDescendants()) do ui.colors[obj]=nil;if ui.appearanceObjects then ui.appearanceObjects[obj]=nil end end
	ui.colors[self.frame]=nil;if ui.appearanceObjects then ui.appearanceObjects[self.frame]=nil end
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
	if style=="dotted" then self.ui:_registerAppearance(b,"control",1) end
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
	local edge=ui:_stroke(box);inset(box,6)
	box.Focused:Connect(function() ui:_paint(edge,"Color","accent") end)
	box.FocusLost:Connect(function(enter) ui:_paint(edge,"Color","border");call(callback,box.Text,enter) end)
	return box
end
function Panel:Keybind(text, default, callback)
	local ui=self.ui;local row=self:_row(28)
	ui:_text(row,text,{Size=size(-110,28)})
	local b=ui:_button(row,"",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(104,28)})
	local edge=ui:_stroke(b)
	local bind={key=default or Enum.KeyCode.Unknown,button=b,callback=callback}
	function bind:Refresh() b.Text=keyName(self.key);ui:_paint(edge,"Color","border") end
	function bind:Set(key) self.key=key;self:Refresh();return self end
	function bind:Get() return self.key end
	bind:Refresh()
	b.Activated:Connect(function()
		if ui.listening then ui.listening:Refresh() end
		ui.listening=bind;b.Text="Press a key";ui:_paint(edge,"Color","accent")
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
	if type(node)~="table" or depth>256 then return nil end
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
	for _,child in ipairs(obj:GetDescendants()) do ui.colors[child]=nil;if ui.appearanceObjects then ui.appearanceObjects[child]=nil end end
	ui.colors[obj]=nil;if ui.appearanceObjects then ui.appearanceObjects[obj]=nil end;obj:Destroy()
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
			node.ratio=math.clamp(start+d/math.max(1,span-(ui.appearance and ui.appearance.dockGap or 5)),.12,.88)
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
			local gap=self.ui.appearance and self.ui.appearance.dockGap or 5
			local space=math.max(0,span-gap)
			local min=math.min(100,space*.35)
			local a=math.clamp(math.floor(space*node.ratio),min,math.max(min,space-min))
			local b=math.max(0,space-a)
			if node.axis=="x" then
				view.frame.Position=offset(x+a,y);view.frame.Size=offset(gap,h)
				visit(node.a,x,y,a,h);visit(node.b,x+a+gap,y,b,h)
			else
				view.frame.Position=offset(x,y+a);view.frame.Size=offset(w,gap)
				visit(node.a,x,y,w,a);visit(node.b,x,y+a+gap,w,b)
			end
		end
	end
	visit(self.tree,rail,0,math.max(0,area.X-rail),area.Y)
	-- Move detached panels before deleting stale views.
	for _,p in ipairs(self.panels) do
		if p.side=="floating" then
			if p.external then
				self.ui:_placeExternal(p)
			else
				p.frame.Parent=self.floating;p.frame.Visible=not p.autoHidden or p.peek==true
				self:_clampFloat(p)
			end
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
	local startLast,startAuto,startPeek=self.lastSide,self.autoHidden,self.peek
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
			self.side=startSide;self.lastSide=startLast;self.autoHidden=startAuto;self.peek=startPeek;self.x=oldX;self.y=oldY;t.tree=startTree;self:_refresh();t:_layout();return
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
		if a.icon and self.ui and self.ui.BindIcon then self.ui:BindIcon(b,a.icon) end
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
		local function currentIdle()
			local e=self.appearanceObjects and self.appearanceObjects[obj]
			return e and e.idle or idle
		end
		local animation
		obj.MouseEnter:Connect(function()
			if self.motionEnabled==false then return end
			if animation then animation:Cancel() end
			animation=game:GetService("TweenService"):Create(obj,TweenInfo.new(.12),{BackgroundTransparency=math.min(.95,currentIdle()+.10)})
			animation:Play()
		end)
		obj.MouseLeave:Connect(function()
			if animation then animation:Cancel() end
			obj.BackgroundTransparency=currentIdle()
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

-- Versioned layout persistence v0.6.0 -----------------------------------------
DockUI.VERSION="0.6.0"
local MAX_LAYOUT_BYTES=65536
DockUI.MAX_LAYOUT_BYTES=MAX_LAYOUT_BYTES

local function validIdentifier(name)
	return type(name)=="string" and #name>=1 and #name<=32 and name:match("^[%w_%-]+$")~=nil
end
DockUI.IsIdentifier=validIdentifier
local function shortString(v,max)
	return type(v)=="string" and #v<=max and v or nil
end
local function bounded(v,default,lo,hi)
	return math.clamp(finite(v,default),lo,hi)
end
local function validatedTree(node,known,seen,depth,budget)
	if node==nil then return nil end
	if type(node)~="table" or depth>256 or budget.count>=512 then error("Invalid docking tree") end
	budget.count=budget.count+1
	if node.kind=="stack" then
		if type(node.ids)~="table" or #node.ids<1 or #node.ids>128 then error("Invalid stack") end
		local ids={}
		for _,id in ipairs(node.ids) do
			if type(id)~="string" or not known[id] or seen[id] then error("Unknown or repeated panel in tree") end
			seen[id]=true;table.insert(ids,id)
		end
		return {kind="stack",ids=ids,active=table.find(ids,node.active) and node.active or ids[1]}
	elseif node.kind=="split" then
		if node.axis~="x" and node.axis~="y" then error("Invalid split axis") end
		if not node.a or not node.b then error("Incomplete split") end
		return {kind="split",axis=node.axis,ratio=bounded(node.ratio,.5,.12,.88),
			a=validatedTree(node.a,known,seen,depth+1,budget),b=validatedTree(node.b,known,seen,depth+1,budget)}
	end
	error("Unknown docking node")
end
-- Pure function usable on server, rejects unknown schemas and excessive trees.
function DockUI.ValidateLayout(data)
	local ok,clean=pcall(function()
		assert(type(data)=="table" and (data.version==1 or data.version==2 or data.version==3),"Unsupported layout version")
		assert(type(data.tabs)=="table","Layout tabs missing")
		local result={version=3,theme=shortString(data.theme,64) or "Graphite",tabs={},activeTab=shortString(data.activeTab,96)}
		local w=type(data.window)=="table" and data.window or {}
		result.window={x=bounded(w.x,0,-10000,10000),y=bounded(w.y,0,-10000,10000),
			w=bounded(w.w,1020,160,10000),h=bounded(w.h,660,120,10000)}
		local design=type(data.design)=="table" and data.design or {}
		result.design={density=DENSITY[design.density] and design.density or "Normal",fontScale=bounded(design.fontScale,1,.8,1.25),
			animations=design.animations~=false}
		result.visible=data.visible~=false;result.locked=data.locked==true
		local tabs,total=0,0
		for name,entries in pairs(data.tabs) do
			tabs=tabs+1
			assert(tabs<=32 and shortString(name,96) and type(entries)=="table","Invalid or excessive tabs")
			local dst={};local known={};result.tabs[name]=dst
			for id,record in pairs(entries) do
				if id~="_dockTree" then
					total=total+1
					assert(total<=256 and shortString(id,96) and type(record)=="table","Invalid or excessive panels")
					local side=validSide(record.side,"center")
					dst[id]={side=side,lastSide=validSide(record.lastSide,"center"),
						order=bounded(record.order,0,-10000,10000),x=bounded(record.x,0,-10000,10000),
						y=bounded(record.y,0,-10000,10000),w=bounded(record.w,320,100,10000),
						h=bounded(record.h,250,80,10000),collapsed=record.collapsed==true,autoHidden=record.autoHidden==true}
					known[id]=true
				end
			end
			dst._dockTree=validatedTree(entries._dockTree,known,{},0,{count=0})
		end
		if type(data.customTheme)=="table" then
			local palette={}
			for key in pairs(P.Graphite) do
				local color=data.customTheme[key]
				assert(type(color)=="string" and color:match("^#?%x%x%x%x%x%x$"),"Invalid theme token")
				palette[key]=color
			end
			result.customTheme=palette
		end
		return result
	end)
	if not ok then return nil,tostring(clean) end
	return clean
end
local priorGetLayout=DockUI.GetLayout
function DockUI:GetLayout()
	local data=priorGetLayout(self)
	data.version=3;data.visible=self.visible;data.locked=self.locked;data.design.animations=self.motionEnabled~=false
	local custom=self.customThemes and self.customThemes[self.theme]
	if custom then
		data.customTheme={}
		for key,value in pairs(custom) do
			-- Convert Color3 to hexadecimal without relying on platform-specific persistence.
			data.customTheme[key]=string.format("#%02X%02X%02X",math.floor(value.R*255+.5),math.floor(value.G*255+.5),math.floor(value.B*255+.5))
		end
	end
	return data
end
local priorApplyLayout=DockUI.ApplyLayout
function DockUI:ApplyLayout(data)
	local clean,err=DockUI.ValidateLayout(data)
	if not clean then return false,err end
	if clean.customTheme then
		local ok,message=self:RegisterTheme(clean.theme,clean.customTheme)
		if not ok then return false,message end
	end
	self.maximized=nil
	clean.version=2
	if not priorApplyLayout(self,clean) then return false,"Could not apply layout" end
	self:SetAnimations(clean.design.animations)
	self:SetLocked(clean.locked);self:SetVisible(clean.visible)
	return true
end
function DockUI.EncodeLayout(data)
	local clean,err=DockUI.ValidateLayout(data)
	if not clean then return nil,err end
	local ok,json=pcall(function() return game:GetService("HttpService"):JSONEncode(clean) end)
	if not ok then return nil,tostring(json) end
	if #json>MAX_LAYOUT_BYTES then return nil,"Layout exceeds 64 KiB" end
	return json
end
function DockUI.DecodeLayout(json)
	if type(json)~="string" or #json>MAX_LAYOUT_BYTES then return nil,"Invalid layout size" end
	local ok,data=pcall(function() return game:GetService("HttpService"):JSONDecode(json) end)
	if not ok then return nil,"Malformed JSON" end
	return DockUI.ValidateLayout(data)
end
function DockUI:ExportLayout() return DockUI.EncodeLayout(self:GetLayout()) end
function DockUI:ImportLayout(json)
	local data,err=DockUI.DecodeLayout(json)
	if not data then return false,err end
	return self:ApplyLayout(data)
end

-- Canonical fingerprint does not depend on JSON dictionary iteration order.
local function fingerprint(v)
	if type(v)~="table" then return type(v)..":"..tostring(v) end
	local keys={};for k in pairs(v) do table.insert(keys,k) end
	table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
	local chunks={}
	for _,k in ipairs(keys) do
		local key=tostring(k);local value=fingerprint(v[k])
		table.insert(chunks,#key..":"..key..#value..":"..value)
	end
	return "{"..table.concat(chunks).."}"
end
-- Multiple windows v0.7.0 -----------------------------------------------------
DockUI.VERSION="0.7.0"
local Manager={}
Manager.__index=Manager
local managerSerial=0
local function copyDict(t) local out={};for k,v in pairs(t or {}) do out[k]=v end;return out end
function DockUI.newManager(options)
	options=options or {}
	managerSerial=managerSerial+1
	local self=setmetatable({name=(options.name or "DockWorkspace").."_"..managerSerial,windows={},order={},
		active=nil,factories={},destroyed=false,theme=options.theme,density=options.density,
		baseDisplayOrder=bounded(options.displayOrder,40,0,10000)},Manager)
	self.input=UIS.InputBegan:Connect(function(input)
		if not starts(input) or self.destroyed then return end
		local at=pointer(input)
		for i=#self.order,1,-1 do
			local id=self.order[i];local ui=self.windows[id]
			if ui and not ui.unloaded then
				if ui.visible and (ui.modal or ui.commandDialog) then self:Focus(id);break end
				if ui._externalHit and ui:_externalHit(at) then self:Focus(id);break end
				local obj=ui.visible and ui.main or ui.restore
				local p,s=obj.AbsolutePosition,obj.AbsoluteSize
				if at.X>=p.X and at.Y>=p.Y and at.X<=p.X+s.X and at.Y<=p.Y+s.Y then
					self:Focus(id);break
				end
			end
		end
	end)
	return self
end
function Manager:_refresh()
	local hidden=0
	for i,id in ipairs(self.order) do
		local ui=self.windows[id]
		if ui then
			ui.gui.DisplayOrder=self.baseDisplayOrder+i
			if not ui.visible then
				hidden=hidden+1
				ui.restore.Position=UDim2.new(1,-12,0,12+(hidden-1)*38)
			end
		end
	end
end
function Manager:Focus(id)
	local ui=type(id)=="table" and id or self.windows[id]
	if not ui or ui.manager~=self or ui.unloaded then return false end
	id=ui.windowId
	if self.active and self.active~=ui then
		self.active:_cancelGesture()
		if self.active.listening then self.active.listening:Refresh();self.active.listening=nil end
	end
	local at=table.find(self.order,id);if at then table.remove(self.order,at) end
	table.insert(self.order,id);self.active=ui;self:_refresh()
	return true
end
function Manager:_removed(id,ui)
	if self.windows[id]~=ui then return end
	self.windows[id]=nil
	local index=table.find(self.order,id);if index then table.remove(self.order,index) end
	if self.active==ui then self.active=self.windows[self.order[#self.order]] end
	self:_refresh()
end
function Manager:CreateWindow(id,options,builder)
	assert(not self.destroyed,"Window manager destroyed")
	assert(validIdentifier(id),"Window ID must be alphanumeric, underscore or hyphen")
	assert(not self.windows[id],"Window ID already exists")
	assert(#self.order<16,"Window limit reached")
	local opts=copyDict(options)
	opts.name=self.name.."_"..id
	opts.title=opts.title or id;opts.theme=opts.theme or self.theme;opts.density=opts.density or self.density
	local ui=DockUI.new(opts)
	ui.manager=self;ui.windowId=id
	self.windows[id]=ui;table.insert(self.order,id)
	ui:OnUnload(function() self:_removed(id,ui) end)
	ui.titleBar.InputBegan:Connect(function(input) if starts(input) then self:Focus(id) end end)
	ui.restore.Activated:Connect(function() self:Focus(id) end)
	if #self.order>1 then
		local shift=math.min(120,(#self.order-1)*28)
		ui:_moveWindow(ui.main.Position.X.Offset+shift,ui.main.Position.Y.Offset+shift)
	end
	self:Focus(id)
	if type(builder)=="function" then
		local ok,err=pcall(builder,ui)
		if not ok then self:CloseWindow(id);error(err) end
	end
	return ui
end
function Manager:GetWindow(id) return self.windows[id] end
function Manager:CloseWindow(id)
	local ui=self.windows[id]
	if not ui then return false end
	self:_removed(id,ui);ui:Unload()
	return true
end
function Manager:SetTheme(name)
	local success=true
	for _,ui in pairs(self.windows) do if not ui:SetTheme(name) then success=false end end
	if success then self.theme=name end
	return success
end
function Manager:SetDensity(mode)
	if not DENSITY[mode] then return false end
	self.density=mode
	for _,ui in pairs(self.windows) do ui:SetDensity(mode) end
	return true
end
function Manager:Tile()
	local visible={}
	for _,id in ipairs(self.order) do local ui=self.windows[id];if ui and ui.visible then table.insert(visible,ui) end end
	if #visible==0 then return end
	local v=visible[1].root.AbsoluteSize
	local columns=math.ceil(math.sqrt(#visible))
	local rows=math.ceil(#visible/columns)
	local width,height=math.floor(v.X/columns),math.floor(v.Y/rows)
	for i,ui in ipairs(visible) do
		local x=((i-1)%columns)*width+4;local y=math.floor((i-1)/columns)*height+4
		ui.requestedSize=Vector2.new(math.max(1,width-8),math.max(1,height-8))
		ui:_fit(false);ui:_moveWindow(x,y)
	end
end
function Manager:Cascade()
	for i,id in ipairs(self.order) do
		local ui=self.windows[id]
		if ui and ui.visible then ui:Center();ui:_moveWindow(ui.main.Position.X.Offset+(i-1)*24,ui.main.Position.Y.Offset+(i-1)*24) end
	end
end
function Manager:GetWorkspace()
	local data={version=1,kind="DockUIWorkspace",order={},windows={},active=self.active and self.active.windowId}
	for _,id in ipairs(self.order) do
		local ui=self.windows[id]
		if ui and not ui.unloaded then table.insert(data.order,id);data.windows[id]=ui:GetLayout() end
	end
	return data
end
function Manager:ApplyWorkspace(data)
	if type(data)~="table" or data.version~=1 or data.kind~="DockUIWorkspace" or type(data.windows)~="table" then return false,"Invalid workspace" end
	local valid={};local count=0
	for id,layout in pairs(data.windows) do
		count=count+1
		if count>16 or not validIdentifier(id) then return false,"Invalid workspace window" end
		local clean,err=DockUI.ValidateLayout(layout)
		if not clean then return false,err end
		valid[id]=clean
	end
	for id,layout in pairs(valid) do
		local ui=self.windows[id]
		if ui then
			local ok,err=ui:ApplyLayout(layout)
			if not ok then return false,err end
		end
	end
	if type(data.order)=="table" then
		local order,seen={},{}
		for _,id in ipairs(data.order) do if type(id)=="string" and self.windows[id] and not seen[id] then seen[id]=true;table.insert(order,id) end end
		for _,id in ipairs(self.order) do if self.windows[id] and not seen[id] then seen[id]=true;table.insert(order,id) end end
		self.order=order
	end
	if self.windows[data.active] then self:Focus(data.active) else self:_refresh() end
	return true
end
function Manager:ExportWorkspace()
	local ok,value=pcall(function() return game:GetService("HttpService"):JSONEncode(self:GetWorkspace()) end)
	if not ok then return nil,tostring(value) end
	if #value>262144 then return nil,"Workspace exceeds 256 KiB" end
	return value
end
function Manager:ImportWorkspace(json)
	if type(json)~="string" or #json>262144 then return false,"Invalid workspace size" end
	local ok,value=pcall(function() return game:GetService("HttpService"):JSONDecode(json) end)
	if not ok then return false,"Malformed workspace JSON" end
	return self:ApplyWorkspace(value)
end
-- Explicit factory-backed transfer. Widgets can bind to the same application state.
function Manager:RegisterDockFactory(id,builder)
	assert(validIdentifier(id) and type(builder)=="function","Invalid dock factory")
	self.factories[id]=builder
end
function Manager:CreateDock(windowId,tabName,title,options,factoryId)
	local ui=self.windows[windowId]
	local builder=self.factories[factoryId]
	if not ui or not builder then return nil,"Unknown window or factory" end
	local panel=ui:Tab(tabName):Dock(title,options)
	local ok,err=pcall(builder,panel,ui)
	if not ok then panel:Destroy();return nil,tostring(err) end
	panel.factoryId=factoryId
	return panel
end
function Manager:TransferDock(panel,windowId,tabName)
	if not panel or panel.destroyed or panel.ui.manager~=self then return nil,"Panel not managed here" end
	local dest=self.windows[windowId]
	if not dest or dest==panel.ui then return nil,"Select another window" end
	if not self.factories[panel.factoryId] then return nil,"Dock has no registered factory" end
	local target=dest:Tab(tabName or panel.tab.name)
	if target.byId[panel.id] then return nil,"Destination already contains this ID" end
	local new,err=self:CreateDock(windowId,target.name,panel.title,{id=panel.id,side=panel.side,
		x=panel.x,y=panel.y,width=panel.floatW,height=panel.floatH,external=panel.external and copyDict(panel.external)},panel.factoryId)
	if not new then return nil,err end
	new:SetCollapsed(panel.collapsed)
	if panel.autoHidden then new:SetAutoHide(true) end
	panel:Destroy()
	self:Focus(windowId)
	return new
end
function Manager:Destroy()
	if self.destroyed then return end
	self.destroyed=true;self.input:Disconnect()
	local ids={};for _,id in ipairs(self.order) do table.insert(ids,id) end
	for _,id in ipairs(ids) do self:CloseWindow(id) end
	self.active=nil;table.clear(self.factories)
end
local windowVisible=DockUI.SetVisible
function DockUI:SetVisible(value)
	windowVisible(self,value)
	if self.manager then
		if self.visible then self.manager:Focus(self) else self.manager:_refresh() end
	end
end
function DockUI:Focus()
	if self.manager then return self.manager:Focus(self) end
	return not self.unloaded
end

-- Interaction and accessibility v0.8.0 ---------------------------------------
DockUI.VERSION="0.8.0"
function Panel:Focus()
	if self.destroyed or self.ui.unloaded then return false end
	local ui=self.ui
	ui:SetVisible(true);ui:Focus();ui:SelectTab(self.tab)
	if self.autoHidden then self.peek=true;self.x=119;self.y=4 end
	if self.side=="floating" then ui:_raise(self) else
		local leaf=Tree.find(self.tab.tree,self.id)
		if leaf then leaf.active=self.id end
	end
	self.tab:_layout()
	pcall(function() game:GetService("GuiService").SelectedObject=self.header end)
	return true
end
function DockUI:ToggleMaximized()
	if self.unloaded then return false end
	if self.maximized then
		local old=self.maximized
		self.maximized=nil;self.requestedSize=old.size;self:_fit(false);self:_moveWindow(old.x,old.y)
	else
		self.maximized={size=self.requestedSize,x=self.main.Position.X.Offset,y=self.main.Position.Y.Offset}
		local v=self.root.AbsoluteSize
		self.requestedSize=Vector2.new(math.max(1,v.X-16),math.max(1,v.Y-16));self:_fit(false);self:_moveWindow(8,8)
	end
	return true
end
function DockUI:RegisterCommand(id,title,callback,keywords)
	assert(validIdentifier(id) and type(callback)=="function","Invalid command")
	self.commands=self.commands or {}
	self.commands[id]={id=id,title=tostring(title),keywords=tostring(keywords or ""),run=callback}
	return self
end
function DockUI:RemoveCommand(id)
	if self.commands then self.commands[id]=nil end
end
function DockUI:_commandItems()
	local result={
		{id="center",title="Center window",run=function() self:Center() end},
		{id="maximize",title=self.maximized and "Restore window size" or "Maximize window",run=function() self:ToggleMaximized() end},
		{id="lock",title=self.locked and "Unlock layout" or "Lock layout",run=function() self:SetLocked(not self.locked) end},
		{id="undo",title="Undo layout",run=function() self:UndoLayout() end},
		{id="redo",title="Redo layout",run=function() self:RedoLayout() end},
	}
	for _,t in ipairs(self.tabs) do
		table.insert(result,{id="tab:"..t.name,title="Open tab: "..t.name,run=function() self:SelectTab(t) end})
		for _,p in ipairs(t.panels) do
			table.insert(result,{id="panel:"..t.name..":"..p.id,title="Focus panel: "..p.title,keywords=t.name,run=function() p:Focus() end})
		end
	end
	for _,c in pairs(self.commands or {}) do table.insert(result,c) end
	table.sort(result,function(a,b) return a.title<b.title end)
	return result
end
function DockUI:RunCommand(id)
	for _,c in ipairs(self:_commandItems()) do
		if c.id==id then call(c.run);return true end
	end
	return false
end
function DockUI:CloseCommandPalette()
	local dialog=self.commandDialog
	if not dialog then return end
	self.commandDialog=nil
	if dialog.box then pcall(function() dialog.box:ReleaseFocus() end) end
	if dialog.frame and dialog.frame.Parent then discard(self,dialog.frame) end
end
function DockUI:OpenCommandPalette()
	if self.unloaded then return false end
	self:SetVisible(true);self:Focus();self:_cancelGesture()
	self:CloseCommandPalette()
	local frame=self:_frame(self.root,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),
		BackgroundTransparency=.38,ZIndex=190,Active=true})
	local popup=self:_frame(frame,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.10),
		Size=UDim2.new(.88,0,.72,0),ClipsDescendants=true},"panel")
	make("UISizeConstraint",{MaxSize=Vector2.new(520,420)},popup);self:_stroke(popup)
	self:_text(popup,"Command palette",{Position=offset(10,4),Size=size(-50,26),Font=Enum.Font.BuilderSansBold})
	local close=self:_button(popup,"×",{Position=UDim2.new(1,-34,0,4),Size=offset(30,26)})
	local box=make("TextBox",{Position=offset(10,34),Size=size(-20,34),Text="",PlaceholderText="Search commands and panels",
		Font=Enum.Font.BuilderSans,TextSize=14,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left},popup)
	self:_paint(box,"BackgroundColor3","field");self:_paint(box,"TextColor3","text");self:_paint(box,"PlaceholderColor3","muted");inset(box,6)
	local results=self:_scroll(popup,{Position=offset(10,76),Size=UDim2.new(1,-20,1,-84)})
	list(results,3)
	local d={frame=frame,box=box,results=results,buttons={},items={},index=1,all=self:_commandItems()}
	self.commandDialog=d
	local function drawSelection()
		for i,b in ipairs(d.buttons) do
			self:_paint(b,"BackgroundColor3",d.index==i and "accent" or "field")
			self:_paint(b,"TextColor3",d.index==i and "ink" or "text")
		end
		local y=(d.index-1)*31
		local top=results.CanvasPosition.Y
		if y<top then results.CanvasPosition=Vector2.new(0,y)
		elseif y+31>top+results.AbsoluteSize.Y then results.CanvasPosition=Vector2.new(0,math.max(0,y+31-results.AbsoluteSize.Y)) end
	end
	function d.run(index)
		local item=d.items[index]
		if item then self:CloseCommandPalette();call(item.run) end
	end
	function d.move(delta)
		if #d.items==0 then return end
		d.index=math.clamp(d.index+delta,1,#d.items);drawSelection()
	end
	local function filter()
		for _,b in ipairs(d.buttons) do discard(self,b) end;d.buttons={};d.items={};d.index=1
		local q=string.lower(box.Text)
		for _,item in ipairs(d.all) do
			if string.find(string.lower(item.title.." "..(item.keywords or "")),q,1,true) and #d.items<80 then table.insert(d.items,item) end
		end
		for i,item in ipairs(d.items) do
			local b=self:_button(results,item.title,{Size=size(-5,28),LayoutOrder=i,TextXAlignment=Enum.TextXAlignment.Left})
			table.insert(d.buttons,b);b.Activated:Connect(function() d.run(i) end)
		end
		results.CanvasSize=offset(0,#d.items*31);results.CanvasPosition=Vector2.new(0,0)
		drawSelection()
	end
	close.Activated:Connect(function() self:CloseCommandPalette() end)
	box:GetPropertyChangedSignal("Text"):Connect(filter)
	box.FocusLost:Connect(function(enter) if enter and self.commandDialog==d then d.run(d.index) end end)
	filter()
	pcall(function() box:CaptureFocus() end)
	return true
end
function DockUI:_navKey(input,processed)
	if self.modal and input.KeyCode==Enum.KeyCode.Escape then
		if self.modal.Parent then discard(self,self.modal) end;self.modal=nil;return true
	end
	if self.commandDialog then
		local d=self.commandDialog
		if input.KeyCode==Enum.KeyCode.Escape then self:CloseCommandPalette()
		elseif input.KeyCode==Enum.KeyCode.Up then d.move(-1)
		elseif input.KeyCode==Enum.KeyCode.Down then d.move(1)
		elseif input.KeyCode==Enum.KeyCode.Return or input.KeyCode==Enum.KeyCode.KeypadEnter then d.run(d.index) end
		return true
	end
	if processed or UIS:GetFocusedTextBox() or self.listening then return false end
	local ctrl=UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
	if ctrl and input.KeyCode==Enum.KeyCode.P then self:OpenCommandPalette();return true end
	if ctrl and input.KeyCode==Enum.KeyCode.Z and self.history then self:UndoLayout();return true end
	if ctrl and input.KeyCode==Enum.KeyCode.Y and self.history then self:RedoLayout();return true end
	return false
end
-- Layout history: gesture completions and explicit panel/layout actions.
-- History does not recreate destroyed panels or undo application data changes.
function DockUI:EnableHistory(limit)
	self.history={limit=math.floor(bounded(limit,30,2,100)),items={},index=0,depth=0,applying=false}
	self:CheckpointLayout()
	return self
end
function DockUI:CheckpointLayout()
	local h=self.history
	if not h or h.applying then return false end
	local snap=self:GetLayout()
	local key=fingerprint(snap)
	if h.items[h.index] and h.items[h.index].key==key then return false end
	for i=#h.items,h.index+1,-1 do table.remove(h.items,i) end
	table.insert(h.items,{snapshot=snap,key=key})
	while #h.items>h.limit do table.remove(h.items,1) end
	h.index=#h.items
	return true
end
function DockUI:_historyStep(delta)
	local h=self.history
	if not h then return false,"History not enabled" end
	local index=h.index+delta
	if index<1 or index>#h.items then return false,"No layout history in that direction" end
	h.applying=true
	local ok,applied,err=pcall(self.ApplyLayout,self,h.items[index].snapshot)
	h.applying=false
	if not ok then return false,tostring(applied) end
	if applied then h.index=index;return true end
	return false,err
end
function DockUI:UndoLayout() return self:_historyStep(-1) end
function DockUI:RedoLayout() return self:_historyStep(1) end
local historyBegin=DockUI._begin
function DockUI:_begin(input,onMove,onEnd)
	return historyBegin(self,input,onMove,function(at,cancel)
		call(onEnd,at,cancel)
		if not cancel then self:CheckpointLayout() end
	end)
end
local function historyWrap(class,name,getUI)
	local previous=class[name]
	class[name]=function(obj,...)
		local ui=getUI(obj)
		local h=ui.history
		if not h or h.applying then return previous(obj,...) end
		h.depth=h.depth+1
		local result=table.pack(pcall(previous,obj,...))
		h.depth=h.depth-1
		if not result[1] then error(result[2],2) end
		if h.depth==0 and not ui.gesture then ui:CheckpointLayout() end
		return table.unpack(result,2,result.n)
	end
end
for _,method in ipairs({"Dock","Float","Split","SetAutoHide","SetCollapsed"}) do
	historyWrap(Panel,method,function(panel) return panel.ui end)
end
for _,method in ipairs({"ToggleMaximized","Center","SetTheme","SetDensity","SetFontScale","SetLocked","ApplyLayout"}) do
	historyWrap(DockUI,method,function(ui) return ui end)
end
local historyVisible=DockUI.SetVisible
function DockUI:SetVisible(value)
	if not value then self:CloseCommandPalette() end
	return historyVisible(self,value)
end
-- Native GuiButton selection enables Roblox's gamepad selection flow.
local navigationButton=DockUI._button
function DockUI:_button(parent,text,props,token)
	local obj=navigationButton(self,parent,text,props,token)
	obj.Selectable=(props==nil or props.Selectable~=false)
	return obj
end

-- Reliability, bounds and lifecycle v0.9.0 ----------------------------------
DockUI.VERSION="0.9.0"
local guardedTab=DockUI.Tab
function DockUI:Tab(name)
	assert(not self.unloaded,"UI unloaded")
	name=tostring(name)
	assert(#name>0 and #name<=96,"Invalid tab name")
	assert(self.byTab[name] or #self.tabs<32,"Tab limit reached")
	return guardedTab(self,name)
end
local guardedDock=Tab.Dock
function Tab:Dock(title,options)
	assert(not self.destroyed and not self.ui.unloaded,"Tab unavailable")
	local id=tostring(type(options)=="table" and options.id or title)
	assert(#id>0 and #id<=96 and id~="_dockTree","Invalid panel ID")
	local count=0
	for _,t in ipairs(self.ui.tabs) do count=count+#t.panels end
	assert(count<256,"Panel limit reached")
	return guardedDock(self,title,options)
end
local guardedRow=Panel._row
function Panel:_row(height)
	assert(not self.destroyed and not self.ui.unloaded,"Panel unavailable")
	return guardedRow(self,height)
end
local oldDestroyPanel=Panel.Destroy
function Panel:Destroy()
	if self.destroyed then return end
	-- Cancel first: a canceled drag restores the previous tree.
	self.ui:_cancelGesture()
	return oldDestroyPanel(self)
end
local safeSelectTab=DockUI.SelectTab
function DockUI:SelectTab(tab)
	local target=type(tab)=="string" and self.byTab[tab] or tab
	if type(target)~="table" or target.destroyed or target.ui~=self or self.unloaded then return false end
	safeSelectTab(self,target)
	return true
end
local batchLayout=Tab._layout
function Tab:_layout()
	if self.destroyed or self.destroying then return end
	if self.ui.batchDepth and self.ui.batchDepth>0 then self.layoutDirty=true;return end
	batchLayout(self)
end
function DockUI:BatchLayout(callback)
	assert(type(callback)=="function" and not self.unloaded,"Expected active UI and callback")
	self.batchDepth=(self.batchDepth or 0)+1
	local out=table.pack(pcall(callback,self))
	self.batchDepth=self.batchDepth-1
	if self.batchDepth==0 then
		for _,tab in ipairs(self.tabs) do if tab.layoutDirty then tab:_layout() end end
	end
	if not out[1] then return false,tostring(out[2]) end
	return true,table.unpack(out,2,out.n)
end
function Tab:Destroy()
	if self.destroyed or self==self.ui.home or self.ui.unloaded then return false end
	local ui=self.ui
	ui:_cancelGesture()
	self.destroying=true
	for i=#self.panels,1,-1 do self.panels[i]:Destroy() end
	self.destroying=false;self.destroyed=true
	ui.byTab[self.name]=nil
	local index=table.find(ui.tabs,self);if index then table.remove(ui.tabs,index) end
	if ui.current==self then ui:SelectTab(ui.home) end
	discard(ui,self.button);discard(ui,self.page)
	table.clear(self.views);table.clear(self.rects);table.clear(self.railButtons)
	self.tree=nil
	if ui.history then ui:EnableHistory(ui.history.limit) end
	ui:_updateStatus()
	return true
end
function DockUI:ValidateInvariants()
	local issues={}
	local function issue(s) table.insert(issues,s) end
	for _,tab in ipairs(self.tabs) do
		if self.byTab[tab.name]~=tab then issue("Tab index mismatch: "..tab.name) end
		local seen,walking={},{}
		local function walk(n,depth)
			if not n then return end
			if walking[n] or depth>256 then issue("Tree cycle/depth in "..tab.name);return end
			walking[n]=true
			if n.kind=="stack" then
				if #n.ids==0 or not table.find(n.ids,n.active) then issue("Invalid stack selection: "..tab.name) end
				for _,id in ipairs(n.ids) do
					if seen[id] then issue("Repeated dock: "..id) end
					seen[id]=true
					local p=tab.byId[id]
					if not p or p.side=="floating" then issue("Invalid tree membership: "..id) end
				end
			elseif n.kind=="split" then
				if not n.a or not n.b or (n.axis~="x" and n.axis~="y") then issue("Invalid split: "..tab.name) end
				walk(n.a,depth+1);walk(n.b,depth+1)
			else issue("Unknown node") end
			walking[n]=nil
		end
		walk(tab.tree,0)
		for _,p in ipairs(tab.panels) do
			if p.destroyed or tab.byId[p.id]~=p then issue("Panel index mismatch: "..p.id) end
			if p.side~="floating" and not seen[p.id] then issue("Dock missing from tree: "..p.id) end
			if p.autoHidden and p.side~="floating" then issue("Auto-hide panel attached to tree: "..p.id) end
		end
	end
	return #issues==0,issues
end
local lifecycleVisible=DockUI.SetVisible
function DockUI:SetVisible(value)
	if not value then
		if self.modal and self.modal.Parent then discard(self,self.modal);self.modal=nil end
		for _,entry in pairs(self.contextMenus or {}) do entry.close() end
	end
	return lifecycleVisible(self,value)
end
local lifecycleCleanup=DockUI._cleanup
function DockUI:_cleanup()
	if self.unloaded then return end
	self:CloseCommandPalette()
	for _,entry in pairs(self.contextMenus or {}) do entry.close() end
	lifecycleCleanup(self)
	if self.contextMenus then table.clear(self.contextMenus) end
	if self.commands then table.clear(self.commands) end
	self.history=nil
end
local cleanupNew=DockUI.new
function DockUI.new(options)
	local ui=cleanupNew(options)
	local elapsed=0
	ui:_connect(RunService.Heartbeat,function(dt)
		elapsed=elapsed+dt
		if elapsed<15 then return end
		elapsed=0
		-- Cleanup external widget destruction without scanning on every frame.
		for obj in pairs(ui.colors) do if not obj.Parent then ui.colors[obj]=nil end end
		for obj in pairs(ui.appearanceObjects or {}) do if not obj.Parent then ui.appearanceObjects[obj]=nil end end
	end)
	return ui
end
local oldRaise=DockUI._raise
function DockUI:_raise(panel)
	if self.floatOrder>=1000 then
		local all={}
		for _,t in ipairs(self.tabs) do for _,p in ipairs(t.panels) do if p.side=="floating" and not p.destroyed then table.insert(all,p) end end end
		table.sort(all,function(a,b) return a.frame.ZIndex<b.frame.ZIndex end)
		for i,p in ipairs(all) do p.frame.ZIndex=12+i end
		self.floatOrder=12+#all
	end
	oldRaise(self,panel)
end
local previousTile=Manager.Tile
function Manager:Tile()
	local count=0;local first
	for _,id in ipairs(self.order) do
		local w=self.windows[id]
		if w and w.visible then count=count+1;first=first or w end
	end
	if count==0 then return true end
	local viewport=first.root.AbsoluteSize
	local columns=math.ceil(math.sqrt(count));local rows=math.ceil(count/columns)
	if count>1 and (viewport.X/columns<348 or viewport.Y/rows<248) then return false,"Viewport too small for non-overlapping tiles" end
	previousTile(self)
	return true
end

-- Public API consolidation v1.0.0 ---------------------------------------------
DockUI.VERSION="1.0.0"
DockUI.LAYOUT_VERSION=3
DockUI.WORKSPACE_VERSION=1
function DockUI:GetVersion() return DockUI.VERSION end
function DockUI:GetTab(name) return self.byTab[name] end
function Tab:GetPanel(id) return self.byId[id] end
function DockUI:GetPanel(id,tabName)
	local tab=tabName==nil and self.home or self.byTab[tabName]
	return tab and tab.byId[id] or nil
end
function DockUI:SetTitle(title)
	self.title=tostring(title)
	self.titleBar.Text=self.title;self.restore.Text=self.title
	return self
end
function DockUI:SetWindowSize(width,height)
	self.maximized=nil
	self.requestedSize=Vector2.new(bounded(width,self.requestedSize.X,160,10000),bounded(height,self.requestedSize.Y,120,10000))
	self:_fit(false);self:CheckpointLayout();return self
end
function DockUI:SetWindowPosition(x,y)
	self.maximized=nil
	self:_moveWindow(finite(x,self.main.Position.X.Offset),finite(y,self.main.Position.Y.Offset))
	self:CheckpointLayout();return self
end
function DockUI:GetWindowRect()
	return {x=self.main.Position.X.Offset,y=self.main.Position.Y.Offset,w=self.main.AbsoluteSize.X,h=self.main.AbsoluteSize.Y}
end
function DockUI:Destroy() self:Unload() end
function Panel:SetTitle(title)
	if self.destroyed then return false end
	self.title=tostring(title);self.header.Text=self.title
	local node=Tree.find(self.tab.tree,self.id)
	local view=node and self.tab.views[node]
	if view and view.buttons and view.buttons[self.id] then view.buttons[self.id].Text=self.title end
	local rail=self.tab.railButtons[self];if rail then rail.Text=self.title end
	return true
end
function DockUI:ResetHistory() if self.history then self:EnableHistory(self.history.limit) end;return self end

-- Appearance engine v1.1.0 ---------------------------------------------------
DockUI.VERSION="1.1.0"
local APPEARANCE_DEFAULT={
	windowRadius=0,panelRadius=0,controlRadius=0,indicatorRadius=0,imageRadius=0,
	borderWidth=1,borderTransparency=0,windowTransparency=0,panelTransparency=0,controlTransparency=0,
	navigation="Top",sidebarWidth=145,header="Compact",showAvatar=true,showStatus=true,
	tabHeight=28,dockGap=5,windowPadding=0,scrollbarWidth=4,
}
local APPEARANCES={}
local function normalizeAppearance(values,base)
	values=type(values)=="table" and values or {}
	base=base or APPEARANCE_DEFAULT
	local out={}
	for k,v in pairs(APPEARANCE_DEFAULT) do out[k]=base[k]==nil and v or base[k] end
	for _,name in ipairs({"windowRadius","panelRadius","controlRadius","indicatorRadius","imageRadius"}) do
		out[name]=math.floor(bounded(values[name],out[name],0,36)+.5)
	end
	out.borderWidth=bounded(values.borderWidth,out.borderWidth,0,4)
	for _,name in ipairs({"borderTransparency","windowTransparency","panelTransparency","controlTransparency"}) do
		out[name]=bounded(values[name],out[name],0,.85)
	end
	out.sidebarWidth=math.floor(bounded(values.sidebarWidth,out.sidebarWidth,100,260)+.5)
	out.tabHeight=math.floor(bounded(values.tabHeight,out.tabHeight,24,42)+.5)
	out.dockGap=math.floor(bounded(values.dockGap,out.dockGap,3,14)+.5)
	out.windowPadding=math.floor(bounded(values.windowPadding,out.windowPadding,0,16)+.5)
	out.scrollbarWidth=math.floor(bounded(values.scrollbarWidth,out.scrollbarWidth,0,10)+.5)
	if values.navigation=="Top" or values.navigation=="Left" or values.navigation=="Right" then out.navigation=values.navigation end
	if values.header=="Compact" or values.header=="Profile" then out.header=values.header end
	for _,name in ipairs({"showAvatar","showStatus"}) do if type(values[name])=="boolean" then out[name]=values[name] end end
	return out
end
APPEARANCES.Square=normalizeAppearance({})
APPEARANCES.Soft=normalizeAppearance({windowRadius=8,panelRadius=5,controlRadius=4,indicatorRadius=4,imageRadius=6,windowPadding=4})
APPEARANCES.Rounded=normalizeAppearance({windowRadius=18,panelRadius=12,controlRadius=9,indicatorRadius=12,imageRadius=12,
	windowPadding=8,dockGap=8,tabHeight=32})
APPEARANCES.Pill=normalizeAppearance({windowRadius=20,panelRadius=15,controlRadius=30,indicatorRadius=30,imageRadius=24,
	windowPadding=9,dockGap=9,tabHeight=34})
APPEARANCES.Borderless=normalizeAppearance({borderWidth=0,windowPadding=4,dockGap=6})
APPEARANCES.Translucent=normalizeAppearance({windowRadius=14,panelRadius=10,controlRadius=6,indicatorRadius=6,imageRadius=9,
	windowTransparency=.23,panelTransparency=.18,controlTransparency=.15,borderTransparency=.4,windowPadding=6})
APPEARANCES.Sidebar=normalizeAppearance({windowRadius=12,panelRadius=8,controlRadius=6,indicatorRadius=8,imageRadius=10,
	navigation="Left",header="Profile",windowPadding=7,dockGap=8,sidebarWidth=144,tabHeight=33})
P.Midnight={background="#0D1020",toolbar="#151A2E",panel="#1C233B",field="#10152A",border="#303A58",
	text="#E3E9FB",muted="#99A6C8",accent="#A1A9F8",ink="#15182D",good="#89D6AD"}
P.Forest={background="#0E1613",toolbar="#16221C",panel="#1F2C23",field="#131B17",border="#34483C",
	text="#E4EFE7",muted="#9DB2A3",accent="#8FD5A5",ink="#13221A",good="#9AE3B6"}
P.Rose={background="#181216",toolbar="#221920",panel="#30232C",field="#1B141A",border="#533B48",
	text="#F4E7EE",muted="#C0A3B4",accent="#E6ABC9",ink="#2C1924",good="#9DDABC"}
local function appearanceCopy(t)
	local out={};for k,v in pairs(t) do out[k]=v end;return out
end
local function roundedRole(obj,role,a)
	if role=="window" then return a.windowRadius
	elseif role=="panel" or role=="chrome" then return a.panelRadius
	elseif role=="indicator" then return a.indicatorRadius
	elseif role=="image" then return a.imageRadius
	elseif role=="control" or role=="badge" then return a.controlRadius end
	return 0
end
local function alphaFor(role,a)
	if role=="window" then return a.windowTransparency end
	if role=="panel" or role=="chrome" then return a.panelTransparency end
	if role=="control" then return a.controlTransparency end
	return 0
end
function DockUI:_applyAppearanceObject(obj,entry)
	if not obj.Parent then return end
	local a=self.appearance or APPEARANCE_DEFAULT
	if entry.role=="stroke" then
		if obj.Thickness~=a.borderWidth then obj.Thickness=a.borderWidth end
		if obj.Transparency~=a.borderTransparency then obj.Transparency=a.borderTransparency end
		obj.Enabled=a.borderWidth>0
		return
	end
	if entry.role=="scroll" then if obj.ScrollBarThickness~=a.scrollbarWidth then obj.ScrollBarThickness=a.scrollbarWidth end;return end
	local radius=roundedRole(obj,entry.role,a)
	if entry.corner and not entry.corner.Parent then entry.corner=nil end
	if radius>0 and not entry.corner then
		entry.corner=make("UICorner",{CornerRadius=UDim.new(0,radius)},obj)
	elseif entry.corner and entry.lastRadius~=radius then entry.corner.CornerRadius=UDim.new(0,radius) end
	entry.lastRadius=radius
	if entry.alpha~=nil then
		local alpha=entry.alpha+(1-entry.alpha)*alphaFor(entry.role,a)
		if entry.idle~=alpha or obj.BackgroundTransparency~=alpha then obj.BackgroundTransparency=alpha end
		entry.idle=alpha
	end
end
function DockUI:_registerAppearance(obj,role,alpha)
	self.appearanceObjects=self.appearanceObjects or {}
	local entry=self.appearanceObjects[obj]
	if not entry then entry={role=role,alpha=alpha};self.appearanceObjects[obj]=entry
	else
		entry.role=role
		if alpha~=nil then entry.alpha=alpha end
	end
	self:_applyAppearanceObject(obj,entry)
	return obj
end
-- Public style role for developer-created GUI surfaces.
function DockUI:StyleObject(obj,role)
	local allowed={window=true,panel=true,chrome=true,control=true,indicator=true,image=true,badge=true,stroke=true,scroll=true}
	assert(allowed[role],"Invalid appearance role")
	local alpha
	if role~="stroke" and role~="scroll" then alpha=obj.BackgroundTransparency end
	return self:_registerAppearance(obj,role,alpha)
end
local appearanceFrame=DockUI._frame
function DockUI:_frame(parent,props,token)
	local obj=appearanceFrame(self,parent,props,token)
	if token and token~="background" and token~="panel" and token~="toolbar" and token~="field" then
		self:_registerAppearance(obj,"indicator",obj.BackgroundTransparency)
	elseif token then
		self:_registerAppearance(obj,token=="background" and "window" or token=="panel" and "panel" or token=="toolbar" and "chrome" or "control",obj.BackgroundTransparency)
	end
	return obj
end
local appearanceButton=DockUI._button
function DockUI:_button(parent,text,props,token)
	local b=appearanceButton(self,parent,text,props,token)
	return self:_registerAppearance(b,"control",b.BackgroundTransparency)
end
local appearanceStroke=DockUI._stroke
function DockUI:_stroke(obj,token)
	local line=appearanceStroke(self,obj,token)
	return self:_registerAppearance(line,"stroke")
end
local appearanceScroll=DockUI._scroll
function DockUI:_scroll(parent,props)
	return self:_registerAppearance(appearanceScroll(self,parent,props),"scroll")
end
local appearancePaint=DockUI._paint
function DockUI:_paint(obj,property,token)
	appearancePaint(self,obj,property,token)
	if property=="BackgroundColor3" and obj:IsA("TextBox") and not (self.appearanceObjects and self.appearanceObjects[obj]) then
		self:_registerAppearance(obj,"control",obj.BackgroundTransparency)
	end
end
function DockUI:RegisterAppearance(name,values)
	if type(name)~="string" or #name<1 or #name>48 or name=="Custom" or type(values)~="table" then return false,"Invalid appearance preset" end
	self.customAppearances=self.customAppearances or {}
	local base=APPEARANCES[values.preset] or self.customAppearances[values.preset] or APPEARANCE_DEFAULT
	self.customAppearances[name]=normalizeAppearance(values,base)
	return true
end
function DockUI:GetAppearances()
	local out={};for name in pairs(APPEARANCES) do table.insert(out,name) end
	for name in pairs(self.customAppearances or {}) do if not APPEARANCES[name] then table.insert(out,name) end end
	table.sort(out);return out
end
function DockUI:GetAppearance()
	return appearanceCopy(self.appearance or APPEARANCE_DEFAULT),self.appearanceName or "Square"
end
function DockUI:_updateNavCanvas(scroll,strip)
	local vertical=self.appearance and self.appearance.navigation~="Top"
	local extent=strip.AbsoluteContentSize
	scroll.CanvasSize=vertical and offset(0,extent.Y+8) or offset(extent.X+8,0)
end
function DockUI:_applyChrome()
	if self.unloaded or not self.pinnedList then return end
	local a=self.appearance or APPEARANCE_DEFAULT
	local margin=math.max(a.windowPadding,math.floor(a.windowRadius*.27))
	local width=self.main.AbsoluteSize.X
	local height=self.main.AbsoluteSize.Y
	if width<=1 then width=self.requestedSize.X end
	if height<=1 then height=self.requestedSize.Y end
	local bar=self.titleBar.Parent
	local footer=self.status.Parent
	local profile=a.header=="Profile"
	local headerH=profile and 70 or 38
	bar.Position=offset(margin,margin);bar.Size=UDim2.new(1,-margin*2,0,headerH)
	self.lockButton.Position=UDim2.new(1,-116,0,profile and 20 or 4)
	self.hideButton.Position=UDim2.new(1,-50,0,profile and 20 or 4)
	local showImage=profile and a.showAvatar
	self.profileIcon.Visible=showImage
	self.profileSubtitle.Visible=profile
	local titleX=showImage and 62 or 0
	self.titleBar.Position=offset(titleX,profile and 8 or 0)
	self.titleBar.Size=UDim2.new(1,-116-titleX,0,profile and 32 or 38)
	self.profileSubtitle.Position=offset(titleX+10,42);self.profileSubtitle.Size=UDim2.new(1,-126-titleX,0,18)
	footer.Position=UDim2.new(0,margin,1,-25-margin);footer.Size=UDim2.new(1,-margin*2,0,25)
	self.status.Visible=a.showStatus
	local navY=margin+headerH+5
	local contentBottom=25+margin+5
	local interiorHeight=math.max(0,height-navY-contentBottom)
	local innerWidth=math.max(1,width-margin*2)
	local pinnedCount=0
	for i,t in ipairs(self.tabs) do
		t.button.LayoutOrder=i
		if t.pinned then pinnedCount=pinnedCount+1;t.button.Parent=self.pinnedList else t.button.Parent=self.tabList end
	end
	self.pinnedList.Visible=pinnedCount>0
	local top=a.navigation=="Top"
	local dir=top and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	local scrolling=top and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
	self.navStrip.FillDirection=dir;self.pinnedStrip.FillDirection=dir
	self.tabList.ScrollingDirection=scrolling;self.pinnedList.ScrollingDirection=scrolling
	for _,t in ipairs(self.tabs) do t.button.Size=top and offset(math.clamp(#t.name*8+24,78,168),a.tabHeight) or size(-8,a.tabHeight) end
	if top then
		local navH=a.tabHeight+10
		local pinW=pinnedCount>0 and math.min(math.floor(innerWidth*.40),pinnedCount*120+8) or 0
		self.tabList.Position=offset(margin,navY);self.tabList.Size=UDim2.new(1,-margin*2-pinW-(pinW>0 and 4 or 0),0,navH)
		self.pinnedList.Position=UDim2.new(1,-margin-pinW,0,navY);self.pinnedList.Size=offset(pinW,navH)
		local topY=navY+navH+5
		self.workspace.Position=offset(margin+8,topY)
		self.workspace.Size=UDim2.new(1,-(margin+8)*2,1,-topY-contentBottom)
	else
		local navW=math.min(a.sidebarWidth,math.max(82,math.floor(innerWidth*.40)))
		local navX=a.navigation=="Left" and margin or width-margin-navW
		local pinH=pinnedCount>0 and math.min(math.floor(interiorHeight*.42),pinnedCount*(a.tabHeight+4)+8) or 0
		self.tabList.Position=offset(navX,navY);self.tabList.Size=UDim2.new(0,navW,1,-navY-contentBottom-pinH-(pinH>0 and 4 or 0))
		self.pinnedList.Position=UDim2.new(0,navX,1,-contentBottom-pinH);self.pinnedList.Size=offset(navW,pinH)
		local workX=a.navigation=="Left" and margin+navW+8 or margin+8
		self.workspace.Position=offset(workX,navY)
		self.workspace.Size=UDim2.new(1,-margin*2-navW-16,1,-navY-contentBottom)
	end
	self:_updateNavCanvas(self.tabList,self.navStrip)
	self:_updateNavCanvas(self.pinnedList,self.pinnedStrip)
end
function DockUI:_applyAppearance()
	for obj,entry in pairs(self.appearanceObjects or {}) do
		if obj.Parent then self:_applyAppearanceObject(obj,entry) else self.appearanceObjects[obj]=nil end
	end
	local previous=self.appearanceApplied
	local a=self.appearance
	local changed=not previous
	for _,key in ipairs({"navigation","header","windowPadding","windowRadius","sidebarWidth","tabHeight","showAvatar","showStatus","dockGap"}) do if not previous or previous[key]~=a[key] then changed=true end end
	self.appearanceApplied=appearanceCopy(a)
	if changed then self:_applyChrome();for _,tab in ipairs(self.tabs) do tab:RequestLayout() end end
	-- Subscribers are internal controls or developer callbacks.
	for _,callback in ipairs(self.appearanceListeners or {}) do call(callback,self:GetAppearance()) end
end
function DockUI:SetAppearance(value)
	local a,name
	if type(value)=="string" then
		a=(self.customAppearances and self.customAppearances[value]) or APPEARANCES[value]
		if not a then return false,"Unknown appearance" end
		name=value;a=appearanceCopy(a)
	elseif type(value)=="table" then
		local base=APPEARANCES[value.preset] or (self.customAppearances and self.customAppearances[value.preset]) or self.appearance or APPEARANCE_DEFAULT
		a=normalizeAppearance(value,base);name=type(value.name)=="string" and #value.name<=48 and value.name or "Custom"
	else return false,"Expected preset name or options" end
	self.appearance=a;self.appearanceName=name;self:_applyAppearance()
	return true
end
function DockUI:PatchAppearance(values)
	if type(values)~="table" then return false,"Expected appearance options" end
	self.appearance=normalizeAppearance(values,self.appearance or APPEARANCE_DEFAULT)
	self.appearanceName="Custom";self:_applyAppearance();return true
end
function DockUI:SetCornerRadius(radius)
	return self:PatchAppearance({windowRadius=radius,panelRadius=radius,controlRadius=radius,indicatorRadius=radius,imageRadius=radius})
end
function DockUI:OnAppearanceChanged(callback)
	assert(type(callback)=="function","Expected callback")
	self.appearanceListeners=self.appearanceListeners or {}
	table.insert(self.appearanceListeners,callback)
	return function() local i=table.find(self.appearanceListeners,callback);if i then table.remove(self.appearanceListeners,i) end end
end
local function imageUri(value)
	if type(value)=="number" and value>0 then return "rbxassetid://"..tostring(math.floor(value)) end
	if type(value)=="string" then
		if value:match("^%d+$") then return "rbxassetid://"..value end
		if value:match("^rbxassetid://%d+$") or value:match("^rbxthumb://") then return value end
	end
	return ""
end
function DockUI:SetIdentity(options)
	options=options or {}
	if options.title~=nil then self:SetTitle(options.title) end
	local player=Players.LocalPlayer
	local subtitle=options.subtitle
	if subtitle==nil then subtitle=player and player.Name and ("@"..player.Name) or "" end
	self.profileSubtitle.Text=tostring(subtitle)
	local image=imageUri(options.icon)
	if image=="" and options.avatar~=false and player and player.UserId then
		image="rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150"
	end
	self.profileImage.Image=image
	self.profileLetter.Visible=image==""
	self.profileLetter.Text=string.upper(string.sub(self.title,1,1))
	return self
end
local appearanceNew=DockUI.new
function DockUI.new(options)
	options=options or {}
	local ui=appearanceNew(options)
	ui.appearance=appearanceCopy(APPEARANCE_DEFAULT);ui.appearanceName="Square"
	ui.hideButton=ui.titleBar.Parent:FindFirstChild("DockUIHide")
	-- Older constructors already expose title/lock controls; locate hide via explicit name below.
	ui.profileIcon=ui:_frame(ui.titleBar.Parent,{Position=offset(8,8),Size=offset(52,52),Visible=false},"field")
	ui:_registerAppearance(ui.profileIcon,"image",0)
	ui.profileImage=make("ImageLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image=""},ui.profileIcon)
	ui:_registerAppearance(ui.profileImage,"image",1)
	ui.profileLetter=ui:_text(ui.profileIcon,"",{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextSize=24,Font=Enum.Font.BuilderSansBold},"accent")
	ui.profileSubtitle=ui:_text(ui.titleBar.Parent,"",{Visible=false,TextSize=13},"muted")
	ui.pinnedList=ui:_scroll(ui.main,{Visible=false,ScrollBarThickness=2})
	ui.pinnedStrip=list(ui.pinnedList,4,Enum.FillDirection.Horizontal);inset(ui.pinnedList,4)
	ui.pinnedStrip:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() ui:_updateNavCanvas(ui.pinnedList,ui.pinnedStrip) end)
	ui:_connect(ui.main:GetPropertyChangedSignal("AbsoluteSize"),function() ui:_applyChrome() end)
	for name,preset in pairs(options.appearances or {}) do ui:RegisterAppearance(name,preset) end
	ui:SetIdentity(options.identity or {})
	ui:SetAppearance(options.appearance or "Square")
	if options.appearanceSettings then ui:CreateAppearanceTab("Appearance",type(options.appearanceSettings)=="table" and options.appearanceSettings or {}) end
	return ui
end
local appearanceTab=DockUI.Tab
function DockUI:Tab(name,pinned)
	local tab=appearanceTab(self,name)
	if pinned~=nil then tab.pinned=pinned==true end
	if self.pinnedList then self:_applyChrome() end
	return tab
end
function Tab:SetPinned(value)
	self.pinned=value==true
	self.ui:_applyChrome()
	return self
end
local pinnedDestroy=Tab.Destroy
function Tab:Destroy()
	local ui=self.ui;local result=pinnedDestroy(self)
	if result then ui:_applyChrome() end
	return result
end
function Manager:SetAppearance(value)
	local ok=true
	for _,ui in pairs(self.windows) do if not ui:SetAppearance(value) then ok=false end end
	if ok then self.appearanceDefault=value end
	return ok
end
local appearanceManager=DockUI.newManager
function DockUI.newManager(options)
	local manager=appearanceManager(options)
	manager.appearanceDefault=options and options.appearance
	return manager
end
local appearanceCreateWindow=Manager.CreateWindow
function Manager:CreateWindow(id,options,builder)
	local opts=copyDict(options)
	if opts.appearance==nil then opts.appearance=self.appearanceDefault end
	return appearanceCreateWindow(self,id,opts,builder)
end
local validateAppearanceLayout=DockUI.ValidateLayout
function DockUI.ValidateLayout(data)
	local clean,err=validateAppearanceLayout(data)
	if not clean then return nil,err end
	if type(data.appearance)=="table" then
		clean.appearance=normalizeAppearance(data.appearance)
		clean.appearance.name=shortString(data.appearance.name,48) or "Custom"
	end
	if type(data.pinnedTabs)=="table" then
		clean.pinnedTabs={}
		local seen={}
		for _,name in ipairs(data.pinnedTabs) do
			if type(name)=="string" and clean.tabs[name] and not seen[name] then
				seen[name]=true;table.insert(clean.pinnedTabs,name)
			end
		end
	end
	return clean
end
local snapshotAppearance=DockUI.GetLayout
function DockUI:GetLayout()
	local data=snapshotAppearance(self)
	data.appearance=appearanceCopy(self.appearance or APPEARANCE_DEFAULT)
	data.appearance.name=self.appearanceName or "Square"
	data.pinnedTabs={}
	for _,tab in ipairs(self.tabs) do if tab.pinned then table.insert(data.pinnedTabs,tab.name) end end
	return data
end
local restoreAppearance=DockUI.ApplyLayout
function DockUI:ApplyLayout(data)
	local clean,err=DockUI.ValidateLayout(data)
	if not clean then return false,err end
	local ok,err=restoreAppearance(self,clean)
	if not ok then return false,err end
	if clean.pinnedTabs then
		for _,tab in ipairs(self.tabs) do tab.pinned=table.find(clean.pinnedTabs,tab.name)~=nil end
	end
	if clean.appearance then self:SetAppearance(clean.appearance) else self:_applyChrome() end
	return true
end
historyWrap(DockUI,"SetAppearance",function(ui) return ui end)
historyWrap(DockUI,"PatchAppearance",function(ui) return ui end)
historyWrap(DockUI,"ApplyLayout",function(ui) return ui end)
historyWrap(Tab,"SetPinned",function(tab) return tab.ui end)
local appearanceCleanup=DockUI._cleanup
function DockUI:_cleanup()
	if self.unloaded then return end
	appearanceCleanup(self)
	if self.appearanceObjects then table.clear(self.appearanceObjects) end
	if self.appearanceListeners then table.clear(self.appearanceListeners) end
end

-- Optional appearance editor & information components ------------------------
local FRIENDLY_KEYS={LeftControl="LCtrl",RightControl="RCtrl",LeftShift="LShift",RightShift="RShift",
	LeftAlt="LAlt",RightAlt="RAlt",Escape="Esc",Return="Enter",Backspace="Bksp",Delete="Del",
	One="1",Two="2",Three="3",Four="4",Five="5",Six="6",Seven="7",Eight="8",Nine="9",Zero="0"}
keyName=function(key) return key==Enum.KeyCode.Unknown and "None" or FRIENDLY_KEYS[key.Name] or key.Name end
function Panel:IdentityCard(title,subtitle,icon)
	local ui=self.ui;local row=self:_row(62)
	local card=ui:_frame(row,{Size=UDim2.fromScale(1,1)},"panel");ui:_stroke(card)
	local picture=ui:_frame(card,{Position=offset(6,6),Size=offset(50,50)},"field")
	ui:_registerAppearance(picture,"image",0)
	local url=imageUri(icon)
	local image=make("ImageLabel",{Image=url,Size=UDim2.fromScale(1,1),BackgroundTransparency=1},picture)
	ui:_registerAppearance(image,"image",1)
	if url=="" then
		ui:_text(picture,string.upper(string.sub(tostring(title),1,1)),{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,
			TextSize=22,Font=Enum.Font.BuilderSansBold},"accent")
	end
	local heading=ui:_text(card,title,{Position=offset(65,4),Size=size(-73,27),Font=Enum.Font.BuilderSansBold,TextSize=16})
	local note=ui:_text(card,subtitle or "",{Position=offset(65,31),Size=size(-73,24),TextSize=12},"muted")
	return {frame=card,title=heading,subtitle=note,image=image}
end
function Panel:Hub(name,icon)
	self:IdentityCard(name,"Application",icon)
	return self
end
function Panel:Game(options)
 options=options or {}
 local placeId=finite(game.PlaceId,0)
 local gameId=finite(game.GameId,0)
 local icon=gameId>0 and ("rbxthumb://type=GameIcon&id="..gameId.."&w=150&h=150") or nil
 self:IdentityCard(options.title or game.Name or "Current game","Place "..placeId,icon)
 return self
end
function Panel:Profile(player,options)
	player=player or Players.LocalPlayer;options=options or {}
	if not player then return self end
	local icon
	if options.avatar~=false and player.UserId then icon="rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150" end
	self:IdentityCard(options.title or player.DisplayName or player.Name or "Player",options.subtitle or (player.Name and ("@"..player.Name) or ""),icon)
	return self
end
function Panel:Image(asset,options)
	options=options or {}
	local row=self:_row(bounded(options.height,100,32,500))
	local img=make("ImageLabel",{Image=imageUri(asset),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
		ScaleType=Enum.ScaleType.Fit},row)
	self.ui:_registerAppearance(img,"image",1)
	return img
end
function Panel:Badge(text,kind)
	local ui=self.ui;local row=self:_row(26)
	local surface=ui:_frame(row,{Size=UDim2.fromScale(1,1),BackgroundTransparency=.16},"field")
	ui:_registerAppearance(surface,"badge",.16);ui:_stroke(surface)
	local b=ui:_text(surface,text,{Position=offset(14,0),Size=size(-19,26),Font=Enum.Font.BuilderSansMedium},"text")
	local stripe=ui:_frame(surface,{Position=offset(5,5),Size=offset(3,16)},"accent")
	if kind=="ok" or kind=="success" then ui:_paint(stripe,"BackgroundColor3","good")
	elseif kind=="warn" or kind=="warning" then ui.colors[stripe].BackgroundColor3=nil;stripe.BackgroundColor3=Color3.fromRGB(214,151,51)
	elseif kind=="error" or kind=="danger" then ui.colors[stripe].BackgroundColor3=nil;stripe.BackgroundColor3=Color3.fromRGB(219,92,100) end
	return b
end
function Panel:ButtonGroup(actions,options)
	actions=actions or {};options=options or {}
	local ui=self.ui;local row=self:_row(32)
	local minWidth=bounded(options.minWidth,120,70,240)
	local buttons={}
	for i,a in ipairs(actions) do
		local b=ui:_button(row,a.text or a[1] or "Action",{},a.style=="primary" and "accent" or "field")
		ui:_stroke(b)
		if a.style=="outline" or a.style=="dotted" then ui:_registerAppearance(b,"control",1) end
		buttons[i]=b;if a.icon and self.ui and self.ui.BindIcon then self.ui:BindIcon(b,a.icon) end
		b.Activated:Connect(function() call(a.callback or a[2]) end)
	end
	local function resize()
		if not row.Parent then return end
		local width=math.max(1,row.AbsoluteSize.X)
		local cols=math.max(1,math.min(#buttons,math.floor((width+5)/(minWidth+5))))
		local w=math.max(1,math.floor((width-(cols-1)*5)/cols))
		for i,b in ipairs(buttons) do
			b.Position=offset(((i-1)%cols)*(w+5),math.floor((i-1)/cols)*35)
			b.Size=offset(w,30)
		end
		row.Size=size(-5,math.max(30,math.ceil(#buttons/cols)*35-5))
	end
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize);resize()
	return buttons
end
function DockUI:SetAccentColor(color)
	if typeof(color)~="Color3" then return false end
	local tokens={}
	for key,value in pairs(self.palette) do tokens[key]=value end
	tokens.accent=color
	local luminance=.2126*color.R+.7152*color.G+.0722*color.B
	tokens.ink=luminance>.5 and Color3.fromRGB(15,18,22) or Color3.fromRGB(244,247,252)
	local ok=self:RegisterTheme("Custom accent",tokens)
	return ok and self:SetTheme("Custom accent")
end
function Panel:AppearanceControls(options)
	options=options or {};local ui=self.ui
	local controls={}
	local presets=ui:GetAppearances();table.insert(presets,"Custom")
	local _,current=ui:GetAppearance()
	local function patch(key)
		return function(value) ui:PatchAppearance({[key]=value}) end
	end
	controls.preset=self:Dropdown("Window appearance",presets,table.find(presets,current) and current or "Custom",function(value)
		if value~="Custom" then ui:SetAppearance(value) end
	end)
	local themes=ui:GetThemes()
	if not table.find(themes,"Custom accent") then table.insert(themes,"Custom accent") end
	controls.theme=self:Dropdown("Color theme",themes,ui.theme,function(value)
		if value=="Custom accent" and not (ui.customThemes and ui.customThemes[value]) then ui:SetAccentColor(ui.palette.accent) else ui:SetTheme(value) end
		if controls.accent then controls.accent:Set(ui.palette.accent,true) end
	end)
	controls.navigation=self:Dropdown("Tab navigation",{"Top","Left","Right"},ui.appearance.navigation,patch("navigation"))
	controls.header=self:Dropdown("Header",{"Compact","Profile"},ui.appearance.header,patch("header"))
	self:Separator()
	self:Label("Geometry")
	for _,item in ipairs({
		{"windowRadius","Window corners",0,36,1},
		{"panelRadius","Panel corners",0,36,1},
		{"controlRadius","Control corners",0,36,1},
		{"indicatorRadius","Slider / switch corners",0,30,1},
		{"imageRadius","Image corners",0,36,1},
		{"dockGap","Dock spacing",3,14,1},
		{"windowPadding","Window padding",0,16,1},
		{"sidebarWidth","Sidebar width",100,260,5},
		{"tabHeight","Tab height",24,42,1},
	}) do
		controls[item[1]]=self:Slider(item[2],item[3],item[4],ui.appearance[item[1]],patch(item[1]),item[5])
	end
	self:Separator()
	self:Label("Surfaces")
	for _,item in ipairs({
		{"borderWidth","Border thickness",0,4,.25},
		{"borderTransparency","Border transparency",0,.85,.05},
		{"windowTransparency","Window transparency",0,.85,.05},
		{"panelTransparency","Panel transparency",0,.85,.05},
		{"controlTransparency","Control transparency",0,.85,.05},
		{"scrollbarWidth","Scrollbar width",0,10,1},
	}) do
		controls[item[1]]=self:Slider(item[2],item[3],item[4],ui.appearance[item[1]],patch(item[1]),item[5])
	end
	self:Separator()
	controls.density=self:Dropdown("Density",{"Compact","Normal","Comfortable"},ui.density,function(v) ui:SetDensity(v) end)
	controls.fontScale=self:Slider("Font scale",.8,1.25,ui.fontScale or 1,function(v) ui:SetFontScale(v) end,.05)
	controls.showAvatar=self:Toggle("Profile avatar",ui.appearance.showAvatar,patch("showAvatar"))
	controls.showStatus=self:Toggle("Status readout",ui.appearance.showStatus,patch("showStatus"))
	controls.animations=self:Toggle("UI animations",ui.motionEnabled~=false,function(v) ui:SetAnimations(v) end)
	if options.accent~=false then controls.accent=self:ColorPicker("Custom accent",ui.palette.accent,function(v) ui:SetAccentColor(v);controls.theme:Set("Custom accent",true) end) end
	self:ButtonGroup({{text="Reset shape",callback=function() ui:SetAppearance("Square") end},
		{text="Round all",callback=function() ui:SetCornerRadius(12) end}})
	local unsubscribe=ui:OnAppearanceChanged(function(data,name)
		if self.destroyed then return end
		for key,value in pairs(data) do if controls[key] and controls[key].Set then controls[key]:Set(value,true) end end
		controls.preset:Set(table.find(presets,name) and name or "Custom",true)
	end)
	self.frame.Destroying:Connect(unsubscribe)
	return controls
end
function DockUI:CreateAppearanceTab(name,options)
	options=options or {}
	local tab=self:Tab(name or "Appearance",options.pinned~=false)
	local panel=tab:GetPanel("_appearance_controls")
	if panel then return tab,panel end
	panel=tab:Dock("Appearance editor",{id="_appearance_controls",side="center"})
	panel:AppearanceControls(options)
	if options.preview~=false then
		local preview=tab:Dock("Live preview",{id="_appearance_preview",side="right"})
		preview:Hub("DockUI","")
		preview:Label("Changes are applied immediately to this window and its docks.")
		preview:Badge("Ready","ok");preview:Badge("Warning","warn")
		preview:Button("Primary action",function() self:Notify("Preview action") end,"primary")
		preview:Button("Outline action",function() self:Notify("Preview action") end,"dotted")
		preview:Toggle("Example toggle",true,function() end)
		preview:Slider("Example slider",0,100,60,function() end)
		preview:Dropdown("Example select",{"Default","Alternative"},"Default",function() end)
		preview:Input("Example input","Type a value",function() end)
	end
	return tab,panel
end

-- v1.2.0: local icon renderer, compatible with Footagesus Icons v2 data.
DockUI.VERSION="1.2.0"
local BUILTIN_ICONS={
	["house"]="rbxassetid://98755624629571",
	["info"]="rbxassetid://124560466474914",
	["search"]="rbxassetid://121018724060431",
	["settings-2"]="rbxassetid://135684703553372",
	["settings"]="rbxassetid://80758916183665",
	["palette"]="rbxassetid://86350350950064",
	["panel-bottom"]="rbxassetid://132127145048511",
	["panel-left"]="rbxassetid://97419752870313",
	["panel-right"]="rbxassetid://116365035443156",
	["panel-top"]="rbxassetid://75838479462875",
	["panels-top-left"]="rbxassetid://79858853850600",
	["minimize-2"]="rbxassetid://116269596042539",
	["minus"]="rbxassetid://118026365011536",
	["monitor"]="rbxassetid://72664649203050",
	["move"]="rbxassetid://116138709011735",
	["keyboard"]="rbxassetid://121474456068237",
	["layout-dashboard"]="rbxassetid://139929981863901",
	["layout-grid"]="rbxassetid://81344910161871",
	["layout-template"]="rbxassetid://115564446417985",
	["pin-off"]="rbxassetid://127696372451750",
	["list"]="rbxassetid://113179976918783",
	["maximize-2"]="rbxassetid://73085922906397",
	["menu"]="rbxassetid://77021539815611",
	["folder"]="rbxassetid://80846616596607",
	["gamepad-2"]="rbxassetid://92483947987410",
	["user"]="rbxassetid://81589895647169",
	["wrench"]="rbxassetid://112148279212860",
	["x"]="rbxassetid://110786993356448",
	["lock-open"]="rbxassetid://93597915325122",
	["lock"]="rbxassetid://134724289526879",
	["chevron-down"]="rbxassetid://134243273101015",
	["circle-check"]="rbxassetid://85262178816537",
	["chevron-right"]="rbxassetid://92473583511724",
	["chevron-up"]="rbxassetid://122444883127455",
	["redo-2"]="rbxassetid://70451039017914",
	["refresh-cw"]="rbxassetid://138133190015277",
	["circle-x"]="rbxassetid://76821953846248",
	["image"]="rbxassetid://112751259236831",
	["triangle-alert"]="rbxassetid://125920361880643",
	["undo-2"]="rbxassetid://113885292059932",
	["command"]="rbxassetid://93648221906330",
	["copy"]="rbxassetid://78979572434545",
	["activity"]="rbxassetid://94212016861936",
	["external-link"]="rbxassetid://129331830773832",
	["eye-off"]="rbxassetid://135928786788378",
	["eye"]="rbxassetid://100033680381365",
	["square"]="rbxassetid://86304921356806",
	["arrow-right"]="rbxassetid://113692007244654",
	["arrow-up-right"]="rbxassetid://129280608535523",
	["grip-vertical"]="rbxassetid://137183678565296",
	["grip"]="rbxassetid://109058783556768",
	["check"]="rbxassetid://93898873302694",
	["arrow-left"]="rbxassetid://102531941843733",
	["pin"]="rbxassetid://120978111007514",
	["plus"]="rbxassetid://111774323017047",
	["file-code"]="rbxassetid://130978036895504",
	["save"]="rbxassetid://126116963775616",
	["arrow-down-left"]="rbxassetid://102899325237364",
}
local ICON_ALIASES={add="plus",remove="minus",close="x",refresh="refresh-cw",arrowRight="arrow-right",arrowDown="chevron-down",arrowUp="chevron-up",expand="arrow-up-right",dock="arrow-down-left",collapse="minus"}
local TAB_ICONS={Home="house",Settings="settings",Appearance="palette",Components="layout-grid",Windows="panels-top-left",Layout="layout-template",Diagnostics="activity",Interaction="keyboard",About="info",Icons="image"}
local function iconUri(v)
 if type(v)=="number" and v>0 and v%1==0 then v=string.format("%.0f",v) end
 if type(v)~="string" then return nil end
 if v:match("^%d+$") then v="rbxassetid://"..v end
 return v:match("^rbxassetid://%d+$") and v or nil
end
local function iconVector(v)
 local ok,x,y=pcall(function() return v.X,v.Y end)
 if ok and type(x)=="number" and type(y)=="number" and x>=0 and y>=0 then
  return Vector2.new(math.min(x,16384),math.min(y,16384))
 end
 return Vector2.new(0,0)
end
local function iconData(v)
 local meta=type(v)=="table" and (v[2] or v) or {}
 if type(meta)~="table" then meta={} end
 local uri=iconUri(type(v)=="table" and (v[1] or v.Image) or v)
 if not uri then return nil end
 return {Image=uri,ImageRectSize=iconVector(meta.ImageRectSize),ImageRectOffset=iconVector(meta.ImageRectPosition or meta.ImageRectOffset)}
end
function DockUI:ResolveIcon(name,pack)
 if type(name)~="string" or #name>100 then return nil end
 local explicit,n=name:match("^([%w_-]+):([%w_-]+)$")
 if explicit then pack=explicit;name=n end
 name=ICON_ALIASES[name] or name
 pack=string.lower(pack or self.iconPack or "lucide")
 local provider=self.iconProvider
 if provider then
  for _,method in ipairs({"Icon2","GetIcon"}) do
   if type(provider[method])=="function" then
    local ok,data=pcall(provider[method],name,pack)
    local normalized=ok and iconData(data)
    if normalized then return normalized end
   end
  end
 end
 local localPack=self.iconPacks and self.iconPacks[pack]
 return iconData(localPack and localPack[name] or BUILTIN_ICONS[name])
end
function DockUI:GetIconPacks()
 local names={lucide=true}
 for k in pairs(self.iconPacks or {}) do names[k]=true end
 local types=self.iconProvider and self.iconProvider.IconsType
 if type(types)=="table" then
  for k,v in pairs(types) do
   if type(v)=="string" then names[string.lower(v)]=true
   elseif type(k)=="string" then names[string.lower(k)]=true end
  end
 end
 local out={};for k in pairs(names) do table.insert(out,k) end;table.sort(out);return out
end
function DockUI:_renderIconBinding(button,entry)
 if entry.overlay then discard(self,entry.overlay);entry.overlay=nil end
 button.TextTransparency=entry.original
 if self.iconsEnabled==false then return end
 local d=self:ResolveIcon(entry.name,entry.pack)
 if not d then return end
 local n=entry.size or self.iconSize or 16
 local layer=make("Frame",{Name="DockUIIcon",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=button.ZIndex+1},button)
 entry.overlay=layer
 local image=make("ImageLabel",{Name="Glyph",BackgroundTransparency=1,Active=false,Size=offset(n,n),
  AnchorPoint=Vector2.new(entry.only and .5 or 0,.5),Position=entry.only and UDim2.fromScale(.5,.5) or UDim2.new(0,5,.5,0),
  Image=d.Image,ImageRectSize=d.ImageRectSize,ImageRectOffset=d.ImageRectOffset,ScaleType=Enum.ScaleType.Fit,
  ImageColor3=button.TextColor3,ZIndex=layer.ZIndex},layer)
 entry.glyph=image;entry.label=nil
 if not entry.only then
  entry.label=make("TextLabel",{BackgroundTransparency=1,Active=false,Position=offset(n+11,0),Size=UDim2.new(1,-n-14,1,0),
   Text=button.Text,TextColor3=button.TextColor3,Font=button.Font,TextSize=button.TextSize,TextXAlignment=Enum.TextXAlignment.Left,
   TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=layer.ZIndex},layer)
 end
 button.TextTransparency=1
end
function DockUI:BindIcon(button,name,options)
 options=options or {};self.iconBindings=self.iconBindings or {}
 local entry=self.iconBindings[button]
 if not entry then
  entry={original=button.TextTransparency or 0};self.iconBindings[button]=entry
  for _,p in ipairs({"Text","TextColor3","TextSize","Font"}) do
   button:GetPropertyChangedSignal(p):Connect(function()
    if entry.overlay and entry.overlay.Parent then
     if entry.label then entry.label[p]=button[p] end
     if p=="TextColor3" then entry.glyph.ImageColor3=button.TextColor3 end
    end
   end)
  end
  button.Destroying:Connect(function() if self.iconBindings then self.iconBindings[button]=nil end end)
 end
 if entry.name==name and entry.only==(options.only==true) and entry.pack==options.pack and entry.size==options.size then return button end
 entry.name=name;entry.only=options.only==true;entry.pack=options.pack;entry.size=options.size
 self:_renderIconBinding(button,entry)
 return button
end
function DockUI:_refreshIcons()
 for button,entry in pairs(self.iconBindings or {}) do
  if button.Parent then self:_renderIconBinding(button,entry) else self.iconBindings[button]=nil end
 end
 self:_applyChrome()
end
function DockUI:SetIconProvider(provider)
 if provider~=nil and (type(provider)~="table" or (type(provider.Icon2)~="function" and type(provider.GetIcon)~="function")) then return false,"Invalid icon provider" end
 self.iconProvider=provider;self:_refreshIcons();return true
end
function DockUI:RegisterIconPack(name,icons)
 if type(name)~="string" or not name:match("^[%w_-]+$") or type(icons)~="table" then return false,"Invalid icon pack" end
 local pack={}
 for k,v in pairs(icons) do if type(k)=="string" and iconData(v) then pack[k]=v end end
 self.iconPacks=self.iconPacks or {};self.iconPacks[string.lower(name)]=pack;self:_refreshIcons();return true
end
function DockUI:SetIconPack(name)
 if type(name)~="string" or #name>48 or not name:match("^[%w_-]+$") then return false,"Invalid icon pack" end
 self.iconPack=string.lower(name);self:_refreshIcons();return true
end
function DockUI:SetIconsEnabled(enabled)
 self.iconsEnabled=enabled==true;self:_refreshIcons();return self
end
function DockUI:SetIconSize(n)
 self.iconSize=math.floor(bounded(n,16,12,24)+.5);self:_refreshIcons();return self
end
local iconChrome=DockUI._applyChrome
function DockUI:_applyChrome()
 iconChrome(self)
 if self.appearance and self.appearance.navigation=="Top" and self.iconsEnabled~=false then
  for _,tab in ipairs(self.tabs) do
   if tab.icon and self:ResolveIcon(tab.icon) then tab.button.Size=offset(math.clamp(#tab.name*8+44,90,208),self.appearance.tabHeight) end
  end
 end
end
function Tab:SetIcon(name)
 self.icon=name;self.ui:BindIcon(self.button,name);self.ui:_applyChrome();return self
end
function Panel:SetIcon(name)
 self.icon=name;self.ui:BindIcon(self.header,name);return self
end
local iconTab=DockUI.Tab
function DockUI:Tab(name,options,icon)
 local pinned=options
 if type(options)=="table" then pinned=options.pinned;icon=options.icon end
 local tab=iconTab(self,name,pinned)
 if icon~=nil or not tab.icon then tab:SetIcon(icon or TAB_ICONS[name] or "folder") end
 return tab
end
local iconDock=Tab.Dock
function Tab:Dock(title,options)
 local p=iconDock(self,title,options)
 if type(options)=="table" and options.icon then p:SetIcon(options.icon) end
 return p
end
local iconRefresh=Panel._refresh
function Panel:_refresh()
 iconRefresh(self)
 local ui=self.ui
 ui:BindIcon(self.pinButton,self.autoHidden and "pin-off" or "pin",{only=true,size=14})
 ui:BindIcon(self.dockButton,self.side=="floating" and "arrow-down-left" or "arrow-up-right",{only=true,size=14})
 ui:BindIcon(self.collapse,self.collapsed and "plus" or "minus",{only=true,size=14})
 ui:BindIcon(self.grip,"grip",{only=true,size=12})
end
local iconLock=DockUI.SetLocked
function DockUI:SetLocked(value)
 iconLock(self,value)
 self:BindIcon(self.lockButton,self.locked and "lock" or "lock-open",{only=true})
end
local iconButton=Panel.Button
function Panel:Button(text,callback,style,icon)
 local button=iconButton(self,text,callback,style)
 if icon then self.ui:BindIcon(button,icon) end
 return button
end
function Panel:IconButton(icon,text,callback,style)
 return self:Button(text,callback,style,icon)
end
local iconAppearance=Panel.AppearanceControls
function Panel:AppearanceControls(options)
 local controls=iconAppearance(self,options);local ui=self.ui
 self:Separator()
 controls.iconsEnabled=self:Toggle("Show icons",ui.iconsEnabled~=false,function(v) ui:SetIconsEnabled(v) end)
 controls.iconSize=self:Slider("Icon size",12,24,ui.iconSize or 16,function(v) ui:SetIconSize(v) end)
 controls.iconPack=self:Dropdown("Icon pack",ui:GetIconPacks(),ui.iconPack or "lucide",function(v) ui:SetIconPack(v) end)
 return controls
end
local iconNew=DockUI.new
function DockUI.new(options)
 options=options or {};local opts=copyDict(options);opts.appearanceSettings=nil;local ui=iconNew(opts)
 ui.iconsEnabled=options.iconsEnabled~=false
 ui.iconSize=math.floor(bounded(options.iconSize,16,12,24)+.5)
 ui.iconPack=type(options.iconPack)=="string" and string.lower(options.iconPack) or "lucide"
 if type(options.icons)=="table" then ui.iconProvider=options.icons end
 ui:BindIcon(ui.lockButton,ui.locked and "lock" or "lock-open",{only=true})
 ui:BindIcon(ui.hideButton,"minus",{only=true})
 ui:BindIcon(ui.resizeGrip,"grip",{only=true})
 ui:_refreshIcons()
 if options.appearanceSettings then ui:CreateAppearanceTab("Appearance",type(options.appearanceSettings)=="table" and options.appearanceSettings or {}) end
 return ui
end
local iconCleanup=DockUI._cleanup
function DockUI:_cleanup()
 iconCleanup(self)
 if self.iconBindings then table.clear(self.iconBindings) end
 self.iconProvider=nil
end
-- Icon preferences travel with manual, local snapshots.
local validateIcons=DockUI.ValidateLayout
function DockUI.ValidateLayout(data)
 local clean,err=validateIcons(data)
 if not clean then return nil,err end
 if type(data.icons)=="table" then
  local p=data.icons.pack
  clean.icons={enabled=data.icons.enabled~=false,size=math.floor(bounded(data.icons.size,16,12,24)+.5),
   pack=type(p)=="string" and #p<=48 and p:match("^[%w_-]+$") and string.lower(p) or "lucide"}
 end
 return clean
end
local iconSnapshot=DockUI.GetLayout
function DockUI:GetLayout()
 local data=iconSnapshot(self)
 data.icons={enabled=self.iconsEnabled~=false,size=self.iconSize or 16,pack=self.iconPack or "lucide"}
 return data
end
local iconRestore=DockUI.ApplyLayout
function DockUI:ApplyLayout(data)
 local clean,err=DockUI.ValidateLayout(data)
 if not clean then return false,err end
 local ok,why=iconRestore(self,clean)
 if not ok then return false,why end
 if clean.icons then
  self.iconsEnabled=clean.icons.enabled;self.iconSize=clean.icons.size;self.iconPack=clean.icons.pack
  self:_refreshIcons()
 end
 return true
end

-- v1.3.0: detached docks, window-edge and viewport-edge placement.
DockUI.VERSION="1.3.0"
local EXT_EDGES={left=true,right=true,top=true,bottom=true}
local function externalState(source)
 if type(source)~="table" then return nil end
 local mode=source.mode
 if mode~="floating" and mode~="window" and mode~="screen" then return nil end
 if mode~="floating" and not EXT_EDGES[source.edge] then return nil end
 return {mode=mode,edge=source.edge,x=bounded(source.x,48,-10000,10000),
  y=bounded(source.y,48,-10000,10000),offset=bounded(source.offset,0,-10000,10000)}
end
local function contains(at,p,s)
 return at.X>=p.X and at.Y>=p.Y and at.X<=p.X+s.X and at.Y<=p.Y+s.Y
end
function DockUI:_ensureExternalLayer()
 if self.externalLayer then return self.externalLayer end
 self.externalLayer=self:_frame(self.root,{Name="DetachedDocks",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
  ClipsDescendants=false,Active=false,ZIndex=20})
 self.externalPreview=self:_frame(self.root,{Name="ExternalDockPreview",Visible=false,BackgroundTransparency=.72,Active=false,ZIndex=90},"accent")
 self:_stroke(self.externalPreview,"accent")
 self.externalPreviewText=self:_text(self.externalPreview,"",{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,Active=false},"text")
 return self.externalLayer
end
function DockUI:_externalRect(panel,state)
 local v=self.root.AbsoluteSize
 if v.X<=1 or v.Y<=1 then return nil end
 local w=math.clamp(panel.floatW,math.min(210,v.X),v.X)
 local h=panel.collapsed and math.min(HEADER,v.Y) or math.clamp(panel.floatH,math.min(110,v.Y),v.Y)
 local x,y=state.x,state.y
 local gap=6
 if state.mode=="window" then
  local p=self.main.AbsolutePosition-self.root.AbsolutePosition
  local s=self.main.AbsoluteSize
  local room=state.edge=="left" and p.X-gap or state.edge=="right" and v.X-p.X-s.X-gap or state.edge=="top" and p.Y-gap or v.Y-p.Y-s.Y-gap
  if (state.edge=="left" or state.edge=="right") and room>=math.min(210,v.X) then w=math.min(w,room) end
  if (state.edge=="top" or state.edge=="bottom") and not panel.collapsed and room>=math.min(110,v.Y) then h=math.min(h,room) end
  if state.edge=="left" then x=p.X-w-gap;y=p.Y+state.offset
  elseif state.edge=="right" then x=p.X+s.X+gap;y=p.Y+state.offset
  elseif state.edge=="top" then x=p.X+state.offset;y=p.Y-h-gap
  else x=p.X+state.offset;y=p.Y+s.Y+gap end
 elseif state.mode=="screen" then
  if state.edge=="left" then x=gap;y=state.offset
  elseif state.edge=="right" then x=v.X-w-gap;y=state.offset
  elseif state.edge=="top" then x=state.offset;y=gap
  else x=state.offset;y=v.Y-h-gap end
 end
 return {x=math.clamp(x,0,math.max(0,v.X-w)),y=math.clamp(y,0,math.max(0,v.Y-h)),w=w,h=h}
end
function DockUI:_placeExternal(panel)
 if not panel.external or panel.destroyed or self.unloaded then return end
 local layer=self:_ensureExternalLayer()
 if panel.frame.Parent~=layer then panel.frame.Parent=layer end
 panel.frame.Visible=(self.visible or self.externalKeepVisible)==true
 local r=self:_externalRect(panel,panel.external)
 if not r then return end
 if panel.external.mode=="floating" then panel.external.x=r.x;panel.external.y=r.y end
 panel.frame.Position=offset(r.x,r.y);panel.frame.Size=offset(r.w,r.h)
end
function DockUI:_layoutExternal()
 if self.unloaded then return end
 for _,tab in ipairs(self.tabs) do
  for _,p in ipairs(tab.panels) do if p.external then self:_placeExternal(p) end end
 end
end
function DockUI:_externalHit(at)
 local best
 for _,tab in ipairs(self.tabs) do
  for _,p in ipairs(tab.panels) do
   if p.external and p.frame.Visible and contains(at,p.frame.AbsolutePosition,p.frame.AbsoluteSize) and
    (not best or p.frame.ZIndex>best.frame.ZIndex) then best=p end
  end
 end
 return best
end
function Panel:GetPlacement()
 if self.external then return self.external.mode,copyDict(self.external) end
 return self.side=="floating" and "internal" or "docked",self.side
end
function Panel:IsDetached() return self.external~=nil end
function Panel:_setExternal(state,w,h)
 local ui,t=self.ui,self.tab
 if self.destroyed or ui.unloaded then return self end
 if self.side~="floating" then self.lastSide=self.side end
 self.side="floating";self.autoHidden=false;self.peek=false
 t.tree=Tree.remove(t.tree,self.id)
 self.floatW=math.max(100,finite(w,self.floatW));self.floatH=math.max(80,finite(h,self.floatH))
 self.external=state
 ui:_placeExternal(self);ui:_raise(self)
 self:_refresh();t:_layout()
 return self
end
function Panel:Detach(x,y,w,h)
 local p=self.frame.AbsolutePosition-self.ui.root.AbsolutePosition
 return self:_setExternal({mode="floating",x=finite(x,p.X),y=finite(y,p.Y),offset=0},w,h)
end
function Panel:DockOutside(edge,along)
 if not EXT_EDGES[edge] then return self end
 local p=self.frame.AbsolutePosition-self.ui.main.AbsolutePosition
 return self:_setExternal({mode="window",edge=edge,x=0,y=0,offset=finite(along,(edge=="left" or edge=="right") and p.Y or p.X)})
end
function Panel:DockScreen(edge,along)
 if not EXT_EDGES[edge] then return self end
 local p=self.frame.AbsolutePosition-self.ui.root.AbsolutePosition
 return self:_setExternal({mode="screen",edge=edge,x=0,y=0,offset=finite(along,(edge=="left" or edge=="right") and p.Y or p.X)})
end
function Panel:ReturnToWindow(side) return self:Dock(side or self.lastSide) end
local insideFloat=Panel.Float
function Panel:Float(x,y,w,h)
 if self.external then
  local p=self.frame.AbsolutePosition-self.tab.page.AbsolutePosition
  x=finite(x,p.X);y=finite(y,p.Y);self.external=nil
 end
 return insideFloat(self,x,y,w,h)
end
local insideDock=Panel.Dock
function Panel:Dock(side,order)
 if side=="floating" then return self:Float() end
 if self.external then
  self.external=nil;self.frame.Parent=self.tab.floating;self.frame.Visible=false
 end
 return insideDock(self,side,order)
end
local insideSplit=Panel.Split
function Panel:Split(target,side,ratio)
 if self.external and target and target.tab==self.tab and Tree.find(self.tab.tree,target.id) then
  self.external=nil;self.frame.Parent=self.tab.floating;self.frame.Visible=false
 end
 return insideSplit(self,target,side,ratio)
end
local outsideCollapse=Panel.SetCollapsed
function Panel:SetCollapsed(value)
 local result=outsideCollapse(self,value)
 if self.external then self.ui:_placeExternal(self) end
 return result
end
-- Preserve the existing internal float button; give detachment its own control.
local externalRefresh=Panel._refresh
function Panel:_refresh()
 externalRefresh(self)
 if self.detachButton then
  self.detachButton.Text=self.external and "In" or "Out"
  self.ui:BindIcon(self.detachButton,self.external and "panel-left" or "external-link",{only=true,size=14})
 end
end
local externalDock=Tab.Dock
function Tab:Dock(title,options)
 local p=externalDock(self,title,options)
 local ui=self.ui
 local header=p.header.Parent
 p.detachButton=ui:_button(header,"Out",{Position=UDim2.new(1,-132,0,3),Size=offset(30,26),TextSize=12})
 p.header.Size=size(-134,HEADER)
 p.detachButton.Activated:Connect(function()
  if ui.locked then return end
  if p.external then ui:SelectTab(p.tab);p:Float() else p:Detach() end
 end)
 -- On very narrow stacks, avoid covering the title; drag-out remains available.
 local function fitHeader()
  local show=header.AbsoluteSize.X>=220
  p.detachButton.Visible=show;p.header.Size=size(show and -134 or -101,HEADER)
 end
 header:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHeader);fitHeader()
 ui:Tooltip(p.detachButton,"Detach to screen / return to internal floating")
 p:_refresh()
 if type(options)=="table" then
  local ext=externalState(options.external)
  if ext then p:_setExternal(ext) end
 end
 return p
end
-- Determine edge targets using pointer coordinates, independently of the internal tree.
function DockUI:_externalTarget(at,panel,x,y)
 local v=self.root.AbsoluteSize;local q=at-self.root.AbsolutePosition
 local margin=24
 local best,dist
 local function candidate(edge,d,mode,along)
  if d>=0 and d<=margin and (not dist or d<dist) then best={mode=mode,edge=edge,offset=along,x=x,y=y};dist=d end
 end
 candidate("left",q.X,"screen",y);candidate("right",v.X-q.X,"screen",y)
 candidate("top",q.Y,"screen",x);candidate("bottom",v.Y-q.Y,"screen",x)
 if best then return best end
 if not self.visible then return nil end
 local m=self.main.AbsolutePosition-self.root.AbsolutePosition;local s=self.main.AbsoluteSize
 if q.Y>=m.Y and q.Y<=m.Y+s.Y then
  candidate("left",m.X-q.X,"window",y-m.Y);candidate("right",q.X-m.X-s.X,"window",y-m.Y)
 end
 if q.X>=m.X and q.X<=m.X+s.X then
  candidate("top",m.Y-q.Y,"window",x-m.X);candidate("bottom",q.Y-m.Y-s.Y,"window",x-m.X)
 end
 return best
end
function DockUI:_showExternalPreview(panel,state,internal)
 if not self.externalPreview then return end
 local preview=self.externalPreview
 if not state and not internal then preview.Visible=false;return end
 local r
 if state then
  r=self:_externalRect(panel,state)
  self.externalPreviewText.Text=(state.mode=="screen" and "SCREEN " or "OUTSIDE ")..string.upper(state.edge)
 else
  local page=panel.tab.page.AbsolutePosition-self.root.AbsolutePosition
  r={x=page.X+internal.x,y=page.Y+internal.y,w=internal.w,h=internal.h}
  self.externalPreviewText.Text=internal.side=="center" and "STACK" or "SPLIT "..string.upper(internal.side)
 end
 if not r then preview.Visible=false;return end
 preview.Position=offset(r.x,r.y);preview.Size=offset(r.w,r.h);preview.Visible=true
end
function Panel:_drag(input)
 local t,ui=self.tab,self.ui
 if ui.locked or self.destroyed then return end
 if ui.manager then ui:Focus() end
 local moved=false
 local initial=self.frame.AbsolutePosition-ui.root.AbsolutePosition
 local startTree=Tree.copy(t.tree)
 local startSide,startLast,startAuto,startPeek=self.side,self.lastSide,self.autoHidden,self.peek
 local startExt=self.external and copyDict(self.external)
 local oldX,oldY=self.x,self.y
 local origin=initial
 local startPointer=pointer(input)-ui.root.AbsolutePosition
 local fraction=math.clamp((startPointer.X-initial.X)/math.max(1,self.frame.AbsoluteSize.X),0,1)
 local function targets(at)
  local ext=ui:_externalTarget(at,self,self.external.x,self.external.y)
  local inside=not ext and ui.visible and ui.current==t and t:_hit(at) or nil
  return ext,inside
 end
 ui:_begin(input,function(at,delta)
  if not moved then
   if delta.Magnitude<5 then return end
   moved=true
   local w=math.min(math.max(210,self.floatW),ui.root.AbsoluteSize.X)
   if startSide~="floating" then origin=Vector2.new(startPointer.X-fraction*w,initial.Y) end
   self:Detach(origin.X,origin.Y)
  end
  self.external.x=origin.X+delta.X;self.external.y=origin.Y+delta.Y
  ui:_placeExternal(self)
  local ext,inside=targets(at)
  ui:_showExternalPreview(self,ext,inside)
 end,function(at,cancel)
  ui:_showExternalPreview(self,nil,nil);t:_preview(nil)
  if not moved then if self.side=="floating" then ui:_raise(self) end;return end
  if cancel then
   self.side=startSide;self.lastSide=startLast;self.autoHidden=startAuto;self.peek=startPeek
   self.external=startExt;self.x=oldX;self.y=oldY;t.tree=startTree
   self:_refresh();t:_layout();if startExt then ui:_placeExternal(self) end
   return
  end
  if ui.visible and ui.current~=t and contains(at,ui.workspace.AbsolutePosition,ui.workspace.AbsoluteSize) then
   ui:SelectTab(t)
  end
  local ext,inside=targets(at)
  if ext then self:_setExternal(ext)
  elseif inside then
   self.external=nil;self.side=inside.side;self.lastSide=inside.side;self.autoHidden=false;self.peek=false
   if inside.root then t.tree=Tree.insert(t.tree,t.tree,self.id,inside.side,.3)
   elseif inside.node then t.tree=Tree.insert(t.tree,inside.node,self.id,inside.side,.3)
   else t.tree=Tree.stack(self.id) end
   self:_refresh();t:_layout()
  elseif ui.visible and ui.current==t and contains(at,t.page.AbsolutePosition,t.page.AbsoluteSize) then
   local page=t.page.AbsolutePosition-ui.root.AbsolutePosition
   self:Float(self.external.x-page.X,self.external.y-page.Y)
  end
 end)
end
local externalMove=DockUI._moveWindow
function DockUI:_moveWindow(...)
 externalMove(self,...)
 if self.externalLayer then self:_layoutExternal() end
end
local externalVisible=DockUI.SetVisible
function DockUI:SetVisible(value)
 externalVisible(self,value)
 self:_layoutExternal()
end
function DockUI:SetExternalKeepVisible(value)
 self.externalKeepVisible=value==true;self:_layoutExternal();return self
end
local externalFocus=Panel.Focus
function Panel:Focus()
 if not self.external then return externalFocus(self) end
 if self.destroyed or self.ui.unloaded then return false end
 if not self.ui.externalKeepVisible then self.ui:SetVisible(true) end
 self.ui:Focus();self.ui:_raise(self);self.ui:_placeExternal(self)
 pcall(function() game:GetService("GuiService").SelectedObject=self.header end)
 return true
end
function DockUI:GetDetachedDocks()
 local out={}
 for _,t in ipairs(self.tabs) do
  for _,p in ipairs(t.panels) do if p.external then table.insert(out,p) end end
 end
 return out
end
local externalAppearance=Panel.AppearanceControls
function Panel:AppearanceControls(options)
 local controls=externalAppearance(self,options)
 controls.externalKeepVisible=self:Toggle("Keep detached docks visible",self.ui.externalKeepVisible==true,function(v) self.ui:SetExternalKeepVisible(v) end)
 return controls
end
local externalNew=DockUI.new
function DockUI.new(options)
 local opts=copyDict(options);opts.appearanceSettings=nil
 local ui=externalNew(opts)
 ui.externalKeepVisible=options and options.externalKeepVisible==true or false
 ui:_ensureExternalLayer()
 ui:_connect(ui.main:GetPropertyChangedSignal("AbsoluteSize"),function() ui:_layoutExternal() end)
 ui:_connect(ui.main:GetPropertyChangedSignal("AbsolutePosition"),function() ui:_layoutExternal() end)
 ui:_connect(ui.root:GetPropertyChangedSignal("AbsoluteSize"),function() ui:_layoutExternal() end)
 if options and options.appearanceSettings then ui:CreateAppearanceTab("Appearance",type(options.appearanceSettings)=="table" and options.appearanceSettings or {}) end
 return ui
end
local externalValidate=DockUI.ValidateLayout
function DockUI.ValidateLayout(data)
 local clean,err=externalValidate(data)
 if not clean then return nil,err end
 clean.externalKeepVisible=data.externalKeepVisible==true
 for name,records in pairs(clean.tabs) do
  for id,record in pairs(records) do
   if id~="_dockTree" then
    local ext=externalState(data.tabs[name][id].external)
    if ext and record.side=="floating" and not record.autoHidden then record.external=ext end
   end
  end
 end
 return clean
end
local externalSnapshot=DockUI.GetLayout
function DockUI:GetLayout()
 local data=externalSnapshot(self)
 data.externalKeepVisible=self.externalKeepVisible==true
 for _,t in ipairs(self.tabs) do
  for _,p in ipairs(t.panels) do
   if p.external then data.tabs[t.name][p.id].external=copyDict(p.external) end
  end
 end
 return data
end
local externalRestore=DockUI.ApplyLayout
function DockUI:ApplyLayout(data)
 local clean,err=DockUI.ValidateLayout(data)
 if not clean then return false,err end
 self:_cancelGesture()
 for _,t in ipairs(self.tabs) do
  local records=clean.tabs[t.name]
  if records then
   for _,p in ipairs(t.panels) do
    if records[p.id] and p.external then
     p.external=nil;p.frame.Parent=t.floating;p.frame.Visible=false
    end
   end
  end
 end
 local ok,why=externalRestore(self,clean)
 if not ok then return false,why end
 self.externalKeepVisible=clean.externalKeepVisible
 for _,t in ipairs(self.tabs) do
  local records=clean.tabs[t.name]
  if records then
   for _,p in ipairs(t.panels) do
    local r=records[p.id]
    if r and r.external then p:_setExternal(copyDict(r.external),r.w,r.h)
    elseif r and p.side=="floating" then
     p.frame.Parent=t.floating;p.frame.Visible=not p.autoHidden or p.peek==true;t:_clampFloat(p)
    end
   end
  end
 end
 self:_layoutExternal()
 return true
end
-- Capture only final placement for undo/redo.
for _,name in ipairs({"Detach","DockOutside","DockScreen","ReturnToWindow","Dock","Float","Split","SetCollapsed"}) do
 historyWrap(Panel,name,function(p) return p.ui end)
end
historyWrap(DockUI,"ApplyLayout",function(ui) return ui end)
historyWrap(DockUI,"SetExternalKeepVisible",function(ui) return ui end)
local externalInvariants=DockUI.ValidateInvariants
function DockUI:ValidateInvariants()
 local ok,issues=externalInvariants(self)
 for _,t in ipairs(self.tabs) do
  for _,p in ipairs(t.panels) do
   if p.external and (p.side~="floating" or p.autoHidden or p.frame.Parent~=self.externalLayer or not externalState(p.external)) then
    table.insert(issues,"Invalid detached dock: "..p.id)
   end
  end
 end
 return ok and #issues==0,issues
end
return DockUI
