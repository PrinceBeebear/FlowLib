--[[
============================================================
 Prueba de FlowLib Â· v1.0.0
============================================================
 Script de prueba completo para la LIB nueva. Carga la LIB
 desde el RAW de prueba, crea una ventana con todo lo que
 hay hoy (apartados, partes, toggle, slider) y ejecuta una
 baterÃ­a de comprobaciones automÃ¡ticas en consola.

 Cada prueba imprime  [OK]  o  [FALLA]  y al final un
 resumen. Si algo falla no se rompe nada: se captura todo
 con pcall.

 Las pruebas que necesitan disparar eventos (clics y
 arrastres) se marcan [SALTA] en los entornos donde las
 seÃ±ales RBXScriptSignal no tienen :Fire (Roblox real): ahÃ­
 solo se comprueba estructura, adhesivos y API. Nunca se
 indexa .Fire en un RBXScriptSignal: se detecta el tipo con
 typeof/type y, si no es el entorno de pruebas, no se toca.

 Al final (paso 11) queda una ventana de inspecciÃ³n ABIERTA
 en pantalla, para que puedas ver y probar la LIB; ciÃ©rrala
 con su botÃ³n cuando quieras.

 RAW de prueba:
   https://raw.githubusercontent.com/PrinceBeebear/FlowLib/refs/heads/main/FW.lua
============================================================
--]]

local RAW = "https://raw.githubusercontent.com/PrinceBeebear/FlowLib/refs/heads/main/FW.lua"

--------------------------------------------------------------------
-- Utilidades de prueba
--------------------------------------------------------------------
local passed, failed = 0, 0

local function ok(cond, msg)
	if cond then
		passed = passed + 1
		print("  [OK]    " .. msg)
	else
		failed = failed + 1
		print("  [FALLA] " .. msg)
	end
end

local function section(name)
	print("\n== " .. name .. " ==")
end

-- Ejuta todo dentro de pcall: nada rompe el resto del script
local function step(msg, fn)
	local success, err = pcall(fn)
	if not success then
		failed = failed + 1
		print("  [FALLA] " .. msg .. " -> error: " .. tostring(err))
	end
	return success
end

-- Entrada falsa para disparar eventos de la LIB (se usa desde la 5)
local MOUSE1 = Enum.UserInputType.MouseButton1
local MOVE = Enum.UserInputType.MouseMovement

local function fakeInput(utype, x, y)
	return { UserInputType = utype, Position = { X = x, Y = y } }
end

-- Â¿Se pueden disparar eventos en este entorno?
--
-- En Roblox la seÃ±al es un "RBXScriptSignal": NO tiene :Fire y
-- indexarla para mirarlo lanza "Key 'Fire' not found in table
-- 'RBXScriptSignal<...>'". Por eso primero se mira el TIPO con
-- typeof/type (sin tocar la seÃ±al) y solo en los stubs de
-- prueba, que son tablas con un campo Fire, se comprueba ese
-- campo. Si el entorno no es el de pruebas, SIM queda en false
-- y no se vuelve a indexar ninguna seÃ±al.
local SIM = false
do
	local sig = nil
	local okGet = pcall(function()
		sig = game:GetService("UserInputService").InputEnded
	end)
	if okGet and sig ~= nil then
		local t = nil
		if typeof ~= nil then
			pcall(function() t = typeof(sig) end)
		end
		if t == nil then
			t = type(sig)
		end
		-- en Roblox t es "RBXScriptSignal" (o userdata): ahi, nada
		if t ~= "RBXScriptSignal" and type(sig) == "table" then
			local okSig, fn = pcall(function()
				return sig.Fire
			end)
			SIM = okSig and type(fn) == "function"
		end
	end
end

-- Dispara un evento SOLO si el entorno lo permite (SIM). Fuera
-- de los stubs de prueba devuelve false sin indexar la seÃ±al,
-- asÃ­ que en Roblox nunca aparece el error de "Fire".
local function fire(sig, ...)
	if not SIM or sig == nil then
		return false
	end
	local okSig, fn = pcall(function()
		return sig.Fire
	end)
	if not okSig or type(fn) ~= "function" then
		return false
	end
	fn(sig, ...)
	return true
end

local skipped = 0
local function skip(msg)
	skipped = skipped + 1
	print("  [SALTA] " .. msg .. " (este entorno no deja disparar eventos)")
end

--------------------------------------------------------------------
-- 1) Carga de la LIB desde el RAW de prueba
--------------------------------------------------------------------
section("1. Carga de la LIB")

local FlowLib = nil
local loadOk, loadErr = pcall(function()
	FlowLib = loadstring(game:HttpGet(RAW))()
end)

if not loadOk or type(FlowLib) ~= "table" then
	print("  [FALLA] No se pudo cargar la LIB desde el RAW")
	print("          " .. tostring(loadErr or "el chunk no devolviÃ³ una tabla"))
	print("\nRESULTADO: ERROR DE CARGA (" .. failed .. " fallos)")
	return
end

ok(true, "LIB cargada desde el RAW de prueba")
ok(FlowLib.Version == "1.0.0", "FlowLib.Version == 1.0.0 (es " .. tostring(FlowLib.Version) .. ")")
ok(type(FlowLib.Create) == "function", "FlowLib:Create existe")

--------------------------------------------------------------------
-- 2) Ventana con todo el contenido de la v1
--------------------------------------------------------------------
section("2. Crear ventana")

local cerrada = false
local ui = nil

step("FlowLib:Create", function()
	ui = FlowLib:Create({
		title = "Flow",
		subtitle = "Prueba de la LIB",
		width = 470,
		height = 400,
		singleton = "FlowLibPrueba",
		onClose = function()
			cerrada = true
		end,
	})
end)

ok(type(ui) == "table", "Create devolviÃ³ el handle ui")
if type(ui) ~= "table" then
	print("\nRESULTADO: " .. failed .. " fallo(s)")
	return
end

ok(ui.Object ~= nil, "ui.Object (frame raÃ­z) existe")
ok(ui.Gui ~= nil and ui.Gui.ClassName == "ScreenGui", "ui.Gui es un ScreenGui")
ok(_G.FlowLibPrueba == ui, "singleton registrado en _G.FlowLibPrueba")

--------------------------------------------------------------------
-- 3) Apartados (pÃ­ldoras)
--------------------------------------------------------------------
section("3. Apartados")

local tGeneral, tCombate, tAjustes
step("ui:Tab", function()
	tGeneral = ui:Tab({ name = "General" })
	tCombate = ui:Tab({ name = "Combate" })
	tAjustes = ui:Tab({ name = "Ajustes", icon = "rbxassetid://76649586964448" })
end)

ok(tGeneral ~= nil and tCombate ~= nil and tAjustes ~= nil, "3 apartados creados")
ok(#ui.Tabs == 3, "ui.Tabs tiene 3 (tiene " .. #ui.Tabs .. ")")
ok(tGeneral.Name == "General", "tGeneral.Name == 'General'")
ok(tGeneral.Object ~= nil and tGeneral.Object.ClassName == "TextButton", "la pÃ­ldora es un TextButton")

-- cambio de apartado (esto tambiÃ©n dispara la animaciÃ³n de burbuja)
if SIM then
	step("cambio de apartado", function()
		fire(tCombate.Object.MouseButton1Click)
		fire(tAjustes.Object.MouseButton1Click)
		fire(tGeneral.Object.MouseButton1Click)
	end)
	ok(true, "cambio entre los 3 apartados sin errores")
else
	skip("cambio de apartado con clics")
end

--------------------------------------------------------------------
-- 4) Partes, Toggle y Slider
--------------------------------------------------------------------
section("4. Partes, toggle y slider")

local parte = nil
local toggle = nil
local slider = nil
local ultimaCbToggle = nil
local ultimaCbSlider = nil

step("tab:Part / Toggle / Slider", function()
	parte = tGeneral:Part({ name = "Ajustes generales" })
	toggle = parte:Toggle({
		name = "Modo seguro",
		default = false,
		callback = function(v)
			ultimaCbToggle = v
		end,
	})
	slider = parte:Slider({
		name = "Volumen",
		min = 0,
		max = 100,
		default = 50,
		step = 1,
		callback = function(v)
			ultimaCbSlider = v
		end,
	})
end)

ok(type(parte) == "table", "Part creada")
ok(type(toggle) == "table", "Toggle creado")
ok(type(slider) == "table", "Slider creado")
ok(toggle:Get() == false, "toggle arranca en false")
ok(slider:Get() == 50, "slider arranca en 50 (es " .. tostring(slider:Get()) .. ")")

-- ---- visuals: perilla del toggle y barra del slider ----

local filaT = toggle.Object

-- ---- BIND (tecla asignada al toggle) ----
local ultimaCbBind = nil
local bindHandle = nil
step("handle:Bind", function()
	bindHandle = toggle:Bind({
		callback = function(k)
			ultimaCbBind = k
		end,
	})
end)
local filaT = toggle.Object

ok(type(bindHandle) == "table", "handle:Bind devolvió un handle")
if bindHandle then
	ok(bindHandle:Get() == nil, "BIND arranca sin tecla")
	local btn = filaT and filaT:FindFirstChild("BindBtn")
	ok(btn ~= nil, "el toggle tiene botón BIND")
	local swT0 = filaT and filaT:FindFirstChild("Switch")
	if btn and swT0 then
		-- el BIND deja hueco con el switch (no se pega ni se
		-- solapa con el toggle)
		ok(btn.Position.X.Offset + btn.Size.X.Offset / 2
			< swT0.Position.X.Offset - swT0.Size.X.Offset / 2,
			"el BIND deja hueco con el toggle")
	end
	local unbind = filaT and filaT:FindFirstChild("UnbindBtn")
	ok(unbind ~= nil and unbind.Visible == false,
		"el botón X está oculto sin tecla asignada")
	local icon = btn and btn:FindFirstChild("BindIcon")
	ok(icon ~= nil and icon.Image == "rbxassetid://125441495300087",
		"el adhesivo del BIND es 125441495300087")
	if icon then
		ok(math.abs(icon.ImageTransparency - 0.1) < 1e-6,
			"el adhesivo del BIND arranca al 10%")
	end
	local dot1 = btn and btn:FindFirstChild("Dot1")
	local dot3 = btn and btn:FindFirstChild("Dot3")
	ok(dot1 ~= nil and dot3 ~= nil, "el BIND tiene los 3 puntitos")
	if dot1 and dot3 then
		ok(dot1.Size.X.Offset == 5 and dot3.Size.X.Offset == 5,
			"los puntitos miden 5 px")
	end
	-- pulsar el BIND empieza a escuchar la tecla
	if SIM and btn then
		fire(btn.MouseButton1Click)
		ok(dot1 ~= nil and dot1.Visible == true, "al pulsar se ven los puntitos")
		local input = { UserInputType = MOVE, Position = { X = 0, Y = 0 }, KeyCode = Enum.KeyCode.E }
		fire(game:GetService("UserInputService").InputBegan, input)
		ok(bindHandle:Get() == Enum.KeyCode.E,
			"asigna la tecla E (da " .. tostring(bindHandle:Get()) .. ")")
		ok(dot1 ~= nil and dot1.Visible == false, "asignada, los puntitos desaparecen")
		ok(btn.Text == "E", "el nombre de la tecla se ve dentro del botón")
		ok(unbind ~= nil and unbind.Visible == true,
			"con tecla asignada, el botón X se hace visible")
	end
	-- Set() y Clear()
	bindHandle:Set(Enum.KeyCode.Q)
	ok(bindHandle:Get() == Enum.KeyCode.Q, "bindHandle:Set cambia la tecla")
	bindHandle:Clear()
	ok(bindHandle:Get() == nil, "bindHandle:Clear quita la tecla")
end






local swT = filaT and filaT:FindFirstChild("Switch")
local knobT = swT and swT:FindFirstChild("Knob")
ok(knobT ~= nil, "el toggle tiene perilla")
if knobT then
	ok(knobT.Size.X.Offset == 32 and knobT.Size.Y.Offset == 20,
		"la perilla mide 32x20 (no crece)")
	-- umbral con Color3 de referencia (funciona igual con la
	-- escala 0-1 de Roblox y con la del stub)
	local refBlanco = Color3.fromRGB(255, 255, 255).R
	local refGris = Color3.fromRGB(128, 128, 128).R
	ok(knobT.BackgroundColor3.R < refGris,
		"apagada, la perilla estÃ¡ gris oscuro (R=" ..
			string.format("%.3f", knobT.BackgroundColor3.R) .. ")")
	if SIM then
		-- mantener pulsada: solo cambia de color (no de tamaÃ±o)
		fire(filaT.InputBegan, fakeInput(MOUSE1, 0, 0))
		ok(knobT.BackgroundColor3.R < refGris,
			"al mantenerla la perilla NO se pone blanca")
		ok(knobT.Size.X.Offset == 32 and knobT.Size.Y.Offset == 20,
			"al mantenerla NO cambia de tamaÃ±o")
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 0, 0))
		ok(knobT.BackgroundColor3.R < refGris,
			"al soltar vuelve a gris (sigue apagada)")
	end
end

local filaS = slider.Object
ok(filaS.Size.Y.Offset == 48, "la fila del slider mide 48 px (mÃ¡s alta)")
ok(filaS:FindFirstChild("Hairline") == nil and filaS:FindFirstChild("UICorner") == nil,
	"la fila del slider NO tiene recuadro (sin hairline ni redondeado)")
local trackS = filaS:FindFirstChild("Track")
ok(trackS ~= nil and trackS.Size.Y.Offset == 14, "la pista del slider mide 14 px")
local fillClip = trackS and trackS:FindFirstChild("FillClip")
local fillS = fillClip and fillClip:FindFirstChild("Fill")
ok(fillS ~= nil, "el slider tiene su barra de progreso (Fill)")
if fillS then
	-- ClipsDescendants recorta en rectangulo: el redondeado
	-- lo tiene que llevar la propia barra
	ok(fillS:FindFirstChild("UICorner") ~= nil,
		"la barra de progreso es redondeada (UICorner)")
	local grad = fillS:FindFirstChild("ProgressGrad")
	-- ColorSequenceKeypoint se llama .Value en Roblox; los
	-- stubs antiguos lo llamaban .Color (se aceptan los dos)
	local kp = grad ~= nil and grad.Color ~= nil and grad.Color.Keypoints or nil
	local c1 = kp and kp[1] and (kp[1].Value or kp[1].Color) or nil
	local c2 = kp and kp[2] and (kp[2].Value or kp[2].Color) or nil
	local refN = Color3.fromRGB(0, 0, 0).R
	local refB = Color3.fromRGB(255, 255, 255).R
	ok(c1 ~= nil and c1.R == refN and c1.G == refN and c1.B == refN,
		"degradado del progreso: negro a la izquierda")
	-- al 50% el extremo derecho NO llega a blanco: se ve el
	-- trozo estatico de la pista (el degradado no se estira)
	ok(c2 ~= nil
		and math.abs(c2.R - refB * 0.5) < refB * 0.02
		and math.abs(c2.G - refB * 0.5) < refB * 0.02
		and math.abs(c2.B - refB * 0.5) < refB * 0.02,
		"el degradado no se estira (derecha al 50%)")
	local knobS = trackS:FindFirstChild("Knob")
	ok(knobS ~= nil, "el slider tiene pastilla")
	if knobS then
		ok(knobS.AnchorPoint.X == 0.5 and knobS.Position.X.Scale == 0.5,
			"la pastilla se centra en su ancla (sigue al botÃ³n)")
		ok(math.abs(knobS.BackgroundTransparency) < 1e-6,
			"la pastilla es opaca (transparencia 0)")
		ok(knobS.BackgroundColor3.R == Color3.fromRGB(255, 255, 255).R
			and knobS.BackgroundColor3.G == Color3.fromRGB(255, 255, 255).G,
			"la pastilla es BLANCA")
		local lensS = knobS:FindFirstChild("Lens")
		ok(lensS ~= nil and lensS.Transparency < 1,
			"la pastilla lleva contorno visible")
		ok(knobS:FindFirstChild("UIShadow") ~= nil,
			"la pastilla lleva sombra como la del toggle")
	end
	-- el progreso llega hasta el centro de la pastilla (65% no,
	-- este slider estÃ¡ al 50%: la mitad exacta de la pista)
	if SIM and trackS.AbsoluteSize.X > 0 then
		local esperado = math.floor(trackS.AbsoluteSize.X * 0.5 + 0.5)
		ok(fillClip.Size.X.Offset == esperado,
			"el progreso llega al centro del botÃ³n (" .. esperado .. " px)")
	end
end

-- toggle directo en el apartado (sin parte)
local toggleDirecto = nil
step("tab:Toggle directo", function()
	toggleDirecto = tCombate:Toggle({ name = "Anti-lag", default = true })
end)
ok(toggleDirecto ~= nil and toggleDirecto:Get() == true, "toggle directo en true")

--------------------------------------------------------------------
-- 5) API de los elementos
--------------------------------------------------------------------
section("5. API de toggle y slider")

-- toggle
toggle:Set(true)
ok(toggle:Get() == true, "toggle:Set(true)")
ok(ultimaCbToggle == true, "callback del toggle se disparÃ³ con true")
if SIM then
	-- la perilla se pone blanca al activarse (sin crecer)
	local k2 = toggle.Object:FindFirstChild("Switch")
	k2 = k2 and k2:FindFirstChild("Knob")
	ok(k2 ~= nil and k2.BackgroundColor3.R == Color3.fromRGB(255, 255, 255).R
		and k2.Size.X.Offset == 32,
		"activada, la perilla se queda blanca y del mismo tamaÃ±o")
end
toggle:Set(true, true) -- silencioso: no debe disparar callback
ok(toggle:Get() == true, "toggle:Set(true, true) silencioso")
ok(ultimaCbToggle == true, "el callback silencioso NO se disparÃ³")
toggle:Toggle()
ok(toggle:Get() == false, "toggle:Toggle() invierte a false")
ok(ultimaCbToggle == false, "callback se disparÃ³ con false")

-- slider (clamp + callback)
slider:Set(80)
ok(math.abs(slider:Get() - 80) < 1e-6, "slider:Set(80)")
ok(ultimaCbSlider == 80, "callback del slider se disparÃ³ con 80")
slider:Set(-50)
ok(slider:Get() == 0, "slider recorta al mÃ­nimo (da " .. tostring(slider:Get()) .. ")")
slider:Set(9999)
ok(slider:Get() == 100, "slider recorta al mÃ¡ximo (da " .. tostring(slider:Get()) .. ")")

-- slider con paso y formato
local sens = nil
step("slider con step/format", function()
	sens = tAjustes:Slider({
		name = "Sensibilidad",
		min = 0.1,
		max = 2,
		default = 1,
		step = 0.1,
		format = function(v)
			return string.format("%.2f", v)
		end,
	})
end)
ok(sens ~= nil, "slider con formato creado")
if sens then
	-- Set() es exacto: recorta a min/max pero NO aplica el paso
	-- (el paso se aplica solo al arrastrar; asÃ­ puedes restaurar
	-- un valor guardado tal cual)
	sens:Set(1.35)
	ok(math.abs(sens:Get() - 1.35) < 1e-6, "Set(1.35) es exacto sin snap (da " .. tostring(sens:Get()) .. ")")
	sens:Set(5)
	ok(sens:Get() == 2, "Set(5) recorta al mÃ¡ximo 2 (da " .. tostring(sens:Get()) .. ")")

	-- al ARRRASTRAR sÃ­ aplica el paso (0.1 -> valores en la rejilla)
	local hit = sens.Object:FindFirstChild("Hit")
	if not hit then
		ok(false, "no se encontrÃ³ el Hit del slider de sensibilidad")
	elseif SIM then
		fire(hit.InputBegan, fakeInput(MOUSE1, 210, 400))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 333, 400))
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 333, 400))
		local v = sens:Get()
		local grilla = math.floor(v * 10 + 0.5) / 10
		ok(math.abs(v - grilla) < 1e-6, "al arrastar respeta step 0.1 (da " .. tostring(v) .. ")")
		ok(v >= 0.1 and v <= 2, "el valor arrastrado queda entre 0.1 y 2 (da " .. tostring(v) .. ")")
	else
		skip("arrastre del slider de sensibilidad")
	end
end

--------------------------------------------------------------------
-- 6) InteracciÃ³n real (eventos de entrada)
--------------------------------------------------------------------
section("6. InteracciÃ³n con eventos")

if SIM then
	step("interacciÃ³n toggle", function()
		local row = toggle.Object
		fire(row.MouseEnter)
		fire(row.InputBegan, fakeInput(MOUSE1, 300, 200)) -- presiÃ³n: contorno
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 300, 200))
		fire(row.MouseButton1Click) -- al soltar el clic, como en LIBB
		fire(row.MouseLeave)
	end)
	ok(toggle:Get() == true, "clic en la fila del toggle lo encendiÃ³")

	step("interacciÃ³n slider (arrastre)", function()
		local hit = slider.Object:FindFirstChild("Hit")
		if not hit then
			error("no se encontrÃ³ el Hit del slider")
		end
		fire(hit.InputBegan, fakeInput(MOUSE1, 200, 300))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 350, 300))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 9999, 300)) -- fuera de rango
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 9999, 300))
	end)
	ok(slider:Get() == 100, "arrastrar hasta el final da 100 (da " .. tostring(slider:Get()) .. ")")

	step("interacciÃ³n barra de arrastre", function()
		-- la ralla cuelga del ScreenGui (fuera de la ventana), arriba
		local dragBar = ui.Gui:FindFirstChild("DragBar")
		if not dragBar then
			error("no se encontrÃ³ DragBar")
		end
		local dragHit = ui.Gui:FindFirstChild("DragHit")
		if not dragHit then
			error("no se encontrÃ³ DragHit")
		end
		fire(dragHit.MouseEnter)
		fire(dragHit.InputBegan, fakeInput(MOUSE1, 500, 700))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 560, 730))
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 560, 730))
		fire(dragHit.MouseLeave)
	end)
	ok(true, "barra de arrastre sin errores")

	step("arrastre por la cabecera", function()
		local header = ui.Object:FindFirstChild("Header")
		local headerDrag = header and header:FindFirstChild("HeaderDrag")
		if not headerDrag then
			error("no se encontrÃ³ HeaderDrag")
		end
		fire(headerDrag.InputBegan, fakeInput(MOUSE1, 400, 300))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 450, 340))
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 450, 340))
	end)
	ok(true, "arrastre por cabecera sin errores")
else
	skip("interacciÃ³n toggle / slider / ralla / cabecera")
end

--------------------------------------------------------------------
-- 7) TÃ­tulo, minimizar y restaurar
--------------------------------------------------------------------
section("7. TÃ­tulo y minimizar")

ui:SetTitle("Flow Â· prueba")
ok(ui:GetTitle() == "Flow Â· prueba", "SetTitle / GetTitle")

ui:Minimize()
ok(ui:IsMinimized() == true, "ui:Minimize() -> IsMinimized true")
ui:Restore()
ok(ui:IsMinimized() == false, "ui:Restore() -> IsMinimized false")
ui:ToggleMinimize()
ok(ui:IsMinimized() == true, "ui:ToggleMinimize() minimiza")
ui:ToggleMinimize()
ok(ui:IsMinimized() == false, "ui:ToggleMinimize() restaura")

-- botÃ³n de cabecera: adhesivos, icono del script y cambio de estado
local minBtn, minIcon, closeIcon = nil, nil, nil
step("botones de cabecera", function()
	local header = ui.Object:FindFirstChild("Header")
	minBtn = header and header:FindFirstChild("MinimizeBtn")
	local closeBtn = header and header:FindFirstChild("CloseBtn")
	if not minBtn or not closeBtn then
		error("faltan MinimizeBtn o CloseBtn")
	end
	-- con la ventana minimizada: BARRA FINA pegada al borde
	-- SUPERIOR (no pildora centrada), sin subtitulo
	local wAntes = ui.Object.Size.X.Offset
	local yAntes = ui.Object.Position.Y.Offset
	ui:Minimize()
	ok(ui.Object.Size.Y.Offset == 50, "minimizada mide 50 px de alto")
	ok(ui.Object.Size.X.Offset == wAntes, "minimizada conserva el ancho (barra fina)")
	ok(ui.Object.Position.Y.Offset == 0, "minimizada se pega al borde SUPERIOR (Y = 0)")
	ok(ui.Object.Position.Y.Offset < yAntes or yAntes == 0,
		"minimizada sube hasta arriba del todo")
	local subt = header:FindFirstChild("Subtitle")
	if subt then
		ok(subt.TextTransparency >= 0.99, "minimizada no se ve el subtítulo")
	end
	ui:Restore()
	ok(ui.Object.Size.Y.Offset > 50, "restaurada vuelve al alto completo")
	ok(ui.Object.Size.X.Offset == wAntes, "restaurada vuelve al ancho completo")
	ok(ui.Object.Position.Y.Offset == yAntes, "restaurada vuelve a su posición")
	minIcon = minBtn:FindFirstChild("Icon")
	closeIcon = closeBtn:FindFirstChild("Icon")
	if not minIcon or not closeIcon then
		error("faltan los adhesivos Icon")
	end
	-- sin burbuja: los botones no llevan anillo ni fondo
	ok(minBtn:FindFirstChild("Stroke") == nil and closeBtn:FindFirstChild("Stroke") == nil,
		"los botones de cabecera son invisibles (sin burbuja)")
	-- icono del script, arriba a la izquierda, antes del tÃ­tulo
	local sIcon = header:FindFirstChild("ScriptIcon")
	ok(sIcon ~= nil and sIcon.Image == "rbxassetid://139176500580422",
		"icono del script en la cabecera (139176500580422)")
end)

-- adhesivos: minimizar / maximizar / cerrar
ok(minIcon ~= nil and minIcon.Image == "rbxassetid://137825018533362",
	"adhesivo de minimizar (137825018533362)")
ok(closeIcon ~= nil and closeIcon.Image == "rbxassetid://110499493929342",
	"adhesivo de cerrar (110499493929342)")

-- el cambio de adhesivo ocurre al minimizar (por API: sirve
-- en cualquier entorno, con o sin eventos)
ui:Minimize()
ok(minIcon ~= nil and minIcon.Image == "rbxassetid://129093393549343",
	"al minimizar cambia al adhesivo de maximizar (129093393549343)")
ui:Restore()
ok(minIcon ~= nil and minIcon.Image == "rbxassetid://137825018533362",
	"al restaurar vuelve al adhesivo de minimizar")

-- y tambiÃ©n al clicar el propio botÃ³n (solo si hay eventos)
if SIM then
	step("clic en MinimizeBtn", function()
		fire(minBtn.MouseButton1Click)
	end)
	ok(ui:IsMinimized() == true, "el clic en MinimizeBtn minimiza")

	step("clic en MinimizeBtn (restaurar)", function()
		fire(minBtn.MouseButton1Click)
	end)
	ok(ui:IsMinimized() == false, "el clic en MinimizeBtn restaura")
else
	skip("clic en MinimizeBtn")
end
ok(ui:IsMinimized() == false, "la ventana queda restaurada")

--------------------------------------------------------------------
-- 8) Mostrar / ocultar / posiciÃ³n
--------------------------------------------------------------------
section("8. Show / Hide / SetPosition")

ui:Hide()
ok(ui.Gui.Enabled == false, "ui:Hide() oculta el ScreenGui")
ui:Show()
ok(ui.Gui.Enabled == true, "ui:Show() lo muestra")

ui:SetPosition(500, 350)
ok(true, "ui:SetPosition(500, 350) sin errores")

-- el limite MINIMO de redimensionar es el tamano por defecto
-- de la ventana (470x400): no se puede encoger mas de ahi
local gripR = ui.Object:FindFirstChild("ResizeGrip")
if gripR then
	step("encoger por la esquina", function()
		fire(gripR.InputBegan, fakeInput(MOUSE1, 900, 700))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 100, 100))
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 100, 100))
	end)
	ok(ui.Object.Size.X.Offset == 470 and ui.Object.Size.Y.Offset == 400,
		"no se puede encoger del tamano por defecto (470x400, da "
			.. ui.Object.Size.X.Offset .. "x" .. ui.Object.Size.Y.Offset .. ")")
	step("agrandar por la esquina", function()
		fire(gripR.InputBegan, fakeInput(MOUSE1, 900, 700))
		fire(game:GetService("UserInputService").InputChanged, fakeInput(MOVE, 1100, 900))
		fire(game:GetService("UserInputService").InputEnded, fakeInput(MOUSE1, 1100, 900))
	end)
	ok(ui.Object.Size.X.Offset > 470 and ui.Object.Size.Y.Offset > 400,
		"si se puede agrandar del tamano por defecto (da "
			.. ui.Object.Size.X.Offset .. "x" .. ui.Object.Size.Y.Offset .. ")")
else
	skip("redimensionado por la esquina")
end

--------------------------------------------------------------------
-- 9) Singleton: una segunda ventana destruye la primera
--------------------------------------------------------------------
section("9. Singleton")

local ui2 = nil
step("segunda Create con la misma clave", function()
	ui2 = FlowLib:Create({
		title = "Segunda",
		singleton = "FlowLibPrueba",
		onClose = function()
			cerrada = true
		end,
	})
end)
ok(type(ui2) == "table", "segunda ventana creada")
ok(_G.FlowLibPrueba == ui2, "el singleton ahora apunta a la segunda")
-- la primera quedÃ³ destruida por el singleton; doble destroy no debe fallar
step("destruir dos veces la primera", function()
	ui:Destroy()
	ui:Destroy()
end)
ok(true, "doble Destroy de la primera sin errores")
ui = ui2 -- seguimos con la segunda para el cierre

--------------------------------------------------------------------
-- 10) Cierre (fade + onClose + destrucciÃ³n)
--------------------------------------------------------------------
section("10. Cierre")

local guiRef = ui.Gui
ui:Close()

ok(guiRef ~= nil and guiRef.ClassName == "ScreenGui", "referencia al ScreenGui antes de cerrar")

-- Close lanza el fade con task.delay(0.3): aquÃ­ comprobamos
-- que onClose se disparÃ³ (se llama al inicio del cierre)
ok(cerrada == true, "onClose se ejecutÃ³ al cerrar")

step("destruir tras Close", function()
	ui:Destroy() -- no debe fallar aunque Close ya estÃ© en marcha
end)
ok(true, "Destroy tras Close sin errores")

--------------------------------------------------------------------
-- 11) Ventana final visible (para mirarla en pantalla)
--------------------------------------------------------------------
-- El cierre del paso 10 destruye la ventana: para que puedas
-- VER la LIB tras ejecutar la prueba, se crea una ventana nueva
-- con el contenido completo. NO se cierra: ciÃ©rrala con su
-- botÃ³n cuando quieras.
section("11. Ventana para inspecciÃ³n")

local uiFinal = nil
step("crear ventana de inspecciÃ³n", function()
	uiFinal = FlowLib:Create({
		title = "Flow",
		subtitle = "Prueba de la LIB",
		width = 470,
		height = 400,
		singleton = "FlowLibPrueba",
	})
	local g = uiFinal:Tab({ name = "General" })
	uiFinal:Tab({ name = "Combate", icon = "rbxassetid://76649586964448" })
	uiFinal:Tab({ name = "Ajustes" })
	local p = g:Part({ name = "Ajustes generales" })
	p:Toggle({ name = "Modo seguro", default = true })
	p:Slider({ name = "Volumen", min = 0, max = 100, default = 65, step = 1 })
	p:Slider({
		name = "Sensibilidad",
		min = 0.1,
		max = 2,
		default = 1,
		step = 0.1,
		format = function(v)
			return string.format("%.2f", v)
		end,
	})
end)
ok(uiFinal ~= nil and uiFinal.Gui ~= nil and uiFinal.Gui.Parent ~= nil
	and uiFinal.Gui.Enabled ~= false,
	"ventana final creada, montada y visible (se queda abierta para inspecciÃ³n)")

--------------------------------------------------------------------
-- 12 Â· Ralla configurable: ABAJO con opts.barPos = "bottom"
--------------------------------------------------------------------
local uiBar = FlowLib:Create({
	title = "Ralla abajo",
	width = 470,
	height = 400,
	singleton = "FlowLibBarBottom",
	barPos = "bottom",
})
local barAbajo = uiBar.Gui:FindFirstChild("DragBar")
ok(barAbajo ~= nil, "con barPos = bottom existe la ralla")
if barAbajo then
	ok(barAbajo.Position.Y.Offset == uiBar.Object.Position.Y.Offset
		+ uiBar.Object.Size.Y.Offset,
		"la ralla abajo cuelga del borde inferior")
	ok(uiBar.Object:FindFirstChild("Header").Position.Y.Offset == 0,
		"con la ralla abajo NO hay franja: la cabecera arranca en 0")
end
uiBar:Destroy()

--------------------------------------------------------------------
-- 13 Â· La X CIERRA la interfaz (ya no hay isla dinÃ¡mica)
--------------------------------------------------------------------
local cerradaX = false
local uiX = FlowLib:Create({
	title = "Cierre",
	singleton = "FlowLibCierre",
	onClose = function()
		cerradaX = true
	end,
})
ok(uiX ~= nil and uiX.Gui ~= nil, "ventana de prueba de la X creada")
ok(type(uiX.ToIsland) == "nil" and type(uiX.IsIsland) == "nil",
	"la API ya no tiene isla (ToIsland/ExitIsland/IsIsland)")
local hdrX = uiX.Object and uiX.Object:FindFirstChild("Header")
local closeBtnX = hdrX and hdrX:FindFirstChild("CloseBtn")
if closeBtnX then
	fire(closeBtnX.MouseButton1Click)
	ok(cerradaX == true, "la X cierra la interfaz (onClose disparado)")
	ok(uiX.Gui:FindFirstChild("Island") == nil,
		"la X NO crea ninguna isla")
else
	ok(false, "no se encontrÃ³ el botÃ³n de cerrar")
end
step("destruir la ventana de la X", function()
	uiX:Destroy()
end)
ok(true, "Destroy de la ventana de la X sin errores")

--------------------------------------------------------------------
-- Resumen
--------------------------------------------------------------------
print("\n----------------------------------------")
local resumen = "RESULTADO: " .. passed .. " ok / " .. failed .. " fallo(s)"
if skipped > 0 then
	resumen = resumen .. " / " .. skipped .. " omitido(s)"
end
print(resumen)
if failed == 0 then
	print("TODO CORRECTO")
else
	print("HAY FALLOS: revisa las lÃ­neas [FALLA]")
end
print("----------------------------------------")
