-- DockUI v0.1.0 | Original client-side Roblox Studio UI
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
local SIDE_SET = {left=true, center=true, right=true, bottom=true, floating=true}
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
		for _,tab in ipairs(self.tabs) do tab:_layout() end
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
			elseif self.visible and stat.panel.tab==self.current and not stat.panel.collapsed then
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
	self.status.Text=string.format("%d FPS   |   %d panels   |   %s", self.fps,n,self.locked and "Layout locked" or "Drag headers to dock")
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
	for _,side in ipairs(SIDES) do
		local zone=self:_scroll(page,{Name=side,Visible=false})
		local layout=list(zone,GAP)
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			zone.CanvasSize=offset(0,layout.AbsoluteContentSize.Y+2)
		end)
		tab.zones[side]=zone
	end
	tab.floating=self:_frame(page,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=4})
	tab.overlay=self:_frame(page,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=5,Visible=false})
	for _,side in ipairs(SIDES) do
		local hint=self:_frame(tab.overlay,{BackgroundTransparency=.85},"accent")
		self:_stroke(hint,"accent")
		local caption=self:_text(hint,string.upper(side),{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,
			Font=Enum.Font.BuilderSansBold,TextSize=12},"accent")
		tab.hints[side]={frame=hint,caption=caption}
	end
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
function Tab:_layout()
	if self.ui.unloaded then return end
	local v=self.page.AbsoluteSize
	if v.X<=1 or v.Y<=1 then return end
	local compact=v.X<620 or v.Y<190
	self.compact=compact
	local counts={left=0,center=0,right=0,bottom=0}
	for _,panel in ipairs(self.panels) do if panel.side~="floating" then counts[panel.side]=counts[panel.side]+1 end end
	local function rect(side,x,y,w,h,visible)
		local zone=self.zones[side]
		zone.Position=offset(x,y); zone.Size=offset(math.max(0,w),math.max(0,h)); zone.Visible=visible
	end
	if compact then
		rect("center",0,0,v.X,v.Y,true)
		for _,s in ipairs({"left","right","bottom"}) do rect(s,0,0,0,0,false) end
	else
		local top=counts.left+counts.center+counts.right>0
		local bottomH=counts.bottom>0 and (top and math.floor(v.Y*.34) or v.Y) or 0
		local topH=v.Y-bottomH-(bottomH>0 and top and GAP or 0)
		local sideW=math.floor(v.X*.27)
		local leftW=counts.left>0 and (counts.center+counts.right==0 and v.X or sideW) or 0
		local rightW=counts.right>0 and (counts.center+counts.left==0 and v.X or (counts.center==0 and v.X-leftW-GAP or sideW)) or 0
		local cx=leftW>0 and leftW+GAP or 0
		local cw=v.X-cx-(rightW>0 and rightW+GAP or 0)
		rect("left",0,0,leftW,topH,leftW>0)
		rect("right",v.X-rightW,0,rightW,topH,rightW>0)
		rect("center",cx,0,cw,topH,counts.center>0)
		rect("bottom",0,v.Y-bottomH,v.X,bottomH,bottomH>0)
	end
	local ordered={}
	for _,panel in ipairs(self.panels) do
		if panel.side=="floating" then
			panel.frame.Parent=self.floating
			self:_clampFloat(panel)
		else
			local target=self.zones[compact and "center" or panel.side]
			if panel.frame.Parent~=target then panel.frame.Parent=target end
			panel.frame.ZIndex=1
			table.insert(ordered,panel)
			panel:_measure()
		end
	end
	table.sort(ordered,function(a,b)
		if compact and a.side~=b.side then
			return table.find(SIDES,a.side)<table.find(SIDES,b.side)
		end
		if a.order==b.order then return a.serial<b.serial end
		return a.order<b.order
	end)
	for i,panel in ipairs(ordered) do panel.frame.LayoutOrder=i end
end
function Tab:_target(at)
	local p=at-self.page.AbsolutePosition
	local v=self.page.AbsoluteSize
	if p.X<0 or p.Y<0 or p.X>v.X or p.Y>v.Y then return nil end
	-- Hover a docked header to insert before it, even away from edge targets.
	for _,panel in ipairs(self.panels) do
		if panel.side~="floating" then
			local zone=self.zones[self.compact and "center" or panel.side]
			local z=zone.AbsolutePosition;local zs=zone.AbsoluteSize
			local a=panel.frame.AbsolutePosition;local b=panel.frame.AbsoluteSize
			if zone.Visible and at.X>=z.X and at.X<=z.X+zs.X and at.Y>=z.Y and at.Y<=z.Y+zs.Y
				and at.X>=a.X and at.X<=a.X+b.X and at.Y>=a.Y and at.Y<=a.Y+HEADER then
				return panel.side,panel
			end
		end
	end
	if self.compact then return p.Y<math.min(65,v.Y*.24) and "center" or nil end
	if p.Y>v.Y-math.min(72,v.Y*.2) then return "bottom" end
	if p.X<math.min(88,v.X*.15) then return "left" end
	if p.X>v.X-math.min(88,v.X*.15) then return "right" end
	if p.Y<math.min(65,v.Y*.2) then return "center" end
	return nil
end
function Tab:_showHints(active,target)
	self.overlay.Visible=active
	if not active then return end
	if self.compact and target then target="center" end
	local v=self.page.AbsoluteSize
	local edge=math.min(88,v.X*.15)
	local top=math.min(65,v.Y*.2)
	local bottom=math.min(72,v.Y*.2)
	local rects={
		left={0,0,edge,v.Y-bottom},right={v.X-edge,0,edge,v.Y-bottom},
		center={edge,0,v.X-edge*2,top},bottom={0,v.Y-bottom,v.X,bottom},
	}
	if self.compact then rects.center={0,0,v.X,math.min(65,v.Y*.24)} end
	for side,hint in pairs(self.hints) do
		local r=rects[side]
		hint.frame.Visible=not self.compact or side=="center"
		hint.frame.Position=offset(r[1],r[2]);hint.frame.Size=offset(r[3],r[4])
		hint.frame.BackgroundTransparency=target==side and .55 or .9
	end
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
	assert(not self.byId[id],"Duplicate dock ID: "..id)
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
	panel.header=ui:_button(header,title,{Size=size(-68,HEADER),BackgroundTransparency=1,
		TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.BuilderSansBold})
	inset(panel.header,8)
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
function Panel:Dock(side, order)
	side=validSide(side)
	if side=="floating" then return self:Float() end
	self.side=side;self.lastSide=side
	self.order=finite(order,self.tab:_nextOrder(side))
	self:_refresh();self.tab:_layout()
	return self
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
function Panel:_drag(input)
	local ui,tab=self.ui,self.tab
	if ui.locked then return end
	local moved=false
	local p=self.frame.AbsolutePosition-tab.page.AbsolutePosition
	local startSide,startOrder=self.side,self.order
	local sx,sy=self.x,self.y
	local initialPointer=pointer(input)-tab.page.AbsolutePosition
	local relativeX=math.clamp((initialPointer.X-p.X)/math.max(1,self.frame.AbsoluteSize.X),0,1)
	local relativeY=initialPointer.Y-p.Y
	local origin=p
	ui:_begin(input,function(at,delta)
		if not moved then
			if delta.Magnitude<5 then return end
			moved=true
			if startSide~="floating" then
				self:Float(p.X,p.Y)
				origin=Vector2.new(initialPointer.X-relativeX*math.min(self.floatW,tab.page.AbsoluteSize.X),initialPointer.Y-relativeY)
			else
				ui:_raise(self)
			end
		end
		self.x=origin.X+delta.X; self.y=origin.Y+delta.Y
		tab:_clampFloat(self)
		tab:_showHints(true,tab:_target(at))
	end,function(at,cancel)
		tab:_showHints(false)
		if not moved then
			if self.side=="floating" then ui:_raise(self) end
			return
		end
		if cancel then
			if startSide=="floating" then self:Float(sx,sy) else self:Dock(startSide,startOrder) end
			return
		end
		local target,before=tab:_target(at)
		if target then
			if before then
				local peers={}
				for _,other in ipairs(tab.panels) do
					if other~=self and other.side==target then table.insert(peers,other) end
				end
				table.sort(peers,function(a,b)
					return a.order==b.order and a.serial<b.serial or a.order<b.order
				end)
				local order=1
				for _,other in ipairs(peers) do
					if other==before then order=order+1 end
					other.order=order
					order=order+1
				end
				self:Dock(target,before.order-1)
			else self:Dock(target) end
		end
	end)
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
return DockUI
