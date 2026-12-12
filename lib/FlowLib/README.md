# FlowLib v1.0.0 · guía de uso

Librería de interfaz para Roblox (Lua 5.1 / Luau, sin dependencias).
Apartados en píldora, partes para agrupar elementos, **toggle** y **slider**
con estilo propio. La API es **nueva**: no es compatible con `LIBB.lua`.

---

## Qué hay en esta carpeta

| Archivo | Qué es |
| --- | --- |
| `FlowLib-Nueva.lua` | La librería. Un solo archivo, sin dependencias. |
| `Ejemplo-FlowLib-Nueva.lua` | Ejemplo mínimo copiable: ventana + apartados + toggle + slider. |
| `Prueba-FlowLib.lua` | Suite de pruebas (imprime `[OK]` / `[FALLA]` y deja una ventana abierta). |
| `README.md` | Este archivo. |

> En el repositorio solo se publica **`FW.lua`** (que es el contenido de
> `FlowLib-Nueva.lua`): `lib/FlowLib/` es la copia de trabajo local.

---

## 1. Instalación (una línea)

```lua
local FlowLib = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/PrinceBeebear/FlowLib/refs/heads/main/FW.lua"
))()
```

---

## 2. Uso mínimo

```lua
local FlowLib = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/PrinceBeebear/FlowLib/refs/heads/main/FW.lua"
))()

-- Ventana ----------------------------------------------------
local ui = FlowLib:Create({
    title = "Flow",
    subtitle = "Panel de control",
    width = 470,
    height = 400,
    singleton = "FlowLib",   -- re-ejecutar no duplica ventanas
    onClose = function() print("cerrada") end,
})

-- Apartados (píldora: adhesivo arriba + nombre abajo) -------
local general  = ui:Tab({ name = "General" })
local combate  = ui:Tab({ name = "Combate", icon = "rbxassetid://..." })

-- Parte (grupo con título dentro del apartado) ---------------
local interfaz = general:Part({ name = "Interfaz" })

-- Elementos --------------------------------------------------
local modoSeguro = interfaz:Toggle({
    name = "Modo seguro",
    default = false,
    callback = function(activado) print("modo:", activado) end,
})

local volumen = interfaz:Slider({
    name = "Volumen",
    min = 0, max = 100, default = 50, step = 1,
    callback = function(v) print("volumen:", v) end,
})

-- También directamente en el apartado (sin parte) ------------
local antilag = combate:Toggle({ name = "Anti-lag", default = true })

-- Uso --------------------------------------------------------
modoSeguro:Set(true)                    -- cambia y dispara el callback
volumen:Set(80)                         -- recortado a min/max
print(modoSeguro:Get(), volumen:Get())  -- true  80

ui:SetTitle("Flow · jugando")           -- título en vivo
-- ui:Minimize()   -- barra fina pegada arriba del todo
-- ui:Restore()    -- vuelve a su posición y tamaño anteriores
-- ui:Close()      -- fade de salida + destruye (lo que hace la X)
```

Las partes **no son obligatorias**: `tab:Toggle` y `tab:Slider` existen y
hacen lo mismo, creando una parte implícita.

---

## 3. Componentes

### 3.1 Ventana — `FlowLib:Create(opciones)`

| Opción | Tipo | Por defecto | Descripción |
| --- | --- | --- | --- |
| `title` | string | `"Flow"` | Título de la cabecera. |
| `subtitle` | string | `nil` | Texto secundario bajo el título. |
| `width` / `height` | number | 470 / 400 | Tamaño del marco, en píxeles. Es además el **mínimo** de redimensión: se puede agrandar, pero no encogerse más de ese tamaño. |
| `singleton` | string | `"FlowLib"` | Clave en `_G`: al crear, destruye la ventana anterior con esa clave. Pasa `false` para permitir varias a la vez. |
| `onClose` | function | `nil` | Se ejecuta al cerrar (se llama con `pcall`). |
| `barPos` | string | `"top"` | `"top"` o `"bottom"`: la ralla de arrastre se pone arriba o abajo. Solo una de las dos formas. (`opts.bar` también vale.) |

La **X** de la cabecera cierra la interfaz (fade de salida + destrucción +
`onClose`).

### 3.2 Apartados — `ui:Tab({ name, icon })`

Crea una píldora (adhesivo arriba + nombre abajo) y devuelve el apartado.
`icon` es una `rbxassetid://` de 28 px; el apartado activo se pone **blanco al
25 %** con texto y adhesivos en negro.

### 3.3 Partes — `tab:Part({ name })`

Grupo con título para ordenar los elementos dentro de un apartado.

### 3.4 Toggle — `tab:Toggle(opciones)` / `parte:Toggle(opciones)`

| Opción / método | Tipo | Descripción |
| --- | --- | --- |
| `name` | string | Etiqueta de la fila. |
| `default` | boolean | Estado inicial (`false`). |
| `callback` | function | Se ejecuta con el nuevo estado. |
| `Get()` | → boolean | Estado actual. |
| `Set(v, silencioso)` | → boolean | Cambia el estado; el segundo parámetro evita el callback. |
| `Toggle()` | → boolean | Invierte el estado. |
| `Object` | Instance | El `TextButton` de la fila (avanzado). |

Visual: fila de 36 px **sin recuadro** (fondo transparente, solo la etiqueta
y el switch); switch de 56 × 26; perilla de 32 × 20 que **no cambia ni de
tamaño ni de color al presionar o mantenerla**: gris oscuro en reposo y
**blanca** solo cuando el toggle está **activado**. El cambio ocurre al
**soltar el clic**.

Cada toggle puede llevar una **tecla asignada** con
`handle:Bind({ callback })`. El botón BIND es una píldora menos redondeada
(radio 8, alto 26) a la izquierda del switch, con un **hueco de 10 px**
(no se pega ni se solapa con el toggle), con el adhesivo
`125441495300087` al 10 % (0 al pasar el cursor), **tres puntitos rebotando**
mientras espera la tecla y el **nombre de la tecla** cuando está asignada.
A su izquierda hay un botón **X** (solo visible con tecla) que la
desasigna. También existe `tab:Bind({ name, callback, default })` para una
fila solo de BIND.

### 3.5 Slider — `tab:Slider(opciones)` / `parte:Slider(opciones)`

| Opción / método | Tipo | Descripción |
| --- | --- | --- |
| `name` | string | Etiqueta de la fila. |
| `min` / `max` | number | Rango (si `max < min` se intercambian). |
| `default` | number | Valor inicial. |
| `step` | number | Paso al arrastrar. `nil` = libre. |
| `format` | function | Formatea el valor mostrado (`function(v) return string.format("%.1f", v) end`). |
| `Get()` | → number | Valor actual. |
| `Set(v, silencioso)` | → number | Cambia el valor: recorta a `min`/`max` pero **no aplica el paso** (para restaurar un valor guardado tal cual). |
| `Object` | Instance | El `TextButton` de la fila (avanzado). |

Visual: fila de 48 px **sin recuadro** (sin hairline ni redondeado: la
pastilla no se sale de nada porque no hay marco); pista de 14 px gris oscuro
(el *camino*, fijo); encima el **progreso** de extremos redondeados (su
propio `UICorner`: `ClipsDescendants` recorta en rectángulo) con degradado
**estático** negro → blanco de la pista **completa**: no se estira, la barra
solo se **rellena** hasta el **centro de la pastilla**; pastilla **blanca
opaca** (`BackgroundTransparency 0`) de 26 × 16 con **contorno visible** y la
misma sombra que la del toggle. Al presionar **no cambia nada** (es fija).
La pista es la **hitbox**: pulsas en cualquier punto y salta a esa
posición.

---

## 4. API de la ventana (handle `ui`)

| Método | Descripción |
| --- | --- |
| `ui:Tab(opts)` | Crea un apartado y lo devuelve. |
| `ui:SetTitle(texto)` / `ui:GetTitle()` | Cambia / lee el título. |
| `ui:Minimize()` / `ui:Restore()` | Convierte la ventana en **barra fina pegada al borde superior** / la restaura a su posición y tamaño anteriores. |
| `ui:ToggleMinimize()` / `ui:IsMinimized()` | Alterna / consulta el estado. |
| `ui:Show()` / `ui:Hide()` | Muestra u oculta el `ScreenGui`. |
| `ui:SetPosition(cx, cy)` | Coloca la esquina superior izquierda en píxeles. |
| `ui:Close()` | Fade de salida + destrucción (ejecuta `onClose`). Es lo que hace la **X**. |
| `ui:Destroy()` | Destruye ya y desconecta todo. Se puede llamar dos veces. |
| `ui.Object` / `ui.Gui` / `ui.Tabs` | Frame raíz, `ScreenGui` y lista de apartados. |

---

## 5. Notas

- **Lua 5.1 / Luau**: sin sintaxis exclusiva de Luau.
- **Sin dependencias**: no necesita módulos externos ni librerías de terceros.
- Todo el contenido entra con **fade de 0.3 s**; cerrar hace fade out antes de
  destruir.
- Los callbacks se llaman con `pcall`: si fallan, avisan por `warn` y no
  rompen la librería.
- **No hay isla dinámica** (retirada): la X solo cierra la interfaz; al
  minimizar la ventana se convierte en una **barra fina arriba** del todo
  (nunca en píldora ni en isla).
- **Redimensión**: por la esquina inferior derecha, sin tamaño máximo y con
  el **tamaño por defecto como mínimo**.
- El contenido desbordado usa una **barra de scroll fina estilo LIBB**
  (riel blanco al 95 %, pulgar gris arrastrable y clic en la pista).
- Para cambiar tamaños y colores, están las constantes de la **PARTE 0**
  (arriba del archivo).

---

## 6. Pruebas locales

```powershell
# sintaxis
luac -p lib\FlowLib\FlowLib-Nueva.lua
luac -p lib\FlowLib\Prueba-FlowLib.lua

# suite completa (necesita el runner con stubs de Roblox)
lua <ruta>\runner_prueba.lua
```

La suite imprime cada comprobación con `[OK]` / `[FALLA]` y al final un
resumen (`RESULTADO: N ok / M fallo(s)`). Al terminar deja **una ventana de
inspección abierta** para ver la LIB; ciérrala con su botón X.

---

## 7. Documentación web

`docs/index.html` (raíz del proyecto): documentación parte por parte, con
todas las opciones y métodos. Se valida con `check_docs.py`.
