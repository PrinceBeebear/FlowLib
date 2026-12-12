--[[
============================================================
 FlowLib Nueva · v1.0.0
============================================================
 Libreria de interfaz cuya ventana es el script propio
 CleanBubbleWindow: fondo con degradado vertical
 (10,10,12 -> 14,14,17 -> 34,34,40), sombra UIShadow y
 borde de 1.25px que SOLO se ve en el canto inferior
 (stroke en degradado), cabecera con el icono del script
 y el titulo, botones INVISIBLES con el adhesivo GRANDE
 al descubierto (28 px, al 25% en reposo y opacos con el
 cursor encima; el de cerrar no cambia de color), ralla
 de arrastre ARRIBA o ABAJO (opts.barPos: una sola de
 las dos formas; encendida solo cuando el cursor pasa
 por ella) y arrastre con inercia.
 La X cierra la interfaz (fade de salida + destruccion).
 Los controles (toggle y slider) son copia directa de
 LIBB.lua: switch de 56x26 con perilla de 32x20 que NO
 crece ni cambia al presionar (el color solo lo pone el
 ESTADO: gris oscuro en reposo y BLANCO mientras este
 activada), se mueve SUAVE y su sombra es SOLO de la
 perilla (la fila nunca cambia de color); y slider SIN
 recuadro, con pista gris oscura de 14 px (el camino) y
 PROGRESO de extremos redondeados con degradado ESTATICO
 negro -> blanco (no se estira: la barra solo se rellena),
 que crece con el valor siguiendo el centro del boton
 (pastilla BLANCA opaca de 26x16, fija al presionar, con
 contorno visible y sombra como la del toggle).
 Al minimizar la ventana no se convierte en pildora: se
 convierte en una BARRA FINA pegada al borde SUPERIOR de
 la pantalla (el icono la restaura). El tamano por defecto
 de cada ventana es ademas su tamano MINIMO: se puede
 agrandar, pero no encogerse mas de ese tamano.
 Los apartados, al activarse, no se ponen de color solido:
 se ponen blancos al 25% de opacidad, con texto y
 adhesivos en negro.

 Organizacion del archivo (por partes):

   PARTE 0 · Paleta, tipografia y constantes
   PARTE 1 · Helpers de creacion (Create, Round,
             Blur/Sombra, Tween, TweenOnce)
   PARTE 2 · Ventana (FlowLib:Create): 2.1 base + sombra +
             borde inferior, 2.2 cabecera (icono del script,
             titulo / botones invisibles con adhesivos),
             2.3 cuerpo, 2.4 arrastre con inercia, 2.5
             ralla (arriba/abajo) y 2.6 apartados en pildora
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
-- perilla gris oscuro/blanca y, en el slider, una capa gris
-- oscura (el camino) con el progreso negro -> blanco encima.
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local TEXT_DIM = Color3.fromRGB(175, 175, 175)
local ROW = Color3.fromRGB(30, 30, 30)
local ROW_HOVER = Color3.fromRGB(45, 45, 45)
local ROW_PRESS = Color3.fromRGB(22, 22, 22)
local SWITCH_OFF = Color3.fromRGB(60, 60, 60)
local SWITCH_ON = Color3.fromRGB(150, 150, 150)
local BAR_TRACK = Color3.fromRGB(46, 46, 50)     -- capa de abajo: gris oscuro (el camino)
local BAR_FILL_A = Color3.fromRGB(0, 0, 0)       -- progreso: extremo izquierdo (negro)
local BAR_FILL_B = Color3.fromRGB(255, 255, 255) -- progreso: extremo derecho (blanco)

-- Color3 va en 0..1 dentro de Roblox y en 0..255 en los stubs
-- de prueba: COLOR_255 convierte al rango que espera fromRGB
local COLOR_255 = 255 / Color3.fromRGB(255, 255, 255).R

-- Color del extremo DERECHO del progreso. El degradado es
-- ESTATICO: negro a la izquierda y blanco a la derecha de la
-- pista COMPLETA, asi que al crecer la barra solo se ve el
-- trozo que le toca (no se estira, solo se rellena).
local function fillEnd(t)
	local a, b = BAR_FILL_A, BAR_FILL_B
	return Color3.fromRGB(
		(a.R + (b.R - a.R) * t) * COLOR_255,
		(a.G + (b.G - a.G) * t) * COLOR_255,
		(a.B + (b.B - a.B) * t) * COLOR_255
	)
end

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
	-- Adhesivos de la cabecera: el icono del script y los
	-- botones de minimizar / restaurar y cerrar
	local ICON_SCRIPT = "rbxassetid://139176500580422" -- icono del script
	local ICON_MIN = "rbxassetid://137825018533362"    -- minimizar
	local ICON_MAX = "rbxassetid://129093393549343"    -- maximizar / restaurar
	local ICON_CLOSE = "rbxassetid://110499493929342"  -- cerrar
	-- Adhesivo del boton de BIND (tecla asignada al toggle)
	local ICON_BIND = "rbxassetid://125441495300087"
	-- Adhesivo de la esquina para redimensionar (el mismo que
	-- usa LIBB, sacado del thumb del asset)
	local ICON_RESIZE = "rbxthumb://type=Asset&id=82041111650203&w=420&h=420"
	-- Adhesivos de cabecera: GRANDES (28 px dentro de un
	-- boton de 36) para que se vean con buena textura; al 25%
	-- en reposo y opacos con el cursor encima. El boton de
	-- cerrar NO se tiñe de rojo.
	local HEAD_ICON = 28
	local HEAD_BTN = 36
	local HEAD_ICON_A = 0.25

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
-- activo: NO se pone un color solido, se pone el blanco de la
-- pildora al 25% de opacidad (el texto y el adhesivo, que se
-- ponen en negro, se leen sobre esa luz)
local TAB_ACTIVE_COLOR = WHITE
local TAB_ACTIVE_A = 0.25

	-- Barra de arrastre: ARRIBA o ABAJO de la ventana, pero
	-- solo UNA de las dos formas (opts.barPos = "top" | "bottom").
	-- Con "top" queda DENTRO (franja superior, y la cabecera y
	-- el cuerpo bajan esa franja); con "bottom" cuelga debajo.
	-- En reposo APAGADA: se enciende solo cuando el cursor pasa
	-- por la ralla y se apaga al arrastrar.
	local DRAG_H = 4
	-- PEGADAS al borde: sin franja hueca arriba y sin hueco
	-- abajo (la ralla toca el borde de la ventana)
	local DRAG_IN = 0            -- Y de la ralla dentro de la ventana
	local DRAG_GAP = 0           -- hueco (0 = pegada al borde)
	local TOP_STRIP = 0          -- sin franja: la cabecera arranca en 0
	local DRAG_BAR_ON = 0        -- opacidad encendida
	local DRAG_BAR_OFF = 1       -- opacidad apagada (invisible)
	-- Fisica del arrastre: seguimiento suave del cursor y
	-- deslizamiento con inercia al soltar.
	local DRAG_TWEEN = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local INERTIA_T = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local INERTIA_M = 1.45       -- multiplicador del ultimo delta
	local MIN_T = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local MARGIN = 14            -- margen minimo contra el borde

-- Toggle (mismas medidas que LIBB: switch 56x26, perilla 32x20;
-- la perilla NUNCA cambia de tamano ni de color al presionar/
-- mantener: el color solo lo pone el ESTADO, gris oscuro en
-- reposo y BLANCA mientras este activada)
local ROW_TOGGLE_H = 36
local TOGGLE_W, TOGGLE_H = 56, 26
local TOGGLE_KNOB_W, TOGGLE_KNOB_H = 32, 20
local KNOB_X_OFF, KNOB_X_ON = 19, 37
local KNOB_OFF = Color3.fromRGB(40, 40, 40) -- perilla apagada
local KNOB_A = 0.15          -- transparencia de la perilla

-- BIND: tecla asignada a un toggle (handle:Bind()). Pildora MENOS
-- redondeada que el switch (radio 8) y del mismo alto (26). Dentro
-- lleva el adhesivo 125441495300087 al 10% (0 al pasar el cursor),
-- la tecla asignada cuando la hay, o 3 puntitos rebotando mientras
-- espera la tecla. A su izquierda, el boton X que la desasigna.
local BIND_W = 64              -- ancho del boton
local BIND_R = 8               -- radio (poco redondeado)
local BIND_ICON_A = 0.1        -- adhesivo al 10% en reposo
local BIND_UNBIND_W = 26       -- ancho del boton X
local BIND_GAP = 10            -- hueco entre el BIND y el switch
local BIND_X_GAP = 8           -- hueco entre la X y el BIND
local BIND_DOT = 5             -- tamano de los puntitos
local BIND_DOT_GAP = 8         -- separacion entre puntitos
local BIND_DOT_UP = 4          -- altura del rebote
local BIND_HOVER = Color3.fromRGB(78, 78, 78)

-- Redimensionado por la esquina inferior derecha (mismo adhesivo
-- que LIBB): solo limite MINIMO, sin maximo. Ese minimo ES el
-- tamano por defecto de la ventana (width/height de :Create):
-- se puede agrandar, pero no encogerse mas de ahi.

-- Slider (marco de 48 SIN recuadro, pista de 14 y pastilla
-- BLANCA opaca de 26x16 que NO cambia al presionar; la
-- pastilla lleva contorno visible y la MISMA sombra que la
-- del toggle)
local ROW_SLIDER_H = 48
local SLIDER_TRACK_H = 14
local SLIDER_KNOB_W, SLIDER_KNOB_H = 26, 16

-- Animaciones (Quart: estilo Apple/iOS; el slider sigue al
-- cursor con un tween corto y lineal, como en LIBB)
local FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local MED = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
-- (el redimension al minimizar usa MIN_T, en la PARTE 2)
local SLIDE = TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
-- perilla del toggle: desplazamiento SUAVE (no de golpe)
local KNOB_T = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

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
	return create("UICorner", { Name = "UICorner", CornerRadius = r }, parent)
end

-- Contorno fino (hairline) blanco: se uso en el recuadro del
-- slider; ahora ninguna fila lo lleva (quedo sin uso y se
-- retiro para no dejar codigo muerto).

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
		s.Name = "UIShadow"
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
-- Switch de 56x26 con perilla de 32x20. La fila NO se
-- ilumina al encender: conserva siempre su color (gris
-- oscuro en reposo, con sus tonos hover/press). La perilla
-- NO cambia de tamano ni de color al presionar o mantener:
-- solo la cambia el ESTADO (gris oscuro en reposo, BLANCA
-- mientras este activada) y se desplaza SUAVE. El cambio
-- ocurre al soltar el clic.
local function makeToggle(bus, parent, opts, order)
	opts = opts or {}
	local name = opts.name or "Toggle"
	local callback = opts.callback
	local value = (opts.default == true)

	-- SIN recuadro: la fila es transparente (solo la etiqueta y
	-- el switch sobre el fondo de la ventana); un cajon ancho con
	-- borde se ve pesado en la ventana
	local row = create("TextButton", {
		Name = "ToggleRow",
		Size = UDim2.new(1, 0, 0, ROW_TOGGLE_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order or 1,
		ZIndex = 3,
	}, parent)

	local label = create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(12, 0),
		-- el texto termina 12 px antes del switch (no lo pisa)
		Size = UDim2.new(1, -92, 1, 0),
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
	-- el switch NO lleva sombra: solo la tiene la perilla

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(value and KNOB_X_ON or KNOB_X_OFF, TOGGLE_H * 0.5),
		Size = UDim2.fromOffset(TOGGLE_KNOB_W, TOGGLE_KNOB_H),
		-- gris oscuro en reposo; la pone BLANCA solo el estado
		-- activado al SOLTAR (NUNCA cambia de tamano)
		BackgroundColor3 = value and WHITE or KNOB_OFF,
		BackgroundTransparency = KNOB_A,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, switch)
	round(10, knob)
	-- sombra SOLO en la perilla: se nota un poco, sin exagerar
	-- (blur 6 al 60%, igual que la del slider)
	attachBlur(knob, 6, 0.6, UDim2.new(0, 0, 0, 3), BLACK)

	-- La perilla NUNCA cambia al presionar: ni de tamano ni de
	-- color (ni transparencia). El color solo lo pone el
	-- ESTADO: gris oscuro en reposo, BLANCA mientras este
	-- activada
	local function knobPaint()
		tween(knob, FAST, {
			BackgroundColor3 = value and WHITE or KNOB_OFF,
			BackgroundTransparency = KNOB_A,
		})
	end

	local function setValue(v, fire)
		if value == v then
			return value
		end
		value = v
		tween(switch, FAST, { BackgroundColor3 = value and SWITCH_ON or SWITCH_OFF })
		-- la perilla se desplaza SUAVE (tween propio, no de golpe)
		tween(knob, KNOB_T, {
			Position = UDim2.fromOffset(value and KNOB_X_ON or KNOB_X_OFF, TOGGLE_H * 0.5),
		})
		-- activada: la perilla se queda BLANCA
		knobPaint()
		if fire then
			safeCall(callback, value)
		end
		return value
	end

	-- como en LIBB: el toggle cambia al soltar el clic
	bus:track(row.MouseButton1Click:Connect(function()
		setValue(not value, true)
	end))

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

	------------------------------------------------------------
	-- BIND · tecla asignada al toggle. Se anyade encima de un
	-- toggle ya creado con handle:Bind(). Orden en la fila:
	--   [ etiqueta ] ....... [ X ][ BIND ][ switch ]
	-- (el BIND a la izquierda del switch y la X a la izquierda
	-- del BIND; la X solo se ve cuando hay tecla asignada)
	------------------------------------------------------------
	local bindBtn, bindIcon, unbindBtn, unbindIcon = nil, nil, nil, nil
	local dots, dotX, dotTweens = {}, {}, {}
	local bindKey = nil        -- Enum.KeyCode / Enum.UserInputType o nil
	local bindListening = false
	local bindCallback = nil
	local bindHover, unbindHover = false, false
	local bindHandle = nil

	local function keyName(k)
		if k == nil then
			return ""
		end
		local ok, n = pcall(function()
			return k.Name
		end)
		if ok and type(n) == "string" and n ~= "" then
			return n
		end
		return tostring(k)
	end

	local function stopDots()
		for i = 1, #dotTweens do
			pcall(function()
				dotTweens[i]:Cancel()
			end)
		end
		dotTweens = {}
		for i = 1, #dots do
			dots[i].Position = UDim2.new(0.5, dotX[i], 0.5, 0)
		end
	end

	-- 3 puntitos redondeados subiendo y bajando suavemente,
	-- escalonados (cada uno empieza 0.1 s despues que el anterior)
	local function startDots()
		stopDots()
		for i = 1, #dots do
			local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad,
				Enum.EasingDirection.InOut)
			local tw = TweenService:Create(dots[i], info, {
				Position = UDim2.new(0.5, dotX[i], 0.5, -BIND_DOT_UP),
			})
			tw:Play()
			table.insert(dotTweens, tw)
		end
	end

	-- 3 estados: sin tecla (el adhesivo), esperando la tecla
	-- (los puntitos) y con tecla (el nombre dentro del boton)
	local function paintBind()
		if not bindBtn then
			return
		end
		if not bindListening then
			stopDots()
		end
		if bindListening then
			bindIcon.Visible = false
			bindBtn.Text = ""
			for i = 1, #dots do
				dots[i].Visible = true
			end
		elseif bindKey ~= nil then
			bindIcon.Visible = false
			for i = 1, #dots do
				dots[i].Visible = false
			end
			bindBtn.Text = keyName(bindKey)
		else
			bindIcon.Visible = true
			for i = 1, #dots do
				dots[i].Visible = false
			end
			bindBtn.Text = ""
		end
		-- la X de desasignar solo se ve con tecla asignada
		local showX = (bindKey ~= nil)
		unbindBtn.Visible = showX
		unbindIcon.ImageTransparency = showX and 0.35 or 1
	end

	-- al pulsar el BIND con tecla asignada solo se CAMBIA de
	-- tecla: quitarla es cosa de la X
	local function assignKey(k)
		if not bindListening then
			return
		end
		bindListening = false
		bindKey = k
		paintBind()
		safeCall(bindCallback, bindKey)
	end

	local function clearKey()
		bindListening = false
		bindKey = nil
		paintBind()
		safeCall(bindCallback, nil)
	end

	function handle:Bind(o)
		o = o or {}
		if bindBtn then
			if o.callback ~= nil then
				bindCallback = o.callback
			end
			return bindHandle
		end
		bindCallback = o.callback

		-- la etiqueta se estrecha para dejar sitio a [X][BIND]
		-- (termina 8 px antes de la X)
		label.Size = UDim2.new(1, -196, 1, 0)

		-- X de desasignar (misma X que la de cerrar la ventana)
		unbindBtn = create("TextButton", {
			Name = "UnbindBtn",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -163, 0.5, 0),
			Size = UDim2.fromOffset(BIND_UNBIND_W, TOGGLE_H),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Visible = false,
			ZIndex = 4,
		}, row)
		unbindIcon = create("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = ICON_CLOSE,
			ImageColor3 = WHITE,
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		}, unbindBtn)

		-- boton BIND: pildora MENOS redondeada que el switch
		-- (radio 8) y del mismo alto (26). Hueco de 10 px con el
		-- switch: NO se pega ni se solapa con el toggle
		bindBtn = create("TextButton", {
			Name = "BindBtn",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -110, 0.5, 0),
			Size = UDim2.fromOffset(BIND_W, TOGGLE_H),
			BackgroundColor3 = SWITCH_OFF,
			BorderSizePixel = 0,
			Text = "",
			Font = FONT_BODY,
			TextColor3 = WHITE,
			TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = false,
			ZIndex = 4,
		}, row)
		round(BIND_R, bindBtn)

		-- adhesivo 125441495300087, bien DENTRO del boton:
		-- al 10% en reposo y a su transparencia normal (0) al
		-- pasar el cursor
		bindIcon = create("ImageLabel", {
			Name = "BindIcon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -16, 1, -8),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = ICON_BIND,
			ImageColor3 = WHITE,
			ImageTransparency = BIND_ICON_A,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		}, bindBtn)

		-- 3 puntitos redondeados (pildora) para la animacion
		for i = 1, 3 do
			local xoff = (i - 2) * (BIND_DOT + BIND_DOT_GAP)
			dotX[i] = xoff
			dots[i] = create("Frame", {
				Name = "Dot" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, xoff, 0.5, 0),
				Size = UDim2.fromOffset(BIND_DOT, BIND_DOT),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 6,
			}, bindBtn)
			round(UDim.new(1, 0), dots[i])
		end

		bus:track(bindBtn.MouseEnter:Connect(function()
			bindHover = true
			tween(bindBtn, FAST, { BackgroundColor3 = BIND_HOVER })
			if not bindKey and not bindListening then
				tween(bindIcon, FAST, { ImageTransparency = 0 })
			end
		end))
		bus:track(bindBtn.MouseLeave:Connect(function()
			bindHover = false
			tween(bindBtn, FAST, { BackgroundColor3 = SWITCH_OFF })
			tween(bindIcon, FAST, { ImageTransparency = BIND_ICON_A })
		end))
		-- pulsar (con o sin tecla) = empezar a esperar la tecla
		bus:track(bindBtn.MouseButton1Click:Connect(function()
			bindListening = true
			paintBind()
			startDots()
		end))

		bus:track(unbindBtn.MouseEnter:Connect(function()
			unbindHover = true
			if unbindBtn.Visible then
				tween(unbindIcon, FAST, { ImageTransparency = 0 })
			end
		end))
		bus:track(unbindBtn.MouseLeave:Connect(function()
			unbindHover = false
			tween(unbindIcon, FAST, { ImageTransparency = 0.35 })
		end))
		-- la X desasigna la tecla del bind
		bus:track(unbindBtn.MouseButton1Click:Connect(function()
			clearKey()
		end))

		-- captura de la tecla (solo mientras el bind escucha):
		-- el propio clic en el BIND NO se captura, para que no se
		-- asigne la tecla del raton por accidente
		bus:track(bindBtn.InputBegan:Connect(function(input)
			if not bindListening then
				return
			end
			local kc = input.KeyCode
			if kc ~= nil and kc ~= Enum.KeyCode.Unknown then
				assignKey(kc)
			end
		end))
		bus:track(UserInputService.InputBegan:Connect(function(input)
			if not bindListening then
				return
			end
			local t = input.UserInputType
			-- no se captura el clic en el propio BIND ni en la X
			if t == MOUSE1 and (bindHover or unbindHover) then
				return
			end
			local kc = input.KeyCode
			if kc ~= nil and kc ~= Enum.KeyCode.Unknown then
				assignKey(kc)
				return
			end
			if t ~= nil and t ~= MOVE and t ~= Enum.UserInputType.None then
				assignKey(t)
			end
		end))

		bindHandle = { Object = bindBtn }
		function bindHandle:Get()
			return bindKey
		end
		function bindHandle:Set(k)
			bindListening = false
			bindKey = k
			paintBind()
			safeCall(bindCallback, bindKey)
			return bindKey
		end
		function bindHandle:Clear()
			clearKey()
			return nil
		end

		if o.default ~= nil then
			bindKey = o.default
		end
		paintBind()
		return bindHandle
	end

	return handle
end

------------------------------------------------------------
-- PARTE 5 · Elemento · Slider (copia de LIBB:AddSlider)
------------------------------------------------------------
-- Marco de 48 SIN recuadro (fondo transparente, sin hairline).
-- Pista de 14 px gris OSCURA (el camino) con encima el PROGRESO
-- de extremos redondeados y degradado ESTATICO negro -> blanco
-- (no se estira: el color derecho es el que toca en esa
-- posicion), que crece con el valor hasta el CENTRO del boton.
-- Pastilla BLANCA opaca de 26x16, FIJA al presionar, con
-- contorno visible y la MISMA sombra que la del toggle.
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
	-- SIN recuadro: la fila no lleva borde ni redondeado (la
	-- pastilla sobresalia del marco; ahora no hay marco)

	create("TextLabel", {
		Name = "Label",
		Position = UDim2.new(0, 14, 0, 0),
		-- el texto termina 8 px antes del valor (no lo pisa)
		Size = UDim2.new(1, -90, 0, 14),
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

	-- pista: capa gris OSCURA de ancho completo (el "camino"),
	-- que NO cambia nunca. Encima va el PROGRESO: una barra de
	-- extremos REDONDOS (mismo radio que la pista) que crece
	-- con el valor hasta el CENTRO del boton y lleva su propio
	-- degradado NEGRO (izquierda) -> BLANCO (derecha).
	local track = create("Frame", {
		Name = "Track",
		Size = UDim2.new(1, -28, 0, SLIDER_TRACK_H),
		Position = UDim2.new(0, 14, 1, -26),
		BackgroundColor3 = BAR_TRACK,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row)
	round(UDim.new(1, 0), track)

	-- El Fill tiene el MISMO ancho que el recorte, pero su
	-- degradado se recalcula en render() para que sea el trozo
	-- ESTATICO de la pista (asi no se estira al crecer)
	local fillClip = create("Frame", {
		Name = "FillClip",
		Size = UDim2.fromOffset(0, SLIDER_TRACK_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 5,
	}, track)
	-- los DOS extremos redondeados: ni el inicio ni el final
	-- del progreso se ven cuadrados
	round(UDim.new(1, 0), fillClip)

	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, fillClip)
	-- el redondeado lo pone el PROPIO Fill (ClipsDescendants
	-- recorta en rectangulo, asi que la esquina redondeada
	-- tiene que llevarla la capa que se ve)
	round(UDim.new(1, 0), fill)

	local fillGrad = create("UIGradient", {
		Name = "ProgressGrad",
		Rotation = 0,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BAR_FILL_A),
			ColorSequenceKeypoint.new(1, BAR_FILL_B),
		}),
	}, fill)

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(SLIDER_KNOB_W, SLIDER_KNOB_H),
		-- BLANCA y opaca (0 de transparencia), fija: no
		-- cambia de tamano ni de color al presionar
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, track)
	round(UDim.new(1, 0), knob)
	-- sombra IGUAL que la de la perilla del toggle
	-- (blur 6 al 60%, offset 3)
	attachBlur(knob, 6, 0.6, UDim2.new(0, 0, 0, 3), BLACK)
	-- contorno VISIBLE siempre (antes solo al presionar)
	create("UIStroke", {
		Name = "Lens",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 1.4,
		Transparency = 0.25,
	}, knob)

	-- hitbox mas alta que la pista para agarrarla comodamente
	local hit = create("TextButton", {
		Name = "Hit",
		Size = UDim2.new(1, -4, 0, 26),
		Position = UDim2.new(0, 2, 1, -27),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 7,
	}, row)

	local pressing = false
	local dragging = false
	local knobTween = nil
	local fillTween = nil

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

	-- el progreso se calcula entero en render(): crece con el
	-- valor hasta el centro del boton, con extremos redondeados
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
		knobTween = tween(knob, SLIDE, { Position = UDim2.new(pct, 0, 0.5, 0) })
		-- el progreso crece con el MISMO tween: la barra sigue
		-- el centro del boton sin despegarse de la pastilla
		local w = 0
		pcall(function() w = track.AbsoluteSize.X end)
		local fw = math.floor(w * pct + 0.5)
		if fillTween then
			pcall(function() fillTween:Cancel() end)
		end
		fillTween = tween(fillClip, SLIDE, { Size = UDim2.fromOffset(fw, SLIDER_TRACK_H) })
		-- el degradado NO se estira: el extremo derecho pasa a
		-- ser el color que le toca en esa posicion de la pista
		fillGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BAR_FILL_A),
			ColorSequenceKeypoint.new(1, fillEnd(pct)),
		})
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

	-- la pastilla es FIJA al presionar: ni tamano, ni color
	-- ni transparencia cambian (solo se registra la pulsacion
	-- para soltarla al dejar de arrastrar)
	local function setLens(on)
		pressing = on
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
	-- si cambia el ancho de la pista, se recoloca el degradado
	bus:track(track:GetPropertyChangedSignal("AbsoluteSize"):Connect(render))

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
-- adhesivos), 2.3 cuerpo (apartados y contenido), 2.4
-- arrastre con inercia, 2.5 ralla (arriba o abajo, una sola
-- forma) y 2.6 apartados en pildora.
function FlowLib:Create(opts)
	opts = opts or {}
	local title = opts.title or "Flow"
	local subtitle = opts.subtitle
	local width = tonumber(opts.width) or WIN_W
	local height = tonumber(opts.height) or WIN_H
	-- ralla: arriba o abajo, pero UNA sola forma (se elige al
	-- crear la ventana con opts.barPos = "top" | "bottom")
	local barBottom = (opts.barPos == "bottom") or (opts.bar == "bottom")
	-- franja que ocupa la ralla SOLO cuando va arriba: la
	-- cabecera y el cuerpo bajan ese hueco
	local stripH = barBottom and 0 or TOP_STRIP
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
	local titleLabel, subtitleLabel, scriptIcon, headerDrag = nil, nil, nil, nil
	local body, bar, barHit = nil, nil, nil
	local grip, gripIcon = nil, nil
	local minBtn, minIcon = nil, nil
	local headBtns = {}
	local barW, wideW = nil, nil
	local barActive, barHover = false, false
	local closing, destroyed, minimized, vis = false, false, false, false
	local setMinimized, closeWindow, syncBar, refreshBar = nil, nil, nil, nil
	local resizing, resizeN = false, 0
	local sizeTween = nil
	-- posicion/tamano GUARDADOS antes de minimizar: la barra
	-- fina se pega arriba y al restaurar vuelve a donde estaba
	local minSX, minSY, minSW, minSH = nil, nil, nil, nil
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
		if grip then
			table.insert(list, { grip, "Visible", show })
		end
		if gripIcon then
			table.insert(list, { gripIcon, "ImageTransparency", show and 0.45 or 1 })
		end
		if subtitleLabel then
			table.insert(list, { subtitleLabel, "TextTransparency", show and 0 or 1 })
		end
		if scriptIcon then
			table.insert(list, { scriptIcon, "ImageTransparency", show and 0 or 1 })
		end
		if winShadow then
			table.insert(list, { winShadow, "Transparency", show and (tonumber(opts.shadowTransparency) or 0.25) or 1 })
		end
		for i = 1, #headBtns do
			local b = headBtns[i]
			-- adhesivo al descubierto: 25% en reposo y opaco
			-- con el cursor encima (apagado si la ventana se va)
			local a = 1
			if show then
				a = b.hov and 0 or HEAD_ICON_A
			end
			table.insert(list, { b.ic, "ImageTransparency", a })
		end
		if show then
			table.insert(list, { grip, "Visible", true })
			table.insert(list, { gripIcon, "ImageTransparency", 0.45 })
		else
			table.insert(list, { grip, "Visible", false })
		end
		if show then
			table.insert(list, { bar, "BackgroundTransparency", barActive and DRAG_BAR_ON or DRAG_BAR_OFF })
		else
			barActive = false
			table.insert(list, { bar, "BackgroundTransparency", DRAG_BAR_OFF })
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

	-- 2.2 · cabecera: icono del script, titulo (con subtitulo
	-- opcional) y los botones de minimizar y cerrar. Baja la
	-- franja de la ralla (stripH) mientras la ralla este
	-- DENTRO de la ventana (con la ralla abajo no hay franja).
	local header = create("Frame", {
		Name = "Header",
		Position = UDim2.fromOffset(0, stripH),
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, main)

	-- zona de arrastre por la cabecera (no tapa los botones)
	headerDrag = create("TextButton", {
		Name = "HeaderDrag",
		Size = UDim2.new(1, -96, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 14,
	}, header)

	-- icono del script, arriba a la izquierda, antes del titulo
	scriptIcon = create("ImageLabel", {
		Name = "ScriptIcon",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(HEAD_ICON, HEAD_ICON),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = ICON_SCRIPT,
		ImageColor3 = WHITE,
		ImageTransparency = 1, -- la trae el fade
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 16,
	}, header)

	titleLabel = create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(52, subtitle and 6 or 0),
		Size = subtitle and UDim2.new(1, -140, 0, 16) or UDim2.new(1, -140, 1, 0),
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
			Position = UDim2.fromOffset(52, 23),
			Size = UDim2.new(1, -140, 0, 14),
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

	-- botones INVISIBLES: sin burbuja, sin anillo y sin
	-- brillo; solo el adhesivo al descubierto y GRANDE (28 px
	-- dentro de un boton de 36, para que se vea con buena
	-- textura), al 25% en reposo y opaco con el cursor
	-- encima. El de cerrar NO cambia de color.
	local function makeHeaderButton(btnName, image, xFromRight)
		local btn = create("TextButton", {
			Name = btnName,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, xFromRight, 0.5, 0),
			Size = UDim2.fromOffset(HEAD_BTN, HEAD_BTN),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1, -- el boton nunca se ve
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 15,
		}, header)

		local ic = create("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(HEAD_ICON, HEAD_ICON),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = image,
			ImageColor3 = WHITE,
			ImageTransparency = 1,     -- la trae el fade
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 16,
		}, btn)

		local state = { b = btn, ic = ic, hov = false }
		table.insert(headBtns, state)

		bus:track(btn.MouseEnter:Connect(function()
			state.hov = true
			if not vis or closing then
				return
			end
			-- la transparencia vuelve a 0: el adhesivo queda opaco
			tween(ic, FAST, { ImageTransparency = 0 })
		end))
		bus:track(btn.MouseLeave:Connect(function()
			state.hov = false
			if not vis or closing then
				return
			end
			tween(ic, FAST, { ImageTransparency = HEAD_ICON_A })
		end))
		return btn, ic
	end

	-- cerrar (X) y minimizar (- / +): con sus adhesivos
	minBtn, minIcon = makeHeaderButton("MinimizeBtn", ICON_MIN, -68)
	local closeBtn = makeHeaderButton("CloseBtn", ICON_CLOSE, -26)

	bus:track(minBtn.MouseButton1Click:Connect(function()
		if not vis or closing then
			return
		end
		if setMinimized then
			setMinimized(not minimized)
		end
	end))
	-- cerrar (X): fade de salida + destruccion (closeWindow)
	bus:track(closeBtn.MouseButton1Click:Connect(function()
		closeWindow()
	end))

	-- 2.3 · cuerpo: apartados + contenido. Es un CanvasGroup
	-- para que todo entre y salga con un solo tween de fade;
	-- se oculta entero al minimizar. Baja la franja de la
	-- ralla (stripH) igual que la cabecera.
	body = create("CanvasGroup", {
		Name = "Body",
		Position = UDim2.new(0, 0, 0, HEADER_H + stripH),
		Size = UDim2.new(1, 0, 1, -(HEADER_H + stripH)),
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
		-- con la ralla arriba ya no cuelga debajo (MARGIN cubre
		-- ese hueco); si va abajo se reserva su sitio. La barra
		-- fina minimizada puede pegarse al borde SUPERIOR (y = 0)
		local extra = barBottom and (DRAG_H + DRAG_GAP) or 0
		local mh = main.Size.Y.Offset + extra + MARGIN
		local ymin = minimized and 0 or MARGIN
		x = math.clamp(x, MARGIN, math.max(MARGIN, vs.X - main.Size.X.Offset - MARGIN))
		y = math.clamp(y, ymin, math.max(ymin, vs.Y - mh - MARGIN))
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
		-- mientras se arrastra, la ralla se apaga
		if refreshBar then
			refreshBar()
		end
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
		-- arrastrando la barra fina: la posicion de restaurar
		-- es donde la dejes
		if minimized then
			minSX, minSY = nx, ny
		end
		posTween = tween(main, DRAG_TWEEN, { Position = UDim2.fromOffset(nx, ny) })
	end

	local function endDrag()
		local st = dragState
		dragState = nil
		if not st then
			return
		end
		-- si el cursor sigue junto a la ralla, vuelve a prenderse
		if refreshBar then
			refreshBar()
		end
		if not st.moved then
			-- clic sin arrastrar: NO restaura. Solo el boton de
			-- maximizar (o Restore) devuelve la ventana
			return
		end
		-- inercia: deslizamiento proporcional al ultimo delta
		local nx, ny = clampPos(st.tx + st.vx * INERTIA_M, st.ty + st.vy * INERTIA_M)
		if minimized then
			minSX, minSY = nx, ny
		end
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

	-- 2.5 · barra de arrastre: ARRIBA (siempre en el borde
	-- superior de la ventana, tambien con la ventana minimizada)
	-- o ABAJO (colgando del borde), segun opts.barPos. En reposo
	-- esta APAGADA: se enciende solo cuando el cursor pasa por la
	-- ralla y se apaga en cuanto se arrastra la ventana.
	barW = math.clamp(math.floor(width * 0.2), 52, 96)
	wideW = barW + 14

	bar = create("Frame", {
		Name = "DragBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(0, 0), -- la fija syncBar
		Size = UDim2.fromOffset(barW, DRAG_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = DRAG_BAR_OFF, -- apagada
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

	-- la barra sigue a la ventana (Position/Size en offset):
	-- ARRIBA en el borde superior (siempre, tambien con la
	-- ventana minimizada: no se sale por encima de la pantalla)
	-- o ABAJO colgando del borde, segun opts.barPos. `info`
	-- anima el cambio (minimizar/restaurar).
	syncBar = function(info)
		if not main or not bar or resizing then
			return
		end
		local cx = main.Position.X.Offset + math.floor(main.Size.X.Offset * 0.5)
		local top = main.Position.Y.Offset
		local by = 0
		if barBottom then
			by = top + main.Size.Y.Offset + DRAG_GAP
		else
			-- siempre en el borde superior de la ventana: con la
			-- ventana minimizada (pegada arriba) la ralla NO se
			-- sale por encima del borde de la pantalla
			by = top + DRAG_IN
		end
		local ph = UDim2.fromOffset(cx, by + math.floor(DRAG_H * 0.5))
		if info then
			tween(bar, info, { Position = UDim2.fromOffset(cx, by) })
			tween(barHit, info, { Position = ph })
		else
			bar.Position = UDim2.fromOffset(cx, by)
			barHit.Position = ph
		end
	end

	-- encendido solo con el cursor cerca y sin estar arrastrando
	refreshBar = function()
		if closing or destroyed or not vis or not bar then
			return
		end
		local act = barHover and not dragState
		if act == barActive then
			return
		end
		barActive = act
		tween(bar, FAST, {
			Size = UDim2.fromOffset(act and wideW or barW, DRAG_H),
			BackgroundTransparency = act and DRAG_BAR_ON or DRAG_BAR_OFF,
		})
	end

	bus:track(barHit.MouseEnter:Connect(function()
		if closing or destroyed then
			return
		end
		barHover = true
		refreshBar()
	end))
	bus:track(barHit.MouseLeave:Connect(function()
		if closing or destroyed then
			return
		end
		barHover = false
		refreshBar()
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

	-- 2.4b · REDIMENSIONADO por la esquina INFERIOR DERECHA.
	-- Mismo adhesivo que LIBB (rbxthumb 82041111650203, rect
	-- 320x320); crece hacia ABAJO/DERECHA sin recentrar y sin
	-- maximo (solo el minimo). Se arrastra mientras se mantiene
	-- pulsado, como el resto de la ventana.
	local resizeState = nil
	grip = create("TextButton", {
		Name = "ResizeGrip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2),
		Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 17,
	}, main)
	gripIcon = create("ImageLabel", {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = ICON_RESIZE,
		ImageColor3 = WHITE,
		ImageTransparency = 0.45,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 18,
	}, grip)
	-- el recorte del thumb: el mismo que usa LIBB
	pcall(function()
		gripIcon.ImageRectOffset = Vector2.new(50, 50)
		gripIcon.ImageRectSize = Vector2.new(320, 320)
	end)

	bus:track(grip.MouseEnter:Connect(function()
		if not vis or closing then
			return
		end
		tween(gripIcon, FAST, { ImageTransparency = 0.15 })
	end))
	bus:track(grip.MouseLeave:Connect(function()
		if closing or resizeState then
			return
		end
		tween(gripIcon, FAST, { ImageTransparency = 0.45 })
	end))
	bus:track(grip.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if (t ~= MOUSE1 and t ~= TOUCH) or closing or destroyed or minimized then
			return
		end
		if posTween then
			pcall(function() posTween:Cancel() end)
			posTween = nil
		end
		resizeState = {
			mx = input.Position.X,
			my = input.Position.Y,
			w = main.Size.X.Offset,
			h = main.Size.Y.Offset,
		}
	end))
	bus:addDrag(function(input)
		local st = resizeState
		if not st then
			return
		end
		local w = st.w + (input.Position.X - st.mx)
		local h = st.h + (input.Position.Y - st.my)
		-- limite MINIMO = el tamano por defecto de ESTA
		-- ventana (width/height de :Create): se puede
		-- agrandar, pero no encogerse mas de ahi
		w = math.max(width, w)
		h = math.max(height, h)
		resizeN = resizeN + 1
		tween(main, FAST, { Size = UDim2.fromOffset(w, h) })
		syncBar()
	end)
	bus:addRelease(function()
		if not resizeState then
			return
		end
		resizeState = nil
		tween(gripIcon, FAST, { ImageTransparency = 0.45 })
		syncBar()
	end)

	-- franja de la ralla: con la ralla ARRIBA dentro de la
	-- ventana, la cabecera y el cuerpo bajan stripH px; al
	-- minimizar se quita la franja y todo vuelve a subir (la
	-- barra fina lleva solo la cabecera). Con la ralla abajo no
	-- hay franja (stripH = 0).
	local function applyStrip(on, info)
		local h = (on and stripH) or 0
		local hdr = { Position = UDim2.fromOffset(0, h) }
		local bod = {
			Position = UDim2.fromOffset(0, h + HEADER_H),
			Size = UDim2.new(1, 0, 1, -(h + HEADER_H)),
		}
		if info then
			tween(header, info, hdr)
			tween(body, info, bod)
		else
			for k, v in pairs(hdr) do
				header[k] = v
			end
			for k, v in pairs(bod) do
				body[k] = v
			end
		end
	end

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
		resizeN = resizeN + 1
		local myN = resizeN
		-- la ralla se queda en su sitio (borde de la ventana)
		syncBar(MIN_T)
		resizing = true
		-- la cabecera y el cuerpo bajan/suben la franja
		applyStrip(not m, MIN_T)
		-- con la ventana minimizada el subtitulo NO se ve (la
		-- barra fina solo lleva el titulo)
		if subtitleLabel then
			tween(subtitleLabel, MIN_T, { TextTransparency = m and 1 or 0 })
		end
		if m then
			-- guarda donde estaba y como estaba para volver
			body.Visible = false
			minSX = main.Position.X.Offset
			minSY = main.Position.Y.Offset
			minSW = main.Size.X.Offset
			minSH = main.Size.Y.Offset
			-- BARRA FINA pegada al borde SUPERIOR de la
			-- pantalla: mismo ancho que la ventana y Y = 0.
			-- NO se convierte en pildora/isla ni se centra
			sizeTween = tweenOnce(main, MIN_T, { Size = UDim2.fromOffset(minSW, MIN_H) }, function(status)
				if resizeN == myN then
					resizing = false
					if status ~= "Cancelled" then
						syncBar()
					end
				end
			end)
			tween(main, MIN_T, { Position = UDim2.fromOffset(minSX, 0) })
		else
			-- vuelve a la posicion y al tamano que tenia
			local rw = minSW or width
			local rh = minSH or height
			local rx = minSX or main.Position.X.Offset
			local ry = minSY or main.Position.Y.Offset
			sizeTween = tweenOnce(main, MIN_T, { Size = UDim2.fromOffset(rw, rh) }, function(status)
				if resizeN == myN then
					resizing = false
					if status ~= "Cancelled" then
						syncBar()
					end
				end
				if status == "Cancelled" then
					return
				end
				if not minimized and not closing and body then
					body.Visible = true
				end
			end)
			tween(main, MIN_T, { Position = UDim2.fromOffset(rx, ry) })
		end
	end

	-- scrollbar custom al estilo LIBB: riel blanco al 95% de
	-- 5 px, pulgar GRIS (200,200,200) al 55% arrastrable y
	-- zona de clic en toda la pista (salta el scroll ahi)
	local function attachScrollbar(scroll, host)
		local trackS = create("Frame", {
			Name = "ScrollTrack",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.new(0, 5, 1, -12),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.95,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = 6,
			Visible = false,
		}, host)
		round(UDim.new(1, 0), trackS)
		local thumb = create("Frame", {
			Name = "Thumb",
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundColor3 = Color3.fromRGB(200, 200, 200),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			ZIndex = 9,
		}, trackS)
		round(UDim.new(1, 0), thumb)

		-- zona de clic de la pista (grip como en LIBB): un
		-- click salta el scroll ahi y arrastra desde el centro
		local grip = create("TextButton", {
			Name = "TrackHit",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Active = true,
			ZIndex = 8,
		}, trackS)

		local function update()
			local canvas = scroll.AbsoluteCanvasSize.Y
			local visible = scroll.AbsoluteWindowSize.Y
			local trackH = math.max(1, host.AbsoluteSize.Y - 12)
			if canvas <= visible + 1 then
				trackS.Visible = false
				return
			end
			trackS.Visible = true
			local th = math.max(26, trackH * math.min(1, visible / canvas))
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

		-- pulgar: se arrastra con el offset agarrado; la pista
		-- (grip) salta el scroll ahi y sigue arrastrando desde
		-- el centro del pulgar, como en LIBB
		local thumbDrag = nil
		thumb.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == MOUSE1 or t == TOUCH then
				thumbDrag = input.Position.Y - thumb.AbsolutePosition.Y
			end
		end)
		grip.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == MOUSE1 or t == TOUCH then
				thumbDrag = thumb.AbsoluteSize.Y * 0.5
				setFromY(input.Position.Y, thumbDrag)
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

		task.defer(update)
		return update
	end

	-- 2.7 · apartados: pildora horizontal con adhesivo arriba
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
			Color = BORDER_COLOR,   -- gris oscuro, como el de la ventana
			Thickness = 1,
			Transparency = 0.25,
		}, pill)
		-- contorno gris SOLO por debajo y por las 2 esquinas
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
				ImageColor3 = WHITE,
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
			-- fondo: negro solido en reposo, un pelin mas claro
			-- con el cursor; al activarse NO se pone un color
			-- solido: se pone el blanco al 25% de opacidad (ahi
			-- el texto y el adhesivo se ponen en negro)
			local bg, bt = TAB_BG, 0
			if selected then
				bg, bt = TAB_ACTIVE_COLOR, TAB_ACTIVE_A
			elseif hover then
				bg, bt = TAB_BG_HOVER, 0
			end
			tween(pill, MED, { BackgroundColor3 = bg, BackgroundTransparency = bt })
			local strokeT = 0.25
			if selected then
				strokeT = 0
			elseif hover then
				strokeT = 0.1
			end
			tween(pillStroke, MED, { Transparency = strokeT })
			local txt = selected and 0 or (hover and 0.15 or 0.35)
			local col = selected and BLACK or WHITE
			tween(lbl, MED, { TextTransparency = txt, TextColor3 = col })
			if iconIsImage then
				tween(icon, MED, { ImageTransparency = txt, ImageColor3 = col })
			else
				tween(icon, MED, { TextTransparency = txt, TextColor3 = col })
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
		-- una fila SOLO de BIND (sin toggle): util para asignar
		-- una tecla a algo que no es un interruptor
		function tab:Bind(o)
			local t = buildToggle(bus, scroll, { name = (o and o.name) or "Bind" }, takeOrder())
			return t:Bind(o)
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
		-- con la ventana minimizada, esa es la posicion de la
		-- barra fina y tambien de la restauracion
		if minimized then
			minSX, minSY = cx, cy
		end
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

