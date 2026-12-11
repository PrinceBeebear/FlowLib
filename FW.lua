local FlowLib={};FlowLib.Version="1.0.0";local TweenService=game:GetService("TweenService");local UserInputService=game:GetService("UserInputService")
local WHITE,BLACK,TEXT_DIM=Color3.fromRGB(255,255,255),Color3.fromRGB(0,0,0),Color3.fromRGB(175,175,175)
local BG_GRADIENT=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(26,26,26)),ColorSequenceKeypoint.new(0.45,Color3.fromRGB(19,19,19)),ColorSequenceKeypoint.new(1,Color3.fromRGB(12,12,12))})
local FONT_BODY,FONT_BOLD=Enum.Font.Gotham,Enum.Font.GothamBold
pcall(function() if Enum.Font.BuilderSans then FONT_BODY=Enum.Font.BuilderSans end end);pcall(function() if Enum.Font.BuilderSansBold then FONT_BOLD=Enum.Font.BuilderSansBold end end)
local CORNER_WINDOW,HEADER_H,MIN_H,WIN_W,WIN_H=28,44,50,470,400
local TAB_W,TAB_H,TAB_GAP,TAB_PAD=84,46,8,8;local TAB_STRIP_H=TAB_H+TAB_PAD*2
local DRAG_W,DRAG_W_HOVER,DRAG_H,DRAG_TRANS,DRAG_TRANS_HOVER=72,90,4,0.45,0.15
local FAST=TweenInfo.new(0.15,Enum.EasingStyle.Quart,Enum.EasingDirection.Out);local MED=TweenInfo.new(0.25,Enum.EasingStyle.Quart,Enum.EasingDirection.Out);local FADE=TweenInfo.new(0.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out);local RESIZE=TweenInfo.new(0.32,Enum.EasingStyle.Quart,Enum.EasingDirection.Out);local SLIDE=TweenInfo.new(0.05,Enum.EasingStyle.Linear,Enum.EasingDirection.Out)
local MOUSE1,TOUCH,MOVE=Enum.UserInputType.MouseButton1,Enum.UserInputType.Touch,Enum.UserInputType.MouseMovement
local function safeCall(fn,...) if type(fn)~="function" then return end;local ok,err=pcall(fn,...);if not ok then warn("[FlowLib] error en callback: "..tostring(err)) end end
local function create(cls,props,parent) local o=Instance.new(cls);if props then for k,v in pairs(props) do o[k]=v end end;if parent then o.Parent=parent end;return o end
local function round(r,parent) return create("UICorner",{CornerRadius=type(r)=="number" and UDim.new(0,r) or r},parent) end
local function tween(o,info,props) local tw=TweenService:Create(o,info,props);tw:Play();return tw end
local function attachShadow(o,blur,trans,off,col) local sh=nil;pcall(function() local s=Instance.new("UIShadow");s.BlurRadius=UDim.new(0,blur or 6);s.Color=col or BLACK;s.Transparency=trans or 0.45;s.Offset=off or UDim2.new(0,0,0,2);pcall(function() s.ShowBehindParent=false end);s.Parent=o;sh=s end);return sh end
local buildPart,buildToggle,buildSlider,buildTab

-- ============================================================
-- 1. INTERFAZ DE LA VENTANA (MINIFICADA)
-- ============================================================
function FlowLib:Create(opts)
	opts=opts or {};local title,subtitle=opts.title or "Flow",opts.subtitle;local width,height=tonumber(opts.width) or WIN_W,tonumber(opts.height) or WIN_H;local singletonKey=opts.singleton;if singletonKey==nil then singletonKey="FlowLib" end
	if singletonKey then local prev=_G[singletonKey];if type(prev)=="table" and type(prev.Destroy)=="function" then pcall(function() prev:Destroy() end) end;_G[singletonKey]=nil end
	local bus={conns={},releases={},drags={}};function bus:addRelease(fn) table.insert(self.releases,fn) end;function bus:addDrag(fn) table.insert(self.drags,fn) end;function bus:track(c) table.insert(self.conns,c);return c end
	bus:track(UserInputService.InputEnded:Connect(function(inp) local t=inp.UserInputType;if t==MOUSE1 or t==TOUCH then for i=1,#bus.releases do pcall(bus.releases[i]) end end end))
	bus:track(UserInputService.InputChanged:Connect(function(inp) local t=inp.UserInputType;if t==MOVE or t==TOUCH then for i=1,#bus.drags do pcall(bus.drags[i],inp) end end end))
	local guiParent=nil;pcall(function() guiParent=gethui() end);if not guiParent then pcall(function() guiParent=game:GetService("CoreGui") end) end;if not guiParent then pcall(function() local lp=game:GetService("Players").LocalPlayer;if lp then guiParent=lp:WaitForChild("PlayerGui") end end) end;if not guiParent then guiParent=game:GetService("CoreGui") end
	local gui=create("ScreenGui",{Name="FlowLib",ResetOnSpawn=false,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=tonumber(opts.displayOrder) or 9999},guiParent)
	local shell=create("Frame",{Name="Shell",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,tonumber(opts.x) or 0,0.5,tonumber(opts.y) or 0),Size=UDim2.fromOffset(width,height),BackgroundColor3=WHITE,BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=false,Active=true,ZIndex=1},gui)
	local base=create("Frame",{Name="Base",Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,BackgroundTransparency=0,BorderSizePixel=0,ZIndex=1},shell);round(CORNER_WINDOW,base);create("UIGradient",{Name="BgGradient",Rotation=90,Color=BG_GRADIENT},base)
	local bottomOutline=create("Frame",{Name="BottomOutline",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,0),Size=UDim2.new(1,-44,0,2),BackgroundColor3=WHITE,BackgroundTransparency=0.25,BorderSizePixel=0,ZIndex=6},shell);round(UDim.new(1,0),bottomOutline)
	local dragBar=create("TextButton",{Name="DragBar",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0,-6),Size=UDim2.fromOffset(DRAG_W,DRAG_H),BackgroundColor3=WHITE,BackgroundTransparency=DRAG_TRANS,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=7},shell);round(UDim.new(1,0),dragBar)
	local window=create("CanvasGroup",{Name="Window",Size=UDim2.fromScale(1,1),BackgroundColor3=BLACK,BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,GroupTransparency=1,ZIndex=2,Active=true},shell);round(CORNER_WINDOW,window)
	local winShadow=attachShadow(base,tonumber(opts.shadowBlur) or 12,tonumber(opts.shadowTransparency) or 0.25,UDim2.new(0,0,0,3),BLACK);if winShadow then pcall(function() winShadow.ShowBehindParent=true end) end
	local closing,destroyed,minimized,ui=false,false,false,nil
	local function fadeTo(a,info,cb) tween(window,info,{GroupTransparency=a});tween(base,info,{BackgroundTransparency=a});tween(bottomOutline,info,{BackgroundTransparency=math.clamp(0.25+a*0.75,0,1)});tween(dragBar,info,{BackgroundTransparency=math.clamp(DRAG_TRANS+a*0.55,0,1)});if winShadow then tween(winShadow,info,{Transparency=math.clamp(0.25+a*0.75,0,1)}) end;if cb then task.delay(info.Time,cb) end end
	local function setMinimized(m) if closing or destroyed or minimized==m then return end;minimized=m;tween(shell,RESIZE,{Size=UDim2.fromOffset(width,m and MIN_H or height)}) end
	local function closeWindow() if closing or destroyed then return end;closing=true;safeCall(opts.onClose);fadeTo(1,FADE,function() if ui then ui:Destroy() end end) end
	local header=create("Frame",{Name="Header",Size=UDim2.new(1,0,0,HEADER_H),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},window)
	local headerDrag=create("TextButton",{Name="HeaderDrag",Size=UDim2.new(1,-110,1,0),BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=3},header)
	local titleLabel=create("TextLabel",{Name="Title",Position=UDim2.fromOffset(18,subtitle and 6 or 12),Size=UDim2.new(1,-132,0,subtitle and 16 or 20),BackgroundTransparency=1,Font=FONT_BOLD,Text=title,TextColor3=WHITE,TextSize=subtitle and 14 or 15,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},header)
	if subtitle then create("TextLabel",{Name="Subtitle",Position=UDim2.fromOffset(18,23),Size=UDim2.new(1,-132,0,14),BackgroundTransparency=1,Font=FONT_BODY,Text=subtitle,TextColor3=TEXT_DIM,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},header) end
	local function makeHeaderButton(btnName,glyph,glyphSize,xFromRight,onClick) local btn=create("TextButton",{Name=btnName,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(1,xFromRight,0.5,0),Size=UDim2.fromOffset(26,26),BackgroundColor3=WHITE,BackgroundTransparency=0.92,BorderSizePixel=0,Text=glyph,Font=FONT_BOLD,TextColor3=WHITE,TextSize=glyphSize,AutoButtonColor=false,ZIndex=5},header);round(UDim.new(1,0),btn);btn.MouseEnter:Connect(function() tween(btn,FAST,{BackgroundTransparency=0.86}) end);btn.MouseLeave:Connect(function() tween(btn,FAST,{BackgroundTransparency=0.92}) end);btn.MouseButton1Click:Connect(function() safeCall(onClick) end);return btn end
	makeHeaderButton("CloseBtn","X",12,-25,closeWindow);makeHeaderButton("MinimizeBtn","-",16,-55,function() setMinimized(not minimized) end)
	local draggingWin,dragStartPos,shellStartPos,movedWin=false,Vector2.zero,Vector2.zero,false
	local function beginDrag(inp) if draggingWin then return end;local t=inp.UserInputType;if t~=MOUSE1 and t~=TOUCH then return end;draggingWin=true;movedWin=false;dragStartPos=Vector2.new(inp.Position.X,inp.Position.Y);shellStartPos=Vector2.new(shell.AbsolutePosition.X+shell.AbsoluteSize.X*0.5,shell.AbsolutePosition.Y+shell.AbsoluteSize.Y*0.5);shell.Position=UDim2.fromOffset(shellStartPos.X,shellStartPos.Y) end
	bus:addDrag(function(inp) if not draggingWin then return end;local delta=Vector2.new(inp.Position.X,inp.Position.Y)-dragStartPos;if delta.Magnitude>2 then movedWin=true end;local target=shellStartPos+delta;shell.Position=UDim2.fromOffset(target.X,target.Y) end)
	bus:addRelease(function() if draggingWin then draggingWin=false;if not movedWin and minimized then setMinimized(false) end end end)
	headerDrag.InputBegan:Connect(beginDrag);dragBar.InputBegan:Connect(beginDrag)
	dragBar.MouseEnter:Connect(function() if not closing then tween(dragBar,FAST,{Size=UDim2.fromOffset(DRAG_W_HOVER,DRAG_H),BackgroundTransparency=DRAG_TRANS_HOVER}) end end)
	dragBar.MouseLeave:Connect(function() if not closing then tween(dragBar,FAST,{Size=UDim2.fromOffset(DRAG_W,DRAG_H),BackgroundTransparency=DRAG_TRANS}) end end)
	local tabStrip=create("Frame",{Name="TabStrip",Position=UDim2.new(0,0,0,HEADER_H),Size=UDim2.new(1,0,0,TAB_STRIP_H),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},window)
	local tabScroll=create("ScrollingFrame",{Name="Scroll",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.X,CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.X,ZIndex=3},tabStrip)
	create("UIPadding",{PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14),PaddingTop=UDim.new(0,TAB_PAD),PaddingBottom=UDim.new(0,TAB_PAD)},tabScroll)
	create("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,Padding=UDim.new(0,TAB_GAP),SortOrder=Enum.SortOrder.LayoutOrder},tabScroll)
	local content=create("Frame",{Name="Content",Position=UDim2.new(0,0,0,HEADER_H+TAB_STRIP_H),Size=UDim2.new(1,0,1,-(HEADER_H+TAB_STRIP_H+8)),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,ZIndex=2},window)
	local tabs,activeTab={},nil
	local function selectTab(tab) if not tab or activeTab==tab then return end;if activeTab then activeTab._deselect();activeTab._wrap.Visible=false end;activeTab=tab;tab._select();tab._wrap.Visible=true;tab._wrap.GroupTransparency=1;tween(tab._wrap,FADE,{GroupTransparency=0}) end
	ui={Object=shell,Window=window,Gui=gui,Tabs=tabs}
	function ui:Tab(o) return buildTab(bus,tabScroll,content,tabs,function(t) selectTab(t) end,function() return activeTab end,o) end
	function ui:SetTitle(txt) titleLabel.Text=tostring(txt or "") end;function ui:GetTitle() return titleLabel.Text end;function ui:Minimize() setMinimized(true) end;function ui:Restore() setMinimized(false) end;function ui:ToggleMinimize() setMinimized(not minimized) end;function ui:IsMinimized() return minimized end;function ui:Show() gui.Enabled=true end;function ui:Hide() gui.Enabled=false end;function ui:SetPosition(x,y) shell.Position=UDim2.fromOffset(tonumber(x) or 0,tonumber(y) or 0) end;function ui:Close() closeWindow() end
	function ui:Destroy() if destroyed then return end;destroyed=true;for i=1,#bus.conns do pcall(function() bus.conns[i]:Disconnect() end) end;bus.conns={};bus.releases={};bus.drags={};if gui.Parent then gui:Destroy() end;if singletonKey and _G[singletonKey]==ui then _G[singletonKey]=nil end end
	if singletonKey then _G[singletonKey]=ui end
	task.defer(function() if not destroyed then fadeTo(0,FADE) end end)
	return ui
end

-- ============================================================
-- 2. ELEMENTOS / COMPONENTES DE LA VENTANA (SIN MINIFICAR)
-- ============================================================

buildTab = function(bus, tabScroll, contentHost, tabs, onSelectTab, getActiveTab, tOpts)
	tOpts = tOpts or {}
	local order = #tabs + 1
	local name = tOpts.name or ("Apartado " .. order)

	-- Pildora redondeada por defecto de color negro solido ~2% claro (5, 5, 5)
	local pill = create("TextButton", {
		Name = "Tab",
		Size = UDim2.fromOffset(TAB_W, TAB_H),
		BackgroundColor3 = Color3.fromRGB(5, 5, 5),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		ClipsDescendants = true,
		ZIndex = 4,
	}, tabScroll)
	round(UDim.new(1, 0), pill)

	-- Contorno blanco suave por debajo y en las 2 esquinas inferiores con corte gradual
	local bottomRim = create("Frame", {
		Name = "BottomRim",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(0.76, 0, 0, 2),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, pill)
	round(UDim.new(1, 0), bottomRim)
	create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.22, 0.25),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.78, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, bottomRim)

	-- Esquina inferior izquierda con desvanecido suave hacia arriba
	local leftCornerRim = create("Frame", {
		Name = "LeftCornerRim",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.1, 0, 1, -1),
		Size = UDim2.fromOffset(2, 14),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, pill)
	round(UDim.new(1, 0), leftCornerRim)
	create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.65, 0.55),
			NumberSequenceKeypoint.new(1, 0.15),
		}),
	}, leftCornerRim)

	-- Esquina inferior derecha con desvanecido suave hacia arriba
	local rightCornerRim = create("Frame", {
		Name = "RightCornerRim",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(0.9, 0, 1, -1),
		Size = UDim2.fromOffset(2, 14),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, pill)
	round(UDim.new(1, 0), rightCornerRim)
	create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.65, 0.55),
			NumberSequenceKeypoint.new(1, 0.15),
		}),
	}, rightCornerRim)

	local icon = nil
	local iconIsImage = false
	if tOpts.icon then
		iconIsImage = true
		icon = create("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Image = tOpts.icon,
			ImageTransparency = 0.25,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		}, pill)
	else
		icon = create("TextLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Font = FONT_BOLD,
			Text = string.upper(string.sub(name, 1, 1)),
			TextColor3 = WHITE,
			TextTransparency = 0.25,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 5,
		}, pill)
	end

	local lbl = create("TextLabel", {
		Name = "Name",
		Position = UDim2.new(0, 6, 0, 26),
		Size = UDim2.new(1, -12, 0, 14),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextTransparency = 0.25,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
	}, pill)

	local wrap = create("CanvasGroup", {
		Name = "Page",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 0,
		Visible = false,
		ZIndex = 2,
	}, contentHost)

	local scroll = create("ScrollingFrame", {
		Name = "Scroll",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 2,
	}, wrap)

	create("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 16),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
	}, scroll)

	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
	}, scroll)

	local selected = false
	local function paint(hover)
		local bgColor = selected and Color3.fromRGB(10, 10, 10) or Color3.fromRGB(5, 5, 5)
		local txtTrans = selected and 0 or (hover and 0.12 or 0.28)
		local rimTrans = selected and 0 or (hover and 0.1 or 0.22)
		tween(pill, MED, { BackgroundColor3 = bgColor })
		tween(bottomRim, MED, { BackgroundTransparency = rimTrans })
		tween(leftCornerRim, MED, { BackgroundTransparency = rimTrans })
		tween(rightCornerRim, MED, { BackgroundTransparency = rimTrans })
		tween(lbl, MED, { TextTransparency = txtTrans })
		if iconIsImage then
			tween(icon, MED, { ImageTransparency = txtTrans })
		else
			tween(icon, MED, { TextTransparency = txtTrans })
		end
	end

	local tab = { Name = name, Object = pill }
	tab._pill = pill
	tab._wrap = wrap
	tab._select = function()
		selected = true
		paint(false)
	end
	tab._deselect = function()
		selected = false
		paint(false)
	end

	pill.MouseEnter:Connect(function() paint(true) end)
	pill.MouseLeave:Connect(function() paint(false) end)
	pill.MouseButton1Click:Connect(function()
		onSelectTab(tab)
	end)

	local nextOrder = 0
	local function takeOrder()
		nextOrder = nextOrder + 1
		return nextOrder
	end

	function tab:Part(o)
		return buildPart(bus, scroll, o, takeOrder())
	end
	function tab:Toggle(o)
		return buildToggle(bus, scroll, o, takeOrder())
	end
	function tab:Slider(o)
		return buildSlider(bus, scroll, o, takeOrder())
	end

	table.insert(tabs, tab)
	if not getActiveTab() then
		onSelectTab(tab)
	end
	return tab
end

buildPart = function(bus, parent, opts, order)
	opts = opts or {}
	local frame = create("Frame", {
		Name = "Part",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = order or 1,
		ZIndex = 2,
	}, parent)

	create("UIListLayout", {
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
	}, frame)

	if opts.name then
		local head = create("Frame", {
			Name = "PartTitle",
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = 0,
			ZIndex = 3,
		}, frame)

		create("TextLabel", {
			Name = "Text",
			Position = UDim2.new(0, 2, 0, 0),
			Size = UDim2.new(1, -2, 0, 15),
			BackgroundTransparency = 1,
			Font = FONT_BOLD,
			Text = opts.name,
			TextColor3 = WHITE,
			TextTransparency = 0.4,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 4,
		}, head)
	end

	local inner = 0
	local part = { Object = frame }
	function part:Toggle(o)
		inner = inner + 1
		return buildToggle(bus, frame, o, inner)
	end
	function part:Slider(o)
		inner = inner + 1
		return buildSlider(bus, frame, o, inner)
	end
	return part
end

buildToggle = function(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Toggle"
	local callback = opts.callback
	local value = (opts.default == true)

	local row = create("TextButton", {
		Name = "ToggleRow",
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Color3.fromRGB(24, 24, 24),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)
	round(10, row)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -84, 1, 0),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row)

	-- Boton del toggle: 25% de transparencia (0.25) en fondo y contorno, sin volverse invisible
	local switch = create("Frame", {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(52, 24),
		BackgroundColor3 = value and Color3.fromRGB(90, 90, 90) or Color3.fromRGB(36, 36, 36),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), switch)

	local outline = create("UIStroke", {
		Name = "Outline",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1.2,
		Transparency = 0.25,
	}, switch)

	local knobSize = 18
	local xOff, xOn = 12, 40
	local initX = value and xOn or xOff

	-- Sombra del circulo blanco
	local shadow = create("Frame", {
		Name = "KnobShadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, initX, 0.5, 2),
		Size = UDim2.fromOffset(knobSize + 2, knobSize + 2),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, switch)
	round(UDim.new(1, 0), shadow)
	attachShadow(shadow, 8, 0.35, UDim2.new(0, 0, 0, 2), BLACK)

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, initX, 0.5, 0),
		Size = UDim2.fromOffset(knobSize, knobSize),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, switch)
	round(UDim.new(1, 0), knob)

	local function setValue(v, fire)
		v = (v == true)
		local changed = (value ~= v)
		value = v
		local targetX = value and xOn or xOff

		tween(switch, FAST, {
			BackgroundColor3 = value and Color3.fromRGB(90, 90, 90) or Color3.fromRGB(36, 36, 36),
			BackgroundTransparency = 0.25,
		})
		tween(outline, FAST, { Transparency = 0.25 })
		tween(knob, FAST, { Position = UDim2.new(0, targetX, 0.5, 0) })
		tween(shadow, FAST, { Position = UDim2.new(0, targetX, 0.5, 2) })

		if changed and fire then
			safeCall(callback, value)
		end
		return value
	end

	row.MouseButton1Click:Connect(function()
		setValue(not value, true)
	end)

	local handle = { Object = row }
	function handle:Get() return value end
	function handle:Set(v, silent) return setValue(v == true, silent ~= true) end
	function handle:Toggle() return setValue(not value, true) end
	return handle
end

buildSlider = function(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Slider"
	local callback = opts.callback
	local minV = opts.min or 0
	local maxV = opts.max or 100
	if maxV < minV then minV, maxV = maxV, minV end

	local step = opts.step
	if step ~= nil and step <= 0 then step = nil end

	local value = opts.default or minV
	if value < minV then value = minV elseif value > maxV then value = maxV end

	local row = create("Frame", {
		Name = "SliderRow",
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = Color3.fromRGB(24, 24, 24),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)
	round(10, row)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -76, 0, 15),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row)

	local valueLabel = create("TextLabel", {
		Name = "Value",
		Position = UDim2.new(1, -66, 0, 6),
		Size = UDim2.new(0, 54, 0, 15),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = "0",
		TextColor3 = TEXT_DIM,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
	}, row)

	-- Barra sin glow: negra por defecto y con gradiente negro (izq) -> blanco (der) solo en el tramo avanzado por el boton
	local track = create("Frame", {
		Name = "Track",
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.new(0, 12, 1, -15),
		BackgroundColor3 = BLACK,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), track)

	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	round(UDim.new(1, 0), fill)

	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BLACK),
			ColorSequenceKeypoint.new(1, WHITE),
		}),
	}, fill)

	-- Boton igual al del toggle: circulo blanco con sombra
	local knobSize = 18
	local shadow = create("Frame", {
		Name = "KnobShadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 2),
		Size = UDim2.fromOffset(knobSize + 2, knobSize + 2),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, track)
	round(UDim.new(1, 0), shadow)
	attachShadow(shadow, 8, 0.35, UDim2.new(0, 0, 0, 2), BLACK)

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(knobSize, knobSize),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, track)
	round(UDim.new(1, 0), knob)

	local hit = create("TextButton", {
		Name = "Hit",
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.new(0, 0, 1, -22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)

	local dragging = false
	local knobTween, shadowTween, fillTween = nil, nil, nil

	local function formatValue(v)
		if opts.format then
			local ok, res = pcall(opts.format, v)
			if ok then return tostring(res) end
		end
		if step and step >= 1 then
			return string.format("%d", math.floor(v + 0.5))
		end
		local s = string.format("%.2f", v)
		if s:find(".", 1, true) then
			s = s:gsub("0+$", ""):gsub("%.$", "")
		end
		if s == "" or s == "-" then s = "0" end
		return s
	end

	local function render()
		local range = maxV - minV
		local pct = 0
		if range ~= 0 then
			pct = math.clamp((value - minV) / range, 0, 1)
		end
		local w = math.max(track.AbsoluteSize.X, 1)
		local xPos = pct * w

		if knobTween then pcall(function() knobTween:Cancel() end) end
		if shadowTween then pcall(function() shadowTween:Cancel() end) end
		if fillTween then pcall(function() fillTween:Cancel() end) end

		knobTween = tween(knob, SLIDE, { Position = UDim2.new(0, xPos, 0.5, 0) })
		shadowTween = tween(shadow, SLIDE, { Position = UDim2.new(0, xPos, 0.5, 2) })
		fillTween = tween(fill, SLIDE, { Size = UDim2.new(pct, 0, 1, 0) })
		valueLabel.Text = formatValue(value)
	end

	local function setValue(v, fire)
		if v < minV then v = minV elseif v > maxV then v = maxV end
		v = math.floor(v * 1e6 + 0.5) / 1e6
		local changed = (v ~= value)
		value = v
		render()
		if changed and fire then
			safeCall(callback, value)
		end
		return value
	end

	local function setFromInput(input)
		local w = track.AbsoluteSize.X
		if w <= 0 then return end
		local pct = math.clamp((input.Position.X - track.AbsolutePosition.X) / w, 0, 1)
		local v = minV + pct * (maxV - minV)
		if step then
			v = math.floor((v - minV) / step + 0.5) * step + minV
		end
		setValue(v, true)
	end

	bus:addRelease(function()
		dragging = false
	end)

	bus:addDrag(function(input)
		if dragging then
			setFromInput(input)
		end
	end)

	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= MOUSE1 and t ~= TOUCH then return end
		dragging = true
		setFromInput(input)
	end)

	task.defer(render)

	local handle = { Object = row }
	function handle:Get() return value end
	function handle:Set(v, silent) return setValue(tonumber(v) or value, silent ~= true) end
	return handle
end

return FlowLib
