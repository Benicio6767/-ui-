-- NExisUI v3.13.1 | Original client-side Roblox Studio UI
-- Place this ModuleScript in ReplicatedStorage; require from a LocalScript.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

-- Optional environment facilities. Probe function references, never write test files or use the network.
local Runtime = {}
local function probe(fn)
 local ok,value=pcall(fn)
 return ok and type(value)=="function" and value or nil
end
local runtimeFunctions={
 write=probe(function() return writefile end),
 read=probe(function() return readfile end),
 exists=probe(function() return isfile end),
 mkdir=probe(function() return makefolder end),
 list=probe(function() return listfiles end),
 isfolder=probe(function() return isfolder end),
 clipboard=probe(function() return setclipboard end),
 global=probe(function() return getgenv end),
 mount=probe(function() return gethui end),
 protect=probe(function() return protect_gui end) or probe(function() return syn and syn.protect_gui end),
}
local function safeCall(fn,...)
 if not fn then return false,"Unavailable" end
 return pcall(fn,...)
end
local globalRegistry
do
 local ok,result=safeCall(runtimeFunctions.global)
 if ok and type(result)=="table" then globalRegistry=result end
end
function Runtime.Capabilities()
 return {
  FileRead=runtimeFunctions.read~=nil,FileWrite=runtimeFunctions.write~=nil,
  FileExists=runtimeFunctions.exists~=nil,MakeFolder=runtimeFunctions.mkdir~=nil,
  ListFiles=runtimeFunctions.list~=nil,
  FileStorage=runtimeFunctions.read~=nil and runtimeFunctions.write~=nil and runtimeFunctions.exists~=nil and runtimeFunctions.mkdir~=nil and runtimeFunctions.list~=nil,
  Clipboard=runtimeFunctions.clipboard~=nil,GlobalRegistry=globalRegistry~=nil,
  AlternateGuiContainer=runtimeFunctions.mount~=nil,GuiProtection=runtimeFunctions.protect~=nil,
  Network=false,
 }
end
function Runtime.Parent(options,player)
 if options.parent~=nil then return options.parent end
 if options.isolatedGui~=false then
  local ok,parent=safeCall(runtimeFunctions.mount)
  if ok and typeof(parent)=="Instance" then return parent end
 end
 return player:WaitForChild("PlayerGui")
end
function Runtime.Protect(gui,options)
 if options.protectGui==false then return false,"Disabled" end
 local ok,err=safeCall(runtimeFunctions.protect,gui)
 return ok and err~=false,err
end

local NExisUI, Tab, Panel = {}, {}, {}
NExisUI.__index, Tab.__index, Panel.__index = NExisUI, Tab, Panel

local function navOrder(ui,entry)
 if not entry.navOrder then ui.navSerial=(ui.navSerial or 0)+1;entry.navOrder=ui.navSerial end
 return entry.navOrder
end
local function navigationRoots(ui)
 if not ui.tabGroups then return ui.tabs end
 local roots,seen={},{}
 for _,tab in ipairs(ui.tabs) do
  navOrder(ui,tab)
  local entry=tab.navGroup or tab
  if not seen[entry] then seen[entry]=true;navOrder(ui,entry);table.insert(roots,entry) end
 end
 for _,group in ipairs(ui.tabGroups) do
  if not group.destroyed and not seen[group] then navOrder(ui,group);table.insert(roots,group) end
 end
 table.sort(roots,function(a,b) return a.navOrder<b.navOrder end)
 return roots
end
local function navActive(ui,entry)
 return entry.isGroup and ui.current and ui.current.navGroup==entry or ui.current==entry
end
local function navLabel(tab) return tab.displayName or tab.name end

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
local uxTextService
pcall(function() uxTextService=game:GetService("TextService") end)
local function uxTextWidth(obj,text)
 local fs=obj.TextSize or 14
 if uxTextService then
  local ok,v=pcall(function() return uxTextService:GetTextSize(tostring(text),fs,obj.Font,Vector2.new(100000,10000)).X end)
  if ok and finite(v,nil) then return math.ceil(v) end
 end
 local n=#tostring(text)
 if utf8 and utf8.len then n=utf8.len(tostring(text)) or n end
 return math.ceil(n*fs*.6)
end
-- Rectangular surfaces only need clearance for their stroke, not a curved arc.
-- Keep the historical argument positions for internal compatibility.
local function uxInset(_,border)
 return math.ceil(math.max(0,border or 0))
end
local function uxSafeInset(_,border,w,h)
 local dimension=math.max(0,math.min(w,h))
 return math.min(uxInset(0,border),math.floor(dimension/2))
end
local function call(callback, ...)
	if type(callback) ~= "function" then return end
	local ok, err = pcall(callback, ...)
	if not ok then warn("[NExisUI] " .. tostring(err)) end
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
local function centerStrip(scroll,lane,extra,align)
 local viewport=math.max(0,scroll.AbsoluteSize.X)
 local content=math.max(0,lane.AbsoluteContentSize.X)
 local fits=content+(extra or 0)<=viewport
 lane.HorizontalAlignment=align=="Left" and Enum.HorizontalAlignment.Left or (fits and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left)
 lane.VerticalAlignment=Enum.VerticalAlignment.Center
 scroll.CanvasSize=offset(math.max(viewport,content+(extra or 0)),0)
 if fits then scroll.CanvasPosition=Vector2.new(0,0) end
end
local function inset(parent,padding)
	local d = UDim.new(0,padding)
	make("UIPadding",{PaddingLeft=d,PaddingRight=d,PaddingTop=d,PaddingBottom=d},parent)
end
local function keyName(key)
	return key == Enum.KeyCode.Unknown and "None" or key.Name
end

-- Every color is bound to a semantic token, per UI instance.
function NExisUI:_paint(obj, property, token)
	local entries = self.colors[obj]
	if not entries then
		entries = {}
		self.colors[obj] = entries
	end
	entries[property] = token
	obj[property] = self.palette[token]
end
function NExisUI:_frame(parent, props, token)
	local obj = make("Frame",props,parent)
	if token then self:_paint(obj,"BackgroundColor3",token) end
	return obj
end
function NExisUI:_stroke(obj, token)
	local line = make("UIStroke",{Thickness=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border},obj)
	-- Inner borders do not extend outside clipped or adjacent surfaces.
 pcall(function() line.BorderStrokePosition=Enum.BorderStrokePosition.Inner end)
 self:_paint(line,"Color",token or "border")
	return line
end
function NExisUI:_text(parent, text, props, token)
	local obj = make("TextLabel",{
		BackgroundTransparency=1, Text=tostring(text), TextSize=14,
		Font=Enum.Font.BuilderSans, TextXAlignment=Enum.TextXAlignment.Left,
		TextTruncate=Enum.TextTruncate.AtEnd,
	},parent)
	for k,v in pairs(props or {}) do obj[k]=v end
	self:_paint(obj,"TextColor3",token or "text")
	return obj
end
function NExisUI:_button(parent, text, props, token)
	local obj = make("TextButton",{Text=tostring(text), TextSize=14, Font=Enum.Font.BuilderSansMedium,
		AutoButtonColor=true, BackgroundTransparency=0, TextTruncate=Enum.TextTruncate.AtEnd},parent)
	for k,v in pairs(props or {}) do obj[k]=v end
	self:_paint(obj,"BackgroundColor3",token or "field")
	self:_paint(obj,"TextColor3",token == "accent" and "ink" or "text")
	return obj
end
function NExisUI:_scroll(parent, props)
	local obj = make("ScrollingFrame", {
		BackgroundTransparency=1, CanvasSize=UDim2.new(), ScrollBarThickness=4,
		ScrollingDirection=Enum.ScrollingDirection.Y, ClipsDescendants=true,
	},parent)
	for k,v in pairs(props or {}) do obj[k]=v end
	self:_paint(obj,"ScrollBarImageColor3","border")
	return obj
end
function NExisUI:_connect(signal, fn)
	local connection = signal:Connect(fn)
	table.insert(self.connections, connection)
	return connection
end
function NExisUI:SetTheme(name)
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
function NExisUI:_begin(input, onMove, onEnd)
	if self.gesture or not starts(input) then return false end
	self.gesture = {input=input, start=pointer(input), move=onMove, finish=onEnd}
	return true
end
function NExisUI:_raise(panel)
	self.floatOrder = self.floatOrder + 1
	panel.frame.ZIndex = self.floatOrder
end
function NExisUI:_cancelGesture()
	local g = self.gesture
	if not g then return end
	self.gesture = nil
	call(g.finish, g.last or g.start, true)
end

-- Window/toolbars -------------------------------------------------------------
function NExisUI.new(options)
	options = options or {}
	local player = Players.LocalPlayer
	assert(player,"NExisUI.new must be called on the client")
	local parent = Runtime.Parent(options,player)
	local name = options.name or "NExisUI"
	local existing = parent:FindFirstChild(name)
	if existing then
		assert((existing:GetAttribute("NExisUIOwned")==true or existing:GetAttribute("DockUIOwned")==true) or options.replaceExisting==true,"A GUI with this name already exists")
		existing:Destroy()
	end
	local self = setmetatable({
		name=name, title=tostring(options.title or "NExisUI"), connections={}, colors={},
		tabs={}, byTab={}, bindings={}, stats={}, unloadCallbacks={}, floatOrder=12, fps=0,
		locked=false, visible=true, unloaded=false, requestedSize=options.size or Vector2.new(1020,660),
		minimizeKey=options.minimizeKey or Enum.KeyCode.RightShift,
        tooltipOptions={Enabled=options.tooltips~=false and not (type(options.tooltips)=="table" and options.tooltips.Enabled==false),Delay=.35,MaxWidth=420},
	},NExisUI)
	self:SetTheme(P[options.theme] and options.theme or "Graphite")
	self.gui = make("ScreenGui",{Name=name,ResetOnSpawn=false,IgnoreGuiInset=false,DisplayOrder=20,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling},nil)
	self.gui:SetAttribute("NExisUIOwned",true)
	local mounted=pcall(function() self.gui.Parent=parent end)
	if not mounted then self.gui.Parent=player:WaitForChild("PlayerGui") end
	self.guiProtected=Runtime.Protect(self.gui,options)
	self.root = self:_frame(self.gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
	self.main = self:_frame(self.root,{Active=true,ClipsDescendants=true},"background")
	self:_stroke(self.main)
	local bar=self:_frame(self.main,{Size=size(0,38),Active=true},"toolbar")
	self.titleBar=self:_button(bar,self.title,{Position=offset(0,0),Size=size(-116,38),
		BackgroundTransparency=1,AutoButtonColor=false,TextXAlignment=Enum.TextXAlignment.Left,TextSize=16,Font=Enum.Font.BuilderSansBold})
	inset(self.titleBar,10)
	local lock=self:_button(bar,"Lock",{Position=UDim2.new(1,-116,0,4),Size=offset(62,30)})
	local hide=self:_button(bar,"Minimize",{Name="NExisUIHide",Position=UDim2.new(1,-50,0,4),Size=offset(46,30)})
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
	self.resizeGrip=self:_button(footer,"Resize",{Position=UDim2.new(1,-27,0,0),Size=offset(27,25)})
	self.restore=self:_button(self.root,self.title,{AnchorPoint=Vector2.new(1,0),
		Position=UDim2.new(1,-12,0,12),Size=offset(130,34),Visible=false},"accent")
	self.restore.Activated:Connect(function() self:SetVisible(true) end)
	self.toasts=self:_frame(self.root,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-12,1,-12),
		Size=UDim2.new(0.85,0,0,180),BackgroundTransparency=1,ZIndex=100})
	make("UISizeConstraint",{MaxSize=Vector2.new(310,180)},self.toasts)
	local toastList=list(self.toasts,5)
	toastList.VerticalAlignment=Enum.VerticalAlignment.Bottom

	-- Restore on deliberate title drag, not on click. Keep the same pointer
	-- capture after ToggleMaximized (which normally cancels active gestures).
	local function startTitleDrag(input)
		if self.locked or not starts(input) or self.gesture then return end
		local start=self.main.Position
		local wasMaximized=self.maximized~=nil
		local origin=pointer(input)
		local rootOrigin=self.root.AbsolutePosition
		local grabX=math.clamp((origin.X-rootOrigin.X-start.X.Offset)/math.max(1,self.main.Size.X.Offset),0,1)
		local headerH=math.max(1,self.titleBar.Parent.Size.Y.Offset)
		local grabY=math.clamp(origin.Y-rootOrigin.Y-start.Y.Offset,0,headerH)
		local restored=false
		local dragW,dragH
		self:_begin(input,function(at,delta)
			if self.locked or self.unloaded then return end
			if wasMaximized and not restored then
				if delta.Magnitude<6 then return end
				local capture=self.gesture
				if not capture or not self.maximized then return end
				self.gesture=nil
				local suspended=self.motionSuspended;self.motionSuspended=true
				local ok,result=pcall(self.ToggleMaximized,self)
				self.motionSuspended=suspended
				if not ok or not result or self.unloaded or self.maximized then return end
				self.gesture=capture;restored=true
				dragW,dragH=self.main.Size.X.Offset,self.main.Size.Y.Offset
			end
			if restored then
				local rootPos=self.root.AbsolutePosition
				self:_moveWindow(at.X-rootPos.X-grabX*dragW,at.Y-rootPos.Y-grabY,dragW,dragH)
			else
				self:_moveWindow(start.X.Offset+delta.X,start.Y.Offset+delta.Y)
			end
		end)
	end
	self.titleBar.InputBegan:Connect(startTitleDrag)
	-- Header background (including Profile titlebar gaps) is draggable.
	-- Ignore caption controls, including optional priority.
	bar.InputBegan:Connect(function(input)
		if not starts(input) then return end
		local at=pointer(input)
		for _,b in pairs({self.lockButton,hide,self.maximizeButton,self.closeButton,self.priorityButton}) do
			if b and b.Visible then
				local p,z=b.AbsolutePosition,b.AbsoluteSize
				if at.X>=p.X and at.X<=p.X+z.X and at.Y>=p.Y and at.Y<=p.Y+z.Y then return end
			end
		end
		startTitleDrag(input)
	end)
	if self._bindTitleFeedback then self:_bindTitleFeedback(bar,self.titleBar) end
	self.resizeGrip.InputBegan:Connect(function(input)
		if self.locked or self.maximized or not starts(input) then return end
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
function NExisUI:_fit(center)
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
function NExisUI:_moveWindow(x,y,w,h)
	local v=self.root.AbsoluteSize
	w=w or self.main.AbsoluteSize.X; h=h or self.main.AbsoluteSize.Y
	self.main.Position=offset(math.clamp(x,0,math.max(0,v.X-w)),math.clamp(y,0,math.max(0,v.Y-h)))
end
function NExisUI:Center() self:_fit(true) end
function NExisUI:SetLocked(value)
	self.locked=value==true
	if self.locked then self:_cancelGesture() end
	self.lockButton.Text=self.locked and "Unlock" or "Lock"
	self:_updateStatus()
end
function NExisUI:SetVisible(value)
	self.visible=value==true
	if not self.visible then self:_cancelGesture() end
	self.main.Visible=self.visible
	self.restore.Visible=not self.visible
end
function NExisUI:_updateStatus()
	if self.unloaded then return end
	local n=self.current and #self.current.panels or 0
	local text=string.format("%d FPS   |   %d panels   |   %s", self.fps,n,self.locked and "Layout locked" or "Drag headers to dock")
	if self.status.Text~=text then self.status.Text=text end
end
function NExisUI:Notify(message,seconds)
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
function NExisUI:OnUnload(callback) table.insert(self.unloadCallbacks,callback) end
function NExisUI:_cleanup()
	if self.unloaded then return end
	self.unloaded=true; self.gesture=nil; self.listening=nil
	for _,c in ipairs(self.connections) do c:Disconnect() end
	table.clear(self.connections)
	for _,callback in ipairs(self.unloadCallbacks) do task.spawn(call,callback) end
	table.clear(self.unloadCallbacks)
	table.clear(self.colors)
end
function NExisUI:Unload()
	if self.unloaded then return end
	self:_cleanup()
	self.gui:Destroy()
end

-- Tabs and docking ------------------------------------------------------------
function NExisUI:Tab(name)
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
function NExisUI:SelectTab(tab)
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
function NExisUI:Section(title, options) return self.home:Section(title,options) end
function NExisUI:Dock(title, options) return self.home:Dock(title,options) end

function Tab:_clampFloat(panel)
	local v=self.page.AbsoluteSize
	if v.X<=1 or v.Y<=1 then return end
	local w=math.clamp(panel.floatW,math.min(210,v.X),v.X)
	local h=math.clamp(panel.floatH,math.min(110,v.Y),v.Y)
	panel.x=math.clamp(panel.x,0,math.max(0,v.X-w))
	local actualH=panel.collapsed and math.min(HEADER,v.Y) or h
	panel.y=math.clamp(panel.y,0,math.max(0,v.Y-actualH))
	panel.frame.Position=offset(panel.x,panel.y)
	panel.frame.Size=offset(w,actualH)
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
	panel.header=ui:_button(header,title,{Size=size(-101,HEADER),BackgroundTransparency=1,AutoButtonColor=false,
		TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.BuilderSansBold})
	inset(panel.header,8)
	if ui._bindTitleFeedback then ui:_bindTitleFeedback(header,panel.header) end
	panel.pinButton=ui:_button(header,"Auto hide",{Position=UDim2.new(1,-99,0,3),Size=offset(30,26),TextSize=13})
	panel.pinButton.Activated:Connect(function() if not ui.locked and panel.dockable~=false then panel:SetAutoHide(not panel.autoHidden) end end)
	panel.dockButton=ui:_button(header,"Float",{Position=UDim2.new(1,-66,0,3),Size=offset(30,26),TextSize=15})
	panel.collapse=ui:_button(header,"Collapse",{Position=UDim2.new(1,-33,0,3),Size=offset(30,26),TextSize=16})
	panel.body=ui:_scroll(panel.frame,{Position=offset(0,HEADER),Size=UDim2.new(1,0,1,-HEADER)})
	inset(panel.body,PAD)
	panel.list=list(panel.body,7)
	panel.grip=ui:_button(panel.frame,"Resize",{AnchorPoint=Vector2.new(1,1),Position=UDim2.fromScale(1,1),Size=offset(22,20),ZIndex=3})
	panel.list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() panel:_measure() end)
	panel.dockButton.Activated:Connect(function()
		if ui.locked or panel.dockable==false then return end
		if panel.side=="floating" then
			if panel.external then ui:SelectTab(panel.tab) end
			panel:Dock(panel.lastSide)
		else panel:Float() end
	end)
	panel.collapse.Activated:Connect(function() panel:SetCollapsed(not panel.collapsed) end)
	panel.header.InputBegan:Connect(function(input) panel:_drag(input) end)
	panel.grip.InputBegan:Connect(function(input)
		if ui.locked or panel.resizable==false or panel.side~="floating" or panel.collapsed then return end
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
	self.dockButton.Text=self.side=="floating" and "Redock" or "Float"
	if self.pinButton then self.pinButton.Text=self.autoHidden and "Unpin" or "Auto hide" end
	self.collapse.Text=self.collapsed and "Expand" or "Collapse"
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
	return self.ui:_frame(self.body,{Size=size(-5,h),LayoutOrder=self.items,BackgroundTransparency=1,ClipsDescendants=true})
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
	local label=ui:_text(row,text,{Size=size(-54,26)})
	local b=ui:_button(row,"",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.fromScale(1,.5),Size=offset(46,22),ClipsDescendants=true})
	local knob=ui:_frame(b,{Size=offset(16,16),Position=offset(3,3)},"text")
	local control={value=false,Row=row,Button=b,Label=label}
 local switchW=46;local knobW=16
	function control:Set(value,silent)
		local v=value==true
		local changed=v~=self.value;self.value=v
		ui:_paint(b,"BackgroundColor3",v and "accent" or "field")
		ui:_paint(knob,"BackgroundColor3",v and "ink" or "muted")
		local goal=offset(v and math.max(0,switchW-knobW-3) or math.min(3,math.max(0,switchW-knobW)),3)
		if ui._motionControl then ui:_motionControl(knob,{Position=goal},silent or not changed) else knob.Position=goal end
		if changed and not silent then call(callback,v) end
		return self
	end
	function control:Get() return self.value end
	local function fitToggle()
  local width=math.max(0,row.AbsoluteSize.X)
  local narrow=width<100
  switchW=math.min(46,width);knobW=math.max(0,math.min(16,switchW-6))
  row.Size=size(-5,narrow and 50 or 26)
  label.Size=narrow and size(0,20) or size(-54,26)
  b.Position=narrow and UDim2.new(1,0,0,35) or UDim2.fromScale(1,.5)
  b.Size=offset(switchW,22);knob.Size=offset(knobW,16)
  control:Set(control.value,true)
 end
 row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitToggle)
 b.Activated:Connect(function() control:Set(not control.value) end)
 control:Set(default,true);fitToggle()
	return control
end
function Panel:Slider(text, min, max, default, callback, step)
	min=finite(min,0);max=math.max(min,finite(max,100));step=math.max(.000001,finite(step,1))
	local ui=self.ui;local row=self:_row(43)
	local titleLabel=ui:_text(row,text,{Size=size(-74,20)})
	local shown=ui:_text(row,"",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(70,20),
		TextXAlignment=Enum.TextXAlignment.Right},"muted")
	local hit=ui:_button(row,"",{Position=offset(0,23),Size=size(0,20),BackgroundTransparency=1})
	local track=ui:_frame(hit,{Position=offset(7,7),Size=size(-14,6)},"field")
	local fill=ui:_frame(track,{Size=UDim2.fromScale(0,1)},"accent")
	local knob=ui:_frame(track,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(0,.5),Size=offset(12,14)},"text")
	local function fitReadout()
  local w=math.min(math.max(48,uxTextWidth(shown,shown.Text)+4),math.max(1,math.floor(row.AbsoluteSize.X*.48)))
  shown.Size=offset(w,20);titleLabel.Size=size(-w-6,20)
 end
 row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitReadout)
 shown:GetPropertyChangedSignal("Text"):Connect(fitReadout)
 shown:GetPropertyChangedSignal("TextSize"):Connect(fitReadout);fitReadout()
 local control={Row=row,Label=titleLabel,ValueLabel=shown}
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
		-- Restore the exact scrollers captured before this gesture, even after redocking.
		local previous={}
		local function pause(frame)
			previous[frame]=frame.ScrollingEnabled~=false
			frame.ScrollingEnabled=false
		end
		if ui:_begin(input,follow,function()
			for frame,enabled in pairs(previous) do
				if frame.Parent then frame.ScrollingEnabled=enabled end
			end
		end) then
			pause(self.body)
			for _,zone in pairs(self.tab.zones) do pause(zone) end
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
		head.Text=(control.value==nil and "Select..." or tostring(control.value))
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
	local label=ui:_text(row,text,{Size=size(-110,28)})
 local b=ui:_button(row,"",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(104,28)})
 local function fit()
  local w=math.min(104,math.max(1,math.floor(row.AbsoluteSize.X*.48)))
  b.Size=offset(w,28);label.Size=size(-w-6,28)
 end
 row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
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
	self.ui:_text(row,name,{Size=UDim2.new(.5,-3,1,0)},"muted")
	local value=self.ui:_text(row,"...",{Position=UDim2.new(.5,3,0,0),Size=UDim2.new(.5,-3,1,0),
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
	local b=ui:_button(row,question,{Size=size(0,29),TextXAlignment=Enum.TextXAlignment.Left})
	local a=ui:_text(row,answer,{Position=offset(0,34),Size=size(0,0),AutomaticSize=Enum.AutomaticSize.Y,
		TextWrapped=true,TextTruncate=Enum.TextTruncate.None,Visible=false},"muted")
	local function resize() row.Size=size(-5,open and (34+math.max(20,a.AbsoluteSize.Y)) or 30) end
	a:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	b.Activated:Connect(function() open=not open;a.Visible=open;b.Text=question;resize() end)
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
function NExisUI:GetLayout()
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
function NExisUI:ApplyLayout(data)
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

NExisUI.VERSION="0.2.0"
local basicTab=NExisUI.Tab
function NExisUI:Tab(name)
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
	local function align() centerStrip(tabs,l,0) end
	l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(align)
	tabs:GetPropertyChangedSignal("AbsoluteSize"):Connect(align);align()
	local body=ui:_frame(frame,{Position=offset(0,27),Size=UDim2.new(1,0,1,-27),BackgroundTransparency=1,ClipsDescendants=true})
	return {frame=frame,tabs=tabs,body=body,buttons={},stack=true,tabLane=l,alignTabs=align}
end
-- A split has a passive gap and a small, independently interactive grip.
function Tab:_refreshSplitHandle(view)
 local ui=self.ui
 if not view.alive or not view.frame.Parent then return end
 local a=ui.appearance or {}
 local style=a.dockHandleStyle or "Dot"
 local across=math.max(0,view.gap or 0)
 local along=math.max(0,view.length or 0)
 local visible=style~="Hidden" and across>=3 and along>=10 and (view.space or 0)>=4
 local enabled=visible and not ui.locked
 local diameter=math.min(a.dockHandleSize or 6,across,along)
 local markLength=style=="Pill" and math.min(along,diameter*2.8) or diameter
 local hitLength=math.min(along,math.max(26,markLength+8))
 view.hit.Visible=visible
 view.hit.Active=enabled
 pcall(function() view.hit.Interactable=enabled end)
 view.hit.Size=view.axis=="x" and offset(across,hitLength) or offset(hitLength,across)
 view.dot.Size=view.axis=="x" and offset(diameter,markLength) or offset(markLength,diameter)
 ui:_paint(view.dot,"BackgroundColor3",enabled and (view.dragging or view.hovered) and "accent" or "muted")
 view.dot.BackgroundTransparency=ui.locked and .65 or 0
 if view.activeGesture and not enabled and ui.gesture==view.activeGesture then ui:_cancelGesture() end
end
function Tab:_splitView(node)
 local ui=self.ui
 -- This frame only reserves the space between panels; it has no input listener.
 local gap=make("Frame",{Name="NExisDockGap",BackgroundTransparency=1,Active=false,ClipsDescendants=true,ZIndex=3},self.treeHost)
 local hit=make("TextButton",{Name="NExisDockHandle",Text="",AutoButtonColor=false,BackgroundTransparency=1,
  AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Active=true,Selectable=false,ZIndex=4},gap)
 local dot=make("Frame",{Name="GripMark",BackgroundTransparency=0,Active=false,
  AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),ZIndex=5},hit)
 make("UICorner",{CornerRadius=UDim.new(1,0)},dot)
 pcall(function() dot.Interactable=false end)
 local view={frame=gap,hit=hit,dot=dot,axis=node.axis,alive=true,hovered=false,dragging=false}
 local function refresh() self:_refreshSplitHandle(view) end
 hit.MouseEnter:Connect(function() view.hovered=true;refresh() end)
 hit.MouseLeave:Connect(function() view.hovered=false;refresh() end)
 ui:Tooltip(hit,function() if not ui.locked and not view.dragging then return node.axis=="x" and "Drag left or right to resize docks" or "Drag up or down to resize docks" end end)
 hit.InputBegan:Connect(function(input)
  if ui.locked or ui.unloaded or ui.current~=self or not ui.visible or not starts(input) or not hit.Visible or not hit.Active or not view.alive or not view.space or view.space<4 then return end
  local startRatio=node.ratio
  local span=view.space
  local origin=view.leading
  local minimum=view.minimum
  local moved=false
  if ui:_begin(input,function(_,delta)
   if not view.alive or ui.locked or self.views[node]~=view or ui.current~=self then return end
   local d=node.axis=="x" and delta.X or delta.Y
   -- A click or tiny pointer jitter is not a resize.
   if not moved and math.abs(d)<4 then return end
   if not moved then moved=true end
   node.ratio=math.clamp((origin+d)/span,math.max(.12,minimum/span),math.min(.88,1-minimum/span))
   self:RequestLayout()
  end,function(_,cancelled)
   view.dragging=false;view.activeGesture=nil
   if cancelled and moved and view.alive and self.views[node]==view then node.ratio=startRatio;self:RequestLayout() end
   if view.alive then refresh() end
  end) then
   view.activeGesture=ui.gesture;view.dragging=true;ui:HideTooltip();refresh()
  end
 end)
 gap.Destroying:Connect(function()
  view.alive=false
  if view.activeGesture and ui.gesture==view.activeGesture then ui:_cancelGesture() end
 end)
 return view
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
                    if p.peek and self.ui._motionDock then self.ui:_motionDock(p,"Dock") end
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
 if rail>0 then rail=math.min(rail,math.floor(area.X*.40)) end
 self.rail.Size=offset(math.max(0,rail-4),area.Y)
 self.rail.ClipsDescendants=true
 self.page.ClipsDescendants=true;self.treeHost.ClipsDescendants=true;self.floating.ClipsDescendants=true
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
   local appearance=self.ui.appearance or {}
   local pad=stacked and uxSafeInset(appearance.panelRadius or 0,appearance.borderWidth or 0,w,h) or 0
   local innerW=math.max(0,w-2*pad);local innerH=math.max(0,h-2*pad)
   local stripH=stacked and math.min(26,innerH) or 0
   local separator=stacked and math.min(1,math.max(0,innerH-stripH)) or 0
   view.tabs.Visible=stacked and stripH>0 and innerW>0
   view.tabs.Position=offset(pad,pad);view.tabs.Size=offset(innerW,stripH)
   local bodyH=math.max(0,innerH-stripH-separator)
   view.body.Position=offset(pad,pad+stripH+separator);view.body.Size=offset(innerW,bodyH)
   -- A single panel already supplies its own surface and border.
   if view.stackedAppearance~=stacked then
    view.stackedAppearance=stacked
    local function surface(obj)
     local e=obj and self.ui.appearanceObjects and self.ui.appearanceObjects[obj]
     if e then e.customInvisible=not stacked;self.ui:_applyAppearanceObject(obj,e) end
    end
    surface(view.frame);surface(view.frame:FindFirstChildOfClass("UIStroke"))
   end
			for i,id in ipairs(node.ids) do
				local p=self.byId[id]
				if p and p.side~="floating" then
					local b=view.buttons[id]
					if not b then
						b=self.ui:_button(view.tabs,p.title,{Size=offset(68,25)})
						view.buttons[id]=b
						b.Activated:Connect(function()
                            local changed=node.active~=id
                            node.active=id;self:_layout()
                            if changed and self.ui._motionStack then self.ui:_motionStack(p) end
                        end)
                        b.InputBegan:Connect(function(input)
                            if self.ui.stackTabDrag and starts(input) then local panel=self.byId[id];if panel then panel:_drag(input) end end
                        end)
					end
					b.LayoutOrder=i
					b.Text=p.title
					b.Size=offset(math.clamp(uxTextWidth(b,b.Text)+24,64,250),math.min(25,stripH))
					self.ui:_paint(b,"BackgroundColor3",node.active==id and "accent" or "field")
					self.ui:_paint(b,"TextColor3",node.active==id and "ink" or "text")
					p.frame.Parent=view.body;p.frame.Position=offset(0,0)
					p.frame.Size=p.collapsed and size(0,math.min(HEADER,bodyH)) or UDim2.fromScale(1,1)
					p.frame.ZIndex=1;p.frame.Visible=node.active==id
				end
			end
			for id,b in pairs(view.buttons) do if not table.find(node.ids,id) then discard(self.ui,b);view.buttons[id]=nil end end
		else
			if not view then view=self:_splitView(node);self.views[node]=view end
			local span=node.axis=="x" and w or h
			local gap=math.min(math.max(0,span),self.ui.appearance and self.ui.appearance.dockGap or 7)
			local space=math.max(0,span-gap)
			local min=math.min(100,math.floor(space*.35))
			local a=math.clamp(math.floor(space*node.ratio),min,math.max(min,space-min))
			local b=math.max(0,space-a)
			view.gap=gap;view.space=space;view.leading=a;view.minimum=min;view.length=node.axis=="x" and h or w
			if node.axis=="x" then
				view.frame.Position=offset(x+a,y);view.frame.Size=offset(gap,h)
				visit(node.a,x,y,a,h);visit(node.b,x+a+gap,y,b,h)
			else
				view.frame.Position=offset(x,y+a);view.frame.Size=offset(w,gap)
				visit(node.a,x,y,w,a);visit(node.b,x,y+a+gap,w,b)
			end
			self:_refreshSplitHandle(view)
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
			if view.hit and view.dot then
    view.alive=false
    if view.activeGesture and self.ui.gesture==view.activeGesture then self.ui:_cancelGesture() end
   end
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
local oldGet=NExisUI.GetLayout
function NExisUI:GetLayout()
	local data=oldGet(self);data.version=2
	for _,t in ipairs(self.tabs) do
		data.tabs[t.name]._dockTree=Tree.copy(t.tree)
		for _,p in ipairs(t.panels) do data.tabs[t.name][p.id].autoHidden=p.autoHidden==true end
	end
	return data
end
local oldApply=NExisUI.ApplyLayout
function NExisUI:ApplyLayout(data)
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
NExisUI.VERSION="0.3.0"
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
		head.Text=tostring(#control:Get()).." selected"
		container.Visible=open
		local h=#options*28+math.max(0,#options-1)*3
		container.Size=size(0,h);row.Size=size(-5,open and 57+h or 53)
		for v,b in pairs(buttons) do
			b.Text=tostring(v)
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
	local lastFirst,lastVisible,lastWidth,pending
	local function refresh(force)
		if not scroll.Parent then return end
		local visible=math.max(1,math.ceil(scroll.AbsoluteSize.Y/stride)+2)
		local first=math.max(1,math.floor(scroll.CanvasPosition.Y/stride)+1)
		local needed=math.min(visible,#data)
		local gutter=math.max(5,(scroll.ScrollBarThickness or 0)+2)
  local width=scroll.AbsoluteSize.X
  if not force and lastFirst==first and lastVisible==needed and lastWidth==width then return end
  lastFirst,lastVisible,lastWidth=first,needed,width
		for i=1,needed do
			local entry=pool[i]
			if not entry then
				local b=ui:_button(scroll,"",{Size=size(-gutter,stride-2),TextXAlignment=Enum.TextXAlignment.Left,ClipsDescendants=true})
				entry={button=b,index=0};pool[i]=entry
				b.Activated:Connect(function() if data[entry.index]~=nil then call(options.onSelect,data[entry.index],entry.index) end end)
    if options.ContextMenu then
     entry.context=ui:BindContextMenu(b,function(ctx)
      local item=data[entry.index];if item==nil then return {} end
      if type(options.ContextMenu)=="function" then return options.ContextMenu(item,entry.index,ctx) end
      return options.ContextMenu
     end,{Data=function() return data[entry.index] end,Index=function() return entry.index end,Width=options.ContextMenuWidth})
    end
			end
			entry.button.Size=size(-gutter,stride-2)
   local index=first+i-1
   if entry.context and (entry.index~=index or entry.contextItem~=data[index]) then entry.context:Close("row-recycled") end
   entry.index=index;entry.contextItem=data[index]
			entry.button.Visible=data[index]~=nil
			if data[index]~=nil then
				entry.button.Position=offset(0,(index-1)*stride)
				local ok,value=pcall(options.format or tostring,data[index],index)
				entry.button.Text=ok and tostring(value) or "Unavailable"
				if options.render then call(options.render,entry,data[index],index) end
			end
		end
		for i=needed+1,#pool do if pool[i].context then pool[i].context:Close("row-hidden") end;pool[i].button.Visible=false end
	end
	function control:SetItems(values,preserveScroll)
		data=values or {};scroll.CanvasSize=offset(0,#data*stride)
		if not preserveScroll then scroll.CanvasPosition=Vector2.new(0,0) end;refresh(true);return self
	end
	function control:GetItems() return data end
	control.Scroll=scroll;control.Row=row;control.Pool=pool
	function control:Refresh() refresh(true);return self end
	local function schedule()
		if pending then return end;pending=true
		task.defer(function() pending=false;refresh(false) end)
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(schedule)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
 scroll:GetPropertyChangedSignal("ScrollBarThickness"):Connect(function() refresh(true) end)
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
			return string.rep("  ",entry.depth)..tostring(n.text or n.name or n.id)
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
function NExisUI:Tooltip(target,text)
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
function NExisUI:Modal(title,message,actions)
	if self.modal and self.modal.Parent then discard(self,self.modal) end
	self:_cancelGesture()
	local shade=self:_frame(self.root,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),
		BackgroundTransparency=.35,ZIndex=200,Active=true})
	self.modal=shade
	local modal=self:_frame(shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),ClipsDescendants=true},"panel")
	self:_stroke(modal)
	local scroll=self:_scroll(modal,{CanvasSize=offset(0,150)})
	local content=self:_frame(scroll,{Size=offset(180,150),BackgroundTransparency=1,ClipsDescendants=true})
	local heading=self:_text(content,title,{Position=offset(0,0),Size=size(0,28),Font=Enum.Font.BuilderSansBold,TextSize=17})
	local info=self:_text(content,message,{Position=offset(0,32),Size=size(0,72),TextWrapped=true})
	local buttons=self:_frame(content,{Position=offset(0,111),Size=size(0,34),BackgroundTransparency=1,ClipsDescendants=true})
	local options=actions or {{text="OK"}}
	local actionButtons={}
	local connection
	local function close() if shade.Parent then discard(self,shade) end;if self.modal==shade then self.modal=nil end end
	for i,a in ipairs(options) do
		local b=self:_button(buttons,a.text or "OK",{LayoutOrder=i,ClipsDescendants=true},i==1 and "accent" or "field")
		actionButtons[i]=b;b.Activated:Connect(function() close();call(a.callback) end)
	end
	local function fitModal()
		if not modal.Parent then return end
		local v=self.root.AbsoluteSize;local m=math.min(6,math.floor(math.min(v.X,v.Y)/4))
		local w=math.max(0,math.min(430,v.X*.85,v.X-2*m));local h=math.max(0,math.min(190,v.Y-2*m))
		local a=self.appearance or {};local pad=math.min(math.max(10,uxSafeInset(a.panelRadius or 0,a.borderWidth or 1,w,h)),math.floor(math.min(w,h)/2))
		modal.Size=offset(w,h);scroll.Position=offset(pad,pad);scroll.Size=UDim2.new(1,-2*pad,1,-2*pad)
		local gutter=math.max(5,(scroll.ScrollBarThickness or 4)+2);local available=math.max(0,w-2*pad-gutter)
		local cw=math.max(90,available);local cols=math.max(1,math.min(#actionButtons,math.floor((cw+5)/90)))
		local bw=math.max(0,math.floor((cw-5*(cols-1))/cols));local rows=math.max(1,math.ceil(#actionButtons/cols))
		local contentH=111+rows*37
		content.Size=offset(cw,contentH);buttons.Size=size(0,rows*37)
		for i,b in ipairs(actionButtons) do
			local line=math.floor((i-1)/cols);local count=math.min(cols,#actionButtons-line*cols)
			local left=math.floor(math.max(0,cw-count*bw-math.max(0,count-1)*5)/2)
			b.Size=offset(bw,32);b.Position=offset(left+((i-1)%cols)*(bw+5),line*37)
		end
		scroll.ScrollingDirection=cw>available and Enum.ScrollingDirection.XY or Enum.ScrollingDirection.Y
		scroll.CanvasSize=offset(cw>available and cw+gutter or 0,contentH)
	end
	connection=self.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitModal)
	shade.Destroying:Connect(function() if connection then connection:Disconnect();connection=nil end end)
	fitModal()
	if self._motionModal then self:_motionModal(shade,modal) end
	return close
end
function NExisUI:ContextMenu(target,actions)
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
NExisUI.VERSION="0.4.0"
P.Slate={background="#0F141B",toolbar="#18212C",panel="#222D39",field="#111922",
	border="#3A4A5C",text="#E3ECF5",muted="#A4B5C7",accent="#70C6E8",ink="#0D1820",good="#78D8B1"}
P.Amber={background="#151416",toolbar="#201D20",panel="#2B282B",field="#181619",
	border="#51474C",text="#F0E9E8",muted="#B7A9AA",accent="#F5B566",ink="#21170D",good="#90D4AC"}
local DENSITY={Compact={gap=4,padding=6},Normal={gap=7,padding=9},Comfortable={gap=11,padding=13}}
local ICONS={add="+",remove="-",close="x",check="✓",arrowRight=">",arrowDown="v",
	expand="↗",dock="↙",pin="P",settings="≡",search="?",menu="...",refresh="↻",lock="L"}
local baseNew=NExisUI.new
function NExisUI.new(options)
	options=options or {}
	local ui=baseNew(options)
	ui:SetDensity(options.density or "Normal")
	ui:SetAnimations(options.animations~=false)
	if options.fontScale then ui:SetFontScale(options.fontScale) end
	return ui
end
function NExisUI:RegisterTheme(name,tokens)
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
local setBuiltIn=NExisUI.SetTheme
function NExisUI:SetTheme(name)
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
function NExisUI:GetThemes()
	local t={}
	for name in pairs(P) do table.insert(t,name) end
	for name in pairs(self.customThemes or {}) do if not P[name] then table.insert(t,name) end end
	table.sort(t);return t
end
function NExisUI:SetDensity(mode)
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
-- Visual button feedback is installed by the 3.5 motion system.
function NExisUI:SetAnimations(enabled) self.motionEnabled=enabled~=false end
local designPaint=NExisUI._paint
function NExisUI:_paint(obj,property,token)
	designPaint(self,obj,property,token)
	if property=="TextColor3" and (obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton")) then
		self.baseText=self.baseText or setmetatable({},{__mode="k"})
		if not self.baseText[obj] then self.baseText[obj]=obj.TextSize end
		obj.TextSize=math.max(9,math.floor(self.baseText[obj]*(self.fontScale or 1)+.5))
	end
end
function NExisUI:SetFontScale(scale)
	self.fontScale=math.clamp(finite(scale,1),.8,1.25)
	for obj,base in pairs(self.baseText or {}) do
		if obj.Parent then obj.TextSize=math.max(9,math.floor(base*self.fontScale+.5)) end
	end
end
function NExisUI:GetDesignTokens()
	local colors={};for k,v in pairs(self.palette) do colors[k]=v end
	local density=DENSITY[self.density or "Normal"]
	return {colors=colors,spacing={gap=density.gap,padding=density.padding},fontScale=self.fontScale or 1}
end
function Panel:IconButton(icon,text,callback,style)
	local symbol=ICONS[icon] or ""
	return self:Button(symbol~="" and (symbol.."  "..text) or text,callback,style)
end
local getDesignLayout=NExisUI.GetLayout
function NExisUI:GetLayout()
	local data=getDesignLayout(self);data.design={density=self.density,fontScale=self.fontScale or 1};return data
end
local applyDesignLayout=NExisUI.ApplyLayout
function NExisUI:ApplyLayout(data)
	if not applyDesignLayout(self,data) then return false end
	if type(data.design)=="table" then
		self:SetDensity(data.design.density)
		self:SetFontScale(data.design.fontScale)
	end
	if self.customThemes and self.customThemes[data.theme] then self:SetTheme(data.theme) end
	return true
end

-- Runtime performance & lifecycle v0.5.0 --------------------------------------
NExisUI.VERSION="0.5.0"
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
local paintStyled=NExisUI._paint
function NExisUI:_paint(obj,property,token)
	local entries=self.colors[obj]
	local value=self.palette[token]
	if entries and entries[property]==token and obj[property]==value then return end
	paintStyled(self,obj,property,token)
	self.metrics=self.metrics or {layoutPasses=0,layoutMs=0,styleWrites=0}
	self.metrics.styleWrites=self.metrics.styleWrites+1
end
function NExisUI:GetDiagnostics()
	local m=self.metrics or {}
	local conn=0;for _,c in ipairs(self.connections) do if c.Connected~=false then conn=conn+1 end end
	local panels,views=0,0
	for _,tab in ipairs(self.tabs) do panels=panels+#tab.panels;for _ in pairs(tab.views or {}) do views=views+1 end end
	return {fps=self.fps,layoutPasses=m.layoutPasses or 0,lastLayoutMs=m.layoutMs or 0,
		styleWrites=m.styleWrites or 0,connections=conn,panels=panels,views=views}
end
function NExisUI:_forgetConnection(connection)
	connection:Disconnect()
	local i=table.find(self.connections,connection)
	if i then table.remove(self.connections,i) end
end

-- Versioned layout persistence v0.6.0 -----------------------------------------
NExisUI.VERSION="0.6.0"
local MAX_LAYOUT_BYTES=65536
NExisUI.MAX_LAYOUT_BYTES=MAX_LAYOUT_BYTES

local function validIdentifier(name)
	return type(name)=="string" and #name>=1 and #name<=32 and name:match("^[%w_%-]+$")~=nil
end
NExisUI.IsIdentifier=validIdentifier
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
function NExisUI.ValidateLayout(data)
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
local priorGetLayout=NExisUI.GetLayout
function NExisUI:GetLayout()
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
local priorApplyLayout=NExisUI.ApplyLayout
function NExisUI:ApplyLayout(data)
	local clean,err=NExisUI.ValidateLayout(data)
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
function NExisUI.EncodeLayout(data)
	local clean,err=NExisUI.ValidateLayout(data)
	if not clean then return nil,err end
	local ok,json=pcall(function() return game:GetService("HttpService"):JSONEncode(clean) end)
	if not ok then return nil,tostring(json) end
	if #json>MAX_LAYOUT_BYTES then return nil,"Layout exceeds 64 KiB" end
	return json
end
function NExisUI.DecodeLayout(json)
	if type(json)~="string" or #json>MAX_LAYOUT_BYTES then return nil,"Invalid layout size" end
	local ok,data=pcall(function() return game:GetService("HttpService"):JSONDecode(json) end)
	if not ok then return nil,"Malformed JSON" end
	return NExisUI.ValidateLayout(data)
end
function NExisUI:ExportLayout() return NExisUI.EncodeLayout(self:GetLayout()) end
function NExisUI:ImportLayout(json)
	local data,err=NExisUI.DecodeLayout(json)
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
NExisUI.VERSION="0.7.0"
local Manager={}
Manager.__index=Manager
local managerSerial=0
local function copyDict(t) local out={};for k,v in pairs(t or {}) do out[k]=v end;return out end
function NExisUI.newManager(options)
	options=options or {}
	managerSerial=managerSerial+1
	local self=setmetatable({name=(options.name or "NExisWorkspace").."_"..managerSerial,windows={},order={},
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
	local ui=NExisUI.new(opts)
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
		ui.maximized=nil;ui.requestedSize=Vector2.new(math.max(1,width-8),math.max(1,height-8))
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
	local data={version=1,kind="NExisUIWorkspace",order={},windows={},active=self.active and self.active.windowId}
	for _,id in ipairs(self.order) do
		local ui=self.windows[id]
		if ui and not ui.unloaded then table.insert(data.order,id);data.windows[id]=ui:GetLayout() end
	end
	return data
end
function Manager:ApplyWorkspace(data)
	if type(data)~="table" or data.version~=1 or (data.kind~="NExisUIWorkspace" and data.kind~="DockUIWorkspace") or type(data.windows)~="table" then return false,"Invalid workspace" end
	local valid={};local count=0
	for id,layout in pairs(data.windows) do
		count=count+1
		if count>16 or not validIdentifier(id) then return false,"Invalid workspace window" end
		local clean,err=NExisUI.ValidateLayout(layout)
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
local windowVisible=NExisUI.SetVisible
function NExisUI:SetVisible(value)
	windowVisible(self,value)
	if self.manager then
		if self.visible then self.manager:Focus(self) else self.manager:_refresh() end
	end
end
function NExisUI:Focus()
	if self.manager then return self.manager:Focus(self) end
	return not self.unloaded
end

-- Interaction and accessibility v0.8.0 ---------------------------------------
NExisUI.VERSION="0.8.0"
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
function NExisUI:ToggleMaximized()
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
function NExisUI:RegisterCommand(id,title,callback,keywords)
	assert(validIdentifier(id) and type(callback)=="function","Invalid command")
	self.commands=self.commands or {}
	self.commands[id]={id=id,title=tostring(title),keywords=tostring(keywords or ""),run=callback}
	return self
end
function NExisUI:RemoveCommand(id)
	if self.commands then self.commands[id]=nil end
end
function NExisUI:_commandItems()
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
function NExisUI:RunCommand(id)
	for _,c in ipairs(self:_commandItems()) do
		if c.id==id then call(c.run);return true end
	end
	return false
end
function NExisUI:CloseCommandPalette()
	local dialog=self.commandDialog
	if not dialog then return end
	self.commandDialog=nil
	if dialog.box then pcall(function() dialog.box:ReleaseFocus() end) end
	if dialog.frame and dialog.frame.Parent then discard(self,dialog.frame) end
end
function NExisUI:OpenCommandPalette()
	if self.unloaded then return false end
	self:SetVisible(true);self:Focus();self:_cancelGesture()
	self:CloseCommandPalette()
	local frame=self:_frame(self.root,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),
		BackgroundTransparency=.38,ZIndex=190,Active=true})
	local popup=self:_frame(frame,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.10),
		Size=UDim2.new(.88,0,.72,0),ClipsDescendants=true},"panel")
	make("UISizeConstraint",{MaxSize=Vector2.new(520,420)},popup);self:_stroke(popup)
	local heading=self:_text(popup,"Command palette",{Position=offset(10,4),Size=size(-50,26),Font=Enum.Font.BuilderSansBold})
	local close=self:_button(popup,"Close",{Position=UDim2.new(1,-34,0,4),Size=offset(30,26)})
	local box=make("TextBox",{Position=offset(10,34),Size=size(-20,34),Text="",PlaceholderText="Search commands and panels",
		Font=Enum.Font.BuilderSans,TextSize=14,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left},popup)
	self:_paint(box,"BackgroundColor3","field");self:_paint(box,"TextColor3","text");self:_paint(box,"PlaceholderColor3","muted");inset(box,6)
	local results=self:_scroll(popup,{Position=offset(10,76),Size=UDim2.new(1,-20,1,-84)})
	list(results,3)
	local function fitPalette()
		local v=self.root.AbsoluteSize;local w=math.max(0,math.min(520,v.X*.88));local h=math.max(0,math.min(420,v.Y*.72))
		local a=self.appearance or {};local pad=math.min(math.max(8,uxSafeInset(a.panelRadius or 0,a.borderWidth or 1,w,h)),math.floor(math.min(w,h)/2))
		popup.Size=offset(w,h)
		local inner=math.max(0,w-2*pad);local ih=math.max(0,h-2*pad)
		local closeW=math.min(30,inner);local headH=math.min(26,ih)
		heading.Position=offset(pad,pad);heading.Size=offset(math.max(0,inner-closeW-4),headH)
		close.Position=offset(pad+inner-closeW,pad);close.Size=offset(closeW,headH);close.ClipsDescendants=true
		local searchY=math.min(ih,headH+4);local searchH=math.min(34,math.max(0,ih-searchY))
		box.Position=offset(pad,pad+searchY);box.Size=offset(inner,searchH);box.ClipsDescendants=true
		local resultsY=math.min(ih,searchY+searchH+6)
		results.Position=offset(pad,pad+resultsY);results.Size=offset(inner,math.max(0,ih-resultsY))
	end
	local fitConnection=self.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPalette)
	frame.Destroying:Connect(function() fitConnection:Disconnect() end);fitPalette()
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
	self:BindIcon(close,"x",{only=true});close.Activated:Connect(function() self:CloseCommandPalette() end)
	box:GetPropertyChangedSignal("Text"):Connect(filter)
	box.FocusLost:Connect(function(enter) if enter and self.commandDialog==d then d.run(d.index) end end)
	filter()
	pcall(function() box:CaptureFocus() end)
	return true
end
function NExisUI:_navKey(input,processed)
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
function NExisUI:EnableHistory(limit)
	self.history={limit=math.floor(bounded(limit,30,2,100)),items={},index=0,depth=0,applying=false}
	self:CheckpointLayout()
	return self
end
function NExisUI:CheckpointLayout()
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
function NExisUI:_historyStep(delta)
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
function NExisUI:UndoLayout() return self:_historyStep(-1) end
function NExisUI:RedoLayout() return self:_historyStep(1) end
local historyBegin=NExisUI._begin
function NExisUI:_begin(input,onMove,onEnd)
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
	historyWrap(NExisUI,method,function(ui) return ui end)
end
local historyVisible=NExisUI.SetVisible
function NExisUI:SetVisible(value)
	if not value then self:CloseCommandPalette() end
	return historyVisible(self,value)
end
-- Native GuiButton selection enables Roblox's gamepad selection flow.
local navigationButton=NExisUI._button
function NExisUI:_button(parent,text,props,token)
	local obj=navigationButton(self,parent,text,props,token)
	obj.Selectable=(props==nil or props.Selectable~=false)
	return obj
end

-- Reliability, bounds and lifecycle v0.9.0 ----------------------------------
NExisUI.VERSION="0.9.0"
local guardedTab=NExisUI.Tab
function NExisUI:Tab(name)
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
local safeSelectTab=NExisUI.SelectTab
function NExisUI:SelectTab(tab)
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
function NExisUI:BatchLayout(callback)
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
function NExisUI:ValidateInvariants()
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
local lifecycleVisible=NExisUI.SetVisible
function NExisUI:SetVisible(value)
	if not value then
		if self.modal and self.modal.Parent then discard(self,self.modal);self.modal=nil end
		for _,entry in pairs(self.contextMenus or {}) do entry.close() end
	end
	return lifecycleVisible(self,value)
end
local lifecycleCleanup=NExisUI._cleanup
function NExisUI:_cleanup()
	if self.unloaded then return end
	self:CloseCommandPalette()
	for _,entry in pairs(self.contextMenus or {}) do entry.close() end
	lifecycleCleanup(self)
	if self.contextMenus then table.clear(self.contextMenus) end
	if self.commands then table.clear(self.commands) end
	self.history=nil
end
local cleanupNew=NExisUI.new
function NExisUI.new(options)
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
local oldRaise=NExisUI._raise
function NExisUI:_raise(panel)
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
NExisUI.VERSION="1.0.0"
NExisUI.LAYOUT_VERSION=3
NExisUI.WORKSPACE_VERSION=1
function NExisUI:GetVersion() return NExisUI.VERSION end
function NExisUI:GetTab(name) return self.byTab[name] end
function Tab:GetPanel(id) return self.byId[id] end
function NExisUI:GetPanel(id,tabName)
	local tab=tabName==nil and self.home or self.byTab[tabName]
	return tab and tab.byId[id] or nil
end
function NExisUI:SetTitle(title)
	self.title=tostring(title)
	self.titleBar.Text=self.title;self.restore.Text=self.title
	return self
end
function NExisUI:SetWindowSize(width,height)
	self.maximized=nil
	self.requestedSize=Vector2.new(bounded(width,self.requestedSize.X,160,10000),bounded(height,self.requestedSize.Y,120,10000))
	self:_fit(false);self:CheckpointLayout();return self
end
function NExisUI:SetWindowPosition(x,y)
	self.maximized=nil
	self:_moveWindow(finite(x,self.main.Position.X.Offset),finite(y,self.main.Position.Y.Offset))
	self:CheckpointLayout();return self
end
function NExisUI:GetWindowRect()
	return {x=self.main.Position.X.Offset,y=self.main.Position.Y.Offset,w=self.main.AbsoluteSize.X,h=self.main.AbsoluteSize.Y}
end
function NExisUI:Destroy() self:Unload() end
function Panel:SetTitle(title)
	if self.destroyed then return false end
	self.title=tostring(title);self.header.Text=self.title
	local node=Tree.find(self.tab.tree,self.id)
	local view=node and self.tab.views[node]
	if view and view.buttons and view.buttons[self.id] then view.buttons[self.id].Text=self.title end
	local rail=self.tab.railButtons[self];if rail then rail.Text=self.title end
	return true
end
function NExisUI:ResetHistory() if self.history then self:EnableHistory(self.history.limit) end;return self end

-- Appearance engine v1.1.0 ---------------------------------------------------
NExisUI.VERSION="1.1.0"
local APPEARANCE_DEFAULT={
	windowRadius=0,panelRadius=0,controlRadius=0,indicatorRadius=0,imageRadius=0,
	borderWidth=1,borderTransparency=0,windowTransparency=0,panelTransparency=0,controlTransparency=0,
	navigation="Top",sidebarWidth=145,header="Compact",showAvatar=true,showStatus=true,
	tabHeight=28,dockGap=7,dockHandleStyle="Dot",dockHandleSize=6,windowPadding=0,scrollbarWidth=4,
}
local APPEARANCES={}
local function normalizeAppearance(values,base)
	values=type(values)=="table" and values or {}
	base=base or APPEARANCE_DEFAULT
	local out={}
	for k,v in pairs(APPEARANCE_DEFAULT) do out[k]=base[k]==nil and v or base[k] end
	for _,name in ipairs({"windowRadius","panelRadius","controlRadius","indicatorRadius","imageRadius"}) do
		-- Legacy keys are accepted in saved layouts but no longer affect geometry.
		out[name]=0
	end
	out.borderWidth=bounded(values.borderWidth,out.borderWidth,0,4)
	for _,name in ipairs({"borderTransparency","windowTransparency","panelTransparency","controlTransparency"}) do
		out[name]=bounded(values[name],out[name],0,.85)
	end
	out.sidebarWidth=math.floor(bounded(values.sidebarWidth,out.sidebarWidth,100,260)+.5)
	out.tabHeight=math.floor(bounded(values.tabHeight,out.tabHeight,24,42)+.5)
	out.dockGap=math.floor(bounded(values.dockGap,out.dockGap,3,14)+.5)
 out.dockHandleSize=math.floor(bounded(values.dockHandleSize,out.dockHandleSize,3,12)+.5)
 if values.dockHandleStyle=="Dot" or values.dockHandleStyle=="Pill" or values.dockHandleStyle=="Hidden" then out.dockHandleStyle=values.dockHandleStyle end
	out.windowPadding=math.floor(bounded(values.windowPadding,out.windowPadding,0,16)+.5)
	out.scrollbarWidth=math.floor(bounded(values.scrollbarWidth,out.scrollbarWidth,0,10)+.5)
	if values.navigation=="Top" or values.navigation=="Left" or values.navigation=="Right" then out.navigation=values.navigation end
	if values.header=="Compact" or values.header=="Profile" then out.header=values.header end
	for _,name in ipairs({"showAvatar","showStatus"}) do if type(values[name])=="boolean" then out[name]=values[name] end end
	return out
end
APPEARANCES.Square=normalizeAppearance({})
-- Legacy preset IDs are still accepted; only their non-radius properties remain.
APPEARANCES.Soft=normalizeAppearance({windowPadding=4})
APPEARANCES.Rounded=normalizeAppearance({windowPadding=8,dockGap=8,tabHeight=32})
APPEARANCES.Pill=normalizeAppearance({windowPadding=9,dockGap=9,tabHeight=34})
APPEARANCES.Borderless=normalizeAppearance({borderWidth=0,windowPadding=4,dockGap=6})
APPEARANCES.Translucent=normalizeAppearance({windowTransparency=.23,panelTransparency=.18,controlTransparency=.15,borderTransparency=.4,windowPadding=6})
APPEARANCES.Sidebar=normalizeAppearance({navigation="Left",header="Profile",windowPadding=7,dockGap=8,sidebarWidth=144,tabHeight=33})
P.Midnight={background="#0D1020",toolbar="#151A2E",panel="#1C233B",field="#10152A",border="#303A58",
	text="#E3E9FB",muted="#99A6C8",accent="#A1A9F8",ink="#15182D",good="#89D6AD"}
P.Forest={background="#0E1613",toolbar="#16221C",panel="#1F2C23",field="#131B17",border="#34483C",
	text="#E4EFE7",muted="#9DB2A3",accent="#8FD5A5",ink="#13221A",good="#9AE3B6"}
P.Rose={background="#181216",toolbar="#221920",panel="#30232C",field="#1B141A",border="#533B48",
	text="#F4E7EE",muted="#C0A3B4",accent="#E6ABC9",ink="#2C1924",good="#9DDABC"}
local function appearanceCopy(t)
	local out={};for k,v in pairs(t) do out[k]=v end;return out
end
local function alphaFor(role,a)
	if role=="window" then return a.windowTransparency end
	if role=="panel" or role=="chrome" then return a.panelTransparency end
	if role=="control" then return a.controlTransparency end
	return 0
end
function NExisUI:_applyAppearanceObject(obj,entry)
	if not obj.Parent then return end
	local a=self.appearance or APPEARANCE_DEFAULT
	if entry.role=="stroke" then
		if obj.Thickness~=a.borderWidth then obj.Thickness=a.borderWidth end
		if obj.Transparency~=a.borderTransparency then obj.Transparency=a.borderTransparency end
		obj.Enabled=a.borderWidth>0
		return
	end
	if entry.role=="scroll" then if obj.ScrollBarThickness~=a.scrollbarWidth then obj.ScrollBarThickness=a.scrollbarWidth end;return end
 -- Only destroy a corner owned by the old appearance engine. Developer-created
 -- native shapes and intentional component markers are not modified.
 if entry.corner and entry.corner.Parent==obj then entry.corner:Destroy() end
 entry.corner=nil;entry.lastRadius=0
	if entry.alpha~=nil then
		local alpha=entry.alpha+(1-entry.alpha)*alphaFor(entry.role,a)
		if entry.idle~=alpha or obj.BackgroundTransparency~=alpha then obj.BackgroundTransparency=alpha end
		entry.idle=alpha
	end
end
function NExisUI:_registerAppearance(obj,role,alpha)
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
function NExisUI:StyleObject(obj,role)
	local allowed={window=true,panel=true,chrome=true,control=true,indicator=true,image=true,badge=true,stroke=true,scroll=true}
	assert(allowed[role],"Invalid appearance role")
	local alpha
	if role~="stroke" and role~="scroll" then alpha=obj.BackgroundTransparency end
	return self:_registerAppearance(obj,role,alpha)
end
local appearanceFrame=NExisUI._frame
function NExisUI:_frame(parent,props,token)
	local obj=appearanceFrame(self,parent,props,token)
	if token and token~="background" and token~="panel" and token~="toolbar" and token~="field" then
		self:_registerAppearance(obj,"indicator",obj.BackgroundTransparency)
	elseif token then
		self:_registerAppearance(obj,token=="background" and "window" or token=="panel" and "panel" or token=="toolbar" and "chrome" or "control",obj.BackgroundTransparency)
	end
	return obj
end
local appearanceButton=NExisUI._button
function NExisUI:_button(parent,text,props,token)
	local b=appearanceButton(self,parent,text,props,token)
	return self:_registerAppearance(b,"control",b.BackgroundTransparency)
end
local appearanceStroke=NExisUI._stroke
function NExisUI:_stroke(obj,token)
	local line=appearanceStroke(self,obj,token)
	return self:_registerAppearance(line,"stroke")
end
local appearanceScroll=NExisUI._scroll
function NExisUI:_scroll(parent,props)
	return self:_registerAppearance(appearanceScroll(self,parent,props),"scroll")
end
local appearancePaint=NExisUI._paint
function NExisUI:_paint(obj,property,token)
	appearancePaint(self,obj,property,token)
	if property=="BackgroundColor3" and obj:IsA("TextBox") and not (self.appearanceObjects and self.appearanceObjects[obj]) then
		self:_registerAppearance(obj,"control",obj.BackgroundTransparency)
	end
end
function NExisUI:RegisterAppearance(name,values)
	if type(name)~="string" or #name<1 or #name>48 or name=="Custom" or type(values)~="table" then return false,"Invalid appearance preset" end
	self.customAppearances=self.customAppearances or {}
	local base=APPEARANCES[values.preset] or self.customAppearances[values.preset] or APPEARANCE_DEFAULT
	self.customAppearances[name]=normalizeAppearance(values,base)
	return true
end
function NExisUI:GetAppearances()
	local out={};for name in pairs(APPEARANCES) do
		if name~="Soft" and name~="Rounded" and name~="Pill" then table.insert(out,name) end
	end
	for name in pairs(self.customAppearances or {}) do if not APPEARANCES[name] then table.insert(out,name) end end
	table.sort(out);return out
end
function NExisUI:GetAppearance()
	return appearanceCopy(self.appearance or APPEARANCE_DEFAULT),self.appearanceName or "Square"
end
function NExisUI:_updateNavCanvas(scroll,strip)
	local vertical=self.appearance and self.appearance.navigation~="Top"
	local extent=strip.AbsoluteContentSize
	scroll.CanvasSize=vertical and offset(0,extent.Y+8) or offset(extent.X+8,0)
end
function NExisUI:_applyChrome()
	if self.unloaded or not self.pinnedList then return end
	local a=self.appearance or APPEARANCE_DEFAULT
	local width=self.main.AbsoluteSize.X
	local height=self.main.AbsoluteSize.Y
	if width<=1 then width=self.requestedSize.X end
	if height<=1 then height=self.requestedSize.Y end
 local margin=math.min(math.max(a.windowPadding,uxSafeInset(a.windowRadius,a.borderWidth,width,height)),math.floor(math.min(width,height)/2))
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
 local pinnedCount,pinnedRows,order=0,0,0
 local top=a.navigation=="Top"
 for _,t in ipairs(navigationRoots(self)) do
  local parent=t.pinned and self.pinnedList or self.tabList
  order=order+1;t.button.LayoutOrder=order
  t.button.Parent=parent
  t.button.Size=top and offset(math.clamp(#navLabel(t)*8+24,78,168),a.tabHeight) or size(-8,a.tabHeight)
  if t.pinned then pinnedCount=pinnedCount+1;pinnedRows=pinnedRows+1 end
  if t.isGroup then
   for _,child in ipairs(t.children) do
    if child.navRow and not child.destroyed then
     order=order+1;child.navRow.LayoutOrder=order;child.navRow.Parent=parent
     child.navRow.Size=size(-8,a.tabHeight)
     child.navRow.Visible=not top and t.expanded
     child.button.Visible=child.navRow.Visible;child.button.Selectable=child.navRow.Visible
     child.button.Position=offset(17,0);child.button.Size=UDim2.new(1,-17,1,0)
     if t.pinned and child.navRow.Visible then pinnedRows=pinnedRows+1 end
    end
   end
  end
 end
 self.pinnedList.Visible=pinnedCount>0
 local dir=top and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
 local scrolling=top and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
 self.navStrip.FillDirection=dir;self.pinnedStrip.FillDirection=dir
 self.tabList.ScrollingDirection=scrolling;self.pinnedList.ScrollingDirection=scrolling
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
		local pinH=pinnedCount>0 and math.min(math.floor(interiorHeight*.42),pinnedRows*(a.tabHeight+4)+8) or 0
		self.tabList.Position=offset(navX,navY);self.tabList.Size=UDim2.new(0,navW,1,-navY-contentBottom-pinH-(pinH>0 and 4 or 0))
		self.pinnedList.Position=UDim2.new(0,navX,1,-contentBottom-pinH);self.pinnedList.Size=offset(navW,pinH)
		local workX=a.navigation=="Left" and margin+navW+8 or margin+8
		self.workspace.Position=offset(workX,navY)
		self.workspace.Size=UDim2.new(1,-margin*2-navW-16,1,-navY-contentBottom)
	end
	self:_updateNavCanvas(self.tabList,self.navStrip)
	self:_updateNavCanvas(self.pinnedList,self.pinnedStrip)
end
function NExisUI:_applyAppearance()
	for obj,entry in pairs(self.appearanceObjects or {}) do
		if obj.Parent then self:_applyAppearanceObject(obj,entry) else self.appearanceObjects[obj]=nil end
	end
	local previous=self.appearanceApplied
	local a=self.appearance
	local changed=not previous
	for _,key in ipairs({"navigation","header","windowPadding","borderWidth","sidebarWidth","tabHeight","showAvatar","showStatus","dockGap","dockHandleStyle","dockHandleSize"}) do if not previous or previous[key]~=a[key] then changed=true end end
	self.appearanceApplied=appearanceCopy(a)
	if changed then self:_applyChrome();for _,tab in ipairs(self.tabs) do tab:RequestLayout() end end
	-- Subscribers are internal controls or developer callbacks.
	for _,callback in ipairs(self.appearanceListeners or {}) do call(callback,self:GetAppearance()) end
end
function NExisUI:SetAppearance(value)
	local a,name
	if type(value)=="string" then
		a=(self.customAppearances and self.customAppearances[value]) or APPEARANCES[value]
		if not a then return false,"Unknown appearance" end
		name=value;a=normalizeAppearance(a)
	elseif type(value)=="table" then
		local base=APPEARANCES[value.preset] or (self.customAppearances and self.customAppearances[value.preset]) or self.appearance or APPEARANCE_DEFAULT
		a=normalizeAppearance(value,base);name=type(value.name)=="string" and #value.name<=48 and value.name or "Custom"
	else return false,"Expected preset name or options" end
	self.appearance=a;self.appearanceName=name;self:_applyAppearance()
	return true
end
function NExisUI:PatchAppearance(values)
	if type(values)~="table" then return false,"Expected appearance options" end
	self.appearance=normalizeAppearance(values,self.appearance or APPEARANCE_DEFAULT)
	self.appearanceName="Custom";self:_applyAppearance();return true
end
-- Kept as a compatibility no-op for scripts written against older versions.
function NExisUI:SetCornerRadius(_)
 return true
end
function NExisUI:OnAppearanceChanged(callback)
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
function NExisUI:SetIdentity(options)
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
local appearanceNew=NExisUI.new
function NExisUI.new(options)
	options=options or {}
	local ui=appearanceNew(options)
	ui.appearance=appearanceCopy(APPEARANCE_DEFAULT);ui.appearanceName="Square"
	ui.hideButton=ui.titleBar.Parent:FindFirstChild("NExisUIHide")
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
local appearanceTab=NExisUI.Tab
function NExisUI:Tab(name,pinned)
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
local appearanceManager=NExisUI.newManager
function NExisUI.newManager(options)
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
local validateAppearanceLayout=NExisUI.ValidateLayout
function NExisUI.ValidateLayout(data)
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
local snapshotAppearance=NExisUI.GetLayout
function NExisUI:GetLayout()
	local data=snapshotAppearance(self)
	data.appearance=appearanceCopy(self.appearance or APPEARANCE_DEFAULT)
	data.appearance.name=self.appearanceName or "Square"
	data.pinnedTabs={}
	for _,tab in ipairs(self.tabs) do if tab.pinned then table.insert(data.pinnedTabs,tab.name) end end
	return data
end
local restoreAppearance=NExisUI.ApplyLayout
function NExisUI:ApplyLayout(data)
	local clean,err=NExisUI.ValidateLayout(data)
	if not clean then return false,err end
	local ok,err=restoreAppearance(self,clean)
	if not ok then return false,err end
	if clean.pinnedTabs then
		for _,tab in ipairs(self.tabs) do tab.pinned=table.find(clean.pinnedTabs,tab.name)~=nil end
	end
	if clean.appearance then self:SetAppearance(clean.appearance) else self:_applyChrome() end
	return true
end
historyWrap(NExisUI,"SetAppearance",function(ui) return ui end)
historyWrap(NExisUI,"PatchAppearance",function(ui) return ui end)
historyWrap(NExisUI,"ApplyLayout",function(ui) return ui end)
historyWrap(Tab,"SetPinned",function(tab) return tab.ui end)
local appearanceCleanup=NExisUI._cleanup
function NExisUI:_cleanup()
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
	local card=ui:_frame(row,{Size=UDim2.fromScale(1,1),ClipsDescendants=true},"panel");ui:_stroke(card)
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
	local function fitIdentity()
  local w=math.max(0,row.AbsoluteSize.X)
  local a=ui.appearance or {}
  local pad=math.max(6,uxSafeInset(a.panelRadius or 0,a.borderWidth or 0,w,62))
  pad=math.min(pad,math.floor(w/2))
  local inner=math.max(0,w-2*pad);local narrow=inner<104
  if narrow then
   local imageW=math.min(40,inner)
   row.Size=size(-5,math.max(62,2*pad+imageW+45))
   picture.Position=offset(math.floor((w-imageW)/2),pad);picture.Size=offset(imageW,imageW)
   heading.Position=offset(pad,pad+imageW+2);heading.Size=offset(inner,23)
   note.Position=offset(pad,pad+imageW+25);note.Size=offset(inner,18)
  else
   local imageW=math.max(0,math.min(50,62-2*pad))
   row.Size=size(-5,62);picture.Position=offset(pad,pad);picture.Size=offset(imageW,imageW)
   local left=pad+imageW+8;local textW=math.max(0,w-left-pad)
   heading.Position=offset(left,4);heading.Size=offset(textW,27)
   note.Position=offset(left,31);note.Size=offset(textW,24)
  end
 end
 row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitIdentity);fitIdentity()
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
 local minimum=bounded(options.minWidth,76,44,320)
 local buttons={}
 for i,a in ipairs(actions) do
  local b=ui:_button(row,a.text or a[1] or "Action",{ClipsDescendants=true},a.style=="primary" and "accent" or "field")
  ui:_stroke(b,a.style=="primary" and "accent" or "border")
  if a.style=="outline" or a.style=="dotted" then ui:_registerAppearance(b,"control",1) end
  buttons[i]=b;if a.icon and ui.BindIcon then b:SetAttribute("NExisUICenterContent",true);ui:BindIcon(b,a.icon) end
  b.Activated:Connect(function() call(a.callback or a[2]) end)
 end
 local busy=false
 local function resize()
  if busy or not row.Parent then return end;busy=true
  local width=math.max(1,math.floor(row.AbsoluteSize.X))
  local desired=minimum
  for i,b in ipairs(buttons) do
   desired=math.max(desired,uxTextWidth(b,b.Text)+24+(actions[i].icon and (ui.iconSize or 16)+8 or 0))
  end
  desired=math.min(desired,bounded(options.maxWidth,320,minimum,640),width)
  local gap=6
  local cols=math.max(1,math.min(#buttons,math.floor((width+gap)/(desired+gap))))
  local w=options.fill==true and math.max(1,math.floor((width-(cols-1)*gap)/cols)) or desired
  for i,b in ipairs(buttons) do
   local col=(i-1)%cols;local line=math.floor((i-1)/cols)
   local count=math.min(cols,#buttons-line*cols)
   local span=count*w+math.max(0,count-1)*gap
   local align=options.Align or options.align or "Center"
   local left=align=="Left" and 0 or align=="Right" and math.max(0,width-span) or math.floor(math.max(0,width-span)/2)
   b.Position=offset(left+col*(w+gap),line*36)
   b.Size=offset(w,30)
  end
  local height=math.max(30,math.ceil(#buttons/cols)*36-gap)
  if row.Size.Y.Offset~=height then row.Size=size(-5,height) end
  busy=false
 end
 row:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
 for _,b in ipairs(buttons) do for _,k in ipairs({"Text","TextSize","Font"}) do b:GetPropertyChangedSignal(k):Connect(resize) end end
 ui.uxStripFits=ui.uxStripFits or {};ui.uxStripFits[row]=resize
 row.Destroying:Connect(function() ui.uxStripFits[row]=nil end);resize()
 return buttons
end
function NExisUI:SetAccentColor(color)
	if typeof(color)~="Color3" then return false end
	local tokens={}
	for key,value in pairs(self.palette) do tokens[key]=value end
	tokens.accent=color
	local function linear(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
 local luminance=.2126*linear(color.R)+.7152*linear(color.G)+.0722*linear(color.B)
 tokens.ink=(luminance+.05)/.05>=1.05/(luminance+.05) and Color3.fromRGB(0,0,0) or Color3.fromRGB(255,255,255)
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
		{"dockGap","Dock spacing",3,14,1},
        {"dockHandleSize","Dock handle size",3,12,1},
		{"windowPadding","Window padding",0,16,1},
		{"sidebarWidth","Sidebar width",100,260,5},
		{"tabHeight","Tab height",24,42,1},
	}) do
		controls[item[1]]=self:Slider(item[2],item[3],item[4],ui.appearance[item[1]],patch(item[1]),item[5])
	end
	controls.dockHandleStyle=self:Dropdown("Dock resize handle",{"Dot","Pill","Hidden"},ui.appearance.dockHandleStyle,patch("dockHandleStyle"))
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
	self:Button("Reset appearance",function() ui:SetAppearance("Square") end)
	local unsubscribe=ui:OnAppearanceChanged(function(data,name)
		if self.destroyed then return end
		for key,value in pairs(data) do if controls[key] and controls[key].Set then controls[key]:Set(value,true) end end
		controls.preset:Set(table.find(presets,name) and name or "Custom",true)
	end)
	self.frame.Destroying:Connect(unsubscribe)
	return controls
end
function NExisUI:CreateAppearanceTab(name,options)
	options=options or {}
	local tab=self:Tab(name or "Appearance",options.pinned~=false)
	local panel=tab:GetPanel("_appearance_controls")
	if panel then return tab,panel end
	panel=tab:Dock("Appearance editor",{id="_appearance_controls",side="center"})
	panel:AppearanceControls(options)
	if options.preview~=false then
		local preview=tab:Dock("Live preview",{id="_appearance_preview",side="right"})
		preview:Hub("NExisUI","")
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
NExisUI.VERSION="1.2.0"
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
function NExisUI:ResolveIcon(name,pack)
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
function NExisUI:GetIconPacks()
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
function NExisUI:_renderIconBinding(button,entry)
 if entry.overlay then discard(self,entry.overlay);entry.overlay=nil end
 button.TextTransparency=entry.original
 entry.glyph=nil;entry.label=nil
 local d=self.iconsEnabled~=false and entry.name and self:ResolveIcon(entry.name,entry.pack)
 if not d and (not entry.trailing or entry.trailing==0) then return end
 local n=entry.size or self.iconSize or 16
 local layer=make("Frame",{Name="NExisUIIcon",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=button.ZIndex+1},button)
 entry.overlay=layer
 local image=d and make("ImageLabel",{Name="Glyph",BackgroundTransparency=1,Active=false,Size=offset(n,n),
  AnchorPoint=Vector2.new(entry.only and .5 or 0,.5),Position=entry.only and UDim2.fromScale(.5,.5) or UDim2.new(0,5,.5,0),
  Image=d.Image,ImageRectSize=d.ImageRectSize,ImageRectOffset=d.ImageRectOffset,ScaleType=Enum.ScaleType.Fit,
  ImageColor3=button.TextColor3,ZIndex=layer.ZIndex},layer)
 entry.glyph=image;entry.label=nil
 if not entry.only then
  local left=d and n+11 or 9
  entry.label=make("TextLabel",{BackgroundTransparency=1,Active=false,Position=offset(left,0),Size=UDim2.new(1,-left-math.max(5,entry.trailing or 0),1,0),
   Text=button.Text,TextColor3=button.TextColor3,Font=button.Font,TextSize=button.TextSize,TextXAlignment=Enum.TextXAlignment.Left,
   TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=layer.ZIndex},layer)
 end
 button.TextTransparency=1
end
function NExisUI:BindIcon(button,name,options)
 options=options or {};self.iconBindings=self.iconBindings or {}
 local entry=self.iconBindings[button]
 if not entry then
  entry={original=button.TextTransparency or 0};self.iconBindings[button]=entry
  for _,p in ipairs({"Text","TextColor3","TextSize","Font"}) do
   button:GetPropertyChangedSignal(p):Connect(function()
    if entry.overlay and entry.overlay.Parent then
     if entry.label then entry.label[p]=button[p] end
     if p=="TextColor3" and entry.glyph then entry.glyph.ImageColor3=button.TextColor3 end
    end
   end)
  end
  button.Destroying:Connect(function() if self.iconBindings then self.iconBindings[button]=nil end end)
 end
 if entry.name==name and entry.only==(options.only==true) and entry.pack==options.pack and entry.size==options.size and entry.trailing==(options.trailing or 0) then return button end
 entry.name=name;entry.only=options.only==true;entry.pack=options.pack;entry.size=options.size;entry.trailing=options.trailing or 0
 self:_renderIconBinding(button,entry)
 return button
end
function NExisUI:_refreshIcons()
 for button,entry in pairs(self.iconBindings or {}) do
  if button.Parent then self:_renderIconBinding(button,entry) else self.iconBindings[button]=nil end
 end
 self:_applyChrome()
end
function NExisUI:SetIconProvider(provider)
 if provider~=nil and (type(provider)~="table" or (type(provider.Icon2)~="function" and type(provider.GetIcon)~="function")) then return false,"Invalid icon provider" end
 self.iconProvider=provider;self:_refreshIcons();return true
end
function NExisUI:RegisterIconPack(name,icons)
 if type(name)~="string" or not name:match("^[%w_-]+$") or type(icons)~="table" then return false,"Invalid icon pack" end
 local pack={}
 for k,v in pairs(icons) do if type(k)=="string" and iconData(v) then pack[k]=v end end
 self.iconPacks=self.iconPacks or {};self.iconPacks[string.lower(name)]=pack;self:_refreshIcons();return true
end
function NExisUI:SetIconPack(name)
 if type(name)~="string" or #name>48 or not name:match("^[%w_-]+$") then return false,"Invalid icon pack" end
 self.iconPack=string.lower(name);self:_refreshIcons();return true
end
function NExisUI:SetIconsEnabled(enabled)
 self.iconsEnabled=enabled==true;self:_refreshIcons();return self
end
function NExisUI:SetIconSize(n)
 self.iconSize=math.floor(bounded(n,16,12,24)+.5);self:_refreshIcons();return self
end
local iconChrome=NExisUI._applyChrome
function NExisUI:_applyChrome()
 iconChrome(self)
 if self.appearance and self.appearance.navigation=="Top" and self.iconsEnabled~=false then
  for _,tab in ipairs(navigationRoots(self)) do
   if tab.icon and self:ResolveIcon(tab.icon) then tab.button.Size=offset(math.clamp(#navLabel(tab)*8+44,90,208),self.appearance.tabHeight) end
  end
 end
end
function Tab:SetIcon(name)
 self.icon=name;self.ui:BindIcon(self.button,name);self.ui:_applyChrome();return self
end
function Panel:SetIcon(name)
 self.icon=name;self.ui:BindIcon(self.header,name);return self
end
local iconTab=NExisUI.Tab
function NExisUI:Tab(name,options,icon)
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
local iconLock=NExisUI.SetLocked
function NExisUI:SetLocked(value)
 iconLock(self,value)
 self:BindIcon(self.lockButton,self.locked and "lock" or "lock-open",{only=true})
 for _,tab in ipairs(self.tabs or {}) do
  for _,view in pairs(tab.views or {}) do if view.hit and view.dot then tab:_refreshSplitHandle(view) end end
 end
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
local iconNew=NExisUI.new
function NExisUI.new(options)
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
local iconCleanup=NExisUI._cleanup
function NExisUI:_cleanup()
 iconCleanup(self)
 if self.iconBindings then table.clear(self.iconBindings) end
 self.iconProvider=nil
end
-- Icon preferences travel with manual, local snapshots.
local validateIcons=NExisUI.ValidateLayout
function NExisUI.ValidateLayout(data)
 local clean,err=validateIcons(data)
 if not clean then return nil,err end
 if type(data.icons)=="table" then
  local p=data.icons.pack
  clean.icons={enabled=data.icons.enabled~=false,size=math.floor(bounded(data.icons.size,16,12,24)+.5),
   pack=type(p)=="string" and #p<=48 and p:match("^[%w_-]+$") and string.lower(p) or "lucide"}
 end
 return clean
end
local iconSnapshot=NExisUI.GetLayout
function NExisUI:GetLayout()
 local data=iconSnapshot(self)
 data.icons={enabled=self.iconsEnabled~=false,size=self.iconSize or 16,pack=self.iconPack or "lucide"}
 return data
end
local iconRestore=NExisUI.ApplyLayout
function NExisUI:ApplyLayout(data)
 local clean,err=NExisUI.ValidateLayout(data)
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
NExisUI.VERSION="1.3.0"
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
function NExisUI:_ensureExternalLayer()
 if self.externalLayer then return self.externalLayer end
 self.externalLayer=self:_frame(self.root,{Name="DetachedDocks",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
  ClipsDescendants=false,Active=false,ZIndex=20})
 self.externalPreview=self:_frame(self.root,{Name="ExternalDockPreview",Visible=false,BackgroundTransparency=.72,Active=false,ZIndex=90},"accent")
 self:_stroke(self.externalPreview,"accent")
 self.externalPreviewText=self:_text(self.externalPreview,"",{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,Active=false},"text")
 return self.externalLayer
end
function NExisUI:_externalRect(panel,state)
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
function NExisUI:_placeExternal(panel)
 if not panel.external or panel.destroyed or self.unloaded then return end
 local layer=self:_ensureExternalLayer()
 if panel.frame.Parent~=layer then panel.frame.Parent=layer end
 panel.frame.Visible=(self.visible or self.externalKeepVisible)==true
 local r=self:_externalRect(panel,panel.external)
 if not r then return end
 if panel.external.mode=="floating" then panel.external.x=r.x;panel.external.y=r.y end
 panel.frame.Position=offset(r.x,r.y);panel.frame.Size=offset(r.w,r.h)
end
function NExisUI:_layoutExternal()
 if self.unloaded then return end
 for _,tab in ipairs(self.tabs) do
  for _,p in ipairs(tab.panels) do if p.external then self:_placeExternal(p) end end
 end
end
function NExisUI:_externalHit(at)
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
  self.detachButton.Text=self.external and "Internal float" or "Detach"
  self.ui:BindIcon(self.detachButton,self.external and "panel-left" or "external-link",{only=true,size=14})
 end
end
local externalDock=Tab.Dock
function Tab:Dock(title,options)
 local p=externalDock(self,title,options)
 local ui=self.ui
 local header=p.header.Parent
 p.detachButton=ui:_button(header,"Detach",{Position=UDim2.new(1,-132,0,3),Size=offset(30,26),TextSize=12})
 p.header.Size=size(-134,HEADER)
 p.detachButton.Activated:Connect(function()
  if ui.locked or p.dockable==false then return end
  if p.external then ui:SelectTab(p.tab);p:Float() else p:Detach() end
 end)
 -- On very narrow stacks, avoid covering the title; drag-out remains available.
 local function fitHeader()
  if p._layoutUXChrome then p:_layoutUXChrome();return end
  local show=header.AbsoluteSize.X>=220 and p.dockable~=false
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
function NExisUI:_externalTarget(at,panel,x,y)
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
function NExisUI:_showExternalPreview(panel,state,internal)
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
 if ui.locked or self.destroyed or self.draggable==false then return end
 if ui.manager then ui:Focus() end
 local moved=false
 if self.fullscreenState then return end
 local linked=self.floatingGroup
 local linkedSnapshot=linked and linked:_snapshot() or nil
 local initial=self.frame.AbsolutePosition-ui.root.AbsolutePosition
 local startTree=Tree.copy(t.tree)
 local startSide,startLast,startAuto,startPeek=self.side,self.lastSide,self.autoHidden,self.peek
 local startMode,startDetails=self:GetPlacement()
 local startPlacement=startMode..":"..tostring(type(startDetails)=="table" and (startDetails.edge or "") or startDetails)
 local startExt=self.external and copyDict(self.external)
 local oldX,oldY=self.x,self.y
 local origin=initial
 local startPointer=pointer(input)-ui.root.AbsolutePosition
 local fraction=math.clamp((startPointer.X-initial.X)/math.max(1,self.frame.AbsoluteSize.X),0,1)
 local function targets(at)
  if self.dockable==false then return nil,nil end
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
  if ui._snapFloatingRect then self.external.x,self.external.y=ui:_snapFloatingRect(self,self.external.x,self.external.y) end
  ui:_placeExternal(self)
  if linked and self.floatingGroup==linked then linked:_follow(self,linkedSnapshot) end
  local tabTarget=ui.FindDockTabTarget and ui:FindDockTabTarget(at,self)
  if tabTarget then ui:_showDockTabPreview(tabTarget);return end
  local dest=ui.FindDockWindowTarget and ui:FindDockWindowTarget(at,self)
  if dest then ui:_showDockWindowPreview(dest);return end
  local ext,inside=targets(at)
  ui:_showExternalPreview(self,ext,inside)
 end,function(at,cancel)
  ui:_showExternalPreview(self,nil,nil);t:_preview(nil)
  if not moved then if self.side=="floating" then ui:_raise(self) end;return end
  if cancel then
   if linked and linkedSnapshot then linked:_restore(linkedSnapshot) end
   self.side=startSide;self.lastSide=startLast;self.autoHidden=startAuto;self.peek=startPeek
   self.external=startExt;self.x=oldX;self.y=oldY;t.tree=startTree
   self:_refresh();t:_layout();if startExt then ui:_placeExternal(self) end
   return
  end
  local tabTarget=ui.FindDockTabTarget and ui:FindDockTabTarget(at,self)
  if tabTarget then
   self:MoveToTab(tabTarget,{Side="center",Select=true});return
  end
  local dest,destTab
  if ui.FindDockWindowTarget then dest,destTab=ui:FindDockWindowTarget(at,self) end
  if dest and destTab then
   local replacement=ui.manager:TransferDock(self,dest.windowId,destTab.name)
   if replacement then replacement:Dock("center");dest:SelectTab(destTab);return end
  end
  if self.dockable~=false and ui.visible and ui.current~=t and contains(at,ui.workspace.AbsolutePosition,ui.workspace.AbsoluteSize) then
   ui:SelectTab(t)
  end
  local ext,inside=targets(at)
  local eventDepth=self.placementEventDepth or 0;self.placementEventDepth=eventDepth+1
  if ext then self:_setExternal(ext)
  elseif inside then
   if self.floatingGroup then self.floatingGroup:Remove(self) end
   self.external=nil;self.side=inside.side;self.lastSide=inside.side;self.autoHidden=false;self.peek=false
   if inside.root then t.tree=Tree.insert(t.tree,t.tree,self.id,inside.side,.3)
   elseif inside.node then t.tree=Tree.insert(t.tree,inside.node,self.id,inside.side,.3)
   else t.tree=Tree.stack(self.id) end
   self:_refresh();t:_layout()
  elseif self.dockable~=false and ui.visible and ui.current==t and contains(at,t.page.AbsolutePosition,t.page.AbsoluteSize) then
   local page=t.page.AbsolutePosition-ui.root.AbsolutePosition
   self:Float(self.external.x-page.X,self.external.y-page.Y)
  end
  self.placementEventDepth=eventDepth
  local mode,details=self:GetPlacement();local finishPlacement=mode..":"..tostring(type(details)=="table" and (details.edge or "") or details)
  if startPlacement~=finishPlacement then ui:Emit("panel.placement",self,finishPlacement,startPlacement) end
 end)
end
local externalMove=NExisUI._moveWindow
function NExisUI:_moveWindow(...)
 externalMove(self,...)
 if self.externalLayer then self:_layoutExternal() end
end
local externalVisible=NExisUI.SetVisible
function NExisUI:SetVisible(value)
 externalVisible(self,value)
 self:_layoutExternal()
end
function NExisUI:SetExternalKeepVisible(value)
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
function NExisUI:GetDetachedDocks()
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
local externalNew=NExisUI.new
function NExisUI.new(options)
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
local externalValidate=NExisUI.ValidateLayout
function NExisUI.ValidateLayout(data)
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
local externalSnapshot=NExisUI.GetLayout
function NExisUI:GetLayout()
 local data=externalSnapshot(self)
 data.externalKeepVisible=self.externalKeepVisible==true
 for _,t in ipairs(self.tabs) do
  for _,p in ipairs(t.panels) do
   if p.external then data.tabs[t.name][p.id].external=copyDict(p.external) end
  end
 end
 return data
end
local externalRestore=NExisUI.ApplyLayout
function NExisUI:ApplyLayout(data)
 local clean,err=NExisUI.ValidateLayout(data)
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
historyWrap(NExisUI,"ApplyLayout",function(ui) return ui end)
historyWrap(NExisUI,"SetExternalKeepVisible",function(ui) return ui end)
local externalInvariants=NExisUI.ValidateInvariants
function NExisUI:ValidateInvariants()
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

-- v1.4.0: custom window surfaces and native GUI mounting.
do
 NExisUI.VERSION="1.4.0"
 local function chromeOptions(options,previous)
  local out=copyDict(previous)
  for _,key in ipairs({"TitleBar","Border","Background","Draggable","Dockable","Resizable"}) do
   if options[key]~=nil then out[key]=options[key]~=false elseif out[key]==nil then out[key]=true end
  end
  return out
 end
 local function applyPanelChrome(panel)
  local c=panel.customChrome
  if not c then return end
  panel.draggable=c.Draggable;panel.dockable=c.Dockable;panel.resizable=c.Resizable
  panel.header.Parent.Visible=c.TitleBar
  panel.pinButton.Visible=c.Dockable;panel.dockButton.Visible=c.Dockable
  if panel.detachButton then panel.detachButton.Visible=c.Dockable and panel.header.Parent.AbsoluteSize.X>=220 end
  panel.grip.Visible=c.Resizable and panel.side=="floating" and not panel.collapsed
  local top=c.TitleBar and HEADER or 0
  local bottom=panel.side=="floating" and c.Resizable and 20 or 0
  if panel.nativeCanvas then
   panel.body.Visible=false
   panel.nativeCanvas.Visible=not panel.collapsed
   panel.nativeCanvas.Position=offset(0,top)
   panel.nativeCanvas.Size=UDim2.new(1,0,1,-top-bottom)
  else
   panel.body.Position=offset(0,top)
   panel.body.Size=UDim2.new(1,0,1,-top-bottom)
  end
  local entry=panel.ui.appearanceObjects and panel.ui.appearanceObjects[panel.frame]
  if entry then entry.customInvisible=not c.Background;panel.ui:_applyAppearanceObject(panel.frame,entry) end
  local stroke=panel.frame:FindFirstChildOfClass("UIStroke")
  if stroke then
   local e=panel.ui.appearanceObjects and panel.ui.appearanceObjects[stroke]
   if e then e.customInvisible=not c.Border;panel.ui:_applyAppearanceObject(stroke,e) else stroke.Enabled=c.Border end
  end
 end
 local previousStyle=NExisUI._applyAppearanceObject
 function NExisUI:_applyAppearanceObject(obj,entry)
  previousStyle(self,obj,entry)
  if obj.Parent and entry.customInvisible then
   if entry.role=="stroke" then obj.Enabled=false else obj.BackgroundTransparency=1 end
  end
 end
 local previousRefresh=Panel._refresh
 function Panel:_refresh()
  previousRefresh(self);applyPanelChrome(self)
 end
 function Panel:SetChrome(options)
  assert(type(options)=="table","Expected chrome options")
  self.customChrome=chromeOptions(options,self.customChrome)
  applyPanelChrome(self);return self
 end
 function Panel:GetChrome() return chromeOptions({},self.customChrome) end
 function Panel:GetFrame() return self.frame end
 function Panel:GetHeaderContainer() return self.header.Parent end
 function Panel:GetContentContainer() return self.nativeCanvas or self.body end
 function Panel:MountNative(properties)
  assert(not self.destroyed,"Panel unavailable")
  if not self.nativeCanvas then
   -- Existing standard widgets remain intact; raw windows use their own independent canvas.
   self.nativeCanvas=make("Frame",{Name="NativeContent",BackgroundTransparency=1,ClipsDescendants=true,Active=false},self.frame)
   self:SetChrome({})
  end
  for key,value in pairs(properties or {}) do
   if key~="Parent" and key~="Position" and key~="Size" and key~="Visible" then self.nativeCanvas[key]=value end
  end
  return self.nativeCanvas
 end
 function Panel:UseStandardContent()
  if self.nativeCanvas then
   discard(self.ui,self.nativeCanvas);self.nativeCanvas=nil
  end
  self.body.Visible=not self.collapsed;self:_refresh();return self
 end
 function Panel:SetDragHandle(handle)
  assert(not self.destroyed,"Panel unavailable")
  if self.customDragConnection then self.customDragConnection:Disconnect();self.customDragConnection=nil end
  if handle then
   assert(handle:IsA("GuiObject") and (handle==self.frame or handle:IsDescendantOf(self.frame)),"Drag handle must belong to the panel")
   handle.Active=true
   self.customDragConnection=handle.InputBegan:Connect(function(input) if starts(input) then self:_drag(input) end end)
  end
  return self
 end
 function Panel:SetWindowSize(w,h)
  self.floatW=bounded(w,self.floatW,100,10000);self.floatH=bounded(h,self.floatH,80,10000)
  if self.external then self.ui:_placeExternal(self) elseif self.side=="floating" then self.tab:_clampFloat(self) end
  self.ui:CheckpointLayout();return self
 end
 function Panel:SetWindowPosition(x,y)
  if self.external then self:Detach(x,y) elseif self.side=="floating" then self:Float(x,y) end
  return self
 end
 function Panel:GetWindowRect()
  local p=self.frame.AbsolutePosition-self.ui.root.AbsolutePosition
  local s=self.frame.AbsoluteSize
  return {x=p.X,y=p.Y,w=s.X,h=s.Y}
 end
 function NExisUI:GetRootContainer() return self.root end
 function NExisUI:GetWindowContainer() return self.main end
 function NExisUI:GetContentContainer() return self.workspace end
 function NExisUI:CreateWindow(options)
  assert(type(options)=="table","Expected window options")
  self.customWindowSerial=(self.customWindowSerial or 0)+1
  local title=options.Title or options.title or "Custom window"
  local tab=options.Tab
  if type(tab)=="string" then tab=self:Tab(tab) end
  tab=tab or self.current or self.home
  assert(tab.ui==self and not tab.destroyed,"Invalid window tab")
  local opts={id=options.Id or options.id or ("custom_window_"..self.customWindowSerial),
   side=options.Side or "floating",width=options.Width or 480,height=options.Height or 320,
   x=options.X or 48,y=options.Y or 48,icon=options.Icon}
  local panel=tab:Dock(title,opts)
  panel:SetChrome(options)
  if options.Native~=false then panel:MountNative(options.ContentProperties) end
  if options.Detached~=false then panel:Detach(opts.x,opts.y,opts.width,opts.height) end
  return panel
 end
 -- GUI constructors for advanced users; no auto-layout or hidden network dependencies.
 function NExisUI:CreateNative(class,parent,properties,styleRole)
  assert(type(class)=="string" and parent~=nil,"Expected native class and parent")
  assert(parent==self.root or parent:IsDescendantOf(self.root),"Native parent must belong to this NExisUI")
  local props=copyDict(properties);props.Parent=nil
  local obj=make(class,props,parent)
  if styleRole then self:StyleObject(obj,styleRole) end
  return obj
 end
 local previousDestroy=Panel.Destroy
 function Panel:Destroy()
  if self.customDragConnection then self.customDragConnection:Disconnect();self.customDragConnection=nil end
  return previousDestroy(self)
 end
 -- Persist declarative chrome only; native instances and callbacks are never serialized.
 local previousValidate=NExisUI.ValidateLayout
 function NExisUI.ValidateLayout(data)
  local clean,err=previousValidate(data)
  if not clean then return nil,err end
  for name,records in pairs(clean.tabs) do
   for id,record in pairs(records) do
    if id~="_dockTree" and type(data.tabs[name][id].chrome)=="table" then
     record.chrome=chromeOptions(data.tabs[name][id].chrome)
    end
   end
  end
  return clean
 end
 local previousSnapshot=NExisUI.GetLayout
 function NExisUI:GetLayout()
  local data=previousSnapshot(self)
  for _,t in ipairs(self.tabs) do for _,p in ipairs(t.panels) do
   if p.customChrome then data.tabs[t.name][p.id].chrome=p:GetChrome() end
  end end
  return data
 end
 local previousRestore=NExisUI.ApplyLayout
 function NExisUI:ApplyLayout(data)
  local clean,err=NExisUI.ValidateLayout(data)
  if not clean then return false,err end
  local ok,why=previousRestore(self,clean)
  if not ok then return false,why end
  for _,t in ipairs(self.tabs) do
   for _,p in ipairs(t.panels) do
    local r=clean.tabs[t.name] and clean.tabs[t.name][p.id]
    if r and r.chrome then p:SetChrome(r.chrome) end
   end
  end
  return true
 end
 historyWrap(Panel,"SetChrome",function(p) return p.ui end)
 historyWrap(NExisUI,"ApplyLayout",function(ui) return ui end)
end

-- v1.5.0: component SDK with scoped state and lifetime.
do
 NExisUI.VERSION="1.5.0"
 local registry={}
 local Context,Component={},{}
 Context.__index=Context;Component.__index=Component
 NExisUI.ComponentContext=Context
 local function validComponentName(name)
  return type(name)=="string" and #name>0 and #name<=80 and name:match("^[%w_./%-]+$")~=nil
 end
 function NExisUI:RegisterComponent(name,builder)
  if not validComponentName(name) or type(builder)~="function" then return false,"Invalid component name or builder" end
  local target
  if self==NExisUI then target=registry else self.componentRegistry=self.componentRegistry or {};target=self.componentRegistry end
  target[name]=builder;return true
 end
 function NExisUI:UnregisterComponent(name)
  local target=self==NExisUI and registry or self.componentRegistry
  if not target or not target[name] then return false end
  target[name]=nil;return true
 end
 function NExisUI:GetComponents()
  local names={};for k in pairs(registry) do names[k]=true end
  for k in pairs(self.componentRegistry or {}) do names[k]=true end
  local out={};for k in pairs(names) do table.insert(out,k) end;table.sort(out);return out
 end
 function Context:GetRoot() return self.root end
 function Context:GetUI() return self.ui end
 function Context:Token(name) return self.ui.palette[name] end
 function Context:Style(obj,role) return self.ui:StyleObject(obj,role) end
 function Context:Paint(obj,property,token)
  assert(self.ui.palette[token],"Unknown theme token")
  self.ui:_paint(obj,property,token);return obj
 end
 function Context:OnCleanup(callback)
  assert(type(callback)=="function","Expected cleanup callback")
  if self.closed then call(callback) else table.insert(self.cleanups,callback) end
  return callback
 end
 function Context:Connect(signal,callback)
  assert(not self.closed and type(callback)=="function","Component unavailable")
  local connection=signal:Connect(callback)
  self:OnCleanup(function() connection:Disconnect() end)
  return connection
 end
 function Context:Create(class,properties,parent,role)
  parent=parent or self.root
  assert(not self.closed and (parent==self.root or parent:IsDescendantOf(self.root)),"Component parent outside scope")
  return self.ui:CreateNative(class,parent,properties,role)
 end
 function Context:Frame(properties,parent,role)
  return self:Create("Frame",properties,parent,role)
 end
 function Context:Text(text,properties,parent)
  local p=copyDict(properties);p.Text=tostring(text or p.Text or "");p.BackgroundTransparency=p.BackgroundTransparency or 1
  p.Font=p.Font or Enum.Font.BuilderSans;p.TextSize=p.TextSize or 14
  local obj=self:Create("TextLabel",p,parent)
  if not p.TextColor3 then self:Paint(obj,"TextColor3","text") end
  return obj
 end
 function Context:Button(text,callback,properties,parent)
  local p=copyDict(properties);p.Text=tostring(text or "");p.Font=p.Font or Enum.Font.BuilderSansMedium
  p.TextSize=p.TextSize or 14
  local obj=self:Create("TextButton",p,parent,"control")
  if not p.BackgroundColor3 then self:Paint(obj,"BackgroundColor3","field") end
  if not p.TextColor3 then self:Paint(obj,"TextColor3","text") end
  if callback then self:Connect(obj.Activated,callback) end
  return obj
 end
 function Context:Image(asset,properties,parent)
  local p=copyDict(properties);p.Image=type(asset)=="number" and ("rbxassetid://"..tostring(asset)) or tostring(asset or "")
  p.BackgroundTransparency=p.BackgroundTransparency or 1
  return self:Create("ImageLabel",p,parent,"image")
 end
 function Context:Icon(name,properties,parent)
  local p=copyDict(properties);local data=self.ui:ResolveIcon(name)
  p.Image=data and data.Image or "";p.ImageRectSize=data and data.ImageRectSize or Vector2.new(0,0)
  p.ImageRectOffset=data and data.ImageRectOffset or Vector2.new(0,0)
  p.BackgroundTransparency=1;p.ScaleType=Enum.ScaleType.Fit
  local obj=self:Create("ImageLabel",p,parent)
  if not p.ImageColor3 then self:Paint(obj,"ImageColor3","text") end
  return obj
 end
 function Context:State(initial)
  local value=initial;local listeners={}
  local cell={}
  function cell:Get() return value end
  function cell:Set(nextValue)
   if value==nextValue then return end
   value=nextValue
   local snapshot={};for i,fn in ipairs(listeners) do snapshot[i]=fn end
   for _,fn in ipairs(snapshot) do if table.find(listeners,fn) then call(fn,value) end end
  end
  function cell:Subscribe(fn)
   assert(type(fn)=="function","Expected state listener")
   table.insert(listeners,fn)
   return function() local i=table.find(listeners,fn);if i then table.remove(listeners,i) end end
  end
  self:OnCleanup(function() table.clear(listeners) end)
  return cell
 end
 local function closeContext(ctx)
  if not ctx or ctx.closed then return end
  ctx.closed=true
  for i=#ctx.cleanups,1,-1 do call(ctx.cleanups[i]) end
  table.clear(ctx.cleanups)
  if ctx.root.Parent then discard(ctx.ui,ctx.root) end
 end
 local function buildComponent(handle,props)
  local root=make("Frame",{Name="ComponentContent",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false},handle.host)
  local ctx=setmetatable({ui=handle.ui,root=root,cleanups={},closed=false},Context)
  local ok,value=pcall(handle.builder,ctx,props)
  if handle.destroyed or handle.ui.unloaded or handle.ui.frameworkClosing then closeContext(ctx);return nil,"Component destroyed during build" end
  if not ok then closeContext(ctx);return nil,tostring(value) end
  if type(value)=="table" and value.Destroy and type(value.Destroy)=="function" then
   -- Descriptors are optional. Native instances are owned by the context tree.
   if type(value.Update)=="function" or value.ComponentDescriptor==true then ctx:OnCleanup(function() value:Destroy() end) end
  end
  return {ctx=ctx,value=value}
 end
 function Component:GetRoot() return self.host end
 function Component:GetProps() return copyDict(self.props) end
 function Component:GetValue() return self.current and self.current.value end
 function Component:Update(values)
  if self.destroyed or self.updating then return false,"Component destroyed or updating" end
  if values~=nil and type(values)~="table" then return false,"Expected props table" end
  self.updating=true
  local new=copyDict(self.props)
  for k,v in pairs(values or {}) do new[k]=v end
  local value=self.current and self.current.value
  if type(value)=="table" and type(value.Update)=="function" then
   local ok,err=pcall(value.Update,value,new)
   self.updating=false
   if not ok or self.destroyed then return false,tostring(err or "Component destroyed") end
   self.props=new;return true
  end
  local built,err=buildComponent(self,new)
  self.updating=false
  if not built then return false,err end
  if self.current then closeContext(self.current.ctx) end
  if self.destroyed then closeContext(built.ctx);return false,"Component destroyed during cleanup" end
  self.current=built;self.props=new;built.ctx.root.Visible=true
  return true
 end
 function Component:SetProps(values) return self:Update(values) end
 function Component:_dispose(fromHost)
  if self.destroyed then return end
  self.destroyed=true
  if self.ui.componentHandles then self.ui.componentHandles[self]=nil end
  if self.current then closeContext(self.current.ctx);self.current=nil end
  if not fromHost and self.host.Parent then discard(self.ui,self.host) end
  if not fromHost and self.row and self.row.Parent then discard(self.ui,self.row) end
 end
 function Component:Destroy() self:_dispose(false) end
 function NExisUI:MountComponent(name,parent,props,options)
  local builder=(self.componentRegistry and self.componentRegistry[name]) or registry[name]
  if not builder then return nil,"Unknown component: "..tostring(name) end
  if self.unloaded or self.frameworkClosing or self.releaseClosing or not parent or not (parent==self.root or parent:IsDescendantOf(self.root)) then return nil,"Invalid component parent" end
  options=options or {}
  local host=make("Frame",{Name="Component_"..name,Size=options.Size or UDim2.fromScale(1,1),
   Position=options.Position or offset(0,0),BackgroundTransparency=1,ClipsDescendants=options.Clip~=false},parent)
  local handle=setmetatable({ui=self,host=host,builder=builder,props=copyDict(props),destroyed=false},Component)
  self.componentHandles=self.componentHandles or {};self.componentHandles[handle]=handle
  host.Destroying:Connect(function() handle:_dispose(true) end)
  local built,err=buildComponent(handle,handle.props)
  if not built then handle:Destroy();return nil,err end
  handle.current=built;built.ctx.root.Visible=true
  return handle
 end
 function Panel:Component(name,props,options)
  options=options or {}
  if self.nativeCanvas then return self.ui:MountComponent(name,self.nativeCanvas,props,options) end
  local row=self:_row(bounded(options.Height,44,1,2000))
  local handle,err=self.ui:MountComponent(name,row,props,options)
  if not handle then discard(self.ui,row);return nil,err end
  handle.row=row
  return handle
 end
 function Context:Component(name,props,options,parent)
  parent=parent or self.root
  assert(parent==self.root or parent:IsDescendantOf(self.root),"Component parent outside scope")
  local handle,err=self.ui:MountComponent(name,parent,props,options)
  if handle then self:OnCleanup(function() handle:Destroy() end) end
  return handle,err
 end
end

-- v1.6.0: retained layout engine for native surfaces and components.
do
 NExisUI.VERSION="1.6.0"
 local Layout={};Layout.__index=Layout
 local MODES={Horizontal=true,Vertical=true,Grid=true,Absolute=true,Overlay=true,Flex=true}
 local function number(v,default,min,max) return bounded(v,default,min or 0,max or 10000) end
 local function padding(value)
  if type(value)=="number" then local v=number(value,0);return v,v,v,v end
  value=type(value)=="table" and value or {}
  return number(value.left,0),number(value.top,0),number(value.right,0),number(value.bottom,0)
 end
 local function normalizeLayout(opts)
  local o=copyDict(opts)
  o.Mode=MODES[o.Mode] and o.Mode or "Vertical"
  o.Gap=number(o.Gap,6,0,1000)
  o.Direction=o.Direction=="Vertical" and "Vertical" or "Horizontal"
  o.Align=o.Align or "Stretch";o.Justify=o.Justify or "Start"
  o.Columns=math.floor(number(o.Columns,0,0,64))
  o.MinCellWidth=number(o.MinCellWidth,120,1,10000);o.RowHeight=number(o.RowHeight,40,1,10000)
  return o
 end
 local function place(item,x,y,w,h)
  if not item.object.Parent then return end
  item.object.Position=offset(math.floor(x+.5),math.floor(y+.5))
  item.object.Size=offset(math.max(0,math.floor(w+.5)),math.max(0,math.floor(h+.5)))
 end
 local function dimension(spec,key,default,max)
  return number(spec[key],default,0,max or 10000)
 end
 local function alignPos(align,available,amount)
  if align=="Center" then return (available-amount)/2 elseif align=="End" then return available-amount end
  return 0
 end
 local function mainSize(item,horizontal)
  local v=item.options
  return dimension(v,"Basis",dimension(v,horizontal and "Width" or "Height",horizontal and 100 or 32))
 end
 local function crossSize(item,horizontal,available,align)
  if align=="Stretch" then return available end
  return math.min(available,dimension(item.options,horizontal and "Height" or "Width",horizontal and 32 or 100))
 end
 function Layout:Update()
  if self.destroyed or not self.parent.Parent or self.updating then return self end
  self.updating=true
  local o=self.options;local a=self.parent.AbsoluteSize
  local l,t,r,b=padding(o.Padding)
  local w,h=math.max(0,a.X-l-r),math.max(0,a.Y-t-b)
  local gap=o.Gap
  local items={}
  for _,item in ipairs(self.items) do
   if item.object.Parent==self.parent and item.object.Visible~=false then table.insert(items,item) end
  end
  table.sort(items,function(a1,b1) local oa,ob=finite(a1.options.Order,a1.serial),finite(b1.options.Order,b1.serial);if oa==ob then return a1.serial<b1.serial end;return oa<ob end)
  local contentW,contentH=0,0
  if o.Mode=="Absolute" or o.Mode=="Overlay" then
   for _,item in ipairs(items) do
    local v=item.options;local iw=dimension(v,"Width",w);local ih=dimension(v,"Height",h)
    local x=o.Mode=="Overlay" and alignPos(v.AlignX or "Start",w,iw) or number(v.X,0,-10000,10000)
    local y=o.Mode=="Overlay" and alignPos(v.AlignY or "Start",h,ih) or number(v.Y,0,-10000,10000)
    place(item,l+x,t+y,iw,ih);contentW=math.max(contentW,x+iw);contentH=math.max(contentH,y+ih)
   end
  elseif o.Mode=="Grid" then
   local cols=o.Columns>0 and o.Columns or math.max(1,math.floor((w+gap)/(o.MinCellWidth+gap)))
   cols=math.max(1,math.min(64,cols))
   local cw=math.max(0,(w-gap*(cols-1))/cols)
   local y=0;local index=1
   while index<=#items do
    local rowH=o.RowHeight
    for j=index,math.min(#items,index+cols-1) do rowH=math.max(rowH,dimension(items[j].options,"Height",o.RowHeight)) end
    for j=index,math.min(#items,index+cols-1) do
     local item=items[j];local col=j-index
     place(item,l+col*(cw+gap),t+y,cw,rowH)
    end
    y=y+rowH+gap;index=index+cols
   end
   contentW=#items>0 and w or 0;contentH=math.max(0,y-gap)
  else
   local horizontal=o.Mode=="Horizontal" or (o.Mode=="Flex" and o.Direction=="Horizontal")
   local main=horizontal and w or h;local cross=horizontal and h or w
   local rows={};local current={items={},used=0}
   local function flush() if #current.items>0 then table.insert(rows,current);current={items={},used=0} end end
   for _,item in ipairs(items) do
    local basis=mainSize(item,horizontal)
    local min=dimension(item.options,"Min",0);local max=math.max(min,dimension(item.options,"Max",10000))
    basis=math.clamp(basis,min,max)
    local needed=basis+(#current.items>0 and gap or 0)
    if o.Wrap==true and #current.items>0 and current.used+needed>main then flush();needed=basis end
    table.insert(current.items,{item=item,basis=basis,min=min,max=max,grow=dimension(item.options,"Grow",0,1000),shrink=dimension(item.options,"Shrink",1,1000)})
    current.used=current.used+needed
   end
   flush()
   local crossCursor=0
   for _,row in ipairs(rows) do
    local rowCross=(o.Wrap==true) and 0 or cross
    if o.Wrap==true then
     for _,v in ipairs(row.items) do rowCross=math.max(rowCross,dimension(v.item.options,horizontal and "Height" or "Width",horizontal and 32 or 100)) end
    end
    local remaining=main-row.used
    -- Distribute space in bounded passes so min/max constraints are respected.
    for _=1,#row.items+1 do
     if math.abs(remaining)<.01 then break end
     local total=0
     for _,v in ipairs(row.items) do
      if remaining>0 and v.basis<v.max then total=total+v.grow
      elseif remaining<0 and v.basis>v.min then total=total+v.shrink end
     end
     if total<=0 then break end
     local changed=0
     for _,v in ipairs(row.items) do
      local weight=remaining>0 and (v.basis<v.max and v.grow or 0) or (v.basis>v.min and v.shrink or 0)
      local before=v.basis
      v.basis=math.clamp(before+remaining*weight/total,v.min,v.max)
      changed=changed+v.basis-before
     end
     if math.abs(changed)<.01 then break end
     remaining=remaining-changed
    end
    local spacing=gap;local cursor=alignPos(o.Justify,math.max(0,remaining),0)
    if o.Justify=="SpaceBetween" and #row.items>1 then spacing=gap+math.max(0,remaining)/(#row.items-1);cursor=0 end
    for _,v in ipairs(row.items) do
     local align=v.item.options.Align or o.Align
     local cs=crossSize(v.item,horizontal,rowCross,align)
     local co=crossCursor+alignPos(align,rowCross,cs)
     if horizontal then place(v.item,l+cursor,t+co,v.basis,cs) else place(v.item,l+co,t+cursor,cs,v.basis) end
     cursor=cursor+v.basis+spacing
    end
    local used=math.max(0,cursor-spacing)
    if horizontal then contentW=math.max(contentW,used);contentH=crossCursor+rowCross
    else contentH=math.max(contentH,used);contentW=crossCursor+rowCross end
    crossCursor=crossCursor+rowCross+gap
   end
  end
  self.contentSize=Vector2.new(contentW+l+r,contentH+t+b)
  if o.AutoCanvas and self.parent:IsA("ScrollingFrame") then self.parent.CanvasSize=offset(self.contentSize.X,self.contentSize.Y) end
  self.updating=false
  return self
 end
 function Layout:Add(object,opts)
  assert(not self.destroyed and object:IsA("GuiObject") and object~=self.parent and not self.parent:IsDescendantOf(object),"Invalid layout item")
  assert(not self.byObject[object],"Object already in layout")
  self.ui.layoutItems=self.ui.layoutItems or {}
  assert(not self.ui.layoutItems[object],"Remove object from its previous layout first")
  self.serial=self.serial+1
  local item={object=object,options=copyDict(opts),serial=self.serial}
  self.byObject[object]=item;self.ui.layoutItems[object]=self;table.insert(self.items,item)
  object.AnchorPoint=Vector2.new(0,0);object.Parent=self.parent
  item.destroy=object.Destroying:Connect(function() self:Remove(object) end)
  item.visible=object:GetPropertyChangedSignal("Visible"):Connect(function() self:Update() end)
  item.parentChanged=object:GetPropertyChangedSignal("Parent"):Connect(function() if object.Parent~=self.parent then self:Remove(object) end end)
  self:Update();return object
 end
 function Layout:Remove(object)
  local item=self.byObject[object]
  if not item then return false end
  self.byObject[object]=nil
  if self.ui.layoutItems and self.ui.layoutItems[object]==self then self.ui.layoutItems[object]=nil end
  local i=table.find(self.items,item);if i then table.remove(self.items,i) end
  item.destroy:Disconnect();item.visible:Disconnect();item.parentChanged:Disconnect()
  self:Update();return true
 end
 function Layout:ConfigureItem(object,opts)
  local item=self.byObject[object]
  if not item then return false end
  for k,v in pairs(opts or {}) do item.options[k]=v end
  self:Update();return true
 end
 function Layout:SetOptions(opts)
  local options=copyDict(self.options)
  for k,v in pairs(opts or {}) do options[k]=v end
  self.options=normalizeLayout(options);self:Update();return self
 end
 function Layout:GetContentSize() return self.contentSize or Vector2.new(0,0) end
 function Layout:Destroy()
  if self.destroyed then return end
  self.destroyed=true
  self.resize:Disconnect();self.parentDestroyed:Disconnect()
  for _,item in ipairs(self.items) do
   item.destroy:Disconnect();item.visible:Disconnect();item.parentChanged:Disconnect()
   if self.ui.layoutItems and self.ui.layoutItems[item.object]==self then self.ui.layoutItems[item.object]=nil end
  end
  table.clear(self.items);table.clear(self.byObject)
  if self.ui.layouts and self.ui.layouts[self.parent]==self then self.ui.layouts[self.parent]=nil end
 end
 function NExisUI:CreateLayout(parent,opts)
  assert(not self.unloaded and parent and parent:IsA("GuiObject") and (parent==self.root or parent:IsDescendantOf(self.root)),"Invalid layout parent")
  assert(not parent:FindFirstChildOfClass("UIListLayout") and not parent:FindFirstChildOfClass("UIGridLayout"),"Use an unmanaged native container")
  self.layouts=self.layouts or {}
  assert(not self.layouts[parent],"Container already has a NExisUI layout")
  local layout=setmetatable({ui=self,parent=parent,options=normalizeLayout(opts),items={},byObject={},serial=0},Layout)
  self.layouts[parent]=layout
  layout.resize=parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() layout:Update() end)
  layout.parentDestroyed=parent.Destroying:Connect(function() layout:Destroy() end)
  layout:Update();return layout
 end
 function Panel:CreateLayout(options)
  options=options or {}
  local parent=self.nativeCanvas or self:_row(number(options.Height,160,1,2000))
  return self.ui:CreateLayout(parent,options)
 end
 function NExisUI.ComponentContext:Layout(options,parent)
  parent=parent or self.root
  assert(parent==self.root or parent:IsDescendantOf(self.root),"Layout parent outside component")
  local layout=self.ui:CreateLayout(parent,options)
  self:OnCleanup(function() layout:Destroy() end);return layout
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.layouts then
   local all={};for _,v in pairs(self.layouts) do table.insert(all,v) end
   for _,v in ipairs(all) do v:Destroy() end
  end
  return cleanup(self)
 end
end

-- v1.7.0: native retained DrawList. No executor Drawing API or network access.
do
 NExisUI.VERSION="1.7.0"
 local Draw,Shape={},{}
 Draw.__index=Draw;Shape.__index=Shape
 NExisUI.DrawList=Draw;NExisUI.DrawShape=Shape
 local WHITE=Color3.fromRGB(255,255,255)
 local function n(v,default,min,max) return bounded(v,default,min or -10000,max or 10000) end
 local function opacity(s) return 1-n(s.Opacity,1,0,1) end
 local function style(s) return type(s)=="table" and s or {} end
 local function color(ui,obj,key,value,default)
  if type(value)=="string" and ui.palette[value] then ui:_paint(obj,key,value)
  else
   if ui.colors[obj] then ui.colors[obj][key]=nil end
   obj[key]=typeof(value)=="Color3" and value or default
  end
 end
 local function part(shape,index,class)
  local obj=shape.parts[index]
  if obj and not obj:IsA(class) then discard(shape.draw.ui,obj);obj=nil end
  if not obj then obj=make(class,{Name="Primitive_"..index,Active=false,BackgroundTransparency=1},shape.root);shape.parts[index]=obj end
  obj.Visible=true;obj.ZIndex=shape.root.ZIndex
  shape.used=math.max(shape.used,index)
  return obj
 end
 local function decoration(shape,parent,class,name)
  local obj=parent:FindFirstChild(name)
  if not obj then obj=make(class,{Name=name},parent) end
  return obj
 end
 local function box(obj,x,y,w,h)
  obj.AnchorPoint=Vector2.new(0,0);obj.Position=offset(x,y);obj.Size=offset(math.max(0,w),math.max(0,h));obj.Rotation=0
 end
 local function fill(shape,obj,s)
  obj.BackgroundTransparency=opacity(s)
  color(shape.draw.ui,obj,"BackgroundColor3",s.Color or "text",shape.draw.ui.palette.text)
 end
 local function line(shape,index,x1,y1,x2,y2,s)
  local obj=part(shape,index,"Frame")
  local dx,dy=x2-x1,y2-y1
  local len=math.sqrt(dx*dx+dy*dy)
  obj.AnchorPoint=Vector2.new(.5,.5);obj.Position=offset((x1+x2)/2,(y1+y2)/2)
  obj.Size=offset(math.max(1,len),n(s.Thickness,1,.5,100))
  obj.Rotation=math.deg((math.atan2 or math.atan)(dy,dx));fill(shape,obj,s)
 end
 local function point(p)
  local ok,x,y=pcall(function() return p.X or p.x or p[1],p.Y or p.y or p[2] end)
  if not ok then return 0,0 end
  return n(x,0),n(y,0)
 end
 local function rect(shape,x,y,w,h,s,filled,circle)
  local obj=part(shape,1,"Frame");box(obj,x,y,w,h)
  -- Explicit custom graphics keep their requested shapes; ordinary rectangles do not allocate corners.
  local radius=n(s.Radius,0,0,1000)
  if circle or radius>0 then
   local corner=decoration(shape,obj,"UICorner","DrawCorner")
   corner.CornerRadius=circle and UDim.new(.5,0) or UDim.new(0,radius)
  else
   local corner=obj:FindFirstChild("DrawCorner");if corner then corner:Destroy() end
  end
  if filled then fill(shape,obj,s)
  else
   obj.BackgroundTransparency=1
   local stroke=decoration(shape,obj,"UIStroke","DrawStroke")
   stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Thickness=n(s.Thickness,1,.5,100)
   stroke.Transparency=opacity(s);color(shape.draw.ui,stroke,"Color",s.Color or "text",shape.draw.ui.palette.text)
  end
 end
 local function triangleFill(shape,pts,s)
  local lo=math.min(pts[1][2],pts[2][2],pts[3][2]);local hi=math.max(pts[1][2],pts[2][2],pts[3][2])
  local span=hi-lo
  if span<=.001 then return end
  local rows=math.max(1,math.min(128,math.ceil(span)))
  local step=span/rows
  for i=1,rows do
   local y=lo+(i-.5)*step;local hits={}
   for edge=1,3 do
    local a,b=pts[edge],pts[edge%3+1]
    if (a[2]<=y and y<b[2]) or (b[2]<=y and y<a[2]) then table.insert(hits,a[1]+(b[1]-a[1])*(y-a[2])/(b[2]-a[2])) end
   end
   if #hits>=2 then
    local obj=part(shape,shape.used+1,"Frame")
    box(obj,math.min(hits[1],hits[2]),lo+(i-1)*step,math.abs(hits[1]-hits[2]),step+.1);fill(shape,obj,s)
   end
  end
 end
 function Shape:_render()
  if self.destroyed then return end
  local p=self.props;local s=style(p.style);local k=self.kind
  self.root.ZIndex=math.floor(n(s.ZIndex,self.order,1,10000));self.root.Visible=s.Visible~=false
  self.used=0
  if k=="line" then line(self,1,n(p.x1,0),n(p.y1,0),n(p.x2,0),n(p.y2,0),s)
  elseif k=="rect" or k=="rectFilled" then rect(self,n(p.x,0),n(p.y,0),n(p.w,0,0),n(p.h,0,0),s,k=="rectFilled",false)
  elseif k=="circle" or k=="circleFilled" then
   local r=n(p.r,0,0,5000);rect(self,n(p.x,0)-r,n(p.y,0)-r,r*2,r*2,s,k=="circleFilled",true)
  elseif k=="polyline" or k=="triangle" or k=="triangleFilled" then
   local points=type(p.points)=="table" and p.points or {}
   local count=math.min(#points,256)
   if k=="triangleFilled" and count>=3 then
    local a,b=point(points[1]);local c,d=point(points[2]);local e,f=point(points[3]);triangleFill(self,{{a,b},{c,d},{e,f}},s)
   else
    for i=1,count-1 do local x1,y1=point(points[i]);local x2,y2=point(points[i+1]);line(self,i,x1,y1,x2,y2,s) end
    if count>2 and (k=="triangle" or p.closed==true) then
     local x1,y1=point(points[count]);local x2,y2=point(points[1]);line(self,count,x1,y1,x2,y2,s)
    end
   end
  elseif k=="text" then
   local obj=part(self,1,"TextLabel")
   box(obj,n(p.x,0),n(p.y,0),n(s.Width,200,0),n(s.Height,24,0))
   obj.BackgroundTransparency=1;obj.Text=tostring(p.text or "");obj.Font=s.Font or Enum.Font.BuilderSans
   obj.TextSize=n(s.TextSize,14,1,100);obj.TextTransparency=opacity(s);obj.TextWrapped=s.Wrap==true
   obj.TextXAlignment=s.Align or Enum.TextXAlignment.Left;obj.TextYAlignment=Enum.TextYAlignment.Center
   color(self.draw.ui,obj,"TextColor3",s.Color or "text",self.draw.ui.palette.text)
  elseif k=="image" or k=="icon" then
   local obj=part(self,1,"ImageLabel")
   box(obj,n(p.x,0),n(p.y,0),n(p.w,0,0),n(p.h,0,0))
   local data=k=="icon" and self.draw.ui:ResolveIcon(p.name,p.pack) or nil
   local asset=data and data.Image or p.asset
   if type(asset)=="number" then asset="rbxassetid://"..string.format("%.0f",asset) end
   obj.BackgroundTransparency=1;obj.Image=type(asset)=="string" and asset:match("^rbxassetid://%d+$") and asset or ""
   obj.ImageRectSize=data and data.ImageRectSize or s.ImageRectSize or Vector2.new(0,0)
   obj.ImageRectOffset=data and data.ImageRectOffset or s.ImageRectOffset or Vector2.new(0,0)
   obj.ImageTransparency=opacity(s);obj.ScaleType=s.ScaleType or Enum.ScaleType.Fit
   color(self.draw.ui,obj,"ImageColor3",s.Color,WHITE)
  end
  for i=self.used+1,#self.parts do if self.parts[i] then self.parts[i].Visible=false end end
 end
 function Shape:Set(values)
  if self.destroyed then return false end
  for k,v in pairs(values or {}) do
   if k=="style" then local merged=copyDict(self.props.style);for sk,sv in pairs(v or {}) do merged[sk]=sv end;self.props.style=merged
   else self.props[k]=v end
  end
  self:_render();return self
 end
 function Shape:SetVisible(value) return self:Set({style={Visible=value==true}}) end
 function Shape:GetRoot() return self.root end
 function Shape:_dispose()
  if self.destroyed then return end
  self.destroyed=true
  if self.root.Parent then discard(self.draw.ui,self.root) end
 end
 function Shape:Destroy()
  if self.destroyed then return end
  assert(not self.draw.recording,"Remove shapes outside Begin/End")
  self:_dispose()
  local i=table.find(self.draw.shapes,self);if i then
   table.remove(self.draw.shapes,i)
   for j=i,#self.draw.shapes do local shape=self.draw.shapes[j];shape.order=j;if not shape.props.style.ZIndex then shape.root.ZIndex=j;for _,obj in ipairs(shape.parts) do obj.ZIndex=j end end end
  end
 end
 function Draw:_emit(kind,props)
  assert(not self.destroyed,"DrawList destroyed")
  local i
  if self.recording then self.cursor=self.cursor+1;i=self.cursor else i=#self.shapes+1 end
  assert(i<=self.limit,"DrawList command limit")
  local shape=self.shapes[i]
  if shape and shape.kind~=kind then shape:_dispose();shape=nil end
  if not shape then
   local root=make("Frame",{Name="Draw_"..kind,Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false},self.canvas)
   shape=setmetatable({draw=self,kind=kind,root=root,parts={},order=i},Shape)
   self.shapes[i]=shape
  end
  shape.order=i;shape.props=props;shape.props.style=copyDict(style(props.style));shape:_render();return shape
 end
 function Draw:Begin()
  assert(not self.destroyed and not self.recording,"DrawList already recording or destroyed")
  self.recording=true;self.cursor=0;return self
 end
 function Draw:End()
  assert(self.recording,"Begin must be called first")
  for i=#self.shapes,self.cursor+1,-1 do self.shapes[i]:_dispose();self.shapes[i]=nil end
  self.recording=false;return self
 end
 function Draw:Clear()
  for _,shape in ipairs(self.shapes) do shape:_dispose() end
  table.clear(self.shapes);self.recording=false;self.cursor=0;return self
 end
 function Draw:GetCount() return #self.shapes end
 function Draw:SetVisible(value) self.canvas.Visible=value==true;return self end
 function Draw:SetClip(value) self.canvas.ClipsDescendants=value~=false;return self end
 function Draw:GetCanvas() return self.canvas end
 function Draw:Line(x1,y1,x2,y2,s) return self:_emit("line",{x1=x1,y1=y1,x2=x2,y2=y2,style=s}) end
 function Draw:Rect(x,y,w,h,s) return self:_emit("rect",{x=x,y=y,w=w,h=h,style=s}) end
 function Draw:RectFilled(x,y,w,h,s) return self:_emit("rectFilled",{x=x,y=y,w=w,h=h,style=s}) end
 function Draw:Circle(x,y,r,s) return self:_emit("circle",{x=x,y=y,r=r,style=s}) end
 function Draw:CircleFilled(x,y,r,s) return self:_emit("circleFilled",{x=x,y=y,r=r,style=s}) end
 function Draw:Triangle(a,b,c,s) return self:_emit("triangle",{points={a,b,c},style=s}) end
 function Draw:TriangleFilled(a,b,c,s) return self:_emit("triangleFilled",{points={a,b,c},style=s}) end
 function Draw:Polyline(points,s,closed) return self:_emit("polyline",{points=points,style=s,closed=closed}) end
 function Draw:Text(x,y,text,s) return self:_emit("text",{x=x,y=y,text=text,style=s}) end
 function Draw:Image(x,y,w,h,asset,s) return self:_emit("image",{x=x,y=y,w=w,h=h,asset=asset,style=s}) end
 function Draw:Icon(x,y,w,h,name,s,pack) return self:_emit("icon",{x=x,y=y,w=w,h=h,name=name,style=s,pack=pack}) end
 function Draw:_dispose(fromCanvas)
  if self.destroyed then return end
  self.destroyed=true;self:Clear()
  if self.ui.drawLists then self.ui.drawLists[self]=nil end
  if not fromCanvas and self.canvas.Parent then discard(self.ui,self.canvas) end
  if not fromCanvas and self.row and self.row.Parent then discard(self.ui,self.row) end
 end
 function Draw:Destroy() self:_dispose(false) end
 function NExisUI:CreateDrawList(parent,options)
  assert(not self.unloaded and parent and parent:IsA("GuiObject") and (parent==self.root or parent:IsDescendantOf(self.root)),"Invalid DrawList parent")
  options=options or {}
  local canvas=make("Frame",{Name="DrawList",Position=options.Position or offset(0,0),Size=options.Size or UDim2.fromScale(1,1),
   BackgroundTransparency=1,ClipsDescendants=options.Clip~=false,Active=false,ZIndex=options.ZIndex or 4},parent)
  local draw=setmetatable({ui=self,canvas=canvas,shapes={},limit=math.floor(n(options.Limit,512,1,2048)),cursor=0},Draw)
  self.drawLists=self.drawLists or {};self.drawLists[draw]=true
  canvas.Destroying:Connect(function() draw:_dispose(true) end)
  return draw
 end
 function Panel:GetDrawList(options)
  if self.defaultDraw and not self.defaultDraw.destroyed then return self.defaultDraw end
  options=options or {}
  local parent=self.nativeCanvas or self:_row(n(options.Height,200,1,2000))
  self.defaultDraw=self.ui:CreateDrawList(parent,options)
  if not self.nativeCanvas then self.defaultDraw.row=parent end
  return self.defaultDraw
 end
 function NExisUI.ComponentContext:DrawList(options,parent)
  parent=parent or self.root
  assert(parent==self.root or parent:IsDescendantOf(self.root),"DrawList parent outside component")
  local d=self.ui:CreateDrawList(parent,options)
  self:OnCleanup(function() d:Destroy() end);return d
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.drawLists then
   local all={};for d in pairs(self.drawLists) do table.insert(all,d) end
   for _,d in ipairs(all) do d:Destroy() end
  end
  return cleanup(self)
 end
end

-- v1.8.0: local events, scoped resources, animation and pointer interactions.
do
 NExisUI.VERSION="1.8.0"
 local Signal,Scope,Animation,Interaction={},{},{},{}
 Signal.__index=Signal;Scope.__index=Scope;Animation.__index=Animation;Interaction.__index=Interaction
 local function stableValues(map)
  local out={};for _,v in pairs(map or {}) do table.insert(out,v) end;return out
 end
 function NExisUI.CreateSignal()
  return setmetatable({listeners={},Destroyed=false},Signal)
 end
 function Signal:Connect(callback)
  assert(not self.Destroyed and type(callback)=="function","Invalid signal subscription")
  local owner=self
  local c={Connected=true,callback=callback}
  function c:Disconnect()
   if not self.Connected then return end
   self.Connected=false
   local i=table.find(owner.listeners,self);if i then table.remove(owner.listeners,i) end
   self.callback=nil
  end
  table.insert(self.listeners,c);return c
 end
 function Signal:Once(callback)
  local c;c=self:Connect(function(...) c:Disconnect();callback(...) end);return c
 end
 function Signal:Fire(...)
  if self.Destroyed then return end
  local snapshot={};for i,c in ipairs(self.listeners) do snapshot[i]=c end
  for _,c in ipairs(snapshot) do if c.Connected then call(c.callback,...) end end
 end
 function Signal:Destroy()
  if self.Destroyed then return end
  self.Destroyed=true
  for _,c in ipairs(self.listeners) do c.Connected=false;c.callback=nil end
  table.clear(self.listeners)
 end
 function NExisUI:_getEvent(name,create)
  assert(type(name)=="string" and #name>0 and #name<=120,"Invalid event name")
  self.events=self.events or {}
  if create and not self.events[name] then self.events[name]=NExisUI.CreateSignal() end
  return self.events[name]
 end
 function NExisUI:On(name,callback)
  assert(not self.unloaded and not self.frameworkClosing and not self.releaseClosing,"UI unavailable")
  return self:_getEvent(name,true):Connect(callback)
 end
 function NExisUI:Once(name,callback)
  assert(not self.unloaded and not self.frameworkClosing and not self.releaseClosing,"UI unavailable")
  return self:_getEvent(name,true):Once(callback)
 end
 function NExisUI:Emit(name,...)
  if self.unloaded then return end
  local event=self:_getEvent(name,false);if event then event:Fire(...) end
 end
 -- Scopes own only explicitly tracked resources.
 function NExisUI:CreateScope(owner)
  assert(not self.unloaded and not self.frameworkClosing and not self.releaseClosing,"UI unavailable")
  if owner then assert(owner==self.root or owner:IsDescendantOf(self.root),"Scope owner outside UI") end
  local s=setmetatable({ui=self,items={},Destroyed=false},Scope)
  self.scopes=self.scopes or {};self.scopes[s]=s
  if owner then
   s.ownerConnection=owner.Destroying:Connect(function() s:Destroy() end)
  end
  return s
 end
 function Scope:Add(cleanup)
  assert(type(cleanup)=="function","Expected cleanup function")
  if self.Destroyed then call(cleanup) else table.insert(self.items,cleanup) end
  return cleanup
 end
 function Scope:Track(resource)
  if not resource then return nil end
  self:Add(function()
   for _,method in ipairs({"Disconnect","Cancel","Destroy"}) do
    local ok,fn=pcall(function() return resource[method] end)
    if ok and type(fn)=="function" then fn(resource);return end
   end
  end)
  return resource
 end
 function Scope:On(name,callback) return self:Track(self.ui:On(name,callback)) end
 function Scope:Once(name,callback) return self:Track(self.ui:Once(name,callback)) end
 function Scope:Connect(signal,callback) return self:Track(signal:Connect(callback)) end
 function Scope:Destroy()
  if self.Destroyed then return end
  self.Destroyed=true
  if self.ownerConnection then self.ownerConnection:Disconnect();self.ownerConnection=nil end
  if self.ui.scopes then self.ui.scopes[self]=nil end
  for i=#self.items,1,-1 do call(self.items[i]) end
  table.clear(self.items)
 end
 function NExisUI.ComponentContext:Scope()
  local s=self.ui:CreateScope(self.root);self:OnCleanup(function() s:Destroy() end);return s
 end
 function NExisUI.ComponentContext:On(name,callback)
  local c=self.ui:On(name,callback);self:OnCleanup(function() c:Disconnect() end);return c
 end
 function NExisUI.ComponentContext:Emit(name,...) self.ui:Emit(name,...) end

 -- A single lazy heartbeat advances all animations. No per-animation scheduler.
 local function mix(a,b,t) return a+(b-a)*t end
 local function interpolate(a,b,t)
  local ty=typeof(a)
  if ty~=typeof(b) then error("Animation value types differ") end
  if ty=="number" then return mix(a,b,t)
  elseif ty=="Color3" then return Color3.new(mix(a.R,b.R,t),mix(a.G,b.G,t),mix(a.B,b.B,t))
  elseif ty=="Vector2" then return Vector2.new(mix(a.X,b.X,t),mix(a.Y,b.Y,t))
  elseif ty=="Vector3" then return Vector3.new(mix(a.X,b.X,t),mix(a.Y,b.Y,t),mix(a.Z,b.Z,t))
  elseif ty=="UDim" then return UDim.new(mix(a.Scale,b.Scale,t),math.floor(mix(a.Offset,b.Offset,t)+.5))
  elseif ty=="UDim2" then return UDim2.new(mix(a.X.Scale,b.X.Scale,t),math.floor(mix(a.X.Offset,b.X.Offset,t)+.5),mix(a.Y.Scale,b.Y.Scale,t),math.floor(mix(a.Y.Offset,b.Y.Offset,t)+.5)) end
  error("Unsupported animation type: "..tostring(ty))
 end
 local EASE={
  Linear=function(t) return t end,
  InQuad=function(t) return t*t end,
  OutQuad=function(t) return 1-(1-t)^2 end,
  InOutQuad=function(t) return t<.5 and 2*t*t or 1-(-2*t+2)^2/2 end,
  OutCubic=function(t) return 1-(1-t)^3 end,
  InOutCubic=function(t) return t<.5 and 4*t^3 or 1-(-2*t+2)^3/2 end,
  OutBack=function(t) local c=1.70158;return 1+(c+1)*(t-1)^3+c*(t-1)^2 end,
 }
 function Animation:GetState() return self.state end
 function Animation:_stop(state)
  if self.state~="running" then return false end
  self.state=state;local ui=self.ui
  if ui.animations then ui.animations[self]=nil end
  if self.target and ui.animationOwners and ui.animationOwners[self.target]==self then ui.animationOwners[self.target]=nil end
  if self.ownerConnection then self.ownerConnection:Disconnect();self.ownerConnection=nil end
  self.Completed:Fire(state);self.Completed:Destroy()
  call(self.onComplete,state)
  ui:_stopAnimationClockIfIdle()
  return true
 end
 function Animation:Cancel() return self:_stop("cancelled") end
 function Animation:Finish()
  if self.state~="running" then return false end
  local ok,err=pcall(self.apply,1)
  if not ok then warn("[NExisUI animation] "..tostring(err));return self:_stop("failed") end
  self:_stop("completed");return true
 end
 function Animation:Pause() if self.state=="running" then self.paused=true end;return self end
 function Animation:Resume() self.paused=false;return self end
 function NExisUI:_stopAnimationClockIfIdle()
  if self.animationClock and not next(self.animations or {}) then
   self:_forgetConnection(self.animationClock);self.animationClock=nil
  end
 end
 function NExisUI:_stepAnimations(dt)
  dt=math.max(0,finite(dt,0))
  for _,a in ipairs(stableValues(self.animations)) do
   if a.state=="running" and not a.paused then
    a.elapsed=a.elapsed+dt
    if a.elapsed>=a.delay then
     local t=a.duration==0 and 1 or math.clamp((a.elapsed-a.delay)/a.duration,0,1)
     if t>=1 then a:Finish()
     else
      local ok,err=pcall(a.apply,a.ease(t))
      if not ok then warn("[NExisUI animation] "..tostring(err));a:_stop("failed") end
     end
    end
   end
  end
  self:_stopAnimationClockIfIdle()
 end
 function NExisUI:_startAnimation(target,apply,options,owner)
  assert(not self.unloaded and not self.frameworkClosing and not self.releaseClosing,"UI unavailable")
  options=options or {}
  self.animations=self.animations or {};self.animationOwners=self.animationOwners or {}
  local previous=target and self.animationOwners[target] or nil
  local a=setmetatable({ui=self,target=target,apply=apply,state="running",elapsed=0,
   duration=bounded(options.Duration,.25,0,120),delay=bounded(options.Delay,0,0,120),
   ease=EASE[options.Easing] or EASE.OutCubic,onComplete=options.OnComplete,Completed=NExisUI.CreateSignal()},Animation)
  self.animations[a]=a;if target then self.animationOwners[target]=a end
  if owner then a.ownerConnection=owner.Destroying:Connect(function() a:Cancel() end) end
  if previous then previous:Cancel() end
  if a.state~="running" or self.unloaded or self.frameworkClosing then a:Cancel();return a end
  if self.motionEnabled==false or (a.duration==0 and a.delay==0) then a:Finish();self:_stopAnimationClockIfIdle()
  elseif not self.animationClock then self.animationClock=self:_connect(RunService.Heartbeat,function(dt) self:_stepAnimations(dt) end) end
  return a
 end
 local function plan(before,goals)
  local transitions={}
  assert(type(goals)=="table" and next(goals)~=nil,"Expected animation goals")
  for key,value in pairs(goals) do
   local start=before(key);interpolate(start,value,0)
   transitions[key]={start,value}
  end
  return transitions
 end
 function NExisUI:Animate(target,goals,options)
  assert(target and (target==self.root or target:IsDescendantOf(self.root)),"Animation target outside UI")
  local transitions=plan(function(k) return target[k] end,goals)
  return self:_startAnimation(target,function(t)
   for k,v in pairs(transitions) do target[k]=t==1 and v[2] or interpolate(v[1],v[2],t) end
  end,options,target)
 end
 function NExisUI:AnimateValue(from,to,callback,options)
  assert(type(callback)=="function","Expected value callback")
  interpolate(from,to,0)
  return self:_startAnimation(nil,function(t) callback(t==1 and to or interpolate(from,to,t),t) end,options)
 end
 function NExisUI:AnimateShape(shape,goals,options)
  assert(shape.draw and shape.draw.ui==self and not shape.destroyed,"Invalid shape")
  local transitions=plan(function(k) return shape.props[k] end,goals)
  return self:_startAnimation(shape,function(t)
   if shape.destroyed then error("Shape destroyed") end
   local values={};for k,v in pairs(transitions) do values[k]=t==1 and v[2] or interpolate(v[1],v[2],t) end
   shape:Set(values)
  end,options,shape.root)
 end
 function NExisUI.ComponentContext:Animate(target,goals,options)
  assert(target==self.root or target:IsDescendantOf(self.root),"Animation target outside component")
  local a=self.ui:Animate(target,goals,options);self:OnCleanup(function() a:Cancel() end);return a
 end
 function Scope:Animate(target,goals,options) return self:Track(self.ui:Animate(target,goals,options)) end
 local oldMotion=NExisUI.SetAnimations
 function NExisUI:SetAnimations(value)
  oldMotion(self,value)
  if self.motionEnabled==false then
   for _,a in ipairs(stableValues(self.animations)) do a:Finish() end;self:_stopAnimationClockIfIdle()
  end
  self:Emit("animations.changed",self.motionEnabled)
 end

 -- Pointer routing: one input router per UI, native hit ordering for GUI targets.
 local function interactionEvent(binding,at,input,gesture)
  local pos=at-binding.target.AbsolutePosition
  return {Position=at,LocalPosition=pos,Input=input,Start=gesture and gesture.start or at,
   Delta=gesture and at-gesture.start or Vector2.new(0,0),Target=binding.target,Shape=gesture and gesture.shape or nil}
 end
 local function activeTarget(binding)
  local ui,obj=binding.ui,binding.target
  if binding.Destroyed or not binding.Enabled or ui.unloaded or not obj.Parent or not (obj==ui.root or obj:IsDescendantOf(ui.root)) then return false end
  while obj and obj~=ui.gui do
   if obj:IsA("GuiObject") and obj.Visible==false then return false end
   obj=obj.Parent
  end
  return true
 end
 function Interaction:SetEnabled(value)
  self.Enabled=value==true
  if not self.Enabled and self.ui.interactionGesture and self.ui.interactionGesture.binding==self then self.ui:_cancelInteraction("disabled") end
  return self
 end
 function Interaction:Destroy()
  if self.Destroyed then return end
  self.Destroyed=true
  if self.ui.interactionGesture and self.ui.interactionGesture.binding==self then self.ui:_cancelInteraction("destroyed") end
  if self.ui.interactions then self.ui.interactions[self.target]=nil end
  for _,c in ipairs(self.connections) do c:Disconnect() end;table.clear(self.connections)
  if self.target.Parent then pcall(function() self.target.Active=self.originalActive end) end
 end
 function NExisUI:_cancelInteraction(reason)
  local g=self.interactionGesture;if not g then return end
  self.interactionGesture=nil
  local e=interactionEvent(g.binding,g.last,g.input,g);e.Reason=reason
  if g.dragging then call(g.binding.callbacks.OnDragEnd,e,true) end
  call(g.binding.callbacks.OnCancel,e)
 end
 function NExisUI:_installInteractionRouter()
  if self.interactionRouter then return end
  self.interactionRouter=true
  self:_connect(UIS.InputChanged,function(input)
   local g=self.interactionGesture
   if not g then return end
   local mouse=g.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement
   if not mouse and input~=g.input then return end
   if not activeTarget(g.binding) then self:_cancelInteraction("hidden");return end
   local at=pointer(input);g.last=at
   local e=interactionEvent(g.binding,at,input,g);local cb=g.binding.callbacks
   if not g.dragging and e.Delta.Magnitude>=g.binding.threshold then g.dragging=true;call(cb.OnDragStart,e) end
   if self.interactionGesture~=g then return end
   call(cb.OnMove,e)
   if self.interactionGesture==g and g.dragging then call(cb.OnDrag,e) end
  end)
  self:_connect(UIS.InputEnded,function(input)
   local g=self.interactionGesture;if not g then return end
   if input~=g.input and not (g.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1) then return end
   if not activeTarget(g.binding) then self:_cancelInteraction("hidden");return end
   self.interactionGesture=nil
   local at=pointer(input);local e=interactionEvent(g.binding,at,input,g);local cb=g.binding.callbacks
   local s=g.binding.target.AbsoluteSize;local pos=e.LocalPosition
   if g.dragging then call(cb.OnDragEnd,e,false) end
   call(cb.OnUp,e)
   if not g.dragging and activeTarget(g.binding) and e.Delta.Magnitude<g.binding.threshold and pos.X>=0 and pos.Y>=0 and pos.X<=s.X and pos.Y<=s.Y then
    if not g.binding.draw or g.binding.draw:HitTest(pos)==g.shape then call(cb.OnClick,e) end
   end
  end)
  self:_connect(UIS.WindowFocusReleased,function() self:_cancelInteraction("focus-lost") end)
 end
 function NExisUI:BindInteraction(target,callbacks,options)
  assert(not self.unloaded and not self.frameworkClosing and not self.releaseClosing and target and target:IsA("GuiObject") and (target==self.root or target:IsDescendantOf(self.root)),"Invalid interaction target")
  assert(type(callbacks)=="table","Expected interaction callbacks")
  self.interactions=self.interactions or {}
  assert(not self.interactions[target],"Target already bound")
  options=options or {}
  local b=setmetatable({ui=self,target=target,callbacks=copyDict(callbacks),threshold=bounded(options.DragThreshold,5,1,100),
   Enabled=true,Destroyed=false,connections={},originalActive=target.Active},Interaction)
  self.interactions[target]=b;target.Active=true;self:_installInteractionRouter()
  local function bind(signal,fn) table.insert(b.connections,signal:Connect(fn)) end
  bind(target.InputBegan,function(input)
   if not activeTarget(b) then return end
   if not starts(input) and input.UserInputType~=Enum.UserInputType.MouseButton2 then return end
   local at=pointer(input)
   if input.UserInputType==Enum.UserInputType.MouseButton2 then
    local e=interactionEvent(b,at,input);e.Shape=b.draw and b.draw:HitTest(e.LocalPosition) or nil;call(b.callbacks.OnRightClick,e);return
   end
   if not starts(input) or self.gesture or self.interactionGesture then return end
   local shape=b.draw and b.draw:HitTest(at-target.AbsolutePosition) or nil
   if b.draw and b.shapesOnly and not shape then return end
   local g={binding=b,input=input,start=at,last=at,shape=shape,dragging=false}
   self.interactionGesture=g;call(b.callbacks.OnDown,interactionEvent(b,at,input,g))
  end)
  bind(target.MouseEnter,function(x,y) if activeTarget(b) then call(b.callbacks.OnEnter,interactionEvent(b,Vector2.new(finite(x,0),finite(y,0)))) end end)
  bind(target.MouseLeave,function(x,y) if b.Enabled then call(b.callbacks.OnLeave,interactionEvent(b,Vector2.new(finite(x,0),finite(y,0)))) end end)
  bind(target.Destroying,function() b:Destroy() end)
  return b
 end
 function NExisUI.ComponentContext:Interact(target,callbacks,options)
  assert(target==self.root or target:IsDescendantOf(self.root),"Interaction target outside component")
  local b=self.ui:BindInteraction(target,callbacks,options);self:OnCleanup(function() b:Destroy() end);return b
 end
 function Scope:Interact(target,callbacks,options) return self:Track(self.ui:BindInteraction(target,callbacks,options)) end
 local oldBegin=NExisUI._begin
 function NExisUI:_begin(input,onMove,onEnd)
  if self.interactionGesture then return false end
  return oldBegin(self,input,onMove,onEnd)
 end
 -- Local DrawList geometry hit tests, independent of the full-size primitive frames.
 local function distance(x,y,ax,ay,bx,by)
  local dx,dy=bx-ax,by-ay;local length=dx*dx+dy*dy
  local t=length>0 and math.clamp(((x-ax)*dx+(y-ay)*dy)/length,0,1) or 0
  return math.sqrt((x-ax-dx*t)^2+(y-ay-dy*t)^2)
 end
 local function xy(p)
  local ok,x,y=pcall(function() return p.X or p.x or p[1],p.Y or p.y or p[2] end)
  return ok and finite(x,0) or 0,ok and finite(y,0) or 0
 end
 function NExisUI.DrawShape:HitTest(position,tolerance)
  if self.destroyed or not self.root.Visible then return false end
  local p=self.props;local s=p.style or {};local x,y=xy(position)
  local tol=bounded(tolerance,4,0,100)+bounded(s.Thickness,1,0,100)/2
  local k=self.kind
  if s.Opacity==0 or s.HitTest==false then return false end
  if k=="line" then return distance(x,y,finite(p.x1,0),finite(p.y1,0),finite(p.x2,0),finite(p.y2,0))<=tol end
  if k=="circle" or k=="circleFilled" then
   local r=math.max(0,finite(p.r,0));local d=math.sqrt((x-finite(p.x,0))^2+(y-finite(p.y,0))^2)
   return k=="circleFilled" and d<=r or k=="circle" and math.abs(d-r)<=tol
  end
  if k=="triangle" or k=="triangleFilled" or k=="polyline" then
   local points=p.points or {};local count=math.min(#points,256)
   if k=="triangleFilled" and count>=3 then
    local ax,ay=xy(points[1]);local bx,by=xy(points[2]);local cx,cy=xy(points[3])
    local function cross(px,py,qx,qy) return (x-px)*(qy-py)-(y-py)*(qx-px) end
    local v1,v2,v3=cross(ax,ay,bx,by),cross(bx,by,cx,cy),cross(cx,cy,ax,ay)
    local area=(bx-ax)*(cy-ay)-(by-ay)*(cx-ax)
    return math.abs(area)>.0001 and ((v1>=0 and v2>=0 and v3>=0) or (v1<=0 and v2<=0 and v3<=0))
   end
   for i=1,count-1 do local ax,ay=xy(points[i]);local bx,by=xy(points[i+1]);if distance(x,y,ax,ay,bx,by)<=tol then return true end end
   if count>2 and (p.closed or k=="triangle") then local ax,ay=xy(points[count]);local bx,by=xy(points[1]);return distance(x,y,ax,ay,bx,by)<=tol end
   return false
  end
  local px,py=finite(p.x,0),finite(p.y,0)
  local w,h=math.max(0,finite(p.w,finite(s.Width,200))),math.max(0,finite(p.h,finite(s.Height,24)))
  if k=="rect" then
   return (x>=px-tol and x<=px+w+tol and y>=py-tol and y<=py+h+tol) and (math.min(math.abs(x-px),math.abs(x-px-w),math.abs(y-py),math.abs(y-py-h))<=tol)
  end
  return x>=px and x<=px+w and y>=py and y<=py+h
 end
 function NExisUI.DrawList:HitTest(pos,tolerance)
  if self.destroyed or not self.canvas.Visible then return nil end
  local x,y=xy(pos);local size=self.canvas.AbsoluteSize
  if self.canvas.ClipsDescendants and (x<0 or y<0 or x>size.X or y>size.Y) then return nil end
  local best,bestZ
  for _,shape in ipairs(self.shapes) do
   local z=shape.root.ZIndex
   if (not bestZ or z>=bestZ) and shape:HitTest(pos,tolerance) then best=shape;bestZ=z end
  end
  return best
 end
 function NExisUI.DrawList:Interact(callbacks,options)
  local binding=self.ui:BindInteraction(self.canvas,callbacks,options)
  binding.draw=self;binding.shapesOnly=not options or options.ShapesOnly~=false
  return binding
 end
 -- Public mutation notifications. Keep existing return values and behavior.
 local function changed(class,method,event,owner,read)
  local prior=class[method]
  class[method]=function(obj,...)
   local before=read(obj);local result=table.pack(prior(obj,...));local after=read(obj)
   if before~=after then owner(obj):Emit(event,obj,after,before) end
   return table.unpack(result,1,result.n)
  end
 end
 changed(NExisUI,"SetTheme","theme.changed",function(ui) return ui end,function(ui) return ui.theme end)
 changed(NExisUI,"SetVisible","window.visibility",function(ui) return ui end,function(ui) return ui.visible end)
 changed(NExisUI,"SetLocked","window.locked",function(ui) return ui end,function(ui) return ui.locked end)
 changed(NExisUI,"SelectTab","tab.selected",function(ui) return ui end,function(ui) return ui.current end)
 local function placementKey(p)
  local mode,details=p:GetPlacement()
  return mode..":"..tostring(type(details)=="table" and (details.edge or "") or details)
 end
 for _,method in ipairs({"Detach","DockOutside","DockScreen","Float","Dock","ReturnToWindow","Split"}) do
  local prior=Panel[method]
  Panel[method]=function(p,...)
   local depth=p.placementEventDepth or 0;local before=placementKey(p)
   p.placementEventDepth=depth+1
   local result=table.pack(pcall(prior,p,...));p.placementEventDepth=depth
   if not result[1] then error(result[2],2) end
   local after=placementKey(p)
   if depth==0 and before~=after and not p.ui.gesture then p.ui:Emit("panel.placement",p,after,before) end
   return table.unpack(result,2,result.n)
  end
 end
 changed(Panel,"SetCollapsed","panel.collapsed",function(p) return p.ui end,function(p) return p.collapsed end)
 local beforeAppearance=NExisUI._applyAppearance
 function NExisUI:_applyAppearance()
  beforeAppearance(self);self:Emit("appearance.changed",self:GetAppearance())
 end
 local oldRestore=NExisUI.ApplyLayout
 function NExisUI:ApplyLayout(data)
  local ok,err=oldRestore(self,data)
  if ok then self:Emit("layout.restored") end
  return ok,err
 end
 local hide=NExisUI.SetVisible
 function NExisUI:SetVisible(value)
  local result=hide(self,value)
  if self.interactionGesture and not activeTarget(self.interactionGesture.binding) then self:_cancelInteraction("hidden") end
  return result
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.unloaded or self.frameworkClosing then return end
  self.frameworkClosing=true
  self:Emit("ui.unloading")
  self:_cancelInteraction("unload")
  for _,b in ipairs(stableValues(self.interactions)) do b:Destroy() end
  for _,a in ipairs(stableValues(self.animations)) do a:Cancel() end
  self:_stopAnimationClockIfIdle()
  for _,s in ipairs(stableValues(self.scopes)) do s:Destroy() end
  for _,h in ipairs(stableValues(self.componentHandles)) do h:Destroy() end
  for _,event in pairs(self.events or {}) do event:Destroy() end
  if self.events then table.clear(self.events) end
  return cleanup(self)
 end
end

-- v1.9.0: explicitly registered, trusted local extension SDK.
do
 NExisUI.VERSION="1.9.0"
 local ExtensionContext={};ExtensionContext.__index=ExtensionContext
 local function extId(v) return validIdentifier(v) end
 local function scopedName(ctx,name,separator,maxLength)
  assert(extId(name),"Invalid extension resource name")
  local result=ctx.id..separator..name
  assert(#result<=maxLength,"Extension resource name too long")
  return result
 end
 local function check(ctx)
  assert(not ctx.scope.Destroyed and not ctx.closed,"Extension context closed")
 end
 function ExtensionContext:GetUI() return self.ui end
 function ExtensionContext:GetId() return self.id end
 function ExtensionContext:OnCleanup(callback) check(self);return self.scope:Add(callback) end
 function ExtensionContext:Track(resource) check(self);return self.scope:Track(resource) end
 function ExtensionContext:On(name,callback) check(self);return self.scope:On(name,callback) end
 function ExtensionContext:Once(name,callback) check(self);return self.scope:Once(name,callback) end
 function ExtensionContext:Connect(signal,callback) check(self);return self.scope:Connect(signal,callback) end
 function ExtensionContext:Emit(name,...) check(self);self.ui:Emit(name,...) end
 function ExtensionContext:RegisterComponent(name,builder)
  check(self);local ui=self.ui;local id=scopedName(self,name,"/",80)
  assert(not table.find(ui:GetComponents(),id),"Component already registered: "..id)
  local ok,err=ui:RegisterComponent(id,builder);assert(ok,err)
  self.scope:Add(function() if ui.componentRegistry and ui.componentRegistry[id]==builder then ui:UnregisterComponent(id) end end)
  return id
 end
 function ExtensionContext:RegisterCommand(name,title,callback,keywords)
  check(self);local ui=self.ui;local id=scopedName(self,name,"_",32)
  assert(not (ui.commands and ui.commands[id]),"Command already registered: "..id)
  ui:RegisterCommand(id,title,callback,keywords);local entry=ui.commands[id]
  self.scope:Add(function() if ui.commands and ui.commands[id]==entry then ui:RemoveCommand(id) end end)
  return id
 end
 function ExtensionContext:RegisterTheme(name,tokens)
  check(self);local ui=self.ui;local id=scopedName(self,name,"/",64)
  assert(not table.find(ui:GetThemes(),id),"Theme already registered: "..id)
  local ok,err=ui:RegisterTheme(id,tokens);assert(ok,err)
  local entry=ui.customThemes[id]
  self.scope:Add(function()
   if ui.customThemes and ui.customThemes[id]==entry then
    if ui.theme==id and not ui.unloaded then ui:SetTheme("Graphite") end
    ui.customThemes[id]=nil
   end
  end)
  return id
 end
 function ExtensionContext:RegisterAppearance(name,values)
  check(self);local ui=self.ui;local id=scopedName(self,name,"/",48)
  assert(not table.find(ui:GetAppearances(),id),"Appearance already registered: "..id)
  local ok,err=ui:RegisterAppearance(id,values);assert(ok,err)
  local entry=ui.customAppearances[id]
  self.scope:Add(function()
   if ui.customAppearances and ui.customAppearances[id]==entry then
    if ui.appearanceName==id and not ui.unloaded then ui:SetAppearance("Square") end
    ui.customAppearances[id]=nil
   end
  end)
  return id
 end
 function ExtensionContext:RegisterIconPack(name,icons)
  check(self);local ui=self.ui;local id=string.lower(scopedName(self,name,"_",48))
  assert(not table.find(ui:GetIconPacks(),id),"Icon pack already registered: "..id)
  local ok,err=ui:RegisterIconPack(id,icons);assert(ok,err)
  local entry=ui.iconPacks[id]
  self.scope:Add(function()
   if ui.iconPacks and ui.iconPacks[id]==entry then
    ui.iconPacks[id]=nil
    if not ui.unloaded then if ui.iconPack==id then ui:SetIconPack("lucide") else ui:_refreshIcons() end end
   end
  end)
  return id
 end
 function ExtensionContext:CreateTab(name,options)
  check(self)
  assert(type(name)=="string" and #name>0 and #name<=60,"Invalid extension tab name")
  local ui=self.ui;local actual=self.id.." / "..name
  assert(not ui:GetTab(actual),"Extension tab already exists")
  local tab=ui:Tab(actual,options)
  self.scope:Add(function() if not tab.destroyed and not ui.unloaded then tab:Destroy() end end)
  return tab
 end
 function ExtensionContext:CreateDock(tab,title,options)
  check(self);local ui=self.ui;options=copyDict(options)
  if type(tab)=="string" then tab=ui:GetTab(tab) end
  tab=tab or ui.home
  assert(tab.ui==ui and not tab.destroyed,"Invalid extension dock tab")
  options.id=scopedName(self,options.id or ("dock"..tostring(self.serial+1)),"_",96);self.serial=self.serial+1
  local p=tab:Dock(title,options)
  self.scope:Add(function() if not p.destroyed and not ui.unloaded then p:Destroy() end end)
  return p
 end
 function ExtensionContext:CreateWindow(options)
  check(self);options=copyDict(options);self.serial=self.serial+1
  options.Id=scopedName(self,options.Id or ("window"..self.serial),"_",96)
  local p=self.ui:CreateWindow(options)
  self.scope:Add(function() if not p.destroyed and not self.ui.unloaded then p:Destroy() end end)
  return p
 end
 function ExtensionContext:MountComponent(name,parent,props,options)
  check(self);local h,err=self.ui:MountComponent(name,parent,props,options)
  if h then self:Track(h) end
  return h,err
 end
 function ExtensionContext:Animate(target,goals,options) check(self);return self.scope:Animate(target,goals,options) end
 function ExtensionContext:Interact(target,callbacks,options) check(self);return self.scope:Interact(target,callbacks,options) end
 function ExtensionContext:CreateLayout(parent,options) check(self);return self:Track(self.ui:CreateLayout(parent,options)) end
 function ExtensionContext:CreateDrawList(parent,options) check(self);return self:Track(self.ui:CreateDrawList(parent,options)) end
 local function normalizeExtension(spec)
  if type(spec)~="table" or not extId(spec.Id) or type(spec.Init)~="function" then return nil,"Expected Id and Init function" end
  if spec.Shutdown~=nil and type(spec.Shutdown)~="function" then return nil,"Invalid shutdown callback" end
  if spec.Requires~=nil and type(spec.Requires)~="table" then return nil,"Requires must be an array" end
  local requires,seen={},{}
  local raw=spec.Requires or {}
  local count=0;for key in pairs(raw) do count=count+1;if type(key)~="number" or key%1~=0 or key<1 or key>#raw then return nil,"Requires must be a dense array" end end
  if count~=#raw then return nil,"Requires must be a dense array" end
  for _,dep in ipairs(raw) do
   if not extId(dep) or seen[dep] or #requires>=32 then return nil,"Invalid extension dependency" end
   seen[dep]=true;table.insert(requires,dep)
  end
  return {Id=spec.Id,Name=shortString(spec.Name,80) or spec.Id,Version=shortString(spec.Version,40) or "0.0.0",
   Description=shortString(spec.Description,500) or "",Requires=requires,Init=spec.Init,Shutdown=spec.Shutdown}
 end
 function NExisUI:RegisterExtension(spec)
  if self.unloaded or self.frameworkClosing or self.releaseClosing or self.extensionBusy then return false,"Extension registry unavailable" end
  local descriptor,err=normalizeExtension(spec)
  if not descriptor then return false,err end
  self.extensions=self.extensions or {};self.extensionOrder=self.extensionOrder or {}
  if self.extensions[descriptor.Id] then return false,"Extension already registered" end
  local count=0;for _ in pairs(self.extensions) do count=count+1 end
  if count>=64 then return false,"Extension limit reached" end
  self.extensions[descriptor.Id]={spec=descriptor,state="registered"}
  return true,descriptor.Id
 end
 function NExisUI:LoadExtension(module,enable)
  -- Never accept asset IDs, paths, URLs or source strings.
  if type(module)~="table" then
   if typeof(module)~="Instance" or not module:IsA("ModuleScript") then return false,"Expected a trusted local ModuleScript or descriptor" end
   local ok,value=pcall(require,module)
   if not ok then return false,tostring(value) end
   module=value
  end
  local ok,id=self:RegisterExtension(module)
  if not ok then return false,id end
  if enable~=false then
   local enabled,err=self:EnableExtension(id)
   if not enabled then return false,err end
  end
  return true,id
 end
 function NExisUI:GetExtensions()
  local result={}
  for id,entry in pairs(self.extensions or {}) do
   local spec=entry.spec;local requires={};for i,v in ipairs(spec.Requires) do requires[i]=v end
   table.insert(result,{Id=id,Name=spec.Name,Version=spec.Version,Description=spec.Description,Requires=requires,State=entry.state,Error=entry.error})
  end
  table.sort(result,function(a,b) return a.Id<b.Id end);return result
 end
 function NExisUI:IsExtensionEnabled(id)
  local entry=self.extensions and self.extensions[id]
  return entry~=nil and entry.state=="enabled"
 end
 function NExisUI:_disableExtension(id,notify)
  local entry=self.extensions and self.extensions[id]
  if not entry or entry.state~="enabled" then return end
  entry.state="disabling"
  local ctx=entry.context
  if entry.spec.Shutdown then
   local ok,err=pcall(entry.spec.Shutdown,ctx)
   if not ok then entry.error=tostring(err);warn("[NExisUI extension] "..entry.error) end
  end
  if ctx then ctx.closed=true;ctx.scope:Destroy() end
  entry.context=nil;entry.state="registered"
  local at=table.find(self.extensionOrder,id);if at then table.remove(self.extensionOrder,at) end
  if notify then self:Emit("extension.disabled",id) end
 end
 function NExisUI:EnableExtension(id)
  if self.unloaded or self.frameworkClosing or self.releaseClosing or self.extensionBusy then return false,"Extension registry busy or unloaded" end
  if not self.extensions or not self.extensions[id] then return false,"Unknown extension: "..tostring(id) end
  if self:IsExtensionEnabled(id) then return true end
  self.extensionBusy=true
  local visiting,activated={},{}
  local function activate(name)
   local entry=self.extensions[name]
   if not entry then error("Missing dependency: "..name,0) end
   if entry.state=="enabled" then return end
   if visiting[name] then error("Extension dependency cycle at "..name,0) end
   visiting[name]=true
   for _,dep in ipairs(entry.spec.Requires) do activate(dep) end
   visiting[name]=nil
   entry.state="enabling";entry.error=nil
   local ctx=setmetatable({ui=self,id=name,scope=self:CreateScope(),serial=0,closed=false},ExtensionContext)
   entry.context=ctx
   local ok,result,reason=pcall(entry.spec.Init,ctx)
   if ok and result==false then ok=false;result=reason or "Initialization rejected" end
   if self.unloaded or self.frameworkClosing or self.releaseClosing then ok=false;result="UI closed during extension initialization" end
   if not ok then
    ctx.closed=true;ctx.scope:Destroy();entry.context=nil;entry.state="registered";entry.error=tostring(result)
    error("Extension "..name..": "..entry.error,0)
   end
   if type(result)=="function" then ctx:OnCleanup(result) end
   entry.state="enabled";table.insert(self.extensionOrder,name);table.insert(activated,name)
  end
  local ok,err=pcall(activate,id)
  if not ok then
   for i=#activated,1,-1 do self:_disableExtension(activated[i],false) end
   if self.extensions and self.extensions[id] then self.extensions[id].error=tostring(err) end
  else
   for _,name in ipairs(activated) do self:Emit("extension.enabled",name) end
  end
  self.extensionBusy=false
  return ok,not ok and tostring(err) or nil
 end
 function NExisUI:DisableExtension(id,cascade)
  if self.extensionBusy or self.unloaded or self.frameworkClosing then return false,"Extension registry busy or unloaded" end
  if not self:IsExtensionEnabled(id) then return false,"Extension not enabled" end
  local remove={[id]=true};local changed=true
  while changed do
   changed=false
   for name,entry in pairs(self.extensions) do
    if entry.state=="enabled" and not remove[name] then
     for _,dep in ipairs(entry.spec.Requires) do
      if remove[dep] then
       if not cascade then return false,"Required by "..name end
       remove[name]=true;changed=true;break
      end
     end
    end
   end
  end
  self.extensionBusy=true
  local ordered={};for _,name in ipairs(self.extensionOrder) do table.insert(ordered,name) end
  for i=#ordered,1,-1 do if remove[ordered[i]] then self:_disableExtension(ordered[i],true) end end
  self.extensionBusy=false;return true
 end
 function NExisUI:UnregisterExtension(id)
  if self.extensionBusy or self.frameworkClosing or self.unloaded then return false,"Registry unavailable" end
  local entry=self.extensions and self.extensions[id]
  if not entry then return false,"Unknown extension" end
  if entry.state~="registered" then return false,"Disable extension first" end
  for name,other in pairs(self.extensions) do if name~=id and table.find(other.spec.Requires,id) then return false,"Required by "..name end end
  self.extensions[id]=nil;return true
 end
 local priorNew=NExisUI.new
 function NExisUI.new(options)
  local ui=priorNew(options)
  for _,spec in ipairs(options and options.extensions or {}) do
   local ok,err=ui:RegisterExtension(spec);if not ok then ui:Unload();error(err,2) end
  end
  for _,id in ipairs(options and options.enabledExtensions or {}) do
   local ok,err=ui:EnableExtension(id);if not ok then ui:Unload();error(err,2) end
  end
  return ui
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.unloaded or self.frameworkClosing then return end
  -- Extensions shut down in reverse topological order before the framework bus/scopes.
  self.extensionBusy=true
  if self.extensionOrder then
   for i=#self.extensionOrder,1,-1 do self:_disableExtension(self.extensionOrder[i],true) end
  end
  return cleanup(self)
 end
end

-- v2.0.0: stable framework surface, diagnostics and coordinated shutdown.
do
 NExisUI.VERSION="2.0.0"
 NExisUI.API_VERSION=2
 local FEATURES={
  docking=true,externalDocking=true,appearance=true,icons=true,customWindows=true,
  nativeComponents=true,componentSDK=true,layoutEngine=true,drawList=true,
  eventBus=true,animationEngine=true,pointerInteractions=true,localExtensions=true,
  manualLayoutExchange=true,layoutHistory=true,windowManager=true,
  serverTransport=false,persistentStorage=false,remoteExtensionLoading=false,
 }
 function NExisUI:GetCapabilities() return copyDict(FEATURES) end
 function NExisUI:Supports(feature) return FEATURES[feature]==true end
 function NExisUI:GetFrameworkInfo()
  return {Name="NExisUI Framework",Version=NExisUI.VERSION,APIVersion=NExisUI.API_VERSION,
   LayoutVersion=NExisUI.LAYOUT_VERSION,WorkspaceVersion=NExisUI.WORKSPACE_VERSION,
   Runtime="Roblox client / retained native GUI",Capabilities=copyDict(FEATURES)}
 end
 local function count(map) local n=0;for _ in pairs(map or {}) do n=n+1 end;return n end
 local getDiagnostics=NExisUI.GetDiagnostics
 function NExisUI:GetDiagnostics()
  local d=getDiagnostics(self)
  d.version=NExisUI.VERSION;d.unloaded=self.unloaded==true
  d.components=count(self.componentHandles);d.layouts=count(self.layouts)
  d.drawLists=count(self.drawLists);d.drawCommands=0;d.drawParts=0
  for draw in pairs(self.drawLists or {}) do
   d.drawCommands=d.drawCommands+#draw.shapes
   for _,shape in ipairs(draw.shapes) do d.drawParts=d.drawParts+#shape.parts end
  end
  d.scopes=count(self.scopes);d.animations=count(self.animations);d.interactions=count(self.interactions)
  d.events=count(self.events);d.eventSubscribers=0
  for _,signal in pairs(self.events or {}) do d.eventSubscribers=d.eventSubscribers+#signal.listeners end
  d.extensions=count(self.extensions);d.enabledExtensions=#(self.extensionOrder or {})
  d.detachedDocks=#self:GetDetachedDocks()
  return d
 end
 local validate=NExisUI.ValidateInvariants
 function NExisUI:ValidateInvariants()
  local ok,issues=validate(self)
  local function issue(reason) table.insert(issues,reason) end
  for target,a in pairs(self.animationOwners or {}) do
   if a.state~="running" or a.target~=target or not (self.animations and self.animations[a]) then issue("Animation owner mismatch") end
  end
  for a in pairs(self.animations or {}) do
   if a.state~="running" or (a.target and self.animationOwners[a.target]~=a) then issue("Animation registry mismatch") end
  end
  for obj,b in pairs(self.interactions or {}) do if b.Destroyed or b.target~=obj then issue("Interaction registry mismatch") end end
  for parent,l in pairs(self.layouts or {}) do
   if l.destroyed or l.parent~=parent then issue("Layout registry mismatch") end
   for _,item in ipairs(l.items) do if l.byObject[item.object]~=item or self.layoutItems[item.object]~=l then issue("Layout item ownership mismatch") end end
  end
  for h in pairs(self.componentHandles or {}) do if h.destroyed or not h.host.Parent then issue("Component registry mismatch") end end
  for d in pairs(self.drawLists or {}) do if d.destroyed or not d.canvas.Parent then issue("DrawList registry mismatch") end end
  local enabled={}
  for _,id in ipairs(self.extensionOrder or {}) do
   local entry=self.extensions and self.extensions[id]
   if enabled[id] or not entry or entry.state~="enabled" or not entry.context or entry.context.scope.Destroyed then issue("Extension order mismatch: "..id)
   else
    for _,dep in ipairs(entry.spec.Requires) do if not enabled[dep] then issue("Extension dependency order mismatch: "..id) end end
   end
   enabled[id]=true
  end
  for id,entry in pairs(self.extensions or {}) do if entry.state=="enabled" and not enabled[id] then issue("Untracked enabled extension: "..id) end end
  return ok and #issues==0,issues
 end
 -- Keep API compatibility while making Unload idempotent and safe from extension callbacks.
 local priorUnload=NExisUI.Unload
 function NExisUI:Unload()
  if self.unloaded or self.releaseClosing or self.frameworkClosing then return false end
  if self.extensionBusy then self.unloadRequested=true;return false end
  priorUnload(self);return true
 end
 local function drain(ui)
  if ui.unloadRequested and not ui.extensionBusy and not ui.unloaded then
   ui.unloadRequested=false;ui:Unload()
  end
 end
 local enable=NExisUI.EnableExtension
 function NExisUI:EnableExtension(id)
  local ok,err=enable(self,id);drain(self)
  if self.unloaded then return false,"UI unloaded during extension operation" end
  return ok,err
 end
 local disable=NExisUI.DisableExtension
 function NExisUI:DisableExtension(id,cascade)
  local ok,err=disable(self,id,cascade);drain(self);return ok,err
 end
 local priorNew=NExisUI.new
 function NExisUI.new(options)
  options=options or {};assert(type(options)=="table","Expected UI options")
  assert(options.extensions==nil or type(options.extensions)=="table","Expected extension descriptors array")
  assert(options.enabledExtensions==nil or type(options.enabledExtensions)=="table","Expected extension IDs array")
  local ui=priorNew(options)
  ui:Emit("ui.ready",ui)
  return ui
 end
 -- Preserve references to destroyed native roots for diagnostics, release dynamic registries.
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.unloaded or self.releaseClosing or self.frameworkClosing then return end
  self.releaseClosing=true
  cleanup(self)
  for _,tab in ipairs(self.tabs or {}) do
   for _,p in ipairs(tab.panels or {}) do
    p.destroyed=true
    if p.customDragConnection then p.customDragConnection:Disconnect();p.customDragConnection=nil end
   end
   tab.destroyed=true
   for _,key in ipairs({"panels","byId","views","rects","railButtons"}) do if tab[key] then table.clear(tab[key]) end end
   tab.tree=nil
  end
  for _,key in ipairs({"tabs","byTab","bindings","stats","componentRegistry","componentHandles","layoutItems","layouts","drawLists","scopes","events","interactions","animations","animationOwners","extensions","extensionOrder","customThemes","customAppearances","iconPacks","baseText"}) do
   if self[key] then table.clear(self[key]) end
  end
  self.current=nil;self.listening=nil;self.gesture=nil;self.interactionGesture=nil
  self.extensionBusy=false;self.unloadRequested=false
 end
end

-- v2.1.0: graphical control indicators, anchored popups, and expanded widgets.
do
 NExisUI.VERSION="2.1.1"
 -- Render the original asset images directly. No procedural or text fallback.
 local Glyph={};Glyph.__index=Glyph
 function Glyph:Render()
  local ui=self.ui
  if not self.frame.Parent then return end
  if self.image and self.image.Parent then discard(ui,self.image) end
  self.image=nil
  local n=self.fixedSize or ui.iconSize or 16
  self.frame.Size=offset(n,n)
  local d
  if self.name and (self.required or ui.iconsEnabled~=false) then
   d=ui:ResolveIcon(self.name,self.pack)
  end
  self.frame.Visible=d~=nil
  if not d then return end
  local img=make("ImageLabel",{Name="Icon",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,
   Image=d.Image,ImageRectSize=d.ImageRectSize,ImageRectOffset=d.ImageRectOffset,ScaleType=Enum.ScaleType.Fit},self.frame)
  self.image=img;ui:_paint(img,"ImageColor3",self.token)
 end
 function Glyph:Set(name,token)
  token=token or self.token or "text"
  if self.name==name and self.token==token then return self end
  self.name=name;self.token=token;self:Render();return self
 end
 local function glyph(ui,parent,name,position,options)
  options=options or {}
  local frame=make("Frame",{Name="ControlGlyph",AnchorPoint=options.anchor or Vector2.new(.5,.5),Position=position,
   Size=offset(16,16),BackgroundTransparency=1,Active=false,ZIndex=parent.ZIndex+1},parent)
  local g=setmetatable({ui=ui,frame=frame,name=name,token=options.token or "muted",required=options.required~=false,fixedSize=options.size,pack=options.pack},Glyph)
  ui.controlGlyphs=ui.controlGlyphs or {};ui.controlGlyphs[frame]=g
  frame.Destroying:Connect(function() if ui.controlGlyphs then ui.controlGlyphs[frame]=nil end end)
  g:Render();return g
 end
 function NExisUI:CreateGlyph(parent,name,options)
  assert(parent==self.root or parent:IsDescendantOf(self.root),"Glyph parent outside UI")
  options=options or {}
  return glyph(self,parent,name,options.position or UDim2.fromScale(.5,.5),options)
 end
 -- Same asset image rendering as v2.0.0, without text fallback for icon-only controls.
 -- Required functional icons remain image-based even with decorative icons disabled.
 local oldIconRender=NExisUI._renderIconBinding
 function NExisUI:_renderIconBinding(button,entry)
  if not entry.only then return oldIconRender(self,button,entry) end
  if entry.overlay then discard(self,entry.overlay);entry.overlay=nil end
  entry.label=nil;entry.glyph=nil
  button.TextTransparency=1
  local d=self:ResolveIcon(entry.name,entry.pack)
  if not d then return end
  local n=entry.size or self.iconSize or 16
  local layer=make("Frame",{Name="NExisUIIcon",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=button.ZIndex+1},button)
  entry.overlay=layer
  entry.glyph=make("ImageLabel",{Name="Glyph",BackgroundTransparency=1,Active=false,Size=offset(n,n),
   AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Image=d.Image,
   ImageRectSize=d.ImageRectSize,ImageRectOffset=d.ImageRectOffset,ScaleType=Enum.ScaleType.Fit,
   ImageColor3=button.TextColor3,ZIndex=layer.ZIndex},layer)
 end
 local oldRefreshIcons=NExisUI._refreshIcons
 function NExisUI:_refreshIcons()
  oldRefreshIcons(self)
  local snapshot={};for _,g in pairs(self.controlGlyphs or {}) do table.insert(snapshot,g) end
  for _,g in ipairs(snapshot) do if g.frame.Parent then g:Render() end end
 end
 local function labelButton(ui,parent,text,props,token)
  local b=ui:_button(parent,"",props,token or "field");b.ClipsDescendants=true
  local label=ui:_text(b,tostring(text or ""),{Position=offset(9,0),Size=UDim2.new(1,-34,1,0),
   TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},"text")
  return b,label
 end
 local function checkGraphic(ui,parent,position,radio)
  local box=(radio and function(p,props) local f=make("Frame",props,p);ui:_paint(f,"BackgroundColor3","field");return f end or function(p,props) return ui:_frame(p,props,"field") end)(parent,{Name=radio and "RadioIndicator" or "CheckIndicator",
   AnchorPoint=Vector2.new(.5,.5),Position=position,Size=offset(18,18),Active=false})
  local border=ui:_stroke(box)
  local mark
  if radio then
   make("UICorner",{CornerRadius=UDim.new(.5,0)},box)
   mark=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=offset(8,8),BackgroundTransparency=0,Active=false,Visible=false},box)
   make("UICorner",{CornerRadius=UDim.new(.5,0)},mark);ui:_paint(mark,"BackgroundColor3","accent")
  else mark=glyph(ui,box,nil,UDim2.fromScale(.5,.5),{size=14,token="ink"}) end
  return {frame=box,Set=function(_,v)
   ui:_paint(border,"Color",(v==true or v=="mixed") and "accent" or "border")
   if radio then mark.Visible=v==true else
    ui:_paint(box,"BackgroundColor3",(v==true or v=="mixed") and "accent" or "field")
    mark:Set(v==true and "check" or v=="mixed" and "minus" or nil,"ink")
   end
  end}
 end
 -- Root-level popups never expand the parent dock or get clipped by its body.
 local Popup={};Popup.__index=Popup
 local function inside(pos,obj)
  if not obj or not obj.Parent then return false end
  local p,s=obj.AbsolutePosition,obj.AbsoluteSize
  return pos.X>=p.X and pos.Y>=p.Y and pos.X<=p.X+s.X and pos.Y<=p.Y+s.Y
 end
 local function evaluate(value)
  if type(value)=="function" then local ok,v=pcall(value);return ok and v or false end
  return value
 end
 function Popup:_position()
  if self.closed then return end
  local ui=self.ui;local v=ui.root.AbsoluteSize
  local p=self.anchor.AbsolutePosition-ui.root.AbsolutePosition;local a=self.anchor.AbsoluteSize
  local margin=math.min(4,math.floor(math.min(v.X,v.Y)/4))
  local w=math.min(math.max(100,self.options.Width or a.X),math.max(0,v.X-2*margin))
  local maxH=math.min(self.options.MaxHeight or 280,math.max(0,v.Y-2*margin))
  local aStyle=ui.appearance or APPEARANCE_DEFAULT
  local pad=math.max(4,uxInset(aStyle.panelRadius,aStyle.borderWidth))
  pad=math.min(pad,math.max(0,math.floor((w-1)/3)),math.max(0,math.floor((maxH-1)/3)))
  local h=math.min(maxH,self.contentHeight+2*pad)
  if self.padding~=pad then
   self.padding=pad;self.scroll.Position=offset(pad,pad);self.scroll.Size=UDim2.new(1,-2*pad,1,-2*pad)
  end
  local x,y=p.X,p.Y+a.Y+4
  if self.options.Position then x=self.options.Position.X;y=self.options.Position.Y
  elseif y+h>v.Y-4 and p.Y-h-4>=0 then y=p.Y-h-4 end
  self.frame.Position=offset(math.clamp(x,margin,math.max(margin,v.X-w-margin)),math.clamp(y,margin,math.max(margin,v.Y-h-margin)))
  self.frame.Size=offset(w,h);self.scroll.CanvasSize=offset(0,self.contentHeight)
 end
 function Popup:Close(reason)
  if self.closed then return end
  self.closed=true
  if self.ui.controlPopup==self then self.ui.controlPopup=nil end
  for _,c in ipairs(self.connections) do c:Disconnect() end;table.clear(self.connections)
  if self.frame.Parent then
   if not self.ui._motionClosePopup or not self.ui:_motionClosePopup(self,reason) then discard(self.ui,self.frame) end
  end
  call(self.options.OnClose,reason or "closed")
 end
 function Popup:_highlight()
  for i,r in ipairs(self.rows) do
   if r.button then self.ui:_paint(r.button,"BackgroundColor3",i==self.index and "toolbar" or "field") end
  end
 end
 function Popup:Move(delta)
  local n=#self.rows;if n==0 then return end
  for j=1,n do
   local i=((self.index-1+delta*j)%n)+1
   if self.rows[i].button and not evaluate(self.rows[i].entry.disabled) then
    self.index=i;self:_highlight()
    local y=self.rows[i].y;local top=self.scroll.CanvasPosition.Y
    if y<top then self.scroll.CanvasPosition=Vector2.new(0,y)
    elseif y+30>top+self.scroll.AbsoluteSize.Y then self.scroll.CanvasPosition=Vector2.new(0,math.max(0,y+30-self.scroll.AbsoluteSize.Y)) end
    break
   end
  end
 end
 function Popup:Back()
  if #self.stack==0 then self:Close("back");return end
  local prior=table.remove(self.stack);self:SetEntries(prior,true)
 end
 function Popup:Activate(index)
  if self.closed then return end
  local row=self.rows[index or self.index]
  if not row or not row.button or evaluate(row.entry.disabled) then return end
  local a=row.entry
  if a.back then self:Back();return end
  if type(a.children)=="table" or type(a.children)=="function" then
   local children=type(a.children)=="function" and evaluate(a.children) or a.children
   if type(children)~="table" then children={} end
   table.insert(self.stack,self.entries);self:SetEntries(children,true);return
  end
  local checked=a.checked
  if checked~=nil then
   local nextValue=not evaluate(checked)
   if type(checked)~="function" then a.checked=nextValue end
   call(a.onChange,nextValue)
   if not self.closed then
    if a.keepOpen then call(a.callback,nextValue);if not self.closed then self:Refresh() end
    else self:Close("selection");call(a.callback,nextValue) end
   end
  elseif a.keepOpen then
   call(a.callback);if not self.closed then self:Refresh() end
  else self:Close("selection");call(a.callback) end
 end
 function Popup:Refresh()
  local index,scroll=self.index,self.scroll.CanvasPosition
  self:SetEntries(self.entries,true);self.index=math.min(index,#self.rows);self.scroll.CanvasPosition=scroll;self:_highlight()
 end
 function Popup:SetEntries(entries,preserveStack)
  if self.closed then return end
  self.entries=entries or {}
  if not preserveStack then self.stack={} end
  for _,row in ipairs(self.rows) do if row.frame.Parent then discard(self.ui,row.frame) end end
  self.rows={};self.index=0
  local y=0;local ui=self.ui
  local sequence={}
  if #self.stack>0 then table.insert(sequence,{text="Back",icon="arrow-left",back=true}) end
  for _,entry in ipairs(self.entries) do if #sequence<256 then table.insert(sequence,type(entry)=="table" and entry or {text=tostring(entry)}) end end
  if #sequence==0 then table.insert(sequence,{text="No results",disabled=true}) end
  for i,a in ipairs(sequence) do
   local r={entry=a,y=y}
   if a.heading then
    r.frame=ui:_text(self.scroll,tostring(a.heading),{Position=offset(8,y),Size=size(-16,23),Font=Enum.Font.BuilderSansBold,TextSize=12},"muted");y=y+25
   elseif a.separator then
    r.frame=ui:_frame(self.scroll,{Position=offset(4,y+4),Size=size(-12,1)},"border");y=y+9
   else
    local b,label=labelButton(ui,self.scroll,a.text or a.label or a[1],{Position=offset(0,y),Size=size(-5,28),AutoButtonColor=not evaluate(a.disabled),Selectable=not evaluate(a.disabled)})
    r.frame=b;r.button=b;r.label=label
    local leading=32
    if a.checked~=nil then
     local c=checkGraphic(ui,b,UDim2.new(0,15,.5,0),a.radio==true);c:Set(evaluate(a.checked))
    elseif a.icon then glyph(ui,b,a.icon,UDim2.new(0,15,.5,0),{required=false,token=evaluate(a.disabled) and "muted" or "text"}) end
    local trailing=8
    if a.children then glyph(ui,b,"chevron-right",UDim2.new(1,-14,.5,0),{size=14});trailing=29
    elseif a.shortcut then
     trailing=math.min(82,math.max(36,#tostring(a.shortcut)*7+10))
     ui:_text(b,tostring(a.shortcut),{Position=UDim2.new(1,-trailing,0,0),Size=offset(trailing-5,28),TextXAlignment=Enum.TextXAlignment.Right,TextSize=12},"muted")
    end
    label.Position=offset(leading,0);label.Size=UDim2.new(1,-leading-trailing,1,0)
    if evaluate(a.disabled) then ui:_paint(label,"TextColor3","muted")
    elseif a.danger then
     ui.colors[label].TextColor3=nil;label.TextColor3=ui.theme=="Light" and Color3.fromRGB(164,26,40) or Color3.fromRGB(255,140,150)
    end
    b.Activated:Connect(function() self:Activate(i) end)
    b.MouseEnter:Connect(function() if not evaluate(a.disabled) then self.index=i;self:_highlight() end end)
    if self.index==0 and not evaluate(a.disabled) then self.index=i end
    y=y+30
   end
   self.rows[i]=r
  end
  self.contentHeight=math.max(28,y);self.scroll.CanvasPosition=Vector2.new(0,0);self:_position();self:_highlight()
  if ui._motionPopup then ui:_motionPopup(self) end
 end
 function NExisUI:ClosePopup(reason)
  if self.controlPopup then self.controlPopup:Close(reason) end
 end
 function NExisUI:OpenPopup(anchor,entries,options)
  assert(not self.unloaded and not self.releaseClosing and anchor and (anchor==self.root or anchor:IsDescendantOf(self.root)),"Invalid popup anchor")
  self:ClosePopup("replaced")
  options=options or {}
  local frame=self:_frame(self.root,{Name="NExisUIControlPopup",Active=true,ClipsDescendants=true,ZIndex=180},"panel")
  self:_stroke(frame)
  local scroll=self:_scroll(frame,{Position=offset(4,4),Size=UDim2.new(1,-8,1,-8),BackgroundTransparency=1,ScrollingDirection=Enum.ScrollingDirection.Y})
  local p=setmetatable({ui=self,anchor=anchor,frame=frame,scroll=scroll,options=options,rows={},stack={},connections={},index=0},Popup)
  self.controlPopup=p
  local function bind(signal,callback) table.insert(p.connections,signal:Connect(callback)) end
  bind(anchor.Destroying,function() p:Close("anchor-destroyed") end)
  local ancestor=anchor
  while ancestor and ancestor~=self.root do
   local item=ancestor
   if item:IsA("GuiObject") then bind(item:GetPropertyChangedSignal("Visible"),function() if not item.Visible then p:Close("anchor-hidden") end end) end
   ancestor=ancestor.Parent
  end
  bind(anchor:GetPropertyChangedSignal("AbsolutePosition"),function() p:_position() end)
  bind(anchor:GetPropertyChangedSignal("AbsoluteSize"),function() p:_position() end)
  bind(self.root:GetPropertyChangedSignal("AbsoluteSize"),function() p:_position() end)
  if not self.popupOutsideConnection then
   self.popupOutsideConnection=self:_connect(UIS.InputBegan,function(input)
    local popup=self.controlPopup
    if popup and (starts(input) or input.UserInputType==Enum.UserInputType.MouseButton2) then local at=pointer(input);if not inside(at,popup.frame) and not inside(at,popup.anchor) then popup:Close("outside") end end
   end)
  end
  p:SetEntries(entries);return p
 end
 local nav=NExisUI._navKey
 function NExisUI:_navKey(input,processed)
  local p=self.controlPopup
  if p and not self.modal and not self.commandDialog then
   local k=input.KeyCode
   if k==Enum.KeyCode.Escape then p:Close("escape");return true
   elseif k==Enum.KeyCode.Down then p:Move(1);return true
   elseif k==Enum.KeyCode.Up then p:Move(-1);return true
   elseif k==Enum.KeyCode.Return or k==Enum.KeyCode.KeypadEnter then p:Activate();return true
   elseif k==Enum.KeyCode.Right and p.rows[p.index] and p.rows[p.index].entry.children then p:Activate();return true
   elseif k==Enum.KeyCode.Left and #p.stack>0 then p:Back();return true end
  end
  return nav(self,input,processed)
 end
 local oldVisible=NExisUI.SetVisible
 function NExisUI:SetVisible(value)
  if not value then self:ClosePopup("hidden") end
  return oldVisible(self,value)
 end
 local oldSelectTab=NExisUI.SelectTab
 function NExisUI:SelectTab(tab)
  local target=type(tab)=="string" and self:GetTab(tab) or tab
  if target~=self.current then self:ClosePopup("tab-changed") end
  return oldSelectTab(self,tab)
 end
 local oldModal=NExisUI.Modal
 function NExisUI:Modal(...) self:ClosePopup("modal");return oldModal(self,...) end
 local oldPalette=NExisUI.OpenCommandPalette
 function NExisUI:OpenCommandPalette(...) self:ClosePopup("command-palette");return oldPalette(self,...) end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  self:ClosePopup("unload")
  local result=cleanup(self)
  if self.controlGlyphs then table.clear(self.controlGlyphs) end
  return result
 end
 local function selector(panel,text)
  local ui=panel.ui;local row=panel:_row(54)
  ui:_text(row,text,{Size=size(0,20)})
  local b,l=labelButton(ui,row,"",{Position=offset(0,23),Size=size(0,30)})
  ui:_stroke(b)
  local arrow=glyph(ui,b,"chevron-down",UDim2.new(1,-15,.5,0))
  l.TextXAlignment=Enum.TextXAlignment.Center;l.TextYAlignment=Enum.TextYAlignment.Center
  l:SetAttribute("NExisUIExpectedCenter",true)
  local function fitValue()
   local w=math.max(0,b.AbsoluteSize.X)
   local pad=math.min(30,math.floor(w/2))
   l.Position=offset(pad,0);l.Size=UDim2.new(1,-2*pad,1,0)
   arrow.frame.Visible=w>=36
  end
  b:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitValue);fitValue()
  return ui,row,b,l,arrow
 end
 local function attachSelector(c,ui,b,arrow,entries)
  function c:IsOpen() return self.popup~=nil and not self.popup.closed end
  function c:Close() if self:IsOpen() then self.popup:Close("closed") end;return self end
  function c:Open()
   if self.enabled==false or self:IsOpen() then return self end
   self.popup=ui:OpenPopup(b,entries(),{OnClose=function() self.popup=nil;arrow:Set("chevron-down") end})
   arrow:Set("chevron-up");return self
  end
  function c:SetEnabled(v)
   self.enabled=v~=false;b.AutoButtonColor=self.enabled;b.Selectable=self.enabled
   if not self.enabled then self:Close() end
   return self
  end
  b.Activated:Connect(function() if c:IsOpen() then c:Close() else c:Open() end end)
 end
 function Panel:Dropdown(text,options,default,callback)
  local ui,row,b,l,arrow=selector(self,text);options=options or {}
  local c={Button=b,Row=row,Label=l,enabled=true}
  function c:Get() return self.value end
  function c:Set(v,silent)
   if not table.find(options,v) then return self end
   local changed=self.value~=v;self.value=v;l.Text=tostring(v);self:Close()
   if changed and not silent then call(callback,v) end;return self
  end
  function c:SetOptions(values,silent)
   self:Close();options=values or {}
   if not table.find(options,self.value) then
    if options[1]~=nil then self:Set(options[1],silent)
    else self.value=nil;l.Text="Select..." end
   end
   return self
  end
  attachSelector(c,ui,b,arrow,function()
   local entries={};for _,v in ipairs(options) do
    table.insert(entries,{text=tostring(v),radio=true,checked=function() return c.value==v end,callback=function() c:Set(v) end})
   end;return entries
  end)
  l.Text="Select...";c:Set(table.find(options,default) and default or options[1],true)
  return c
 end
 function Panel:MultiSelect(text,options,defaults,callback)
  local ui,row,b,l,arrow=selector(self,text);options=options or {}
  local selected={};local c={Button=b,Row=row,Label=l,enabled=true}
  function c:Get() local result={};for _,v in ipairs(options) do if selected[v] then table.insert(result,v) end end;return result end
  local function refresh() l.Text=tostring(#c:Get()).." selected" end
  local function entries()
   local result={};for _,v in ipairs(options) do
    table.insert(result,{text=tostring(v),checked=function() return selected[v]==true end,keepOpen=true,onChange=function(on)
     selected[v]=on;refresh();call(callback,c:Get())
    end})
   end;return result
  end
  function c:Set(values,silent)
   table.clear(selected);for _,v in ipairs(values or {}) do if table.find(options,v) then selected[v]=true end end
   refresh();if self:IsOpen() then self.popup:SetEntries(entries()) end
   if not silent then call(callback,self:Get()) end;return self
  end
  function c:SetOptions(values,silent) local prior=self:Get();self:Close();options=values or {};return self:Set(prior,silent) end
  function c:SelectAll(silent) return self:Set(options,silent) end
  function c:Clear(silent) return self:Set({},silent) end
  attachSelector(c,ui,b,arrow,entries);c:Set(defaults,true);return c
 end
 function Panel:ComboBox(text,options,default,callback,config)
  config=config or {};options=options or {};local ui=self.ui;local row=self:_row(54)
  ui:_text(row,text,{Size=size(0,20)})
  local field=ui:_frame(row,{Position=offset(0,23),Size=size(0,30)},"field");local edge=ui:_stroke(field)
  local box=make("TextBox",{Position=offset(7,0),Size=UDim2.new(1,-41,1,0),Text="",PlaceholderText="Type or select",
   ClearTextOnFocus=false,Font=Enum.Font.BuilderSans,TextSize=14,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,BackgroundTransparency=1},field)
  ui:_paint(box,"TextColor3","text");ui:_paint(box,"PlaceholderColor3","muted")
  local b=ui:_button(field,"",{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=offset(30,30)},"field")
  local arrow=glyph(ui,b,"chevron-down",UDim2.fromScale(.5,.5))
  local function fitCombo()
   local w=math.max(0,field.AbsoluteSize.X)
   local pad=math.min(30,math.floor(w/2))
   box.Position=offset(pad,0);box.Size=UDim2.new(1,-2*pad,1,0)
   b.Size=offset(math.min(30,w),30);b.Visible=w>=36;b.Selectable=b.Visible
  end
  field.ClipsDescendants=true
  box:SetAttribute("NExisUIExpectedCenter",true)
  field:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCombo);fitCombo()
  local c={Box=box,Input=box,Button=b,Row=row,value="",enabled=true}
  local function entries(query)
   local result={};query=string.lower(query or "")
   for _,v in ipairs(options) do if query=="" or string.find(string.lower(tostring(v)),query,1,true) then
    table.insert(result,{text=tostring(v),callback=function() c:Set(v) end})
   end end;return result
  end
  function c:Get() return box.Text end
  function c:IsOpen() return self.popup~=nil and not self.popup.closed end
  function c:Close() if self:IsOpen() then self.popup:Close("closed") end;return self end
  function c:Set(v,silent)
   local value=tostring(v or "")
   if config.AllowCustom==false then
    local valid=false;for _,item in ipairs(options) do if tostring(item)==value then valid=true;break end end
    if not valid then value=self.value end
   end
   local changed=self.value~=value;self.value=value;self.setting=true;box.Text=value;self.setting=false
   if self:IsOpen() then self:Close() end
   if changed and not silent then call(callback,value) end;return self
  end
  function c:Open(query)
   if not self.enabled then return self end
   if self:IsOpen() then self.popup:SetEntries(entries(query));return self end
   self.popup=ui:OpenPopup(field,entries(query),{OnClose=function(reason)
    self.popup=nil;arrow:Set("chevron-down")
    if reason=="escape" then self.setting=true;box.Text=self.value;self.setting=false
    elseif reason=="outside" then self:Set(box.Text) end
   end});arrow:Set("chevron-up");return self
  end
  function c:SetOptions(values) self:Close();options=values or {};return self end
  function c:SetEnabled(v) self.enabled=v~=false;box.TextEditable=self.enabled;b.AutoButtonColor=self.enabled;if not self.enabled then self:Close() end;return self end
  box.Focused:Connect(function() ui:_paint(edge,"Color","accent");c:Open() end)
  box.FocusLost:Connect(function(enter) ui:_paint(edge,"Color","border");if enter or not c:IsOpen() then c:Set(box.Text) end end)
  box:GetPropertyChangedSignal("Text"):Connect(function() if not c.setting and c:IsOpen() then c:Open(box.Text) end end)
  b.Activated:Connect(function() if c:IsOpen() then c:Close();c:Set(box.Text) else c:Open() end end)
  c:Set(default or (config.AllowCustom==false and options[1]) or "",true);return c
 end
 function Panel:Checkbox(text,default,callback,config)
  config=config or {};local ui=self.ui;local row=self:_row(28)
  local b,l=labelButton(ui,row,text,{Size=size(0,28)});l.Position=offset(31,0);l.Size=UDim2.new(1,-35,1,0)
  local mark=checkGraphic(ui,b,UDim2.new(0,15,.5,0),false)
  local c={Button=b,Row=row,Indicator=mark.frame,enabled=true}
  function c:Get() return self.value end
  function c:Set(v,silent)
   local value=config.TriState and v=="mixed" and "mixed" or v==true
   local changed=self.value~=value;self.value=value;mark:Set(value)
   if changed and not silent then call(callback,value) end;return self
  end
  function c:SetEnabled(v) self.enabled=v~=false;b.AutoButtonColor=self.enabled;b.Selectable=self.enabled;ui:_paint(l,"TextColor3",self.enabled and "text" or "muted");return self end
  b.Activated:Connect(function() if c.enabled then
   if config.TriState then if c.value==false then c:Set(true) elseif c.value==true then c:Set("mixed") else c:Set(false) end
   else c:Set(not c.value) end
  end end)
  c:Set(default,true);return c
 end
 function Panel:RadioGroup(text,options,default,callback)
  local ui=self.ui;options=options or {};self:Label(text);local c={enabled=true};local rows={}
  function c:Get() return self.value end
  function c:Set(v,silent)
   if not table.find(options,v) then return self end
   local changed=self.value~=v;self.value=v
   for _,r in ipairs(rows) do r.mark:Set(r.value==v) end
   if changed and not silent then call(callback,v) end;return self
  end
  function c:SetEnabled(v) self.enabled=v~=false;for _,r in ipairs(rows) do r.button.AutoButtonColor=self.enabled;r.button.Selectable=self.enabled;ui:_paint(r.label,"TextColor3",self.enabled and "text" or "muted") end;return self end
  for _,v in ipairs(options) do
   local row=self:_row(28);local b,l=labelButton(ui,row,tostring(v),{Size=size(0,28)})
   l.Position=offset(31,0);l.Size=UDim2.new(1,-35,1,0)
   local mark=checkGraphic(ui,b,UDim2.new(0,15,.5,0),true);table.insert(rows,{value=v,button=b,label=l,mark=mark})
   b.Activated:Connect(function() if c.enabled then c:Set(v) end end)
  end
  c:Set(table.find(options,default) and default or options[1],true);return c
 end
 function Panel:SegmentedControl(text,options,default,callback)
  local ui=self.ui;options=options or {};local row=self:_row(54);ui:_text(row,text,{Size=size(0,20)})
  local c={Row=row,enabled=true};local buttons={};local n=math.max(1,#options)
  function c:Get() return self.value end
  function c:Set(v,silent)
   if not table.find(options,v) then return self end
   local changed=self.value~=v;self.value=v
   for _,item in ipairs(buttons) do ui:_paint(item.button,"BackgroundColor3",item.value==v and "accent" or "field");ui:_paint(item.button,"TextColor3",item.value==v and "ink" or "text") end
   if changed and not silent then call(callback,v) end;return self
  end
  function c:SetEnabled(v) self.enabled=v~=false;for _,item in ipairs(buttons) do item.button.AutoButtonColor=self.enabled;item.button.Selectable=self.enabled end;return self end
  for i,v in ipairs(options) do
   local b=ui:_button(row,tostring(v),{Position=UDim2.new((i-1)/n,0,0,23),Size=UDim2.new(1/n,-2,0,30)});ui:_stroke(b)
   table.insert(buttons,{value=v,button=b});b.Activated:Connect(function() if c.enabled then c:Set(v) end end)
  end
  local function fitSegments()
   local width=math.max(0,math.floor(row.AbsoluteSize.X));local cols=math.max(1,math.min(n,math.floor((width+4)/76)))
   local gap=math.min(4,width);local bw=math.max(0,math.floor((width-gap*(cols-1))/cols))
   for i,item in ipairs(buttons) do
    local b=item.button;local line=math.floor((i-1)/cols);local count=math.min(cols,#buttons-line*cols)
    local left=math.floor(math.max(0,width-count*bw-math.max(0,count-1)*gap)/2)
    b.ClipsDescendants=true;b.Position=offset(left+((i-1)%cols)*(bw+gap),23+line*34);b.Size=offset(bw,30)
   end
   row.Size=size(-5,23+math.max(1,math.ceil(#buttons/cols))*34-3)
  end
  row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSegments);fitSegments()
  c:Set(table.find(options,default) and default or options[1],true);return c
 end
 function Panel:Question(question,answer)
  local ui=self.ui;local row=self:_row(30);local open=false
  local b=labelButton(ui,row,question,{Size=size(0,29)})
  local g=glyph(ui,b,"chevron-right",UDim2.new(1,-15,.5,0))
  local a=ui:_text(row,answer,{Position=offset(4,34),Size=size(-8,0),AutomaticSize=Enum.AutomaticSize.Y,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,Visible=false},"muted")
  local function resize() row.Size=size(-5,open and (34+math.max(20,a.AbsoluteSize.Y)) or 30) end
  a:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
  b.Activated:Connect(function() open=not open;a.Visible=open;g:Set(open and "chevron-down" or "chevron-right");resize() end)
  return b
 end
 function Panel:TreeView(nodes,callback,options)
  options=options or {};local ui=self.ui;local expanded={};local rows={};local c={}
  local function flatten(items,depth)
   if depth>40 then return end
   for _,node in ipairs(items or {}) do table.insert(rows,{node=node,depth=depth});if node.children and expanded[node] then flatten(node.children,depth+1) end end
  end
  local function refresh() rows={};flatten(nodes,0);if c.list then c.list:SetItems(rows) end end
  refresh()
  c.list=self:VirtualList(rows,{height=options.height or 200,rowHeight=options.rowHeight,format=function() return "" end,
   onSelect=function(entry)
    local node=entry.node;c.selected=node
    if node.children then expanded[node]=not expanded[node];refresh()
    else refresh();call(callback,node) end
   end,render=function(entry,data)
    local node=data.node;local indent=math.min(data.depth,10)*12+10
    if not entry.treeLabel then
     entry.treeArrow=glyph(ui,entry.button,nil,offset(0,0),{size=14})
     entry.treeIcon=glyph(ui,entry.button,nil,offset(0,0),{size=15,required=false})
     entry.treeLabel=ui:_text(entry.button,"",{TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},"text")
    end
    entry.treeArrow.frame.Position=UDim2.new(0,indent,.5,0)
    entry.treeArrow:Set(node.children and (expanded[node] and "chevron-down" or "chevron-right") or nil)
    entry.treeIcon.frame.Position=UDim2.new(0,indent+19,.5,0);entry.treeIcon:Set(node.icon or (node.children and "folder" or "file-code"))
    local left=indent+(ui.iconSize or 16)+14
    entry.treeLabel.Position=offset(left,0);entry.treeLabel.Size=UDim2.new(1,-left-4,1,0);entry.treeLabel.Text=tostring(node.text or node.name or node.id or "")
    ui:_paint(entry.button,"BackgroundColor3",c.selected==node and "toolbar" or "field")
    ui:_paint(entry.treeLabel,"TextColor3",c.selected==node and "accent" or "text")
   end})
  function c:SetNodes(nextNodes) nodes=nextNodes or {};expanded={};self.selected=nil;refresh();return self end
  function c:SetExpanded(node,value) expanded[node]=value==true;refresh();return self end
  function c:IsExpanded(node) return expanded[node]==true end
  function c:GetSelected() return self.selected end
  return c
 end
 function NExisUI:OpenContextMenu(target,actions,position,options)
  options=options or {};local cfg={Width=options.Width or 230,MaxHeight=options.MaxHeight,OnClose=options.OnClose}
  if position then cfg.Position=position-self.root.AbsolutePosition end
  return self:OpenPopup(target,actions,cfg)
 end
 function NExisUI:ContextMenu(target,actions,options)
  local ui=self;self.contextMenus=self.contextMenus or {}
  local prior=self.contextMenus[target];if prior and prior.Destroy then prior:Destroy() end
  local h={};local connections={}
  function h:Close() if self.popup then self.popup:Close("closed");self.popup=nil end end
  function h:Open(position) self:Close();self.popup=ui:OpenContextMenu(target,actions,position,options);return self.popup end
  function h:Destroy() self:Close();for _,c in ipairs(connections) do c:Disconnect() end;table.clear(connections);if ui.contextMenus[target]==self then ui.contextMenus[target]=nil end end
  h.close=function() h:Close() end
  h.inside=function(p) return h.popup and not h.popup.closed and inside(p,h.popup.frame) or false end
  table.insert(connections,target.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton2 then h:Open(pointer(input)) end end))
  table.insert(connections,target.Destroying:Connect(function() h:Destroy() end))
  self.contextMenus[target]=h;return h.close,h
 end
 function Panel:ContextMenu(target,actions,options) return self.ui:ContextMenu(target,actions,options) end
 function Panel:MenuButton(text,actions,icon)
  local ui=self.ui;local row=self:_row(30)
  local b,l=labelButton(ui,row,text,{Size=size(0,30)})
  local arrow=glyph(ui,b,"chevron-down",UDim2.new(1,-15,.5,0))
  if icon then glyph(ui,b,icon,UDim2.new(0,15,.5,0),{required=false});l.Position=offset(30,0);l.Size=UDim2.new(1,-56,1,0) end
  local popup
  b.Activated:Connect(function()
   if popup and not popup.closed then popup:Close("closed");return end
   popup=ui:OpenContextMenu(b,actions,nil,{OnClose=function() arrow:Set("chevron-down");popup=nil end});arrow:Set("chevron-up")
  end)
  return b
 end
 local oldCapabilities=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities()
  local f=oldCapabilities(self);f.GraphicalControls=true;f.ControlPopups=true;f.Checkbox=true;f.RadioGroup=true;f.SegmentedControl=true;return f
 end
 local oldSupports=NExisUI.Supports
 function NExisUI:Supports(feature) return self:GetCapabilities()[feature]==true or oldSupports(self,feature) end
end

-- v2.2.0: native window actions and overflow-aware tab navigation.
do
 NExisUI.VERSION="2.2.0"
 local textService
 pcall(function() textService=game:GetService("TextService") end)
 local function textWidth(button,text)
  if textService then
   local ok,v=pcall(function() return textService:GetTextSize(text,button.TextSize,button.Font,Vector2.new(10000,1000)).X end)
   if ok and type(v)=="number" and v>0 then return math.ceil(v) end
  end
  return math.ceil(#text*button.TextSize*.6)
 end
 local function tabWidth(ui,tab)
  local icon=ui.iconsEnabled~=false and tab.icon and ui:ResolveIcon(tab.icon)
  local base=icon and ((ui.iconSize or 16)+26) or 20
  if tab.isGroup then base=2*math.max(27,icon and (ui.iconSize or 16)+14 or 9)+5 end
  return math.max(65,textWidth(tab.button,navLabel(tab))+base)
 end
 function NExisUI:_syncWindowControls()
  if not self.maximizeButton or self.unloaded then return end
  self.maximizeButton.Text=self.maximized and "Restore" or "Maximize"
  self:BindIcon(self.maximizeButton,self.maximized and "minimize-2" or "maximize-2",{only=true})
  self.resizeGrip.Visible=not self.maximized
  self.resizeGrip.Selectable=not self.maximized
 end
 function NExisUI:IsMaximized() return self.maximized~=nil end
 function NExisUI:Minimize()
  if self.unloaded then return false end
  self:SetVisible(false);return true
 end
 function NExisUI:Maximize()
  if self.unloaded then return false end
  if not self.visible then self:SetVisible(true) end
  if not self.maximized then return self:ToggleMaximized() end
  return true
 end
 function NExisUI:RestoreWindow()
  if self.unloaded then return false end
  if self.maximized then self:ToggleMaximized() end
  if not self.visible then self:SetVisible(true) end
  return true
 end
 function NExisUI:Close()
  if self.unloaded then return false end
  local manager,id=self.manager,self.windowId
  local ok=self:Unload()
  if ok and manager then manager:_removed(id,self) end
  return ok
 end
 local priorFit=NExisUI._fit
 function NExisUI:_fit(...)
  local result=priorFit(self,...)
  self:_syncWindowControls()
  return result
 end
 local priorToggle=NExisUI.ToggleMaximized
 function NExisUI:ToggleMaximized(...)
  if self.unloaded then return false end
  self:_cancelGesture()
  self:ClosePopup("window-resized")
  local result=priorToggle(self,...)
  self:_syncWindowControls();return result
 end
 local priorPosition=NExisUI.SetWindowPosition
 function NExisUI:SetWindowPosition(...)
  local result=priorPosition(self,...);self:_syncWindowControls();return result
 end
 local priorApply=NExisUI.ApplyLayout
 function NExisUI:ApplyLayout(...)
  local ok,err=priorApply(self,...);self:_syncWindowControls();return ok,err
 end
 -- A bounded tab bar never displays a partially visible tab. Overflow is listed
 -- in an asset-arrow menu; the selected tab is prioritized if it fits.
 -- Measure both groups before reserving space. Pinned tabs retain their
 -- ordering and overflow menu, but no longer anchor to the far right.
 local function measureTopGroup(ui,pinned)
  local group,total={},0
  for _,t in ipairs(navigationRoots(ui)) do
   if (t.pinned==true)==pinned then
    local w=tabWidth(ui,t)
    t.button.Size=offset(w,ui.appearance.tabHeight)
    if not t.isGroup and not t.button:GetAttribute("NExisUICenterContent") then
     t.button:SetAttribute("NExisUICenterContent",true)
     local entry=ui.iconBindings and ui.iconBindings[t.button]
     if entry then ui:_renderIconBinding(t.button,entry) end
    end
    total=total+w+(#group>0 and 4 or 0);table.insert(group,t)
   end
  end
  return group,total
 end
 local function chooseTabs(ui,group,available)
  local picked={};local used=0;local count=0
  local function pick(t)
   local nextWidth=tabWidth(ui,t)+(count>0 and 4 or 0)
   if used+nextWidth<=available then picked[t]=true;used=used+nextWidth;count=count+1 end
  end
  for _,t in ipairs(group) do if navActive(ui,t) then pick(t);break end end
  for _,t in ipairs(group) do if not navActive(ui,t) then pick(t) end end
  return picked,used
 end
 local function layoutTopGroup(ui,scroll,overflow,pinned,group,total,width)
  local needsMenu=#group>0 and total>math.max(0,width-8)
  local reserve=needsMenu and math.min(34,width) or 0
  local menuW=math.min(30,reserve)
  local chosen,used=nil,total
  if needsMenu then chosen,used=chooseTabs(ui,group,math.max(0,width-reserve-8)) end
  local occupied=#group>0 and math.min(width,used+8+reserve) or 0
  local original=scroll.Size
  scroll.Size=UDim2.new(0,math.max(0,occupied-reserve),original.Y.Scale,original.Y.Offset)
  overflow.Size=offset(menuW,ui.appearance.tabHeight)
  overflow.Visible=needsMenu and menuW>0
  scroll.ScrollingEnabled=false
  scroll.CanvasPosition=Vector2.new(0,0);scroll.CanvasSize=offset(0,0)
  for _,t in ipairs(group) do
   t.button.Visible=not needsMenu or chosen[t]==true
   t.button.Selectable=t.button.Visible
  end
  local active=ui.current and (ui.current.navGroup or ui.current)
  local hiddenActive=needsMenu and active and (active.pinned==true)==pinned and not chosen[active]
  ui:_paint(overflow,"BackgroundColor3",hiddenActive and "accent" or "field")
  ui:_paint(overflow,"TextColor3",hiddenActive and "ink" or "text")
  return occupied,menuW
 end
 local function layoutCenteredTop(ui)
  local w=ui.main.AbsoluteSize.X
  if w<=1 then w=ui.requestedSize.X end
  local p=ui.tabList.Position
  local margin=math.clamp(w*p.X.Scale+p.X.Offset,0,w/2)
  local available=math.max(0,w-2*margin)
  local regular,rTotal=measureTopGroup(ui,false)
  local pinned,pTotal=measureTopGroup(ui,true)
  local rNeed=#regular>0 and rTotal+8 or 0
  local pNeed=#pinned>0 and pTotal+8 or 0
  local gap=rNeed>0 and pNeed>0 and math.min(4,available) or 0
  local budget=math.max(0,available-gap)
  local rw,pw=rNeed,pNeed
  if rw+pw>budget then
   if rNeed==0 then rw,pw=0,budget
   elseif pNeed==0 then rw,pw=budget,0
   else
    pw=math.min(pNeed,math.floor(budget*.40))
    rw=math.min(rNeed,budget-pw)
    pw=math.min(pNeed,budget-rw)
   end
  end
  local rUsed,rMenu=layoutTopGroup(ui,ui.tabList,ui.navigationOverflow,false,regular,rTotal,rw)
  local pUsed,pMenu=layoutTopGroup(ui,ui.pinnedList,ui.pinnedOverflow,true,pinned,pTotal,pw)
  if rUsed==0 or pUsed==0 then gap=0 end
  -- Center the occupied strip, not its allocation. This also removes the
  -- blank space beside an overflow menu when the last full tab cannot fit.
  local x=margin+math.floor(math.max(0,available-rUsed-pUsed-gap)/2)
  local function place(scroll,menu,left,occupied,menuWidth)
   local q=scroll.Position
   scroll.Position=UDim2.new(0,left,q.Y.Scale,q.Y.Offset)
   menu.Position=UDim2.new(0,left+occupied-menuWidth,q.Y.Scale,q.Y.Offset+4)
  end
  place(ui.tabList,ui.navigationOverflow,x,rUsed,rMenu)
  place(ui.pinnedList,ui.pinnedOverflow,x+rUsed+gap,pUsed,pMenu)
 end
 local priorCanvas=NExisUI._updateNavCanvas
 function NExisUI:_updateNavCanvas(scroll,strip)
  if self.navigationOverflow and self.appearance and self.appearance.navigation=="Top" then
   scroll.CanvasSize=offset(0,0);return
  end
  return priorCanvas(self,scroll,strip)
 end
 local priorChrome=NExisUI._applyChrome
 function NExisUI:_applyChrome()
  if self.unloaded or self.applyingWindowChrome then return end
  self.applyingWindowChrome=true
  priorChrome(self)
  if self.maximizeButton and self.appearance and self.pinnedList then
   local a=self.appearance
   local y=a.header=="Profile" and 20 or 4
   local controls={self.lockButton,self.hideButton,self.maximizeButton,self.closeButton}
   for i,b in ipairs(controls) do
    b.Position=UDim2.new(1,-(5-i)*34,0,y);b.Size=offset(32,30)
   end
   local titleX=self.titleBar.Position.X.Offset
   self.titleBar.Size=UDim2.new(1,-140-titleX,0,a.header=="Profile" and 32 or 38)
   self.profileSubtitle.Size=UDim2.new(1,-150-titleX,0,18)
   if a.navigation=="Top" then
    layoutCenteredTop(self)
   else
    self.navigationOverflow.Visible=false;self.pinnedOverflow.Visible=false
    self.tabList.ScrollingEnabled=true;self.pinnedList.ScrollingEnabled=true
    for _,t in ipairs(navigationRoots(self)) do
     t.button.Visible=true;t.button.Selectable=true
     if not t.isGroup and t.button:GetAttribute("NExisUICenterContent") then
      t.button:SetAttribute("NExisUICenterContent",false)
      local entry=self.iconBindings and self.iconBindings[t.button]
      if entry then self:_renderIconBinding(t.button,entry) end
     end
     if t.isGroup then for _,child in ipairs(t.children) do
      if child.navRow and not child.destroyed then child.navRow.Visible=t.expanded;child.button.Visible=t.expanded;child.button.Selectable=t.expanded end
     end end
    end
   end
  end
  self.applyingWindowChrome=false
 end
 local priorSelect=NExisUI.SelectTab
 function NExisUI:SelectTab(tab)
  local ok=priorSelect(self,tab)
  if ok and self.navigationOverflow then self:_applyChrome() end
  return ok
 end
 local priorFont=NExisUI.SetFontScale
 function NExisUI:SetFontScale(scale)
  local result=priorFont(self,scale)
  if self.navigationOverflow then self:_applyChrome() end
  return result
 end
 local function overflowButton(ui,name,pinned)
  local b=ui:_button(ui.main,"More tabs",{Name=name,Size=offset(30,28),Visible=false})
  ui:BindIcon(b,"chevron-down",{only=true})
  b.Activated:Connect(function()
   if ui.controlPopup and ui.controlPopup.anchor==b then ui:ClosePopup("closed");return end
   local items={}
   local function leaf(t)
    return {text=navLabel(t),icon=t.icon,radio=true,checked=function() return ui.current==t end,
      callback=function() ui:SelectTab(t) end}
   end
   for _,tab in ipairs(navigationRoots(ui)) do
    if (tab.pinned==true)==pinned then
     if tab.isGroup then
      local children={};for _,child in ipairs(tab.children) do table.insert(children,leaf(child)) end
      table.insert(items,{text=tab.name,icon=tab.icon,children=children})
     else table.insert(items,leaf(tab)) end
    end
   end
   ui:OpenPopup(b,items,{Width=math.max(200,math.min(340,ui.main.AbsoluteSize.X-12)),MaxHeight=320})
  end)
  return b
 end
 local priorNew=NExisUI.new
 function NExisUI.new(options)
  local ui=priorNew(options)
  if ui.unloaded then return ui end
  local bar=ui.titleBar.Parent
  ui.maximizeButton=ui:_button(bar,"Maximize",{Name="NExisUIMaximize",Size=offset(32,30)})
  ui.closeButton=ui:_button(bar,"Close",{Name="NExisUIClose",Size=offset(32,30)})
  ui:BindIcon(ui.closeButton,"x",{only=true})
  ui.maximizeButton.Activated:Connect(function() ui:ToggleMaximized() end)
  ui.closeButton.Activated:Connect(function() ui:Close() end)
  ui.navigationOverflow=overflowButton(ui,"NExisUINavOverflow",false)
  ui.pinnedOverflow=overflowButton(ui,"NExisUIPinnedOverflow",true)
  ui:_syncWindowControls()
  ui:_applyChrome()
  return ui
 end
end

-- v2.3.0: NExisUI branding, adaptive text tooltips and the user's startup presenter.
do
 NExisUI.VERSION="2.3.0"
 local textService,tooltipGuiService
 pcall(function() textService=game:GetService("TextService") end)
 pcall(function() tooltipGuiService=game:GetService("GuiService") end)
 local function textKind(obj)
  return obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")
 end
 local function measure(obj,text,width)
  local fs=obj.TextSize or 14
  if textService then
   local ok,result=pcall(function() return textService:GetTextSize(text,fs,obj.Font,Vector2.new(width or 100000,100000)) end)
   if ok and result then return result.X,result.Y end
  end
  local w=math.max(1,#text*fs*.55)
  local lines=width and math.max(1,math.ceil(w/math.max(1,width))) or 1
  return width and math.min(w,width) or w,math.ceil(fs*1.25*lines)
 end
 local function visibleRect(ui,obj)
  if not obj.Parent or not obj:IsDescendantOf(ui.root) or ui.gui.Enabled==false then return end
  local p,s=obj.AbsolutePosition,obj.AbsoluteSize
  local x,y,x2,y2=p.X,p.Y,p.X+s.X,p.Y+s.Y
  local at=obj
  while at and at~=ui.gui do
   if at:IsA("GuiObject") then
    if not at.Visible then return end
    if at~=obj and (at.ClipsDescendants or at:IsA("ScrollingFrame") or at==ui.root) then
     local ap,as=at.AbsolutePosition,at.AbsoluteSize
     x=math.max(x,ap.X);y=math.max(y,ap.Y);x2=math.min(x2,ap.X+as.X);y2=math.min(y2,ap.Y+as.Y)
    end
   end
   at=at.Parent
  end
  if x2<=x or y2<=y then return end
  return x,y,x2-x,y2-y
 end
 local function textToShow(obj)
  if obj:IsA("TextBox") then
   if obj.Text~="" or UIS:GetFocusedTextBox()==obj then return nil end
   return obj.PlaceholderText
  end
  if not textKind(obj) or (obj.TextTransparency or 0)>=1 then return nil end
  if obj.RichText and obj.ContentText and obj.ContentText~="" then return obj.ContentText end
  return obj.Text
 end
 local function isTruncated(obj,text,visibleWidth,visibleHeight)
  if not text or text=="" then return false end
  local pad=obj:FindFirstChildOfClass("UIPadding")
  local full=obj.AbsoluteSize
  local w,h=math.min(full.X,visibleWidth),math.min(full.Y,visibleHeight)
  if pad then
   w=w-pad.PaddingLeft.Offset-pad.PaddingRight.Offset-(pad.PaddingLeft.Scale+pad.PaddingRight.Scale)*full.X
   h=h-pad.PaddingTop.Offset-pad.PaddingBottom.Offset-(pad.PaddingTop.Scale+pad.PaddingBottom.Scale)*full.Y
  end
  -- TextFits covers native wrapping/scaling; full-string measurement catches text
  -- whose rendered TextBounds already include the engine's ellipsis.
  if obj.TextFits==false then return true end
  if obj.TextScaled then return false end
  local tw,th=measure(obj,text,obj.TextWrapped and math.max(1,w) or nil)
  return tw>math.max(0,w)+1 or th>math.max(0,h)+1
 end
 local function settings(ui)
  if not ui.tooltipOptions then ui.tooltipOptions={Enabled=true,Delay=.35,MaxWidth=420} end
  local cfg=ui.tooltipOptions
  if cfg.OffsetX==nil then cfg.OffsetX=14 end
  if cfg.OffsetY==nil then cfg.OffsetY=18 end
  return cfg
 end
 function NExisUI:GetTooltipOptions() return copyDict(settings(self)) end
 function NExisUI:SetTooltipOptions(options)
  if type(options)~="table" then return false end
  local cfg=settings(self)
  if options.Enabled~=nil then cfg.Enabled=options.Enabled~=false end
  if options.Delay~=nil then cfg.Delay=bounded(options.Delay,.35,0,3) end
  if options.MaxWidth~=nil then cfg.MaxWidth=bounded(options.MaxWidth,420,100,800) end
  if options.OffsetX~=nil then cfg.OffsetX=bounded(options.OffsetX,14,6,48) end
  if options.OffsetY~=nil then cfg.OffsetY=bounded(options.OffsetY,18,6,48) end
  self:HideTooltip();return true
 end
 function NExisUI:SetTextTooltips(enabled) self:SetTooltipOptions({Enabled=enabled==true});return self end
 function NExisUI:HideTooltip()
  if self.tooltipCursorClock then self.tooltipCursorClock:Disconnect();self.tooltipCursorClock=nil end
  if self.tooltipFrame and self.tooltipFrame.Parent then discard(self,self.tooltipFrame) end
  self.tooltipFrame=nil;self.tooltipTarget=nil;self.tooltipText=nil;self.tooltipViewport=nil
  self.tooltipCandidate=nil;self.tooltipAge=0
 end
 local function removeWatch(ui,obj)
  local rec=ui.tooltipRecords and ui.tooltipRecords[obj]
  if not rec then return end
  ui.tooltipRecords[obj]=nil
  if ui.tooltipHovered then ui.tooltipHovered[obj]=nil end
  for _,c in ipairs(rec.connections) do c:Disconnect() end
  if ui.tooltipTarget==obj or ui.tooltipCandidate==obj then ui:HideTooltip() end
 end
 function NExisUI:_watchTooltip(obj,explicit)
  if self.unloaded or self.releaseClosing or self.tooltipBuilding or not obj or not obj:IsA("GuiObject") then return end
  if not explicit and not textKind(obj) then return end
  self.tooltipRecords=self.tooltipRecords or {};self.tooltipHovered=self.tooltipHovered or {}
  local rec=self.tooltipRecords[obj]
  if rec then return rec end
  rec={connections={}}
  self.tooltipRecords[obj]=rec
  local function bind(signal,fn) table.insert(rec.connections,signal:Connect(fn)) end
  local function enter()
   self.tooltipSerial=(self.tooltipSerial or 0)+1;rec.order=self.tooltipSerial
   self.tooltipHovered[obj]=rec
  end
  local function leave()
   self.tooltipHovered[obj]=nil
   if self.tooltipCandidate==obj or self.tooltipTarget==obj then self:HideTooltip() end
  end
  bind(obj.MouseEnter,enter);bind(obj.MouseLeave,leave)
  bind(obj.Destroying,function() removeWatch(self,obj) end)
  if obj.AncestryChanged then
   bind(obj.AncestryChanged,function() if self.root and not obj:IsDescendantOf(self.root) then removeWatch(self,obj) end end)
  end
  return rec
 end
 -- Retain the existing public Tooltip API for explicit tooltips on any control.
 function NExisUI:Tooltip(target,text)
  assert(target and target:IsDescendantOf(self.root),"Tooltip target outside NExisUI")
  local rec=self:_watchTooltip(target,true)
  if rec then rec.explicit=text end
  return function()
   if self.tooltipHovered then self.tooltipHovered[target]=nil end
   if self.tooltipTarget==target or self.tooltipCandidate==target then self:HideTooltip() end
  end
 end
 function NExisUI:SetTextTooltip(target,enabled)
  assert(target and target:IsDescendantOf(self.root),"Tooltip target outside NExisUI")
  local rec=self:_watchTooltip(target,true)
  if rec then rec.disabled=enabled==false end
  if not enabled and self.tooltipTarget==target then self:HideTooltip() end
  return self
 end
 local function depth(obj)
  local n=0;while obj do n=n+1;obj=obj.Parent end;return n
 end
 function NExisUI:_findTooltip()
  local best,bestText,bestDepth,bestOrder,bestExplicit
  local cfg=settings(self)
  for obj,rec in pairs(self.tooltipHovered or {}) do
   local _,_,w,h=visibleRect(self,obj)
   local allowed=w~=nil and not rec.disabled
   if self.modal and not obj:IsDescendantOf(self.modal) then allowed=false end
   if self.commandDialog and self.commandDialog.frame and not obj:IsDescendantOf(self.commandDialog.frame) then allowed=false end
   if self.controlPopup and not obj:IsDescendantOf(self.controlPopup.frame) and obj~=self.controlPopup.anchor then allowed=false end
   if allowed then
    local value
    local explicit=rec.explicit~=nil
    if explicit then
     if type(rec.explicit)=="function" then local ok,result=pcall(rec.explicit);if ok then value=result end else value=rec.explicit end
     if value~=nil then value=tostring(value) end
    elseif cfg.Enabled then
     local text=textToShow(obj)
     if text and isTruncated(obj,text,w,h) then value=text end
    end
    if value and value~="" then
     local d=depth(obj);local order=rec.order or 0
     if not best or (explicit and not bestExplicit) or (explicit==bestExplicit and (d>bestDepth or (d==bestDepth and order>bestOrder))) then
      best,bestText,bestDepth,bestOrder,bestExplicit=obj,value,d,order,explicit
     end
    end
   end
  end
  return best,bestText
 end
 -- UIS:GetMouseLocation is in full-screen pixels. AbsolutePosition is in
 -- CoreUISafeInsets coordinates, so convert to that space before root-local placement.
 local function tooltipPointer(ui)
  if UIS.MouseEnabled==false then return nil end
  local ok,p=pcall(function() return UIS:GetMouseLocation() end)
  if not ok or not p or not finite(p.X,nil) or not finite(p.Y,nil) then return nil end
  local insetX,insetY=0,0
  if tooltipGuiService then
   local valid,topLeft=pcall(function() return tooltipGuiService:GetGuiInset() end)
   if valid and topLeft then insetX=finite(topLeft.X,0);insetY=finite(topLeft.Y,0) end
  end
  return p.X-insetX,p.Y-insetY
 end
 local function positionTip(ui)
  local target,frame=ui.tooltipTarget,ui.tooltipFrame
  if not target or not frame or not frame.Parent then ui:HideTooltip();return end
  local x,y,w,h=visibleRect(ui,target)
  if not x then ui:HideTooltip();return end
  local v=ui.root.AbsoluteSize;local origin=ui.root.AbsolutePosition
  if v.X<24 or v.Y<24 then ui:HideTooltip();return end
  local tw,th=frame.Size.X.Offset,frame.Size.Y.Offset
  local cfg=settings(ui)
  local px,py=tooltipPointer(ui)
  -- A non-mouse device retains target-relative tooltips.
  if not px then px=x+w*.5;py=y+h end
  px=px-origin.X;py=py-origin.Y
  local left,top=px+cfg.OffsetX,py+cfg.OffsetY
  if left+tw>v.X-4 then left=px-tw-cfg.OffsetX end
  if top+th>v.Y-4 then top=py-th-cfg.OffsetY end
  left=math.floor(math.clamp(left,4,math.max(4,v.X-tw-4)))
  top=math.floor(math.clamp(top,4,math.max(4,v.Y-th-4)))
  local previous=frame.Position
  if previous.X.Offset~=left or previous.Y.Offset~=top or previous.X.Scale~=0 or previous.Y.Scale~=0 then
   frame.Position=offset(left,top)
  end
 end
 function NExisUI:_showTextTooltip(obj,text)
  self:HideTooltip()
  local cfg=settings(self);local v=self.root.AbsoluteSize
  if v.X<24 or v.Y<24 then return end
  self.tooltipBuilding=true
  local frame=self:_frame(self.root,{Name="NExisUITextTooltip",Size=offset(100,30),ZIndex=250,Active=false,Selectable=false,ClipsDescendants=true},"toolbar")
  pcall(function() frame.Interactable=false end)
  self:_stroke(frame)
  local label=self:_text(frame,text,{Name="TooltipText",Position=offset(9,7),Size=UDim2.new(1,-18,1,-14),
   TextWrapped=true,TextTruncate=Enum.TextTruncate.None,TextYAlignment=Enum.TextYAlignment.Top,Active=false,Selectable=false},"text")
  pcall(function() label.Interactable=false end)
  self.tooltipBuilding=false
  local naturalW=measure(label,text)
  local width=math.min(math.max(1,v.X-8),cfg.MaxWidth,math.max(48,naturalW+18))
  local _,height=measure(label,text,math.max(1,width-18))
  frame.Size=offset(width,math.min(math.max(1,v.Y-8),math.max(28,height+14)))
  self.tooltipFrame=frame;self.tooltipTarget=obj;self.tooltipText=text;self.tooltipViewport=Vector2.new(v.X,v.Y)
  self.tooltipCandidate=obj;self.tooltipAge=cfg.Delay
  positionTip(self)
  -- Follow the pointer every rendered frame only while a tooltip exists.
  if self.tooltipFrame==frame and frame.Parent then
   self.tooltipCursorClock=RunService.RenderStepped:Connect(function() positionTip(self) end)
  end
 end
 function NExisUI:_stepTextTooltips(dt)
  if self.unloaded or self.releaseClosing then return end
  -- No full GUI traversal; only the small set of currently hovered targets.
  local obj,text=self:_findTooltip()
  if not obj then if self.tooltipCandidate or self.tooltipFrame then self:HideTooltip() end;return end
  if self.tooltipTarget==obj and self.tooltipFrame and self.tooltipFrame.Parent then
   local v=self.root.AbsoluteSize;local prior=self.tooltipViewport
   if self.tooltipText~=text or not prior or prior.X~=v.X or prior.Y~=v.Y then self:_showTextTooltip(obj,text) else positionTip(self) end
   return
  end
  if self.tooltipFrame then self:HideTooltip() end
  if self.tooltipCandidate~=obj then self.tooltipCandidate=obj;self.tooltipAge=0 end
  self.tooltipAge=(self.tooltipAge or 0)+math.max(0,dt or 0)
  if self.tooltipAge>=settings(self).Delay then self:_showTextTooltip(obj,text) end
 end
 local oldPaint=NExisUI._paint
 function NExisUI:_paint(obj,property,token)
  oldPaint(self,obj,property,token)
  if (property=="TextColor3" or property=="PlaceholderColor3") and textKind(obj) and self.root then self:_watchTooltip(obj) end
 end
 local oldNative=NExisUI.CreateNative
 function NExisUI:CreateNative(...)
  local obj=oldNative(self,...);if textKind(obj) then self:_watchTooltip(obj) end;return obj
 end
 local oldIcon=NExisUI._renderIconBinding
 function NExisUI:_renderIconBinding(button,entry)
  oldIcon(self,button,entry)
  if entry.label then self:_watchTooltip(entry.label) end
 end
 local oldOpen=NExisUI.OpenPopup
 function NExisUI:OpenPopup(...) self:HideTooltip();return oldOpen(self,...) end
 local oldVisible=NExisUI.SetVisible
 function NExisUI:SetVisible(value)
  if not value then self:HideTooltip();if self.tooltipHovered then table.clear(self.tooltipHovered) end end
  return oldVisible(self,value)
 end
 local oldTab=NExisUI.SelectTab
 function NExisUI:SelectTab(tab)
  if (type(tab)=="string" and self:GetTab(tab) or tab)~=self.current then self:HideTooltip();if self.tooltipHovered then table.clear(self.tooltipHovered) end end
  return oldTab(self,tab)
 end
 local oldCleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  self:HideTooltip()
  local records={};for obj in pairs(self.tooltipRecords or {}) do table.insert(records,obj) end
  for _,obj in ipairs(records) do removeWatch(self,obj) end
  return oldCleanup(self)
 end
 local oldAppearance=Panel.AppearanceControls
 function Panel:AppearanceControls(options)
  local result=oldAppearance(self,options)
  result.textTooltips=self:Toggle("Automatic text tooltips",settings(self.ui).Enabled,function(v) self.ui:SetTextTooltips(v) end)
  return result
 end

 -- The exact supplied 340x100, 3x10, 20 FPS sprite animation.
 -- Once per module/client session: a second window waits for the first presenter.
 local presenterState="idle"
 local presenterImage="rbxassetid://139042195589231"
 function NExisUI.PlayIntro(options)
  options=options or {}
  if options.enabled==false then return false,"disabled" end
  if presenterState=="done" then return false,"already played" end
  if presenterState=="running" then
   while presenterState=="running" do task.wait() end
   return false,"already played"
  end
  presenterState="running"
  local gui,connection
  local tweens={}
  local ok,err=pcall(function()
   local player=Players.LocalPlayer
   if not player then error("Local player unavailable") end
   local playerGui=Runtime.Parent(options,player)
   local tweenService=game:GetService("TweenService")
   local contentProvider=game:GetService("ContentProvider")
   local image=presenterImage
   local ready,success=false,false
   task.spawn(function()
    local assetSuccess=true
    local loaded=pcall(function()
     contentProvider:PreloadAsync({image},function(_,status) if status~=Enum.AssetFetchStatus.Success then assetSuccess=false end end)
    end)
    success=loaded and assetSuccess;ready=true
   end)
   local deadline=os.clock()+3
   while not ready and os.clock()<deadline do task.wait(.05) end
   if not ready or not success then error("Presenter asset unavailable") end
   local old=playerGui:FindFirstChild("NExisUI_Presenter")
   if old then old:Destroy() end
   gui=make("ScreenGui",{Name="NExisUI_Presenter",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=1000},nil)
   local mounted=pcall(function() gui.Parent=playerGui end)
   if not mounted then gui.Parent=player:WaitForChild("PlayerGui") end
   Runtime.Protect(gui,options)
   local camera=workspace and workspace.CurrentCamera
   local viewport=camera and camera.ViewportSize
   local scale=viewport and math.min(1,viewport.X*.9/340) or 1
   local container=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.3),
    Size=offset(340*scale,100*scale),BackgroundTransparency=1},gui)
   local function tween(obj,duration,direction,props,delay)
    local t=tweenService:Create(obj,TweenInfo.new(duration,Enum.EasingStyle.Exponential,direction,0,false,delay or 0),props)
    table.insert(tweens,t);t:Play()
   end
   local slices={};local acc=0
   for i=1,6 do
    local height=16+(i<=4 and 1 or 0)
    local sy=acc/100;local side=i%2==0 and 90 or -90
    local img=make("ImageLabel",{BackgroundTransparency=1,Image=image,ImageRectSize=Vector2.new(340,height),
     ImageRectOffset=Vector2.new(0,acc),Size=UDim2.fromScale(1,height/100),Position=UDim2.new(0,side,sy,0),ImageTransparency=1},container)
    slices[i]={img=img,side=side,y=sy,offsetY=acc};acc=acc+height
    tween(img,.5,Enum.EasingDirection.Out,{Position=UDim2.fromScale(0,sy),ImageTransparency=0},i*.02)
   end
   local start=os.clock();local last=-1
   connection=RunService.RenderStepped:Connect(function()
    if not gui or not gui.Parent then return end
    local frame=math.floor((os.clock()-start)*20)%30
    if frame==last then return end;last=frame
    local x=(frame%3)*340;local y=math.floor(frame/3)*100
    for _,slice in ipairs(slices) do slice.img.ImageRectOffset=Vector2.new(x,y+slice.offsetY) end
   end)
   task.wait(.5+6*.02+1.2)
   if gui.Parent then
    for _,slice in ipairs(slices) do
     tween(slice.img,.3,Enum.EasingDirection.In,{Position=UDim2.new(0,-slice.side,slice.y,0),ImageTransparency=1})
    end
    task.wait(.35)
   end
  end)
  if connection then connection:Disconnect() end
  for _,t in ipairs(tweens) do pcall(function() t:Cancel() end) end
  if gui and gui.Parent then gui:Destroy() end
  presenterState="done"
  if not ok then return false,tostring(err) end
  return true
 end
 local oldNew=NExisUI.new
 function NExisUI.new(options)
  options=options or {}
  if options.intro~=false then NExisUI.PlayIntro({parent=options.parent,isolatedGui=options.isolatedGui,protectGui=options.protectGui}) end
  local ui=oldNew(options)
  if ui.unloaded then return ui end
  if type(options.tooltips)=="table" then ui:SetTooltipOptions(options.tooltips)
  elseif options.tooltips==false then ui:SetTextTooltips(false) end
  for _,obj in ipairs(ui.root:GetDescendants()) do if textKind(obj) then ui:_watchTooltip(obj) end end
  if ui.root.DescendantAdded then
   ui:_connect(ui.root.DescendantAdded,function(obj)
    if textKind(obj) and not ui.tooltipBuilding and (not ui.tooltipFrame or not obj:IsDescendantOf(ui.tooltipFrame)) then ui:_watchTooltip(obj) end
   end)
  end
  local elapsed=0
  ui:_connect(RunService.Heartbeat,function(dt)
   elapsed=elapsed+dt;if elapsed<.05 then return end
   ui:_stepTextTooltips(elapsed);elapsed=0
  end)
  return ui
 end
 local oldManager=NExisUI.newManager
 function NExisUI.newManager(options)
  local manager=oldManager(options)
  manager.introDefault=not (options and options.intro==false)
  manager.tooltipDefaults=options and options.tooltips
  return manager
 end
 local oldCreate=Manager.CreateWindow
 function Manager:CreateWindow(id,options,builder)
  local opts=copyDict(options)
  if opts.intro==nil then opts.intro=self.introDefault end
  if opts.tooltips==nil then opts.tooltips=self.tooltipDefaults end
  return oldCreate(self,id,opts,builder)
 end
 local oldCapabilities=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities()
  local caps=oldCapabilities(self);caps.AutomaticTextTooltips=true;caps.IntroPresenter=true;return caps
 end
 local oldInfo=NExisUI.GetFrameworkInfo
 function NExisUI:GetFrameworkInfo() local info=oldInfo(self);info.Capabilities=self:GetCapabilities();return info end
end

-- v2.4.0: one-level navigation groups with independent child dock pages.
do
 NExisUI.VERSION="2.4.0"
 local Group={};Group.__index=Group
 local function refreshGroup(group)
  local ui=group.ui
  if group.destroyed or not group.button.Parent then return end
  local active=navActive(ui,group)
  local top=ui.appearance.navigation=="Top"
  ui:_paint(group.button,"BackgroundColor3",active and "accent" or "field")
  ui:_paint(group.label,"TextColor3",active and "ink" or "text")
  local opened=top and ui.controlPopup and ui.controlPopup.anchor==group.button
  group.arrow:Set(top and (opened and "chevron-up" or "chevron-down") or (group.expanded and "chevron-down" or "chevron-right"),active and "ink" or "muted")
  if group.glyph then
   group.glyph:Set(group.icon,active and "ink" or "muted")
   local iconShown=ui.iconsEnabled~=false and ui:ResolveIcon(group.icon)~=nil
   local lead=iconShown and (ui.iconSize or 16)+14 or 9
   if top then
    local pad=math.max(lead,27)
    group.label.Position=offset(pad,0);group.label.Size=UDim2.new(1,-2*pad,1,0)
    group.label.TextXAlignment=Enum.TextXAlignment.Center
   else
    group.label.Position=offset(lead,0);group.label.Size=UDim2.new(1,-lead-27,1,0)
    group.label.TextXAlignment=Enum.TextXAlignment.Left
   end
  end
 end
 function Group:GetSubTab(name)
  return self.byName[name]
 end
 function Group:GetSubTabs() return table.clone and table.clone(self.children) or {table.unpack(self.children)} end
 function Group:SetExpanded(value)
  if self.destroyed then return false end
  local changed=self.expanded~=(value==true)
  self.expanded=value==true;self.ui:_applyChrome()
  if changed and self.ui._motionSidebar then self.ui:_motionSidebar(self) end;return self
 end
 function Group:IsExpanded() return self.expanded end
 function Group:SetPinned(value)
  if self.destroyed then return false end
  self.pinned=value==true
  for _,child in ipairs(self.children) do child.pinned=self.pinned end
  self.ui:_applyChrome();return self
 end
 function Group:SetIcon(name)
  self.icon=name;self.glyph:Set(name);self.ui:_applyChrome();return self
 end
 function Group:Select(name)
  if self.destroyed then return false end
  local tab=type(name)=="table" and name or self.byName[name]
  if not tab or tab.navGroup~=self then return false end
  return self.ui:SelectTab(tab)
 end
 function Group:Open()
  if self.destroyed then return false end
  local ui=self.ui
  if ui.appearance.navigation~="Top" then self:SetExpanded(not self.expanded);return true end
  if ui.controlPopup and ui.controlPopup.anchor==self.button then ui:ClosePopup("closed");return true end
  if not self.button.Visible then return false end
  local items={}
  for _,child in ipairs(self.children) do
   local t=child
   table.insert(items,{text=navLabel(t),radio=true,checked=function() return ui.current==t end,callback=function() self:Select(t) end})
  end
  ui:OpenPopup(self.button,items,{Width=math.max(180,self.button.Size.X.Offset),MaxHeight=320,OnClose=function() refreshGroup(self) end})
  refreshGroup(self);return true
 end
 local function attach(group,tab,name)
  local ui=group.ui
  if tab.navGroup and tab.navGroup~=group then error("Tab already belongs to another group") end
  if tab.navGroup==group then return tab end
  tab.navGroup=group;tab.displayName=name;tab.pinned=group.pinned
  tab.navRow=ui:_frame(ui.tabList,{Name="NExisUISubTabRow",BackgroundTransparency=1,Visible=false,Size=size(-8,ui.appearance.tabHeight)})
  tab.button.Parent=tab.navRow;tab.button.Text=name;tab.button.Position=offset(17,0);tab.button.Size=UDim2.new(1,-17,1,0)
  local binding=ui.iconBindings and ui.iconBindings[tab.button]
  if binding and binding.label then binding.label.Text=name end
  table.insert(group.children,tab);group.byName[name]=tab
  ui:_applyChrome();return tab
 end
 function Group:SubTab(name,options,icon)
  assert(not self.destroyed and not self.ui.unloaded,"Tab group unavailable")
  name=tostring(name)
  assert(#name>0 and #name<=64,"Invalid subtab name")
  if self.byName[name] then return self.byName[name] end
  local key=self.name.." / "..name
  assert(#key<=96 and not self.ui:GetTab(key),"Duplicate or oversized subtab path")
  local opts=type(options)=="table" and copyDict(options) or {}
  opts.pinned=self.pinned
  if type(options)=="string" then opts.icon=options end
  if icon then opts.icon=icon end
  local tab=self.ui:Tab(key,opts)
  return attach(self,tab,name)
 end
 Group.Tab=Group.SubTab
 function Group:Destroy()
  if self.destroyed or self.ui.unloaded then return false end
  local ui=self.ui
  ui:ClosePopup("group-destroyed")
  -- Home may be used as an overview page. Keep it alive rather than destroy it.
  local children=self:GetSubTabs()
  for _,tab in ipairs(children) do
   if tab==ui.home then
    tab.navGroup=nil;tab.displayName=nil;tab.button.Text=tab.name;tab.button.Parent=ui.tabList
    if tab.navRow and tab.navRow.Parent then discard(ui,tab.navRow) end;tab.navRow=nil
   else tab:Destroy() end
  end
  self.destroyed=true
  ui.byTabGroup[self.name]=nil
  local index=table.find(ui.tabGroups,self);if index then table.remove(ui.tabGroups,index) end
  if self.button.Parent then discard(ui,self.button) end
  table.clear(self.children);table.clear(self.byName)
  ui:_applyChrome();return true
 end
 function NExisUI:TabGroup(name,options)
  assert(not self.unloaded,"UI unloaded")
  name=tostring(name);assert(#name>0 and #name<=64,"Invalid tab group name")
  options=type(options)=="table" and options or {}
  self.tabGroups=self.tabGroups or {};self.byTabGroup=self.byTabGroup or {}
  if self.byTabGroup[name] then return self.byTabGroup[name] end
  assert(#self.tabGroups<16,"Tab group limit reached")
  for _,tab in ipairs(self.tabs) do navOrder(self,tab) end
  local group=setmetatable({ui=self,name=name,isGroup=true,children={},byName={},expanded=options.expanded~=false,
   pinned=options.pinned==true,icon=options.icon or "folder"},Group)
  navOrder(self,group)
  local b=self:_button(self.tabList,"",{Name="NExisUITabGroup",Size=size(-8,self.appearance.tabHeight)})
  group.button=b
  group.label=self:_text(b,name,{Position=offset(29,0),Size=UDim2.new(1,-56,1,0),TextXAlignment=Enum.TextXAlignment.Left})
  group.glyph=self:CreateGlyph(b,group.icon,{position=UDim2.new(0,15,.5,0),required=false})
  group.arrow=self:CreateGlyph(b,"chevron-down",{position=UDim2.new(1,-13,.5,0),size=14})
  b.Activated:Connect(function() group:Open() end)
  table.insert(self.tabGroups,group);self.byTabGroup[name]=group
  self:_applyChrome();return group
 end
 function NExisUI:GetTabGroup(name) return self.byTabGroup and self.byTabGroup[name] end
 -- Convenience: an existing page can become the overview of a group.
 function Tab:SubTab(name,options,icon)
  if self.navGroup then return self.navGroup:SubTab(name,options,icon) end
  local ui=self.ui
  local group=ui:GetTabGroup(self.name)
  if not group then group=ui:TabGroup(self.name,{icon=self.icon,pinned=self.pinned}) end
  if not group.byName.Overview then
   group.navOrder=self.navOrder or navOrder(ui,self)
   attach(group,self,"Overview")
  else
   assert(group.byName.Overview==self,"Group already has a different overview")
  end
  return group:SubTab(name,options,icon)
 end
 local oldTab=NExisUI.Tab
 function NExisUI:Tab(...)
  local tab=oldTab(self,...);navOrder(self,tab);return tab
 end
 local oldPin=Tab.SetPinned
 function Tab:SetPinned(value)
  if self.navGroup then self.navGroup:SetPinned(value);return self end
  return oldPin(self,value)
 end
 local oldDestroy=Tab.Destroy
 function Tab:Destroy()
  local group,row=self.navGroup,self.navRow
  local ui=self.ui
  local result=oldDestroy(self)
  if result and group then
   local at=table.find(group.children,self);if at then table.remove(group.children,at) end
   if group.byName[self.displayName]==self then group.byName[self.displayName]=nil end
   self.navGroup=nil;self.navRow=nil
   if row and row.Parent then discard(ui,row) end
   ui:ClosePopup("subtab-destroyed");ui:_applyChrome()
  end
  return result
 end
 local oldSelect=NExisUI.SelectTab
 function NExisUI:SelectTab(tab)
  local target=type(tab)=="string" and self:GetTab(tab) or tab
  if target and target.navGroup and self.appearance and self.appearance.navigation~="Top" then target.navGroup.expanded=true end
  local result=oldSelect(self,tab)
  if result and self.tabGroups then self:_applyChrome() end
  return result
 end
 local oldChrome=NExisUI._applyChrome
 function NExisUI:_applyChrome()
  oldChrome(self)
  for _,group in ipairs(self.tabGroups or {}) do refreshGroup(group) end
 end
 -- Keep the established per-page layout schema and add only optional group state.
 local oldLayout=NExisUI.GetLayout
 function NExisUI:GetLayout()
  local data=oldLayout(self)
  if self.tabGroups then
   data.navigationGroups={}
   for _,g in ipairs(self.tabGroups) do data.navigationGroups[g.name]={expanded=g.expanded,pinned=g.pinned} end
  end
  return data
 end
 local oldValidate=NExisUI.ValidateLayout
 function NExisUI.ValidateLayout(data)
  local clean,err=oldValidate(data)
  if not clean then return nil,err end
  if type(data.navigationGroups)=="table" then
   clean.navigationGroups={}
   local count=0
   for name,state in pairs(data.navigationGroups) do
    if type(name)=="string" and #name>0 and #name<=64 and type(state)=="table" and count<16 then
     clean.navigationGroups[name]={expanded=state.expanded~=false,pinned=state.pinned==true};count=count+1
    end
   end
  end
  return clean
 end
 local oldApply=NExisUI.ApplyLayout
 function NExisUI:ApplyLayout(data)
  local ok,err=oldApply(self,data)
  if ok and self.tabGroups then
   for _,g in ipairs(self.tabGroups) do
    local state=type(data.navigationGroups)=="table" and data.navigationGroups[g.name]
    if type(state)=="table" then g.expanded=state.expanded~=false;g.pinned=state.pinned==true end
    for _,child in ipairs(g.children) do child.pinned=g.pinned end
   end
   self:_applyChrome()
  end
  return ok,err
 end
 local oldCleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  for _,g in ipairs(self.tabGroups or {}) do g.destroyed=true;table.clear(g.children);table.clear(g.byName) end
  if self.tabGroups then table.clear(self.tabGroups) end
  if self.byTabGroup then table.clear(self.byTabGroup) end
  return oldCleanup(self)
 end
 local oldInvariants=NExisUI.ValidateInvariants
 function NExisUI:ValidateInvariants()
  local ok,issues=oldInvariants(self)
  local seen={}
  for _,g in ipairs(self.tabGroups or {}) do
   if g.destroyed or g.ui~=self or self.byTabGroup[g.name]~=g then table.insert(issues,"Invalid tab group "..g.name) end
   for _,t in ipairs(g.children) do
    if seen[t] or t.destroyed or t.navGroup~=g or self:GetTab(t.name)~=t or g.byName[t.displayName]~=t or not t.navRow or t.button.Parent~=t.navRow or t.pinned~=g.pinned then
     table.insert(issues,"Invalid subtab "..t.name)
    end
    seen[t]=true
   end
  end
  for _,t in ipairs(self.tabs or {}) do if t.navGroup and not seen[t] then table.insert(issues,"Untracked subtab "..t.name) end end
  return ok and #issues==0,issues
 end
 local oldCaps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local caps=oldCaps(self);caps.TabGroups=true;caps.SubTabs=true;return caps end
end

-- v2.5.0: Advanced Inputs
do
 NExisUI.VERSION="2.5.0"
 local function numeric(min,max,step,origin)
  min=finite(min,0);max=math.max(min,finite(max,100));step=math.max(.000001,finite(step,1))
  return min,max,step,function(x)
   x=math.clamp(finite(tonumber(x),min),min,max)
   if x==min or x==max then return x end
   local anchor=origin or min
   return math.clamp(anchor+math.floor((x-anchor)/step+.5)*step,min,max)
  end
 end
 local function field(ui,parent,props)
  local box=make("TextBox",{ClearTextOnFocus=false,Font=Enum.Font.BuilderSans,TextSize=14,Text="",TextXAlignment=Enum.TextXAlignment.Left},parent)
  for k,v in pairs(props) do box[k]=v end
  ui:_paint(box,"BackgroundColor3","field");ui:_paint(box,"TextColor3","text");ui:_stroke(box);inset(box,6)
  return box
 end
 local function iconButton(ui,parent,name,props)
  local b=ui:_button(parent,"",props);ui:BindIcon(b,name,{only=true,size=14});return b
 end
 local function useDrag(panel,hit,move,begin)
  local ui=panel.ui
  hit.InputBegan:Connect(function(input)
   if panel.destroyed or not hit.Parent then return end
   local prior=panel.body.ScrollingEnabled
   if ui:_begin(input,move,function() if panel.body.Parent then panel.body.ScrollingEnabled=prior~=false end end) then
    panel.body.ScrollingEnabled=false
    if begin then begin(pointer(input)) end
   end
  end)
 end
 local function numberInput(panel,text,min,max,default,callback,step,drag,origin)
  local ui=panel.ui;min,max,step=finite(min,0),finite(max,100),finite(step,1)
  local quant;min,max,step,quant=numeric(min,max,step,origin)
  local row=panel:_row(54);ui:_text(row,text,{Size=size(0,20)})
  local minus=iconButton(ui,row,"minus",{Position=offset(0,23),Size=offset(28,30)})
  local plus=iconButton(ui,row,"plus",{Position=UDim2.new(1,-28,0,23),Size=offset(28,30)})
  local box=field(ui,row,{Position=offset(31,23),Size=UDim2.new(1,drag and -94 or -62,0,30),TextXAlignment=Enum.TextXAlignment.Center})
  local c={Row=row,Box=box,enabled=true}
  function c:Get() return self.value end
  function c:Set(v,silent)
   local n=quant(v);local changed=self.value~=n;self.value=n;box.Text=string.format("%.8g",n)
   if changed and not silent then call(callback,n) end;return self
  end
  function c:SetEnabled(v) self.enabled=v~=false;box.TextEditable=self.enabled;minus.Selectable=self.enabled;plus.Selectable=self.enabled;return self end
  box.FocusLost:Connect(function() if c.enabled and tonumber(box.Text) then c:Set(tonumber(box.Text)) else c:Set(c.value,true) end end)
  minus.Activated:Connect(function() if c.enabled then c:Set(c.value-step) end end)
  plus.Activated:Connect(function() if c.enabled then c:Set(c.value+step) end end)
  if drag then
   local handle=iconButton(ui,row,"grip-vertical",{Position=UDim2.new(1,-60,0,23),Size=offset(28,30)})
   local origin
   useDrag(panel,handle,function(_,delta) if c.enabled and origin~=nil then c:Set(origin+delta.X*step/4) end end,function() origin=c.enabled and c.value or nil end)
   ui:Tooltip(handle,"Drag horizontally to adjust");c.DragHandle=handle
  end
  local function fit()
   local narrow=row.AbsoluteSize.X>0 and row.AbsoluteSize.X<(drag and 145 or 112)
   local n=drag and 3 or 2
   if narrow then
    row.Size=size(-5,90);box.Position=offset(0,23);box.Size=size(0,30)
    minus.Position=offset(0,57);minus.Size=UDim2.new(1/n,-3,0,30)
    plus.Position=UDim2.new(1-1/n,3,0,57);plus.Size=UDim2.new(1/n,-3,0,30)
    if c.DragHandle then c.DragHandle.Position=UDim2.new(1/n,1,0,57);c.DragHandle.Size=UDim2.new(1/n,-2,0,30) end
   else
    row.Size=size(-5,54);minus.Position=offset(0,23);minus.Size=offset(28,30)
    plus.Position=UDim2.new(1,-28,0,23);plus.Size=offset(28,30)
    box.Position=offset(31,23);box.Size=UDim2.new(1,drag and -94 or -62,0,30)
    if c.DragHandle then c.DragHandle.Position=UDim2.new(1,-60,0,23);c.DragHandle.Size=offset(28,30) end
   end
  end
  row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
  c:Set(default,true);return c
 end
 function Panel:InputNumber(text,min,max,default,callback,step) return numberInput(self,text,min,max,default,callback,step,false) end
 function Panel:DragNumber(text,min,max,default,callback,step,origin) return numberInput(self,text,min,max,default,callback,step,true,finite(origin,nil)) end
 function Panel:RangeSlider(text,min,max,default,callback,step)
  local ui=self.ui;local quant;min,max,step,quant=numeric(min,max,step)
  local row=self:_row(48);ui:_text(row,text,{Size=UDim2.new(.5,0,0,20)})
  local value=ui:_text(row,"",{Position=UDim2.new(.5,0,0,0),Size=UDim2.new(.5,0,0,20),TextXAlignment=Enum.TextXAlignment.Right},"muted")
  local hit=ui:_button(row,"",{Position=offset(7,23),Size=size(-14,22),BackgroundTransparency=1})
  local track=ui:_frame(hit,{Position=offset(0,9),Size=size(0,5)},"field")
  local fill=ui:_frame(track,{},"accent")
  local a=ui:_frame(track,{AnchorPoint=Vector2.new(.5,.5),Size=offset(12,18)},"text")
  local b=ui:_frame(track,{AnchorPoint=Vector2.new(.5,.5),Size=offset(12,18)},"text")
  local c={Row=row,Track=track,Hit=hit,enabled=true};local active
  local function alpha(n) return max>min and (n-min)/(max-min) or 0 end
  function c:Get() return self.low,self.high end
  function c:Set(lo,hi,silent)
   lo,hi=quant(lo),quant(hi);lo,hi=math.min(lo,hi),math.max(lo,hi)
   local changed=self.low~=lo or self.high~=hi;self.low=lo;self.high=hi
   local l,r=alpha(lo),alpha(hi);a.Position=UDim2.fromScale(l,.5);b.Position=UDim2.fromScale(r,.5)
   fill.Position=UDim2.fromScale(l,0);fill.Size=UDim2.fromScale(r-l,1)
   value.Text=string.format("%.6g — %.6g",lo,hi)
   if changed and not silent then call(callback,lo,hi) end;return self
  end
  function c:SetEnabled(v) self.enabled=v~=false;return self end
  local function raw(p) return min+(max-min)*math.clamp((p.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1) end
  local function follow(p)
   if not c.enabled or not active then return end
   local n=raw(p);if active=="low" then c:Set(math.min(n,c.high),c.high) else c:Set(c.low,math.max(n,c.low)) end
  end
  useDrag(self,hit,follow,function(p)
   local n=raw(p);active=math.abs(n-c.low)<math.abs(n-c.high) and "low" or "high";follow(p)
  end)
  c:Set(default and default[1] or min,default and default[2] or max,true);return c
 end
 local function hsv(c)
  local r,g,b=c.R,c.G,c.B;local mx,mn=math.max(r,g,b),math.min(r,g,b);local d=mx-mn
  local h=0;if d>0 then if mx==r then h=((g-b)/d)%6 elseif mx==g then h=(b-r)/d+2 else h=(r-g)/d+4 end end
  return h/6,mx==0 and 0 or d/mx,mx
 end
 local function colorHSV(h,s,v)
  h=(h%1)*6;s=math.clamp(s,0,1);v=math.clamp(v,0,1)
  local x=v*s*(1-math.abs(h%2-1));local q=v*(1-s);local c=v*s
  local rgb={{c,x,0},{x,c,0},{0,c,x},{0,x,c},{x,0,c},{c,0,x}}
  local t=rgb[math.floor(h)+1];return Color3.new(t[1]+q,t[2]+q,t[3]+q)
 end
 function Panel:ColorPicker(text,default,callback,options)
  options=options or {};local ui=self.ui;local row=self:_row(55)
  ui:_text(row,text,{Size=size(0,20)})
  local swatch=ui:_frame(row,{Position=offset(0,23),Size=offset(38,30)});ui:_stroke(swatch)
  local hex=field(ui,row,{Position=offset(44,23),Size=size(-44,30),PlaceholderText="#RRGGBB"})
  local c={Row=row,Hex=hex,Swatch=swatch,alpha=math.clamp(finite(options.Transparency,0),0,1),mode="RGB"}
  local sliders={};local names={};local busy=false
  local function rgbString(v) return string.format("#%02X%02X%02X",math.floor(v.R*255+.5),math.floor(v.G*255+.5),math.floor(v.B*255+.5)) end
  local function update()
   busy=true;swatch.BackgroundColor3=c.value;swatch.BackgroundTransparency=c.alpha;hex.Text=rgbString(c.value)
   local h,s,v=hsv(c.value)
   local vals=c.mode=="HSV" and {h*360,s*100,v*100} or {c.value.R*255,c.value.G*255,c.value.B*255}
   -- Use normalized input controls so RGB/HSV can share the same rows.
   local scales=c.mode=="HSV" and {360,100,100} or {255,255,255}
   for i,control in ipairs(sliders) do
    names[i].Text=c.mode=="HSV" and ({"Hue","Saturation","Value"})[i] or ({"Red","Green","Blue"})[i]
    control:Set(vals[i]/scales[i]*100,true);control.ValueLabel.Text=string.format("%.0f",vals[i])
   end
   if c.alphaSlider then c.alphaSlider:Set(c.alpha*100,true) end
   busy=false
  end
  function c:Get() return self.value,self.alpha end
  function c:Set(v,silent) if typeof(v)~="Color3" then return self end;self.value=v;update();if not silent then call(callback,v,self.alpha) end;return self end
  function c:SetTransparency(v,silent) self.alpha=math.clamp(finite(v,self.alpha),0,1);update();if not silent then call(callback,self.value,self.alpha) end;return self end
  function c:SetHex(v,silent)
   if type(v)~="string" then return false end;v=v:gsub("^#","")
   if not v:match("^%x%x%x%x%x%x$") then return false end
   self:Set(Color3.fromRGB(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5,6),16)),silent);return true
  end
  function c:SetMode(mode) if mode~="RGB" and mode~="HSV" then return false end;self.mode=mode;if self.modeControl then self.modeControl:Set(mode,true) end;update();return true end
  c.modeControl=self:SegmentedControl("Color space",{"RGB","HSV"},"RGB",function(v) c:SetMode(v) end)
  for i=1,3 do
   sliders[i]=self:Slider("Channel "..i,0,100,0,function()
    if busy or #sliders<3 then return end
    local x,y,z=sliders[1]:Get()/100,sliders[2]:Get()/100,sliders[3]:Get()/100
    c:Set(c.mode=="HSV" and colorHSV(x,y,z) or Color3.new(x,y,z))
   end,.1)
   names[i]=sliders[i].Label
  end
  c.alphaSlider=self:Slider("Transparency",0,100,c.alpha*100,function(v) if not busy then c:SetTransparency(v/100) end end,1)
  hex.FocusLost:Connect(function() if not c:SetHex(hex.Text) then hex.Text=rgbString(c.value) end end)
  c:Set(default or Color3.fromRGB(128,128,128),true);return c
 end
 function Panel:ListBox(text,items,default,callback,options)
  options=options or {};local ui=self.ui;self:Label(text);local c={items=items or {},selected={}}
  local function containsValue(v) return table.find(c.items,v)~=nil end
  function c:Get()
   if not options.Multiple then return self.value end
   local out={};for _,v in ipairs(self.items) do if self.selected[v] then table.insert(out,v) end end;return out
  end
  function c:Set(value,silent)
   table.clear(self.selected)
   if options.Multiple then for _,v in ipairs(type(value)=="table" and value or {}) do if containsValue(v) then self.selected[v]=true end end
   else self.value=containsValue(value) and value or nil end
   if self.list then self.list:SetItems(self.items,true) end
   if not silent then call(callback,self:Get()) end;return self
  end
  function c:SetItems(values,silent) local before=self:Get();self.items=values or {};return self:Set(before,silent) end
  c.list=self:VirtualList(c.items,{height=options.Height or 150,ContextMenu=options.ContextMenu,ContextMenuWidth=options.ContextMenuWidth,format=function(v) if options.Format then return options.Format(v) end;return tostring(v) end,
   onSelect=function(v) if options.Multiple then c.selected[v]=not c.selected[v];c.list:SetItems(c.items,true);call(callback,c:Get()) else c:Set(v) end end,
   render=function(entry,v) local selected=options.Multiple and c.selected[v] or c.value==v;ui:_paint(entry.button,"BackgroundColor3",selected and "accent" or "field");ui:_paint(entry.button,"TextColor3",selected and "ink" or "text") end})
  c:Set(default,true);return c
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.AdvancedInputs=true;return c end
end

-- v2.6.0: DataTable & TreeView Engine
do
 NExisUI.VERSION="2.6.0"
 local function descriptor(v,i)
  if type(v)=="table" then
   return {id=v.Id or v.id or i,title=tostring(v.Title or v.title or v.Name or v.Id or i),key=v.Key or v.key or i,
    weight=math.max(.04,finite(v.Width or v.width,1)),pinned=v.Pinned==true,editable=v.Editable==true,render=v.Render,parse=v.Parse}
  end
  return {id=i,title=tostring(v),key=i,weight=1}
 end
 function Panel:DataTable(columns,rows,options)
  options=options or {};local ui=self.ui;local headerRow=self:_row(28)
  local header=ui:_frame(headerRow,{Size=size(-5,28),BackgroundTransparency=1,ClipsDescendants=true})
  local c={columns={},source=rows or {},selected={},headers={},view={},sortId=nil,descending=false}
  for i,v in ipairs(columns or {}) do if i<=32 then table.insert(c.columns,descriptor(v,i)) end end
  local function colById(id) for i,col in ipairs(c.columns) do if col.id==id then return col,i end end end
  local function geometry()
   local total=0;for _,col in ipairs(c.columns) do total=total+col.weight end
   local x=0;local out={}
   for _,col in ipairs(c.columns) do local w=col.weight/math.max(total,.01);out[col]={x=x,w=w};x=x+w end
   return out
  end
  local function pinOrder()
   local a,b={},{};for _,col in ipairs(c.columns) do table.insert(col.pinned and a or b,col) end
   for _,col in ipairs(b) do table.insert(a,col) end;c.columns=a
  end
  function c:GetItems() return self.view end
  function c:GetColumns() local out={};for _,col in ipairs(self.columns) do table.insert(out,copyDict(col)) end;return out end
  function c:GetSelected() local out={};for _,r in ipairs(self.view) do if self.selected[r] then table.insert(out,r) end end;return out end
  function c:Select(row,silent)
   if not table.find(self.source,row) then return false end
   if options.MultiSelect then self.selected[row]=not self.selected[row] else table.clear(self.selected);self.selected[row]=true end
   self.list:Refresh();if not silent then call(options.onSelect,row,table.find(self.view,row));call(options.onSelectionChanged,self:GetSelected()) end;return true
  end
  local function sortView()
   local list={};for i,row in ipairs(c.source) do table.insert(list,{r=row,i=i}) end
   local col=colById(c.sortId)
   if col then
    table.sort(list,function(a,b)
     local av,bv=a.r[col.key],b.r[col.key]
     if av==bv then return a.i<b.i end
     local less
     local an,bn=type(av)=="number" and av==av,type(bv)=="number" and bv==bv
     if an~=bn then less=an
     elseif an and bn then less=av<bv
     else local x,y=string.lower(tostring(av or "")),string.lower(tostring(bv or ""));if x==y then return a.i<b.i end;less=x<y end
     if c.descending then return not less else return less end
    end)
   end
   c.view={};for _,entry in ipairs(list) do table.insert(c.view,entry.r) end
   if c.list then c.list:SetItems(c.view) end
  end
  local function layoutHeaders()
   local g=geometry()
   for _,col in ipairs(c.columns) do
    local h=c.headers[col];local r=g[col]
    if h then
     local width=math.max(0,math.floor(header.AbsoluteSize.X*r.w))
     h.button.Position=UDim2.fromScale(r.x,0);h.button.Size=offset(math.max(0,width-3),28)
     h.button.Visible=width>=8;h.button.Selectable=width>=8
     h.grip.Position=UDim2.new(r.x+r.w,-5,0,0)
     h.grip.Visible=width>=12;h.grip.Selectable=width>=12
     local arrow=c.sortId==col.id and width>=38
     h.label.Size=UDim2.new(1,arrow and -23 or -7,1,0)
     h.arrow:Set(arrow and (c.descending and "chevron-down" or "chevron-up") or nil)
    end
   end
   if c.list then c.list:Refresh() end
  end
  function c:SetItems(values)
   self.source=values or {};table.clear(self.selected);sortView();return self
  end
  function c:Sort(id,descending)
   if not colById(id) then return false end
   self.sortId=id;self.descending=descending==true;sortView();layoutHeaders();return true
  end
  function c:SetColumnWidth(id,weight)
   local col=colById(id);if not col then return false end
   col.weight=math.clamp(finite(weight,col.weight),.04,100);layoutHeaders();return true
  end
  function c:MoveColumn(id,index)
   local col,from=colById(id);if not col then return false end
   table.remove(self.columns,from);table.insert(self.columns,math.clamp(math.floor(finite(index,from)),1,#self.columns+1),col)
   pinOrder();layoutHeaders();return true
  end
  function c:SetColumnPinned(id,value)
   local col=colById(id);if not col then return false end;col.pinned=value==true;pinOrder();layoutHeaders();return true
  end
  function c:SetCell(row,id,value,silent)
   local col=colById(id);if not col or not table.find(self.source,row) then return false end
   if col.parse then local ok,result=pcall(col.parse,value);if not ok or result==nil then return false end;value=result end
   if options.onEdit and not silent then local ok,accept=pcall(options.onEdit,row,id,value);if not ok or accept==false then return false end end
   row[col.key]=value
   if self.sortId==id then sortView() else self.list:Refresh() end
   return true
  end
  pinOrder()
  for _,col in ipairs(c.columns) do
   local h={};c.headers[col]=h
   h.button=ui:_button(header,"",{Size=size(0,28)})
   h.label=ui:_text(h.button,col.title,{Position=offset(4,0),Size=size(-22,28)},"accent")
   h.arrow=ui:CreateGlyph(h.button,nil,{position=UDim2.new(1,-10,.5,0),size=12})
   h.grip=ui:_button(header,"",{Size=offset(5,28),ZIndex=3},"border")
   ui:Tooltip(h.grip,"Drag to resize column")
   ui:BindInteraction(h.button,{OnClick=function() c:Sort(col.id,c.sortId==col.id and not c.descending or false) end,
    OnDragEnd=function(e,cancelled)
     if cancelled then return end
     local a=math.clamp((e.Position.X-header.AbsolutePosition.X)/math.max(1,header.AbsoluteSize.X),0,1)
     local g=geometry();for i,target in ipairs(c.columns) do if a<=g[target].x+g[target].w then c:MoveColumn(col.id,i);break end end
    end},{DragThreshold=6})
   local start,total
   ui:BindInteraction(h.grip,{OnDown=function() start=col.weight;total=0;for _,x in ipairs(c.columns) do total=total+x.weight end end,
    OnDrag=function(e) c:SetColumnWidth(col.id,start+e.Delta.X/math.max(1,header.AbsoluteSize.X)*total) end},{DragThreshold=2})
  end
  sortView()
  c.list=self:VirtualList(c.view,{height=options.height or 180,rowHeight=options.rowHeight,format=function() return "" end,
   ContextMenu=options.ContextMenu,ContextMenuWidth=options.ContextMenuWidth,
   onSelect=function(row) c:Select(row) end,render=function(entry,row)
    entry.current=row;entry.cellsByColumn=entry.cellsByColumn or {}
    local g=geometry()
    for _,col in ipairs(c.columns) do
     local cell=entry.cellsByColumn[col]
     if not cell then
      if col.editable then
       cell=make("TextBox",{Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSans,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextTruncate=Enum.TextTruncate.AtEnd},entry.button)
       ui:_paint(cell,"TextColor3","text")
       local editRow
       cell.Focused:Connect(function() editRow=entry.current end)
       if entry.context then cell.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton2 then entry.context:Open(pointer(input),input) end
       end) end
       cell.FocusLost:Connect(function() if editRow and editRow==entry.current then c:SetCell(editRow,col.id,cell.Text) end;editRow=nil end)
      else cell=ui:_text(entry.button,"",{TextXAlignment=Enum.TextXAlignment.Left}) end
      entry.cellsByColumn[col]=cell
     end
     local r=g[col];local width=math.max(0,math.floor(math.max(0,entry.button.Parent.AbsoluteSize.X-math.max(5,(entry.button.Parent.ScrollBarThickness or 0)+2))*r.w))
     cell.Position=UDim2.new(r.x,3,0,0);cell.Size=UDim2.new(0,math.max(0,width-6),1,0)
     cell.Visible=width>=7
     if UIS:GetFocusedTextBox()~=cell then cell.Text=tostring(row[col.key]==nil and "" or row[col.key]) end
     ui:_paint(cell,"TextColor3",c.selected[row] and "ink" or "text")
     if col.render then call(col.render,cell,row[col.key],row,col) end
    end
    ui:_paint(entry.button,"BackgroundColor3",c.selected[row] and "accent" or "field")

   end})
  local function fitHeader()
   header.Size=size(-math.max(5,(c.list.Scroll.ScrollBarThickness or 0)+2),28);layoutHeaders()
  end
  header:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutHeaders)
  c.list.Scroll:GetPropertyChangedSignal("ScrollBarThickness"):Connect(fitHeader)
  fitHeader();return c
 end
 function Panel:TreeView(nodes,callback,options)
  options=options or {};local ui=self.ui;local expanded={};local rows={};local c={nodes=nodes or {},query=""}
  local function label(n) return tostring(n.text or n.name or n.id or "") end
  local function locate(items,target,parent,depth,seen)
   if depth>40 then return end;seen=seen or {}
   for i,n in ipairs(items or {}) do
    if n==target then return items,i,parent end
    if not seen[n] then seen[n]=true;local l,j,p=locate(n.children,target,n,depth+1,seen);if l then return l,j,p end end
   end
  end
  local function matches(n,depth,seen)
   if depth>40 or seen[n] then return false end;seen[n]=true
   if c.query=="" or string.find(string.lower(label(n)),c.query,1,true) then return true end
   for _,child in ipairs(n.children or {}) do if matches(child,depth+1,seen) then return true end end;return false
  end
  local function flatten(items,depth,seen)
   if depth>40 then return end
   for _,n in ipairs(items or {}) do if not seen[n] then
    seen[n]=true
    if matches(n,depth,{}) then table.insert(rows,{node=n,depth=depth});if n.children and (expanded[n] or c.query~="") then flatten(n.children,depth+1,seen) end end
   end end
  end
  local function refresh() rows={};flatten(c.nodes,0,{});if c.list then c.list:SetItems(rows,true) end end
  function c:GetSelected() return self.selected end
  function c:SetNodes(v) self.nodes=v or {};expanded={};self.selected=nil;refresh();return self end
  function c:SetExpanded(node,v) if not locate(self.nodes,node,nil,0) then return false end;expanded[node]=v==true;refresh();return self end
  function c:IsExpanded(node) return expanded[node]==true end
  function c:Select(node,silent) if not locate(self.nodes,node,nil,0) then return false end;self.selected=node;refresh();if not silent then call(callback,node) end;return true end
  function c:ExpandAll(value)
   local function visit(items,depth,seen) if depth>40 then return end;for _,n in ipairs(items or {}) do if not seen[n] then seen[n]=true;if n.children then expanded[n]=value~=false;visit(n.children,depth+1,seen) end end end end
   visit(self.nodes,0,{});refresh();return self
  end
  function c:Filter(q) self.query=string.lower(tostring(q or ""));refresh();return self end
  function c:MoveNode(node,parent,index)
   local src,at=locate(self.nodes,node,nil,0);if not src or node==parent then return false end
   if parent and (not locate(self.nodes,parent,nil,0) or locate(node.children,parent,node,0)) then return false end
   if options.onMove then local ok,allowed=pcall(options.onMove,node,parent,index);if not ok or allowed==false then return false end end
   if parent and not parent.children then parent.children={} end
   local dest=parent and parent.children or self.nodes
   if index and src==dest and at<index then index=index-1 end
   table.remove(src,at);index=math.clamp(math.floor(finite(index,#dest+1)),1,#dest+1);table.insert(dest,index,node)
   if parent then expanded[parent]=true end;refresh();return true
  end
  refresh()
  c.list=self:VirtualList(rows,{height=options.height or 200,rowHeight=options.rowHeight,format=function() return "" end,
   ContextMenu=options.ContextMenu and function(item,index,ctx)
    ctx.Data=item.node
    if type(options.ContextMenu)=="function" then return options.ContextMenu(item.node,index,ctx) end
    return options.ContextMenu
   end,ContextMenuWidth=options.ContextMenuWidth,
   onSelect=function(item) local n=item.node;c.selected=n;if n.children then expanded[n]=not expanded[n];refresh() else refresh();call(callback,n) end end,
   render=function(entry,item)
    entry.node=item.node;local n=item.node;local indent=math.min(math.min(item.depth,10)*12+10,math.max(10,math.floor(entry.button.Parent.AbsoluteSize.X*.45)-24))
    if not entry.treeLabel then
     entry.treeArrow=ui:CreateGlyph(entry.button,nil,{size=14});entry.treeIcon=ui:CreateGlyph(entry.button,nil,{size=15,required=false})
     entry.treeLabel=ui:_text(entry.button,"",{TextXAlignment=Enum.TextXAlignment.Left})
     if options.DragDrop then
      local draggingNode
      ui:BindInteraction(entry.button,{OnDown=function() draggingNode=entry.node end,OnDragEnd=function(e,cancelled)
       if cancelled or not draggingNode then return end
       for _,target in ipairs(c.list.Pool) do
        if target~=entry and target.button.Visible and target.node then
         local p,s=target.button.AbsolutePosition,target.button.AbsoluteSize
         if e.Position.X>=p.X and e.Position.X<=p.X+s.X and e.Position.Y>=p.Y and e.Position.Y<=p.Y+s.Y then
          if target.node.children then c:MoveNode(draggingNode,target.node) else local _,idx,parent=locate(c.nodes,target.node,nil,0);c:MoveNode(draggingNode,parent,idx) end;break
         end
        end
       end
      end},{DragThreshold=7})
     end
    end
    entry.treeArrow.frame.Position=UDim2.new(0,indent,.5,0);entry.treeArrow:Set(n.children and ((expanded[n] or c.query~="") and "chevron-down" or "chevron-right") or nil)
    entry.treeIcon.frame.Position=UDim2.new(0,indent+19,.5,0);entry.treeIcon:Set(n.icon or (n.children and "folder" or "file-code"))
    local left=indent+(ui.iconSize or 16)+14;entry.treeLabel.Position=offset(left,0);entry.treeLabel.Size=UDim2.new(1,-left-4,1,0);entry.treeLabel.Text=label(n)
    ui:_paint(entry.button,"BackgroundColor3",c.selected==n and "toolbar" or "field");ui:_paint(entry.treeLabel,"TextColor3",c.selected==n and "accent" or "text")
   end})
  return c
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.AdvancedDataTable=true;c.AdvancedTreeView=true;return c end
end

-- v2.7.0: MenuBar, Toolbar & PropertyGrid
do
 NExisUI.VERSION="2.7.0"
 local function strip(ui,parent,actions,options)
  options=options or {};local scroll=ui:_scroll(parent,{Size=UDim2.fromScale(1,1),ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=2})
  local lane=list(scroll,4,Enum.FillDirection.Horizontal);local c={Parent=parent,Scroll=scroll,buttons={},items={}}
  local function canvas() centerStrip(scroll,lane,4,options.Align or options.align) end
  lane:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(canvas)
  scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(canvas)
  function c:SetEnabled(id,enabled)
   local item=self.items[id];if not item then return false end;item.disabled=enabled==false
   local b=self.buttons[id];b.AutoButtonColor=false;b.Selectable=not item.disabled;b.Interactable=not item.disabled;ui:_paint(b,"TextColor3",item.disabled and "muted" or item.checked and "ink" or "text");return true
  end
  function c:GetChecked(id) local a=self.items[id];return a and a.checked end
  function c:SetChecked(id,value,silent)
   local a=self.items[id];if not a or a.checked==nil then return false end
   a.checked=value==true;local b=self.buttons[id]
   ui:_paint(b,"BackgroundColor3",a.checked and "accent" or "field");ui:_paint(b,"TextColor3",a.checked and "ink" or "text")
   if not silent then call(a.onChange,a.checked) end;return true
  end
  local built={}
  function c:SetActions(nextActions)
   for _,obj in ipairs(built) do if obj.Parent then discard(ui,obj) end end;table.clear(built);table.clear(self.buttons);table.clear(self.items)
   for i,source in ipairs(nextActions or {}) do
    local a=copyDict(source);local id=a.id or a.Id or i
    if a.separator then
     local separator=ui:_frame(scroll,{Size=offset(1,26),LayoutOrder=i},"border");table.insert(built,separator)
    elseif not self.items[id] then
     local label=tostring(a.text or a.label or a[1] or "");local only=a.iconOnly==true and a.icon~=nil
     local width=only and 30 or math.max(52,#label*8+(a.icon and 28 or 16)+(a.children and 14 or 0))
     local b=ui:_button(scroll,label,{Size=offset(width,28),LayoutOrder=i,ClipsDescendants=true});table.insert(built,b)
     self.items[id]=a;self.buttons[id]=b
     b:SetAttribute("NExisUICenterContent",true)
     if a.icon or a.children then ui:BindIcon(b,a.icon,{only=only,trailing=a.children and 24 or 0}) end
     local function fit()
      local iconWidth=a.icon and ((ui.iconSize or 16)+6) or 0
      local padding=a.children and 2*math.max(24,a.icon and (ui.iconSize or 16)+11 or 9) or 18+iconWidth
      local w=only and math.max(30,(ui.iconSize or 16)+12) or math.max(52,uxTextWidth(b,b.Text)+padding)
      b.Size=offset(w,28)
     end
     b:GetPropertyChangedSignal("TextSize"):Connect(fit)
     b:GetPropertyChangedSignal("Font"):Connect(fit)
     b:GetPropertyChangedSignal("Text"):Connect(fit)
     ui.uxStripFits=ui.uxStripFits or {};ui.uxStripFits[b]=fit
     b.Destroying:Connect(function() ui.uxStripFits[b]=nil end);fit()
     if a.children then
      local arrow=ui:CreateGlyph(b,"chevron-down",{position=UDim2.new(1,-10,.5,0),size=12})
      if only then arrow.frame.Visible=false end
      
     end
     if a.tooltip or only then ui:Tooltip(b,a.tooltip or label) end
     if a.disabled then self:SetEnabled(id,false) elseif a.checked~=nil then self:SetChecked(id,a.checked,true) end
     b.Activated:Connect(function()
      if a.disabled then return end
      if a.children then
       if ui.controlPopup and ui.controlPopup.anchor==b then ui:ClosePopup("closed")
       else local children=a.children;if type(children)=="function" then local ok,result=pcall(children);children=ok and result or {} end
        ui:OpenPopup(b,children,{Width=a.width or 230,MaxHeight=320})
       end
      elseif a.checked~=nil then c:SetChecked(id,not a.checked);call(a.callback,a.checked)
      else call(a.callback or a[2]) end
     end)
    end
   end
   canvas();return self
  end
  c:SetActions(actions);return c
 end
 function Panel:Toolbar(actions,options) local row=self:_row(32);return row,strip(self.ui,row,actions,options) end
 function Panel:ActionToolbar(actions,options) local _,controller=self:Toolbar(actions,options);return controller end
 function Panel:MenuBar(menus) local row=self:_row(32);return strip(self.ui,row,menus) end
 function NExisUI:MenuBar(menus)
  if self.globalMenuBar then self.globalMenuBar:SetActions(menus);return self.globalMenuBar end
  local frame=self:_frame(self.main,{Name="NExisUIMenuBar",Size=size(0,32)},"toolbar")
  local c=strip(self,frame,menus);self.globalMenuBar=c
  function c:SetVisible(on) frame.Visible=on~=false;self.UI:_applyChrome();return self end
  c.UI=self;self:_applyChrome();return c
 end
 local oldChrome=NExisUI._applyChrome
 function NExisUI:_applyChrome()
  if self.applyingWindowChrome or self.unloaded then return end
  oldChrome(self)
  local menu=self.globalMenuBar and self.globalMenuBar.Parent
  if not menu or not menu.Parent or not menu.Visible or not self.appearance then return end
  local bar=self.titleBar.Parent;local y=bar.Position.Y.Offset+bar.Size.Y.Offset+3
  menu.Position=UDim2.new(bar.Position.X.Scale,bar.Position.X.Offset,0,y);menu.Size=UDim2.new(bar.Size.X.Scale,bar.Size.X.Offset,0,32)
  local function shift(obj,shrink)
   local p,s=obj.Position,obj.Size;obj.Position=UDim2.new(p.X.Scale,p.X.Offset,p.Y.Scale,p.Y.Offset+35)
   if shrink then obj.Size=UDim2.new(s.X.Scale,s.X.Offset,s.Y.Scale,s.Y.Offset-35) end
  end
  local top=self.appearance.navigation=="Top"
  shift(self.tabList,not top);shift(self.workspace,true)
  if top then shift(self.pinnedList,false);shift(self.navigationOverflow,false);shift(self.pinnedOverflow,false) end
 end
 local function normalize(p,value)
  local kind=p.Type
  if kind=="number" then local v=tonumber(value);if not v or v~=v or math.abs(v)==math.huge then return nil end
   local lo,hi=finite(p.Min,-1e9),finite(p.Max,1e9);return math.clamp(v,lo,math.max(lo,hi))
  elseif kind=="boolean" then return value==true
  elseif kind=="enum" then return table.find(p.Options or {},value) and value or nil
  elseif kind=="color" then
   if typeof(value)=="Color3" then return value end
   local h=type(value)=="string" and value:gsub("^#","") or ""
   if h:match("^%x%x%x%x%x%x$") then return Color3.fromRGB(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16)) end
   return nil
  end
  return tostring(value or "")
 end
 local function stringify(value)
  if typeof(value)=="Color3" then return string.format("#%02X%02X%02X",math.floor(value.R*255+.5),math.floor(value.G*255+.5),math.floor(value.B*255+.5)) end
  return tostring(value==nil and "" or value)
 end
 function Panel:PropertyGrid(properties,callback,options)
  options=options or {};local ui=self.ui;local c={items={},values={},editors={}};local group
  function c:Get(id) return self.values[id] end
  function c:GetValues() return copyDict(self.values) end
  function c:Set(id,value,silent)
   local p=self.items[id];if not p then return false end
   local v=normalize(p,value);if v==nil then return false end
   local changed=self.values[id]~=v;self.values[id]=v
   local e=self.editors[id];if e then e.render(v) end
   if changed and not silent then call(p.OnChange,v);call(callback,id,v) end;return true
  end
  function c:SetValues(values,silent) for id,v in pairs(values or {}) do self:Set(id,v,silent) end;return self end
  function c:SetReadOnly(id,value)
   local p,e=self.items[id],self.editors[id];if not p then return false end;p.ReadOnly=value==true
   if e and e.box then e.box.TextEditable=not p.ReadOnly end;if e and e.picker then e.picker:SetEnabled(not p.ReadOnly) end;return true
  end
  for i,source in ipairs(properties or {}) do
   local p=copyDict(source);p.Id=p.Id or i;p.Type=string.lower(p.Type or "string")
   if not c.items[p.Id] then
    c.items[p.Id]=p
    if p.Group and p.Group~=group then group=p.Group;self:Label(tostring(group));self:Separator() end
    local row=self:_row(30);local label=ui:_text(row,p.Label or tostring(p.Id),{Size=UDim2.new(.47,-3,1,0)},"muted")
    local e={}
    if p.Type=="boolean" or p.Type=="enum" then
     local b=ui:_button(row,"",{Position=UDim2.fromScale(.47,0),Size=UDim2.new(.53,0,1,0)})
     local t=ui:_text(b,"",{Position=offset(6,0),Size=size(-26,30)})
     local glyph=ui:CreateGlyph(b,nil,{position=UDim2.new(1,-14,.5,0),size=14})
     e.render=function(v) t.Text=p.Type=="boolean" and (v and "Enabled" or "Disabled") or stringify(v);glyph:Set(p.Type=="boolean" and (v and "check" or nil) or "chevron-down") end
     b.Activated:Connect(function()
      if p.ReadOnly then return end
      if p.Type=="boolean" then c:Set(p.Id,not c:Get(p.Id))
      else local entries={};for _,v in ipairs(p.Options or {}) do table.insert(entries,{text=tostring(v),radio=true,checked=function() return c:Get(p.Id)==v end,callback=function() c:Set(p.Id,v) end}) end;ui:OpenPopup(b,entries) end
     end)
    elseif p.Type=="color" then
     local b=ui:_button(row,"",{Position=UDim2.fromScale(.47,0),Size=UDim2.new(.53,0,1,0)})
     ui:_stroke(b);local swatch=ui:_frame(b,{Position=offset(5,5),Size=offset(20,20)});ui:_stroke(swatch)
     local label=ui:_text(b,"",{Position=offset(30,0),Size=size(-34,30)})
     local picker=ui:CreateColorEditor(b,Color3.new(0,0,0),function(v) if not p.ReadOnly then c:Set(p.Id,v) end end,{TransparencyEnabled=false})
     e.picker=picker;picker:SetEnabled(not p.ReadOnly);e.render=function(v) picker:Set(v,true,true);swatch.BackgroundColor3=v;label.Text=stringify(v) end
     b.Activated:Connect(function() if not p.ReadOnly then picker:Toggle() end end)
    else
     local box=make("TextBox",{Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSans,TextSize=14,TextEditable=not p.ReadOnly,TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.fromScale(.47,0),Size=UDim2.new(.53,0,1,0)},row)
     ui:_paint(box,"BackgroundColor3","field");ui:_paint(box,"TextColor3","text");ui:_stroke(box);inset(box,6)
     e.box=box;e.render=function(v) box.Text=stringify(v) end
     box.FocusLost:Connect(function() if p.ReadOnly or not c:Set(p.Id,box.Text) then e.render(c:Get(p.Id)) end end)
    end
    c.editors[p.Id]=e
    local initial=p.Value;if initial==nil then initial=p.Type=="boolean" and false or p.Type=="number" and 0 or p.Type=="enum" and (p.Options or {})[1] or p.Type=="color" and Color3.new(0,0,0) or "" end
    c:Set(p.Id,initial,true)
   end
  end
  return c
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.MenuBar=true;c.ActionToolbar=true;c.PropertyGrid=true;return c end
end

-- v2.8.0: Advanced Docking
do
 NExisUI.VERSION="2.8.0"
 function Panel:MoveToTab(target,options)
  options=options or {};local ui,from=self.ui,self.tab
  if type(target)=="string" then target=ui:GetTab(target) end
  if self.destroyed or self.fullscreenState or not target or target.destroyed or target.ui~=ui or target==from then return false,"Invalid destination tab" end
  if target.byId[self.id] then return false,"Destination contains this panel ID" end
  if #target.panels>=64 then return false,"Destination panel limit reached" end
  local index=table.find(from.panels,self);if not index then return false,"Panel is not registered" end
  ui:_cancelGesture()
  if self.floatingGroup then self.floatingGroup:Remove(self) end
  self.frame.Parent=target.floating;self.frame.Visible=false
  from.tree=Tree.remove(from.tree,self.id);from.byId[self.id]=nil;table.remove(from.panels,index)
  if from.railButtons[self] then discard(ui,from.railButtons[self]);from.railButtons[self]=nil end
  self.tab=target;target.byId[self.id]=self;table.insert(target.panels,self)
  self.external=nil;self.autoHidden=false;self.peek=false
  self.side=validSide(options.Side or self.lastSide or "center","center")
  if self.side=="floating" then self.side="center" end;self.lastSide=self.side
  target:_attach(self,self.side);self:_refresh();from:_layout();target:_layout()
  if options.Select~=false then ui:SelectTab(target) end
  ui:ResetHistory();ui:Emit("panel.tabChanged",self,from,target)
  return true
 end
 function NExisUI:FindDockTabTarget(at,panel)
  if not self.visible or self.locked or panel.dockable==false then return nil end
  for _,tab in ipairs(self.tabs) do
   if tab~=panel.tab and not tab.destroyed and not tab.byId[panel.id] and tab.button.Visible and (not tab.navRow or tab.navRow.Visible) then
    local scroll=(tab.navGroup and tab.navGroup.pinned or tab.pinned) and self.pinnedList or self.tabList
    local mp,ms=self.main.AbsolutePosition,self.main.AbsoluteSize
    local sp,ss=scroll.Position,scroll.Size
    local sx,sy=mp.X+sp.X.Scale*ms.X+sp.X.Offset,mp.Y+sp.Y.Scale*ms.Y+sp.Y.Offset
    local sw,sh=ss.X.Scale*ms.X+ss.X.Offset,ss.Y.Scale*ms.Y+ss.Y.Offset
    local p,s=tab.button.AbsolutePosition,tab.button.AbsoluteSize
    if at.X>=sx and at.X<=sx+sw and at.Y>=sy and at.Y<=sy+sh and at.X>=p.X and at.X<=p.X+s.X and at.Y>=p.Y and at.Y<=p.Y+s.Y then return tab end
   end
  end
 end
 function NExisUI:_showDockTabPreview(target)
  self:_ensureExternalLayer()
  local p=target.button.AbsolutePosition-self.root.AbsolutePosition;local s=target.button.AbsoluteSize
  self.externalPreview.Position=offset(p.X,p.Y);self.externalPreview.Size=offset(s.X,s.Y);self.externalPreviewText.Text="MOVE";self.externalPreview.Visible=true
 end
 function NExisUI:FindDockWindowTarget(at,panel)
  local manager=self.manager
  if not manager or not panel.factoryId or not manager.factories[panel.factoryId] or panel.dockable==false then return nil end
  local p,s=self.main.AbsolutePosition,self.main.AbsoluteSize
  if self.visible and at.X>=p.X and at.X<=p.X+s.X and at.Y>=p.Y and at.Y<=p.Y+s.Y then return nil end
  for i=#manager.order,1,-1 do
   local dest=manager.windows[manager.order[i]]
   if dest and dest~=self and dest.visible and not dest.unloaded and dest.current and not dest.locked then
    local q,w=dest.workspace.AbsolutePosition,dest.workspace.AbsoluteSize
    if at.X>=q.X and at.X<=q.X+w.X and at.Y>=q.Y and at.Y<=q.Y+w.Y and not dest.current.byId[panel.id] then return dest,dest.current end
   end
  end
 end
 function NExisUI:_showDockWindowPreview(dest)
  self:_ensureExternalLayer();local p=dest.workspace.AbsolutePosition-self.root.AbsolutePosition;local s=dest.workspace.AbsoluteSize
  self.externalPreview.Position=offset(p.X,p.Y);self.externalPreview.Size=offset(s.X,s.Y);self.externalPreviewText.Text="TRANSFER";self.externalPreview.Visible=true
 end
 function NExisUI:SetDockSnapDistance(n) self.dockSnapDistance=bounded(n,12,0,40);return self end
 function NExisUI:_snapFloatingRect(panel,x,y)
  local distance=self.dockSnapDistance or 12;if distance<=0 then return x,y end
  local w,h=panel.floatW,panel.collapsed and HEADER or panel.floatH
  local bestX,bestY=distance+1,distance+1
  local function fx(v) local d=math.abs(x-v);if d<=distance and d<bestX then x=v;bestX=d end end
  local function fy(v) local d=math.abs(y-v);if d<=distance and d<bestY then y=v;bestY=d end end
  for _,tab in ipairs(self.tabs) do for _,other in ipairs(tab.panels) do
   if other~=panel and other.external and other.external.mode=="floating" and not other.destroyed and (not panel.floatingGroup or other.floatingGroup~=panel.floatingGroup) then
    local rect=self:_externalRect(other,other.external)
    if rect then
     if y<rect.y+rect.h+distance and y+h>rect.y-distance then fx(rect.x-w-4);fx(rect.x+rect.w+4);fx(rect.x) end
     if x<rect.x+rect.w+distance and x+w>rect.x-distance then fy(rect.y-h-4);fy(rect.y+rect.h+4);fy(rect.y) end
    end
   end
  end end
  return x,y
 end
 function Panel:SetAlwaysOnTop(value)
  self.alwaysOnTop=value==true;if self.side=="floating" then self.ui:_raise(self) end;return self
 end
 function Panel:IsAlwaysOnTop() return self.alwaysOnTop==true end
 local oldRaise=NExisUI._raise
 function NExisUI:_raise(panel)
  oldRaise(self,panel)
  for _,tab in ipairs(self.tabs) do for _,p in ipairs(tab.panels) do
   if p.side=="floating" and p.alwaysOnTop then p.frame.ZIndex=2000+(p==panel and 1 or 0) end
  end end
 end
 local Group={};Group.__index=Group
 function Group:Remove(panel)
  local i=table.find(self.panels,panel);if not i then return false end;table.remove(self.panels,i);panel.floatingGroup=nil;return true
 end
 function Group:Add(panel)
  if panel.ui~=self.ui or panel.destroyed or not panel.external or panel.external.mode~="floating" or panel.fullscreenState then return false end
  if panel.floatingGroup==self then return true end;if panel.floatingGroup then panel.floatingGroup:Remove(panel) end
  panel.floatingGroup=self;table.insert(self.panels,panel);return true
 end
 function Group:_snapshot()
  local out={};for _,p in ipairs(self.panels) do if p.external then out[p]={x=p.external.x,y=p.external.y} end end;return out
 end
 function Group:_restore(snapshot)
  for p,point in pairs(snapshot or {}) do if p.external and p.floatingGroup==self then p.external.x=point.x;p.external.y=point.y;self.ui:_placeExternal(p) end end
 end
 function Group:_follow(leader,snapshot)
  local base=snapshot and snapshot[leader]
  if not base or not leader.external then return end
  local dx,dy=leader.external.x-base.x,leader.external.y-base.y
  for p,start in pairs(snapshot) do if p~=leader and p.floatingGroup==self and p.external then p.external.x=start.x+dx;p.external.y=start.y+dy;self.ui:_placeExternal(p) end end
 end
 function Group:MoveBy(dx,dy)
  dx,dy=finite(dx,0),finite(dy,0)
  for _,p in ipairs(self.panels) do if p.external then p.external.x=p.external.x+dx;p.external.y=p.external.y+dy;self.ui:_placeExternal(p) end end;return self
 end
 function Group:SetAlwaysOnTop(value) for _,p in ipairs(self.panels) do p:SetAlwaysOnTop(value) end;return self end
 function Group:Destroy() for i=#self.panels,1,-1 do self:Remove(self.panels[i]) end end
 function NExisUI:CreateFloatingGroup(panels)
  local group=setmetatable({ui=self,panels={}},Group)
  for _,p in ipairs(panels or {}) do group:Add(p) end;return group
 end
 function Panel:ToggleFullscreen()
  if self.destroyed then return false end;local ui,t=self.ui,self.tab
  if self.fullscreenState then
   local saved=self.fullscreenState;self.fullscreenState=nil
   self.floatW,self.floatH=saved.w,saved.h;self.collapsed=saved.collapsed
   if saved.external then self:_setExternal(saved.external,saved.w,saved.h)
   elseif saved.side=="floating" then self:Float(saved.x,saved.y,saved.w,saved.h);if saved.auto then self:SetAutoHide(true) end
   else
    self:Dock(saved.side)
    -- Restoring the original split tree is safe only when its remaining structure is unchanged.
    local remaining=Tree.remove(Tree.copy(saved.tree),self.id)
    local current=Tree.remove(Tree.copy(t.tree),self.id)
    if fingerprint({tree=remaining})==fingerprint({tree=current}) then t.tree=Tree.copy(saved.tree);t:_layout() end
   end
   self:SetAlwaysOnTop(saved.top);self:_refresh();return true
  end
  if self.floatingGroup then self.floatingGroup:Remove(self) end
  self.fullscreenState={side=self.side,external=self.external and copyDict(self.external),x=self.x,y=self.y,w=self.floatW,h=self.floatH,
   collapsed=self.collapsed,auto=self.autoHidden,top=self.alwaysOnTop==true,tree=Tree.copy(t.tree)}
  self.collapsed=false;local v=ui.root.AbsoluteSize
  self:Detach(0,0,v.X,v.Y);self:SetAlwaysOnTop(true);self:_refresh();return true
 end
 function Panel:IsFullscreen() return self.fullscreenState~=nil end
 local oldPlace=NExisUI._placeExternal
 function NExisUI:_placeExternal(p)
  if p.fullscreenState and p.external then local v=self.root.AbsoluteSize;p.floatW=v.X;p.floatH=v.Y;p.external.x=0;p.external.y=0 end
  return oldPlace(self,p)
 end
 local oldSetExternal=Panel._setExternal
 function Panel:_setExternal(state,...)
  if self.floatingGroup and state.mode~="floating" then self.floatingGroup:Remove(self) end
  return oldSetExternal(self,state,...)
 end
 for _,method in ipairs({"Dock","Float","Split"}) do
  local previous=Panel[method]
  Panel[method]=function(self,...)
   if self.fullscreenState then self:ToggleFullscreen() end
   if self.floatingGroup then self.floatingGroup:Remove(self) end
   return previous(self,...)
  end
 end
 local oldDestroy=Panel.Destroy
 function Panel:Destroy() if self.floatingGroup then self.floatingGroup:Remove(self) end;self.fullscreenState=nil;return oldDestroy(self) end
 function Panel:ShowDockMenu(position)
  local selfPanel=self;local entries={
   {text="Fullscreen / restore",icon="maximize-2",callback=function() selfPanel:ToggleFullscreen() end},
   {text="Always on top",checked=function() return selfPanel:IsAlwaysOnTop() end,onChange=function(v) selfPanel:SetAlwaysOnTop(v) end},
   {text="Float",icon="external-link",callback=function() if selfPanel.fullscreenState then selfPanel:ToggleFullscreen() end;selfPanel:Detach() end},
  }
  local destinations={}
  for _,tab in ipairs(self.ui.tabs) do if tab~=self.tab and not tab.byId[self.id] then local t=tab;table.insert(destinations,{text=navLabel(t),callback=function() selfPanel:MoveToTab(t) end}) end end
  table.insert(entries,{text="Move to tab",children=destinations,disabled=#destinations==0})
  if self.customDockMenu then
   local more=self.customDockMenu
   if type(more)=="function" then local ok,v=pcall(more,self);more=ok and v or {} end
   if type(more)=="table" then
    if self.replaceDockMenu then entries={} elseif #more>0 then table.insert(entries,{separator=true}) end
    for _,a in ipairs(more) do table.insert(entries,a) end
   end
  end
  return self.ui:OpenContextMenu(self.header,entries,position)
 end
 local oldDock=Tab.Dock
 function Tab:Dock(...)
  local p=oldDock(self,...)
  if not p.advancedDockMenu then
   p.advancedDockMenu=true;p.header.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton2 and not (self.ui.contextMenus and self.ui.contextMenus[p.header]) then p:ShowDockMenu(pointer(input)) end
   end)
  end
  return p
 end
 local oldApply=NExisUI.ApplyLayout
 function NExisUI:ApplyLayout(data)
  local valid,err=NExisUI.ValidateLayout(data);if not valid then return false,err end
  for _,tab in ipairs(self.tabs) do for _,p in ipairs(tab.panels) do
   if p.fullscreenState then p.fullscreenState=nil end
   if p.floatingGroup then p.floatingGroup:Remove(p) end
  end end
  return oldApply(self,data)
 end
 local oldNew=NExisUI.new
 function NExisUI.new(options) local ui=oldNew(options);ui.stackTabDrag=not (options and options.stackTabDrag==false);ui:SetDockSnapDistance(options and options.dockSnapDistance or 12);return ui end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.AdvancedDocking=true;return c end
end

-- v2.9.0: Custom Widget Styling
do
 NExisUI.VERSION="2.9.0"
 local Style={};Style.__index=Style
 local function color(value)
  if typeof(value)=="Color3" then return value end
  if type(value)=="string" then local h=value:gsub("^#","");if h:match("^%x%x%x%x%x%x$") then return Color3.fromRGB(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16)) end end
 end
 local function textObject(o) return o:IsA("TextButton") or o:IsA("TextLabel") or o:IsA("TextBox") end
 local function capture(handle,obj,prop)
  local saved=handle.original[obj];if not saved then saved={};handle.original[obj]=saved end
  if not saved[prop] then local ok,v=pcall(function() return obj[prop] end);if ok then saved[prop]={value=v} end end
 end
 local function set(handle,obj,prop,value)
  if value~=nil then capture(handle,obj,prop);pcall(function() obj[prop]=value end) end
 end
 local function restore(handle)
  for obj,props in pairs(handle.original) do
   if obj.Parent then for key,data in pairs(props) do
    local ui=handle.ui;local value=data.value;local token=ui.colors[obj] and ui.colors[obj][key]
    if token then value=ui.palette[token]
    elseif key=="TextSize" and ui.baseText and ui.baseText[obj] then value=math.max(9,math.floor(ui.baseText[obj]*(ui.fontScale or 1)+.5))
    elseif key=="BackgroundTransparency" and ui.appearanceObjects and ui.appearanceObjects[obj] and ui.appearanceObjects[obj].idle~=nil then value=ui.appearanceObjects[obj].idle
    elseif obj:IsA("UIStroke") and ui.appearanceObjects and ui.appearanceObjects[obj] then
     if key=="Thickness" then value=ui.appearance.borderWidth elseif key=="Enabled" then value=ui.appearance.borderWidth>0 end
    end
    pcall(function() obj[key]=value end)
   end else handle.original[obj]=nil end
  end
 end
 local function resolve(h)
  local style=copyDict(h.style);local states=h.style.States or {}
  local function overlay(name) for k,v in pairs(type(states[name])=="table" and states[name] or {}) do style[k]=v end end
  overlay("Normal")
  if h.selected then overlay("Selected") end
  if h.hovered then overlay("Hover") end
  if h.focused then overlay("Focused") end
  if h.pressed then overlay("Pressed") end
  if h.disabled then overlay("Disabled") end
  return style
 end
 function Style:Refresh()
  if self.destroyed or not self.target.Parent or self.applying then return self end
  self.applying=true
  -- Reset properties changed by a previous state before applying this state.
  restore(self)
  local ui,obj=self.ui,self.target;local s=resolve(self)
  set(self,obj,"BackgroundColor3",color(s.BackgroundColor))
  if s.BackgroundTransparency~=nil then set(self,obj,"BackgroundTransparency",bounded(s.BackgroundTransparency,0,0,1)) end
  local texts={};if textObject(obj) then table.insert(texts,obj) end
  for _,child in ipairs(obj:GetDescendants()) do if textObject(child) then table.insert(texts,child) end end
  for _,t in ipairs(texts) do
   set(self,t,"TextColor3",color(s.TextColor))
   if s.FontSize~=nil then set(self,t,"TextSize",math.floor(bounded(s.FontSize,14,9,48)+.5)) end
   if s.Font~=nil then set(self,t,"Font",s.Font) end
  end
  if s.IconColor then for _,child in ipairs(obj:GetDescendants()) do if child:IsA("ImageLabel") then set(self,child,"ImageColor3",color(s.IconColor)) end end end
  -- BorderRadius is a legacy style key. Square widgets never create a UICorner.
  if s.BorderWidth~=nil or s.BorderColor~=nil then
   local stroke=obj:FindFirstChildOfClass("UIStroke")
   if not stroke then stroke=ui:_stroke(obj);table.insert(self.created,stroke) end
   if s.BorderWidth~=nil then local w=bounded(s.BorderWidth,1,0,8);set(self,stroke,"Thickness",w);set(self,stroke,"Enabled",w>0) end
   set(self,stroke,"Color",color(s.BorderColor))
  end
  if s.Padding~=nil then
   local pad=obj:FindFirstChildOfClass("UIPadding")
   if not pad then pad=make("UIPadding",{},obj);table.insert(self.created,pad) end
   local d=UDim.new(0,bounded(s.Padding,0,0,32))
   for _,k in ipairs({"PaddingLeft","PaddingRight","PaddingTop","PaddingBottom"}) do set(self,pad,k,d) end
  end
  if s.Height~=nil then
   local row=self.heightTarget or obj;local z=row.Size
   set(self,row,"Size",UDim2.new(z.X.Scale,z.X.Offset,0,bounded(s.Height,30,18,240)))
  end
  if obj:IsA("GuiButton") or obj:IsA("TextButton") or obj:IsA("ImageButton") then
   if self.disabled then set(self,obj,"Selectable",false);set(self,obj,"Interactable",false) end
  end
  self.applying=false;return self
 end
 function Style:SetStyle(style) self.style=copyDict(style or {});return self:Refresh() end
 function Style:SetState(name,value)
  local map={Selected="selected",Hover="hovered",Pressed="pressed",Focused="focused",Disabled="disabled"}
  if not map[name] then return false end;self[map[name]]=value==true;self:Refresh();return true
 end
 function Style:SetEnabled(v)
  self.disabled=v==false
  if self.control and self.control.SetEnabled then self.control:SetEnabled(not self.disabled) end
  return self:Refresh()
 end
 function Style:Destroy()
  if self.destroyed then return end;self.destroyed=true
  for _,c in ipairs(self.connections) do c:Disconnect() end
  if self.ui.widgetStyles then self.ui.widgetStyles[self.target]=nil end
  restore(self);for _,o in ipairs(self.created) do if o.Parent then discard(self.ui,o) end end
  if self.target.Parent then
   local ui=self.ui
   for o in pairs(self.original) do if o.Parent then
    for p,token in pairs(ui.colors[o] or {}) do o[p]=ui.palette[token] end
    local a=ui.appearanceObjects and ui.appearanceObjects[o];if a then a.lastRadius=nil;ui:_applyAppearanceObject(o,a) end
    if ui.baseText and ui.baseText[o] then o.TextSize=math.max(9,math.floor(ui.baseText[o]*(ui.fontScale or 1)+.5)) end
   end end
  end
  table.clear(self.original);table.clear(self.created)
 end
 function NExisUI:StyleWidget(target,style)
  local control
  if type(target)=="table" and not target.IsA then control=target;target=control.Button or control.Box or control.Row end
  assert(target and target:IsA("GuiObject") and target:IsDescendantOf(self.root),"Invalid style target")
  assert(type(style)=="table","Expected style table")
  self.widgetStyles=self.widgetStyles or {}
  local h=self.widgetStyles[target];if h then return h:SetStyle(style) end
  h=setmetatable({ui=self,target=target,control=control,style=copyDict(style),original={},created={},connections={},heightTarget=control and control.Row or nil},Style)
  self.widgetStyles[target]=h
  local function bind(signal,fn) if signal then table.insert(h.connections,signal:Connect(fn)) end end
  bind(target.MouseEnter,function() h:SetState("Hover",true) end);bind(target.MouseLeave,function() h:SetState("Hover",false);h:SetState("Pressed",false) end)
  bind(target.InputBegan,function(input) if starts(input) then h:SetState("Pressed",true) end end)
  bind(target.InputEnded,function(input) if starts(input) then h:SetState("Pressed",false) end end)
  bind(target.SelectionGained,function() h:SetState("Focused",true) end);bind(target.SelectionLost,function() h:SetState("Focused",false) end)
  if target:IsA("TextBox") then bind(target.Focused,function() h:SetState("Focused",true) end);bind(target.FocusLost,function() h:SetState("Focused",false) end) end
  bind(target.Destroying,function() h:Destroy() end)
  return h:Refresh()
 end
 function NExisUI:GetWidgetStyle(target) return self.widgetStyles and self.widgetStyles[target] end
 local function refreshStyles(ui)
  for _,h in pairs(ui.widgetStyles or {}) do if h.target.Parent then
   -- Base properties may have changed with the global theme/appearance; semantic
   -- defaults are restored when the override is removed.
   h:Refresh()
  end end
 end
 local oldTheme=NExisUI.SetTheme
 function NExisUI:SetTheme(...) local a,b=oldTheme(self,...);refreshStyles(self);return a,b end
 local oldAppearance=NExisUI._applyAppearance
 function NExisUI:_applyAppearance() oldAppearance(self);refreshStyles(self) end
 local oldFont=NExisUI.SetFontScale
 function NExisUI:SetFontScale(...) local r=oldFont(self,...);refreshStyles(self);return r end
 local oldIcons=NExisUI._refreshIcons
 function NExisUI:_refreshIcons() oldIcons(self);refreshStyles(self) end
 local oldButton=Panel.Button
 function Panel:Button(text,callback,style,icon)
  if type(style)~="table" then return oldButton(self,text,callback,style,icon) end
  local h
  local b=oldButton(self,text,function() if not h or not h.disabled then call(callback) end end,style.Variant,style.Icon or icon)
  h=self.ui:StyleWidget(b,style);h.heightTarget=b.Parent;h:Refresh()
  return b,h
 end
 function Panel:StyleWidget(target,style) return self.ui:StyleWidget(target,style) end
 local oldCleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  local all={};for _,h in pairs(self.widgetStyles or {}) do table.insert(all,h) end;for _,h in ipairs(all) do h:Destroy() end
  return oldCleanup(self)
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.CustomWidgetStyling=true;return c end
end


-- v3.0.0: transactional local state and lifetime-bound subscriptions.
do
 NExisUI.VERSION="3.0.0"
 local Store={};Store.__index=Store
 local function keyOk(k) return type(k)=="string" and #k>0 and #k<=120 end
 local function valueOk(v) return v==nil or type(v)=="string" or type(v)=="boolean" or (type(v)=="number" and finite(v,nil)~=nil) end
 -- Primitive values deliberately prevent unobservable in-place table mutation.
 function Store:Get(key) return self.values[key] end
 function Store:Snapshot() return copyDict(self.values) end
 function Store:Subscribe(key,fn,immediate)
  assert(not self.closed and (key==nil or keyOk(key)) and type(fn)=="function","Invalid subscription")
  local c=self.changed:Connect(function(changes,revision)
   if key==nil then fn(changes,revision)
   elseif changes[key] then local d=changes[key];fn(d.Value,d.Previous,revision) end
  end)
  if immediate then if key==nil then call(fn,{},self.revision) else call(fn,self:Get(key),nil,self.revision) end end
  return c
 end
 function Store:_flush()
  if self.dispatching or self.depth>0 or self.closed then return end
  self.dispatching=true;local rounds=0
  while next(self.pending) and not self.closed do
   rounds=rounds+1
   if rounds>64 then table.clear(self.pending);warn("[NExisUI] State notification cycle stopped");break end
   local changes=self.pending;self.pending={};self.revision=self.revision+1
   self.changed:Fire(changes,self.revision)
  end
  self.dispatching=false
 end
 function Store:Set(key,value)
  if self.closed or not keyOk(key) or not valueOk(value) then return false,"Invalid state value" end
  if self.values[key]==value then return true end
  local previous=self.values[key];local d=self.pending[key]
  if d then previous=d.Previous end
  self.values[key]=value
  self.pending[key]=previous~=value and {Previous=previous,Value=value} or nil
  self:_flush();return true
 end
 function Store:Transaction(fn)
  if self.closed or type(fn)~="function" then return false,"Invalid transaction" end
  local before,pending=self:Snapshot(),copyDict(self.pending)
  self.depth=self.depth+1;local ok,err=pcall(fn,self);self.depth=self.depth-1
  if not ok or err==false then self.values=before;self.pending=pending;return false,ok and "Transaction rejected" or tostring(err) end
  self:_flush();return true
 end
 function Store:Patch(values)
  if type(values)~="table" then return false,"Expected values table" end
  for key,v in pairs(values) do if not keyOk(key) or not valueOk(v) then return false,"Invalid state value" end end
  return self:Transaction(function(s) for key,v in pairs(values) do s:Set(key,v) end end)
 end
 function Store:Bind(owner,key,apply)
  assert(owner and type(apply)=="function","Expected owner and apply callback")
  local scope=self.ui:CreateScope(owner)
  local c=self:Subscribe(key,apply,true)
  scope:Track(c);return scope
 end
 function Store:Destroy()
  if self.closed then return end;self.closed=true;self.changed:Destroy();table.clear(self.pending)
  self.ui.stateStores[self]=nil
  if self.name and self.ui.namedStates[self.name]==self then self.ui.namedStates[self.name]=nil end
 end
 function NExisUI:CreateState(initial,name)
  assert(not self.unloaded and not self.releaseClosing and not self.frameworkClosing,"UI unavailable")
  self.stateStores=self.stateStores or {};self.namedStates=self.namedStates or {}
  if name~=nil then assert(keyOk(name) and not self.namedStates[name],"Duplicate or invalid state name") end
  local values={}
  for k,v in pairs(initial or {}) do assert(keyOk(k) and valueOk(v),"Invalid initial state");values[k]=v end
  local s=setmetatable({ui=self,name=name,values=values,pending={},depth=0,revision=0,changed=NExisUI.CreateSignal()},Store)
  self.stateStores[s]=true;if name then self.namedStates[name]=s end;return s
 end
 function NExisUI:GetState(name) return self.namedStates and self.namedStates[name] end
 function NExisUI.ComponentContext:BindState(store,key,apply)
  assert(store.ui==self.ui,"State belongs to another UI")
  local c=store:Subscribe(key,apply,true);self:OnCleanup(function() c:Disconnect() end);return c
 end
 function Panel:StateLabel(store,key,formatter)
  assert(store.ui==self.ui,"State belongs to another UI")
  local label=self:Label("")
  store:Bind(label,key,function(v) label.Text=tostring(formatter and formatter(v) or (v==nil and "" or v)) end)
  return label
 end
 local old=NExisUI._cleanup
 function NExisUI:_cleanup()
  local all={};for s in pairs(self.stateStores or {}) do table.insert(all,s) end;for _,s in ipairs(all) do s:Destroy() end
  return old(self)
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.ReactiveState=true;return c end
end

-- v3.1.0: declarative, state-backed forms using native standard controls.
do
 NExisUI.VERSION="3.1.0"
 local Form={};Form.__index=Form
 local types={text=true,number=true,slider=true,boolean=true,choice=true,readonly=true}
 local function normalize(f,v)
  local t=f.Type
  if t=="number" or t=="slider" then
   v=finite(tonumber(v),nil);if v==nil then return false,"Expected number" end
   local lo,hi=finite(f.Min,0),finite(f.Max,100);hi=math.max(lo,hi)
   local step=math.max(.000001,finite(f.Step,1));v=math.clamp(v,lo,hi)
   v=v==hi and hi or math.clamp(lo+math.floor((v-lo)/step+.5)*step,lo,hi)
  elseif t=="boolean" then if type(v)~="boolean" then return false,"Expected boolean" end
  elseif t=="choice" then if not table.find(f.Options or {},v) then return false,"Unknown option" end
  else if v==nil then v="" end;if type(v)~="string" then return false,"Expected text" end end
  if f.Required and v=="" then return false,"Required" end
  if f.Validate then local ok,accepted,msg=pcall(f.Validate,v);if not ok or accepted==false then return false,tostring(ok and (msg or "Invalid value") or accepted) end end
  return true,v
 end
 local function validateStored(f,v)
  local ok,normalized=normalize(f,v)
  if ok and normalized~=v then return false,"Value does not match allowed range, step or type" end
  return ok,normalized
 end
 function Form:Get(id) return self.store:Get(id) end
 function Form:GetValues() local out={};for _,f in ipairs(self.fields) do out[f.Id]=self:Get(f.Id) end;return out end
 function Form:GetControl(id) local entry=self.entries[id];return entry and entry.control end
 function Form:_error(id,msg)
  local entry=self.entries[id];if not entry then return end
  entry.error.Text=msg or "";entry.error.Parent.Visible=msg~=nil
  entry.error.Parent.Size=size(-5,msg and 22 or 0)
 end
 function Form:Set(id,value)
  if self.closed then return false,"Form destroyed" end
  local f=self.byId[id];if not f or f.Type=="readonly" then return false,"Unknown or read-only field" end
  local entry=self.entries[id];local ok,v=normalize(f,value)
  if not ok then entry.invalid=v;self:_error(id,v);return false,v end
  entry.invalid=nil;self:_error(id,nil)
  local changed=self.store:Get(id)~=v
  local success,err=self.store:Set(id,v);if success and not changed then entry.apply(v) end
  return success,err
 end
 function Form:Validate()
  local errors={}
  for _,f in ipairs(self.fields) do
   local entry=self.entries[f.Id];local ok,msg=validateStored(f,self:Get(f.Id))
   if entry.invalid then ok=false;msg=entry.invalid end
   self:_error(f.Id,not ok and msg or nil);if not ok then errors[f.Id]=msg end
  end
  return next(errors)==nil,errors
 end
 function Form:Reset()
  if self.closed then return false end
  for _,entry in pairs(self.entries) do entry.invalid=nil end
  local ok=self.store:Patch(self.defaults)
  for _,f in ipairs(self.fields) do self.entries[f.Id].apply(self:Get(f.Id)) end
  self:Validate();return ok
 end
 function Form:Submit()
  if self.closed then return false end
  local ok,errors=self:Validate();if not ok then return false,errors end
  call(self.onSubmit,self:GetValues());return true
 end
 function Form:Destroy()
  if self.closed then return end;self.closed=true
  if self.scope then self.scope:Destroy() end
  if self.owned then self.store:Destroy() end
  if self.row.Parent and not self.destroying then discard(self.ui,self.row) end
 end
 function Panel:Form(schema,options)
  options=options or {};assert(type(schema)=="table" and #schema<=100,"Invalid form schema")
  local ui=self.ui;local fields,byId,defaults={},{},{}
  for _,raw in ipairs(schema) do
   local f=copyDict(raw);f.Type=f.Type or "text"
   assert(type(f.Id)=="string" and #f.Id>0 and #f.Id<=120 and not byId[f.Id] and types[f.Type],"Invalid or duplicate field")
   if f.Type=="choice" then assert(type(f.Options)=="table" and #f.Options>0,"Choice requires options");for _,v in ipairs(f.Options) do assert(type(v)=="string","Choice options must be text") end end
   local default=f.Default
   if default==nil then if f.Type=="boolean" then default=false elseif f.Type=="number" or f.Type=="slider" then default=finite(f.Min,0) elseif f.Type=="choice" then default=f.Options[1] else default="" end end
   local ok,v=normalize(f,default);assert(ok or (f.Type=="text" and default==""),tostring(v))
   if ok then defaults[f.Id]=v else defaults[f.Id]="" end;byId[f.Id]=f;table.insert(fields,f)
  end
  local store=options.State or ui:CreateState(defaults);assert(store.ui==ui and not store.closed,"Invalid form state")
  local row=self:_row(1);row.AutomaticSize=Enum.AutomaticSize.Y
  local inner=ui:_frame(row,{Size=size(0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
  list(inner,4)
  -- Only row allocation is redirected; slider gesture ownership stays on the real panel.
  local panel=self
  local host=setmetatable({ui=ui,items=0},{__index=function(_,k) if k=="body" or k=="tab" then return panel[k] end;return Panel[k] end})
  function host:_row(h) self.items=self.items+1;return ui:_frame(inner,{Size=size(-5,h),LayoutOrder=self.items,BackgroundTransparency=1}) end
  local form=setmetatable({ui=ui,row=row,store=store,owned=options.State==nil,fields=fields,byId=byId,defaults=defaults,entries={},onSubmit=options.OnSubmit},Form)
  form.scope=ui:CreateScope(row)
  row.Destroying:Connect(function() form.destroying=true;form:Destroy() end)
  for _,f in ipairs(fields) do
   local id,label=f.Id,f.Label or f.Id;local value=store:Get(id)
   if value==nil then value=defaults[id];store:Set(id,value) end
   
   local control,apply
   local function edit(v) form:Set(id,v) end
   if f.Type=="number" then control=host:InputNumber(label,f.Min,f.Max,value,edit,f.Step)
   elseif f.Type=="slider" then control=host:Slider(label,f.Min,f.Max,value,edit,f.Step)
   elseif f.Type=="boolean" then control=host:Checkbox(label,value,edit)
   elseif f.Type=="choice" then control=host:Dropdown(label,f.Options,value,edit)
   elseif f.Type=="readonly" then control=host:Label(label..": "..tostring(value));apply=function(v) control.Text=label..": "..tostring(v or "") end
   else control=host:Input(label,f.Placeholder or "",edit);control.Text=tostring(value or "");apply=function(v) control.Text=tostring(v or "") end end
   if not apply then apply=function(v) control:Set(v,true) end end
   local err=host:Label("");ui:_paint(err,"TextColor3","accent");err.Parent.AutomaticSize=Enum.AutomaticSize.None
   form.entries[id]={control=control,error=err,apply=apply};form:_error(id,nil)
   form.scope:Track(store:Subscribe(id,function(v)
    local ok,msg=validateStored(f,v);form.entries[id].invalid=nil;if ok then apply(msg);form:_error(id,nil) else form:_error(id,msg) end
   end,true))
  end
  if options.SubmitText~=false then host:Button(options.SubmitText or "Apply",function() form:Submit() end,"primary") end
  if options.ResetButton then host:Button("Reset",function() form:Reset() end) end
  return form
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.DeclarativeForms=true;return c end
end

-- v3.2.0: interactive node canvas, rendered with retained DrawList primitives.
do
 NExisUI.VERSION="3.2.0"
 local Canvas={};Canvas.__index=Canvas
 local function coord(v) return math.clamp(finite(v,0),-3000,3000) end
 function Canvas:WorldToScreen(x,y) return x*self.zoom+self.panX,y*self.zoom+self.panY end
 function Canvas:ScreenToWorld(x,y) return (x-self.panX)/self.zoom,(y-self.panY)/self.zoom end
 function Canvas:GetView() return {Zoom=self.zoom,X=self.panX,Y=self.panY} end
 function Canvas:SetView(zoom,x,y)
  if self.closed then return false end
  self.zoom=bounded(zoom,self.zoom,.25,3);self.panX=coord(x);self.panY=coord(y);self:Refresh();return true
 end
 function Canvas:ZoomAt(zoom,x,y)
  local wx,wy=self:ScreenToWorld(x,y);zoom=bounded(zoom,self.zoom,.25,3)
  return self:SetView(zoom,x-wx*zoom,y-wy*zoom)
 end
 function Canvas:GetNode(id) local n=self.byId[id];return n and copyDict(n) end
 function Canvas:GetNodes() local out={};for _,n in ipairs(self.nodes) do table.insert(out,copyDict(n)) end;return out end
 function Canvas:GetEdges() local out={};for _,e in ipairs(self.edges) do table.insert(out,copyDict(e)) end;return out end
 function Canvas:AddNode(spec)
  if self.closed or type(spec)~="table" or type(spec.Id)~="string" or #spec.Id==0 or #spec.Id>80 or self.byId[spec.Id] or #self.nodes>=80 then return false end
  local n={Id=spec.Id,Title=tostring(spec.Title or spec.Id),X=coord(spec.X),Y=coord(spec.Y),Width=bounded(spec.Width,128,60,300),Height=bounded(spec.Height,54,28,180)}
  self.byId[n.Id]=n;table.insert(self.nodes,n);self:Refresh();return true
 end
 function Canvas:RemoveNode(id)
  local n=self.byId[id];if not n then return false end
  self.byId[id]=nil;table.remove(self.nodes,table.find(self.nodes,n))
  for i=#self.edges,1,-1 do local e=self.edges[i];if e.From==id or e.To==id then table.remove(self.edges,i) end end
  if self.selected==id then self.selected=nil;call(self.onSelect,nil) end
  self:Refresh();return true
 end
 function Canvas:ConnectNodes(from,to)
  if self.closed or from==to or not self.byId[from] or not self.byId[to] or #self.edges>=200 then return false end
  for _,e in ipairs(self.edges) do if e.From==from and e.To==to then return false end end
  table.insert(self.edges,{From=from,To=to});self:Refresh();return true
 end
 function Canvas:DisconnectNodes(from,to)
  for i,e in ipairs(self.edges) do if e.From==from and e.To==to then table.remove(self.edges,i);self:Refresh();return true end end;return false
 end
 function Canvas:MoveNode(id,x,y,silent)
  local n=self.byId[id];if not n or self.closed then return false end
  n.X,n.Y=coord(x),coord(y);self:Refresh()
  if not silent then call(self.onMove,id,n.X,n.Y) end;return true
 end
 function Canvas:Select(id)
  if id~=nil and not self.byId[id] then return false end
  if self.selected~=id then self.selected=id;self:Refresh();call(self.onSelect,id) end;return true
 end
 function Canvas:GetSelected() return self.selected end
 function Canvas:HitTest(x,y)
  local wx,wy=self:ScreenToWorld(x,y)
  for i=#self.nodes,1,-1 do local n=self.nodes[i];if wx>=n.X and wx<=n.X+n.Width and wy>=n.Y and wy<=n.Y+n.Height then return n.Id end end
 end
 function Canvas:Refresh()
  if self.closed then return end
  local d=self.draw;local z=self.zoom
  local w,h=math.min(3000,self.row.AbsoluteSize.X),math.min(2000,self.row.AbsoluteSize.Y)
  d:Begin()
  local step=math.max(24,40*z);local gx,gy=self.panX%step,self.panY%step
  for x=gx,w,step do d:Line(x,0,x,h,{Color="border",Opacity=.35}) end
  for y=gy,h,step do d:Line(0,y,w,y,{Color="border",Opacity=.35}) end
  for _,e in ipairs(self.edges) do
   local a,b=self.byId[e.From],self.byId[e.To]
   local ax,ay=self:WorldToScreen(a.X+a.Width,a.Y+a.Height/2);local bx,by=self:WorldToScreen(b.X,b.Y+b.Height/2)
   local mid=(ax+bx)/2;d:Polyline({{ax,ay},{mid,ay},{mid,by},{bx,by}},{Color="muted",Thickness=2})
  end
  for _,n in ipairs(self.nodes) do
   local x,y=self:WorldToScreen(n.X,n.Y);local nw,nh=n.Width*z,n.Height*z
   if x+nw>=0 and y+nh>=0 and x<=w and y<=h then
    d:RectFilled(x,y,nw,nh,{Color="field"})
    d:Rect(x,y,nw,nh,{Color=self.selected==n.Id and "accent" or "border",Thickness=self.selected==n.Id and 2 or 1})
    d:Text(x+5*z,y,n.Title,{Width=math.max(0,nw-10*z),Height=nh,TextSize=math.clamp(14*z,8,24),Color="text"})
   end
  end
  d:End()
 end
 function Canvas:Destroy()
  if self.closed then return end;self.closed=true;self.scope:Destroy()
  self.draw:Destroy()
  if not self.destroying and self.row.Parent then discard(self.ui,self.row) end
 end
 function Panel:NodeCanvas(options)
  options=options or {};local ui=self.ui
  local row=self:_row(bounded(options.Height,300,80,1200));ui:_paint(row,"BackgroundColor3","background");row.BackgroundTransparency=0
  local d=ui:CreateDrawList(row,{Limit=1024})
  local c=setmetatable({ui=ui,row=row,draw=d,nodes={},byId={},edges={},zoom=1,panX=0,panY=0,onMove=options.OnMove,onSelect=options.OnSelect},Canvas)
  c.scope=ui:CreateScope(row)
  row.Destroying:Connect(function() c.destroying=true;c:Destroy() end)
  local hit=d:GetCanvas();local id,sx,sy
  -- All hit testing goes through one pointer router; no per-node listeners.
  c.scope:Interact(hit,{
   OnDown=function(e)
    id=c:HitTest(e.LocalPosition.X,e.LocalPosition.Y);c:Select(id)
    local n=id and c.byId[id];sx=n and n.X or c.panX;sy=n and n.Y or c.panY
   end,
   OnDrag=function(e)
    if id then c:MoveNode(id,sx+e.Delta.X/c.zoom,sy+e.Delta.Y/c.zoom,true)
    else c:SetView(c.zoom,sx+e.Delta.X,sy+e.Delta.Y) end
   end,
   OnDragEnd=function(_,cancelled)
    if cancelled then if id then c:MoveNode(id,sx,sy,true) else c:SetView(c.zoom,sx,sy) end
    elseif id and c.byId[id] then local n=c.byId[id];call(c.onMove,id,n.X,n.Y) end
   end
  },{DragThreshold=3})
  c.scope:Connect(row:GetPropertyChangedSignal("AbsoluteSize"),function() c:Refresh() end)
  for _,n in ipairs(options.Nodes or {}) do c:AddNode(n) end
  for _,e in ipairs(options.Edges or {}) do c:ConnectNodes(e.From,e.To) end
  c:Refresh();return c
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.NodeCanvas=true;return c end
end

-- v3.3.0: named in-memory layouts with topology validation and adaptive chrome.
do
 NExisUI.VERSION="3.3.0"
 local function address(p) return {Tab=p.tab.name,Id=p.id} end
 local function resolve(ui,a) local t=ui:GetTab(a.Tab);return t and t:GetPanel(a.Id) end
 local function layoutName(name) return type(name)=="string" and #name>0 and #name<=64 end
 local function clone(value)
  if type(value)~="table" then return value end;local out={};for k,v in pairs(value) do out[k]=clone(v) end;return out
 end
 function NExisUI:SaveLayoutPreset(name)
  if self.unloaded or not layoutName(name) then return false,"Invalid preset name" end
  self.layoutPresets=self.layoutPresets or {}
  local count=0;for _ in pairs(self.layoutPresets) do count=count+1 end
  if count>=40 and not self.layoutPresets[name] then return false,"Preset limit reached" end
  local snapshot={Layout=self:GetLayout(),Tabs={},Panels={},Groups={}}
  local groups={}
  for _,t in ipairs(self.tabs) do
   table.insert(snapshot.Tabs,t.name)
   for _,p in ipairs(t.panels) do
    if p:IsFullscreen() then return false,"Restore fullscreen docks before saving a preset" end
    local a=address(p);a.AlwaysOnTop=p:IsAlwaysOnTop();table.insert(snapshot.Panels,a)
    if p.floatingGroup and not groups[p.floatingGroup] then
     groups[p.floatingGroup]=true;local members={}
     for _,member in ipairs(p.floatingGroup.panels) do table.insert(members,address(member)) end
     if #members>1 then table.insert(snapshot.Groups,members) end
    end
   end
  end
  self.layoutPresets[name]=clone(snapshot);return true
 end
 function NExisUI:GetLayoutPresets()
  local names={};for n in pairs(self.layoutPresets or {}) do table.insert(names,n) end;table.sort(names);return names
 end
 function NExisUI:GetLayoutPreset(name)
  local preset=self.layoutPresets and self.layoutPresets[name];return preset and clone(preset)
 end
 function NExisUI:DeleteLayoutPreset(name)
  if not self.layoutPresets or not self.layoutPresets[name] then return false end;self.layoutPresets[name]=nil;return true
 end
 function NExisUI:LoadLayoutPreset(name)
  local p=self:GetLayoutPreset(name);if not p or self.unloaded then return false,"Unknown preset" end
  if #p.Tabs~=#self.tabs then return false,"Tab topology changed" end
  for _,t in ipairs(p.Tabs) do if not self:GetTab(t) then return false,"Tab topology changed" end end
  local count=0;for _,t in ipairs(self.tabs) do count=count+#t.panels end
  if count~=#p.Panels then return false,"Dock topology changed" end
  for _,a in ipairs(p.Panels) do if not resolve(self,a) then return false,"Dock topology changed" end end
  local ok,err=self:ApplyLayout(p.Layout);if not ok then return false,err end
  for _,a in ipairs(p.Panels) do resolve(self,a):SetAlwaysOnTop(a.AlwaysOnTop) end
  for _,group in ipairs(p.Groups) do local members={};for _,a in ipairs(group) do table.insert(members,resolve(self,a)) end;self:CreateFloatingGroup(members) end
  -- A running responsive rule owns chrome navigation/density.
  if self.responsiveLayout then self.responsiveLayout.band=nil;self.responsiveLayout:Refresh() end
  return true
 end
 local Responsive={};Responsive.__index=Responsive
 function Responsive:Refresh(width)
  if self.closed or self.applying then return false end
  width=finite(width,self.ui.main.AbsoluteSize.X)
  local band=0
  for i,r in ipairs(self.rules) do if width<=r.MaxWidth then band=i;break end end
  if band==self.band then return false end
  self.band=band;self.applying=true
  local r=self.rules[band];local navigation=r and r.Navigation or self.originalNavigation
  local density=r and r.Density or self.originalDensity
  self.ui:PatchAppearance({navigation=navigation});self.ui:SetDensity(density)
  self.applying=false;call(self.onChange,band,width);return true
 end
 function Responsive:Destroy(restore)
  if self.closed then return end;self.closed=true;self.scope:Destroy()
  if self.ui.responsiveLayout==self then self.ui.responsiveLayout=nil end
  if restore~=false and not self.ui.unloaded then self.ui:PatchAppearance({navigation=self.originalNavigation});self.ui:SetDensity(self.originalDensity) end
 end
 function NExisUI:SetResponsiveLayout(rules,onChange)
  if type(rules)~="table" or #rules>12 then return nil,"Invalid responsive rules" end
  local clean={};local seen={}
  for _,r in ipairs(rules) do
   if type(r)~="table" or not finite(r.MaxWidth,nil) or r.MaxWidth<=0 or seen[r.MaxWidth] or (r.Navigation and r.Navigation~="Top" and r.Navigation~="Left" and r.Navigation~="Right") or (r.Density and not DENSITY[r.Density]) then return nil,"Invalid breakpoint" end
   seen[r.MaxWidth]=true;table.insert(clean,copyDict(r))
  end
  table.sort(clean,function(a,b) return a.MaxWidth<b.MaxWidth end)
  if self.responsiveLayout then self.responsiveLayout:Destroy() end
  local r=setmetatable({ui=self,rules=clean,originalNavigation=self:GetAppearance().navigation,originalDensity=self.density or "Comfortable",onChange=onChange},Responsive)
  r.scope=self:CreateScope(self.main);self.responsiveLayout=r
  r.scope:Connect(self.main:GetPropertyChangedSignal("AbsoluteSize"),function() r:Refresh() end)
  r:Refresh();return r
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.responsiveLayout then self.responsiveLayout:Destroy(false) end
  self.layoutPresets={};return cleanup(self)
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.LayoutPresets=true;c.ResponsiveLayout=true;return c end
end

-- v3.4.0: cooperative visible-only update scheduler and runtime instrumentation.
do
 NExisUI.VERSION="3.4.0"
 local Job={};Job.__index=Job
 local function ownerVisible(owner)
  if not owner then return true end
  local obj=owner
  while obj do
   if obj:IsA("GuiObject") and not obj.Visible then return false end
   if obj:IsA("ScreenGui") and obj.Enabled==false then return false end
   obj=obj.Parent
  end
  return owner.Parent~=nil
 end
 function Job:Pause() self.paused=true;return self end
 function Job:Resume() self.paused=false;self.elapsed=self.interval;return self end
 function Job:SetInterval(interval) self.interval=bounded(interval,self.interval,.016,60);return self end
 function Job:GetStats() return {Runs=self.runs,Errors=self.errors,TotalMs=self.totalMs,MaxMs=self.maxMs,Paused=self.paused} end
 function Job:Destroy()
  if self.closed then return end;self.closed=true
  if self.ownerConnection then self.ownerConnection:Disconnect();self.ownerConnection=nil end
  local ui=self.ui;local i=table.find(ui.updateJobs,self);if i then table.remove(ui.updateJobs,i) end
  if #ui.updateJobs==0 and ui.updateClock then ui.updateClock:Disconnect();ui.updateClock=nil end
 end
 function NExisUI:SetUpdateBudget(maxJobs,maxMs)
  self.updateMaxJobs=math.floor(bounded(maxJobs,12,1,100));self.updateMaxMs=bounded(maxMs,3,.1,30);return self
 end
 function NExisUI:_stepUpdates(dt)
  if self.updatingJobs or self.unloaded then return end
  local jobs=self.updateJobs or {};if #jobs==0 then return end
  self.updatingJobs=true;local start=os.clock();local count=0;local maxJobs=self.updateMaxJobs or 12;local maxMs=self.updateMaxMs or 3
  -- Snapshot keeps additions/removals from invalidating iteration. Rotate start for fairness.
  local copy={};for i,j in ipairs(jobs) do copy[i]=j end
  for _,j in ipairs(copy) do
   if not j.closed then
    if not j.paused and (not j.visibleOnly or ownerVisible(j.owner or self.main)) then j.elapsed=math.min(60,j.elapsed+math.max(0,finite(dt,0)))
    else j.elapsed=math.min(j.elapsed,j.interval) end
   end
  end
  local first=(self.updateCursor or 0)%#copy+1;local visited=0
  for i=0,#copy-1 do
   if count>=maxJobs or (count>0 and (os.clock()-start)*1000>=maxMs) then break end
   visited=visited+1
   local j=copy[(first+i-1)%#copy+1]
   if not j.closed and not j.paused and j.elapsed>=j.interval and (not j.visibleOnly or ownerVisible(j.owner or self.main)) then
    local elapsed=j.elapsed;j.elapsed=0;local begin=os.clock()
    local ok,err=pcall(j.callback,elapsed,j);local ms=(os.clock()-begin)*1000
    j.runs=j.runs+1;j.totalMs=j.totalMs+ms;j.maxMs=math.max(j.maxMs,ms)
    if not ok then j.errors=j.errors+1;j.paused=true;warn("[NExisUI update] "..tostring(err)) end
    count=count+1
   end
  end
  self.updateCursor=(first+visited-1)%#copy;self.updatingJobs=false
  self.updateLastMs=(os.clock()-start)*1000;self.updateLastRuns=count
 end
 function NExisUI:ScheduleUpdate(interval,callback,options)
  options=options or {};assert(not self.unloaded and not self.releaseClosing and not self.frameworkClosing and type(callback)=="function","Invalid update job")
  local owner=options.Owner
  assert(not owner or owner==self.root or owner:IsDescendantOf(self.root),"Owner outside UI")
  self.updateJobs=self.updateJobs or {};assert(#self.updateJobs<256,"Update job limit reached")
  interval=bounded(interval,.25,.016,60)
  local j=setmetatable({ui=self,owner=owner,callback=callback,interval=interval,elapsed=options.Immediate==false and 0 or interval,
   visibleOnly=options.VisibleOnly~=false,runs=0,errors=0,totalMs=0,maxMs=0,paused=false},Job)
  table.insert(self.updateJobs,j)
  if owner then j.ownerConnection=owner.Destroying:Connect(function() j:Destroy() end) end
  if not self.updateClock then self.updateClock=RunService.Heartbeat:Connect(function(dt) self:_stepUpdates(dt) end) end
  return j
 end
 function Panel:LiveStat(name,get,interval)
  assert(type(get)=="function","Expected getter")
  local row=self:_row(24);local ui=self.ui
  ui:_text(row,name,{Size=UDim2.new(.5,0,1,0)},"muted")
  local value=ui:_text(row,"",{Position=UDim2.fromScale(.5,0),Size=UDim2.fromScale(.5,1),TextXAlignment=Enum.TextXAlignment.Right})
  local job=ui:ScheduleUpdate(interval or .5,function() local text=tostring(get());if value.Text~=text then value.Text=text end end,{Owner=row})
  return value,job
 end
 function NExisUI.ComponentContext:ScheduleUpdate(interval,callback,options)
  options=copyDict(options);options.Owner=self.root
  local job=self.ui:ScheduleUpdate(interval,callback,options);self:OnCleanup(function() job:Destroy() end);return job
 end
 local diag=NExisUI.GetDiagnostics
 function NExisUI:GetDiagnostics()
  local d=diag(self);d.stateStores=0;d.stateSubscribers=0;d.updateJobs=#(self.updateJobs or {});d.updateRuns=0;d.updateErrors=0;d.updateLastMs=self.updateLastMs or 0
  d.layoutPresets=#self:GetLayoutPresets()
  for s in pairs(self.stateStores or {}) do d.stateStores=d.stateStores+1;d.stateSubscribers=d.stateSubscribers+#s.changed.listeners end
  for _,j in ipairs(self.updateJobs or {}) do d.updateRuns=d.updateRuns+j.runs;d.updateErrors=d.updateErrors+j.errors end
  return d
 end
 local validate=NExisUI.ValidateInvariants
 function NExisUI:ValidateInvariants()
  local ok,issues=validate(self)
  for s in pairs(self.stateStores or {}) do if s.closed or s.ui~=self then table.insert(issues,"State registry mismatch") end end
  for _,j in ipairs(self.updateJobs or {}) do if j.closed or j.ui~=self then table.insert(issues,"Update job registry mismatch") end end
  return ok and #issues==0,issues
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  local jobs=self.updateJobs or {};for i=#jobs,1,-1 do jobs[i]:Destroy() end
  return cleanup(self)
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.UpdateScheduler=true;c.ExtendedDiagnostics=true;return c end
end


-- v3.5.0: local motion profiles and built-in UI transitions.
do
 NExisUI.VERSION="3.5.0"
 local effects={"Page","Window","Popup","PopupExit","Dialog","Dock","Stack","Sidebar","Toast","ToastExit","Hover","Press","Toggle"}
 local default={
  Page={Duration=.24,Distance=36,Opacity=.88,Direction="Auto",Mode="SlideFade"},
  Window={Duration=.24,Distance=24,Opacity=.92,Direction="Down",Mode="SlideFade"},
  Popup={Duration=.16,Distance=12,Opacity=.68,Direction="Up",Mode="SlideFade"},
  PopupExit={Duration=.12,Distance=8,Opacity=.85,Direction="Up",Mode="SlideFade"},
  Dialog={Duration=.22,Distance=24,Opacity=.9,Direction="Down",Mode="SlideFade"},
  Dock={Duration=.18,Distance=14,Opacity=.55,Direction="Up",Mode="SlideFade"},
  Stack={Duration=.18,Distance=18,Opacity=.65,Direction="Right",Mode="SlideFade"},
  Sidebar={Duration=.16,Distance=10,Opacity=.68,Direction="Left",Mode="SlideFade"},
  Toast={Duration=.23,Distance=50,Opacity=.85,Direction="Right",Mode="SlideFade"},
  ToastExit={Duration=.16,Distance=40,Opacity=.9,Direction="Right",Mode="SlideFade"},
  Hover={Duration=.12,Distance=0,Opacity=.085,Direction="Auto",Mode="Fade"},
  Press={Duration=.075,Distance=0,Opacity=.17,Direction="Auto",Mode="Fade"},
  Toggle={Duration=.15,Distance=0,Opacity=0,Direction="Auto",Mode="Slide"},
 }
 local modes={None=true,Slide=true,Fade=true,SlideFade=true}
 local directions={Auto=true,Left=true,Right=true,Up=true,Down=true}
 local easing={
  Linear=function(t) return t end,
  InQuad=function(t) return t*t end,
  OutQuad=function(t) return 1-(1-t)^2 end,
  InOutQuad=function(t) return t<.5 and 2*t*t or 1-(-2*t+2)^2/2 end,
  OutCubic=function(t) return 1-(1-t)^3 end,
  InOutCubic=function(t) return t<.5 and 4*t^3 or 1-(-2*t+2)^3/2 end,
  OutExpo=function(t) return t==1 and 1 or 1-2^(-10*t) end,
  InOutSine=function(t) return -(math.cos(math.pi*t)-1)/2 end,
  OutBack=function(t) return 1+2.70158*(t-1)^3+1.70158*(t-1)^2 end,
 }
 local function profile(name)
  local out={Enabled=name~="Off",Speed=1}
  for _,kind in ipairs(effects) do
   local c=copyDict(default[kind]);c.Enabled=true;c.Easing="OutCubic";c.Delay=0
   if name=="Quick" then c.Duration=c.Duration*.6;c.Distance=c.Distance*.65
   elseif name=="Subtle" then c.Distance=c.Distance*.4;c.Opacity=c.Opacity*.65
   elseif name=="Fade" and kind~="Toggle" then c.Mode="Fade";c.Distance=0 end
   out[kind]=c
  end
  return out
 end
 local function cloneConfig(c)
  local out={Enabled=c.Enabled,Speed=c.Speed}
  for _,kind in ipairs(effects) do out[kind]=copyDict(c[kind]) end
  return out
 end
 local function options(ui) return ui.motionOptions or profile("Smooth") end
 local function config(ui,kind,override)
  if not ui.motionReady or ui.motionSuspended or ui.motionEnabled==false or ui.unloaded or ui.releaseClosing or ui.frameworkClosing then return end
  local m=options(ui);local c=m[kind]
  if override then c=copyDict(c);for k,v in pairs(override) do c[k]=v end end
  if m.Enabled==false or not c or not c.Enabled or c.Mode=="None" or (c.Duration==0 and c.Delay==0) then return end
  return c,m.Speed
 end
 local function alive(obj) return obj and obj.Parent~=nil end
 local function finish(ui,key)
  local record=ui.uiMotion and ui.uiMotion[key]
  if record and record.animation then record.animation:Finish() end
 end
 local function finishAll(ui,kind)
  local records={};for _,r in pairs(ui.uiMotion or {}) do if not kind or r.kind==kind then table.insert(records,r) end end
  for _,r in ipairs(records) do if r.animation then r.animation:Finish() end end
 end
 local function clearTints(ui)
  for b,obj in pairs(ui.motionTints or {}) do if alive(obj) then discard(ui,obj) end;ui.motionTints[b]=nil end
 end
 local function ratio(c,t)
  if t<=0 then return 0 elseif t>=1 then return 1 end
  local fn=type(c.Easing)=="function" and c.Easing or easing[c.Easing] or easing.OutCubic
  local ok,v=pcall(fn,t)
  return ok and math.clamp(finite(v,t),-.5,1.5) or t
 end
 local function run(ui,key,kind,owner,c,speed,apply,done)
  finish(ui,key)
  local record={kind=kind,key=key,owner=owner};ui.uiMotion=ui.uiMotion or {};ui.uiMotion[key]=record
  local function complete(state)
   if ui.uiMotion[key]~=record then return end
   ui.uiMotion[key]=nil
   call(done,state)
  end
  record.animation=ui:_startAnimation(record,function(t) apply(ratio(c,t),t) end,{
   Duration=c.Duration/speed,Delay=c.Delay/speed,Easing="Linear",OnComplete=complete
  },owner)
  return record
 end
 local function shifted(base,x,y)
  return UDim2.new(base.X.Scale,base.X.Offset+x,base.Y.Scale,base.Y.Offset+y)
 end
 local function delta(c,forward,vertical)
  local d=c.Direction
  if d=="Auto" then if vertical then d=forward==false and "Up" or "Down" else d=forward==false and "Left" or "Right" end end
  if d=="Left" then return -c.Distance,0 elseif d=="Right" then return c.Distance,0
  elseif d=="Up" then return 0,-c.Distance else return 0,c.Distance end
 end
 local function overlay(ui,parent,color,block)
  local cover=make("Frame",{Name="NExisUIMotionCover",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
   ZIndex=10000,Active=block==true,Selectable=false},parent)
  ui:_paint(cover,"BackgroundColor3",color or "background")
  return cover
 end
 -- Transform a content frame within its existing clipped container.
 -- The cover is a themed fade-to-surface (not CanvasGroup alpha); no cached texture.
 local function reveal(ui,key,kind,surface,moving,forward,exit,onDone,block)
  finish(ui,key)
  local c,speed=config(ui,kind)
  if not c or not alive(surface) then call(onDone);return false end
  local slide=(c.Mode=="Slide" or c.Mode=="SlideFade") and moving and alive(moving)
  local fade=c.Mode=="Fade" or c.Mode=="SlideFade"
  local base=slide and moving.Position or nil
  local x,y=delta(c,forward,kind=="Page" and ui.appearance and ui.appearance.navigation~="Top");if not slide then x,y=0,0 end
  local cover=(fade or block) and overlay(ui,surface,"background",block) or nil
  -- A motion cover attached to a ScrollingFrame must follow its canvas.
  if cover and surface:IsA("ScrollingFrame") then cover.Position=offset(surface.CanvasPosition.X,surface.CanvasPosition.Y);cover.Size=offset(surface.AbsoluteSize.X,surface.AbsoluteSize.Y) end
  if not exit and slide then moving.Position=shifted(base,x,y) end
  if cover then cover.BackgroundTransparency=fade and (exit and 1 or 1-c.Opacity) or 1 end
  run(ui,key,kind,surface,c,speed,function(t)
   local amount=exit and t or 1-t
   if slide and alive(moving) then moving.Position=shifted(base,x*amount,y*amount) end
   if alive(cover) then cover.BackgroundTransparency=fade and math.clamp(1-c.Opacity*amount,0,1) or 1 end
  end,function(state)
   if slide and alive(moving) then moving.Position=base end
   if alive(cover) then discard(ui,cover) end
   if state~="cancelled" then call(onDone) end
  end)
  return true
 end
 function NExisUI:GetMotionOptions() return cloneConfig(options(self)) end
 function NExisUI:GetMotionEffects() return {table.unpack(effects)} end
 function NExisUI:GetMotionProfiles() return {"Smooth","Quick","Subtle","Fade","Off"} end
 function NExisUI:GetMotionProfile() return self.motionProfile or "Smooth" end
 function NExisUI:GetMotionEasings() return {"Linear","InQuad","OutQuad","InOutQuad","OutCubic","InOutCubic","OutExpo","InOutSine","OutBack"} end
 function NExisUI:SetMotionOptions(patch)
  if type(patch)~="table" or self.unloaded then return false,"Invalid motion options" end
  local nextOptions=cloneConfig(options(self))
  for k,v in pairs(patch) do
   if k=="Enabled" then if type(v)~="boolean" then return false,"Enabled must be boolean" end;nextOptions.Enabled=v
   elseif k=="Speed" then if not finite(v,nil) or v<.1 or v>4 then return false,"Speed must be 0.1–4" end;nextOptions.Speed=v
   elseif nextOptions[k] then
    if type(v)~="table" then return false,"Expected effect table" end
    local c=nextOptions[k]
    for key,value in pairs(v) do
     local valid=false
     if key=="Enabled" then valid=type(value)=="boolean"
     elseif key=="Mode" then valid=modes[value]==true
     elseif key=="Direction" then valid=directions[value]==true
     elseif key=="Easing" then valid=type(value)=="function" or easing[value]~=nil
     elseif key=="Duration" then valid=finite(value,nil)~=nil and value>=0 and value<=2
     elseif key=="Delay" then valid=finite(value,nil)~=nil and value>=0 and value<=1
     elseif key=="Distance" then valid=finite(value,nil)~=nil and value>=0 and value<=180
     elseif key=="Opacity" then valid=finite(value,nil)~=nil and value>=0 and value<=1 end
     if not valid then return false,"Invalid "..k.."."..tostring(key) end;c[key]=value
    end
   else return false,"Unknown motion option: "..tostring(k) end
  end
  finishAll(self);clearTints(self);self.motionOptions=nextOptions;self.motionProfile="Custom"
  if patch.Enabled~=nil then self:SetAnimations(patch.Enabled) end
  self:Emit("motion.changed",self:GetMotionOptions());return true
 end
 function NExisUI:SetMotionProfile(name)
  if not table.find(self:GetMotionProfiles(),name) then return false,"Unknown motion profile" end
  finishAll(self);clearTints(self);self.motionOptions=profile(name);self.motionProfile=name;self:SetAnimations(name~="Off")
  self:Emit("motion.changed",self:GetMotionOptions());return true
 end
 function NExisUI:SetMotionEffect(kind,settings) return self:SetMotionOptions({[kind]=settings}) end
 function NExisUI:FinishMotion(kind) finishAll(self,kind);return self end
 local priorAnimations=NExisUI.SetAnimations
 function NExisUI:SetAnimations(enabled)
  if self.motionOptions then self.motionOptions.Enabled=enabled~=false;if enabled~=false and self.motionProfile=="Off" then self.motionProfile="Custom" end end
  if enabled==false then finishAll(self);clearTints(self) end
  priorAnimations(self,enabled)
  if self.motionReady then self:Emit("motion.changed",self:GetMotionOptions()) end
 end
 local priorNew=NExisUI.new
 function NExisUI.new(opts)
  local ui=priorNew(opts)
  ui.motionOptions=profile("Smooth");ui.motionProfile="Smooth";ui.motionOptions.Enabled=ui.motionEnabled~=false;ui.motionReady=true;ui.uiMotion={}
  ui:_connect(UIS.WindowFocusReleased,function() finishAll(ui,"Hover");finishAll(ui,"Press");clearTints(ui) end)
  local m=opts and opts.motion
  if m==false then ui:SetAnimations(false)
  elseif type(m)=="string" then local ok,err=ui:SetMotionProfile(m);if not ok then ui:Unload();error(err) end
  elseif type(m)=="table" then local ok,err=ui:SetMotionOptions(m);if not ok then ui:Unload();error(err) end end
  if not opts or opts.motionEntrance~=false then task.defer(function() if not ui.unloaded then ui:PlayEntrance() end end) end
  return ui
 end
 function NExisUI:PlayEntrance()
  if not self.visible or self.gesture or self.interactionGesture or not self.current then return false end
  finish(self,self.current.page)
  return reveal(self,self.main,"Window",self.main,self.current.page,true,false)
 end
 -- Do not animate background layout passes or move the dock tree itself.
 local select=NExisUI.SelectTab
 function NExisUI:SelectTab(tab)
  local before=self.current
  local candidate=type(tab)=="string" and self:GetTab(tab) or tab
  if candidate~=before and before then finish(self,before.page);finish(self,self.main) end
  local ok=select(self,tab)
  local after=self.current
  if ok and before and after and before~=after and self.visible then
   local a,b=table.find(self.tabs,before) or 1,table.find(self.tabs,after) or 1
   reveal(self,after.page,"Page",after.page,after.page,b>=a,false)
  end
  return ok
 end
 local visible=NExisUI.SetVisible
 function NExisUI:SetVisible(value)
  local desired=value==true
  if self.visible==desired or not self.motionReady then return visible(self,value) end
  finish(self,self.main);finishAll(self,"PopupExit")
  if self.current then finish(self,self.current.page) end
  local c=config(self,"Window")
  local page=self.current and self.current.page
  local result=visible(self,value)
  if not c or not alive(self.main) then return result end
  if desired then reveal(self,self.main,"Window",self.main,page,true,false)
  else
   -- Logical hide, focus, popup closing and detached dock state are synchronous.
   -- Only the clipped main surface remains visible during its exit.
   self.main.Visible=true
   local original=self.main.Interactable
   pcall(function() self.main.Interactable=false end)
   reveal(self,self.main,"Window",self.main,page,true,true,function()
    if alive(self.main) then self.main.Visible=self.visible;pcall(function() self.main.Interactable=original end) end
   end,true)
  end
  return result
 end
 local maximize=NExisUI.ToggleMaximized
 function NExisUI:ToggleMaximized(...)
  finish(self,self.main);if self.current then finish(self,self.current.page) end
  local before=self.maximized~=nil;local result=maximize(self,...)
  if self.visible and before~=(self.maximized~=nil) and self.current then
   reveal(self,self.main,"Window",self.main,self.current.page,true,false)
  end
  return result
 end
 -- Finish visual offsets before gestures, layout import, or chrome/viewport changes.
 local begin=NExisUI._begin
 function NExisUI:_begin(...)
  finish(self,self.main);if self.current then finish(self,self.current.page) end
  finishAll(self,"Dock");finishAll(self,"Stack");finishAll(self,"Sidebar")
  return begin(self,...)
 end
 local drag=Panel._drag
 function Panel:_drag(input)
  finish(self.ui,self.ui.main);finish(self.ui,self.tab.page);finish(self.ui,self.body)
  return drag(self,input)
 end
 local apply=NExisUI.ApplyLayout
 function NExisUI:ApplyLayout(...)
  finishAll(self);local prior=self.motionSuspended;self.motionSuspended=true
  local packed=table.pack(pcall(apply,self,...));self.motionSuspended=prior
  if not packed[1] then error(packed[2]) end;return table.unpack(packed,2,packed.n)
 end
 local chrome=NExisUI._applyChrome
 function NExisUI:_applyChrome(...)
  finishAll(self,"Dock");finishAll(self,"Stack");finishAll(self,"Sidebar");return chrome(self,...)
 end
 local fit=NExisUI._fit
 function NExisUI:_fit(...)
  finish(self,self.main);if self.current then finish(self,self.current.page) end
  return fit(self,...)
 end
 function NExisUI:_motionPopup(p)
  reveal(self,p.frame,"Popup",p.frame,p.scroll,#p.stack>0,false)
 end
 function NExisUI:_motionClosePopup(p,reason)
  finish(self,p.frame)
  if reason~="selection" and reason~="escape" and reason~="outside" and reason~="back" and reason~="closed" and reason~=nil then return false end
  if not config(self,"PopupExit") then return false end
  finishAll(self,"PopupExit")
  p.frame.ZIndex=179;p.frame.Active=false;pcall(function() p.frame.Interactable=false end)
  return reveal(self,p.frame,"PopupExit",p.frame,p.scroll,true,true,function() if alive(p.frame) then discard(self,p.frame) end end)
 end
 local popup=NExisUI.OpenPopup
 function NExisUI:OpenPopup(...)
  finishAll(self,"PopupExit");finish(self,self.main);if self.current then finish(self,self.current.page) end
  return popup(self,...)
 end
 function NExisUI:_motionModal(shade,box)
  reveal(self,shade,"Dialog",box,box,true,false)
 end
 local palette=NExisUI.OpenCommandPalette
 function NExisUI:OpenCommandPalette(...)
  local result=palette(self,...);local d=self.commandDialog
  if d and d.results and alive(d.results.Parent) then self:_motionModal(d.frame,d.results.Parent) end
  return result
 end
 function NExisUI:_motionDock(p,kind)
  if not p.destroyed and p.body.Visible and p.frame.Visible and (p.external or self.current==p.tab) then
   reveal(self,p.body,kind,p.frame,p.body,true,false)
  end
 end
 function NExisUI:_motionStack(p)
  self:_motionDock(p,"Stack")
 end
 function NExisUI:_motionSidebar(group)
  if not group.expanded or self.appearance.navigation=="Top" or not self.visible then return end
  for _,tab in ipairs(group.children) do
   if tab.navRow and tab.navRow.Visible then
    tab.navRow.ClipsDescendants=true
    reveal(self,tab.navRow,"Sidebar",tab.navRow,tab.button,true,false)
   end
  end
 end
 local panelChrome=Panel.SetChrome
 function Panel:SetChrome(...) finish(self.ui,self.body);return panelChrome(self,...) end
 local collapse=Panel.SetCollapsed
 function Panel:SetCollapsed(value)
  local old=self.collapsed;local ui=self.ui;finish(ui,self.body)
  local result=collapse(self,value)
  if old and not self.collapsed then ui:_motionDock(self,"Dock") end
  return result
 end
 function NExisUI:_motionControl(target,goals,silent)
  local c,speed=config(self,"Toggle")
  if not c or silent then finish(self,target);for k,v in pairs(goals) do target[k]=v end;return end
  local prev=self.uiMotion and self.uiMotion[target]
  if prev and prev.animation then prev.animation:Cancel() end
  local start=target.Position;local goal=goals.Position
  if not goal then return end
  run(self,target,"Toggle",target,c,speed,function(t)
   target.Position=UDim2.new(start.X.Scale+(goal.X.Scale-start.X.Scale)*t,start.X.Offset+(goal.X.Offset-start.X.Offset)*t,
    start.Y.Scale+(goal.Y.Scale-start.Y.Scale)*t,start.Y.Offset+(goal.Y.Offset-start.Y.Offset)*t)
  end,function(state) if alive(target) and state~="cancelled" then target.Position=goal end end)
 end
 -- Button feedback: a lazy noninteractive tint, never mutate style-owned colors.
 local button=NExisUI._button
 function NExisUI:_button(parent,text,props,token)
  local b=button(self,parent,text,props,token)
  if b.AutoButtonColor==false then return b end
  b.AutoButtonColor=false
  local hovered,pressed=false,false;local tint
  local function feedback(kind)
   local c,speed=config(self,kind)
   if not c then
    finish(self,b);if alive(tint) then discard(self,tint) end;tint=nil;if self.motionTints then self.motionTints[b]=nil end;return
   end
   if not alive(b) or b.Interactable==false then return end
   local goal=(pressed or hovered) and c.Opacity or 0
   if not alive(tint) then
    if goal==0 then return end
    tint=overlay(self,b,"text",false);tint.ZIndex=math.max(1,b.ZIndex+1)
    self.motionTints=self.motionTints or {};self.motionTints[b]=tint
   end
   -- Cancel without snapping to the previous target to allow smooth reversal.
   local prev=self.uiMotion and self.uiMotion[b];local from=tint.BackgroundTransparency
   if prev and prev.animation then prev.animation:Cancel() end
   if not alive(tint) then if goal==0 then return end;tint=overlay(self,b,"text",false);self.motionTints=self.motionTints or {};self.motionTints[b]=tint end
   local obj=tint;obj.BackgroundTransparency=from
   run(self,b,kind,b,c,speed,function(t) if alive(obj) then obj.BackgroundTransparency=math.clamp(from+(1-goal-from)*t,0,1) end end,
    function(state) if alive(obj) and state~="cancelled" then obj.BackgroundTransparency=1-goal;if goal==0 then discard(self,obj);if tint==obj then tint=nil;if self.motionTints then self.motionTints[b]=nil end end end end end)
  end
  b.MouseEnter:Connect(function() hovered=true;feedback("Hover") end)
  b.MouseLeave:Connect(function() hovered=false;pressed=false;feedback("Hover") end)
  b.InputBegan:Connect(function(input) if starts(input) then pressed=true;feedback("Press") end end)
  b.InputEnded:Connect(function(input) if starts(input) then pressed=false;feedback(hovered and "Hover" or "Press") end end)
  b.Destroying:Connect(function() if self.motionTints then self.motionTints[b]=nil end end)
  return b
 end
 -- Header feedback belongs to the complete titlebar, not its text button.
 function NExisUI:_bindTitleFeedback(bar,button)
  if bar:GetAttribute("NExisUIFullTitleFeedback") then return end
  bar:SetAttribute("NExisUIFullTitleFeedback",true)
  local hover,pressed=false,false
  local tint
  local function update(kind)
   if self.unloaded or not alive(bar) then return end
   local c,speed=config(self,kind)
   local strength=(hover or pressed) and (c and c.Opacity or .07) or 0
   if not alive(tint) then
    if strength==0 then return end
    tint=overlay(self,bar,"text",false);tint.Name="NExisUITitleFeedback"
    pcall(function() tint.Interactable=false end)
    self.motionTints=self.motionTints or {};self.motionTints[bar]=tint
   end
   local previous=self.uiMotion and self.uiMotion[bar]
   if previous and previous.animation then previous.animation:Cancel() end
   local obj=tint;local from=obj.BackgroundTransparency
   local function done()
    if alive(obj) then obj.BackgroundTransparency=1-strength
     if strength==0 then discard(self,obj);if self.motionTints then self.motionTints[bar]=nil end;tint=nil end
    end
   end
   if c then
    run(self,bar,kind,bar,c,speed,function(t) if alive(obj) then obj.BackgroundTransparency=math.clamp(from+(1-strength-from)*t,0,1) end end,function(state) if state~="cancelled" then done() end end)
   else done() end
  end
  bar.MouseEnter:Connect(function() hover=true;update("Hover") end)
  bar.MouseLeave:Connect(function() hover=false;pressed=false;update("Hover") end)
  button.InputBegan:Connect(function(input) if starts(input) then pressed=true;update("Press") end end)
  button.InputEnded:Connect(function(input) if starts(input) then pressed=false;update("Hover") end end)
  bar.Destroying:Connect(function() if self.motionTints then self.motionTints[bar]=nil end end)
 end
 -- Responsive notification center. Queue time does not consume display time;
 -- only visible, unpaused notices tick. One shared frame connection per UI.
 local TOAST_LIMIT=24
 local toastKinds={
  info={title="Information",icon="info",token="accent"},
  success={title="Success",icon="check",token="good"},
  warning={title="Warning",icon="info",color=Color3.fromRGB(220,166,62)},
  error={title="Error",icon="x",color=Color3.fromRGB(230,100,111)}
 }
 local function toastColor(ui,obj,prop,kind)
  if kind.token then ui:_paint(obj,prop,kind.token)
  else
   if ui.colors[obj] then ui.colors[obj][prop]=nil end
   obj[prop]=kind.color
  end
 end
 local function toastBounds(ui)
  local v=ui.root.AbsoluteSize
  local mx=math.min(12,math.floor(v.X/5));local my=math.min(12,math.floor(v.Y/5))
  local w=math.max(0,math.min(360,v.X-2*mx))
  local h=math.max(0,math.min(420,v.Y-2*my,math.max(92,math.floor(v.Y*.58))))
  return w,h,mx,my
 end
 local function toastTextHeight(text,obj,width)
  if uxTextService then
   local ok,v=pcall(function() return uxTextService:GetTextSize(text,obj.TextSize,obj.Font,Vector2.new(math.max(1,width),1000)).Y end)
   if ok and finite(v,nil) then return v end
  end
  return math.ceil(math.max(1,uxTextWidth(obj,text)/math.max(1,width))*obj.TextSize*1.25)
 end
 local function refreshToasts(ui)
  if ui.unloaded or ui.toastClosing or ui.toastRefreshing then return end
  ui.toastRefreshing=true
  local w,h,mx,my=toastBounds(ui);local holder=ui.toasts
  holder.Size=offset(w,h);holder.Position=UDim2.new(1,-mx,1,-my)
  local constraint=holder:FindFirstChildOfClass("UISizeConstraint")
  if constraint then constraint.MaxSize=Vector2.new(360,420) end
  local listLayout=holder:FindFirstChildOfClass("UIListLayout")
  if listLayout then listLayout.Padding=UDim.new(0,6) end
  local used,count=0,0
  local snapshot={};for _,n in ipairs(ui.notifications or {}) do table.insert(snapshot,n) end
  for _,n in ipairs(snapshot) do
   if alive(n.Frame) then
    if n.closed then
     if n.Frame.Visible then
      local amount=n.Frame.Size.Y.Offset+(count>0 and 6 or 0)
      if used+amount<=h and count<4 and w>=70 then used=used+amount;count=count+1
      else n.Frame.Visible=false;finish(ui,n.Frame) end
     end
    else
     local compact=w<180;local lead=compact and 9 or 37;local tail=compact and 29 or 36
     local textW=math.max(0,w-lead-tail)
     local bodyH=math.clamp(toastTextHeight(n.Message,n.Label,math.max(1,textW)),18,65)
     local desired=n.Title~="" and (bodyH+41) or (bodyH+24)
     local height=math.min(h,math.max(46,desired))
     n.Frame.Size=size(0,height)
     n.Icon.frame.Visible=not compact and height>=32
     n.Close.Visible=w>=42 and height>=28;n.Close.Selectable=n.Close.Visible
     n.Close.Size=offset(math.min(26,w),math.min(26,height))
     n.TitleLabel.Visible=n.Title~="" and height>=45
     n.TitleLabel.Position=offset(lead,6);n.TitleLabel.Size=offset(textW,18)
     local top=n.TitleLabel.Visible and 26 or 8
     n.Label.Position=offset(lead,top);n.Label.Size=offset(textW,math.max(0,height-top-10))
     local needed=height+(count>0 and 6 or 0)
     local show=w>=70 and height>=32 and count<4 and used+needed<=h
     if show then
      used=used+needed;count=count+1
      if not n.Frame.Visible then
       n.Frame.Visible=true
       reveal(ui,n.Frame,"Toast",n.Frame,n.Box,true,false)
      end
     elseif n.Frame.Visible then
      finish(ui,n.Frame);n.Frame.Visible=false;n.hovered=false
     end
    end
   end
  end
  ui.toastRefreshing=false
 end
 function NExisUI:_layoutNotifications() refreshToasts(self) end
 function NExisUI:_stepNotifications(dt)
  if self.unloaded or self.toastClosing then return end
  local expired={}
  for _,n in ipairs(self.notifications or {}) do
   if not n.closed and n.Frame.Visible and not n.hovered and n.Duration>0 then
    n.remaining=math.max(0,n.remaining-math.max(0,finite(dt,0)))
    n.Progress.Size=UDim2.new(n.remaining/n.Duration,0,0,2)
    if n.remaining<=0 then table.insert(expired,n) end
   end
  end
  for _,n in ipairs(expired) do n:Dismiss() end
 end
 function NExisUI:GetNotifications()
  local result={}
  for _,n in ipairs(self.notifications or {}) do if not n.closed then table.insert(result,n) end end
  return result
 end
 function NExisUI:ClearNotifications()
  local all=self:GetNotifications()
  for _,n in ipairs(all) do n:Dismiss() end
  return #all
 end
 function NExisUI:Notify(message,seconds,extra)
  if self.unloaded or self.releaseClosing or self.toastClosing then return end
  local ui=self
  local spec=type(message)=="table" and message or (type(extra)=="table" and extra or {})
  local legacy=type(message)~="table"
  local body=tostring(legacy and message or spec.Message or spec.Text or "")
  local k=string.lower(tostring(spec.Type or spec.Kind or "info"))
  if k=="warn" then k="warning" elseif k=="ok" then k="success" end
  local kind=toastKinds[k] or toastKinds.info
  local title=tostring(spec.Title or (legacy and "" or kind.title))
  local duration=legacy and math.max(.1,finite(seconds,finite(spec.Duration,3))) or math.max(0,finite(spec.Duration,4))
  duration=math.min(duration,600)
  self.notifications=self.notifications or {};self.notificationSerial=(self.notificationSerial or 0)+1
  -- Bound both rendered and queued notices, avoid unbounded Instance growth.
  if #self.notifications>=TOAST_LIMIT then
   local oldest=self.notifications[1]
   oldest:Dismiss(true)
  end
  local row=self:_frame(self.toasts,{Name="NExisUINotification",Size=size(0,58),BackgroundTransparency=1,ClipsDescendants=true,Visible=false,LayoutOrder=self.notificationSerial,Active=true})
  local box=self:_frame(row,{Size=UDim2.fromScale(1,1),ClipsDescendants=true},"panel");self:_stroke(box)
  local stripe=self:_frame(box,{Position=offset(0,0),Size=UDim2.new(0,3,1,0)})
  toastColor(self,stripe,"BackgroundColor3",kind)
  local icon=self:CreateGlyph(box,spec.Icon or kind.icon,{position=UDim2.new(0,20,0,20),size=17,token=kind.token or "text"})
  local titleLabel=self:_text(box,title,{TextSize=13,Font=Enum.Font.BuilderSansBold,TextXAlignment=Enum.TextXAlignment.Left})
  local label=self:_text(box,body,{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,TextTruncate=Enum.TextTruncate.AtEnd})
  local close=self:_button(box,"Dismiss",{Name="NExisUINotificationClose",Position=UDim2.new(1,-29,0,3),Size=offset(26,26),BackgroundTransparency=1})
  self:BindIcon(close,"x",{only=true,size=14})
  local progress=self:_frame(box,{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,2),Visible=duration>0})
  toastColor(self,progress,"BackgroundColor3",kind)
  local handle={closed=false,Frame=row,Box=box,Label=label,TitleLabel=titleLabel,Icon=icon,Close=close,Progress=progress,
   Message=body,Title=title,Type=k,Duration=duration,remaining=duration,hovered=false}
  local function remove()
   if alive(row) then discard(ui,row) end
   for i,n in ipairs(ui.notifications or {}) do if n==handle then table.remove(ui.notifications,i);break end end
   refreshToasts(ui)
  end
  function handle:Dismiss(immediate)
   if self.closed then if immediate then finish(ui,row);remove() end;return end
   self.closed=true
   if immediate or not row.Visible then finish(ui,row);remove();return end
   reveal(ui,row,"ToastExit",row,box,true,true,remove)
  end
  function handle:Update(text,newDuration)
   if self.closed then return false end
   self.Message=tostring(text);label.Text=self.Message
   if finite(newDuration,nil) then self.Duration=math.clamp(newDuration,0,600);self.remaining=self.Duration;progress.Visible=self.Duration>0;progress.Size=size(0,2) end
   refreshToasts(ui);return true
  end
  function handle:SetPaused(value) self.hovered=value==true;return self end
  close.Activated:Connect(function() handle:Dismiss() end)
  row.MouseEnter:Connect(function() handle:SetPaused(true) end)
  row.MouseLeave:Connect(function() handle:SetPaused(false) end)
  table.insert(self.notifications,handle)
  if not self.notificationConnection then
   self.notificationConnection=self:_connect(RunService.RenderStepped,function(dt) self:_stepNotifications(dt) end)
  end
  refreshToasts(self)
  return handle
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  self.toastClosing=true
  for _,n in ipairs(self.notifications or {}) do n.closed=true end
  self.motionSuspended=true;finishAll(self);clearTints(self)
  local result=cleanup(self);self.uiMotion={};self.notifications={};self.motionReady=false;return result
 end
 function Panel:MotionControls()
  local ui=self.ui;local controls={};local selected="Page";local syncing=false
  local function set(k,v) if not syncing then ui:SetMotionEffect(selected,{[k]=v}) end end
  controls.enabled=self:Toggle("Enable animations",ui.motionEnabled~=false,function(v) if not syncing then ui:SetAnimations(v) end end)
  local profiles=ui:GetMotionProfiles();table.insert(profiles,"Custom")
  controls.profile=self:Dropdown("Motion preset",profiles,ui:GetMotionProfile(),function(v) if not syncing and v~="Custom" then ui:SetMotionProfile(v) end end)
  controls.speed=self:Slider("Motion speed",.1,4,ui:GetMotionOptions().Speed,function(v) if not syncing then ui:SetMotionOptions({Speed=v}) end end,.1)
  self:Separator()
  controls.effect=self:Dropdown("Effect",ui:GetMotionEffects(),selected,function(v) selected=v;if controls.refresh then controls.refresh() end end)
  controls.active=self:Checkbox("Effect enabled",true,function(v) set("Enabled",v) end)
  controls.mode=self:Dropdown("Transition",{"None","Slide","Fade","SlideFade"},"SlideFade",function(v) set("Mode",v) end)
  controls.direction=self:Dropdown("Slide origin",{"Auto","Left","Right","Up","Down"},"Auto",function(v) set("Direction",v) end)
  local ease=ui:GetMotionEasings();table.insert(ease,"Custom")
  controls.easing=self:Dropdown("Easing",ease,"OutCubic",function(v) if v~="Custom" then set("Easing",v) end end)
  controls.duration=self:Slider("Duration (seconds)",0,2,.24,function(v) set("Duration",v) end,.01)
  controls.delay=self:Slider("Delay (seconds)",0,1,0,function(v) set("Delay",v) end,.01)
  controls.distance=self:Slider("Slide distance (px)",0,180,36,function(v) set("Distance",v) end,1)
  controls.opacity=self:Slider("Fade / tint strength",0,1,.88,function(v) set("Opacity",v) end,.01)
  function controls.refresh()
   if self.destroyed then return end
   syncing=true;local m=ui:GetMotionOptions();local c=m[selected]
   controls.enabled:Set(m.Enabled,true);controls.profile:Set(ui:GetMotionProfile(),true);controls.speed:Set(m.Speed,true);controls.effect:Set(selected,true)
   controls.active:Set(c.Enabled,true);controls.mode:Set(c.Mode,true);controls.direction:Set(c.Direction,true)
   controls.easing:Set(type(c.Easing)=="function" and "Custom" or c.Easing,true)
   controls.duration:Set(c.Duration,true);controls.delay:Set(c.Delay,true);controls.distance:Set(c.Distance,true);controls.opacity:Set(c.Opacity,true)
   syncing=false
  end
  local sampleToggle=self:Toggle("Toggle preview",false,function() end)
  local previewButton
  previewButton=self:Button("Preview selected effect",function()
   if selected=="Page" and ui.current then reveal(ui,ui.current.page,"Page",ui.current.page,ui.current.page,true,false)
   elseif selected=="Window" and ui.current then reveal(ui,ui.main,"Window",ui.main,ui.current.page,true,false)
   elseif selected=="Toast" or selected=="ToastExit" then ui:Notify("Motion preview",1)
   elseif selected=="Dialog" then ui:Modal("Motion preview","Dialog transition",{{text="Close"}})
   elseif selected=="Dock" or selected=="Stack" then reveal(ui,self.body,selected,self.frame,self.body,true,false)
   elseif selected=="Popup" or selected=="PopupExit" then ui:OpenPopup(previewButton,{{text="Close preview"},{text="Submenu",children={{text="Close preview"}}}})
   elseif selected=="Toggle" then sampleToggle:Set(not sampleToggle:Get())
   elseif selected=="Sidebar" then
    previewButton.Parent.ClipsDescendants=true
    reveal(ui,previewButton.Parent,"Sidebar",previewButton.Parent,previewButton,true,false)
   elseif selected=="Hover" or selected=="Press" then ui:Notify("Hover or press any enabled button to preview its feedback.") end
  end,"primary")
  self:Label("Direction and distance apply to slides. Hover/press use tint strength; toggles interpolate their own travel.")
  local connection=ui:On("motion.changed",controls.refresh);self.frame.Destroying:Connect(function() connection:Disconnect() end)
  controls.refresh();return controls
 end
 local appearance=Panel.AppearanceControls
 function Panel:AppearanceControls(opts)
  local controls=appearance(self,opts)
  if controls and controls.animations then
   local ui=self.ui;local c=ui:On("motion.changed",function(m) if not self.destroyed then controls.animations:Set(m.Enabled,true) end end)
   self.frame.Destroying:Connect(function() c:Disconnect() end)
  end
  return controls
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.MotionProfiles=true;c.VisualTransitions=true;return c end
 local diag=NExisUI.GetDiagnostics
 function NExisUI:GetDiagnostics()
  local d=diag(self);d.uiTransitions=0
  for _ in pairs(self.uiMotion or {}) do d.uiTransitions=d.uiTransitions+1 end;return d
 end
end

-- v3.6.0: visual consistency, content sizing and on-demand inspection.
do
 NExisUI.VERSION="3.6.0"
 local function assign(obj,key,value)
  if obj[key]~=value then obj[key]=value end
 end
 local function fitWidth(parent,desired)
  local w=parent.AbsoluteSize.X
  return math.max(1,math.min(desired,w>0 and math.floor(w) or desired))
 end
 local function refit(ui)
  for obj,fn in pairs(ui.uxStripFits or {}) do if obj.Parent then fn() end end
 end
 local function track(ui,obj,fn,signals)
  ui.uxStripFits=ui.uxStripFits or {};ui.uxStripFits[obj]=fn
  obj.Destroying:Connect(function() ui.uxStripFits[obj]=nil end)
  for _,k in ipairs(signals or {}) do obj:GetPropertyChangedSignal(k):Connect(fn) end
  fn()
 end
 -- Button rows remain full width for layout; only the actionable surface is content-sized.
 local previousButton=Panel.Button
 function Panel:Button(text,callback,style,icon)
  local b,h=previousButton(self,text,callback,style,icon)
  local cfg=type(style)=="table" and style or {}
  local row=b.Parent;local ui=self.ui
  b:SetAttribute("NExisUICenterContent",true)
  if ui.iconBindings and ui.iconBindings[b] then ui:_renderIconBinding(b,ui.iconBindings[b]) end
  b.ClipsDescendants=true
  local function resize()
   if not b.Parent or not row.Parent then return end
   local mode=cfg.Width or ui.buttonWidthMode or "Fit"
   local align=cfg.Align or "Center"
   b:SetAttribute("NExisUIExpectedCenter",align=="Center")
   local binding=ui.iconBindings and ui.iconBindings[b]
   local iconSpace=binding and binding.name and ui.iconsEnabled~=false and (binding.size or ui.iconSize or 16)+8 or 0
   local padding=bounded(cfg.HorizontalPadding,12,4,32)
   local desired=math.max(bounded(cfg.MinWidth,84,24,640),uxTextWidth(b,b.Text)+padding*2+iconSpace)
   desired=math.min(desired,bounded(cfg.MaxWidth,320,24,2000))
   if type(mode)=="number" then desired=bounded(mode,desired,24,3000) end
   local w=fitWidth(row,desired)
   if cfg.Height==nil then
    local height=math.max(30,b.TextSize+12)
    if row.Size.Y.Offset~=height then row.Size=size(-5,height) end
   end
   local x=align=="Right" and 1 or align=="Center" and .5 or 0
   assign(b,"AnchorPoint",Vector2.new(x,0))
   assign(b,"Position",UDim2.new(x,0,0,0))
   assign(b,"Size",mode=="Fill" and UDim2.fromScale(1,1) or UDim2.new(0,w,1,0))
  end
  row:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
  track(ui,b,resize,{"Text","TextSize","Font"})
  return b,h
 end
 function NExisUI:SetButtonWidthMode(mode)
  if mode~="Fit" and mode~="Fill" then return false,"Expected Fit or Fill" end
  self.buttonWidthMode=mode;refit(self);return true
 end
 function NExisUI:GetButtonWidthMode() return self.buttonWidthMode or "Fit" end
 local previousIcons=NExisUI._refreshIcons
 function NExisUI:_refreshIcons(...) local r=previousIcons(self,...);refit(self);return r end
 local previousFont=NExisUI.SetFontScale
 function NExisUI:SetFontScale(...) local r=previousFont(self,...);refit(self);return r end
 -- Rectangular chrome uses bounded stroke clearance and clipped children.
 function Panel:_layoutUXChrome()
  if self.destroyed or not self.frame.Parent or not self.header then return end
  local a=self.ui.appearance or APPEARANCE_DEFAULT
  local c=self.customChrome or {}
  local header=self.header.Parent
  -- Managed window/panel surfaces have square corners.
  local w=math.max(0,self.frame.AbsoluteSize.X)
  local h=math.max(0,self.frame.AbsoluteSize.Y)
  if self.collapsed then h=math.min(h,HEADER) end
  local safe=uxSafeInset(0,a.borderWidth,w,h)
  local innerW=math.max(0,w-2*safe)
  local titleBar=c.TitleBar~=false
  local topInset=self.collapsed and 0 or safe
  local headerH=titleBar and math.min(HEADER,math.max(0,h-topInset-(self.collapsed and 0 or safe))) or 0
  assign(header,"Position",offset(safe,topInset))
  assign(header,"Size",UDim2.new(1,-2*safe,0,headerH))
  assign(header,"ClipsDescendants",true)
  assign(header,"Visible",titleBar and headerH>0)
  local canDock=titleBar and c.Dockable~=false and self.dockable~=false
  local controls={{self.collapse,titleBar},{self.dockButton,canDock and innerW>=128},
   {self.pinButton,canDock and innerW>=184},{self.detachButton,canDock and innerW>=224}}
  local total=math.min(3,innerW)
  for _,item in ipairs(controls) do
   local b,show=item[1],item[2]
   if b then
    local width=math.min(28,math.max(0,innerW-total))
    show=show and width>=18 and headerH>=18
    assign(b,"Visible",show);assign(b,"Selectable",show);assign(b,"ClipsDescendants",true)
    if show then
     total=total+width
     local bh=math.min(26,headerH)
     assign(b,"Position",UDim2.new(1,-total,0,math.floor((headerH-bh)/2)))
     assign(b,"Size",offset(width,bh));total=math.min(innerW,total+4)
    end
   end
  end
  local titleW=math.max(0,innerW-total)
  assign(self.header,"Position",offset(0,0))
  assign(self.header,"Size",UDim2.new(1,-math.min(innerW,total),0,headerH))
  assign(self.header,"ClipsDescendants",true)
  local he=self.ui.appearanceObjects and self.ui.appearanceObjects[header]
  if he then
   he.customInvisible=c.Background==false
   self.ui:_applyAppearanceObject(header,he)
  end
  local floating=self.side=="floating" and not self.collapsed
  local gripInset=math.max(2,safe)
  local grip=floating and c.Resizable~=false and self.resizable~=false and w>=2*gripInset+18 and h>=2*gripInset+30
  assign(self.grip,"Visible",grip);assign(self.grip,"Selectable",grip);assign(self.grip,"ClipsDescendants",true)
  assign(self.grip,"Size",offset(math.max(0,math.min(24,w-2*gripInset)),22))
  assign(self.grip,"Position",UDim2.new(1,-gripInset,1,-gripInset))
  local top=math.min(h,topInset+headerH)
  local bottom=math.min(math.max(0,h-top),grip and 24+gripInset or safe)
  local surface=self.nativeCanvas or self.body
  assign(surface,"Position",offset(safe,top))
  assign(surface,"Size",UDim2.new(1,-2*safe,1,-top-bottom))
  assign(surface,"ClipsDescendants",true)
 end
 local previousPanelRefresh=Panel._refresh
 function Panel:_refresh() previousPanelRefresh(self);self:_layoutUXChrome() end
 local previousDock=Tab.Dock
 function Tab:Dock(...)
  local p=previousDock(self,...)
  p.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() p:_layoutUXChrome() end)
  p:_layoutUXChrome();return p
 end
 local previousPanelChrome=Panel.SetChrome
 function Panel:SetChrome(...) local r=previousPanelChrome(self,...);self:_layoutUXChrome();return r end
 local previousChrome=NExisUI._applyChrome
 function NExisUI:_applyChrome(...)
  local r=previousChrome(self,...)
  if self.resizeGrip and self.resizeGrip.Parent then
   assign(self.resizeGrip,"Position",UDim2.new(1,-27,0,1))
   assign(self.resizeGrip,"Size",offset(24,23))
  end
  return r
 end
 local previousAppearance=NExisUI._applyAppearance
 function NExisUI:_applyAppearance()
  previousAppearance(self)
  for _,tab in ipairs(self.tabs or {}) do for _,p in ipairs(tab.panels) do p:_layoutUXChrome() end end
  refit(self)
 end
 -- Contrast uses linear-light sRGB per WCAG, not gamma-coded RGB averages.
 local function lum(c)
  local function f(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
  return .2126*f(c.R)+.7152*f(c.G)+.0722*f(c.B)
 end
 function NExisUI.ContrastRatio(a,b)
  local x,y=lum(a),lum(b)
  return (math.max(x,y)+.05)/(math.min(x,y)+.05)
 end
 function NExisUI:GetThemeContrast()
  local out={}
  for _,pair in ipairs({{"text","panel"},{"text","field"},{"text","toolbar"},{"muted","panel"},{"muted","field"},{"muted","toolbar"},{"ink","accent"}}) do
   local ratio=NExisUI.ContrastRatio(self.palette[pair[1]],self.palette[pair[2]])
   table.insert(out,{Foreground=pair[1],Background=pair[2],Ratio=ratio,Pass=ratio>=4.5})
  end
  return out
 end
 function NExisUI:AuditVisuals(options)
  options=options or {};local report={Issues={},Counts={},Scanned=0,Contrast=self:GetThemeContrast()}
  local limit=math.floor(bounded(options.MaxIssues,200,1,2000))
  local function issue(code,obj,message)
   report.Counts[code]=(report.Counts[code] or 0)+1
   if #report.Issues<limit then table.insert(report.Issues,{Code=code,Object=obj,Message=message}) end
  end
  local function visible(obj)
   local p=obj
   while p and p~=self.root do
    if p:IsA("GuiObject") and p.Visible==false then return false end
    p=p.Parent
   end
   return p==self.root
  end
  local function overflow(obj,parent)
   local a,b,c,d=obj.AbsolutePosition,obj.AbsoluteSize,parent.AbsolutePosition,parent.AbsoluteSize
   return a.X<c.X-1 or a.Y<c.Y-1 or a.X+b.X>c.X+d.X+1 or a.Y+b.Y>c.Y+d.Y+1
  end
  for _,obj in ipairs(self.root:GetDescendants()) do
   if obj:IsA("GuiObject") and obj.AbsoluteSize and visible(obj) then
    report.Scanned=report.Scanned+1
    local s=obj.AbsoluteSize;local parent=obj.Parent
    if s.X<=0 or s.Y<=0 then issue("ZeroSize",obj,"Visible object has no area") end
    if obj:IsA("GuiButton") and obj.BackgroundTransparency<1 and math.min(s.X,s.Y)<24 and s.X>0 and s.Y>0 then
     issue("SmallTarget",obj,"Visible button below suggested 24px target")
    end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
     if obj.TextTransparency~=1 and obj.Text and obj.Text~="" and obj.TextFits==false then
      issue("TextOverflow",obj,"Text does not fit; inspect truncation and tooltip")
     end
    end
    if parent and parent:IsA("GuiObject") and not parent:IsA("ScrollingFrame") and parent.ClipsDescendants and
     parent.AbsoluteSize and overflow(obj,parent) then
     issue("ClippedChild",obj,"Object extends beyond its immediate clipping parent")
    end
    if obj.GetChildren then
     local corners,strokes=0,0
     for _,child in ipairs(obj:GetChildren()) do
      if child:IsA("UICorner") then corners=corners+1 elseif child:IsA("UIStroke") and child.ApplyStrokeMode==Enum.ApplyStrokeMode.Border then strokes=strokes+1 end
     end
     if corners>1 or strokes>1 then issue("DuplicateModifier",obj,"Multiple corners or border strokes") end
    end
   end
  end
  for _,p in ipairs(report.Contrast) do if not p.Pass then issue("Contrast",nil,p.Foreground.."/"..p.Background..": "..string.format("%.2f:1",p.Ratio)) end end
  return report
 end
 local previousNew=NExisUI.new
 function NExisUI.new(opts)
  local ui=previousNew(opts)
  if type(opts)=="table" and opts.buttonWidthMode then ui:SetButtonWidthMode(opts.buttonWidthMode) end
  return ui
 end
 local previousCleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  local result=previousCleanup(self)
  if self.uxStripFits then table.clear(self.uxStripFits) end
  return result
 end
 local previousCaps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=previousCaps(self);c.ContentSizedActions=true;c.VisualAudit=true;return c end
end

-- v3.7.0: extensible context menus and root-level color editor.
do
 NExisUI.VERSION="3.7.0"
 local function isGui(v)
  if not v then return false end
  local ok,r=pcall(function() return v:IsA("GuiObject") end)
  return ok and r
 end
 local function targetOf(v)
  if isGui(v) then return v end
  if type(v)=="table" then
   for _,key in ipairs({"Button","button","Row","row","Frame","frame","Root","root","Scroll","Hex"}) do if isGui(v[key]) then return v[key] end end
  end
 end
 local function screenVisible(ui,obj)
  if ui.unloaded or not obj or not obj.Parent or ui.visible==false then return false end
  while obj and obj~=ui.root do
   if isGui(obj) and obj.Visible==false then return false end
   obj=obj.Parent
  end
  return obj==ui.root
 end
 local function inRect(p,obj)
  if not obj or not obj.Parent then return false end
  local a,b=obj.AbsolutePosition,obj.AbsoluteSize
  return p.X>=a.X and p.Y>=a.Y and p.X<=a.X+b.X and p.Y<=a.Y+b.Y
 end
 local function resolve(v,...)
  if type(v)~="function" then return v end
  local ok,r=pcall(v,...)
  if not ok then warn("[NExisUI context] "..tostring(r));return nil end
  return r
 end
 -- Snapshot each open: no shared mutable checked state, row data is captured,
 -- and providers may build new submenus at the moment they are entered.
 local function menuEntries(source,ctx,depth)
  if depth>12 then return {} end
  source=resolve(source,ctx)
  if type(source)~="table" then return {} end
  local result={}
  for _,a in ipairs(source) do
   if #result>=256 then break end
   if type(a)=="string" then a={text=a} end
   if type(a)=="table" and resolve(a.visible,ctx)~=false then
    local b=copyDict(a);b.text=resolve(a.text or a.label or a[1],ctx);b.heading=resolve(a.heading,ctx)
    if a.disabled~=nil then b.disabled=function() return resolve(a.disabled,ctx)==true end end
    if a.checked~=nil and type(a.checked)=="function" then b.checked=function() return resolve(a.checked,ctx)==true end end
    if a.children then b.children=function() return menuEntries(a.children,ctx,depth+1) end end
    if a.callback then b.callback=function(value) if a.checked~=nil then call(a.callback,value,ctx) else call(a.callback,ctx) end end end
    if a.onChange then b.onChange=function(value) call(a.onChange,value,ctx) end end
    table.insert(result,b)
   end
  end
  return result
 end
 local oldOpen=NExisUI.OpenContextMenu
 function NExisUI:OpenContextMenu(target,actions,position,options)
  local obj=targetOf(target);if not obj or not screenVisible(self,obj) then return nil end
  options=options or {}
  local ctx=options.Context or {UI=self,Target=obj,Position=position,Data=resolve(options.Data),Index=resolve(options.Index)}
  local popup=oldOpen(self,obj,menuEntries(actions,ctx,0),position,options)
  if popup then popup.Context=ctx end
  return popup
 end
 function NExisUI:BindContextMenu(target,actions,options)
  local ui=self;local obj=targetOf(target);assert(obj and (obj==ui.root or obj:IsDescendantOf(ui.root)),"Invalid context menu target")
  assert(type(actions)=="table" or type(actions)=="function","Expected menu entries or provider")
  options=options or {};self.contextMenus=self.contextMenus or {}
  local previous=self.contextMenus[obj];if previous then previous:Destroy() end
  local h={Target=obj,Enabled=options.Enabled~=false,Destroyed=false,Actions=actions,Options=options,connections={}}
  local originalActive=obj.Active;obj.Active=true
  local function bind(signal,fn) table.insert(h.connections,signal:Connect(fn)) end
  function h:Close(reason)
   if self.popup then local p=self.popup;self.popup=nil;p:Close(reason or "closed") end
  end
  function h:Open(position,input)
   if self.Destroyed or not self.Enabled or not screenVisible(ui,obj) then return nil end
   if input and self.lastInput==input and self.popup and not self.popup.closed then return self.popup end
   self.lastInput=input
   self:Close("replaced")
   local ctx={UI=ui,Target=obj,Control=target,Position=position,Input=input,Data=resolve(self.Options.Data,obj),Index=resolve(self.Options.Index,obj),Handle=self}
   local cfg=copyDict(self.Options);cfg.Context=ctx
   cfg.OnClose=function(reason) self.popup=nil;call(self.Options.OnClose,reason,ctx) end
   self.popup=ui:OpenContextMenu(obj,self.Actions,position,cfg);return self.popup
  end
  function h:SetActions(value) assert(type(value)=="table" or type(value)=="function","Invalid menu");self:Close("updated");self.Actions=value;return self end
  function h:SetEnabled(value) self.Enabled=value~=false;if not self.Enabled then self:Close("disabled") end;return self end
  function h:Destroy()
   if self.Destroyed then return end;self.Destroyed=true;self:Close("destroyed")
   for _,c in ipairs(self.connections) do c:Disconnect() end;table.clear(self.connections)
   if ui.contextMenus[obj]==self then ui.contextMenus[obj]=nil end
   if obj.Parent then pcall(function() obj.Active=originalActive end) end
  end
  h.close=function() h:Close() end
  h.inside=function(p) return h.popup and not h.popup.closed and inRect(p,h.popup.frame) or false end
  bind(obj.InputBegan,function(input)
   if input.UserInputType==Enum.UserInputType.MouseButton2 then h:Open(pointer(input),input) end
  end)
  bind(obj.Destroying,function() h:Destroy() end)
  self.contextMenus[obj]=h;return h
 end
 function NExisUI:ContextMenu(target,actions,options) local h=self:BindContextMenu(target,actions,options);return h.close,h end
 function Panel:BindContextMenu(target,actions,options) return self.ui:BindContextMenu(target,actions,options) end
 function Panel:SetContextMenu(actions,options)
  options=options or {};if self.dockContext then self.dockContext:Destroy();self.dockContext=nil end
  self.customDockMenu=actions;self.replaceDockMenu=options.Replace==true
  return self
 end
 function NExisUI:SetWindowContextMenu(actions,options) return self:BindContextMenu(self.titleBar,actions,options) end
 function NExisUI.ComponentContext:ContextMenu(target,actions,options)
  local obj=targetOf(target);assert(obj and (obj==self.root or obj:IsDescendantOf(self.root)),"Target outside component")
  local h=self.ui:BindContextMenu(target,actions,options);self:OnCleanup(function() h:Destroy() end);return h
 end

 local function rgbHex(c,t,alpha)
  local function byte(v) return math.floor(math.clamp(v,0,1)*255+.5) end
  return string.format("#%02X%02X%02X",byte(c.R),byte(c.G),byte(c.B))..(alpha and string.format("%02X",byte(1-t)) or "")
 end
 local function toHSV(c)
  local mx,mn=math.max(c.R,c.G,c.B),math.min(c.R,c.G,c.B);local d=mx-mn;local h=0
  if d>0 then if mx==c.R then h=((c.G-c.B)/d)%6 elseif mx==c.G then h=(c.B-c.R)/d+2 else h=(c.R-c.G)/d+4 end end
  return h/6,mx==0 and 0 or d/mx,mx
 end
 local function fromHSV(h,s,v)
  h=(h%1)*6;s=math.clamp(s,0,1);v=math.clamp(v,0,1)
  local c=v*s;local x=c*(1-math.abs(h%2-1));local m=v-c
  local rgb={{c,x,0},{x,c,0},{0,c,x},{0,x,c},{x,0,c},{c,0,x}};local t=rgb[math.floor(h)+1]
  return Color3.new(t[1]+m,t[2]+m,t[3]+m)
 end
 local function parseHex(text)
  if type(text)~="string" then return nil end
  text=text:gsub("%s",""):gsub("^#","")
  if #text==3 or #text==4 then text=text:gsub(".",function(ch) return ch..ch end) end
  if (#text~=6 and #text~=8) or not text:match("^%x+$") then return nil end
  return Color3.fromRGB(tonumber(text:sub(1,2),16),tonumber(text:sub(3,4),16),tonumber(text:sub(5,6),16)),#text==8 and 1-tonumber(text:sub(7,8),16)/255 or nil
 end
 local function record(list,c,t,limit)
  local key=rgbHex(c,t,true)
  for i=#list,1,-1 do if list[i].Key==key then table.remove(list,i) end end
  table.insert(list,1,{Color=c,Transparency=t,Key=key});while #list>limit do table.remove(list) end
 end
 local function checker(parent)
  for y=0,1 do for x=0,5 do
   make("Frame",{Position=UDim2.fromScale(x/6,y/2),Size=UDim2.fromScale(1/6,.5),BackgroundColor3=(x+y)%2==0 and Color3.fromRGB(216,216,216) or Color3.fromRGB(134,134,134),Active=false},parent)
  end end
 end
 local function editorField(ui,parent,props)
  local box=make("TextBox",props,parent);box.ClearTextOnFocus=false;box.Font=Enum.Font.BuilderSans;box.TextSize=14
  box.TextXAlignment=Enum.TextXAlignment.Center;ui:_paint(box,"BackgroundColor3","field");ui:_paint(box,"TextColor3","text");ui:_stroke(box)
  return box
 end
 local function gradient(parent,colors,rotation,transparency)
  local props={Rotation=rotation or 0}
  if colors then
   local points={};for i,v in ipairs(colors) do points[i]=ColorSequenceKeypoint.new((i-1)/(#colors-1),v) end
   props.Color=ColorSequence.new(points)
  end
  if transparency then props.Transparency=NumberSequence.new(transparency[1],transparency[2]) end
  return make("UIGradient",props,parent)
 end
 local function colorSurface(ui,parent,position,dimensions)
  local box=ui:_frame(parent,{Position=position,Size=dimensions,ClipsDescendants=true})
  ui:_stroke(box);checker(box)
  local fill=make("Frame",{Size=UDim2.fromScale(1,1),Active=false},box)
  return box,fill
 end
 function NExisUI:CreateColorEditor(target,default,callback,options)
  local ui=self;options=options or {};local anchor=targetOf(target)
  assert(anchor and anchor:IsDescendantOf(ui.root),"Invalid color editor anchor")
  self.colorRecent=self.colorRecent or {};self.colorFavorites=self.colorFavorites or {}
  local c={Anchor=anchor,value=typeof(default)=="Color3" and default or Color3.fromRGB(128,128,128),
   alpha=options.TransparencyEnabled==false and 0 or bounded(options.Transparency,0,0,1),mode="Visual",enabled=true,rainbow=false,period=bounded(options.RainbowPeriod,5,.25,120),connections={}}
  c.default=c.value;c.defaultAlpha=c.alpha;c.hue,c.saturation=toHSV(c.value)
  if type(options.DefaultTab)=="string" and table.find({"Visual","RGB","HSV","Palette"},options.DefaultTab) then c.mode=options.DefaultTab end
  function c:Get() return self.value,self.alpha end
  function c:GetHex(includeAlpha) return rgbHex(self.value,self.alpha,includeAlpha==true) end
  function c:GetHSV() local h,s,v=toHSV(self.value);return (s==0 or v==0) and self.hue or h,v==0 and self.saturation or s,v end
  local function update(v,t,silent,remember,hue,saturation)
   c.value=v;c.alpha=options.TransparencyEnabled==false and 0 or math.clamp(t,0,1)
   local h,s,value=toHSV(v);if hue~=nil then c.hue=hue%1 elseif s>0 then c.hue=h end
   if saturation~=nil then c.saturation=saturation elseif value>0 then c.saturation=s end
   if c.Refresh then c:Refresh() end
   if c.OnPreview then call(c.OnPreview,c.value,c.alpha) end
   if remember then record(ui.colorRecent,c.value,c.alpha,12) end
   if not silent then call(callback,c.value,c.alpha) end
  end
  function c:SetRainbow(on,period)
   if self.destroyed then return false end
   if period~=nil then self.period=bounded(period,self.period,.25,120) end
   if on==true and options.RainbowEnabled==false then return false end
   if self.job then self.job:Destroy();self.job=nil end
   self.rainbow=on==true
   if self.rainbow then
    local phase=self.hue
    self.job=ui:ScheduleUpdate(1/30,function(dt)
     phase=(phase+dt/self.period)%1;update(fromHSV(phase,1,1),self.alpha,false,false,phase)
    end,{Owner=anchor,VisibleOnly=false,Immediate=false})
   end
   if self.Refresh then self:Refresh() end;return true
  end
  function c:Set(v,silent,preserveRainbow)
   if self.destroyed or typeof(v)~="Color3" then return self end
   if self.rainbow and not preserveRainbow then self:SetRainbow(false) end
   update(v,self.alpha,silent,not silent and not self:IsOpen());return self
  end
  function c:SetTransparency(v,silent)
   if self.destroyed then return self end
   update(self.value,bounded(v,self.alpha,0,1),silent,not silent and not self:IsOpen());return self
  end
  function c:SetHex(v,silent)
   local color,t=parseHex(v);if not color or self.destroyed then return false end
   if self.rainbow then self:SetRainbow(false) end
   update(color,t or self.alpha,silent,not silent and not self:IsOpen());return true
  end
  function c:SetRGB(r,g,b,silent)
   return self:Set(Color3.fromRGB(bounded(r,0,0,255),bounded(g,0,0,255),bounded(b,0,0,255)),silent)
  end
  function c:SetHSV(h,s,v,silent)
   if self.destroyed then return self end
   h=bounded(h,0,0,360)/360;s=bounded(s,0,0,100)/100;v=bounded(v,0,0,100)/100
   if self.rainbow then self:SetRainbow(false) end
   update(fromHSV(h,s,v),self.alpha,silent,not silent and not self:IsOpen(),h,s);return self
  end
  function c:Randomize(silent) return self:Set(Color3.fromRGB(math.random(0,255),math.random(0,255),math.random(0,255)),silent) end
  function c:Reset(silent) if self.rainbow then self:SetRainbow(false) end;update(self.default,self.defaultAlpha,silent,false);return self end
  function c:GetRecent() local out={};for i,v in ipairs(ui.colorRecent) do out[i]=copyDict(v) end;return out end
  function c:GetFavorites() local out={};for i,v in ipairs(ui.colorFavorites) do out[i]=copyDict(v) end;return out end
  function c:SaveFavorite()
   record(ui.colorFavorites,self.value,self.alpha,12);if self.RefreshPalette then self:RefreshPalette() end;return self
  end
  function c:RemoveFavorite(index)
   if ui.colorFavorites[index] then table.remove(ui.colorFavorites,index);if self.RefreshPalette then self:RefreshPalette() end;return true end;return false
  end
  function c:IsOpen() return self.Frame~=nil and self.Frame.Parent~=nil end
  function c:SetMode(mode)
   if not table.find({"Visual","RGB","HSV","Palette"},mode) then return false end
   self.mode=mode;if self.Refresh then self:Refresh() end;return true
  end
  function c:SetEnabled(on)
   self.enabled=on~=false;if not self.enabled then self:Close("disabled");self:SetRainbow(false) end;return self
  end
  function c:Close(reason)
   if not self.Frame then return end
   local frame=self.Frame;self.Frame=nil
   if ui.colorEditor==self then ui.colorEditor=nil end
   if self.dragging then ui:_cancelGesture();self.dragging=false end
   for _,connection in ipairs(self.connections) do connection:Disconnect() end;table.clear(self.connections)
   self.Refresh=nil;self.RefreshPalette=nil
   local motion=ui.uiMotion and ui.uiMotion[frame];if motion and motion.animation then motion.animation:Finish() end
   if frame.Parent then discard(ui,frame) end
   if reason=="cancel" or reason=="escape" then
    local snapshot=self.snapshot
    if snapshot then
     self:SetRainbow(false);update(snapshot.value,snapshot.alpha,false,false,snapshot.hue,snapshot.saturation);if snapshot.rainbow then self:SetRainbow(true,snapshot.period) end
    end
   elseif reason~="destroyed" and reason~="unload" then record(ui.colorRecent,self.value,self.alpha,12) end
   self.snapshot=nil;call(options.OnClose,reason or "closed",self.value,self.alpha)
  end
  function c:Destroy()
   if self.destroyed then return end;self:Close("destroyed");self:SetRainbow(false);self.destroyed=true
   if self.ownerConnection then self.ownerConnection:Disconnect();self.ownerConnection=nil end
  end
  function c:Toggle() if self:IsOpen() then self:Close("closed") else self:Open() end;return self end
  function c:Open()
   if self.destroyed or not self.enabled or not screenVisible(ui,anchor) then return false end
   if self:IsOpen() then return self end
   if ui.colorEditor then ui.colorEditor:Close("replaced") end
   ui:ClosePopup("color-editor");ui:HideTooltip();ui:_cancelGesture()
   self.snapshot={value=self.value,alpha=self.alpha,hue=self.hue,saturation=self.saturation,rainbow=self.rainbow,period=self.period}
   local frame=ui:_frame(ui.root,{Name="NExisUIColorEditor",ZIndex=190,Active=true,ClipsDescendants=true},"panel");ui:_stroke(frame)
   self.Frame=frame;ui.colorEditor=self
   local function bind(signal,fn) table.insert(self.connections,signal:Connect(fn)) end
   local function position()
    local v=ui.root.AbsoluteSize;local a=anchor.AbsolutePosition-ui.root.AbsolutePosition
    local margin=math.min(4,math.floor(math.min(v.X,v.Y)/4))
    local w=math.max(0,math.min(356,v.X-2*margin));local h=math.max(0,math.min(420,v.Y-2*margin))
    local y=a.Y+anchor.AbsoluteSize.Y+5;if y+h>v.Y-margin then y=a.Y-h-5 end
    frame.Position=offset(math.clamp(a.X,margin,math.max(margin,v.X-w-margin)),math.clamp(y,margin,math.max(margin,v.Y-h-margin)));frame.Size=offset(w,h)
    if self.FitContent then self:FitContent() end
   end
   position();bind(ui.root:GetPropertyChangedSignal("AbsoluteSize"),position)
   bind(anchor:GetPropertyChangedSignal("AbsolutePosition"),position);bind(anchor:GetPropertyChangedSignal("AbsoluteSize"),position)
   local ancestor=anchor
   while ancestor and ancestor~=ui.root do local obj=ancestor;if isGui(obj) then bind(obj:GetPropertyChangedSignal("Visible"),function() if obj.Visible==false then self:Close("anchor-hidden") end end) end;ancestor=ancestor.Parent end
   bind(UIS.InputBegan,function(input)
    if starts(input) or input.UserInputType==Enum.UserInputType.MouseButton2 then
     local p=pointer(input);if not inRect(p,frame) and not inRect(p,anchor) then self:Close("outside") end
    end
   end)
   local pad=math.max(8,uxInset(ui.appearance and ui.appearance.panelRadius or 0,ui.appearance and ui.appearance.borderWidth or 1))
   local scroll=ui:_scroll(frame,{Position=offset(pad,pad),Size=UDim2.new(1,-2*pad,1,-2*pad),CanvasSize=offset(0,401)})
   local body=ui:_frame(scroll,{Size=size(-math.max(5,(ui.appearance and ui.appearance.scrollbarWidth or 4)+2),400),BackgroundTransparency=1,ClipsDescendants=true})
   function self:FitContent()
    if not frame.Parent then return end
    local w,h=frame.Size.X.Offset,frame.Size.Y.Offset
    local padding=math.min(pad,math.floor(math.max(0,math.min(w,h)-1)/2))
    scroll.Position=offset(padding,padding);scroll.Size=UDim2.new(1,-2*padding,1,-2*padding)
    local gutter=math.max(5,(ui.appearance and ui.appearance.scrollbarWidth or 4)+2)
    local available=math.max(0,w-2*padding-gutter)
    local contentW=math.max(238,available)
    body.Size=offset(contentW,400)
    scroll.ScrollingDirection=contentW>available and Enum.ScrollingDirection.XY or Enum.ScrollingDirection.Y
    scroll.CanvasSize=offset(contentW>available and contentW+gutter or 0,401)
   end
   self:FitContent()
   local function button(parent,text,pos,sz,fn,token,icon)
    local b=ui:_button(parent,text,{Position=pos,Size=sz},token or "field");ui:_stroke(b)
    if icon then ui:BindIcon(b,icon) end;b.Activated:Connect(fn);return b
   end
   ui:_text(body,options.Title or "Color editor",{Position=offset(0,0),Size=size(-36,28),Font=Enum.Font.BuilderSansBold,TextSize=16})
   local close=button(body,"Close",UDim2.new(1,-28,0,0),offset(28,26),function() self:Close("closed") end)
   ui:BindIcon(close,"x",{only=true});ui:Tooltip(close,"Close editor")
   local tabs,pages={},{}
   for i,name in ipairs({"Visual","RGB","HSV","Palette"}) do
    tabs[name]=button(body,name,UDim2.new((i-1)/4,0,0,34),UDim2.new(.25,-4,0,28),function() self:SetMode(name) end)
    pages[name]=ui:_frame(body,{Position=offset(0,68),Size=size(0,192),BackgroundTransparency=1})
   end
   local visual=pages.Visual;local sv=make("TextButton",{Name="SaturationValue",Text="",Position=offset(0,0),Size=UDim2.new(1,-30,0,150),AutoButtonColor=false,ClipsDescendants=true},visual)
   local white=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),Active=false},sv);gradient(white,nil,0,{0,1})
   local black=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),Active=false},sv);gradient(black,nil,90,{1,0});ui:_stroke(sv)
   local marker=make("Frame",{Size=offset(12,12),AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,Active=false,ZIndex=3},sv)
   make("UICorner",{CornerRadius=UDim.new(.5,0)},marker);make("UIStroke",{Thickness=2,Color=Color3.new(1,1,1)},marker)
   local hue=make("TextButton",{Name="Hue",Text="",Position=UDim2.new(1,-24,0,0),Size=offset(24,150),AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),ClipsDescendants=true},visual)
   gradient(hue,{Color3.fromRGB(255,0,0),Color3.fromRGB(255,255,0),Color3.fromRGB(0,255,0),Color3.fromRGB(0,255,255),Color3.fromRGB(0,0,255),Color3.fromRGB(255,0,255),Color3.fromRGB(255,0,0)},90);ui:_stroke(hue)
   local hueMark=make("Frame",{Size=UDim2.new(1,0,0,4),AnchorPoint=Vector2.new(0,.5),BackgroundColor3=Color3.new(1,1,1),Active=false,ZIndex=3},hue);make("UIStroke",{Thickness=1,Color=Color3.new(0,0,0)},hueMark)
   local alpha=make("TextButton",{Name="Transparency",Text="",Position=offset(0,158),Size=size(0,24),AutoButtonColor=false,ClipsDescendants=true},visual)
   checker(alpha);local alphaFill=make("Frame",{Size=UDim2.fromScale(1,1),Active=false},alpha);gradient(alphaFill,nil,0,{0,1})
   local alphaMark=make("Frame",{Size=offset(4,24),AnchorPoint=Vector2.new(.5,0),BackgroundColor3=Color3.new(1,1,1),Active=false,ZIndex=3},alpha);make("UIStroke",{Thickness=1,Color=Color3.new(0,0,0)},alphaMark)
   alpha.Visible=options.TransparencyEnabled~=false
   local function drag(obj,fn)
    obj.InputBegan:Connect(function(input)
     if not starts(input) then return end
     local function move(p) if not self:IsOpen() then return end;local a,s=obj.AbsolutePosition,obj.AbsoluteSize;fn(math.clamp((p.X-a.X)/math.max(1,s.X),0,1),math.clamp((p.Y-a.Y)/math.max(1,s.Y),0,1)) end
     if ui:_begin(input,move,function() self.dragging=false end) then self.dragging=true;move(pointer(input)) end
    end)
   end
   drag(sv,function(x,y) self:SetHSV(self.hue*360,x*100,(1-y)*100) end)
   drag(hue,function(_,y) local _,s,v=self:GetHSV();self:SetHSV(y*360,s*100,v*100) end)
   drag(alpha,function(x) self:SetTransparency(x) end)
   local fields={}
   for _,mode in ipairs({"RGB","HSV"}) do
    fields[mode]={}
    local names=mode=="RGB" and {"Red (0–255)","Green (0–255)","Blue (0–255)"} or {"Hue (0–360°)","Saturation (0–100%)","Value (0–100%)"}
    for i,name in ipairs(names) do
     local y=(i-1)*45
     ui:_text(pages[mode],name,{Position=offset(0,y),Size=UDim2.new(.56,0,0,30)},"muted")
     local box=editorField(ui,pages[mode],{Text="",Position=UDim2.new(.56,0,0,y),Size=UDim2.new(.44,0,0,30)})
     fields[mode][i]=box
     box.FocusLost:Connect(function()
      if box.Text==box:GetAttribute("NExisUILastValue") then return end
      local vals={};for j,b in ipairs(fields[mode]) do vals[j]=tonumber(b.Text) end
      if vals[1] and vals[2] and vals[3] then if mode=="RGB" then self:SetRGB(vals[1],vals[2],vals[3]) else self:SetHSV(vals[1],vals[2],vals[3]) end
      else self:Refresh() end
     end)
    end
    if options.TransparencyEnabled~=false then
     ui:_text(pages[mode],"Transparency (0–100%)",{Position=offset(0,135),Size=UDim2.new(.56,0,0,30)},"muted")
     local box=editorField(ui,pages[mode],{Text="",Position=UDim2.new(.56,0,0,135),Size=UDim2.new(.44,0,0,30)});fields[mode][4]=box
     box.FocusLost:Connect(function() local n=tonumber(box.Text);if n then self:SetTransparency(n/100) else self:Refresh() end end)
    end
   end
   local palette=pages.Palette;local slots={}
   local presets=options.Palette or {"#FFFFFF","#C0C8D0","#202429","#000000","#E05263","#FFA043","#F5D34F","#6BCB77","#49BFD7","#64A0FA","#9974EC","#E47BB6"}
   for group,section in ipairs({"Presets","Recent","Favorites"}) do
    ui:_text(palette,group==3 and "Favorites (right-click to remove)" or section,{Position=offset(0,(group-1)*56),Size=size(0,22)},"muted")
    slots[group]={}
    for i=1,12 do
     local b=make("TextButton",{Text="",Position=UDim2.new((i-1)/12,0,0,(group-1)*56+23),Size=UDim2.new(1/12,-3,0,25),AutoButtonColor=false,ClipsDescendants=true},palette);ui:_stroke(b)
     slots[group][i]=b
     b.Activated:Connect(function()
      local entry=group==1 and presets[i] or group==2 and ui.colorRecent[i] or ui.colorFavorites[i]
      if group==1 then if typeof(entry)=="Color3" then self:Set(entry) elseif entry then self:SetHex(entry) end
      elseif entry then if self.rainbow then self:SetRainbow(false) end;update(entry.Color,entry.Transparency,false,false) end
     end)
     if group==3 then b.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton2 then self:RemoveFavorite(i) end end) end
    end
   end
   function self:RefreshPalette()
    for group,items in ipairs({presets,ui.colorRecent,ui.colorFavorites}) do
     for i,b in ipairs(slots[group]) do
      local entry=items[i];local col,t
      if group==1 then if typeof(entry)=="Color3" then col=entry else col,t=parseHex(entry) end elseif entry then col=entry.Color;t=entry.Transparency end
      b.Visible=col~=nil;if col then b.BackgroundColor3=col;b.BackgroundTransparency=t or 0 end
     end
    end
   end
   local _,preview=colorSurface(ui,body,offset(0,266),offset(50,30))
   local hex=editorField(ui,body,{Text="",Position=offset(56,266),Size=UDim2.new(1,-56,0,30)})
   hex.FocusLost:Connect(function() if not self:SetHex(hex.Text) then self:Refresh() end end)
   local rainbow=button(body,"Rainbow",offset(0,304),UDim2.new(.48,-3,0,28),function() self:SetRainbow(not self.rainbow) end)
   local random=button(body,"Random",UDim2.new(.48,3,0,304),UDim2.new(.52,-3,0,28),function() self:Randomize() end,"field","refresh-cw")
   rainbow.Visible=options.RainbowEnabled~=false
   local speed=editorField(ui,body,{Text="",Position=UDim2.new(.55,0,0,338),Size=UDim2.new(.45,0,0,28)})
   local speedLabel=ui:_text(body,"Rainbow period (s)",{Position=offset(0,338),Size=UDim2.new(.55,-4,0,28)},"muted")
   speed.Visible=rainbow.Visible;speedLabel.Visible=rainbow.Visible
   speed.FocusLost:Connect(function() local v=tonumber(speed.Text);if v then self:SetRainbow(self.rainbow,v) else self:Refresh() end end)
   local function bottom(text,x,fn,token) return button(body,text,UDim2.new(x/4,0,0,372),UDim2.new(.25,-3,0,28),fn,token) end
   bottom("Reset",0,function() self:Reset() end);bottom("Favorite",1,function() self:SaveFavorite() end)
   bottom("Cancel",2,function() self:Close("cancel") end);bottom("Apply",3,function() self:Close("apply") end,"accent")
   function self:Refresh()
    local h,s,v=self:GetHSV();sv.BackgroundColor3=fromHSV(h,1,1);marker.Position=UDim2.fromScale(s,1-v);hueMark.Position=UDim2.fromScale(0,h);alphaMark.Position=UDim2.fromScale(self.alpha,0);alphaFill.BackgroundColor3=self.value
    preview.BackgroundColor3=self.value;preview.BackgroundTransparency=self.alpha
    if UIS:GetFocusedTextBox()~=hex then hex.Text=self:GetHex(options.TransparencyEnabled~=false and self.alpha>0) end
    local values={RGB={self.value.R*255,self.value.G*255,self.value.B*255,self.alpha*100},HSV={h*360,s*100,v*100,self.alpha*100}}
    for mode,boxes in pairs(fields) do for i,box in ipairs(boxes) do if UIS:GetFocusedTextBox()~=box then box.Text=string.format(i==1 and mode=="HSV" and "%.1f" or "%.0f",values[mode][i]);box:SetAttribute("NExisUILastValue",box.Text) end end end
    for mode,page in pairs(pages) do local on=mode==self.mode;page.Visible=on;ui:_paint(tabs[mode],"BackgroundColor3",on and "accent" or "field");ui:_paint(tabs[mode],"TextColor3",on and "ink" or "text") end
    ui:_paint(rainbow,"BackgroundColor3",self.rainbow and "accent" or "field");ui:_paint(rainbow,"TextColor3",self.rainbow and "ink" or "text")
    if UIS:GetFocusedTextBox()~=speed then speed.Text=string.format("%.2f",self.period) end
   end
   self:RefreshPalette();self:Refresh()
   if ui._motionPopup then ui:_motionPopup({frame=frame,scroll=scroll,stack={}}) end
   return self
  end
  c.ownerConnection=anchor.Destroying:Connect(function() c:Destroy() end)
  return c
 end
 function Panel:ColorPicker(text,default,callback,options)
  options=copyDict(options);options.Title=options.Title or tostring(text)
  local ui=self.ui;local row=self:_row(54);ui:_text(row,text,{Size=size(0,20)})
  local button=ui:_button(row,"Edit color",{Position=offset(0,23),Size=size(0,30),ClipsDescendants=true});ui:_stroke(button)
  button.TextTransparency=1
  local swatch,fill=colorSurface(ui,button,offset(5,4),offset(33,22))
  local hex=editorField(ui,button,{Text="",Position=offset(44,3),Size=size(-74,24),BackgroundTransparency=1});hex.TextXAlignment=Enum.TextXAlignment.Left
  ui:CreateGlyph(button,"chevron-down",{position=UDim2.new(1,-14,.5,0),size=14})
  local function fit()
   local w=button.AbsoluteSize.X
   hex.Visible=w>=106;swatch.Size=offset(math.min(33,math.max(10,w-33)),22)
  end
  button:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
  local c=ui:CreateColorEditor(button,default,callback,options);c.Row=row;c.Button=button;c.Swatch=swatch;c.Hex=hex
  c.OnPreview=function(v,t) fill.BackgroundColor3=v;fill.BackgroundTransparency=t;if UIS:GetFocusedTextBox()~=hex then hex.Text=c:GetHex(t>0) end end
  hex.FocusLost:Connect(function() if not c:SetHex(hex.Text) then hex.Text=c:GetHex(c.alpha>0) end end)
  c.OnPreview(c.value,c.alpha)
  local enabled=c.SetEnabled
  function c:SetEnabled(v) enabled(self,v);button.Interactable=self.enabled;button.Selectable=self.enabled;hex.TextEditable=self.enabled;return self end
  button.Activated:Connect(function() c:Toggle() end);ui:Tooltip(button,"Open color editor")
  if options.Rainbow==true then c:SetRainbow(true) end
  return c
 end
 -- Close editor before competing overlays or workspace changes. Escape cancels edits.
 local popup=NExisUI.OpenPopup
 function NExisUI:OpenPopup(...) if self.colorEditor then self.colorEditor:Close("replaced") end;return popup(self,...) end
 local nav=NExisUI._navKey
 function NExisUI:_navKey(input,processed)
  if self.colorEditor and input.KeyCode==Enum.KeyCode.Escape then self.colorEditor:Close("escape");return true end
  return nav(self,input,processed)
 end
 local tab=NExisUI.SelectTab
 function NExisUI:SelectTab(value,...)
  if self.colorEditor and value~=self.current and value~=nil then self.colorEditor:Close("tab-changed") end
  return tab(self,value,...)
 end
 local visible=NExisUI.SetVisible
 function NExisUI:SetVisible(value,...) if value==false and self.colorEditor then self.colorEditor:Close("hidden") end;return visible(self,value,...) end
 local modal=NExisUI.Modal
 function NExisUI:Modal(...) if self.colorEditor then self.colorEditor:Close("modal") end;return modal(self,...) end
 local command=NExisUI.OpenCommandPalette
 function NExisUI:OpenCommandPalette(...) if self.colorEditor then self.colorEditor:Close("palette") end;return command(self,...) end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  if self.colorEditor then self.colorEditor:Close("unload") end
  local menus={};for _,h in pairs(self.contextMenus or {}) do table.insert(menus,h) end
  for _,h in ipairs(menus) do h:Destroy() end
  return cleanup(self)
 end
 local new=NExisUI.new
 function NExisUI.new(opts)
  local ui=new(opts)
  if not ui.unloaded and not (type(opts)=="table" and opts.windowContextMenu==false) then
   ui:SetWindowContextMenu(function()
    return {
     {text=ui.maximized and "Restore" or "Maximize",icon="maximize-2",callback=function() ui:ToggleMaximized() end},
     {text="Minimize",icon="minus",callback=function() ui:SetVisible(false) end},
     {text="Center",icon="move",callback=function() ui:Center() end},
     {text="Lock layout",checked=function() return ui.locked==true end,onChange=function(v) ui:SetLocked(v) end},
     {text="Visual priority",checked=function() return ui:IsVisualPriority() end,onChange=function(v) ui:SetVisualPriority(v) end},
     {separator=true},{text="Close window",icon="x",danger=true,callback=function() ui:Close() end}
    }
   end)
  end
  return ui
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.ContextMenuBindings=true;c.AdvancedColorEditor=true;return c end
end

-- v3.8.0: screen-layer priority and retained chart engine.
do
 NExisUI.VERSION="3.8.0"
 local MAX_ORDER=2147483647
 local function orderAbove(ui)
  local high=math.max(math.floor(bounded(ui.priorityOrder,10000,100,MAX_ORDER)),math.min(MAX_ORDER,(ui.normalDisplayOrder or 0)+1))
  local parent=ui.gui and ui.gui.Parent
  if parent then
   for _,obj in ipairs(parent:GetChildren()) do
    if obj~=ui.gui and obj:IsA("ScreenGui") and obj:GetAttribute("NExisUIOwned")~=true then
     high=math.max(high,math.min(MAX_ORDER,math.floor(finite(obj.DisplayOrder,0))+1))
    end
   end
  end
  return high
 end
 local refreshManager=Manager._refresh
 function Manager:_refresh()
  local normal,raised={},{}
  for _,id in ipairs(self.order) do
   local ui=self.windows[id]
   if ui then table.insert(ui.visualPriority and raised or normal,id) end
  end
  for _,id in ipairs(raised) do table.insert(normal,id) end
  self.order=normal
  refreshManager(self)
  local high=self.baseDisplayOrder+#self.order+1
  for _,id in ipairs(raised) do high=math.max(high,orderAbove(self.windows[id])) end
  for i,id in ipairs(raised) do self.windows[id].gui.DisplayOrder=math.min(MAX_ORDER,high+i-1) end
 end
 function NExisUI:RefreshVisualPriority()
  if self.unloaded or not self.gui or not self.gui.Parent then return false end
  if self.manager then self.manager:_refresh()
  elseif self.visualPriority then self.gui.DisplayOrder=orderAbove(self)
  elseif self.normalDisplayOrder~=nil then self.gui.DisplayOrder=self.normalDisplayOrder end
  return true
 end
 local function updateButton(ui)
  if not ui.priorityButton then return end
  ui:_paint(ui.priorityButton,"BackgroundColor3",ui.visualPriority and "accent" or "field")
  ui:_paint(ui.priorityButton,"TextColor3",ui.visualPriority and "ink" or "text")
 end
 local function disconnectWatch(ui)
  for _,c in ipairs(ui.priorityConnections or {}) do c:Disconnect() end
  ui.priorityConnections={}
 end
 local function watch(ui)
  disconnectWatch(ui)
  local parent=ui.gui.Parent;if not parent then return end
  local function bind(signal,fn) if signal then table.insert(ui.priorityConnections,signal:Connect(fn)) end end
  local function peer(obj)
   if obj~=ui.gui and obj:IsA("ScreenGui") and obj:GetAttribute("NExisUIOwned")~=true then
    bind(obj:GetPropertyChangedSignal("DisplayOrder"),function() if ui.visualPriority then ui:RefreshVisualPriority() end end)
   end
  end
  for _,obj in ipairs(parent:GetChildren()) do peer(obj) end
  bind(parent.ChildAdded,function(obj) peer(obj);if ui.visualPriority then ui:RefreshVisualPriority() end end)
  bind(parent.ChildRemoved,function() if ui.visualPriority then watch(ui);ui:RefreshVisualPriority() end end)
 end
 function NExisUI:IsVisualPriority() return self.visualPriority==true end
 function NExisUI:SetVisualPriority(enabled,order)
  if self.unloaded or not self.gui or not self.gui.Parent then return false end
  if order~=nil then
   if not finite(order,nil) then return false end
   self.priorityOrder=math.floor(bounded(order,10000,100,MAX_ORDER))
  end
  enabled=enabled==true
  local changed=enabled~=(self.visualPriority==true)
  if enabled and not self.visualPriority then
   self.normalDisplayOrder=self.gui.DisplayOrder;self.visualPriority=true;watch(self)
  elseif not enabled and self.visualPriority then
   self.visualPriority=false;disconnectWatch(self)
  else self.visualPriority=enabled end
  if changed and enabled and self.manager then self.manager:Focus(self) else self:RefreshVisualPriority() end;updateButton(self)
  self:Emit("window.priority",self.visualPriority,self.gui.DisplayOrder)
  return true
 end
 function NExisUI:ToggleVisualPriority() return self:SetVisualPriority(not self:IsVisualPriority()) end
 -- Layer priority only changes our ScreenGui. CoreGui and other game GUIs remain untouched.
 local chrome=NExisUI._applyChrome
 function NExisUI:_applyChrome(...)
  local result=chrome(self,...)
  if self.priorityButton and self.priorityButton.Parent and self.appearance then
   local y=self.appearance.header=="Profile" and 20 or 4
   self.priorityButton.Position=UDim2.new(1,-170,0,y);self.priorityButton.Size=offset(32,30)
   local x=self.titleBar.Position.X.Offset
   self.titleBar.Size=UDim2.new(1,-174-x,0,self.appearance.header=="Profile" and 32 or 38)
   self.profileSubtitle.Size=UDim2.new(1,-184-x,0,18)
  end
  return result
 end
 local new=NExisUI.new
 function NExisUI.new(opts)
  local ui=new(opts);opts=opts or {}
  if ui.unloaded then return ui end
  ui.priorityOrder=math.floor(bounded(opts.priorityOrder,10000,100,MAX_ORDER))
  if opts.priorityButton~=false then
   local b=ui:_button(ui.titleBar.Parent,"Visual priority",{Name="NExisUIVisualPriority",Size=offset(32,30)})
   ui.priorityButton=b;ui:BindIcon(b,"panels-top-left",{only=true})
   ui:Tooltip(b,"Visual priority: above supported game interface layers")
   b.Activated:Connect(function() ui:ToggleVisualPriority() end)
   ui:_applyChrome()
  end
  if opts.visualPriority==true then ui:SetVisualPriority(true) end
  return ui
 end
 local cleanup=NExisUI._cleanup
 function NExisUI:_cleanup() disconnectWatch(self);return cleanup(self) end

 -- Chart data is copied and bounded so rendering is independent of application mutations.
 local Chart={};Chart.__index=Chart
 local TYPES={"Bar","Line","Area","Step","Scatter","HorizontalBar","StackedBar","Histogram","Pie","Donut","Radar","Heatmap","Candlestick","Gauge"}
 local typeNames={};for _,name in ipairs(TYPES) do typeNames[string.lower(name)]=name end
 local COLORS={"accent","good",Color3.fromRGB(241,171,86),Color3.fromRGB(174,139,245),Color3.fromRGB(242,117,138),Color3.fromRGB(67,191,208),Color3.fromRGB(169,179,193),Color3.fromRGB(219,212,108)}
 local function number(v,default) return math.clamp(finite(v,default),-1e12,1e12) end
 local function normalized(data,cap)
  local out={}
  for i=math.max(1,#data-cap+1),#data do
   local item=data[i];local p
   if type(item)=="number" and finite(item,nil) then p={X=i,Y=number(item,0),Label=tostring(i)}
   elseif type(item)=="table" then
    local y=item.Y or item.y or item.Value or item.value or item.Close or item.close or item[2] or item[1]
    if finite(y,nil) then
     local x=item.X or item.x or (type(item[1])=="number" and item[2]~=nil and item[1]) or i
     p={X=number(x,i),Y=number(y,0),Label=tostring(item.Label or item.label or (type(item[1])=="string" and item[1]) or i):sub(1,80),
      Open=number(item.Open or item.open,y),High=number(item.High or item.high,y),Low=number(item.Low or item.low,y),Close=number(item.Close or item.close,y),Color=item.Color or item.color}
     p.High=math.max(p.High,p.Open,p.Close);p.Low=math.min(p.Low,p.Open,p.Close)
    end
   end
   if p then table.insert(out,p) end
  end
  return out
 end
 local function seriesData(source,cap)
  local out={}
  for i,s in ipairs(source or {}) do
   if i>8 then break end
   if type(s)=="table" then
    local data=s.Data or s.data or s.Values or s.values or {}
    if type(data)=="table" then table.insert(out,{Name=tostring(s.Name or s.name or ("Series "..i)):sub(1,80),Color=s.Color or s.color or COLORS[i],Data=normalized(data,cap),Visible=s.Visible~=false}) end
   end
  end
  return out
 end
 local function cloneSeries(source)
  local out={};for i,s in ipairs(source) do local c=copyDict(s);c.Data={};for j,p in ipairs(s.Data) do c.Data[j]=copyDict(p) end;out[i]=c end;return out
 end
 local function fmt(n)
  if math.abs(n)>=100000 or (n~=0 and math.abs(n)<.001) then return string.format("%.2g",n) end
  return string.format("%.3g",n)
 end
 local function resolveType(ui,name)
  if type(name)~="string" then return nil end
  return typeNames[string.lower(name)] or (ui.chartTypes and ui.chartTypes[name] and name)
 end
 function NExisUI:GetChartTypes()
  local out={table.unpack(TYPES)};local custom={}
  for name in pairs(self.chartTypes or {}) do table.insert(custom,name) end;table.sort(custom)
  for _,name in ipairs(custom) do table.insert(out,name) end;return out
 end
 function NExisUI:RegisterChartType(name,renderer)
  if type(name)~="string" or not name:match("^[%w_%-]+$") or #name>48 or type(renderer)~="function" or typeNames[string.lower(name)] then return false,"Invalid or built-in chart type" end
  self.chartTypes=self.chartTypes or {};self.chartTypes[name]=renderer;return true
 end
 local function bounds(chart,series,kind)
  local min,max=math.huge,-math.huge;local xmin,xmax=math.huge,-math.huge;local count=0
  for _,s in ipairs(series) do
   count=math.max(count,#s.Data)
   for _,p in ipairs(s.Data) do
    min=math.min(min,kind=="Candlestick" and p.Low or p.Y);max=math.max(max,kind=="Candlestick" and p.High or p.Y)
    xmin=math.min(xmin,p.X);xmax=math.max(xmax,p.X)
   end
  end
  if min==math.huge then min,max,xmin,xmax=0,1,0,1 end
  if kind=="StackedBar" then
   for i=1,count do
    local pos,neg=0,0;for _,s in ipairs(series) do local p=s.Data[i];if p then if p.Y>=0 then pos=pos+p.Y else neg=neg+p.Y end end end
    min=math.min(min,neg);max=math.max(max,pos)
   end
  end
  if kind=="Bar" or kind=="HorizontalBar" or kind=="StackedBar" or kind=="Area" or kind=="Gauge" or kind=="Radar" then min=math.min(min,0);max=math.max(max,0) end
  min=number(chart.Options.Min or chart.Options.min,min);max=number(chart.Options.Max or chart.Options.max,max)
  if max<=min then max=min+math.max(1,math.abs(min)*.01) end
  xmin=number(chart.Options.XMin,xmin);xmax=number(chart.Options.XMax,xmax)
  if xmax<=xmin then xmin=xmin-.5;xmax=xmax+.5 end
  return min,max,xmin,xmax,count
 end
 local function label(ctx,x,y,w,text,color,align)
  if w<=0 then return end
  ctx.Draw:Text(x,y,tostring(text),{Width=w,Height=14,TextSize=11,Color=color or "muted",Align=align or Enum.TextXAlignment.Left})
 end
 local function rect(ctx,x,y,w,h,color,opacity)
  -- Clip before submitting native shape geometry so fixed ranges remain safe.
  local p=ctx.Plot;local x2,y2=math.min(x+w,p.Right),math.min(y+h,p.Bottom)
  x=math.max(x,p.Left);y=math.max(y,p.Top)
  if x2>x and y2>y then ctx.Draw:RectFilled(x,y,x2-x,y2-y,{Color=color,Opacity=opacity or 1}) end
 end
 local function hit(ctx,x,y,w,h,s,p,i)
  ctx:AddHit(x,y,w,h,{Series=s.Name,Point=copyDict(p),Index=i,Value=p.Y,Label=p.Label})
 end
 local function colorOf(ctx,s,i) return s.Color or COLORS[(i-1)%#COLORS+1] end
 local function axes(ctx,kind)
  local p=ctx.Plot;local opt=ctx.Options
  if opt.Axes==false and opt.Grid==false then return end
  local horizontal=kind=="HorizontalBar";local ticks=4
  for i=0,ticks do
   local x=p.Left+p.Width*i/ticks;local y=p.Bottom-p.Height*i/ticks
   if horizontal then
    if opt.Grid~=false then ctx.Draw:Line(x,p.Top,x,p.Bottom,{Color="border",Opacity=.65}) end
    if opt.Axes~=false then label(ctx,math.max(p.Left,x-18),p.Bottom+3,36,fmt(ctx.Min+(ctx.Max-ctx.Min)*i/ticks),"muted",Enum.TextXAlignment.Center) end
   else
    if opt.Grid~=false then ctx.Draw:Line(p.Left,y,p.Right,y,{Color="border",Opacity=.65}) end
    if opt.Axes~=false then label(ctx,1,y-7,p.Left-5,fmt(ctx.Min+(ctx.Max-ctx.Min)*i/ticks),"muted",Enum.TextXAlignment.Right) end
   end
  end
  if opt.Axes~=false then
   ctx.Draw:Line(p.Left,p.Top,p.Left,p.Bottom,{Color="border"});ctx.Draw:Line(p.Left,p.Bottom,p.Right,p.Bottom,{Color="border"})
   if not horizontal then
    local first=ctx.Series[1] and ctx.Series[1].Data or {}
    if #first>0 then
     local a=first[1].Label;local z=first[#first].Label
     label(ctx,p.Left,p.Bottom+3,p.Width*.48,a);label(ctx,p.Left+p.Width*.52,p.Bottom+3,p.Width*.48,z,"muted",Enum.TextXAlignment.Right)
    end
   end
  end
 end
 local function continuous(ctx,kind)
  axes(ctx,kind)
  local p=ctx.Plot
  for si,s in ipairs(ctx.Series) do
   local points={};local col=colorOf(ctx,s,si)
   for i,v in ipairs(s.Data) do
    local x,y=ctx:X(v.X),ctx:Y(v.Y)
    points[i]={x,y}
    if kind=="Scatter" or ctx.Options.Points==true or #s.Data==1 then ctx.Draw:CircleFilled(x,y,math.min(4,math.max(1,p.Width/40)),{Color=col}) end
    hit(ctx,x-6,y-6,12,12,s,v,i)
   end
   if kind=="Area" then
    local base=ctx:Y(0)
    -- Bounded, reusable vertical strips interpolate the polyline; no pixel textures.
    local maxStrips=math.min(96,math.max(2,math.floor(p.Width/3)))
    for i=1,#points-1 do
     local a,b=points[i],points[i+1];local dx=b[1]-a[1]
     if dx>0 then
      local steps=math.max(1,math.floor(maxStrips/math.max(1,#points-1)))
      for j=0,steps-1 do local t=(j+.5)/steps;local y=a[2]+(b[2]-a[2])*t;rect(ctx,a[1]+dx*j/steps,math.min(y,base),dx/steps+.25,math.abs(base-y),col,.22) end
     end
    end
   end
   if kind~="Scatter" then
    for i=1,#points-1 do
     local a,b=points[i],points[i+1]
     if kind=="Step" then ctx.Draw:Line(a[1],a[2],b[1],a[2],{Color=col,Thickness=2});ctx.Draw:Line(b[1],a[2],b[1],b[2],{Color=col,Thickness=2})
     else ctx.Draw:Line(a[1],a[2],b[1],b[2],{Color=col,Thickness=2}) end
    end
   end
  end
 end
 local function bars(ctx,kind)
  axes(ctx,kind);local p=ctx.Plot;local n=math.max(1,ctx.Count);local m=math.max(1,#ctx.Series)
  local pos,neg={},{}
  for si,s in ipairs(ctx.Series) do
   local col=colorOf(ctx,s,si)
   for i,v in ipairs(s.Data) do
    if kind=="HorizontalBar" then
     local slot=p.Height/n;local h=slot*.84/m;local y=p.Top+(i-1)*slot+slot*.08+(si-1)*h
     local x0=p.Left+math.clamp((0-ctx.Min)/(ctx.Max-ctx.Min),0,1)*p.Width
     local x=p.Left+math.clamp((v.Y-ctx.Min)/(ctx.Max-ctx.Min),0,1)*p.Width
     rect(ctx,math.min(x,x0),y,math.abs(x-x0),math.max(1,h-1),col);hit(ctx,math.min(x,x0),y,math.max(3,math.abs(x-x0)),h,s,v,i)
     if si==1 and ctx.Options.Axes~=false and slot>=14 then label(ctx,0,y,p.Left-4,v.Label,"muted",Enum.TextXAlignment.Right) end
    else
     local slot=p.Width/n;local width=slot*.84/(kind=="StackedBar" and 1 or m)
     local x=p.Left+(i-1)*slot+slot*.08+(kind=="StackedBar" and 0 or (si-1)*width)
     local base=0
     if kind=="StackedBar" then
      local arr=v.Y>=0 and pos or neg;base=arr[i] or 0;arr[i]=base+v.Y
     end
     local y0,y=ctx:Y(base),ctx:Y(base+v.Y)
     rect(ctx,x,math.min(y,y0),math.max(1,width-1),math.abs(y0-y),col);hit(ctx,x,math.min(y,y0),math.max(2,width),math.max(3,math.abs(y0-y)),s,v,i)
    end
   end
  end
 end
 local function histogram(ctx)
  axes(ctx,"Bar")
  local p=ctx.Plot;local s=ctx.Series[1];if not s then return end
  local n=math.max(1,#s.Data);local width=p.Width/n
  for i,v in ipairs(s.Data) do
   local y=ctx:Y(v.Y);local x=p.Left+(i-1)*width
   rect(ctx,x,y,math.max(1,width-1),ctx:Y(0)-y,s.Color);hit(ctx,x,y,width,math.max(3,ctx:Y(0)-y),s,v,i)
  end
 end
 local function candlestick(ctx)
  axes(ctx,"Candlestick");local s=ctx.Series[1];if not s then return end
  local p=ctx.Plot;local w=p.Width/math.max(1,#s.Data)
  for i,v in ipairs(s.Data) do
   local x=p.Left+(i-.5)*w;local col=v.Close>=v.Open and "good" or Color3.fromRGB(229,107,115)
   ctx.Draw:Line(x,ctx:Y(v.High),x,ctx:Y(v.Low),{Color=col,Thickness=1})
   local a,b=ctx:Y(v.Open),ctx:Y(v.Close);rect(ctx,x-w*.3,math.min(a,b),w*.6,math.max(1,math.abs(a-b)),col)
   hit(ctx,x-w*.5,math.min(ctx:Y(v.High),ctx:Y(v.Low)),w,math.max(3,math.abs(ctx:Y(v.High)-ctx:Y(v.Low))),s,v,i)
  end
 end
 local function rasterPie(ctx,donut)
  local p=ctx.Plot;local s=ctx.Series[1];if not s then return end
  local entries,total={},0
  for i,v in ipairs(s.Data) do if i<=24 and v.Y>0 then total=total+v.Y;table.insert(entries,{Point=v,Stop=total,Color=v.Color or COLORS[(i-1)%#COLORS+1],Index=i}) end end
  if total<=0 then return end
  for _,e in ipairs(entries) do e.Stop=e.Stop/total end
  local cx,cy=p.Left+p.Width*.5,p.Top+p.Height*.5;local r=math.max(1,math.min(p.Width,p.Height)*.45)
  local steps=math.min(48,math.max(10,math.ceil(r*2)));local step=2*r/steps
  -- Scanline runs: bounded number of rectangles, no per-pixel instances.
  for iy=0,steps-1 do
   local yy=-r+(iy+.5)*step;local prev,start=nil,0
   for ix=0,steps do
    local xx=-r+(ix+.5)*step;local e
    local d=xx*xx+yy*yy
    if ix<steps and d<=r*r and (not donut or d>=r*r*.36) then
     local angle=((math.atan2 or math.atan)(yy,xx)/(2*math.pi)+.25)%1
     for _,part in ipairs(entries) do if angle<=part.Stop then e=part;break end end
    end
    if e~=prev then
     if prev then rect(ctx,cx-r+start*step,cy-r+iy*step,(ix-start)*step+.2,step+.2,prev.Color) end
     start=ix;prev=e
    end
   end
  end
  if donut then label(ctx,cx-r*.55,cy-7,r*1.1,fmt(total),"text",Enum.TextXAlignment.Center) end
  ctx.Radial={X=cx,Y=cy,R=r,Inner=donut and r*.6 or 0,Entries=entries,Series=s}
 end
 local function radar(ctx)
  local p=ctx.Plot;local n=math.min(16,ctx.Count);if n<3 then return end
  local cx,cy=p.Left+p.Width*.5,p.Top+p.Height*.5;local r=math.min(p.Width,p.Height)*.36
  local function at(i,f) local a=(i-1)*2*math.pi/n-math.pi/2;return cx+math.cos(a)*r*f,cy+math.sin(a)*r*f end
  for j=1,4 do local points={};for i=1,n do local x,y=at(i,j/4);points[i]=Vector2.new(x,y) end;ctx.Draw:Polyline(points,{Color="border"},true) end
  for i=1,n do local x,y=at(i,1);ctx.Draw:Line(cx,cy,x,y,{Color="border"}) end
  for si,s in ipairs(ctx.Series) do
   local points={};for i=1,n do local v=s.Data[i];if not v then break end;local f=math.clamp((v.Y-ctx.Min)/(ctx.Max-ctx.Min),0,1);local x,y=at(i,f);points[i]=Vector2.new(x,y);ctx.Draw:CircleFilled(x,y,3,{Color=colorOf(ctx,s,si)});hit(ctx,x-6,y-6,12,12,s,v,i) end
   if #points>1 then ctx.Draw:Polyline(points,{Color=colorOf(ctx,s,si),Thickness=2},#points==n) end
  end
 end
 local function heatmap(ctx)
  local p=ctx.Plot;local m=math.max(1,#ctx.Series);local n=math.max(1,ctx.Count)
  for si,s in ipairs(ctx.Series) do for i,v in ipairs(s.Data) do
   local x,y=p.Left+(i-1)*p.Width/n,p.Top+(si-1)*p.Height/m
   local amount=math.clamp((v.Y-ctx.Min)/(ctx.Max-ctx.Min),0,1)
   local col=Color3.new(.10+.8*amount,.20+.32*amount,.40+.02*amount)
   rect(ctx,x,y,math.max(1,p.Width/n-2),math.max(1,p.Height/m-2),col)
   hit(ctx,x,y,p.Width/n,p.Height/m,s,v,i)
  end end
 end
 local function gauge(ctx)
  local s=ctx.Series[1];local v=s and s.Data[#s.Data];if not v then return end
  local p=ctx.Plot;local cx,cy=p.Left+p.Width*.5,p.Top+p.Height*.7;local r=math.min(p.Width*.43,p.Height*.58)
  local progress=math.clamp((v.Y-ctx.Min)/(ctx.Max-ctx.Min),0,1)
  for i=0,47 do
   local a,b=math.pi+i*math.pi/48,math.pi+(i+1)*math.pi/48
   ctx.Draw:Line(cx+math.cos(a)*r,cy+math.sin(a)*r,cx+math.cos(b)*r,cy+math.sin(b)*r,{Color=(i+.5)/48<=progress and s.Color or "border",Thickness=math.max(3,r*.18)})
  end
  label(ctx,cx-r*.6,cy-22,r*1.2,fmt(v.Y),"text",Enum.TextXAlignment.Center)
  hit(ctx,cx-r,cy-r,r*2,r,s,v,#s.Data)
 end
 local function histogramSeries(chart,series)
  local s=series[1];if not s or #s.Data==0 then return series end
  local lo,hi=math.huge,-math.huge;for _,v in ipairs(s.Data) do lo=math.min(lo,v.Y);hi=math.max(hi,v.Y) end
  local count=math.floor(bounded(chart.Options.Bins,10,2,32));local span=hi-lo;if span<=0 then span=1 end
  local step=span/count;local result={Name=s.Name,Color=s.Color,Data={},Visible=true}
  for i=1,count do local a=lo+(i-1)*step;result.Data[i]={X=i,Y=0,Label=fmt(a).." – "..fmt(a+step)} end
  for _,v in ipairs(s.Data) do local i=math.clamp(math.floor((v.Y-lo)/step)+1,1,count);result.Data[i].Y=result.Data[i].Y+1 end
  return {result}
 end
 function Chart:Refresh()
  if self.destroyed or not self.Frame.Parent or self.rendering then return false end
  self.rendering=true;self.Hits={};self.Radial=nil
  local w,h=self.Frame.AbsoluteSize.X,self.Frame.AbsoluteSize.Y
  if w<=1 or h<=1 then self.rendering=false;return false end
  local kind=self.Type;local series={}
  for _,s in ipairs(self.Series) do if s.Visible then table.insert(series,s) end end
  if kind=="Histogram" then series=histogramSeries(self,series) end
  local lo,hi,xlo,xhi,count=bounds(self,series,kind);if kind=="Histogram" then lo=0;hi=math.max(1,hi) end
  -- Bound native primitives while keeping full source data and global ranges.
  -- Downsample each series on a uniform index grid; equal-length series remain aligned.
  local budget=kind=="Area" and 300 or kind=="Step" and 500 or kind=="Line" and 800 or 1200
  local per=math.max(2,math.floor(budget/math.max(1,#series)))
  if not self.Renderer and not (self.ui.chartTypes and self.ui.chartTypes[kind]) and count>per and kind~="Pie" and kind~="Donut" and kind~="Gauge" then
   local sampled={};local longest=0
   for _,s in ipairs(series) do
    local t=copyDict(s);t.Data={};local n=#s.Data
    if n<=per then t.Data=s.Data else
     for i=1,per do t.Data[i]=s.Data[1+math.floor((i-1)*(n-1)/(per-1))] end
    end
    longest=math.max(longest,#t.Data);table.insert(sampled,t)
   end
   series=sampled;count=longest
  end
  self.Bounds={Min=lo,Max=hi,XMin=xlo,XMax=xhi,Count=count}
  local radial=kind=="Pie" or kind=="Donut" or kind=="Radar" or kind=="Gauge" or kind=="Heatmap"
  local appearance=self.ui.appearance or {}
  local safe=math.max(5,uxInset(appearance.controlRadius or 0,appearance.borderWidth or 1))
  safe=math.min(safe,math.max(1,math.floor(math.min(w,h)/6)))
  local left=radial and safe or math.min(kind=="HorizontalBar" and 75 or 42,math.floor(w*.28))
  local showLegend=self.Options.Legend~=false and h>=90 and w>=100
  local top=math.min(showLegend and math.max(34,safe+26) or safe+16,math.floor(h*.42))
  local bottom=math.max(top+1,h-(radial and safe or math.max(safe,math.min(21,math.floor(h*.18)))))
  local right=math.max(left+1,w-math.max(9,safe))
  self.Readout.Position=offset(safe,showLegend and safe+13 or safe);self.Readout.Size=size(-2*safe,14)
  local p={Left=left,Top=top,Right=right,Bottom=bottom,Width=math.max(1,right-left),Height=math.max(1,bottom-top)}
  local ctx={Chart=self,Draw=self.Draw,Series=series,Options=self.Options,Plot=p,Width=w,Height=h,Min=lo,Max=hi,XMin=xlo,XMax=xhi,Count=count}
  function ctx:X(x) return p.Left+math.clamp((x-xlo)/(xhi-xlo),0,1)*p.Width end
  function ctx:Y(y) return p.Bottom-math.clamp((y-lo)/(hi-lo),0,1)*p.Height end
  function ctx:AddHit(x,y,ww,hh,data) if #self.Chart.Hits<2048 then table.insert(self.Chart.Hits,{X=x,Y=y,W=ww,H=hh,Data=data}) end end
  local function render()
   self.Draw:Begin()
   if self.Renderer then self.Renderer(ctx)
   elseif self.ui.chartTypes and self.ui.chartTypes[kind] then self.ui.chartTypes[kind](ctx)
   elseif #series==0 or count==0 then label(ctx,p.Left,p.Top+6,p.Width,"No data","muted",Enum.TextXAlignment.Center)
   elseif kind=="Line" or kind=="Area" or kind=="Step" or kind=="Scatter" then continuous(ctx,kind)
   elseif kind=="Bar" or kind=="StackedBar" or kind=="HorizontalBar" then bars(ctx,kind)
   elseif kind=="Histogram" then histogram(ctx)
   elseif kind=="Candlestick" then candlestick(ctx)
   elseif kind=="Pie" or kind=="Donut" then rasterPie(ctx,kind=="Donut")
   elseif kind=="Radar" then radar(ctx)
   elseif kind=="Heatmap" then heatmap(ctx)
   elseif kind=="Gauge" then gauge(ctx) end
   self.Radial=ctx.Radial
   -- Compact, bounded legend. Detailed name/value readout comes from hover or selection.
   if showLegend then
    local legend=series
    if ctx.Radial then
     legend={};for _,part in ipairs(ctx.Radial.Entries) do table.insert(legend,{Name=part.Point.Label,Color=part.Color}) end
    end
    local available=math.max(1,math.floor((w-2*safe)/90));local countLegend=math.min(#legend,available)
    for i=1,countLegend do local x=safe+(i-1)*(w-2*safe)/countLegend;self.Draw:RectFilled(x,safe+3,7,7,{Color=legend[i].Color});label(ctx,x+11,safe-1,(w-2*safe)/countLegend-14,legend[i].Name) end
   end
   self.Draw:End()
  end
  local ok,err=pcall(render)
  if not ok then self.Draw:Clear();self.Hits={};self.Radial=nil;self.Readout.Text="Chart render error";warn("[NExisUI chart] "..tostring(err)) else self.Readout.Text="" end
  self.rendering=false;return ok,err
 end
 function Chart:GetBounds() return copyDict(self.Bounds) end
 function Chart:GetSeries() return cloneSeries(self.Series) end
 function Chart:SetSeries(series)
  if self.destroyed or type(series)~="table" then return false end
  self.Series=seriesData(series,self.Capacity);self:Refresh();return self
 end
 function Chart:SetData(data) return self:SetSeries({{Name=self.Options.Name or "Values",Color=self.Options.Color or "accent",Data=data}}) end
 function Chart:SetType(kind)
  local name=resolveType(self.ui,kind);if not name then return false,"Unknown chart type" end
  self.Type=name;self.Renderer=nil;self:Refresh();return self
 end
 function Chart:SetRenderer(renderer)
  if renderer~=nil and type(renderer)~="function" then return false end
  self.Renderer=renderer;self:Refresh();return self
 end
 function Chart:SetOptions(values)
  if type(values)~="table" then return false end;for k,v in pairs(values) do self.Options[k]=v end
  if values.Type then local kind=resolveType(self.ui,values.Type);if kind then self.Type=kind end end
  self:Refresh();return self
 end
 function Chart:SetSeriesVisible(index,visible)
  local s=self.Series[index];if not s then return false end;s.Visible=visible~=false;self:Refresh();return true
 end
 function Chart:Push(value,seriesIndex)
  if self.destroyed then return self end
  local index=math.floor(bounded(seriesIndex,1,1,8))
  while #self.Series<index do local i=#self.Series+1;self.Series[i]={Name="Series "..i,Color=COLORS[i],Visible=true,Data={}} end
  local s=self.Series[index];local last=s.Data[#s.Data];local p=normalized({value},1)[1]
  if p then
   if type(value)=="number" or (type(value)=="table" and value.X==nil and value.x==nil and not (type(value[1])=="number" and value[2]~=nil)) then
    p.X=last and last.X+1 or 1
    if type(value)=="number" or (value.Label==nil and value.label==nil and type(value[1])~="string") then p.Label=tostring(p.X) end
   end
   table.insert(s.Data,p);if #s.Data>self.Capacity then table.remove(s.Data,1) end;self:Refresh()
  end
  return self
 end
 function Chart:Clear() for _,s in ipairs(self.Series) do table.clear(s.Data) end;self:Refresh();return self end
 function Chart:HitTest(x,y)
  if self.Radial then
   local a=self.Radial;local dx,dy=x-a.X,y-a.Y;local d=math.sqrt(dx*dx+dy*dy)
   if d>=a.Inner and d<=a.R then
    local angle=((math.atan2 or math.atan)(dy,dx)/(2*math.pi)+.25)%1
    for _,e in ipairs(a.Entries) do if angle<=e.Stop then return {Series=a.Series.Name,Point=copyDict(e.Point),Index=e.Index,Value=e.Point.Y,Label=e.Point.Label} end end
   end
  end
  local best,dist
  for _,r in ipairs(self.Hits) do
   if x>=r.X and y>=r.Y and x<=r.X+r.W and y<=r.Y+r.H then
    local d=(x-r.X-r.W/2)^2+(y-r.Y-r.H/2)^2
    if not dist or d<dist then best,dist=r.Data,d end
   end
  end
  return best
 end
 function Chart:Destroy()
  if self.destroyed then return end;self.destroyed=true
  if self.Draw and not self.Draw.destroyed then self.Draw:Destroy() end
  if self.Row and self.Row.Parent then discard(self.ui,self.Row)
  elseif self.Frame and self.Frame.Parent then discard(self.ui,self.Frame) end
 end
 local function createChart(ui,parent,options,row)
  assert(not ui.unloaded and parent and parent:IsA("GuiObject") and (parent==ui.root or parent:IsDescendantOf(ui.root)),"Invalid chart parent")
  options=copyDict(options)
  local frame=ui:_frame(parent,{Name="NExisUIChart",Position=options.Position or offset(0,0),Size=options.Size or UDim2.fromScale(1,1),Active=true,ClipsDescendants=true},"field");ui:_stroke(frame)
  local chart=setmetatable({ui=ui,Row=row,Frame=frame,Options=options,Capacity=math.floor(bounded(options.Capacity,96,2,200)),Type=resolveType(ui,options.Type or options.type) or "Line",Series={},Hits={},Bounds={}},Chart)
  chart.Draw=ui:CreateDrawList(frame,{Limit=2048,Clip=true,ZIndex=4})
  chart.Readout=ui:_text(frame,"",{Position=UDim2.new(0,5,0,15),Size=size(-10,16),TextSize=11,ZIndex=6},"text")
  frame.Destroying:Connect(function() chart.destroyed=true end)
  frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() chart:Refresh() end)
  local function selectAt(x,y,commit)
   local at=Vector2.new(x,y)-frame.AbsolutePosition;local value=chart:HitTest(at.X,at.Y)
   chart.Readout.Text=value and (tostring(value.Label or "").."  |  "..tostring(value.Series or "")..": "..fmt(finite(value.Value,0))) or ""
   if commit and value then call(options.OnSelect,value,chart) end
  end
  if frame.MouseMoved then frame.MouseMoved:Connect(function(x,y) selectAt(x,y,false) end) end
  frame.MouseLeave:Connect(function() chart.Readout.Text="" end)
  frame.InputBegan:Connect(function(input) if starts(input) then local at=pointer(input);selectAt(at.X,at.Y,true) end end)
  if options.ContextMenu then ui:BindContextMenu(frame,function(ctx)
   local at=(ctx.Position or frame.AbsolutePosition)-frame.AbsolutePosition
   local point=chart:HitTest(at.X,at.Y);ctx.Data=point
   if type(options.ContextMenu)=="function" then return options.ContextMenu(point,chart,ctx) end;return options.ContextMenu
  end) end
  if options.Renderer then chart.Renderer=options.Renderer end
  if options.Series then chart:SetSeries(options.Series) else chart:SetData(options.Data or {}) end
  return chart
 end
 function NExisUI:CreateChart(parent,options) return createChart(self,parent,options) end
 function Panel:Chart(title,options)
  options=copyDict(options)
  if title and title~="" then self:Label(title) end
  local row=self:_row(math.floor(bounded(options.Height or options.height,180,60,1200)))
  return createChart(self.ui,row,options,row)
 end
 function NExisUI.ComponentContext:Chart(options,parent)
  parent=parent or self.root
  assert(parent==self.root or parent:IsDescendantOf(self.root),"Chart parent outside component")
  local chart=self.ui:CreateChart(parent,options);self:OnCleanup(function() chart:Destroy() end);return chart
 end
 -- Existing Graph is kept as a lightweight history widget. A requested type opts in to the chart engine.
 local oldGraph=Panel.Graph
 function Panel:Graph(title,capacity,options)
  options=options or {}
  if options.Type or options.type or options.Renderer then
   local cfg=copyDict(options);cfg.Capacity=capacity or cfg.Capacity;return self:Chart(title,cfg)
  end
  return oldGraph(self,title,capacity,options)
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.VisualPriority=true;c.ChartEngine=true;c.CustomChartTypes=true;return c end
end

-- v3.9.0: local runtime tools and interruptible, frame-rate independent scrolling.
do
 NExisUI.VERSION="3.9.0"
 local function safe(fn)
  local ok,value=pcall(fn);if ok then return value end
 end
 local function service(name) return safe(function() return game:GetService(name) end) end
 local function num(fn) return finite(safe(fn),nil) end
 local function display(v) if v==nil or v=="" then return "Unavailable" end;return tostring(v) end
 local function metric(v,unit,precision)
  return v==nil and "Unavailable" or string.format("%."..(precision or 0).."f",v)..(unit or "")
 end
 local function shown(obj)
  local p=obj
  while p do
   if p:IsA("GuiObject") and p.Visible==false then return false end
   if p:IsA("ScreenGui") and p.Enabled==false then return false end
   p=p.Parent
  end
  return obj.Parent~=nil
 end
 -- v3.9.2: Roblox owns wheel/trackpad/touch/scrollbar input. Never rewind
 -- CanvasPosition from a change signal: Roblox's native wheel already animates it.
 local function same(a,b) return a and b and math.abs(a.X-b.X)<.01 and math.abs(a.Y-b.Y)<.01 end
 local function clampScroll(s,p)
  local viewport=s.AbsoluteWindowSize or s.AbsoluteSize
  local canvas=s.AbsoluteCanvasSize or Vector2.new(s.CanvasSize.X.Scale*viewport.X+s.CanvasSize.X.Offset,s.CanvasSize.Y.Scale*viewport.Y+s.CanvasSize.Y.Offset)
  local x=math.max(0,canvas.X-viewport.X);local y=math.max(0,canvas.Y-viewport.Y)
  if s.ScrollingDirection==Enum.ScrollingDirection.Y then x=0
  elseif s.ScrollingDirection==Enum.ScrollingDirection.X then y=0 end
  return Vector2.new(math.clamp(p.X,0,x),math.clamp(p.Y,0,y))
 end
 local function scrollOpts(ui)
  if not ui.smoothScrollOptions then ui.smoothScrollOptions={Enabled=true,Response=24,WheelMode="Native"} end
  return ui.smoothScrollOptions
 end
 local function stopClock(ui)
  if ui.smoothScrollClock then ui.smoothScrollClock:Disconnect();ui.smoothScrollClock=nil end
 end
 local function stopScroll(ui,s)
  if ui.smoothScrollActive then ui.smoothScrollActive[s]=nil end
  if not next(ui.smoothScrollActive or {}) then stopClock(ui) end
 end
 local function cancelAll(ui)
  if ui.smoothScrollActive then table.clear(ui.smoothScrollActive) end
  stopClock(ui)
 end
 local function writeScroll(s,state,value)
  if not same(s.CanvasPosition,value) then s.CanvasPosition=value end
  state.rendered=s.CanvasPosition
 end
 function NExisUI:_stepSmoothScroll(dt)
  local active=self.smoothScrollActive
  if not active then return end
  local delta=math.max(0,finite(dt,0))
  for s,state in pairs(active) do
   -- An external assignment/native scroll wins immediately. Never fight it.
   if not s.Parent or not shown(s) or s.ScrollingEnabled==false or not scrollOpts(self).Enabled
    or not same(s.CanvasPosition,state.rendered) then
    active[s]=nil
   else
    state.elapsed=state.elapsed+delta
    local t=math.clamp(state.elapsed/state.duration,0,1)
    local k=1-(1-t)^3
    local goal=clampScroll(s,state.target)
    local from=state.origin
    local value=clampScroll(s,Vector2.new(from.X+(goal.X-from.X)*k,from.Y+(goal.Y-from.Y)*k))
    if t>=1 or (goal-value).Magnitude<=.5 then
     writeScroll(s,state,goal);active[s]=nil
    else writeScroll(s,state,value) end
   end
  end
  if not next(active) then stopClock(self) end
 end
 local function wake(ui)
  if not ui.smoothScrollClock and not ui.unloaded then
   ui.smoothScrollClock=RunService.RenderStepped:Connect(function(dt) ui:_stepSmoothScroll(dt) end)
  end
 end
 function NExisUI:GetSmoothScrollOptions() return copyDict(scrollOpts(self)) end
 function NExisUI:SetSmoothScrollOptions(patch)
  patch=patch or {};local cfg=scrollOpts(self)
  if patch.Enabled~=nil then cfg.Enabled=patch.Enabled==true end
  cfg.Response=bounded(patch.Response,cfg.Response,3,40)
  -- WheelWindow is a deprecated no-op. Native wheel ownership is intentional.
  if not cfg.Enabled then
   for s,state in pairs(self.smoothScrollActive or {}) do
    if s.Parent and same(s.CanvasPosition,state.rendered) then writeScroll(s,state,clampScroll(s,state.target)) end
   end
   cancelAll(self)
  end
  return self:GetSmoothScrollOptions()
 end
 function NExisUI:SetSmoothScroll(enabled) return self:SetSmoothScrollOptions({Enabled=enabled}) end
 function NExisUI:ScrollTo(scroll,position,animate)
  if self.unloaded or not self.smoothScrolls or not self.smoothScrolls[scroll] or not scroll.Parent or not scroll:IsDescendantOf(self.root)
   or typeof(position)~="Vector2" or not finite(position.X,nil) or not finite(position.Y,nil) then return false end
  local cfg=scrollOpts(self);local target=clampScroll(scroll,position)
  -- Explicit programmatic requests may cancel existing inertia just once.
  pcall(function() scroll:ResetScrollVelocity() end)
  local current=scroll.CanvasPosition
  local state={origin=current,rendered=current,target=target,elapsed=0,duration=math.clamp(3/cfg.Response,.075,.35)}
  if animate~=false and cfg.Enabled and shown(scroll) and scroll.ScrollingEnabled~=false and not same(current,target) then
   self.smoothScrollActive[scroll]=state;wake(self)
  else
   stopScroll(self,scroll);writeScroll(scroll,state,target)
  end
  return true
 end
 function NExisUI:ScrollBy(scroll,delta,animate)
  if not scroll or typeof(delta)~="Vector2" or not self.smoothScrolls or not self.smoothScrolls[scroll] then return false end
  local active=self.smoothScrollActive and self.smoothScrollActive[scroll]
  -- Repeated relative requests accumulate against the pending goal.
  local base=active and same(scroll.CanvasPosition,active.rendered) and active.target or scroll.CanvasPosition
  return self:ScrollTo(scroll,base+delta,animate)
 end
 function NExisUI:CancelSmoothScroll(scroll)
  if scroll then stopScroll(self,scroll) else cancelAll(self) end
 end
 function NExisUI:_registerSmoothScroll(scroll)
  if not self.smoothScrolls then
   self.smoothScrolls={};self.smoothScrollActive={}
   -- Manual interaction always takes priority. Input events only cancel an
   -- explicit animation; they never write CanvasPosition or sink wheel input.
   self:_connect(UIS.InputChanged,function(input)
    if input.UserInputType==Enum.UserInputType.MouseWheel then cancelAll(self) end
   end)
   self:_connect(UIS.InputBegan,function(input)
    if starts(input) or input.UserInputType==Enum.UserInputType.Gamepad1 then cancelAll(self) end
   end)
  end
  if self.smoothScrolls[scroll] then return scroll end
  self.smoothScrolls[scroll]=true
  scroll.InputBegan:Connect(function(input) if starts(input) then stopScroll(self,scroll) end end)
  scroll.Destroying:Connect(function()
   if self.smoothScrolls then self.smoothScrolls[scroll]=nil end
   stopScroll(self,scroll)
  end)
  return scroll
 end
 local oldScroll=NExisUI._scroll
 function NExisUI:_scroll(parent,props) return self:_registerSmoothScroll(oldScroll(self,parent,props)) end
 function NExisUI:EnableSmoothScrollFor(scroll)
  if not scroll or not scroll:IsA("ScrollingFrame") or not scroll:IsDescendantOf(self.root) then return false end
  self:_registerSmoothScroll(scroll);return true
 end
 local oldNew=NExisUI.new
 function NExisUI.new(opts)
  local ui=oldNew(opts);opts=opts or {}
  if opts.smoothScroll==false then ui:SetSmoothScroll(false)
  elseif type(opts.smoothScroll)=="table" then ui:SetSmoothScrollOptions(opts.smoothScroll) end
  return ui
 end
 local oldCleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  cancelAll(self)
  if self.smoothScrolls then table.clear(self.smoothScrolls) end
  return oldCleanup(self)
 end

 -- Public Roblox player information. Thumbnails use the Roblox content URI, with no third-party requests.
 local function playerRecord(p)
  return {Id=p.UserId,Username=p.Name,DisplayName=p.DisplayName or p.Name,Age=num(function() return p.AccountAge end),
   Verified=safe(function() return p.HasVerifiedBadge end),Membership=safe(function() return p.MembershipType.Name end),
   OnlineHere=true}
 end
 local function avatar(id)
  return "rbxthumb://type=AvatarHeadShot&id="..tostring(id).."&w=150&h=150"
 end
 local function roster()
  local out={}
  for _,p in ipairs(safe(function() return Players:GetPlayers() end) or {}) do
   if type(p.UserId)=="number" then table.insert(out,playerRecord(p)) end
  end
  table.sort(out,function(a,b) return string.lower(a.Username)<string.lower(b.Username) end)
  return out
 end
 local function playerRows(panel,records,options)
  options=options or {};local ui=panel.ui
  return panel:VirtualList(records,{height=options.Height or 210,rowHeight=52,format=function() return "" end,
   onSelect=options.OnSelect,ContextMenu=options.ContextMenu,render=function(entry,r)
    if not entry.avatar then
     local b=entry.button
     entry.avatar=make("ImageLabel",{BackgroundTransparency=1,Position=offset(5,5),Size=offset(40,40)},b)
     entry.name=ui:_text(b,"",{Position=offset(52,4),Size=size(-59,23),Font=Enum.Font.BuilderSansMedium})
     entry.username=ui:_text(b,"",{Position=offset(52,26),Size=size(-59,18),TextSize=12},"muted")
    end
    local width=math.max(0,entry.button.Parent.AbsoluteSize.X*entry.button.Size.X.Scale+entry.button.Size.X.Offset)
    local picture=math.min(40,math.floor(width*.35),math.max(0,width-5))
    entry.avatar.Position=offset(math.min(5,width),math.floor((50-picture)/2));entry.avatar.Size=offset(picture,picture)
    local left=math.min(width,picture+12);local textWidth=math.max(0,width-left-5)
    entry.name.Position=offset(left,4);entry.name.Size=offset(textWidth,23)
    entry.username.Position=offset(left,26);entry.username.Size=offset(textWidth,18)
    entry.avatar.Image=avatar(r.Id);entry.name.Text=display(r.DisplayName);entry.username.Text="@"..display(r.Username)
   end})
 end
 function Panel:PlayerList(options)
  options=options or {};local ui=self.ui
  local filter="";local view;local last
  local function refresh(force)
   if not view or not view.Row.Parent or ui.unloaded then return end
   local filtered,keys={},{}
   for _,r in ipairs(roster()) do
    if filter=="" or string.find(string.lower(r.Username),filter,1,true) or string.find(string.lower(r.DisplayName),filter,1,true) or string.find(tostring(r.Id),filter,1,true) then
     filtered[#filtered+1]=r;keys[#keys+1]=tostring(r.Id)..":"..r.Username..":"..r.DisplayName
    end
   end
   local signature=table.concat(keys,"|")
   if force or last~=signature then last=signature;view:SetItems(filtered,not force) end
  end
  if options.Search then self:SearchBox("Search players…",function(q) filter=string.lower(tostring(q or ""));refresh(true) end) end
  view=playerRows(self,roster(),{Height=options.Height,OnSelect=options.OnSelect or function(r) ui:OpenPlayerBrowser({UserId=r.Id}) end,ContextMenu=options.ContextMenu})
  function view:SetFilter(q) filter=string.lower(tostring(q or ""));refresh(true);return self end
  refresh(true)
  local links={}
  if Players.PlayerAdded then links[#links+1]=Players.PlayerAdded:Connect(function() task.defer(refresh) end) end
  if Players.PlayerRemoving then links[#links+1]=Players.PlayerRemoving:Connect(function() task.defer(refresh) end) end
  -- A periodic refresh also handles display-name changes and delayed removal signals.
  ui:ScheduleUpdate(2,function() refresh(false) end,{Owner=view.Row})
  view.Row.Destroying:Connect(function() for _,c in ipairs(links) do c:Disconnect() end end)
  return view
 end
 function Panel:Game(options)
  options=options or {};local id=finite(game.PlaceId,0);local universe=finite(game.GameId,0)
  local card=self:IdentityCard(options.title or "Loading place…","Place "..id,universe>0 and ("rbxthumb://type=GameIcon&id="..universe.."&w=150&h=150") or nil)
  if not options.title then task.spawn(function()
   local market=service("MarketplaceService")
   local info=market and safe(function() return market:GetProductInfoAsync(id,Enum.InfoType.Asset) end)
   if not info and market then info=safe(function() return market:GetProductInfo(id,Enum.InfoType.Asset) end) end
   if card.frame.Parent and not self.ui.unloaded then
    card.title.Text=type(info)=="table" and type(info.Name)=="string" and info.Name~="" and info.Name or "Place name unavailable"
    card.subtitle.Text="Place "..id
   end
  end) end
  return self
 end
 local function openTool(owner,key,title,dimensions,builder)
  if owner.unloaded then return nil end
  owner.runtimeTools=owner.runtimeTools or {}
  local existing=owner.runtimeTools[key]
  if existing and not existing.unloaded then existing:SetVisible(true);if existing.manager then existing.manager:Focus(existing) end;return existing end
  local opts={title=title,size=dimensions,intro=false,theme=owner.theme,smoothScroll=owner:GetSmoothScrollOptions(),parent=owner.gui.Parent}
  local win
  if owner.manager then
   local id="nexis_"..key
   local serial=1
   while owner.manager:GetWindow(id) do serial=serial+1;id="nexis_"..key.."_"..serial end
   if #owner.manager.order>=16 then owner:Notify("Window limit reached");return nil end
   win=owner.manager:CreateWindow(id,opts)
  else opts.name="NExisUI_"..key.."_"..tostring(owner.gui.Name);opts.parent=owner.gui.Parent;win=NExisUI.new(opts) end
  owner.runtimeTools[key]=win
  local ok,err=pcall(builder,win)
  if not ok then win:Unload();owner.runtimeTools[key]=nil;owner:Notify("Unable to open "..title);warn("[NExisUI] "..tostring(err));return nil end
  win:OnUnload(function() if owner.runtimeTools[key]==win then owner.runtimeTools[key]=nil end end)
  if not owner.runtimeToolCleanup then
   owner.runtimeToolCleanup=true;owner:OnUnload(function()
    local copy=copyDict(owner.runtimeTools);for _,child in pairs(copy) do if not child.unloaded then child:Unload() end end
   end)
  end
  return win
 end
 function NExisUI:OpenPlayerBrowser(options)
  options=options or {}
  local win=openTool(self,"players","Player profiles",Vector2.new(790,560),function(w)
   local people=w:Dock("Players in server",{side="left",id="runtime_players",icon="users"})
   local detail=w:Dock("Profile",{side="center",id="runtime_profile",icon="user"})
   local friends=w:Dock("Friends",{side="right",id="runtime_friends",icon="users"})
   local selected,epoch,busy=nil,0,false
   local lastRequest=-math.huge
   local cache={}
   local idCard=detail:IdentityCard("Select a player","",nil)
   local fields={}
   for _,name in ipairs({"User ID","Account age","Membership","Verified badge","In this server","Friends"}) do
    fields[name]=detail:Stat(name,function()
     if not selected then return "—" end
     if name=="User ID" then return display(selected.Id)
     elseif name=="Account age" then return selected.Age and (selected.Age.." days") or "Unavailable"
     elseif name=="Membership" then return display(selected.Membership)
     elseif name=="Verified badge" then return selected.Verified==nil and "Unavailable" or (selected.Verified and "Yes" or "No")
     elseif name=="In this server" then for _,r in ipairs(roster()) do if r.Id==selected.Id then return "Yes" end end;return "No"
     else local c=cache[selected.Id];return c and ((c.complete and "" or "≥ ")..#c.items) or "Not loaded" end
    end)
   end
   local status=friends:Label("Select a player to inspect public friends.")
   local friendList
   local function select(r)
    epoch=epoch+1;selected=r
    idCard.title.Text=display(r.DisplayName);idCard.subtitle.Text="@"..display(r.Username);idCard.image.Image=avatar(r.Id)
    for _,child in ipairs(idCard.image.Parent:GetChildren()) do if child:IsA("TextLabel") then child.Visible=false end end
    local c=cache[r.Id]
    if friendList then friendList:SetItems(c and c.items or {}) end
    status.Text=c and (c.complete and (#c.items.." friends") or ("Loaded "..#c.items.." friends (partial)")) or "Load public friends to view the list."
   end
   local function loadFriends()
    if not selected or w.unloaded then return end
    if busy then status.Text="A request is already running. Try again shortly.";return end
    if os.clock()-lastRequest<1 then status.Text="Please wait before refreshing.";return end
    lastRequest=os.clock()
    local id=selected.Id;local token=epoch;busy=true;status.Text="Loading friends…"
    task.spawn(function()
     local items,seen={},{};local complete=false;local truncated=false
     local pages=safe(function() return Players:GetFriendsAsync(id) end)
     if pages then
      for _=1,10 do
       if w.unloaded or token~=epoch then busy=false;return end
       local page=safe(function() return pages:GetCurrentPage() end)
       if type(page)~="table" then break end
       for _,r in ipairs(page) do
        if type(r.Id)=="number" and not seen[r.Id] then
         if #items<500 then seen[r.Id]=true;items[#items+1]={Id=r.Id,Username=r.Username or tostring(r.Id),DisplayName=r.DisplayName or r.Username or tostring(r.Id)} else truncated=true end
        end
       end
       if pages.IsFinished then complete=true;break end
       if #items>=500 then break end
       local ok=pcall(function() pages:AdvanceToNextPageAsync() end);if not ok then break end
      end
     end
     busy=false
     if w.unloaded or token~=epoch or not status.Parent then return end
     if not pages or (#items==0 and not complete) then status.Text="Friends unavailable. Try again later.";return end
     if truncated then complete=false end
     if not cache[id] then local count=0;for _ in pairs(cache) do count=count+1 end;if count>=20 then cache={} end end
     table.sort(items,function(a,b) return string.lower(a.Username)<string.lower(b.Username) end)
     cache[id]={items=items,complete=complete};friendList:SetItems(items)
     status.Text=complete and (#items.." friends") or ("Loaded "..#items.." friends (partial)")
    end)
   end
   friends:Button("Load / refresh friends",loadFriends,"primary")
   friendList=playerRows(friends,{}, {Height=285,OnSelect=function(r)
    for _,p in ipairs(roster()) do if p.Id==r.Id then select(p);return end end
    select(r)
   end})
   people:Stat("Players",function() return #roster() end)
   w.RuntimePlayerList=people:PlayerList({Height=315,Search=true,OnSelect=select})
   w.SelectPlayerProfile=function(_,id)
    for _,r in ipairs(roster()) do if r.Id==id then select(r);return true end end;return false
   end
   w.LoadProfileFriends=loadFriends
   w.GetSelectedProfile=function() return selected and copyDict(selected) end
   w.GetProfileFriends=function() local c=selected and cache[selected.Id];return c and c.items or {},c and c.complete or false end
   local records=roster();if records[1] then select(records[1]) end
  end)
  if win and options.UserId then win:SelectPlayerProfile(options.UserId) end
  return win
 end

 -- Diagnostics: only official client-visible properties, never a remote IP lookup.
 local statsService
 function NExisUI:CollectClientMetrics()
  statsService=statsService or service("Stats")
  local s=statsService;local p=Players.LocalPlayer
  local function prop(name) return s and num(function() return s[name] end) end
  local function milliseconds(name) local v=prop(name);return v and v*1000 or nil end
  local mem=s and num(function() return s:GetTotalMemoryUsageMb() end)
  local fps=finite(self.fps,nil);if fps and fps<=0 then fps=nil end
  local ping=p and num(function() return p:GetNetworkPing()*1000 end)
  local enginePing=s and num(function() return s.Network.ServerStatsItem["Data Ping"]:GetValue() end)
  local camera=workspace.CurrentCamera
  local viewport=camera and safe(function() return camera.ViewportSize end)
  return {FPS=fps,FrameMs=fps and 1000/fps or nil,PingMs=ping,EnginePingMs=enginePing,MemoryMb=mem,
   CPUFrameMs=milliseconds("RenderCPUFrameTime"),
   GPUFrameMs=milliseconds("RenderGPUFrameTime"),
   HeartbeatMs=milliseconds("HeartbeatTime"),
   PhysicsStepMs=milliseconds("PhysicsStepTime"),
   EngineFrameMs=milliseconds("FrameTime"),Contacts=prop("ContactsCount"),SceneDrawcalls=prop("SceneDrawcallCount"),SceneTriangles=prop("SceneTriangleCount"),ShadowDrawcalls=prop("ShadowsDrawcallCount"),ShadowTriangles=prop("ShadowsTriangleCount"),UIDrawcalls=prop("UI2DDrawcallCount"),UITriangles=prop("UI2DTriangleCount"),UI3DDrawcalls=prop("UI3DDrawcallCount"),UI3DTriangles=prop("UI3DTriangleCount"),ReceiveKbps=prop("DataReceiveKbps"),SendKbps=prop("DataSendKbps"),PhysicsReceiveKbps=prop("PhysicsReceiveKbps"),PhysicsSendKbps=prop("PhysicsSendKbps"),
   Instances=prop("InstanceCount"),Primitives=prop("PrimitivesCount"),MovingPrimitives=prop("MovingPrimitivesCount"),
   Viewport=viewport and (math.floor(viewport.X).." × "..math.floor(viewport.Y)) or nil,
   Input=safe(function() return UIS:GetLastInputType().Name end),Touch=safe(function() return UIS.TouchEnabled end),Keyboard=safe(function() return UIS.KeyboardEnabled end),Gamepad=safe(function() return UIS.GamepadEnabled end),Studio=safe(function() return RunService:IsStudio() end),PlaceId=game.PlaceId,UniverseId=game.GameId,JobId=game.JobId,Players=#roster()}
 end
 function NExisUI:OpenPerformanceWindow()
  return openTool(self,"performance","Client performance",Vector2.new(880,620),function(w)
   local overview=w:Dock("Live metrics",{side="left",id="runtime_metrics",icon="activity"})
   local charts=w:Dock("History",{side="center",id="runtime_charts",icon="chart-line"})
   local system=w:Dock("Client / server",{side="right",id="runtime_system",icon="monitor"})
   local snapshot=w:CollectClientMetrics();local start=os.clock()
   local defs={{"FPS","FPS"," fps",0},{"Frame interval","FrameMs"," ms",2},{"Engine frame","EngineFrameMs"," ms",2},{"Network RTT","PingMs"," ms",1},{"Engine data ping","EnginePingMs"," ms",1},{"Client memory","MemoryMb"," MB",1},
    {"Render CPU","CPUFrameMs"," ms",2},{"Render GPU","GPUFrameMs"," ms",2},{"Heartbeat","HeartbeatMs"," ms",2},{"Physics step","PhysicsStepMs"," ms",2},{"Receive","ReceiveKbps"," KB/s",1},{"Send","SendKbps"," KB/s",1},
    {"Physics receive","PhysicsReceiveKbps"," KB/s",1},{"Physics send","PhysicsSendKbps"," KB/s",1},{"Instances","Instances","",0},{"Primitives","Primitives","",0},{"Moving primitives","MovingPrimitives","",0}}
   for _,d in ipairs(defs) do overview:Stat(d[1],function() return metric(snapshot[d[2]],d[3],d[4]) end) end
   local graphs={}
   for _,d in ipairs({{"FPS","FPS","Line"},{"Network round-trip (ms)","PingMs","Area"},{"Client memory (MB)","MemoryMb","Line"},{"Download (KB/s)","ReceiveKbps","Area"},{"Upload (KB/s)","SendKbps","Line"},{"CPU frame (ms)","CPUFrameMs","Line"},{"GPU frame (ms)","GPUFrameMs","Line"}}) do
    local c=charts:Chart(d[1],{Type=d[3],Height=115,Capacity=60,Data={}})
    graphs[#graphs+1]={chart=c,key=d[2]}
   end
   for _,d in ipairs({{"Place ID","PlaceId"},{"Universe ID","UniverseId"},{"Server session","JobId"},{"Players","Players"},{"Viewport","Viewport"},{"Input","Input"},{"Touch","Touch"},{"Keyboard","Keyboard"},{"Gamepad","Gamepad"},{"Studio","Studio"}}) do system:Stat(d[1],function() return display(snapshot[d[2]]) end) end
   system:Stat("Monitor uptime",function() return metric(os.clock()-start," s") end)
   system:Label("Server IP / country, GPU model, physical RAM and disk capacity are unavailable to standard LocalScripts.")
   system:Label("RTT is network round-trip, not input latency. Memory describes the client, not physical RAM.")
   local renderTab=w:Tab("Rendering")
   local rendering=renderTab:Dock("Renderer counters",{side="center",id="runtime_render"})
   for _,d in ipairs({{"Scene draw calls","SceneDrawcalls"},{"Scene triangles","SceneTriangles"},{"Shadow draw calls","ShadowDrawcalls"},{"Shadow triangles","ShadowTriangles"},{"2D UI draw calls","UIDrawcalls"},{"2D UI triangles","UITriangles"},{"3D UI draw calls","UI3DDrawcalls"},{"3D UI triangles","UI3DTriangles"},{"Physics contacts","Contacts"}}) do
    rendering:Stat(d[1],function() return metric(snapshot[d[2]],"",0) end)
   end
   rendering:Label("Counters depend on platform and Roblox API access.")
   local memTab=w:Tab("Memory")
   local memory=memTab:Dock("Memory by engine tag",{side="center",id="runtime_memtags"})
   local tagValues={};local tags=safe(function() return Enum.DeveloperMemoryTag:GetEnumItems() end) or {}
   for _,tag in ipairs(tags) do memory:Stat(tag.Name,function() return metric(tagValues[tag.Name]," MB",1) end) end
   if #tags==0 then memory:Label("Memory breakdown unavailable.") end
   local function sample()
    snapshot=w:CollectClientMetrics()
    for _,g in ipairs(graphs) do local v=snapshot[g.key];if finite(v,nil) then g.chart:Push(v) end end
    local s=statsService
    if s and w.current==memTab then for _,tag in ipairs(tags) do tagValues[tag.Name]=num(function() return s:GetMemoryUsageMbForTag(tag) end) end end
   end
   w:ScheduleUpdate(1,sample,{Owner=w.main})
   w.RuntimeCharts=graphs
  end)
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.SmoothScroll=true;c.PlayerBrowser=true;c.ClientPerformance=true;return c end
end

-- v3.9.1: compact handles are stored in the existing appearance schema.
NExisUI.VERSION="3.9.1"
do
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.CompactDockHandles=true;return c end
end

NExisUI.VERSION="3.9.3"
-- v3.9.4: safe layout containment and expanded visual audit.
do
 NExisUI.VERSION="3.9.4"
 local function fitRect(obj,w,h,force)
  if not obj or not obj.Parent or (obj.Visible==false and not force) then return end
  local p,z=obj.Position,obj.Size;local a=obj.AnchorPoint or Vector2.new(0,0)
  local ow=w*z.X.Scale+z.X.Offset;local oh=h*z.Y.Scale+z.Y.Offset
  local x=w*p.X.Scale+p.X.Offset-ow*a.X;local y=h*p.Y.Scale+p.Y.Offset-oh*a.Y
  local nw=math.clamp(ow,0,math.max(0,w));local nh=math.clamp(oh,0,math.max(0,h))
  local nx=math.clamp(x,0,math.max(0,w-nw));local ny=math.clamp(y,0,math.max(0,h-nh))
  if ow~=nw or oh~=nh then obj.Size=offset(nw,nh) end
  if nx~=x or ny~=y or ow~=nw or oh~=nh then obj.Position=offset(nx+nw*a.X,ny+nh*a.Y) end
 end
 local chrome=NExisUI._applyChrome
 function NExisUI:_applyChrome(...)
  local result=chrome(self,...)
  if self.unloaded or not self.main or not self.pinnedList then return result end
  local w,h=self.main.AbsoluteSize.X,self.main.AbsoluteSize.Y
  if w<=1 or h<=1 then return result end
  local bar=self.titleBar.Parent
  for _,obj in ipairs({bar,self.status.Parent,self.tabList,self.pinnedList,self.workspace,self.navigationOverflow,self.pinnedOverflow}) do fitRect(obj,w,h) end
  local menu=self.globalMenuBar and self.globalMenuBar.Parent;fitRect(menu,w,h)
  local bw=math.max(0,w*bar.Size.X.Scale+bar.Size.X.Offset)
  local bh=math.max(0,h*bar.Size.Y.Scale+bar.Size.Y.Offset)
  bar.ClipsDescendants=true
  -- Preserve close/minimize first; secondary actions disappear before title overlaps.
  local controls={{self.closeButton},{self.maximizeButton},{self.hideButton},{self.lockButton},{self.priorityButton}}
  local used=math.min(2,bw);local y=self.appearance.header=="Profile" and 20 or 4
  for _,item in ipairs(controls) do
   local b=item[1]
   local available=math.max(0,bw-used)
   local show=available>=24 and bh-y>=20
   if b then
    b.Visible=show;b.Selectable=show;b.ClipsDescendants=true
    if show then
     local width=math.min(32,available);used=used+width
     b.Position=UDim2.new(1,-used,0,y);b.Size=offset(width,math.min(30,bh-y));used=math.min(bw,used+2)
    end
   end
  end
  local titleWidth=math.max(0,bw-used)
  local titleX=self.titleBar.Position.X.Offset
  if titleX>0 and titleWidth<titleX+48 then
   if self.profileIcon then self.profileIcon.Visible=false end
   self.titleBar.Position=offset(0,self.titleBar.Position.Y.Offset);titleX=0
  end
  self.titleBar.Size=UDim2.new(1,-math.min(bw,used+titleX),0,math.min(self.appearance.header=="Profile" and 32 or 38,bh))
  self.titleBar.ClipsDescendants=true
  if self.profileSubtitle then self.profileSubtitle.Size=UDim2.new(1,-math.min(bw,used+titleX+10),0,18);self.profileSubtitle.Position=offset(math.min(bw,titleX+10),42);fitRect(self.profileSubtitle,bw,bh) end
  if self.status.Parent then self.status.Parent.ClipsDescendants=true end
  if self.toasts then self.toasts.ClipsDescendants=true end
  return result
 end
 local new=NExisUI.new
 function NExisUI.new(options)
  local ui=new(options)
  -- Detached docks remain root-level by design; the viewport boundary protects them.
  local function screenFit()
   if ui.unloaded then return end
   local v=ui.root.AbsoluteSize
   if ui.notifications then ui:_layoutNotifications() else
    ui.toasts.Size=offset(math.min(360,v.X*.85),math.min(420,math.max(0,v.Y-12)))
    ui.toasts.Position=UDim2.new(1,-math.min(12,v.X/4),1,-math.min(12,v.Y/4))
   end
   ui.restore.Size=offset(130,34);ui.restore.Position=UDim2.new(1,-12,0,12)
   fitRect(ui.toasts,v.X,v.Y);fitRect(ui.restore,v.X,v.Y,true)
  end
  ui:_connect(ui.root:GetPropertyChangedSignal("AbsoluteSize"),screenFit);screenFit()
  return ui
 end
 local audit=NExisUI.AuditVisuals
 function NExisUI:AuditVisuals(options)
  options=options or {};local report=audit(self,options)
  local limit=math.floor(bounded(options.MaxIssues,200,1,2000))
  local function issue(code,obj,message)
   report.Counts[code]=(report.Counts[code] or 0)+1
   if #report.Issues<limit then table.insert(report.Issues,{Code=code,Object=obj,Message=message}) end
  end
  local function containsRect(parent,obj)
   local p,q=parent.AbsolutePosition,parent.AbsoluteSize
   local a,b=obj.AbsolutePosition,obj.AbsoluteSize
   return a.X>=p.X-1 and a.Y>=p.Y-1 and a.X+b.X<=p.X+q.X+1 and a.Y+b.Y<=p.Y+q.Y+1
  end
  for _,obj in ipairs(self.root:GetDescendants()) do
   if obj:IsA("GuiObject") and obj.Visible~=false and obj.AbsoluteSize.X>0 and obj.AbsoluteSize.Y>0 then
    local visible=true;local cur=obj.Parent
    while cur and cur~=self.root do
     if cur:IsA("GuiObject") and cur.Visible==false then visible=false;break end
     if cur:IsA("ScrollingFrame") then visible=false;break end -- scroll content may intentionally leave the viewport
     cur=cur.Parent
    end
    if visible then
     if not containsRect(self.root,obj) then issue("ViewportOverflow",obj,"Visible geometry extends outside the root viewport") end
     local parent=obj.Parent
     local ancestor=parent and parent.Parent
     while ancestor and ancestor~=self.root do
      if ancestor:IsA("GuiObject") and ancestor.ClipsDescendants and not containsRect(ancestor,obj) then
       if not (parent:IsA("GuiObject") and parent.ClipsDescendants and not containsRect(parent,obj)) then issue("AncestorOverflow",obj,"Visible geometry extends beyond an ancestor clipping boundary") end
       break
      end
      ancestor=ancestor.Parent
     end
     if parent and parent:IsA("GuiObject") and parent.ClipsDescendants then
      local corner=parent:FindFirstChildOfClass("UICorner")
      if corner and corner.CornerRadius and obj.BackgroundTransparency<1 then
       local p,q=parent.AbsolutePosition,parent.AbsoluteSize
       local a,b=obj.AbsolutePosition,obj.AbsoluteSize
       local r=math.min(math.min(q.X,q.Y)/2,corner.CornerRadius.Offset+corner.CornerRadius.Scale*math.min(q.X,q.Y))
       if r>0 and containsRect(parent,obj) and obj~=self.main then
        local function outside(x,y)
         local dx=math.max(r-(x-p.X),0,x-(p.X+q.X-r))
         local dy=math.max(r-(y-p.Y),0,y-(p.Y+q.Y-r))
         return dx*dx+dy*dy>(r+1)^2
        end
        if outside(a.X,a.Y) or outside(a.X+b.X,a.Y) or outside(a.X,a.Y+b.Y) or outside(a.X+b.X,a.Y+b.Y) then
         issue("RoundedCornerCandidate",obj,"Rectangular bounds enter a rounded corner; inspect actual shape")
        end
       end
      end
     end
    end
   end
  end
  return report
 end
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities() local c=caps(self);c.SafeContainment=true;return c end
end

-- v3.10.0 local profiles: no remote transport, no arbitrary code evaluation.
do
 NExisUI.VERSION="3.13.1"
 local Http=game:GetService("HttpService")
 local MAX_BYTES=512*1024
 local shared={tag="NExisUI-ownership-v1",windows={},profiles={},memory={}}
 if globalRegistry then
  local ok,existing=pcall(function() return rawget(globalRegistry,"__NExisUI_Ownership") end)
  if ok and type(existing)=="table" and existing.tag==shared.tag and type(existing.windows)=="table" and type(existing.profiles)=="table" and type(existing.memory)=="table" then
   shared=existing
  elseif ok and existing==nil then pcall(function() globalRegistry.__NExisUI_Ownership=shared end) end
 end
 local memory=shared.memory
 local folder="NExisUIProfiles"
 local caps=Runtime.Capabilities()
 local function goodName(v)
  return type(v)=="string" and #v>=1 and #v<=80 and v:match("^[%w_-]+$")~=nil
 end
 local function number(v)
  assert(type(v)=="number" and v==v and math.abs(v)<math.huge,"Invalid number")
  return v
 end
 local function codec(value,decode,depth,budget,seen,tolerant)
  depth=depth or 0;budget=budget or {n=0};seen=seen or {}
  budget.n=budget.n+1
  assert(depth<=32 and budget.n<=24000,"Configuration too complex")
  local kind=typeof(value)
  if value==nil or kind=="boolean" or kind=="string" then return value end
  if kind=="number" then return number(value) end
  if decode then
   assert(type(value)=="table","Invalid encoded value")
   local tag=value.t;local v=value.v
   if tag=="Color3" then return Color3.new(number(v[1]),number(v[2]),number(v[3]))
   elseif tag=="Vector2" then return Vector2.new(number(v[1]),number(v[2]))
   elseif tag=="UDim2" then return UDim2.new(number(v[1]),number(v[2]),number(v[3]),number(v[4]))
   elseif tag=="UDim" then return UDim.new(number(v[1]),number(v[2]))
   elseif tag=="EnumItem" then
    assert(type(v)=="table" and type(v[1])=="string" and type(v[2])=="string","Invalid enum")
    local item=Enum[v[1]][v[2]];assert(typeof(item)=="EnumItem","Unknown enum item");return item
   elseif tag=="Table" then
    assert(type(v)=="table","Invalid table")
    local out,keys={},{}
    for _,pair in ipairs(v) do
     budget.entries=(budget.entries or 0)+1
     assert(budget.entries<=24000 and budget.n<=24000,"Configuration too complex")
     local valid=type(pair)=="table" and (type(pair[1])=="string" or (type(pair[1])=="number" and finite(pair[1],nil)~=nil))
     if valid and not keys[pair[1]] then
      keys[pair[1]]=true
      if tolerant then
       local ok,decoded=pcall(codec,pair[2],true,depth+1,budget,seen,tolerant)
       if ok then out[pair[1]]=decoded else tolerant.skipped=tolerant.skipped+1;tolerant.invalid[out]=true end
      else out[pair[1]]=codec(pair[2],true,depth+1,budget,seen) end
     elseif tolerant then tolerant.skipped=tolerant.skipped+1;tolerant.invalid[out]=true
     else error("Invalid or duplicate key") end
    end
    return out
   end
   error("Unknown configuration type")
  end
  if kind=="Color3" then return {t=kind,v={number(value.R),number(value.G),number(value.B)}} end
  if kind=="Vector2" then return {t=kind,v={number(value.X),number(value.Y)}} end
  if kind=="UDim2" then return {t=kind,v={number(value.X.Scale),number(value.X.Offset),number(value.Y.Scale),number(value.Y.Offset)}} end
  if kind=="UDim" then return {t=kind,v={number(value.Scale),number(value.Offset)}} end
  if kind=="EnumItem" then return {t=kind,v={tostring(value.EnumType):match("^Enum%.(.+)$"),value.Name}} end
  assert(kind=="table","Unsupported value: "..kind)
  assert(not seen[value],"Cyclic configuration")
  seen[value]=true
  local keys={}
  for k in pairs(value) do
   assert(type(k)=="string" or type(k)=="number","Unsupported table key")
   if type(k)=="number" then number(k) end
   table.insert(keys,k)
  end
  table.sort(keys,function(a,b) if type(a)~=type(b) then return type(a)<type(b) end;if type(a)=="number" then return a<b end;return a<b end)
  local entries={}
  for _,k in ipairs(keys) do entries[#entries+1]={k,codec(value[k],false,depth+1,budget,seen)} end
  seen[value]=nil
  return {t="Table",v=entries}
 end
 local function encode(data)
  local ok,result=pcall(function()
   local json=Http:JSONEncode({Schema=1,Data=codec(data)})
   assert(#json<=MAX_BYTES,"Profile exceeds 512 KiB")
   return json
  end)
  if ok then return result end;return nil,tostring(result)
 end
 local function decode(json,tolerant)
  if type(json)~="string" or #json>MAX_BYTES then return nil,"Invalid profile size" end
  local ok,result=pcall(function()
   local raw=Http:JSONDecode(json);assert(type(raw)=="table" and raw.Schema==1,"Unsupported profile schema")
   local budget={n=0};local data=codec(raw.Data,true,0,budget,{},tolerant)
   assert(budget.n<=24000 and (budget.entries or 0)<=24000,"Configuration too complex")
   return data
  end)
  if ok then return result end;return nil,tostring(result)
 end
 NExisUI.EncodeConfig=encode
 NExisUI.DecodeConfig=function(json) return decode(json) end
 function NExisUI.GetEnvironmentCapabilities() return Runtime.Capabilities() end
 function NExisUI:GetRuntimeStatus()
  return {Capabilities=Runtime.Capabilities(),GuiProtectionApplied=self.guiProtected==true,Storage=self:GetStorageStatus()}
 end
 function NExisUI:CopyToClipboard(text)
  if type(text)~="string" then return false,"Expected text" end
  local ok,result=safeCall(runtimeFunctions.clipboard,text)
  if not ok or result==false then return false,"Clipboard unavailable or denied" end
  return true
 end
 -- Only safe output characters reach the host filesystem. Simple existing names keep their path.
 local function namespace(v)
  if type(v)~="string" or #v==0 or #v>4096 then return nil,"Invalid namespace" end
  if v:find("..",1,true) then return nil,"Namespace traversal is not allowed" end
  if goodName(v) then return "n_"..v,v end
  local clean=v:gsub("[^A-Za-z0-9_-]",""):sub(1,64)
  if clean=="" then clean="default" end
  local hash=5381
  for i=1,#v do hash=(hash*33+v:byte(i))%4294967296 end
  clean=clean.."_"..string.format("%08x",hash)
  return "n_"..clean,clean
 end
 local function ownerKey(s,p) return string.lower(s.namespace..":"..p) end
 local function claim(s,p)
  local key=ownerKey(s,p);local owner=shared.profiles[key]
  if owner and owner~=s then return false,"Profile is already in use" end
  shared.profiles[key]=s
  return true
 end
 local function release(s,p)
  local key=ownerKey(s,p)
  if shared.profiles[key]==s then shared.profiles[key]=nil end
 end
 local function switch(s,p)
  if s.profile~=p then if ownerKey(s,s.profile)~=ownerKey(s,p) then release(s,s.profile) end;s.profile=p end
  s.blocked=false
 end
 local function owns(s) return shared.profiles[ownerKey(s,s.profile)]==s end
 local function finishOperation(s,p,success)
  s.busy=false
  if s.closed then release(s,p);release(s,s.profile)
  elseif success then switch(s,p)
  elseif ownerKey(s,p)~=ownerKey(s,s.profile) then release(s,p) end
 end
 local function path(s,p) return folder.."/"..s.namespace.."/"..p..".json" end
 local function cache(s) memory[s.namespace]=memory[s.namespace] or {};return memory[s.namespace] end
 local function diskReady(s)
  if s.memoryOnly or not caps.FileStorage then return false end
  local function ensure(p)
   local ok,exists=safeCall(runtimeFunctions.isfolder,p)
   if ok and exists then return true end
   local created,value=safeCall(runtimeFunctions.mkdir,p)
   if created and value~=false then return true end
   local a,b=safeCall(runtimeFunctions.isfolder,p);if a and b==true then return true end
   local listed,items=safeCall(runtimeFunctions.list,p);return listed and type(items)=="table"
  end
  if s.diskReady~=nil then return s.diskReady end
  s.diskReady=ensure(folder) and ensure(folder.."/"..s.namespace)
  if not s.diskReady then s.error="Could not initialize file storage" end
  return s.diskReady
 end
 local function read(s,p)
  local cached=cache(s)[p]
  if cached then return cached,"Memory" end
  if diskReady(s) then
   local ok,exists=safeCall(runtimeFunctions.exists,path(s,p))
   if not ok then s.error="Storage unavailable";return nil,s.error end
   if exists then
    local success,json=safeCall(runtimeFunctions.read,path(s,p))
    if success and type(json)=="string" then return json,"File" end
    s.error="Read failed";return nil,s.error
   end
  end
  return nil,"Profile not found"
 end
 local function write(s,p,json)
  if s.memoryOnly or not caps.FileStorage then s.error=nil end
  if diskReady(s) then
   local ok,result=safeCall(runtimeFunctions.write,path(s,p),json)
   if ok and result~=false then cache(s)[p]=nil;s.error=nil;return true,"File" end
   s.error="File write failed: "..tostring(result)
  end
  cache(s)[p]=json;return true,"Memory"
 end
 local function register(ui,panel,key,control,kind)
  ui.configBindings=ui.configBindings or {}
  local adapter={panel=panel,target=control,kind=kind}
  if kind=="Input" then
   adapter.get=function() return {Value=control.Text} end
   adapter.set=function(v) control.Text=tostring(v.Value or "") end
  elseif kind=="RangeSlider" then
   adapter.get=function() local a,b=control:Get();return {Value=a,High=b} end
   adapter.set=function(v,silent) control:Set(v.Value,v.High,silent) end
  elseif kind=="ColorPicker" then
   adapter.get=function() local v,t=control:Get();return {Value=v,Alpha=t} end
   adapter.set=function(v,silent) control:Set(v.Value,true);if v.Alpha~=nil then control:SetTransparency(v.Alpha,silent) else control:Set(v.Value,silent) end end
  else
   if type(control)~="table" or type(control.Get)~="function" or type(control.Set)~="function" then return end
   adapter.get=function() return {Value=control:Get()} end
   adapter.set=function(v,silent) control:Set(v.Value,silent) end
  end
  ui.configBindings[key]=adapter
 end
 -- Stable automatic IDs: creation-time tab, panel, control kind, label, occurrence.
 -- Text inputs are opt-in because they may contain passwords or other sensitive data.
 for _,kind in ipairs({"Toggle","Slider","Dropdown","Checkbox","ComboBox","MultiSelect","RadioGroup","SegmentedControl","Keybind","InputNumber","DragNumber","RangeSlider","ColorPicker","ListBox"}) do
  local previous=Panel[kind]
  Panel[kind]=function(self,label,...)
   local c=previous(self,label,...)
   if self.configSuppress then return c end
   self.configOccurrences=self.configOccurrences or {}
   local base=kind..":"..tostring(label)
   local n=(self.configOccurrences[base] or 0)+1;self.configOccurrences[base]=n
   local tab,id=tostring(self.tab.name),tostring(self.id)
   local key="auto:"..#tab..":"..tab..#id..":"..id..#base..":"..base..":"..n
   register(self.ui,self,key,c,kind)
   return c
  end
 end
 -- Appearance and motion settings are already serialized by GetLayout. Do not
 -- register their generated controls twice (their callbacks could override the layout).
 for _,kind in ipairs({"AppearanceControls","MotionControls"}) do
  local previous=Panel[kind]
  if previous then
   Panel[kind]=function(self,...)
    local prior=self.configSuppress;self.configSuppress=true
    local result=table.pack(pcall(previous,self,...))
    self.configSuppress=prior
    if not result[1] then error(result[2]) end
    return table.unpack(result,2,result.n)
   end
  end
 end
 function NExisUI:BindConfig(key,control,kind)
  assert(type(key)=="string" and #key>0 and #key<=160,"Invalid configuration key")
  assert(control~=nil,"Expected control")
  local id="custom:"..key;local panel
  local existing=self.configBindings and self.configBindings[id]
  assert(not existing or existing.target==control,"Duplicate configuration key")
  for k,b in pairs(self.configBindings or {}) do
   if b.target==control then kind=kind or b.kind;panel=b.panel;self.configBindings[k]=nil end
  end
  if not kind and typeof(control)=="Instance" and control:IsA("TextBox") then kind="Input" end
  assert(kind=="Input" or (type(control)=="table" and type(control.Get)=="function" and type(control.Set)=="function"),"Expected configurable control")
  register(self,panel,id,control,kind)
  return control
 end
 function NExisUI:ExcludeConfig(control)
  local removed=0
  for k,b in pairs(self.configBindings or {}) do
   if b.target==control then self.configBindings[k]=nil;removed=removed+1 end
  end
  -- No widget methods/callbacks are changed. The next snapshot omits these IDs.
  if removed>0 and self.configStorage then self.configStorage.excludedDirty=true end
  return removed>0,removed
 end
 function NExisUI:SetConfig(key,value)
  if type(key)~="string" or #key==0 or #key>160 then return false,"Invalid key" end
  local ok,encoded=pcall(codec,value)
  if not ok then return false,tostring(encoded) end
  self.configValues=self.configValues or {}
  local restored,copy=pcall(codec,encoded,true)
  if not restored then return false,tostring(copy) end
  self.configValues[key]=copy
  return true
 end
 function NExisUI:GetConfig(key,default)
  local v=self.configValues and self.configValues[key]
  if v==nil then return default end
  return codec(codec(v),true)
 end
 local function snapshot(ui)
  local data={Layout=ui:GetLayout(),Controls={},Values=ui.configValues or {},States={}}
  for key,b in pairs(ui.configBindings or {}) do
   if (not b.panel or not b.panel.destroyed) and (b.kind~="Input" or b.target.Parent) then
    local ok,v=pcall(b.get)
    if ok then data.Controls[key]=v end
   end
  end
  for key,store in pairs(ui.namedStates or {}) do if not store.closed then data.States[key]=store:Snapshot() end end
  return data
 end
 function NExisUI:ExportConfig()
  local ok,data=pcall(snapshot,self);if not ok then return nil,tostring(data) end
  return encode(data)
 end
 local function validControl(b,v,tolerance)
  if type(v)~="table" then return false end
  local value=v.Value;local kind=b.kind
  if value==nil then
   return kind=="ListBox" and next(v)==nil and not tolerance.invalid[v]
  end
  local t=typeof(value)
  local function num(x) return type(x)=="number" and finite(x,nil)~=nil end
  if kind=="Input" or kind=="ComboBox" then return t=="string" end
  if kind=="Toggle" then return t=="boolean" end
  if kind=="Checkbox" then return t=="boolean" or value=="mixed" end
  if kind=="Slider" or kind=="InputNumber" or kind=="DragNumber" then return num(value) end
  if kind=="RangeSlider" then return num(value) and num(v.High) end
  if kind=="ColorPicker" then return t=="Color3" and (v.Alpha==nil or num(v.Alpha)) end
  if kind=="Keybind" then return t=="EnumItem" and tostring(value.EnumType)=="Enum.KeyCode" end
  if kind=="MultiSelect" then return type(value)=="table" and not tolerance.invalid[value] end
  local ok,current=pcall(b.get)
  return ok and (current.Value==nil or typeof(current.Value)==t)
 end
 function NExisUI:ImportConfig(json,options)
  local tolerance={skipped=0,invalid={}}
  local decoded,data,err=pcall(decode,json,tolerance)
  if not decoded then return false,tostring(data) end
  if type(data)~="table" then return false,err or "Invalid configuration structure" end
  if type(data.Layout)~="table" and type(data.Controls)~="table" and type(data.Values)~="table" and type(data.States)~="table" then return false,"Invalid configuration structure" end
  options=type(options)=="table" and options or {}
  local s=self.configStorage
  if s and s.loading then return false,"Import already in progress" end
  if s then s.loading=true end
  local ok,result,message=pcall(function()
   local issues={}
   if tolerance.skipped>0 then issues[#issues+1]=tostring(tolerance.skipped).." unsupported or invalid entries ignored" end
   if data.Layout~=nil then
    local checked,valid=pcall(NExisUI.ValidateLayout,data.Layout)
    if type(data.Layout)=="table" and checked and valid then
     local called,applied,why=pcall(self.ApplyLayout,self,data.Layout)
     if not called or not applied then issues[#issues+1]="Layout: "..tostring(called and why or applied) end
    else issues[#issues+1]="Invalid saved layout ignored" end
   end
   if type(data.Values)=="table" then
    local values={}
    for key,value in pairs(data.Values) do if type(key)=="string" and #key>0 and #key<=160 then values[key]=value end end
    self.configValues=values
   end
   if type(data.States)=="table" then
    for key,values in pairs(data.States) do
     local store=self.namedStates and self.namedStates[key]
     if store and type(values)=="table" then
      local valid={}
      for k,v in pairs(values) do
       if type(k)=="string" and #k>0 and #k<=120 and (type(v)=="string" or type(v)=="boolean" or (type(v)=="number" and finite(v,nil)~=nil)) then valid[k]=v end
      end
      local success,why=pcall(store.Patch,store,valid)
      if not success or why==false then issues[#issues+1]="State: "..tostring(key) end
     end
    end
   end
   if type(data.Controls)=="table" then
    for key,v in pairs(data.Controls) do
     local b=self.configBindings and self.configBindings[key]
     if b and (not b.panel or not b.panel.destroyed) and (b.kind~="Input" or b.target.Parent) then
      local checked,valid=pcall(validControl,b,v,tolerance)
      if checked and valid then
       local success,why=pcall(b.set,v,options.Silent==true)
       if not success then issues[#issues+1]=key..": "..tostring(why) end
      else issues[#issues+1]="Invalid control value ignored: "..tostring(key) end
     end
    end
   end
   return true,issues
  end)
  if s then s.loading=false end
  if not ok then return false,tostring(result) end
  return result,message
 end
 function NExisUI:ListProfiles()
  local s=self.configStorage;if not s then return {} end
  local names,filesSeen={},{}
  for p in pairs(cache(s)) do names[p]=true end
  if diskReady(s) then
   local ok,files=safeCall(runtimeFunctions.list,folder.."/"..s.namespace)
   if ok and type(files)=="table" then
    for _,file in ipairs(files) do
     if type(file)=="string" then local p=file:match("([^/\\]+)%.json$");if goodName(p) then names[p]=true;filesSeen[p]=true end end
    end
   else s.error="Could not list profile files" end
  end
  local out={};for p in pairs(names) do out[#out+1]=p end;table.sort(out);s.profileCount=#out;local count=0;for _ in pairs(filesSeen) do count=count+1 end;s.fileCount=count;return out
 end
 local function fail(s,message)
  if s then s.error=tostring(message) end
  return false,message
 end
 function NExisUI:Save(profile)
  local s=self.configStorage
  if not s or s.closed then return false,"EnablePersistence first" end
  if s.busy or s.loading then return fail(s,"Storage operation already in progress") end
  profile=profile or s.profile;if not goodName(profile) then return fail(s,"Invalid profile name") end
  local locked,why=claim(s,profile);if not locked then return fail(s,why) end
  s.busy=true
  local called,success,storage=pcall(function()
   local data=snapshot(self);local json,err=encode(data);if not json then return false,err end
   local signature=fingerprint(codec(data))
   local ok,mode=write(s,profile,json)
   if ok and not s.closed then
    s.backend=mode;s.armed=true;s.dirty=false;s.excludedDirty=false;s.elapsed=0;s.last=signature
    if mode=="File" then s.error=nil end
   end
   return ok,mode
  end)
  finishOperation(s,profile,called and success==true)
  if not called then return fail(s,success) end
  if not success then return fail(s,storage) end
  if not s.closed then self:ListProfiles() end
  return true,storage
 end
 function NExisUI:Load(profile,options)
  local s=self.configStorage
  if not s or s.closed then return false,"EnablePersistence first" end
  if s.busy or s.loading then return fail(s,"Storage operation already in progress") end
  profile=profile or s.profile;if not goodName(profile) then return fail(s,"Invalid profile name") end
  local locked,why=claim(s,profile);if not locked then return fail(s,why) end
  s.busy=true
  local called,success,result=pcall(function()
   local json,source=read(s,profile);if not json then return false,source end
   local ok,info=self:ImportConfig(json,options)
   if ok and not s.closed then
    s.backend=source;s.armed=true;s.dirty=false;s.elapsed=0;s.last=fingerprint(codec(snapshot(self)));s.error=nil
   end
   return ok,info
  end)
  finishOperation(s,profile,called and success==true)
  if not called then return fail(s,success) end
  if not success then return fail(s,result) end
  if not s.closed then self:ListProfiles() end
  return true,result
 end
 function NExisUI:_stepPersistence(dt)
  local s=self.configStorage
  if not s or s.closed or s.busy or not owns(s) or not s.auto or not s.armed or s.loading or self.unloaded then return end
  s.poll=s.poll+dt
  if s.poll<.35 then return end
  local elapsed=s.poll;s.poll=0
  local ok,current=pcall(function() return fingerprint(codec(snapshot(self))) end)
  if not ok then s.error=tostring(current);return end
  if current~=s.last or s.excludedDirty then
   if current~=s.observed then s.elapsed=0;s.observed=current;s.dirty=true else s.elapsed=s.elapsed+elapsed end
   if s.elapsed>=s.debounce then local saved,err=self:Save();if not saved then s.error=err;s.elapsed=0 end end
  else s.dirty=false;s.elapsed=0;s.observed=current end
 end
 function NExisUI:EnablePersistence(options)
  options=type(options)=="table" and options or {}
  local prior=self.configStorage
  local profile=options.Profile or "default";if not goodName(profile) then self.configInitError="Invalid profile name";return fail(prior,self.configInitError) end
  local ns,label=namespace(options.Namespace or self.name)
  if not ns then self.configInitError=label;return fail(prior,label) end
  self.configInitError=nil
  if prior and (prior.busy or prior.loading) then return fail(prior,"Storage operation already in progress") end
  if self.unloaded then return false,"UI unloaded" end
  if prior then
   if prior.connection then prior.connection:Disconnect();prior.connection=nil end
   release(prior,prior.profile);prior.closed=true
  end
  local s={namespace=ns,namespaceLabel=label,profile=profile,memoryOnly=options.MemoryOnly==true,auto=options.AutoSave~=false,
   debounce=bounded(options.Debounce,1,.25,60),poll=0,elapsed=0,armed=false,backend="Memory",fileCount=0}
  self.configStorage=s
  local locked,why=claim(s,profile)
  s.busy=true
  if not locked then s.error=why;s.blocked=true end
  local existing,source
  if locked then existing,source=read(s,profile) end
  s.armed=locked and (options.StartFresh==true or (existing==nil and source=="Profile not found"))
  s.backend=diskReady(s) and "File" or "Memory"
  if s.armed then
   local ok,signature=pcall(function() return fingerprint(codec(snapshot(self))) end)
   if ok then s.last=signature else s.armed=false;s.error=tostring(signature) end
  end
  self:ListProfiles()
  s.busy=false
  if s.closed or self.unloaded then release(s,profile);return false,"UI unloaded" end
  if not locked then s.error=why end
  s.connection=RunService.Heartbeat:Connect(function(dt) self:_stepPersistence(dt) end)
  return self
 end
 function NExisUI:GetStorageStatus()
  local s=self.configStorage
  if not s then return {Enabled=false,available=false,mode="memory",namespace="",fileCount=0,lastError=self.configInitError or ""} end
  return {Enabled=not s.closed,Backend=s.backend,Profile=s.profile,AutoSave=s.auto,AwaitingLoad=not s.armed,Dirty=s.dirty==true,Error=s.error,
   available=not s.closed and owns(s),mode=string.lower(s.backend),namespace=s.namespaceLabel,fileCount=s.fileCount or 0,profileCount=s.profileCount or 0,lastError=s.error or "",blocked=not owns(s)}
 end
 function NExisUI:SetAutoSave(enabled)
  local s=self.configStorage
  if not s or s.closed then return false end
  s.auto=enabled==true;return true
 end
 function NExisUI:CopyConfig()
  local json,err=self:ExportConfig();if not json then return false,err end
  return self:CopyToClipboard(json)
 end
 local oldNew=NExisUI.new
 function NExisUI.new(options)
  options=options or {}
  local name=tostring(options.name or "NExisUI")
  local previous=shared.windows[name]
  if previous then
   if previous.constructing then error("Window is already being created") end
   if not previous.unloaded then
    local ok=pcall(previous.Unload,previous)
    if not ok or not previous.unloaded then error("Existing window could not be unloaded") end
   end
  end
  local token={constructing=true};shared.windows[name]=token
  local ok,ui=pcall(oldNew,options)
  if not ok then if shared.windows[name]==token then shared.windows[name]=nil end;error(ui) end
  if not ui.unloaded then shared.windows[name]=ui;ui.configWindowKey=name
  elseif shared.windows[name]==token then shared.windows[name]=nil end
  if not ui.unloaded and options.persistence then
   local enabled,why=ui:EnablePersistence(type(options.persistence)=="table" and options.persistence or {})
   if enabled==false then ui.configInitError=why end
  end
  if not ui.unloaded and options.latestVersion~=nil then ui:CheckVersion(options.latestVersion) end
  return ui
 end
 local oldCleanup=NExisUI._cleanup
 function NExisUI:_cleanup()
  local s=self.configStorage
  if s and not s.closed then
   if s.connection then s.connection:Disconnect();s.connection=nil end
   -- Flush only the current owner. A conflicting window must never write here.
   if owns(s) and not s.busy and not s.loading and s.auto and s.armed and not self.unloaded then
    local ok,current=pcall(function() return fingerprint(codec(snapshot(self))) end)
    if ok and (current~=s.last or s.excludedDirty) then pcall(self.Save,self) end
   end
   s.closed=true
   if not s.busy then release(s,s.profile) end
  end
  if self.configWindowKey and shared.windows[self.configWindowKey]==self then shared.windows[self.configWindowKey]=nil end
  local r=oldCleanup(self)
  self.configBindings={};return r
 end
 local oldPanelDestroy=Panel.Destroy
 function Panel:Destroy()
  for key,b in pairs(self.ui.configBindings or {}) do if b.panel==self then self.ui.configBindings[key]=nil end end
  return oldPanelDestroy(self)
 end
 local oldCaps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities()
  local c=oldCaps(self);c.LocalProfiles=true;c.persistentStorage=caps.FileStorage;c.MemoryProfiles=true;c.Clipboard=caps.Clipboard;c.RuntimeCapabilities=true;return c
 end
 local function version(s)
  if type(s)~="string" or #s>128 then return nil end
  local a,b,c,tail=s:match("^v?(%d+)%.(%d+)%.(%d+)(.*)$")
  if not a then return nil end
  local function numericId(v) return v:match("^%d+$")~=nil end
  local function validNumeric(v) return #v<=15 and (#v==1 or v:sub(1,1)~="0") end
  if not validNumeric(a) or not validNumeric(b) or not validNumeric(c) then return nil end
  local pre,build
  if tail:sub(1,1)=="-" then
   local suffix=tail:sub(2);local plus=suffix:find("+",1,true)
   if plus then pre=suffix:sub(1,plus-1);build=suffix:sub(plus+1) else pre=suffix end
  elseif tail:sub(1,1)=="+" then build=tail:sub(2)
  elseif tail~="" then return nil end
  local function identifiers(v,strict)
   if v==nil then return {} end
   if v=="" or v:sub(1,1)=="." or v:sub(-1)=="." or v:find("..",1,true) or v:find("[^A-Za-z0-9.-]") then return nil end
   local result={}
   for id in v:gmatch("[^.]+") do
    if strict and numericId(id) and #id>1 and id:sub(1,1)=="0" then return nil end
    result[#result+1]=id
   end
   return result
  end
  local ids=identifiers(pre,true)
  if not ids or not identifiers(build,false) then return nil end
  return {tonumber(a),tonumber(b),tonumber(c),pre=ids}
 end
 local function newer(a,b)
  for i=1,3 do if b[i]~=a[i] then return b[i]>a[i] end end
  if #a.pre==0 then return false end
  if #b.pre==0 then return true end
  for i=1,math.min(#a.pre,#b.pre) do
   local x,y=a.pre[i],b.pre[i]
   if x~=y then
    local xn,yn=x:match("^%d+$")~=nil,y:match("^%d+$")~=nil
    if xn~=yn then return not yn end
    if xn and #x~=#y then return #y>#x end
    return y>x
   end
  end
  return #b.pre>#a.pre
 end
 function NExisUI:CheckVersionInfo(latest,notify)
  if type(latest)=="function" then local ok,v=pcall(latest);if not ok then return false,tostring(v) end;latest=v end
  local a,b=version(NExisUI.VERSION),version(latest)
  if not a or not b then return false,"Invalid version" end
  local available=newer(a,b)
  if available and notify~=false and self.Notify then self:Notify("NExisUI update available: "..latest) end
  return true,{Current=NExisUI.VERSION,Latest=latest,Available=available}
 end
 function NExisUI:CheckVersion(latest,notify)
  local ok,info=self:CheckVersionInfo(latest,notify)
  if not ok then return false,info end
  return info.Available,info.Latest
 end
end
-- v3.12.2: center decorative icon and label as a single unit on action surfaces.
do
 local render=NExisUI._renderIconBinding
 function NExisUI:_renderIconBinding(button,entry)
  render(self,button,entry)
  if not button:GetAttribute("NExisUICenterContent") or not entry.label then entry.centerFit=nil;return end
  local function fit()
   if not button:GetAttribute("NExisUICenterContent") or not entry.overlay or not entry.overlay.Parent or not entry.label then return end
   if (entry.trailing or 0)>0 then
    local pad=math.max(entry.trailing or 0,entry.glyph and (entry.size or self.iconSize or 16)+11 or 9)
    entry.label.Position=offset(pad,0);entry.label.Size=UDim2.new(1,-2*pad,1,0)
    entry.label.TextXAlignment=Enum.TextXAlignment.Center
    return
   end
   local w=button.AbsoluteSize.X
   if button.Size and button.Size.X.Scale==0 then w=button.Size.X.Offset end
   w=math.max(0,w)
   local trailing=math.max(5,entry.trailing or 0)
   local icon=entry.glyph~=nil
   local n=entry.size or self.iconSize or 16
   local lead=icon and n+6 or 0
   local body=math.max(0,w-2*trailing-lead)
   local text=math.min(body,uxTextWidth(button,button.Text))
   local x=math.max(0,math.floor((w-lead-text)/2))
   if icon then entry.glyph.Position=UDim2.new(0,x,.5,0) end
   entry.label.Position=offset(x+lead,0);entry.label.Size=UDim2.new(0,text,1,0)
   entry.label.TextXAlignment=Enum.TextXAlignment.Center
  end
  if not entry.centerSignals then
   entry.centerSignals=true
   for _,k in ipairs({"AbsoluteSize","Size","Text","TextSize","Font"}) do button:GetPropertyChangedSignal(k):Connect(function() if entry.centerFit then entry.centerFit() end end) end
  end
  entry.centerFit=fit;fit()
 end
end
do
 local caps=NExisUI.GetCapabilities
 function NExisUI:GetCapabilities()
  local c=caps(self);c.CenteredControls=true;c.DragRestore=true;c.NotificationQueue=true;return c
 end
 local audit=NExisUI.AuditVisuals
 function NExisUI:AuditVisuals(options)
  options=options or {};local result=audit(self,options)
  local limit=math.floor(bounded(options.MaxIssues,200,1,2000))
  for _,obj in ipairs(self.root:GetDescendants()) do
   if obj:GetAttribute("NExisUIExpectedCenter") and obj.Parent and obj.Visible~=false and obj.Size and obj.Position then
    local w=obj.Parent.AbsoluteSize.X;local z=obj.Size.X;local pos=obj.Position.X
    local width=w*z.Scale+z.Offset;local anchor=obj.AnchorPoint and obj.AnchorPoint.X or 0
    local center=w*pos.Scale+pos.Offset+width*(.5-anchor)
    if w>1 and width>0 and math.abs(center-w*.5)>1.5 then
     result.Counts.OffCenterControl=(result.Counts.OffCenterControl or 0)+1
     if #result.Issues<limit then table.insert(result.Issues,{Code="OffCenterControl",Object=obj,Message="Managed control differs from its intended horizontal center"}) end
    end
   end
  end
  return result
 end
end
-- 3.13 | Local geometry tools. Every viewport owns its camera and a disposable copy.
do
 local function num(n,default)
  return type(n)=="number" and n==n and math.abs(n)<math.huge and n or default
 end
 function Panel:BuildProgress(title)
  local row=self:_row(34)
  local label=self.ui:_text(row,"",{Size=size(0,22)})
  local track=self.ui:_frame(row,{Position=offset(0,25),Size=size(0,5)},"field")
  local fill=self.ui:_frame(track,{Size=UDim2.fromScale(0,1)},"accent")
  local c={Row=row}
  function c:Set(done,total,status)
   self.total=math.max(0,math.floor(num(total,0)))
   self.done=math.clamp(math.floor(num(done,0)),0,self.total)
   local ratio=self.total>0 and self.done/self.total or 0
   fill.Size=UDim2.fromScale(ratio,1)
   label.Text=string.format("%s  ·  %d / %d  ·  %d%%",status or title or "Build",self.done,self.total,math.floor(ratio*100))
   return self
  end
  function c:Get() return self.done,self.total end
  return c:Set(0,0)
 end

 function Panel:Vector3Input(title,initial,callback,opts)
  opts=opts or {}
  local c={}
  function c:Get() return Vector3.new(self.X:Get(),self.Y:Get(),self.Z:Get()) end
  local function emit() call(callback,c:Get()) end
  initial=initial or Vector3.zero
  for _,axis in ipairs({"X","Y","Z"}) do
   c[axis]=self:DragNumber(title.." / "..axis,opts.min or -10000,opts.max or 10000,initial[axis],emit,opts.step or 1,0)
  end
  function c:Set(v,silent)
   for _,axis in ipairs({"X","Y","Z"}) do self[axis]:Set(v[axis],true) end
   if not silent then emit() end
   return self
  end
  return c
 end
 function Panel:TransformEditor(title,callback,opts)
  opts=opts or {}
  local c={}
  function c:Get()
   local p,r=self.Position:Get(),self.Rotation:Get()
   return CFrame.new(p)*CFrame.Angles(math.rad(r.X),math.rad(r.Y),math.rad(r.Z))
  end
  local function emit() call(callback,c:Get()) end
  c.Position=self:Vector3Input(title.." / Position",opts.position,emit,{step=opts.snap or 1})
  c.Rotation=self:Vector3Input(title.." / Degrees",opts.rotation,emit,{min=-360,max=360,step=opts.angle or 15})
  function c:Reset()
   self.Position:Set(Vector3.zero,true);self.Rotation:Set(Vector3.zero,true);emit()
  end
  return c
 end

 local views={Iso={35,25},Front={0,0},Right={90,0},Top={0,90},Back={180,0},Left={-90,0}}
 function Panel:LocalViewport(opts)
  opts=opts or {}
  local panel=self
  assert(not opts.ambient or typeof(opts.ambient)=="Color3","Expected ambient Color3")
  assert(not opts.light or typeof(opts.light)=="Color3","Expected light Color3")
  local row=self:_row(math.clamp(num(opts.height,280),96,1200))
  local vp=Instance.new("ViewportFrame")
  vp.Name="LocalViewport";vp.Size=UDim2.fromScale(1,1);vp.BorderSizePixel=0;vp.Active=true
  vp.Ambient=opts.ambient or Color3.fromRGB(152,160,178)
  vp.LightColor=opts.light or Color3.fromRGB(245,245,245)
  vp.LightDirection=Vector3.new(-1,-2,-1);vp.Parent=row
  self.ui:_paint(vp,"BackgroundColor3","field")
  local world=Instance.new("WorldModel");world.Parent=vp
  local cam=Instance.new("Camera");cam.FieldOfView=math.clamp(num(opts.fov,40),10,90);cam.Parent=vp;vp.CurrentCamera=cam
  local c={Row=row,Frame=vp,Camera=cam,World=world}
  local yaw,pitch,zoom=35,25,1
  local radius,center,dims=1,Vector3.zero,Vector3.zero
  local model,base,grid
  local parts,materials={},{}
  local visible=0
  local showGrid=opts.grid==true
  local activeGesture,disposed
  local function render()
   if not vp.Parent then return end
   local s=vp.AbsoluteSize
   local half=math.rad(cam.FieldOfView/2)
   local angle=math.atan(math.tan(half)*math.min(1,math.max(1,s.X)/math.max(1,s.Y)))
   local distance=(radius*1.1/math.sin(angle)+0.6)/zoom
   cam.CFrame=CFrame.new(center)*CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(-math.rad(pitch),0,0)*CFrame.new(0,0,distance)
   cam.Focus=CFrame.new(center)
  end
  function c:SetView(name)
   local v=assert(views[name],"Unknown camera view")
   yaw,pitch=v[1],v[2];render();return self
  end
  function c:Zoom(factor)
   zoom=math.clamp(zoom*num(factor,1),0.1,10);render();return self
  end
  function c:Fit()
   zoom=1
   if model then
    local cf,extent=model:GetBoundingBox()
    center,dims=cf.Position,extent;radius=math.max(.1,extent.Magnitude/2)
   end
   render();return self
  end
  function c:SetGrid(enabled)
   showGrid=enabled==true
   if grid then grid:Destroy();grid=nil end
   if not showGrid or not model then return self end
   grid=Instance.new("Model");grid.Name="ReferenceGrid";grid.Parent=world
   local step=math.max(.05,num(opts.gridStep,math.max(dims.X,dims.Z)/10))
   local width=step*16
   for i=-8,8 do
    for axis=1,2 do
     local line=Instance.new("Part")
     line.Anchored=true;line.CanCollide=false;line.CanQuery=false;line.CanTouch=false
     local t=math.max(.002,step*.014)
     line.Size=axis==1 and Vector3.new(width,t,t) or Vector3.new(t,t,width)
     line.Position=center+Vector3.new(axis==2 and i*step or 0,-dims.Y/2-t,axis==1 and i*step or 0)
     line.Color=i~=0 and Color3.fromRGB(79,88,105) or (axis==1 and Color3.fromRGB(218,99,90) or Color3.fromRGB(86,155,255))
     line.Parent=grid
    end
   end
   return self
  end
  function c:Clear()
   if model then model:Destroy();model=nil end
   if grid then grid:Destroy();grid=nil end
   parts,materials,visible={},{},0
   center,dims,radius=Vector3.zero,Vector3.zero,1
   render();return self
  end
  function c:SetModel(source)
   if disposed then return self end
   if not source then return self:Clear() end
   assert(source:IsA("Model") or source:IsA("BasePart"),"Expected Model or BasePart")
   local copy=assert(source:Clone(),"Source is not Archivable")
   local nextModel=Instance.new("Model");copy.Parent=nextModel
   local nextParts,counts={},{}
   for _,v in ipairs(nextModel:GetDescendants()) do
    if v:IsA("LuaSourceContainer") or v:IsA("Sound") or v:IsA("Constraint") or v:IsA("JointInstance") then
     v:Destroy()
    elseif v:IsA("BasePart") and v:IsDescendantOf(nextModel) then
     v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false
     local mat=v.Material.Name
     counts[mat]=(counts[mat] or 0)+1
     table.insert(nextParts,{part=v,y=v.Position.Y,index=#nextParts+1,alpha=v.Transparency})
    end
   end
   if #nextParts==0 then nextModel:Destroy();error("No cloneable parts in source") end
   table.sort(nextParts,function(a,b) return a.y<b.y or (a.y==b.y and a.index<b.index) end)
   local box=nextModel:GetBoundingBox()
   nextModel:PivotTo(CFrame.new(-box.Position)*nextModel:GetPivot())
   self:Clear()
   model,parts,materials=nextModel,nextParts,counts
   visible=#parts;base=model:GetPivot();model.Parent=world
   self:Fit();self:SetGrid(showGrid);return self
  end
  function c:SetTransform(relative)
   if model then model:PivotTo(relative*base) end
   return self
  end
  function c:SetProgress(fraction)
   local n=math.floor(math.clamp(num(fraction,0),0,1)*#parts+.5)
   for i=math.min(n,visible)+1,math.max(n,visible) do
    local item=parts[i]
    item.part.Transparency=i<=n and item.alpha or 1
   end
   visible=n;return self
  end
  function c:GetStats()
   local counts={}
   for k,v in pairs(materials) do counts[k]=v end
   return {total=#parts,visible=visible,size=dims,materials=counts}
  end
  local function release()
   if disposed then return end
   disposed=true
   if activeGesture and panel.ui.gesture==activeGesture then panel.ui:_cancelGesture() end
   activeGesture=nil
   model=nil;grid=nil;parts={};materials={};visible=0
   center,dims,radius=Vector3.zero,Vector3.zero,1
  end
  function c:Destroy() release();row:Destroy() end
  row.Destroying:Connect(release)
  vp.Destroying:Connect(release)
  vp:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
  vp.InputBegan:Connect(function(input)
   local x,y=yaw,pitch
   local prior=panel.body.ScrollingEnabled
   if panel.ui:_begin(input,function(_,delta)
    yaw=x-delta.X*.45;pitch=math.clamp(y+delta.Y*.45,-90,90);render()
   end,function()
    activeGesture=nil
    if panel.body.Parent then panel.body.ScrollingEnabled=prior end
   end) then
    activeGesture=panel.ui.gesture
    panel.body.ScrollingEnabled=false
   end
  end)
  local ok,err=pcall(function()
   c:SetView(opts.view or "Iso")
   if opts.model then c:SetModel(opts.model) end
  end)
  if not ok then c:Destroy();error(err,2) end
  return c
 end
 Panel.Viewport3D=Panel.LocalViewport
 function Panel:ViewportControls(view)
  local actions={}
  for _,name in ipairs({"Iso","Front","Right","Top"}) do
   table.insert(actions,{name,function() view:SetView(name) end})
  end
  table.insert(actions,{"Fit",function() view:Fit() end})
  table.insert(actions,{"Zoom in",function() view:Zoom(1.25) end})
  table.insert(actions,{"Zoom out",function() view:Zoom(.8) end})
  return self:ButtonGroup(actions,{fill=true,minWidth=64})
 end
 function Panel:ModelInspector(view)
  local summary=self:Label("")
  local function refresh()
   local s=view:GetStats()
   local list={}
   for k,v in pairs(s.materials) do table.insert(list,k.." × "..v) end
   table.sort(list)
   summary.Text=string.format("%d / %d parts\n%.2f × %.2f × %.2f studs\n%s",s.visible,s.total,s.size.X,s.size.Y,s.size.Z,table.concat(list,"  ·  "))
  end
  refresh()
  return {Label=summary,Refresh=refresh}
 end
end
-- Publish only in the optional execution environment's registry. Do not overwrite unrelated globals.
NExisUI.__NExisUIRuntime=true
if globalRegistry then
 local existing=rawget(globalRegistry,"NExisUI")
 if type(existing)=="table" and existing.__NExisUIRuntime and existing.VERSION==NExisUI.VERSION then return existing end
 if existing==nil or (type(existing)=="table" and existing.__NExisUIRuntime) then
  pcall(function() globalRegistry.NExisUI=NExisUI end)
 end
end

return NExisUI
