--[[
============================================================
 FlowLib Nueva · v1.0.0
============================================================
 Libreria de interfaz estilo "Liquid Glass": ventana negra
 solida, luz estatica inferior (dispara hacia arriba), sombra
 con BlurRadius (capa negra solida), apartados en pildora,
 toggle iOS 27 y slider con relleno blanco que sigue al boton.

 Organizacion del archivo (por partes):

   PARTE 0 · Paleta, tipografia y constantes
   PARTE 1 · Helpers de creacion (Create, Round, Hairline,
             Blur/Sombra, Luz inferior, Burbuja, Tween)
   PARTE 2 · Ventana (FlowLib:Create): barra de arrastre,
             cabecera (titulo / cerrar / minimizar), sombra,
             luz y apartados
   PARTE 3 · Partes (grupos de elementos)
   PARTE 4 · Elemento · Toggle (iOS 27)
   PARTE 5 · Elemento · Slider
   PARTE 6 · API publica

 La API es NUEVA (no compatible con LIBB.lua).
 Codigo Lua 5.1 / Luau: sin sintaxis exclusiva de Luau.
============================================================
--]]

local FlowLib = {}
FlowLib.Version = "1.0.0"

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

------------------------------------------------------------
-- PARTE 0 · Paleta, tipografia y constantes
------------------------------------------------------------
-- Negro solido y blanco "plateado pero elegido": blanco puro.
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local TEXT_DIM = Color3.fromRGB(178, 178, 186)

-- Tipografia: BuilderSans si existe (estilo Roblox actual), si no Gotham.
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

-- Geometria de la ventana
local CORNER_WINDOW = 12      -- redondeo "solo un poco"
local HEADER_H = 44           -- alto de la cabecera
local MIN_H = 50              -- alto con la ventana minimizada
local WIN_W = 470
local WIN_H = 400
local LIGHT_H = 140           -- alto del haz de luz inferior

-- Apartados (pildoras horizontales: adhesivo arriba, nombre abajo)
local TAB_W, TAB_H = 80, 46
local TAB_GAP = 8
local TAB_PAD = 8
local TAB_STRIP_H = TAB_H + TAB_PAD * 2

-- Barra de arrastre inferior (estilo iOS 27)
local DRAG_W, DRAG_H = 92, 5
local DRAG_W_HOVER, DRAG_H_HOVER = 110, 7
local DRAG_TRANS = 0.86        -- por defecto: blanco con transparencia alta
local DRAG_TRANS_HOVER = 0.5   -- al pasarle el cursor: menos transparente

-- Toggle iOS 27
local ROW_TOGGLE_H = 46
local TOGGLE_W, TOGGLE_H = 54, 30
local TOGGLE_KNOB_W, TOGGLE_KNOB_H = 26, 24          -- un poco ancho
local TOGGLE_KNOB_PRESS_W = 29                        -- crece al presionar
local TOGGLE_KNOB_PRESS_H = 27
local TOGGLE_PAD = 4
local KNOB_X_OFF = TOGGLE_PAD + TOGGLE_KNOB_W * 0.5            -- 17
local KNOB_X_ON = TOGGLE_W - TOGGLE_PAD - TOGGLE_KNOB_W * 0.5  -- 37
local TRACK_OFF = 0.72   -- pista visible (apagado)
local TRACK_ON = 0.9     -- "liquid glass": casi invisible (encendido)

-- Slider
local ROW_SLIDER_H = 58
local SLIDER_TRACK_H = 8
local SLIDER_KNOB_W, SLIDER_KNOB_H = 18, 16
local SLIDER_KNOB_PRESS_W, SLIDER_KNOB_PRESS_H = 22, 20

-- Animaciones (Quart: estilo Apple/iOS)
local FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local MED = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RESIZE = TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local MOUSE1 = Enum.UserInputType.MouseButton1
local TOUCH = Enum.UserInputType.Touch
local MOVE = Enum.UserInputType.MouseMovement

-- Ejecuta un callback de usuario sin dejar que rompa la LIB.
local function safeCall(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[FlowLib] error en callback: " .. tostring(err))
	end
end

------------------------------------------------------------
-- PARTE 1 · Helpers de creacion
------------------------------------------------------------
-- create("Frame", { Prop = valor }, parent)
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

-- Esquina redondeada: acepta numero (px) o UDim (pildora = UDim.new(1,0)).
local function round(radius, parent)
	local r = radius
	if type(radius) == "number" then
		r = UDim.new(0, radius)
	end
	return create("UICorner", { CornerRadius = r }, parent)
end

-- Contorno fino (hairline) blanco.
local function hairline(parent, transparency, thickness)
	return create("UIStroke", {
		Name = "Hairline",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = thickness or 1,
		Transparency = transparency or 0.9,
	}, parent)
end

-- Animacion rapida. Devuelve el Tween ya en marcha.
local function tween(obj, info, props)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

-- Blur radius sobre el propio objeto (perillas): capa negra solida
-- con UIShadow. Si el executor no lo tiene, devuelve nil (sin errores).
local function attachBlur(obj, blur, transparency, offset, color)
	local sh = nil
	local ok = pcall(function()
		local s = Instance.new("UIShadow")
		s.BlurRadius = UDim.new(0, blur)
		s.Color = color or BLACK
		s.Transparency = transparency or 0.5
		s.Offset = offset or UDim2.new(0, 0, 0, 2)
		pcall(function() s.ShowBehindParent = false end)
		s.Parent = obj
		sh = s
	end)
	if ok then
		return sh
	end
	return nil
end

-- Sombra de la ventana: capa negra solida + UIShadow(BlurRadius).
-- Si UIShadow no existe, usa capas escalonadas (mismo efecto, sin error).
-- Devuelve: setAlpha(alpha) y la lista de fades (0 = visible, 1 = oculto).
local function addShadow(holder, opts)
	opts = opts or {}
	local blur = opts.blur or 34
	local transp = opts.transparency or 0.18
	local offset = opts.offset or UDim2.new(0, 0, 0, 10)
	local radius = opts.radius or CORNER_WINDOW
	local offsetY = 0
	if offset then
		offsetY = offset.Y.Offset
	end
	local fades = {}

	local source = create("Frame", {
		Name = "ShadowSource",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, offsetY),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, holder)
	round(radius + 2, source)

	local sh = nil
	local ok = pcall(function()
		local s = Instance.new("UIShadow")
		s.BlurRadius = UDim.new(0, blur)
		s.Color = BLACK
		s.Transparency = transp
		s.Offset = offset
		pcall(function() s.ShowBehindParent = true end)
		s.Parent = source
		sh = s
	end)

	if ok and sh then
		table.insert(fades, { obj = source, prop = "BackgroundTransparency", base = 0 })
		table.insert(fades, { obj = sh, prop = "Transparency", base = transp })
	else
		-- Respaldo: capas negras escalonadas (simulan el desenfoque).
		source.BackgroundTransparency = 1
		table.insert(fades, { obj = source, prop = "BackgroundTransparency", base = 1 })
		local specs = { { 18, 0.55 }, { 36, 0.72 }, { 56, 0.84 } }
		for i = 1, #specs do
			local grow = specs[i][1]
			local base = specs[i][2]
			local layer = create("Frame", {
				Name = "ShadowLayer" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, offsetY),
				Size = UDim2.new(1, grow, 1, grow),
				BackgroundColor3 = BLACK,
				BackgroundTransparency = base,
				BorderSizePixel = 0,
				ZIndex = 0,
			}, holder)
			round(radius + grow * 0.5, layer)
			table.insert(fades, { obj = layer, prop = "BackgroundTransparency", base = base })
		end
	end

	local function setAlpha(alpha)
		for i = 1, #fades do
			local e = fades[i]
			e.obj[e.prop] = 1 - (1 - e.base) * alpha
		end
	end

	return setAlpha, fades
end

-- Luz estatica DENTRO de la ventana, abajo, disparando hacia arriba.
-- Igual que la de FlowV2 (BottomToTopWindowLight) pero sin salirse:
-- mascara horizontal suave + haz blanco vertical. No se anima.
local function addWindowLight(window)
	local wrap = create("CanvasGroup", {
		Name = "WindowLight",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, 60, 0, LIGHT_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 1,
		GroupTransparency = 0,
	}, window)
	-- mascara horizontal: transparente en los bordes, solida al centro
	create("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.18, 0.3),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.82, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, wrap)
	local beam = create("Frame", {
		Name = "Beam",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, wrap)
	-- el haz nace en el borde inferior y se desvanece hacia arriba
	create("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.58),
			NumberSequenceKeypoint.new(0.3, 0.8),
			NumberSequenceKeypoint.new(0.62, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, beam)
	return wrap
end

-- Animacion de "burbuja": circulo blanco que crece y se desvanece.
-- El padre debe tener ClipsDescendants = true para contenerla.
local function bubble(parent, x, y, size, opts)
	opts = opts or {}
	local b = create("Frame", {
		Name = "Bubble",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = opts.color or WHITE,
		BackgroundTransparency = opts.transparency or 0.55,
		BorderSizePixel = 0,
		ZIndex = opts.zIndex or 30,
	}, parent)
	round(UDim.new(1, 0), b)
	local target = opts.target or 64
	local info = TweenInfo.new(opts.duration or 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local tw = TweenService:Create(b, info, {
		Size = UDim2.fromOffset(target, target),
		BackgroundTransparency = 1,
	})
	tw.Completed:Connect(function()
		if b.Parent then
			b:Destroy()
		end
	end)
	tw:Play()
	return b
end

-- Constructores de elementos: se declaran aqui y se asignan despues,
-- para que la PARTE 2 (ventana) pueda usarlos dentro de FlowLib:Create.
local buildPart, buildToggle, buildSlider

------------------------------------------------------------
-- PARTE 3 · Partes (grupos de elementos)
------------------------------------------------------------
-- Una "parte" agrupa elementos bajo un titulo con hairline.
-- Es la unidad con la que se organiza la ventana:
--   local parte = tab:Part({ name = "Ajustes" })
--   parte:Toggle({ ... }) / parte:Slider({ ... })
local function makePart(bus, parent, opts, order)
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
			Size = UDim2.new(1, 0, 0, 21),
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
			TextTransparency = 0.45,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 4,
		}, head)
		-- hairline debajo del titulo
		create("Frame", {
			Name = "Line",
			Position = UDim2.new(0, 0, 1, -1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.94,
			BorderSizePixel = 0,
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

------------------------------------------------------------
-- PARTE 4 · Elemento · Toggle (estilo iOS 27 / Liquid Glass)
------------------------------------------------------------
-- Pista ancha; la perilla es un circulo un poco ancho con
-- BlurRadius. Al presionar la perilla crece un poco (para que
-- su sombra no se vea mal) y la pista pasa a "cristal liquido"
-- (mas transparente). Burbuja de animacion al pasar el cursor.
local function makeToggle(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Toggle"
	local callback = opts.callback
	local value = (opts.default == true)

	local row = create("TextButton", {
		Name = "ToggleRow",
		Size = UDim2.new(1, 0, 0, ROW_TOGGLE_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.96,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order or 1,
		ZIndex = 3,
		ClipsDescendants = true,
	}, parent)
	round(10, row)
	local rowStroke = hairline(row, 0.93)

	local label = create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -(14 + 8 + TOGGLE_W + 14), 1, 0),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row)

	local track = create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(TOGGLE_W, TOGGLE_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = value and TRACK_ON or TRACK_OFF,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), track)

	-- borde de cristal: solo se ve encendido (liquid glass)
	local glassStroke = create("UIStroke", {
		Name = "GlassRim",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1.2,
		Transparency = value and 0.5 or 1,
	}, track)

	-- perilla (circulo un poco ancho) con BlurRadius
	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(value and KNOB_X_ON or KNOB_X_OFF, TOGGLE_H * 0.5),
		Size = UDim2.fromOffset(TOGGLE_KNOB_W, TOGGLE_KNOB_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	round(UDim.new(1, 0), knob)

	local knobBlur = attachBlur(knob, 8, 0.55, UDim2.new(0, 0, 0, 2), BLACK)
	local knobHalo = nil
	if not knobBlur then
		-- respaldo si el executor no tiene UIShadow
		knobHalo = create("Frame", {
			Name = "KnobHalo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = knob.Position,
			Size = UDim2.fromOffset(TOGGLE_KNOB_W + 6, TOGGLE_KNOB_H + 6),
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, track)
		round(UDim.new(1, 0), knobHalo)
	end

	local pressing = false
	local hovering = false

	local function trackTransparency()
		local base = value and TRACK_ON or TRACK_OFF
		if hovering then
			base = base - 0.04
		end
		if pressing then
			base = base - 0.05
		end
		if base < 0.5 then
			base = 0.5
		end
		return base
	end

	local function paint(silent)
		tween(track, FAST, { BackgroundTransparency = trackTransparency() })
		tween(glassStroke, FAST, { Transparency = value and 0.5 or 1 })
		local cx = value and KNOB_X_ON or KNOB_X_OFF
		local pos = UDim2.fromOffset(cx, TOGGLE_H * 0.5)
		tween(knob, FAST, { Position = pos })
		if knobHalo then
			tween(knobHalo, FAST, { Position = pos })
		end
		if knobBlur then
			tween(knobBlur, FAST, {
				Color = value and WHITE or BLACK,
				Transparency = value and 0.72 or 0.55,
			})
		end
		if not silent then
			safeCall(callback, value)
		end
	end

	local function setPressing(down)
		if pressing == down then
			return
		end
		pressing = down
		local w = down and TOGGLE_KNOB_PRESS_W or TOGGLE_KNOB_W
		local h = down and TOGGLE_KNOB_PRESS_H or TOGGLE_KNOB_H
		tween(knob, FAST, { Size = UDim2.fromOffset(w, h) })
		if knobHalo then
			tween(knobHalo, FAST, { Size = UDim2.fromOffset(w + 6, h + 6) })
		end
		tween(track, FAST, { BackgroundTransparency = trackTransparency() })
	end
	bus:addRelease(function()
		setPressing(false)
	end)

	row.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= MOUSE1 and t ~= TOUCH then
			return
		end
		setPressing(true)
		value = not value
		paint(false)
		-- burbuja en el punto de contacto
		local rx = input.Position.X - row.AbsolutePosition.X
		bubble(row, rx, ROW_TOGGLE_H * 0.5, 10, { target = 46, duration = 0.45 })
	end)

	row.MouseEnter:Connect(function()
		hovering = true
		tween(track, MED, { BackgroundTransparency = trackTransparency() })
		-- centro de la perilla respecto a la fila (para la burbuja)
		local rx = row.AbsoluteSize.X - 14 - TOGGLE_W + (value and KNOB_X_ON or KNOB_X_OFF)
		bubble(row, rx, ROW_TOGGLE_H * 0.5, 8, { target = 40, duration = 0.55, transparency = 0.65 })
	end)
	row.MouseLeave:Connect(function()
		hovering = false
		tween(track, MED, { BackgroundTransparency = trackTransparency() })
	end)

	-- hover en la fila: el contorno respira un poco
	row.MouseEnter:Connect(function()
		tween(rowStroke, MED, { Transparency = 0.86 })
	end)
	row.MouseLeave:Connect(function()
		tween(rowStroke, MED, { Transparency = 0.93 })
	end)

	local handle = { Object = row }
	function handle:Get()
		return value
	end
	function handle:Set(v, silent)
		local nv = (v == true)
		if nv == value then
			return value
		end
		value = nv
		paint(silent == true)
		return value
	end
	function handle:Toggle()
		return handle:Set(not value)
	end
	return handle
end

------------------------------------------------------------
-- PARTE 5 · Elemento · Slider
------------------------------------------------------------
-- Pista NEGRA (base) con hairline para verse sobre la ventana
-- negra; el relleno BLANCO avanza desde el borde izquierdo
-- hasta el boton, con degradado en la pista (no en el boton)
-- que lo sigue. La perilla es la misma del toggle (con
-- BlurRadius) y crece al mantenerla presionada.
local function makeSlider(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Slider"
	local callback = opts.callback
	local minV = opts.min or 0
	local maxV = opts.max or 100
	if maxV < minV then
		minV, maxV = maxV, minV
	end
	local step = opts.step
	if step ~= nil and step <= 0 then
		step = nil
	end
	local value = opts.default or minV
	if value < minV then
		value = minV
	elseif value > maxV then
		value = maxV
	end

	local row = create("TextButton", {
		Name = "SliderRow",
		Size = UDim2.new(1, 0, 0, ROW_SLIDER_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.96,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order or 1,
		ZIndex = 3,
		ClipsDescendants = true,
	}, parent)
	round(10, row)
	local rowStroke = hairline(row, 0.93)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(14, 7),
		Size = UDim2.new(1, -14 - 78, 0, 16),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row)

	local valueLabel = create("TextLabel", {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 7),
		Size = UDim2.new(0, 64, 0, 16),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = "0",
		TextColor3 = WHITE,
		TextTransparency = 0.25,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
	}, row)

	-- pista: base negra + hairline (se ve sobre la ventana negra)
	local track = create("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 14, 0, 38),
		Size = UDim2.new(1, -28, 0, SLIDER_TRACK_H),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), track)
	local trackStroke = hairline(track, 0.9)

	-- relleno blanco: de la izquierda hasta el boton (con degradado)
	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	round(UDim.new(1, 0), fill)
	-- degradado en el SLIDER (no en el boton): mas blanco junto al boton
	create("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.55, 0.15),
			NumberSequenceKeypoint.new(1, 0),
		}),
	}, fill)

	-- perilla identica a la del toggle, con BlurRadius
	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(SLIDER_KNOB_W, SLIDER_KNOB_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, track)
	round(UDim.new(1, 0), knob)
	local knobBlur = attachBlur(knob, 7, 0.5, UDim2.new(0, 0, 0, 2), BLACK)
	local knobHalo = nil
	if not knobBlur then
		knobHalo = create("Frame", {
			Name = "KnobHalo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = knob.Position,
			Size = UDim2.fromOffset(SLIDER_KNOB_W + 6, SLIDER_KNOB_H + 6),
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, track)
		round(UDim.new(1, 0), knobHalo)
	end

	-- hitbox mas alta que la pista para agarrarla comodamente
	local hit = create("TextButton", {
		Name = "Hit",
		Position = UDim2.new(0, 14, 0, 26),
		Size = UDim2.new(1, -28, 0, 30),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 7,
	}, row)

	local pressing = false
	local dragging = false

	local function ratio()
		if maxV == minV then
			return 0
		end
		return (value - minV) / (maxV - minV)
	end

	local function formatValue(v)
		if opts.format then
			local ok, res = pcall(opts.format, v)
			if ok then
				return tostring(res)
			end
		end
		if step and step >= 1 then
			return string.format("%d", math.floor(v + 0.5))
		end
		local s = string.format("%.2f", v)
		if s:find(".", 1, true) then
			s = s:gsub("0+$", "")
			s = s:gsub("%.$", "")
		end
		if s == "" or s == "-" then
			s = "0"
		end
		return s
	end

	-- coloca boton + relleno juntos: el blanco sigue al boton
	local function layout()
		local tw = track.AbsoluteSize.X
		if tw <= 0 then
			return
		end
		local half = ((pressing or dragging) and SLIDER_KNOB_PRESS_W or SLIDER_KNOB_W) * 0.5
		local span = math.max(1, tw - half * 2)
		local x = half + ratio() * span
		knob.Position = UDim2.fromOffset(x, SLIDER_TRACK_H * 0.5)
		if knobHalo then
			knobHalo.Position = UDim2.fromOffset(x, SLIDER_TRACK_H * 0.5)
		end
		fill.Size = UDim2.new(0, math.max(0, x), 1, 0)
	end

	local function refresh()
		valueLabel.Text = formatValue(value)
		layout()
	end

	local function setValue(v, silent)
		if v < minV then
			v = minV
		elseif v > maxV then
			v = maxV
		end
		-- limpia residuos de coma flotante (step 0.1, 0.25, ...)
		v = math.floor(v * 1e6 + 0.5) / 1e6
		local changed = (v ~= value)
		value = v
		refresh()
		if changed and not silent then
			safeCall(callback, value)
		end
		return value
	end

	local function setFromInput(input)
		local tw = track.AbsoluteSize.X
		if tw <= 0 then
			return
		end
		local half = ((pressing or dragging) and SLIDER_KNOB_PRESS_W or SLIDER_KNOB_W) * 0.5
		local span = math.max(1, tw - half * 2)
		local rel = input.Position.X - track.AbsolutePosition.X - half
		local r = rel / span
		if r < 0 then
			r = 0
		elseif r > 1 then
			r = 1
		end
		local v = minV + r * (maxV - minV)
		if step then
			v = math.floor((v - minV) / step + 0.5) * step + minV
		end
		setValue(v, false)
	end

	local function setPressing(down)
		if pressing == down then
			return
		end
		pressing = down
		local w = down and SLIDER_KNOB_PRESS_W or SLIDER_KNOB_W
		local h = down and SLIDER_KNOB_PRESS_H or SLIDER_KNOB_H
		tween(knob, FAST, { Size = UDim2.fromOffset(w, h) })
		if knobHalo then
			tween(knobHalo, FAST, { Size = UDim2.fromOffset(w + 6, h + 6) })
		end
		layout()
	end
	bus:addRelease(function()
		setPressing(false)
		dragging = false
	end)

	bus:addDrag(function(input)
		if dragging then
			setFromInput(input)
		end
	end)

	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= MOUSE1 and t ~= TOUCH then
			return
		end
		dragging = true
		setPressing(true)
		setFromInput(input)
		-- burbuja siguiendo al boton
		local x = knob.Position.X.Offset
		bubble(track, x, SLIDER_TRACK_H * 0.5, 8, { target = 34, duration = 0.45 })
		tween(trackStroke, FAST, { Transparency = 0.8 })
	end)

	hit.MouseLeave:Connect(function()
		if not dragging then
			tween(trackStroke, MED, { Transparency = 0.9 })
		end
	end)

	track:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	task.defer(refresh)

	local handle = { Object = row }
	function handle:Get()
		return value
	end
	function handle:Set(v, silent)
		return setValue(tonumber(v) or value, silent == true)
	end
	return handle
end

-- Enlaza los constructores declarados al principio del archivo
-- (PARTE 3/4/5) para que la PARTE 2 (ventana) pueda usarlos.
buildPart, buildToggle, buildSlider = makePart, makeToggle, makeSlider

------------------------------------------------------------
-- PARTE 2 · Ventana (FlowLib:Create)
------------------------------------------------------------
-- Incluye: 2.1 barra de arrastre (iOS 27), 2.2 cabecera
-- (titulo / cerrar / minimizar), 2.3 sombra con BlurRadius y
-- luz inferior estatica, 2.4 apartados en pildora.
function FlowLib:Create(opts)
	opts = opts or {}
	local title = opts.title or "Flow"
	local subtitle = opts.subtitle
	local width = tonumber(opts.width) or WIN_W
	local height = tonumber(opts.height) or WIN_H
	local singletonKey = opts.singleton
	if singletonKey == nil then
		singletonKey = "FlowLib"
	end

	-- singleton: destruye la instancia anterior sin dejar errores
	if singletonKey then
		local prev = _G[singletonKey]
		if type(prev) == "table" and type(prev.Destroy) == "function" then
			pcall(function() prev:Destroy() end)
		end
		_G[singletonKey] = nil
	end

	-- bus: conexiones, liberaciones de raton y arrastres
	local bus = { conns = {}, releases = {}, drags = {} }
	function bus:addRelease(fn)
		table.insert(self.releases, fn)
	end
	function bus:addDrag(fn)
		table.insert(self.drags, fn)
	end
	function bus:track(conn)
		table.insert(self.conns, conn)
		return conn
	end

	bus:track(UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == MOUSE1 or t == TOUCH then
			for i = 1, #bus.releases do
				local ok, err = pcall(bus.releases[i])
				if not ok then
					warn("[FlowLib] " .. tostring(err))
				end
			end
		end
	end))
	bus:track(UserInputService.InputChanged:Connect(function(input)
		local t = input.UserInputType
		if t == MOVE or t == TOUCH then
			for i = 1, #bus.drags do
				local ok, err = pcall(bus.drags[i], input)
				if not ok then
					warn("[FlowLib] " .. tostring(err))
				end
			end
		end
	end))

	-- montaje del ScreenGui: gethui -> CoreGui -> PlayerGui
	local guiParent = nil
	do
		local ok, h = pcall(function() return gethui() end)
		if ok and h then
			guiParent = h
		end
	end
	if not guiParent then
		local ok, c = pcall(function() return game:GetService("CoreGui") end)
		if ok then
			guiParent = c
		end
	end
	if not guiParent then
		local ok, p = pcall(function()
			local lp = game:GetService("Players").LocalPlayer
			if lp then
				return lp:WaitForChild("PlayerGui")
			end
			return nil
		end)
		if ok and p then
			guiParent = p
		end
	end
	if not guiParent then
		guiParent = game:GetService("CoreGui")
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
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 1,
	}, gui)

	-- 2.3 · sombra: capa negra solida + BlurRadius (UIShadow)
	local shadowHolder = create("Frame", {
		Name = "ShadowHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, shell)
	local shadowAlpha, shadowFades = addShadow(shadowHolder, {
		blur = tonumber(opts.shadowBlur) or 34,
		transparency = tonumber(opts.shadowTransparency) or 0.18,
		offset = UDim2.new(0, 0, 0, 10),
		radius = CORNER_WINDOW,
	})

	-- ventana: negro solido, redondeada "solo un poco"
	local window = create("CanvasGroup", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		GroupTransparency = 1,
		ZIndex = 2,
		Active = true,
	}, shell)
	round(CORNER_WINDOW, window)
	hairline(window, 0.93)

	local closing = false
	local destroyed = false
	local minimized = false
	local setMinimized = nil
	local closeWindow = nil
	local ui = nil

	local function applyAlpha(a)
		window.GroupTransparency = a
		for i = 1, #shadowFades do
			local e = shadowFades[i]
			e.obj[e.prop] = 1 - (1 - e.base) * a
		end
	end

	local function fadeTo(a, info, cb)
		tween(window, info, { GroupTransparency = a })
		for i = 1, #shadowFades do
			local e = shadowFades[i]
			tween(e.obj, info, { [e.prop] = 1 - (1 - e.base) * a })
		end
		if cb then
			task.delay(info.Time, cb)
		end
	end

	applyAlpha(1)

	-- 2.3 · luz estatica dentro de la ventana, abajo, hacia arriba
	local light = addWindowLight(window)

	closeWindow = function()
		if closing or destroyed then
			return
		end
		closing = true
		if type(opts.onClose) == "function" then
			pcall(opts.onClose)
		end
		fadeTo(1, FADE, function()
			if ui then
				ui:Destroy()
			end
		end)
	end

	-- 2.2 · cabecera: titulo, cerrar y minimizar
	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, window)

	-- zona de arrastre por la cabecera (no tapa los botones)
	local headerDrag = create("TextButton", {
		Name = "HeaderDrag",
		Size = UDim2.new(1, -110, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	}, header)

	local titleLabel = create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(16, subtitle and 6 or 12),
		Size = UDim2.new(1, -130, 0, subtitle and 16 or 20),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = title,
		TextColor3 = WHITE,
		TextSize = subtitle and 14 or 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, header)

	if subtitle then
		create("TextLabel", {
			Name = "Subtitle",
			Position = UDim2.fromOffset(16, 23),
			Size = UDim2.new(1, -130, 0, 14),
			BackgroundTransparency = 1,
			Font = FONT_BODY,
			Text = subtitle,
			TextColor3 = TEXT_DIM,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 4,
		}, header)
	end

	local function makeHeaderButton(btnName, glyph, glyphSize, xFromRight, onClick)
		local btn = create("TextButton", {
			Name = btnName,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, xFromRight, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ClipsDescendants = true,
			ZIndex = 5,
		}, header)
		round(UDim.new(1, 0), btn)
		local st = create("UIStroke", {
			Name = "Stroke",
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = WHITE,
			Thickness = 1.2,
			Transparency = 0.72,
		}, btn)
		create("TextLabel", {
			Name = "Icon",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = FONT_BOLD,
			Text = glyph,
			TextColor3 = WHITE,
			TextSize = glyphSize,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 6,
		}, btn)

		btn.MouseEnter:Connect(function()
			tween(btn, FAST, { BackgroundTransparency = 0.86 })
			tween(st, FAST, { Transparency = 0.35 })
		end)
		btn.MouseLeave:Connect(function()
			tween(btn, FAST, { BackgroundTransparency = 1 })
			tween(st, FAST, { Transparency = 0.72 })
		end)
		btn.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t ~= MOUSE1 and t ~= TOUCH then
				return
			end
			tween(btn, FAST, { Size = UDim2.fromOffset(23, 23) })
			bubble(btn, 13, 13, 8, { target = 30, duration = 0.45, zIndex = 7 })
		end)
		bus:addRelease(function()
			tween(btn, FAST, { Size = UDim2.fromOffset(26, 26) })
		end)
		btn.MouseButton1Click:Connect(function()
			safeCall(onClick)
		end)
		return btn
	end

	-- cerrar (X) y minimizar (-): funcionan y no dan errores
	makeHeaderButton("CloseBtn", "X", 12, -14, function()
		closeWindow()
	end)
	makeHeaderButton("MinimizeBtn", "-", 16, -46, function()
		if setMinimized then
			setMinimized(not minimized)
		end
	end)

	-- 2.1 · arrastre (compartido por cabecera y barra inferior)
	local dragState = nil

	local function getViewport()
		local ok, cam = pcall(function() return game:GetService("Workspace").CurrentCamera end)
		if ok and cam then
			return cam.ViewportSize
		end
		return Vector2.new(1920, 1080)
	end

	local function clampCenter(cx, cy)
		local vs = getViewport()
		local asz = shell.AbsoluteSize
		local hw = asz.X * 0.5
		local hh = asz.Y * 0.5
		if cx < hw then
			cx = hw
		elseif cx > vs.X - hw then
			cx = vs.X - hw
		end
		if cy < hh then
			cy = hh
		elseif cy > vs.Y - hh then
			cy = vs.Y - hh
		end
		return cx, cy
	end

	local function beginDrag(input)
		if dragState then
			return
		end
		local abs = shell.AbsolutePosition
		local asz = shell.AbsoluteSize
		local cx = abs.X + asz.X * 0.5
		local cy = abs.Y + asz.Y * 0.5
		-- pasa a coordenadas absolutas para moverla libremente
		shell.Position = UDim2.fromOffset(cx, cy)
		dragState = { cx = cx, cy = cy, mx = input.Position.X, my = input.Position.Y, moved = false }
	end

	local function moveDrag(input)
		local st = dragState
		if not st then
			return
		end
		local dx = input.Position.X - st.mx
		local dy = input.Position.Y - st.my
		if not st.moved then
			if math.abs(dx) > 3 or math.abs(dy) > 3 then
				st.moved = true
			else
				return
			end
		end
		local nx, ny = clampCenter(st.cx + dx, st.cy + dy)
		shell.Position = UDim2.fromOffset(nx, ny)
	end

	bus:addDrag(moveDrag)
	bus:addRelease(function()
		local st = dragState
		dragState = nil
		-- clic sin arrastrar sobre la cabecera = restaurar
		if st and not st.moved and minimized and setMinimized then
			setMinimized(false)
		end
	end)

	headerDrag.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == MOUSE1 or t == TOUCH then
			beginDrag(input)
		end
	end)

	-- 2.1 · barra de arrastre inferior (estilo iOS 27)
	local dragBar = create("Frame", {
		Name = "DragBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(DRAG_W, DRAG_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = DRAG_TRANS,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
	}, window)
	round(UDim.new(1, 0), dragBar)

	dragBar.MouseEnter:Connect(function()
		if minimized or closing then
			return
		end
		-- mas ancha, un poco mas alta y menos transparente + burbuja
		tween(dragBar, MED, {
			Size = UDim2.fromOffset(DRAG_W_HOVER, DRAG_H_HOVER),
			BackgroundTransparency = DRAG_TRANS_HOVER,
		})
		bubble(dragBar, DRAG_W_HOVER * 0.5, DRAG_H_HOVER * 0.5, 6, {
			target = 74, duration = 0.6, transparency = 0.6, zIndex = 5,
		})
	end)
	dragBar.MouseLeave:Connect(function()
		if minimized then
			tween(dragBar, MED, { BackgroundTransparency = 1 })
			return
		end
		tween(dragBar, MED, {
			Size = UDim2.fromOffset(DRAG_W, DRAG_H),
			BackgroundTransparency = DRAG_TRANS,
		})
	end)
	dragBar.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if (t == MOUSE1 or t == TOUCH) and not minimized then
			beginDrag(input)
		end
	end)

	setMinimized = function(m)
		if closing or destroyed or minimized == m then
			return
		end
		minimized = m
		if m then
			tween(light, MED, { GroupTransparency = 1 })
			tween(dragBar, MED, { BackgroundTransparency = 1 })
		else
			tween(light, MED, { GroupTransparency = 0 })
			tween(dragBar, MED, { BackgroundTransparency = DRAG_TRANS })
		end
		tween(shell, RESIZE, { Size = UDim2.fromOffset(width, m and MIN_H or height) })
	end

	-- scrollbar custom fino (riel + pulgar arrastrable)
	local function attachScrollbar(scroll, host)
		local trackS = create("Frame", {
			Name = "ScrollTrack",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.new(0, 3, 1, -12),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
			ZIndex = 6,
			Visible = false,
		}, host)
		round(UDim.new(1, 0), trackS)
		local thumb = create("Frame", {
			Name = "Thumb",
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, trackS)
		round(UDim.new(1, 0), thumb)

		local function update()
			local canvas = scroll.AbsoluteCanvasSize.Y
			local visible = scroll.AbsoluteWindowSize.Y
			local trackH = math.max(1, host.AbsoluteSize.Y - 12)
			if canvas <= visible + 1 then
				trackS.Visible = false
				return
			end
			trackS.Visible = true
			local th = math.max(28, trackH * math.min(1, visible / canvas))
			local maxScroll = canvas - visible
			local p = 0
			if maxScroll > 0 then
				p = scroll.CanvasPosition.Y / maxScroll
			end
			if p < 0 then
				p = 0
			elseif p > 1 then
				p = 1
			end
			thumb.Size = UDim2.new(1, 0, 0, th)
			thumb.Position = UDim2.new(0, 0, 0, p * (trackH - th))
		end

		local function setFromY(absY, half)
			local trackH = math.max(1, host.AbsoluteSize.Y - 12)
			local th = thumb.AbsoluteSize.Y
			local rel = absY - trackS.AbsolutePosition.Y - half
			local span = math.max(1, trackH - th)
			local p = rel / span
			if p < 0 then
				p = 0
			elseif p > 1 then
				p = 1
			end
			local canvas = scroll.AbsoluteCanvasSize.Y
			local visible = scroll.AbsoluteWindowSize.Y
			local maxScroll = math.max(0, canvas - visible)
			scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, p * maxScroll)
		end

		bus:track(scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(update))
		bus:track(scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(update))
		bus:track(scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(update))
		bus:track(host:GetPropertyChangedSignal("AbsoluteSize"):Connect(update))

		local thumbDrag = nil
		thumb.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == MOUSE1 or t == TOUCH then
				thumbDrag = input.Position.Y - thumb.AbsolutePosition.Y
			end
		end)
		bus:addRelease(function()
			thumbDrag = nil
		end)
		bus:addDrag(function(input)
			if thumbDrag then
				setFromY(input.Position.Y, thumbDrag)
			end
		end)
		trackS.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == MOUSE1 or t == TOUCH then
				setFromY(input.Position.Y, thumb.AbsoluteSize.Y * 0.5)
			end
		end)

		task.defer(update)
		return update
	end

	-- 2.4 · apartados: pildora horizontal con adhesivo arriba
	-- (centro) y el nombre abajo, dentro de la pildora
	local content = create("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 0, 0, HEADER_H + TAB_STRIP_H),
		Size = UDim2.new(1, 0, 1, -(HEADER_H + TAB_STRIP_H + 34)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	}, window)

	local tabStrip = create("Frame", {
		Name = "TabStrip",
		Position = UDim2.new(0, 0, 0, HEADER_H),
		Size = UDim2.new(1, 0, 0, TAB_STRIP_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, window)
	local tabScroll = create("ScrollingFrame", {
		Name = "Scroll",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ZIndex = 3,
	}, tabStrip)
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, TAB_PAD),
		PaddingBottom = UDim.new(0, TAB_PAD),
	}, tabScroll)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Padding = UDim.new(0, TAB_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabScroll)

	local tabs = {}
	local activeTab = nil
	local tabCounter = 0

	local function selectTab(tab)
		if not tab or activeTab == tab then
			return
		end
		if activeTab then
			activeTab._deselect()
			activeTab._wrap.Visible = false
		end
		activeTab = tab
		tab._select()
		tab._wrap.Visible = true
		tab._wrap.GroupTransparency = 1
		tween(tab._wrap, FADE, { GroupTransparency = 0 })
		-- animacion de burbuja al cambiar de apartado
		bubble(tab._pill, TAB_W * 0.5, TAB_H * 0.5, 14, {
			target = 96, duration = 0.55, transparency = 0.5, zIndex = 8,
		})
	end

	local function buildTab(tOpts)
		tOpts = tOpts or {}
		tabCounter = tabCounter + 1
		local order = tabCounter
		local name = tOpts.name or ("Apartado " .. order)

		local pill = create("TextButton", {
			Name = "Tab",
			Size = UDim2.fromOffset(TAB_W, TAB_H),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.75,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = order,
			ClipsDescendants = true,
			ZIndex = 4,
		}, tabScroll)
		round(UDim.new(1, 0), pill)
		local pillStroke = create("UIStroke", {
			Name = "Stroke",
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = WHITE,
			Thickness = 1,
			Transparency = 1,
		}, pill)

		local icon = nil
		local iconIsImage = false
		if tOpts.icon then
			iconIsImage = true
			icon = create("ImageLabel", {
				Name = "Icon",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(20, 20),
				BackgroundTransparency = 1,
				Image = tOpts.icon,
				ImageTransparency = 0.35,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 5,
			}, pill)
		else
			icon = create("TextLabel", {
				Name = "Icon",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				Size = UDim2.fromOffset(20, 20),
				BackgroundTransparency = 1,
				Font = FONT_BOLD,
				Text = string.upper(string.sub(name, 1, 1)),
				TextColor3 = WHITE,
				TextTransparency = 0.35,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
				ZIndex = 5,
			}, pill)
		end

		local lbl = create("TextLabel", {
			Name = "Name",
			Position = UDim2.new(0, 4, 0, 27),
			Size = UDim2.new(1, -8, 0, 14),
			BackgroundTransparency = 1,
			Font = FONT_BODY,
			Text = name,
			TextColor3 = WHITE,
			TextTransparency = 0.35,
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
		}, content)
		local scroll = create("ScrollingFrame", {
			Name = "Scroll",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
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
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
		}, scroll)
		attachScrollbar(scroll, wrap)

		local selected = false
		local function paint(hover)
			local bg = 0.75
			if selected then
				bg = 0.55
			elseif hover then
				bg = 0.65
			end
			tween(pill, MED, { BackgroundTransparency = bg })
			tween(pillStroke, MED, { Transparency = selected and 0.45 or 1 })
			local txt = selected and 0 or (hover and 0.15 or 0.35)
			tween(lbl, MED, { TextTransparency = txt })
			if iconIsImage then
				tween(icon, MED, { ImageTransparency = txt })
			else
				tween(icon, MED, { TextTransparency = txt })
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

		pill.MouseEnter:Connect(function()
			paint(true)
		end)
		pill.MouseLeave:Connect(function()
			paint(false)
		end)
		pill.MouseButton1Click:Connect(function()
			selectTab(tab)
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
		if not activeTab then
			selectTab(tab)
		end
		return tab
	end

	-- -------------------------------------------------------
	-- PARTE 6 · API publica (handle devuelto por Create)
	-- -------------------------------------------------------
	ui = {}
	ui.Object = shell
	ui.Gui = gui
	ui.Tabs = tabs

	function ui:Tab(o)
		return buildTab(o)
	end
	function ui:SetTitle(text)
		titleLabel.Text = tostring(text or "")
	end
	function ui:GetTitle()
		return titleLabel.Text
	end
	function ui:Minimize()
		if setMinimized then
			setMinimized(true)
		end
	end
	function ui:Restore()
		if setMinimized then
			setMinimized(false)
		end
	end
	function ui:ToggleMinimize()
		if setMinimized then
			setMinimized(not minimized)
		end
	end
	function ui:IsMinimized()
		return minimized
	end
	function ui:Show()
		gui.Enabled = true
	end
	function ui:Hide()
		gui.Enabled = false
	end
	function ui:SetPosition(cx, cy)
		shell.Position = UDim2.fromOffset(cx, cy)
	end
	function ui:Close()
		closeWindow()
	end
	function ui:Destroy()
		if destroyed then
			return
		end
		destroyed = true
		for i = 1, #bus.conns do
			local c = bus.conns[i]
			pcall(function() c:Disconnect() end)
		end
		bus.conns = {}
		bus.releases = {}
		bus.drags = {}
		if gui.Parent then
			gui:Destroy()
		end
		if singletonKey and _G[singletonKey] == ui then
			_G[singletonKey] = nil
		end
	end

	if singletonKey then
		_G[singletonKey] = ui
	end

	-- entra con fade: un solo tween (CanvasGroup) para todo
	task.defer(function()
		if not destroyed then
			fadeTo(0, FADE)
		end
	end)

	return ui
end

return FlowLib

