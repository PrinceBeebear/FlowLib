--[[
============================================================
 Ejemplo de FlowLib (v1.0.0) · uso mínimo
============================================================
 Carga la librería, crea una ventana con tres apartados,
 una parte con un toggle y un slider, y listo.

 Nota: ajusta la URL a la de tu repositorio.
============================================================
--]]

local FlowLib = loadstring(game:HttpGet(
	"https://raw.githubusercontent.com/PrinceBeebear/FlowLib/refs/heads/main/FW.lua"
))()

-- 1) Ventana ------------------------------------------------
local ui = FlowLib:Create({
	title = "Flow",
	subtitle = "Panel de control",
	width = 470,
	height = 400,
	singleton = "FlowLib", -- re-ejecutar no duplica ventanas
	onClose = function()
		print("FlowLib: ventana cerrada")
	end,
})

-- 2) Apartados (píldoras: adhesivo arriba + nombre abajo) ----
local general = ui:Tab({ name = "General" })
local combate = ui:Tab({ name = "Combate" })
local ajustes = ui:Tab({ name = "Ajustes" })

-- 3) Partes (grupos con título dentro del apartado) ---------
local interfaz = general:Part({ name = "Interfaz" })

-- 4) Toggle estilo LIBB (switch 56x26 con perilla 32x20) ----
local modoSeguro = interfaz:Toggle({
	name = "Modo seguro",
	default = false,
	callback = function(activado)
		print("modo seguro:", activado)
	end,
})

-- 5) Slider: camino gris oscuro + progreso en degradado -----
--    (negro a la izquierda, blanco a la derecha) ------------
local volumen = interfaz:Slider({
	name = "Volumen",
	min = 0,
	max = 100,
	default = 50,
	step = 1,
	callback = function(valor)
		print("volumen:", valor)
	end,
})

-- También directamente en el apartado (sin parte) ----------
local antilag = combate:Toggle({ name = "Anti-lag", default = true })

-- 6) Uso ----------------------------------------------------
modoSeguro:Set(true)          -- cambia y dispara el callback
volumen:Set(80)               -- recortado a min/max
print(modoSeguro:Get(), volumen:Get())  -- true  80

ui:SetTitle("Flow · jugando") -- cambia el título en vivo
-- ui:Minimize()              -- colapsa a la cabecera
-- ui:Restore()               -- vuelve al tamaño completo
-- ui:Close()                 -- fade de salida + destruye
