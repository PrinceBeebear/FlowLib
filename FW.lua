--[[
============================================================
 FlowLib Nueva · v1.0.0
============================================================
 Libreria de interfaz con la ventana de LIBB.lua: fondo
 oscuro con degradado (26 -> 19 -> 12), rim de 1px que baja
 por el canto, sombra UIShadow, sin luz interior. Los
 controles (toggle y slider) son copia directa de LIBB:
 switch de 56x26 con perilla de 32x20 que muestra un contorno
 al presionar, y slider de pastilla con pista clara + relleno
 oscuro cuya pastilla se comporta igual que la del toggle.

 Organizacion del archivo (por partes):

   PARTE 0 · Paleta, tipografia y constantes
   PARTE 1 · Helpers de creacion (Create, Round, Hairline,
             Blur/Sombra, Tween)
   PARTE 2 · Ventana (FlowLib:Create): base + sombra, rim,
             cabecera (titulo / cerrar / minimizar), barra de
             arrastre y apartados
   PARTE 3 · Partes (grupos de elementos)
   PARTE 4 · Elemento · Toggle (estilo LIBB)
   PARTE 5 · Elemento · Slider (estilo LIBB)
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
-- Paleta (los mismos tokens de LIBB.lua): tarjetas oscuras,
-- perilla blanca, pista clara con relleno oscuro en el slider.
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local TEXT_DIM = Color3.fromRGB(175, 175, 175)
local ROW = Color3.fromRGB(30, 30, 30)
local ROW_HOVER = Color3.fromRGB(45, 45, 45)
local ROW_PRESS = Color3.fromRGB(22, 22, 22)
local ROW_ON = Color3.fromRGB(100, 100, 100)      -- fila con el toggle encendido
local ROW_ON_HOVER = Color3.fromRGB(115, 115, 115)
local ROW_ON_PRESS = Color3.fromRGB(85, 85, 85)
local SWITCH_OFF = Color3.fromRGB(60, 60, 60)
local SWITCH_ON = Color3.fromRGB(150, 150, 150)
local BAR_TRACK = Color3.fromRGB(215, 215, 215)   -- pista del slider (clara)
local BAR_FILL = Color3.fromRGB(38, 38, 38)       -- relleno (oscuro)

-- Fondo de la ventana: BLANCO multiplicado por este degradado
-- (rot 90) para ver la secuencia tal cual: 26 -> 19 -> 12.
local BG_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 26, 26)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(19, 19, 19)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 12, 12)),
})
-- rim: contorno SOLO abajo de la ventana (arriba invisible; en
-- el canto inferior y sus 2 esquinas se ve un blanco tenue)
local RIM_COLOR = ColorSequence.new(Color3.fromRGB(220, 220, 220))
local RIM_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.65, 1),
	NumberSequenceKeypoint.new(1, 0),
})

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

-- Geometria de la ventana (radio 24, como LIBB)
local CORNER_WINDOW = 24
local HEADER_H = 44           -- alto de la cabecera
local MIN_H = 50              -- alto con la ventana minimizada
local WIN_W = 470
local WIN_H = 400

-- Apartados (pildoras horizontales: adhesivo arriba, nombre abajo)
local TAB_W, TAB_H = 80, 46
local TAB_GAP = 8
local TAB_PAD = 8
local TAB_STRIP_H = TAB_H + TAB_PAD * 2
-- fondo por defecto: negro solido un 2% mas claro (rgb 5,5,5)
local TAB_BG = Color3.fromRGB(5, 5, 5)
local TAB_BG_HOVER = Color3.fromRGB(14, 14, 14)
local TAB_BG_ACTIVE = Color3.fromRGB(36, 36, 36)

-- Barra de arrastre: FUERA de la ventana (colgando debajo del
-- borde inferior), tamano fijo 72x4; al pasarle el cursor solo
-- se ensancha un poco (a 80), sin cambiar de color.
local DRAG_W, DRAG_H = 72, 4
local DRAG_W_HOVER = 80
local DRAG_TRANS = 0.6        -- reposo
local DRAG_GAP = 12           -- hueco bajo el borde inferior

-- Toggle (mismas medidas que LIBB: switch 56x26, perilla 32x20;
-- al presionar la perilla se oculta y solo queda su contorno)
local ROW_TOGGLE_H = 36
local TOGGLE_W, TOGGLE_H = 56, 26
local TOGGLE_KNOB_W, TOGGLE_KNOB_H = 32, 20
local TOGGLE_KNOB_PRESS_W, TOGGLE_KNOB_PRESS_H = 36, 24
local KNOB_X_OFF, KNOB_X_ON = 19, 37

-- Slider (marco de 44, pista de 6 y pastilla de 20x12 que
-- crece a 26x16 al presionar, igual que la del toggle)
local ROW_SLIDER_H = 44
local SLIDER_TRACK_H = 6
local SLIDER_KNOB_W, SLIDER_KNOB_H = 20, 12
local SLIDER_KNOB_PRESS_W, SLIDER_KNOB_PRESS_H = 26, 16

-- Animaciones (Quart: estilo Apple/iOS; el slider sigue al
-- cursor con un tween corto y lineal, como en LIBB)
local FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local MED = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RESIZE = TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local SLIDE = TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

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
-- PARTE 4 · Elemento · Toggle (copia de LIBB:AddToggle)
------------------------------------------------------------
-- Switch de 56x26 con perilla blanca de 32x20. Al presionar
-- la perilla se hace invisible y solo queda su contorno
-- (lens) ensanchado; la fila se tiñe segun estado: gris
-- oscuro en reposo, gris medio (100) al encender, con sus
-- tonos hover/press. El cambio ocurre al soltar el clic.
local function makeToggle(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Toggle"
	local callback = opts.callback
	local value = (opts.default == true)
	local pressing = false
	local hovering = false

	local row = create("TextButton", {
		Name = "ToggleRow",
		Size = UDim2.new(1, 0, 0, ROW_TOGGLE_H),
		BackgroundColor3 = value and ROW_ON or ROW,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)
	round(10, row)
	hairline(row, 0.9)

	local label = create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -(12 + 12 + TOGGLE_W + 12), 1, 0),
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
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -40, 0.5, 0),
		Size = UDim2.fromOffset(TOGGLE_W, TOGGLE_H),
		BackgroundColor3 = value and SWITCH_ON or SWITCH_OFF,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(13, switch)
	attachBlur(switch, 8, 0.72, UDim2.new(0, 0, 0, 0), BLACK)

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(value and KNOB_X_ON or KNOB_X_OFF, TOGGLE_H * 0.5),
		Size = UDim2.fromOffset(TOGGLE_KNOB_W, TOGGLE_KNOB_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, switch)
	local knobCorner = round(10, knob)
	local lens = create("UIStroke", {
		Name = "Lens",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1.4,
		Transparency = 1,
	}, knob)

	local function rowColor()
		if value then
			if pressing then return ROW_ON_PRESS end
			if hovering then return ROW_ON_HOVER end
			return ROW_ON
		end
		if pressing then return ROW_PRESS end
		if hovering then return ROW_HOVER end
		return ROW
	end

	local function paintRow()
		tween(row, FAST, { BackgroundColor3 = rowColor() })
	end

	-- presionado: la perilla queda invisible y solo se ve el
	-- contorno (lens), ademas ensanchada; al soltar vuelve todo
	local function setLens(on)
		tween(knob, FAST, {
			BackgroundTransparency = on and 1 or 0.15,
			Size = UDim2.fromOffset(
				on and TOGGLE_KNOB_PRESS_W or TOGGLE_KNOB_W,
				on and TOGGLE_KNOB_PRESS_H or TOGGLE_KNOB_H
			),
		})
		knobCorner.CornerRadius = UDim.new(0, on and 12 or 10)
		tween(lens, FAST, { Transparency = on and 0.1 or 1, Thickness = on and 2 or 1.4 })
	end

	local function setPressing(down)
		if pressing == down then
			return
		end
		pressing = down
		setLens(down)
		paintRow()
	end
	bus:addRelease(function()
		setPressing(false)
	end)

	local function setValue(v, fire)
		if value == v then
			return value
		end
		value = v
		tween(switch, FAST, { BackgroundColor3 = value and SWITCH_ON or SWITCH_OFF })
		tween(knob, FAST, {
			Position = UDim2.fromOffset(value and KNOB_X_ON or KNOB_X_OFF, TOGGLE_H * 0.5),
		})
		paintRow()
		if fire then
			safeCall(callback, value)
		end
		return value
	end

	row.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= MOUSE1 and t ~= TOUCH then
			return
		end
		setPressing(true)
	end)

	row.MouseEnter:Connect(function()
		hovering = true
		paintRow()
	end)
	row.MouseLeave:Connect(function()
		hovering = false
		paintRow()
	end)

	-- como en LIBB: el toggle cambia al soltar el clic
	row.MouseButton1Click:Connect(function()
		setValue(not value, true)
	end)

	local handle = { Object = row }
	function handle:Get()
		return value
	end
	function handle:Set(v, silent)
		return setValue(v == true, silent ~= true)
	end
	function handle:Toggle()
		return setValue(not value, true)
	end
	return handle
end

------------------------------------------------------------
-- PARTE 5 · Elemento · Slider (copia de LIBB:AddSlider)
------------------------------------------------------------
-- Marco de 44 con hairline (fondo transparente). Pista clara
-- de 6px con relleno oscuro que crece desde la izquierda y
-- pastilla blanca de 20x12 que, al presionar, se hace
-- invisible y queda solo su contorno (igual que el toggle).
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

	local row = create("Frame", {
		Name = "SliderRow",
		Size = UDim2.new(1, 0, 0, ROW_SLIDER_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)
	round(10, row)
	hairline(row, 0.9)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -72, 0, 14),
		BackgroundTransparency = 1,
		Font = FONT_BODY,
		Text = name,
		TextColor3 = WHITE,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row)

	local valueLabel = create("TextLabel", {
		Name = "Value",
		Position = UDim2.new(1, -68, 0, 0),
		Size = UDim2.new(0, 56, 0, 14),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = "0",
		TextColor3 = TEXT_DIM,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
	}, row)

	-- pista clara con relleno oscuro (buildBar de LIBB)
	local track = create("Frame", {
		Name = "Track",
		Size = UDim2.new(1, -28, 0, SLIDER_TRACK_H),
		Position = UDim2.new(0, 14, 1, -17),
		BackgroundColor3 = BAR_TRACK,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), track)

	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = BAR_FILL,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	round(UDim.new(1, 0), fill)
	attachBlur(fill, 5, 0.6, UDim2.new(0, 0, 0, 0), WHITE)

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(SLIDER_KNOB_W, SLIDER_KNOB_H),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, track)
	round(UDim.new(1, 0), knob)
	attachBlur(knob, 5, 0.62, UDim2.new(0, 0, 0, 0), BLACK)
	local lens = create("UIStroke", {
		Name = "Lens",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1.4,
		Transparency = 1,
	}, knob)

	-- hitbox mas alta que la pista para agarrarla comodamente
	local hit = create("TextButton", {
		Name = "Hit",
		Size = UDim2.new(1, -4, 0, 22),
		Position = UDim2.new(0, 2, 1, -21),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 7,
	}, row)

	local pressing = false
	local dragging = false
	local knobTween, fillTween = nil, nil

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

	-- pastilla + relleno juntos: el relleno termina en el centro
	-- de la pastilla (escala directa, sin medir la pista)
	local function render()
		local range = maxV - minV
		local pct = 0
		if range ~= 0 then
			pct = (value - minV) / range
		end
		if pct < 0 then
			pct = 0
		elseif pct > 1 then
			pct = 1
		end
		if knobTween then
			pcall(function() knobTween:Cancel() end)
		end
		if fillTween then
			pcall(function() fillTween:Cancel() end)
		end
		knobTween = tween(knob, SLIDE, { Position = UDim2.new(pct, 0, 0.5, 0) })
		fillTween = tween(fill, SLIDE, { Size = UDim2.new(pct, 0, 1, 0) })
		valueLabel.Text = formatValue(value)
	end

	-- Set() es EXACTO: recorta a min/max pero NO aplica el paso
	-- (el paso se aplica solo al arrastrar; asi puedes restaurar
	-- un valor guardado tal cual)
	local function setValue(v, fire)
		if v < minV then
			v = minV
		elseif v > maxV then
			v = maxV
		end
		-- limpia residuos de coma flotante (step 0.1, 0.25, ...)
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
		if w <= 0 then
			return
		end
		local pct = (input.Position.X - track.AbsolutePosition.X) / w
		if pct < 0 then
			pct = 0
		elseif pct > 1 then
			pct = 1
		end
		local v = minV + pct * (maxV - minV)
		if step then
			v = math.floor((v - minV) / step + 0.5) * step + minV
		end
		setValue(v, true)
	end

	local function setLens(on)
		if pressing == on then
			return
		end
		pressing = on
		tween(knob, FAST, {
			BackgroundTransparency = on and 1 or 0,
			Size = UDim2.fromOffset(
				on and SLIDER_KNOB_PRESS_W or SLIDER_KNOB_W,
				on and SLIDER_KNOB_PRESS_H or SLIDER_KNOB_H
			),
		})
		tween(lens, FAST, { Transparency = on and 0.1 or 1, Thickness = on and 2 or 1.4 })
	end

	bus:addRelease(function()
		if dragging or pressing then
			dragging = false
			setLens(false)
		end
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
		setLens(true)
		setFromInput(input)
	end)

	render()

	local handle = { Object = row }
	function handle:Get()
		return value
	end
	function handle:Set(v, silent)
		return setValue(tonumber(v) or value, silent ~= true)
	end
	return handle
end

-- Enlaza los constructores declarados al principio del archivo
-- (PARTE 3/4/5) para que la PARTE 2 (ventana) pueda usarlos.
buildPart, buildToggle, buildSlider = makePart, makeToggle, makeSlider

------------------------------------------------------------
-- PARTE 2 · Ventana (FlowLib:Create)
------------------------------------------------------------
-- Incluye: 2.1 barra de arrastre (arriba, tamano fijo), 2.2
-- cabecera (titulo / cerrar / minimizar), 2.3 base con fondo
-- en degradado + sombra UIShadow y rim, 2.4 apartados en pildora.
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

	-- 2.3 · base de la ventana: fondo con degradado (26 -> 19 -> 12)
	-- y la sombra UIShadow de LIBB (blur 12, desplazada hacia abajo)
	local base = create("Frame", {
		Name = "Base",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, shell)
	round(CORNER_WINDOW, base)
	create("UIGradient", {
		Name = "BgGradient",
		Rotation = 90,
		Color = BG_GRADIENT,
	}, base)

	-- ventana: CanvasGroup para fundir todo el contenido con un
	-- solo tween; el fondo lo pone Base por detras (aqui va en
	-- transparente). ClipsDescendants la recorta al radio 24.
	local window = create("CanvasGroup", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		GroupTransparency = 1,
		ZIndex = 2,
		Active = true,
	}, shell)
	round(CORNER_WINDOW, window)

	-- lo que se funde con el fade: fondo, sombra y rim
	local fades = {
		{ obj = base, prop = "BackgroundTransparency", base = 0 },
	}
	local winShadow = attachBlur(
		base,
		tonumber(opts.shadowBlur) or 12,
		tonumber(opts.shadowTransparency) or 0.25,
		UDim2.new(0, 0, 0, 3),
		BLACK
	)
	if winShadow then
		pcall(function() winShadow.ShowBehindParent = true end)
		table.insert(fades, { obj = winShadow, prop = "Transparency", base = 0.25 })
	end

	-- rim: contorno de 1px con degradado que baja por el canto
	local windowStroke = create("UIStroke", {
		Name = "WindowStroke",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1,
		Transparency = 0.1,
	}, window)
	create("UIGradient", {
		Name = "Rim",
		Rotation = 90,
		Color = RIM_COLOR,
		Transparency = RIM_TRANSPARENCY,
	}, windowStroke)
	table.insert(fades, { obj = windowStroke, prop = "Transparency", base = 0.1 })

	-- textura de cristal (el mismo asset que usa LIBB)
	local glass = create("ImageLabel", {
		Name = "GlassBackdrop",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Image = "rbxassetid://10849683935",
		ImageColor3 = BLACK,
		ImageTransparency = 0.5,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 1,
	}, window)
	round(CORNER_WINDOW, glass)

	local closing = false
	local destroyed = false
	local minimized = false
	local setMinimized = nil
	local closeWindow = nil
	local ui = nil

	local function applyAlpha(a)
		-- a = 1 -> oculta, a = 0 -> visible. Cada fade va de su
		-- valor base (visible) a 1 (transparente), nunca al reves.
		window.GroupTransparency = a
		for i = 1, #fades do
			local e = fades[i]
			e.obj[e.prop] = e.base + (1 - e.base) * a
		end
	end

	local function fadeTo(a, info, cb)
		tween(window, info, { GroupTransparency = a })
		for i = 1, #fades do
			local e = fades[i]
			tween(e.obj, info, { [e.prop] = e.base + (1 - e.base) * a })
		end
		if cb then
			task.delay(info.Time, cb)
		end
	end

	applyAlpha(1)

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
		-- circulo de 26 con fondo blanco al 92% (createWindowButton
		-- de LIBB): sin contorno, solo el glifo y un hover tenue
		local btn = create("TextButton", {
			Name = btnName,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, xFromRight, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.92,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ClipsDescendants = true,
			ZIndex = 5,
		}, header)
		round(UDim.new(1, 0), btn)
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
		end)
		btn.MouseLeave:Connect(function()
			tween(btn, FAST, { BackgroundTransparency = 0.92 })
		end)
		btn.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t ~= MOUSE1 and t ~= TOUCH then
				return
			end
			tween(btn, FAST, { Size = UDim2.fromOffset(23, 23) })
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
	makeHeaderButton("CloseBtn", "X", 12, -25, function()
		closeWindow()
	end)
	makeHeaderButton("MinimizeBtn", "-", 16, -55, function()
		if setMinimized then
			setMinimized(not minimized)
		end
	end)

	-- 2.1 · arrastre (compartido por cabecera y barra)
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
		if vs.X <= 0 or vs.Y <= 0 then
			return cx, cy
		end
		local asz = shell.AbsoluteSize
		local hw = asz.X * 0.5
		local hh = asz.Y * 0.5
		if cx < hw then
			cx = hw
		elseif cx > vs.X - hw then
			cx = vs.X - hw
		end
		-- la ralla cuelga DRAG_GAP + DRAG_H bajo el borde: se
		-- reserva ese hueco para que no se corte contra el
		-- borde inferior de la pantalla
		local over = 0
		if not minimized then
			over = DRAG_GAP + DRAG_H
		end
		if cy < hh then
			cy = hh
		elseif cy > vs.Y - hh - over then
			cy = vs.Y - hh - over
		end
		return cx, cy
	end

	-- El arrastre NO reescribe Position al empezar: se captura la
	-- posicion actual (escala + offset) y luego se aplican deltas
	-- en pixeles al componente Offset. Asi es imposible que la
	-- ventana salte al agarrarla (antes se convertia a offset
	-- absoluto leyendo AbsolutePosition, que puede llegar
	-- desfasada y movia la ventana hacia arriba).
	local function beginDrag(input)
		if dragState then
			return
		end
		dragState = {
			mx = input.Position.X,
			my = input.Position.Y,
			pos = shell.Position,
			moved = false,
		}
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
		st.mx = input.Position.X
		st.my = input.Position.Y
		-- delta 1:1 en pixeles sobre el componente Offset (la
		-- escala no se toca): sin lecturas absolutas, sin saltos
		local nx = st.pos.X.Offset + dx
		local ny = st.pos.Y.Offset + dy
		local vs = getViewport()
		if vs.X > 0 and vs.Y > 0 then
			-- centro en pixeles = escala * pantalla + offset
			local cx = st.pos.X.Scale * vs.X + nx
			local cy = st.pos.Y.Scale * vs.Y + ny
			cx, cy = clampCenter(cx, cy)
			nx = cx - st.pos.X.Scale * vs.X
			ny = cy - st.pos.Y.Scale * vs.Y
		end
		shell.Position = UDim2.new(st.pos.X.Scale, nx, st.pos.Y.Scale, ny)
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

	-- 2.1 · barra de arrastre: FUERA de la ventana, colgando
	-- debajo del borde inferior y centrada (hueco de 12 px).
	-- Tamano fijo 72x4; al pasarle el cursor solo se ensancha
	-- un poco (a 80), sin cambiar de color.
	local dragBar = create("Frame", {
		Name = "DragBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, DRAG_GAP),
		Size = UDim2.fromOffset(DRAG_W, DRAG_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, -- la trae el fade de entrada
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 6,
	}, shell)
	round(UDim.new(1, 0), dragBar)

	local barStroke = create("UIStroke", {
		Name = "BarContour",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1,
		Transparency = 1,           -- la trae el fade de entrada
	}, dragBar)
	create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.55, 1),
			NumberSequenceKeypoint.new(0.85, 0.5),
			NumberSequenceKeypoint.new(1, 0.2),
		}),
	}, barStroke)
	local barShadow = attachBlur(dragBar, 6, 0.4, UDim2.new(0, 0, 0, 1), BLACK)
	if barShadow then
		pcall(function() barShadow.ShowBehindParent = true end)
	end

	-- la ralla entra y sale con el fade de la ventana (esta
	-- fuera del CanvasGroup, asi que se apunta a sus fades)
	table.insert(fades, { obj = dragBar, prop = "BackgroundTransparency", base = DRAG_TRANS })
	table.insert(fades, { obj = barStroke, prop = "Transparency", base = 0.45 })

	dragBar.MouseEnter:Connect(function()
		if minimized or closing then
			return
		end
		-- solo se ensancha un poco (72 -> 80); el color no cambia
		tween(dragBar, FAST, { Size = UDim2.fromOffset(DRAG_W_HOVER, DRAG_H) })
	end)
	dragBar.MouseLeave:Connect(function()
		tween(dragBar, FAST, { Size = UDim2.fromOffset(DRAG_W, DRAG_H) })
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
			tween(dragBar, MED, { BackgroundTransparency = 1 })
			tween(barStroke, MED, { Transparency = 1 })
		else
			tween(dragBar, MED, { BackgroundTransparency = DRAG_TRANS })
			tween(barStroke, MED, { Transparency = 0.45 })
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
		Size = UDim2.new(1, 0, 1, -(HEADER_H + TAB_STRIP_H + 8)),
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
	end

	local function buildTab(tOpts)
		tOpts = tOpts or {}
		tabCounter = tabCounter + 1
		local order = tabCounter
		local name = tOpts.name or ("Apartado " .. order)

		local pill = create("TextButton", {
			Name = "Tab",
			Size = UDim2.fromOffset(TAB_W, TAB_H),
			BackgroundColor3 = TAB_BG,      -- negro solido +2%
			BackgroundTransparency = 0,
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
			Transparency = 0.25,
		}, pill)
		-- contorno blanco SOLO por debajo y por las 2 esquinas
		-- inferiores (arriba invisible): degradado sobre el stroke
		create("UIGradient", {
			Name = "BottomContour",
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.55, 1),
				NumberSequenceKeypoint.new(0.85, 0.45),
				NumberSequenceKeypoint.new(1, 0),
			}),
		}, pillStroke)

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
			-- fondo negro solido: base +2%, hover y activo un
			-- pelin mas claros; el contorno blanco de abajo
			-- siempre se ve (mas nitido al seleccionar)
			local bg = TAB_BG
			if selected then
				bg = TAB_BG_ACTIVE
			elseif hover then
				bg = TAB_BG_HOVER
			end
			tween(pill, MED, { BackgroundColor3 = bg, BackgroundTransparency = 0 })
			local strokeT = 0.25
			if selected then
				strokeT = 0
			elseif hover then
				strokeT = 0.1
			end
			tween(pillStroke, MED, { Transparency = strokeT })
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

