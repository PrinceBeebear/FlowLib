--[[
============================================================
 FlowLib Nueva · v1.0.0
============================================================
 Libreria de interfaz cuya ventana es el script propio
 CleanBubbleWindow: fondo con degradado vertical
 (10,10,12 -> 14,14,17 -> 34,34,40), sombra UIShadow y
 borde de 1.25px que SOLO se ve en el canto inferior
 (stroke en degradado), cabecera con titulo, botones de
 minimizar/restaurar y cerrar (con sus adhesivos), ralla
 de arrastre FUERA de la ventana (colgando debajo, con
 hover que la ensancha y opaca) y arrastre con inercia.
 Los controles (toggle y slider) son copia directa de
 LIBB.lua: switch de 56x26 con perilla de 32x20 que
 muestra un contorno al presionar, y slider de pastilla
 con pista clara + relleno oscuro cuya pastilla se
 comporta igual que la del toggle.

 Organizacion del archivo (por partes):

   PARTE 0 · Paleta, tipografia y constantes
   PARTE 1 · Helpers de creacion (Create, Round, Hairline,
             Blur/Sombra, Tween, TweenOnce)
   PARTE 2 · Ventana (FlowLib:Create): 2.1 base + sombra +
             borde inferior, 2.2 cabecera (titulo / botones
             con adhesivos), 2.3 cuerpo, 2.4 arrastre con
             inercia, 2.5 ralla fuera de la ventana y
             2.6 apartados en pildora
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

	-- Fondo de la ventana (tu script): negro muy oscuro arriba
	-- que aclara un poco hacia abajo (degradado rot 90).
	local BG_GRADIENT = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 10, 12)),
		ColorSequenceKeypoint.new(0.68, Color3.fromRGB(14, 14, 17)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 34, 40)),
	})
	-- Borde de la ventana: canto gris azulado que SOLO se ve
	-- abajo (arriba invisible; en el canto inferior y sus 2
	-- esquinas se destaca). Va tras el stroke con degradado.
	local BORDER_COLOR = Color3.fromRGB(85, 85, 95)
	local BORDER_TRANSPARENCY = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.65, 1),
		NumberSequenceKeypoint.new(0.85, 0.45),
		NumberSequenceKeypoint.new(1, 0.06),
	})
	-- Adhesivos de los botones de cabecera
	local ICON_MIN = "rbxassetid://137825018533362"    -- minimizar
	local ICON_MAX = "rbxassetid://139768416153265"    -- maximizar / restaurar
	local ICON_CLOSE = "rbxassetid://110499493929342"  -- cerrar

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

	-- Barra de arrastre: FUERA de la ventana, colgando debajo
	-- del borde inferior (hueco 6 px). En reposo 4 px y tenue;
	-- al pasar el cursor se ensancha (ancho + 14) y se opaca.
	local DRAG_H = 4
	local DRAG_GAP = 6           -- hueco bajo el borde inferior
	local DRAG_BAR_A = 0.65      -- opacidad en reposo
	-- Fisica del arrastre: seguimiento suave del cursor y
	-- deslizamiento con inercia al soltar.
	local DRAG_TWEEN = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local INERTIA_T = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local INERTIA_M = 1.45       -- multiplicador del ultimo delta
	local MIN_T = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local MARGIN = 14            -- margen minimo contra el borde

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

-- Igual que tween, pero avisa al terminar (o al cancelarse).
-- Se conecta ANTES de reproducir para no perder el aviso si
-- el tween termina sincrono (entornos de prueba).
local function tweenOnce(obj, info, props, fn)
	local ok, tw = pcall(function()
		return TweenService:Create(obj, info, props)
	end)
	if not ok or not tw then
		for k, v in pairs(props) do
			pcall(function() obj[k] = v end)
		end
		if fn then
			fn("Completed")
		end
		return nil
	end
	if fn then
		tw.Completed:Connect(function(status)
			fn(status or "Completed")
		end)
	end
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
-- Incluye: 2.1 base (fondo en degradado, sombra y borde
-- solo abajo), 2.2 cabecera (titulo + botones con sus
-- adhesivos), 2.3 cuerpo (apartados y contenido) y 2.4
-- arrastre con inercia y barra fuera de la ventana.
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

	-- 2.1 · la ventana (tu script "CleanBubbleWindow"): marco
	-- principal con fondo en degradado, borde que solo se ve
	-- abajo y sombra. Position en offset (esquina superior
	-- izquierda) para que el arrastre sea 1:1 en pixeles.
	local main, mainCorner, border, winShadow = nil, nil, nil, nil
	local titleLabel, subtitleLabel, headerDrag = nil, nil, nil
	local body, bar, barHit = nil, nil, nil
	local minBtn, minIcon = nil, nil
	local headBtns = {}
	local barW, wideW = nil, nil
	local barActive = false
	local closing, destroyed, minimized, vis = false, false, false, false
	local setMinimized, closeWindow, syncBar = nil, nil, nil
	local sizeTween = nil
	local ui = nil

	local function getViewport()
		local ok, cam = pcall(function() return game:GetService("Workspace").CurrentCamera end)
		if ok and cam then
			return cam.ViewportSize
		end
		return Vector2.new(1920, 1080)
	end

	-- centrada en la pantalla (+ desplazamiento opcional)
	local vp = getViewport()
	local ix = math.floor((vp.X - width) * 0.5) + (tonumber(opts.x) or 0)
	local iy = math.floor((vp.Y - height) * 0.5) + (tonumber(opts.y) or 0)
	if ix < MARGIN then ix = MARGIN end
	if iy < MARGIN then iy = MARGIN end

	main = create("Frame", {
		Name = "MainFrame",
		Position = UDim2.fromOffset(ix, iy),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1, -- la trae el fade
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 10,
		Active = true,
	}, gui)
	mainCorner = round(CORNER_WINDOW, main)
	create("UIGradient", {
		Name = "BgGradient",
		Rotation = 90,
		Color = BG_GRADIENT,
	}, main)

	-- sombra: UIShadow si el executor la tiene (si no, nada)
	winShadow = attachBlur(main, tonumber(opts.shadowBlur) or 14, 1, UDim2.fromOffset(0, 0), BLACK)
	if winShadow then
		pcall(function() winShadow.ShowBehindParent = true end)
	end

	-- borde: canto de 1.25 px con degradado que solo se ve
	-- abajo y en las 2 esquinas inferiores (arriba invisible)
	border = create("UIStroke", {
		Name = "WindowStroke",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = BORDER_COLOR,
		Thickness = 1.25,
		Transparency = 1, -- la trae el fade
	}, main)
	create("UIGradient", {
		Name = "BottomOnly",
		Rotation = 90,
		Transparency = BORDER_TRANSPARENCY,
	}, border)

	-- fade de entrada/salida: un tween por propiedad, siempre
	-- desde su valor visible hasta 1 (nunca al reves)
	local fadeTws = {}

	local function cancelFades()
		for i = 1, #fadeTws do
			pcall(function() fadeTws[i]:Cancel() end)
		end
		fadeTws = {}
	end

	local function fadeTargets(show)
		local list = {
			{ main, "BackgroundTransparency", show and 0 or 1 },
			{ border, "Transparency", show and 0.18 or 1 },
			{ titleLabel, "TextTransparency", show and 0 or 1 },
			{ body, "GroupTransparency", show and 0 or 1 },
		}
		if subtitleLabel then
			table.insert(list, { subtitleLabel, "TextTransparency", show and 0 or 1 })
		end
		if winShadow then
			table.insert(list, { winShadow, "Transparency", show and (tonumber(opts.shadowTransparency) or 0.25) or 1 })
		end
		for i = 1, #headBtns do
			local b = headBtns[i]
			local hov = show and b.hov
			table.insert(list, { b.b, "BackgroundTransparency", hov and 0.85 or 1 })
			table.insert(list, { b.st, "Transparency", hov and 0 or (show and 0.3 or 1) })
			table.insert(list, { b.ic, "ImageTransparency", show and 0 or 1 })
		end
		if show then
			table.insert(list, { bar, "BackgroundTransparency", barActive and 0 or DRAG_BAR_A })
		else
			barActive = false
			table.insert(list, { bar, "BackgroundTransparency", 1 })
			table.insert(list, { bar, "Size", UDim2.fromOffset(barW, DRAG_H) })
		end
		return list
	end

	local function setFade(show, info, cb)
		cancelFades()
		vis = show
		info = info or FADE
		local list = fadeTargets(show)
		for i = 1, #list do
			local e = list[i]
			local t = tween(e[1], info, { [e[2]] = e[3] })
			if t then
				table.insert(fadeTws, t)
			end
		end
		if cb then
			task.delay(info.Time, cb)
		end
	end

	closeWindow = function()
		if closing or destroyed then
			return
		end
		closing = true
		if type(opts.onClose) == "function" then
			pcall(opts.onClose)
		end
		setFade(false, FADE, function()
			if ui then
				ui:Destroy()
			end
		end)
	end

	-- 2.2 · cabecera: titulo (con subtitulo opcional) y los
	-- botones de minimizar y cerrar con sus adhesivos
	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, main)

	-- zona de arrastre por la cabecera (no tapa los botones)
	headerDrag = create("TextButton", {
		Name = "HeaderDrag",
		Size = UDim2.new(1, -94, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 14,
	}, header)

	titleLabel = create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(16, subtitle and 6 or 0),
		Size = subtitle and UDim2.new(1, -104, 0, 16) or UDim2.new(1, -104, 1, 0),
		BackgroundTransparency = 1,
		Font = FONT_BOLD,
		Text = title,
		TextColor3 = WHITE,
		TextTransparency = 1, -- la trae el fade
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 15,
	}, header)

	if subtitle then
		subtitleLabel = create("TextLabel", {
			Name = "Subtitle",
			Position = UDim2.fromOffset(16, 23),
			Size = UDim2.new(1, -104, 0, 14),
			BackgroundTransparency = 1,
			Font = FONT_BODY,
			Text = subtitle,
			TextColor3 = TEXT_DIM,
			TextTransparency = 1, -- la trae el fade
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 15,
		}, header)
	end

	-- botones de 26 con anillo fino, brillo diagonal y adhesivo
	local function makeHeaderButton(btnName, image, xFromRight, isClose)
		local btn = create("TextButton", {
			Name = btnName,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, xFromRight, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ClipsDescendants = true,
			ZIndex = 15,
		}, header)
		round(UDim.new(1, 0), btn)

		local st = create("UIStroke", {
			Name = "Stroke",
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Color3.fromRGB(210, 210, 225),
			Thickness = 1.2,
			Transparency = 1,        -- la trae el fade
		}, btn)
		create("UIGradient", {
			Name = "Glint",
			Rotation = -22,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.466, 0),
				NumberSequenceKeypoint.new(0.947, 0.906),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, st)

		local ic = create("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(13, 13),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = image,
			ImageColor3 = WHITE,
			ImageTransparency = 1,     -- la trae el fade
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 16,
		}, btn)

		local state = { b = btn, st = st, ic = ic, hov = false }
		table.insert(headBtns, state)

		bus:track(btn.MouseEnter:Connect(function()
			state.hov = true
			if not vis or closing then
				return
			end
			tween(btn, FAST, { BackgroundTransparency = 0.85 })
			tween(st, FAST, { Color = WHITE, Transparency = 0 })
			if isClose then
				tween(ic, FAST, { ImageColor3 = Color3.fromRGB(255, 60, 60) })
			end
		end))
		bus:track(btn.MouseLeave:Connect(function()
			state.hov = false
			if not vis or closing then
				return
			end
			tween(btn, FAST, { BackgroundTransparency = 1 })
			tween(st, FAST, { Color = Color3.fromRGB(210, 210, 225), Transparency = 0.3 })
			if isClose then
				tween(ic, FAST, { ImageColor3 = WHITE })
			end
		end))
		bus:track(btn.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if (t == MOUSE1 or t == TOUCH) and vis and not closing then
				tween(btn, FAST, { Size = UDim2.fromOffset(23, 23) })
			end
		end))
		bus:addRelease(function()
			if destroyed then
				return
			end
			tween(btn, FAST, { Size = UDim2.fromOffset(26, 26) })
		end)
		return btn, ic
	end

	-- cerrar (X) y minimizar (- / +): con sus adhesivos
	minBtn, minIcon = makeHeaderButton("MinimizeBtn", ICON_MIN, -58, false)
	local closeBtn = makeHeaderButton("CloseBtn", ICON_CLOSE, -24, true)

	bus:track(minBtn.MouseButton1Click:Connect(function()
		if not vis or closing then
			return
		end
		if setMinimized then
			setMinimized(not minimized)
		end
	end))
	bus:track(closeBtn.MouseButton1Click:Connect(function()
		closeWindow()
	end))

	-- 2.3 · cuerpo: apartados + contenido. Es un CanvasGroup
	-- para que todo entre y salga con un solo tween de fade;
	-- se oculta entero al minimizar.
	body = create("CanvasGroup", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, HEADER_H),
		Size = UDim2.new(1, 0, 1, -HEADER_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1, -- lo trae el fade
		ZIndex = 13,
	}, main)

	-- 2.4 · arrastre: deltas 1:1 en pixeles sobre el componente
	-- Offset de Position (esquina superior izquierda). NUNCA se
	-- reescribe Position al agarrar: asi la ventana no salta.
	local dragState = nil
	local posTween = nil

	local function clampPos(x, y)
		local vs = getViewport()
		if vs.X <= 0 or vs.Y <= 0 then
			return x, y
		end
		-- la ralla cuelga DRAG_H bajo el borde: se reserva ese
		-- hueco para que no se corte contra el borde inferior
		local mh = main.Size.Y.Offset + DRAG_H + MARGIN
		x = math.clamp(x, MARGIN, math.max(MARGIN, vs.X - main.Size.X.Offset - MARGIN))
		y = math.clamp(y, MARGIN, math.max(MARGIN, vs.Y - mh - MARGIN))
		return x, y
	end

	local function beginDrag(input)
		if closing or destroyed or dragState then
			return
		end
		if posTween then
			pcall(function() posTween:Cancel() end)
			posTween = nil
		end
		local px = main.Position.X.Offset
		local py = main.Position.Y.Offset
		dragState = {
			mx = input.Position.X,
			my = input.Position.Y,
			lx = input.Position.X,
			ly = input.Position.Y,
			px = px,
			py = py,
			tx = px,
			ty = py,
			vx = 0,
			vy = 0,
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
		-- velocidad = ultimo desplazamiento (para la inercia)
		st.vx = input.Position.X - st.lx
		st.vy = input.Position.Y - st.ly
		st.lx = input.Position.X
		st.ly = input.Position.Y
		-- posicion deseada = inicio + delta total, recortada
		local nx, ny = clampPos(st.px + dx, st.py + dy)
		st.tx, st.ty = nx, ny
		posTween = tween(main, DRAG_TWEEN, { Position = UDim2.fromOffset(nx, ny) })
	end

	local function endDrag()
		local st = dragState
		dragState = nil
		if not st then
			return
		end
		if not st.moved then
			-- clic sin arrastrar sobre la cabecera = restaurar
			if minimized and setMinimized then
				setMinimized(false)
			end
			return
		end
		-- inercia: deslizamiento proporcional al ultimo delta
		local nx, ny = clampPos(st.tx + st.vx * INERTIA_M, st.ty + st.vy * INERTIA_M)
		posTween = tween(main, INERTIA_T, { Position = UDim2.fromOffset(nx, ny) })
	end

	bus:addDrag(moveDrag)
	bus:addRelease(endDrag)

	bus:track(headerDrag.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == MOUSE1 or t == TOUCH then
			beginDrag(input)
		end
	end))

	-- 2.5 · barra de arrastre: FUERA de la ventana, colgando
	-- debajo del borde (hueco DRAG_GAP). En reposo tenue; al
	-- pasar el cursor se ensancha (ancho + 14) y se opaca.
	barW = math.clamp(math.floor(width * 0.2), 52, 96)
	wideW = barW + 14

	bar = create("Frame", {
		Name = "DragBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(0, 0), -- la fija syncBar
		Size = UDim2.fromOffset(barW, DRAG_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,        -- la trae el fade
		BorderSizePixel = 0,
		ZIndex = 12,
	}, gui)
	round(UDim.new(1, 0), bar)

	-- zona de hover/arrastre mas grande que la barra (22 px)
	barHit = create("TextButton", {
		Name = "DragHit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(wideW + 24, 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 13,
	}, gui)

	-- la barra sigue a la ventana (Position/Size en offset)
	syncBar = function()
		if not main or not bar then
			return
		end
		local cx = main.Position.X.Offset + math.floor(main.Size.X.Offset * 0.5)
		local by = main.Position.Y.Offset + main.Size.Y.Offset + DRAG_GAP
		bar.Position = UDim2.fromOffset(cx, by)
		barHit.Position = UDim2.fromOffset(cx, by + math.floor(DRAG_H * 0.5))
	end

	local function setBar(act, info)
		barActive = act
		tween(bar, info or FAST, {
			Size = UDim2.fromOffset(act and wideW or barW, DRAG_H),
			BackgroundTransparency = act and 0 or DRAG_BAR_A,
		})
	end

	bus:track(barHit.MouseEnter:Connect(function()
		if closing or destroyed then
			return
		end
		setBar(true, FAST)
	end))
	bus:track(barHit.MouseLeave:Connect(function()
		if closing or destroyed then
			return
		end
		setBar(false, FAST)
	end))
	bus:track(barHit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if (t == MOUSE1 or t == TOUCH) and not closing then
			beginDrag(input)
		end
	end))

	syncBar()
	bus:track(main:GetPropertyChangedSignal("Position"):Connect(syncBar))
	bus:track(main:GetPropertyChangedSignal("Size"):Connect(syncBar))

	setMinimized = function(m)
		if closing or destroyed or minimized == m then
			return
		end
		minimized = m
		-- adhesivo: minimizar <-> maximizar
		if minIcon then
			minIcon.Image = m and ICON_MAX or ICON_MIN
		end
		-- corta el arrastre y el tween de tamano anterior
		if posTween then
			pcall(function() posTween:Cancel() end)
			posTween = nil
		end
		if sizeTween then
			pcall(function() sizeTween:Cancel() end)
			sizeTween = nil
		end
		if m then
			body.Visible = false
			sizeTween = tween(main, MIN_T, { Size = UDim2.fromOffset(width, MIN_H) })
			if mainCorner then
				tween(mainCorner, MIN_T, { CornerRadius = UDim.new(0, math.floor(MIN_H * 0.5)) })
			end
		else
			sizeTween = tweenOnce(main, MIN_T, { Size = UDim2.fromOffset(width, height) }, function(status)
				if status == "Cancelled" then
					return
				end
				if not minimized and not closing and body then
					body.Visible = true
				end
			end)
			if mainCorner then
				tween(mainCorner, MIN_T, { CornerRadius = UDim.new(0, CORNER_WINDOW) })
			end
		end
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

	-- 2.6 · apartados: pildora horizontal con adhesivo arriba
	-- (centro) y el nombre abajo, dentro de la pildora
	local content = create("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 0, 0, TAB_STRIP_H),
		Size = UDim2.new(1, 0, 1, -(TAB_STRIP_H + 8)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	}, body)

	local tabStrip = create("Frame", {
		Name = "TabStrip",
		Size = UDim2.new(1, 0, 0, TAB_STRIP_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, body)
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
	ui.Object = main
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
		main.Position = UDim2.fromOffset(cx, cy)
		if syncBar then
			syncBar()
		end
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

	-- entra con fade: todos los elementos a la vez
	setFade(true, FADE)

	return ui
end

return FlowLib

