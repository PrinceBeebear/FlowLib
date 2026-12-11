local FlowLib = {}
FlowLib.Version = "1.0.0"

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local TEXT_DIM = Color3.fromRGB(175, 175, 175)

local TAB_DEFAULT_BG = Color3.fromRGB(5, 5, 5)
local TAB_ACTIVE_BG = Color3.fromRGB(12, 12, 12)

local TOGGLE_TRANS = 0.25
local TOGGLE_OFF_BG = Color3.fromRGB(35, 35, 35)
local TOGGLE_ON_BG = Color3.fromRGB(90, 90, 90)
local CARD_BG = Color3.fromRGB(24, 24, 24)

local CORNER_WINDOW = 20
local HEADER_H = 44
local MIN_H = 50
local WIN_W = 470
local WIN_H = 400

local TAB_W, TAB_H = 84, 38
local TAB_GAP = 8
local TAB_STRIP_H = 46

local DRAG_W, DRAG_H = 72, 4
local DRAG_W_HOVER = 92
local DRAG_TRANS = 0.35
local DRAG_TRANS_HOVER = 0.1

local ROW_TOGGLE_H = 38
local TOGGLE_W, TOGGLE_H = 52, 24
local KNOB_SIZE = 18
local KNOB_X_OFF = 12
local KNOB_X_ON = 40

local ROW_SLIDER_H = 48
local SLIDER_TRACK_H = 6

local BG_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 26, 26)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(19, 19, 19)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 12, 12)),
})

local FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RESIZE = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local SLIDE = TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

local MOUSE1 = Enum.UserInputType.MouseButton1
local TOUCH = Enum.UserInputType.Touch
local MOVE = Enum.UserInputType.MouseMovement

local FONT_BODY = Enum.Font.Gotham
do
	local ok, f = pcall(function() return Enum.Font.BuilderSans end)
	if ok and f then FONT_BODY = f end
end
local FONT_BOLD = Enum.Font.GothamBold
do
	local ok, f = pcall(function() return Enum.Font.BuilderSansBold end)
	if ok and f then FONT_BOLD = f end
end

local function create(className, props, parent)
	local obj = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			obj[k] = v
		end
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

local function round(radius, parent)
	local r = type(radius) == "number" and UDim.new(0, radius) or radius
	return create("UICorner", { CornerRadius = r }, parent)
end

local function tween(obj, info, props)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local function attachShadow(obj, blur, transparency, offset, color)
	local sh = nil
	pcall(function()
		local s = Instance.new("UIShadow")
		s.BlurRadius = UDim.new(0, blur or 6)
		s.Color = color or BLACK
		s.Transparency = transparency or 0.45
		s.Offset = offset or UDim2.new(0, 0, 0, 2)
		pcall(function() s.ShowBehindParent = false end)
		s.Parent = obj
		sh = s
	end)
	return sh
end

local function createKnobWithShadow(parent, sizePx, xPos, zBase)
	local shadow = create("Frame", {
		Name = "KnobShadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, xPos, 0.5, 2),
		Size = UDim2.fromOffset(sizePx, sizePx),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		ZIndex = zBase,
	}, parent)
	round(UDim.new(1, 0), shadow)
	attachShadow(shadow, 6, 0.45, UDim2.new(0, 0, 0, 2), BLACK)

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, xPos, 0.5, 0),
		Size = UDim2.fromOffset(sizePx, sizePx),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = zBase + 1,
	}, parent)
	round(UDim.new(1, 0), knob)

	return knob, shadow
end

------------------------------------------------------------
-- 1. INTERFAZ DE LA VENTANA
------------------------------------------------------------
function FlowLib:Create(opts)
	opts = opts or {}
	local title = opts.title or "Flow"
	local subtitle = opts.subtitle
	local width = tonumber(opts.width) or WIN_W
	local height = tonumber(opts.height) or WIN_H
	local singletonKey = opts.singleton
	if singletonKey == nil then singletonKey = "FlowLib" end

	if singletonKey then
		local prev = _G[singletonKey]
		if type(prev) == "table" and type(prev.Destroy) == "function" then
			pcall(function() prev:Destroy() end)
		end
		_G[singletonKey] = nil
	end

	local bus = { conns = {}, releases = {}, drags = {} }
	function bus:addRelease(fn) table.insert(self.releases, fn) end
	function bus:addDrag(fn) table.insert(self.drags, fn) end
	function bus:track(conn) table.insert(self.conns, conn); return conn end

	bus:track(UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == MOUSE1 or t == TOUCH then
			for i = 1, #bus.releases do
				pcall(bus.releases[i])
			end
		end
	end))

	bus:track(UserInputService.InputChanged:Connect(function(input)
		local t = input.UserInputType
		if t == MOVE or t == TOUCH then
			for i = 1, #bus.drags do
				pcall(bus.drags[i], input)
			end
		end
	end))

	local guiParent = nil
	pcall(function() guiParent = gethui() end)
	if not guiParent then
		pcall(function() guiParent = game:GetService("CoreGui") end)
	end
	if not guiParent then
		pcall(function()
			local lp = game:GetService("Players").LocalPlayer
			if lp then guiParent = lp:WaitForChild("PlayerGui", 5) end
		end)
	end

	local gui = create("ScreenGui", {
		Name = "FlowLib",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = tonumber(opts.displayOrder) or 9999,
	}, guiParent)

	local shell = create("Frame", {
		Name = "Shell",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, tonumber(opts.x) or 0, 0.5, tonumber(opts.y) or 0),
		Size = UDim2.fromOffset(width, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Active = true,
		ZIndex = 1,
	}, gui)

	local base = create("Frame", {
		Name = "Base",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, shell)
	round(CORNER_WINDOW, base)
	create("UIGradient", {
		Rotation = 90,
		Color = BG_GRADIENT,
	}, base)

	-- Contorno solo abajo de la ventana
	local bottomOutline = create("Frame", {
		Name = "BottomOutline",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, -24, 0, 2),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, shell)
	round(UDim.new(1, 0), bottomOutline)

	-- Barra externa arriba afuera de la ventana: menos alta y se ensancha un poco al hover
	local dragBar = create("TextButton", {
		Name = "DragBar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, -10),
		Size = UDim2.fromOffset(DRAG_W, DRAG_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = DRAG_TRANS,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 6,
	}, shell)
	round(UDim.new(1, 0), dragBar)

	local window = create("CanvasGroup", {
		Name = "Window",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		GroupTransparency = 1,
		ZIndex = 2,
	}, shell)
	round(CORNER_WINDOW, window)

	local closing = false
	local destroyed = false
	local minimized = false
	local ui = nil

	local function fadeTo(a, info, cb)
		tween(window, info, { GroupTransparency = a })
		tween(base, info, { BackgroundTransparency = a })
		tween(bottomOutline, info, { BackgroundTransparency = math.clamp(0.25 + a * 0.75, 0, 1) })
		tween(dragBar, info, { BackgroundTransparency = math.clamp(DRAG_TRANS + a * 0.65, 0, 1) })
		if cb then
			task.delay(info.Time, cb)
		end
	end

	local function setMinimized(m)
		if closing or destroyed or minimized == m then return end
		minimized = m
		tween(shell, RESIZE, { Size = UDim2.fromOffset(width, minimized and MIN_H or height) })
	end

	local function closeWindow()
		if closing or destroyed then return end
		closing = true
		if type(opts.onClose) == "function" then
			pcall(opts.onClose)
		end
		fadeTo(1, FADE, function()
			if ui then ui:Destroy() end
		end)
	end

	-- Cabecera
	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, window)

	local headerDrag = create("TextButton", {
		Name = "HeaderDrag",
		Size = UDim2.new(1, -100, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	}, header)

	local titleLabel = create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(16, subtitle and 6 or 12),
		Size = UDim2.new(1, -120, 0, subtitle and 16 or 20),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = title,
		TextColor3 = WHITE,
		TextSize = subtitle and 14 or 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
	}, header)

	if subtitle then
		create("TextLabel", {
			Name = "Subtitle",
			Position = UDim2.fromOffset(16, 23),
			Size = UDim2.new(1, -120, 0, 14),
			BackgroundTransparency = 1,
			Font = FONT_BODY,
			Text = subtitle,
			TextColor3 = TEXT_DIM,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 4,
		}, header)
	end

	local function makeHeaderButton(btnName, glyph, glyphSize, xFromRight, onClick)
		local btn = create("TextButton", {
			Name = btnName,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, xFromRight, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.92,
			BorderSizePixel = 0,
			Text = glyph,
			Font = FONT_BOLD,
			TextColor3 = WHITE,
			TextSize = glyphSize,
			AutoButtonColor = false,
			ZIndex = 5,
		}, header)
		round(UDim.new(1, 0), btn)
		btn.MouseButton1Click:Connect(function()
			pcall(onClick)
		end)
		return btn
	end

	makeHeaderButton("CloseBtn", "X", 12, -24, closeWindow)
	makeHeaderButton("MinimizeBtn", "-", 16, -54, function()
		setMinimized(not minimized)
	end)

	-- Arrastre sin salto hacia arriba
	local draggingWindow = false
	local dragOffset = Vector2.zero

	local function beginDrag(input)
		if draggingWindow then return end
		local t = input.UserInputType
		if t ~= MOUSE1 and t ~= TOUCH then return end
		draggingWindow = true
		local abs = shell.AbsolutePosition
		local asz = shell.AbsoluteSize
		local center = Vector2.new(abs.X + asz.X * 0.5, abs.Y + asz.Y * 0.5)
		shell.Position = UDim2.fromOffset(center.X, center.Y)
		dragOffset = Vector2.new(input.Position.X, input.Position.Y) - center
	end

	bus:addDrag(function(input)
		if not draggingWindow then return end
		local target = Vector2.new(input.Position.X, input.Position.Y) - dragOffset
		shell.Position = UDim2.fromOffset(target.X, target.Y)
	end)

	bus:addRelease(function()
		draggingWindow = false
	end)

	headerDrag.InputBegan:Connect(beginDrag)
	dragBar.InputBegan:Connect(beginDrag)

	dragBar.MouseEnter:Connect(function()
		tween(dragBar, FAST, {
			Size = UDim2.fromOffset(DRAG_W_HOVER, DRAG_H),
			BackgroundTransparency = DRAG_TRANS_HOVER,
		})
	end)
	dragBar.MouseLeave:Connect(function()
		tween(dragBar, FAST, {
			Size = UDim2.fromOffset(DRAG_W, DRAG_H),
			BackgroundTransparency = DRAG_TRANS,
		})
	end)

	local tabStrip = create("Frame", {
		Name = "TabStrip",
		Position = UDim2.fromOffset(14, HEADER_H + 2),
		Size = UDim2.new(1, -28, 0, TAB_STRIP_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, window)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, TAB_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabStrip)

	local contentArea = create("ScrollingFrame", {
		Name = "ContentArea",
		Position = UDim2.fromOffset(14, HEADER_H + TAB_STRIP_H + 8),
		Size = UDim2.new(1, -28, 1, -(HEADER_H + TAB_STRIP_H + 16)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 3,
	}, window)
	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, contentArea)

------------------------------------------------------------
-- 2. ELEMENTOS DE LA VENTANA
------------------------------------------------------------
	local tabs = {}
	local activeTab = nil

	local function buildPart(parent, opts, order)
		opts = opts or {}
		local partFrame = create("Frame", {
			Name = "Part",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = order or 1,
			ZIndex = 3,
		}, parent)
		create("UIListLayout", {
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, partFrame)

		if opts.name then
			create("TextLabel", {
				Name = "PartTitle",
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				Font = FONT_BOLD,
				Text = opts.name,
				TextColor3 = WHITE,
				TextTransparency = 0.35,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 0,
				ZIndex = 4,
			}, partFrame)
		end

		local inner = 0
		local partHandle = { Object = partFrame }
		function partHandle:Toggle(o)
			inner = inner + 1
			return FlowLib.CreateToggle(bus, partFrame, o, inner)
		end
		function partHandle:Slider(o)
			inner = inner + 1
			return FlowLib.CreateSlider(bus, partFrame, o, inner)
		end
		return partHandle
	end

	local function selectTab(tabObj)
		if activeTab == tabObj then return end
		activeTab = tabObj
		for _, t in ipairs(tabs) do
			local sel = (t == tabObj)
			t.Page.Visible = sel
			tween(t.Object, FAST, {
				BackgroundColor3 = sel and TAB_ACTIVE_BG or TAB_DEFAULT_BG,
				TextColor3 = sel and WHITE or TEXT_DIM,
			})
		end
	end

	ui = {
		Gui = gui,
		Object = shell,
		Window = window,
		TabBar = tabStrip,
		ContentArea = contentArea,
		OuterBar = dragBar,
		Tabs = tabs,
	}

	function ui:Tab(tOpts)
		tOpts = tOpts or {}
		local order = #tabs + 1
		local tName = tOpts.name or ("Apartado " .. order)

		local btn = FlowLib.CreateTabButton(tabStrip, tName, function()
			selectTab(tabs[order])
		end)
		btn.LayoutOrder = order

		local page = create("Frame", {
			Name = tName .. "_Page",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
			LayoutOrder = order,
			ZIndex = 3,
		}, contentArea)
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, page)

		local nextOrder = 0
		local function takeOrder()
			nextOrder = nextOrder + 1
			return nextOrder
		end

		local tabHandle = {
			Name = tName,
			Object = btn,
			Page = page,
		}
		function tabHandle:Part(o) return buildPart(page, o, takeOrder()) end
		function tabHandle:Toggle(o) return FlowLib.CreateToggle(bus, page, o, takeOrder()) end
		function tabHandle:Slider(o) return FlowLib.CreateSlider(bus, page, o, takeOrder()) end

		table.insert(tabs, tabHandle)
		if #tabs == 1 then
			selectTab(tabHandle)
		end
		return tabHandle
	end

	function ui:SetTitle(txt) titleLabel.Text = tostring(txt or "") end
	function ui:GetTitle() return titleLabel.Text end
	function ui:Minimize() setMinimized(true) end
	function ui:Restore() setMinimized(false) end
	function ui:ToggleMinimize() setMinimized(not minimized) end
	function ui:IsMinimized() return minimized end
	function ui:Show() gui.Enabled = true end
	function ui:Hide() gui.Enabled = false end
	function ui:SetPosition(x, y) shell.Position = UDim2.fromOffset(tonumber(x) or 0, tonumber(y) or 0) end
	function ui:Close() closeWindow() end
	function ui:Destroy()
		if destroyed then return end
		destroyed = true
		for i = 1, #bus.conns do
			pcall(function() bus.conns[i]:Disconnect() end)
		end
		bus.conns = {}
		bus.releases = {}
		bus.drags = {}
		if singletonKey and _G[singletonKey] == ui then
			_G[singletonKey] = nil
		end
		pcall(function() gui:Destroy() end)
	end

	if singletonKey then _G[singletonKey] = ui end

	task.defer(function()
		if not destroyed then
			fadeTo(0, FADE)
		end
	end)

	return ui
end

-- Boton de apartado: negro solido ~2% claro + contorno blanco abajo y en sus 2 esquinas inferiores
function FlowLib.CreateTabButton(parent, text, onClick)
	local btn = create("TextButton", {
		Name = "TabButton",
		Size = UDim2.fromOffset(TAB_W, TAB_H),
		BackgroundColor3 = TAB_DEFAULT_BG,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Font = FONT_BOLD,
		Text = text or "Tab",
		TextColor3 = TEXT_DIM,
		TextSize = 12,
		AutoButtonColor = false,
		ClipsDescendants = true,
		ZIndex = 4,
	}, parent)
	round(6, btn)

	-- Contorno blanco por debajo
	create("Frame", {
		Name = "BottomLine",
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, btn)

	-- Contorno en las 2 esquinas inferiores
	create("Frame", {
		Name = "BottomLeftCorner",
		Position = UDim2.new(0, 0, 1, -8),
		Size = UDim2.fromOffset(2, 8),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, btn)

	create("Frame", {
		Name = "BottomRightCorner",
		Position = UDim2.new(1, -2, 1, -8),
		Size = UDim2.fromOffset(2, 8),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, btn)

	btn.MouseButton1Click:Connect(function()
		if type(onClick) == "function" then
			pcall(onClick)
		end
	end)

	return btn
end

-- Toggle: circulo blanco con sombra + 25% transparencia en fondo y contorno
function FlowLib.CreateToggle(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Toggle"
	local callback = opts.callback
	local value = (opts.default == true)

	local row = create("TextButton", {
		Name = "ToggleRow",
		Size = UDim2.new(1, 0, 0, ROW_TOGGLE_H),
		BackgroundColor3 = CARD_BG,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)
	round(8, row)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -76, 1, 0),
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

	local switch = create("Frame", {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(TOGGLE_W, TOGGLE_H),
		BackgroundColor3 = value and TOGGLE_ON_BG or TOGGLE_OFF_BG,
		BackgroundTransparency = TOGGLE_TRANS,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), switch)

	create("UIStroke", {
		Name = "Outline",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1.2,
		Transparency = TOGGLE_TRANS,
	}, switch)

	local knob, shadow = createKnobWithShadow(switch, KNOB_SIZE, value and KNOB_X_ON or KNOB_X_OFF, 5)

	local function setValue(v, fire)
		v = (v == true)
		local changed = (value ~= v)
		value = v
		local targetX = value and KNOB_X_ON or KNOB_X_OFF

		tween(switch, FAST, {
			BackgroundColor3 = value and TOGGLE_ON_BG or TOGGLE_OFF_BG,
			BackgroundTransparency = TOGGLE_TRANS,
		})
		tween(knob, FAST, { Position = UDim2.new(0, targetX, 0.5, 0) })
		tween(shadow, FAST, { Position = UDim2.new(0, targetX, 0.5, 2) })

		if changed and fire and type(callback) == "function" then
			pcall(callback, value)
		end
		return value
	end

	row.MouseButton1Click:Connect(function()
		setValue(not value, true)
	end)

	local handle = { Object = row }
	function handle:Get() return value end
	function handle:Set(v, silent) return setValue(v, silent ~= true) end
	function handle:Toggle() return setValue(not value, true) end
	return handle
end

-- Slider: boton igual al toggle, sin glow, gradiente negro (izq) -> blanco (der) controlado por el boton
function FlowLib.CreateSlider(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Slider"
	local callback = opts.callback
	local minV = tonumber(opts.min) or 0
	local maxV = tonumber(opts.max) or 100
	if maxV < minV then minV, maxV = maxV, minV end

	local step = tonumber(opts.step)
	if step ~= nil and step <= 0 then step = nil end

	local value = tonumber(opts.default) or minV
	if value < minV then value = minV elseif value > maxV then value = maxV end

	local row = create("Frame", {
		Name = "SliderRow",
		Size = UDim2.new(1, 0, 0, ROW_SLIDER_H),
		BackgroundColor3 = CARD_BG,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)
	round(8, row)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -72, 0, 16),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
	}, row)

	local valueLabel = create("TextLabel", {
		Name = "Value",
		Position = UDim2.new(1, -64, 0, 6),
		Size = UDim2.new(0, 52, 0, 16),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = "0",
		TextColor3 = TEXT_DIM,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
	}, row)

	-- Pista negra sin glow
	local track = create("Frame", {
		Name = "Track",
		Size = UDim2.new(1, -24, 0, SLIDER_TRACK_H),
		Position = UDim2.new(0, 12, 1, -15),
		BackgroundColor3 = BLACK,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), track)

	-- Relleno con gradiente negro -> blanco que solo avanza con el boton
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

	local knob, shadow = createKnobWithShadow(track, KNOB_SIZE, 0, 6)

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

	local function formatValue(v)
		if type(opts.format) == "function" then
			local ok, res = pcall(opts.format, v)
			if ok and res ~= nil then return tostring(res) end
		end
		if step and step >= 1 then
			return string.format("%d", math.floor(v + 0.5))
		end
		local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
		if s == "" or s == "-" then return "0" end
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

		tween(fill, SLIDE, { Size = UDim2.new(pct, 0, 1, 0) })
		tween(knob, SLIDE, { Position = UDim2.new(0, xPos, 0.5, 0) })
		tween(shadow, SLIDE, { Position = UDim2.new(0, xPos, 0.5, 2) })
		valueLabel.Text = formatValue(value)
	end

	local function setValue(v, fire)
		v = math.clamp(tonumber(v) or minV, minV, maxV)
		v = math.floor(v * 1e6 + 0.5) / 1e6
		local changed = (v ~= value)
		value = v
		render()
		if changed and fire and type(callback) == "function" then
			pcall(callback, value)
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

	if bus and bus.addRelease then
		bus:addRelease(function() dragging = false end)
	end
	if bus and bus.addDrag then
		bus:addDrag(function(input)
			if dragging then setFromInput(input) end
		end)
	end

	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= MOUSE1 and t ~= TOUCH then return end
		dragging = true
		setFromInput(input)
	end)

	task.defer(render)

	local handle = { Object = row }
	function handle:Get() return value end
	function handle:Set(v, silent) return setValue(v, silent ~= true) end
	return handle
end

return FlowLib
