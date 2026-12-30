-- WarGames Auras - contenido de cada pestaña de opciones
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

local O = {}
WGA.Options = O

local function opts(...)
  local list = {}
  for i = 1, select("#", ...), 2 do
    local v, label = select(i, ...)
    list[#list + 1] = { value = v, label = label }
  end
  return list
end
O.opts = opts

local POINTS = opts("CENTER", L["Centro"], "TOP", L["Arriba"], "BOTTOM", L["Abajo"], "LEFT", L["Izquierda"], "RIGHT", L["Derecha"],
  "TOPLEFT", L["Arriba izquierda"], "TOPRIGHT", L["Arriba derecha"], "BOTTOMLEFT", L["Abajo izquierda"], "BOTTOMRIGHT", L["Abajo derecha"])
local STRATA = opts("BACKGROUND", "BACKGROUND", "LOW", "LOW", "MEDIUM", "MEDIUM", "HIGH", "HIGH", "DIALOG", "DIALOG", "FULLSCREEN", "FULLSCREEN", "TOOLTIP", "TOOLTIP")
local OUTLINES = opts("", L["Sin contorno"], "OUTLINE", L["Contorno"], "THICKOUTLINE", L["Contorno grueso"])
local JUSTIFY = opts("LEFT", L["Izquierda"], "CENTER", L["Centro"], "RIGHT", L["Derecha"])
local OPERATORS = opts("<", "<", "<=", "<=", ">", ">", ">=", ">=", "=", "=", "~=", "~=")
local CHANNELS = opts("PRINT", L["Solo yo (chat)"], "SAY", L["Decir"], "YELL", L["Gritar"], "PARTY", L["Grupo"], "RAID", L["Banda"],
  "RAID_WARNING", L["Alerta de banda"], "GUILD", L["Hermandad"], "EMOTE", L["Emoción"],
  "SMARTRAID", L["Banda, grupo o campo de batalla (el que haya)"], "WHISPER", L["Susurro"], "COMBAT", L["Texto de combate"], "ERROR", L["Texto de error"])
local LOGIC = opts("all", L["Todos activos"], "any", L["Cualquiera activo"], "none", L["Ninguno activo"], "count", L["Al menos N activos"], "custom", L["Lua propio"])
local ORIENT = opts("HORIZONTAL", L["Horizontal (izq. a der.)"], "HORIZONTAL_INVERSE", L["Horizontal (der. a izq.)"], "VERTICAL", L["Vertical (abajo a arriba)"], "VERTICAL_INVERSE", L["Vertical (arriba a abajo)"])
local ICONPOS = opts("LEFT", L["Izquierda / abajo"], "RIGHT", L["Derecha / arriba"], "NONE", L["Sin icono"])
local BLEND = opts("BLEND", L["Normal"], "ADD", L["Aditivo (brillo)"])
local GLOWS = opts("pixel", L["Píxeles en movimiento"], "pulse", L["Pulso de botón"], "sparkle", L["Chispas"])
local GROW = opts("RIGHT", L["Derecha"], "LEFT", L["Izquierda"], "DOWN", L["Abajo"], "UP", L["Arriba"], "HCENTER", L["Horizontal centrado"], "VCENTER", L["Vertical centrado"], "GRID", L["Cuadrícula"], "CIRCLE", L["Círculo"], "UNITFRAME", L["Sobre los marcos de unidad"], "CUSTOM", L["Lua propio"])
local SORT = opts("none", L["Orden de la lista"], "ascending", L["Menos tiempo primero"], "descending", L["Más tiempo primero"], "name", L["Por nombre"], "hybrid", L["Primero las elegidas, luego por tiempo"], "custom", L["Lua propio"])
local ALIGN = opts("CENTER", L["Centro"], "LEFT", L["Inicio"], "RIGHT", L["Final"])
local ANIMS = opts("none", L["Ninguna"], "fade", L["Desvanecer"], "zoom", L["Zoom"], "slide", L["Deslizar"], "bounce", L["Rebotar"],
  "pulse", L["Pulso"], "flash", L["Parpadeo"], "shake", L["Sacudir"], "spin", L["Girar"], "props", L["Por propiedad (Lua)"], "custom", L["Lua propio"])
local DIRS = opts("up", L["Arriba"], "down", L["Abajo"], "left", L["Izquierda"], "right", L["Derecha"])
local YESNO = opts("any", L["Da igual"], "yes", L["Sí"], "no", L["No"])
local COMBAT = opts("any", L["Da igual"], "in", L["En combate"], "out", L["Fuera de combate"])
local GROUPS_LOAD = opts("solo", L["Solo"], "party", L["En grupo"], "raid", L["En banda"])
local INSTANCES_LOAD = opts("none", L["Mundo abierto"], "party", L["Mazmorra"], "raid", L["Banda"], "pvp", L["Campo de batalla"], "arena", L["Arena"])
local SIZES_LOAD = opts("ten", L["10 jugadores"], "twentyfive", L["25 jugadores"], "twenty", L["20 jugadores"], "fortyman", L["40 jugadores"])
local DIFFS_LOAD = opts("normal", L["Normal"], "heroic", L["Heroico"], "10", L["10 normal"], "25", L["25 normal"], "10h", L["10 heroico"], "25h", L["25 heroico"])
if C.major >= 5 then for _, o in ipairs(opts("lfr", L["Buscador de bandas"], "mythic", L["Mítico"], "challenge", L["Desafío"])) do DIFFS_LOAD[#DIFFS_LOAD + 1] = o end end
local ROLES_LOAD = opts("TANK", L["Tanque"], "HEALER", L["Sanador"], "DAMAGER", L["Daño"])
local MAJOR = C.major
local TIMEFMT = opts("auto", L["Automático"], "seconds", L["Segundos enteros"], "decimal", L["Con decimales"], "mmss", L["Minutos:segundos"])
local CLASSNAMES = { WARRIOR = L["Guerrero"], PALADIN = L["Paladín"], HUNTER = L["Cazador"], ROGUE = L["Pícaro"], PRIEST = L["Sacerdote"],
  SHAMAN = L["Chamán"], MAGE = L["Mago"], WARLOCK = L["Brujo"], DRUID = L["Druida"], DEATHKNIGHT = L["Caballero de la Muerte"],
  MONK = L["Monje"], DEMONHUNTER = L["Cazador de demonios"] }
O.CLASSNAMES = CLASSNAMES

local function units()
  local list = opts("player", L["Jugador"], "target", L["Objetivo"], "focus", L["Foco"], "pet", L["Mascota"], "targettarget", L["Objetivo del objetivo"],
    "mouseover", L["Bajo el ratón"], "focustarget", L["Objetivo del foco"], "pettarget", L["Objetivo de la mascota"],
    "group", L["Grupo o banda (todos)"], "party", L["Grupo"], "raid", L["Banda"], "boss", L["Jefes"], "arena", L["Arena"])
  for i = 1, 4 do list[#list + 1] = { value = "boss" .. i, label = L["Jefe"] .. " " .. i } end
  for i = 1, 5 do list[#list + 1] = { value = "arena" .. i, label = L["Arena"] .. " " .. i } end
  if C.hasNameplateUnits then list[#list + 1] = { value = "nameplate", label = L["Placas de nombre"] } end
  return list
end
local function singleUnits()
  return opts("player", L["Jugador"], "target", L["Objetivo"], "focus", L["Foco"], "pet", L["Mascota"], "targettarget", L["Objetivo del objetivo"], "mouseover", L["Bajo el ratón"])
end
local MARKS = opts(0, L["Da igual"], -1, L["Sin marca"], 1, L["Estrella"], 2, L["Círculo"], 3, L["Diamante"], 4, L["Triángulo"], 5, L["Luna"], 6, L["Cuadrado"], 7, L["Cruz"], 8, L["Calavera"])
local GRIDS = opts("RD", L["Derecha y abajo"], "RU", L["Derecha y arriba"], "LD", L["Izquierda y abajo"], "LU", L["Izquierda y arriba"], "DR", L["Abajo y derecha"], "DL", L["Abajo e izquierda"],
  "UR", L["Arriba y derecha"], "UL", L["Arriba e izquierda"], "HD", L["Filas centradas hacia abajo"], "HU", L["Filas centradas hacia arriba"], "VR", L["Columnas centradas a la derecha"], "VL", L["Columnas centradas a la izquierda"])
local NAMEFMT = opts("", L["Completo"], "norealm", L["Sin reino"], "initials", L["Iniciales y último nombre"])
local function mediaList(kind)
  local list = {}
  for _, e in ipairs(WGA.media[kind]) do
    list[#list + 1] = { value = e[1], label = e[2], bar = kind == "statusbar" and e[1] or nil, font = kind == "font" and e[1] or nil, icon = kind == "texture" and e[1] or nil }
  end
  return list
end
local function powerTypes()
  local list = {}
  for _, p in ipairs(C.PowerTypes()) do list[#list + 1] = { value = p[1], label = L[p[2]] } end
  return list
end

---------------------------------------------------------------------------
-- utilidades para enlazar campos
---------------------------------------------------------------------------
local ctx -- { id, data, reload(), rebuild() }

local function bind(tbl, key, extra)
  local spec = extra or {}
  spec.get = function() return tbl[key] end
  spec.set = function(v) tbl[key] = v; ctx.changed(spec.rebuild) end
  return spec
end

local function searchButton(label, onPick)
  return { type = "buttons", list = { { label = label or L["Buscar hechizo"], func = function()
    if WGA.UI.ShowSpellPicker then WGA.UI.ShowSpellPicker(function(name, id, icon) onPick(name, id, icon); ctx.changed(true) end) end
  end } } }
end
local function appendName(tbl, key)
  return function(name)
    local cur = C.trim(tbl[key] or "")
    tbl[key] = (cur == "") and name or (cur .. ", " .. name)
  end
end
local function iconPicker(d)
  return searchButton(L["Elegir icono de un hechizo"], function(_, id) d.icon = tostring(id); d.autoIcon = false end)
end

local function T(t, label, tbl, key, extra)
  local s = bind(tbl, key, extra)
  s.type, s.label = t, label
  return s
end

-- Tamaño: con la proporción bloqueada, el ancho y el alto cambian juntos
local stylesSection, groupEditSection
local function sizeField(d, label, key, other)
  return { type = "range", label = label, min = 1, max = 600, step = 1, get = function() return d[key] end, set = function(v)
    if WGA.db.window.lockRatio and (d[key] or 0) > 0 then d[other] = math.max(1, math.floor(d[other] * v / d[key] + 0.5)) end
    d[key] = v
    ctx.changed(WGA.db.window.lockRatio and true or false)
  end }
end
local function sizeAndPosition(d, list, noSize)
  list[#list + 1] = { type = "header", label = L["Tamaño y posición"] }
  if not noSize then
    list[#list + 1] = { type = "desc", label = L["También en pantalla: tira de los puntos del recuadro para cambiar el tamaño, usa la rueda encima del aura o muévela con las flechas del teclado."] }
    if d.regionType == "icon" then
      list[#list + 1] = { type = "range", label = L["Tamaño del icono (ancho y alto)"], min = 8, max = 256, step = 1, width = "full",
        get = function() return d.width end, set = function(v) d.width, d.height = v, v; ctx.changed() end }
      local sizes = {}
      for _, n in ipairs({ 24, 32, 40, 48, 64, 80, 96 }) do
        sizes[#sizes + 1] = { label = tostring(n), style = (d.width == n and d.height == n) and "accent" or nil, func = function() d.width, d.height = n, n; ctx.changed(true) end }
      end
      list[#list + 1] = { type = "buttons", list = sizes, grid = 7 }
    end
    list[#list + 1] = sizeField(d, L["Ancho"], "width", "height")
    list[#list + 1] = sizeField(d, L["Alto"], "height", "width")
    list[#list + 1] = { type = "toggle", label = L["Bloquear la proporción"], desc = L["Al cambiar el ancho cambia el alto en la misma medida, también al tirar de los puntos en pantalla."],
      get = function() return WGA.db.window.lockRatio end, set = function(v) WGA.db.window.lockRatio = v; ctx.changed(true) end }
    list[#list + 1] = { type = "toggle", label = L["Imanes al mover"], desc = L["Al soltar un aura se alinea sola con las demás y con el centro."],
      get = function() return WGA.db.magnets ~= false end, set = function(v) WGA.db.magnets = v and true or false end }
  end
  list[#list + 1] = T("range", L["Posición X"], d, "x", { min = -2000, max = 2000, step = 1 })
  list[#list + 1] = T("range", L["Posición Y"], d, "y", { min = -1500, max = 1500, step = 1 })
  list[#list + 1] = { type = "buttons", list = {
    { label = L["Izquierda"], icon = "izquierda", func = function() d.x = (d.x or 0) - 1; ctx.changed() end },
    { label = L["Derecha"], icon = "derecha", func = function() d.x = (d.x or 0) + 1; ctx.changed() end },
    { label = L["Subir"], icon = "arriba", func = function() d.y = (d.y or 0) + 1; ctx.changed() end },
    { label = L["Bajar"], icon = "abajo", func = function() d.y = (d.y or 0) - 1; ctx.changed() end },
    { label = L["Centrar"], icon = "mover", func = function() d.x, d.y = 0, 0; ctx.changed(true) end },
    { label = L["Cuadrícula"], icon = "plantillas", func = function() WGA.ToggleGrid() end },
  } }
  list[#list + 1] = T("select", L["Punto propio"], d, "point", { options = POINTS })
  if not d.parent then
    list[#list + 1] = T("select", L["Anclar a"], d, "anchorTo", { options = opts("screen", L["Pantalla"], "aura", L["Otra aura o grupo"], "frame", L["Marco por nombre"],
      "unitframe", L["Marco de unidad"], "nameplate", L["Placa de nombre (una por unidad)"], "cursor", L["Cursor del ratón"], "code", L["Marco elegido con Lua"]), rebuild = true })
    if d.anchorTo == "aura" then
      local list2 = {}
      for _, oid in ipairs(WGA.db.order) do if oid ~= d.id and oid ~= ctx.id then list2[#list2 + 1] = { value = oid, label = oid } end end
      list[#list + 1] = T("select", L["Aura"], d, "anchorFrame", { options = list2 })
    elseif d.anchorTo == "frame" then
      list[#list + 1] = T("input", L["Nombre del marco (ej. PlayerFrame, ElvUF_Player)"], d, "anchorFrame", { width = "full" })
    elseif d.anchorTo == "unitframe" or d.anchorTo == "nameplate" then
      list[#list + 1] = T("select", L["Unidad (las copias usan la suya)"], d, "anchorUnit", { options = (function() local l = singleUnits(); table.insert(l, 1, { value = "state", label = L["La del activador"] }) return l end)() })
    elseif d.anchorTo == "code" then
      list[#list + 1] = T("code", L["function() return marco end"], d, "anchorCode")
    end
    if d.anchorTo ~= "cursor" then list[#list + 1] = T("select", L["Punto del ancla"], d, "anchorPoint", { options = POINTS }) end
  end
  list[#list + 1] = T("range", L["Escala"], d, "scale", { min = 0.2, max = 4, step = 0.05 })
  list[#list + 1] = T("range", L["Opacidad"], d, "alpha", { min = 0, max = 1, step = 0.05, percent = true })
  list[#list + 1] = T("select", L["Capa"], d, "strata", { options = STRATA })
end

local progressSection
local function textsSection(d, list)
  progressSection(d, list)
  list[#list + 1] = { type = "header", label = L["Subelementos"] }
  for i, t in ipairs(d.texts) do
    list[#list + 1] = {
      type = "group", label = string.format(L["Texto %d"], i), closed = true, sub = t.text,
      actions = {
        { label = L["Subir"], icon = "arriba", func = function() if i > 1 then local a = d.texts; a[i], a[i - 1] = a[i - 1], a[i]; ctx.changed(true) end end },
        { label = L["Bajar"], icon = "abajo", func = function() if i < #d.texts then local a = d.texts; a[i], a[i + 1] = a[i + 1], a[i]; ctx.changed(true) end end },
        { label = L["Duplicar"], icon = "duplicar", func = function() table.insert(d.texts, i + 1, WGA.CopyTable(t)); WGA.Form.Open(ctx.id, string.format(L["Texto %d"], i + 1)); ctx.changed(true) end },
        { label = L["Quitar"], icon = "cerrar", style = "danger", func = function() table.remove(d.texts, i); ctx.changed(true) end },
      },
      children = {
        T("input", L["Texto (códigos: %n %s %t %d %p %v %m %u %c %tt1 %mc %caster %id)"], t, "text", { width = "full" }),
        T("select", L["Punto del texto"], t, "point", { options = POINTS }),
        d.regionType == "bar" and T("select", L["Colocar respecto a"], t, "relTo", { options = opts("", L["Toda la barra con su icono"], "bar", L["Solo la barra"], "icon", L["El icono"]) })
          or { type = "desc", label = "" },
        T("select", L["Pegado a"], t, "relPoint", { options = (function() local l = { { value = "", label = L["Igual que el punto"] } } for _, o in ipairs(POINTS) do l[#l + 1] = o end return l end)() }),
        T("range", L["Desplazamiento X"], t, "x", { min = -200, max = 200, step = 1 }),
        T("range", L["Desplazamiento Y"], t, "y", { min = -200, max = 200, step = 1 }),
        T("range", L["Tamaño de letra"], t, "size", { min = 6, max = 64, step = 1 }),
        T("select", L["Fuente"], t, "font", { options = mediaList("font") }),
        T("select", L["Contorno"], t, "outline", { options = OUTLINES }),
        T("select", L["Alineación"], t, "justify", { options = JUSTIFY }),
        T("color", L["Color"], t, "color"),
        T("select", L["Formato de tiempo"], t, "timeFormat", { options = TIMEFMT }),
        T("range", L["Decimales"], t, "decimals", { min = 0, max = 3, step = 1 }),
        T("toggle", L["Abreviar números (12.5k)"], t, "abbreviate"),
        T("toggle", L["Nombre con color de clase"], t, "classColor"),
        T("toggle", L["Visible (una condición puede cambiarlo)"], t, "visible"),
        T("range", L["Decimales solo por debajo de (segundos, 0 = siempre)"], t, "decimalsBelow", { min = 0, max = 60, step = 1 }),
        T("range", L["Recortar nombres a (letras, 0 = no)"], t, "maxChars", { min = 0, max = 30, step = 1 }),
        T("select", L["Formato de nombres"], t, "nameFormat", { options = NAMEFMT }),
        T("toggle", L["Sombra"], t, "shadow"),
        T("color", L["Color de la sombra"], t, "shadowColor"),
        T("range", L["Sombra X"], t, "shadowX", { min = -5, max = 5, step = 1 }),
        T("range", L["Sombra Y"], t, "shadowY", { min = -5, max = 5, step = 1 }),
        T("range", L["Ancho fijo (0 = automático)"], t, "fixedWidth", { min = 0, max = 400, step = 1 }),
        T("toggle", L["Varias líneas"], t, "wordWrap"),
      },
    }
  end
  O.SubsSection(d, list, true)
end

-- Elementos extra (brillos, bordes, marcas, texturas, modelos, fondo)
function O.SubsSection(d, list, withTexts)
  d.subs = d.subs or {}
  if not withTexts then list[#list + 1] = { type = "header", label = L["Subelementos"] } end
  for i, sd in ipairs(d.subs) do
    local kids = { T("toggle", L["Activado"], sd, "enabled") }
    local k = sd.type
    if k == "glow" then
      kids[#kids + 1] = T("select", L["Tipo de brillo"], sd, "glowType", { options = GLOWS })
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
      kids[#kids + 1] = T("range", L["Líneas / chispas"], sd, "lines", { min = 1, max = 24, step = 1 })
      kids[#kids + 1] = T("range", L["Velocidad"], sd, "speed", { min = 0.05, max = 2, step = 0.05 })
      kids[#kids + 1] = T("range", L["Grosor"], sd, "thickness", { min = 1, max = 8, step = 1 })
    elseif k == "border" then
      kids[#kids + 1] = T("select", L["Estilo del borde"], sd, "style", { options = opts("solid", L["Línea"], "tooltip", L["Ventana de ayuda"], "dialog", L["Diálogo"], "glow", L["Panel"]) })
      kids[#kids + 1] = T("range", L["Grosor del borde"], sd, "size", { min = 1, max = 12, step = 1 })
      kids[#kids + 1] = T("range", L["Separación del borde"], sd, "inset", { min = -10, max = 10, step = 1 })
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
    elseif k == "tick" then
      kids[#kids + 1] = T("input", L["Posición (segundos o porcentaje)"], sd, "position", { numeric = true })
      kids[#kids + 1] = T("toggle", L["La posición es un porcentaje"], sd, "percent")
      kids[#kids + 1] = T("toggle", L["Marca horizontal (para barras verticales)"], sd, "vertical")
      kids[#kids + 1] = T("range", L["Grosor"], sd, "width", { min = 1, max = 10, step = 1 })
      kids[#kids + 1] = T("range", L["Largo (%)"], sd, "length", { min = 10, max = 100, step = 5 })
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
    elseif k == "texture" then
      kids[#kids + 1] = T("select", L["Textura incluida"], sd, "texture", { options = mediaList("texture") })
      kids[#kids + 1] = T("icon", L["Ruta de textura"], sd, "texture")
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
      kids[#kids + 1] = T("select", L["Mezcla"], sd, "blend", { options = BLEND })
      kids[#kids + 1] = T("range", L["Ancho"], sd, "width", { min = 1, max = 512, step = 1 })
      kids[#kids + 1] = T("range", L["Alto"], sd, "height", { min = 1, max = 512, step = 1 })
      kids[#kids + 1] = T("select", L["Punto"], sd, "point", { options = POINTS })
      kids[#kids + 1] = T("range", L["Desplazamiento X"], sd, "x", { min = -300, max = 300, step = 1 })
      kids[#kids + 1] = T("range", L["Desplazamiento Y"], sd, "y", { min = -300, max = 300, step = 1 })
      kids[#kids + 1] = T("range", L["Rotación"], sd, "rotation", { min = 0, max = 360, step = 1 })
    elseif k == "model" then
      kids[#kids + 1] = T("input", L["Ruta del modelo (.m2) o ID de visualización"], sd, "model", { width = "full" })
      kids[#kids + 1] = T("range", L["Ancho"], sd, "width", { min = 1, max = 512, step = 1 })
      kids[#kids + 1] = T("range", L["Alto"], sd, "height", { min = 1, max = 512, step = 1 })
      kids[#kids + 1] = T("select", L["Punto"], sd, "point", { options = POINTS })
      kids[#kids + 1] = T("range", L["Desplazamiento X"], sd, "x", { min = -300, max = 300, step = 1 })
      kids[#kids + 1] = T("range", L["Desplazamiento Y"], sd, "y", { min = -300, max = 300, step = 1 })
      kids[#kids + 1] = T("range", L["Giro"], sd, "facing", { min = 0, max = 360, step = 5 })
      kids[#kids + 1] = T("range", L["Escala del modelo"], sd, "modelScale", { min = 0.1, max = 5, step = 0.05 })
    elseif k == "background" then
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
      kids[#kids + 1] = T("range", L["Margen"], sd, "inset", { min = -10, max = 20, step = 1 })
    elseif k == "stopmotion" then
      kids[#kids + 1] = T("icon", L["Hoja de cuadros (ruta de textura)"], sd, "texture")
      kids[#kids + 1] = T("range", L["Filas"], sd, "rows", { min = 1, max = 16, step = 1 })
      kids[#kids + 1] = T("range", L["Columnas"], sd, "columns", { min = 1, max = 16, step = 1 })
      kids[#kids + 1] = T("range", L["Cuadros"], sd, "frames", { min = 1, max = 256, step = 1 })
      kids[#kids + 1] = T("range", L["Cuadros por segundo"], sd, "fps", { min = 1, max = 60, step = 1 })
      kids[#kids + 1] = T("select", L["Reproducción"], sd, "mode", { options = opts("loop", L["En bucle"], "progress", L["Según el progreso"]) })
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
      kids[#kids + 1] = T("select", L["Mezcla"], sd, "blend", { options = BLEND })
      kids[#kids + 1] = T("range", L["Ancho"], sd, "width", { min = 1, max = 512, step = 1 })
      kids[#kids + 1] = T("range", L["Alto"], sd, "height", { min = 1, max = 512, step = 1 })
      kids[#kids + 1] = T("select", L["Punto"], sd, "point", { options = POINTS })
      kids[#kids + 1] = T("range", L["Desplazamiento X"], sd, "x", { min = -300, max = 300, step = 1 })
      kids[#kids + 1] = T("range", L["Desplazamiento Y"], sd, "y", { min = -300, max = 300, step = 1 })
    elseif k == "linear" then
      kids[#kids + 1] = T("select", L["Textura de la barra"], sd, "texture", { options = mediaList("statusbar") })
      kids[#kids + 1] = T("color", L["Color"], sd, "color")
      kids[#kids + 1] = T("select", L["Orientación"], sd, "orientation", { options = opts("HORIZONTAL", L["Horizontal (izq. a der.)"], "VERTICAL", L["Vertical (abajo a arriba)"]) })
      kids[#kids + 1] = T("toggle", L["Invertir"], sd, "inverse")
      kids[#kids + 1] = T("range", L["Margen"], sd, "inset", { min = -10, max = 20, step = 1 })
    elseif k == "circular" then
      kids[#kids + 1] = T("color", L["Color del progreso"], sd, "color")
      kids[#kids + 1] = T("color", L["Color del fondo"], sd, "bgColor")
      kids[#kids + 1] = T("range", L["Segmentos"], sd, "segments", { min = 4, max = 72, step = 1 })
      kids[#kids + 1] = T("range", L["Grosor del anillo"], sd, "size", { min = 1, max = 20, step = 1 })
      kids[#kids + 1] = T("range", L["Escala"], sd, "scale", { min = 0.3, max = 3, step = 0.05 })
      kids[#kids + 1] = T("range", L["Ángulo de inicio"], sd, "startAngle", { min = 0, max = 360, step = 5 })
      kids[#kids + 1] = T("toggle", L["Sentido del reloj"], sd, "clockwise")
      kids[#kids + 1] = T("toggle", L["Invertir"], sd, "inverse")
    end
    local actions = {}
    local title = string.format("%s %d", WGA.subNames[k] or k, i)
    actions[1] = { label = L["Subir"], icon = "arriba", func = function() if i > 1 then local a = d.subs; a[i], a[i - 1] = a[i - 1], a[i]; ctx.changed(true) end end }
    actions[2] = { label = L["Bajar"], icon = "abajo", func = function() if i < #d.subs then local a = d.subs; a[i], a[i + 1] = a[i + 1], a[i]; ctx.changed(true) end end }
    actions[3] = { label = L["Duplicar"], icon = "duplicar", func = function() table.insert(d.subs, i + 1, WGA.CopyTable(sd)); ctx.changed(true) end }
    actions[#actions + 1] = { label = L["Quitar"], icon = "cerrar", style = "danger", func = function() table.remove(d.subs, i); ctx.changed(true) end }
    list[#list + 1] = { type = "group", label = title, closed = true, sub = sd.enabled == false and L["apagado"] or nil, actions = actions, children = kids }
  end
  local btns = {}
  if withTexts then
    btns[1] = { label = L["Añadir texto"], icon = "mas", func = function()
      table.insert(d.texts, WGA.NewSubText({ text = "%n", point = "BOTTOM", relPoint = "TOP", y = 2 }))
      WGA.Form.Open(ctx.id, string.format(L["Texto %d"], #d.texts))
      ctx.changed(true)
    end }
  end
  for _, k in ipairs({ "glow", "border", "tick", "texture", "model", "background", "stopmotion", "linear", "circular" }) do
    btns[#btns + 1] = { label = string.format(L["Añadir %s"], string.lower(WGA.subNames[k] or k)), icon = "mas", func = function()
      table.insert(d.subs, WGA.NewSub(k))
      WGA.Form.Open(ctx.id, string.format("%s %d", WGA.subNames[k] or k, #d.subs))
      ctx.changed(true)
    end }
  end
  list[#list + 1] = { type = "buttons", list = btns, grid = 2 }
end

local function glowBorderSection(d, list)
  list[#list + 1] = { type = "header", label = L["Brillo y borde"] }
  list[#list + 1] = T("toggle", L["Brillo activado"], d.glow, "enabled")
  list[#list + 1] = T("select", L["Tipo de brillo"], d.glow, "type", { options = GLOWS })
  list[#list + 1] = T("color", L["Color del brillo"], d.glow, "color")
  list[#list + 1] = T("range", L["Líneas / chispas"], d.glow, "lines", { min = 1, max = 24, step = 1 })
  list[#list + 1] = T("range", L["Velocidad"], d.glow, "speed", { min = 0.05, max = 2, step = 0.05 })
  list[#list + 1] = T("range", L["Grosor"], d.glow, "thickness", { min = 1, max = 8, step = 1 })
  list[#list + 1] = T("toggle", L["Borde activado"], d.border, "enabled")
  list[#list + 1] = T("select", L["Estilo del borde"], d.border, "style", { options = opts("solid", L["Línea"], "tooltip", L["Ventana de ayuda"], "dialog", L["Diálogo"], "glow", L["Panel"]) })
  list[#list + 1] = T("range", L["Separación del borde"], d.border, "inset", { min = -10, max = 10, step = 1 })
  list[#list + 1] = T("range", L["Grosor del borde"], d.border, "size", { min = 1, max = 10, step = 1 })
  list[#list + 1] = T("color", L["Color del borde"], d.border, "color")
end

progressSection = function(d, list)
  if d.regionType ~= "icon" and d.regionType ~= "bar" and d.regionType ~= "progresstexture" then return end
  local from = { { value = 0, label = L["El mismo que la información dinámica"] } }
  for i = 1, #d.triggers do from[#from + 1] = { value = i, label = string.format(L["Activador %d"], i) } end
  list[#list + 1] = { type = "header", label = L["Progreso"] }
  list[#list + 1] = T("select", L["Tiempo o valor de"], d, "progressFrom", { options = from })
  list[#list + 1] = T("select", L["Icono de"], d, "iconFrom", { options = from })
  list[#list + 1] = T("input", L["Mínimo (0 = normal)"], d, "progressMin", { numeric = true })
  list[#list + 1] = T("input", L["Máximo (0 = normal)"], d, "progressMax", { numeric = true })
end

local function panelSection(d, list)
  local p = d.panel
  list[#list + 1] = { type = "header", label = L["Fondo del grupo"] }
  list[#list + 1] = T("toggle", L["Mostrar fondo y borde"], p, "enabled", { rebuild = true })
  if not p.enabled then return end
  list[#list + 1] = T("color", L["Color del fondo"], p, "color")
  list[#list + 1] = T("select", L["Estilo del borde"], p, "style", { options = opts("solid", L["Línea"], "tooltip", L["Ventana de ayuda"], "dialog", L["Diálogo"], "glow", L["Panel"]) })
  list[#list + 1] = T("range", L["Grosor del borde"], p, "size", { min = 0, max = 12, step = 1 })
  list[#list + 1] = T("color", L["Color del borde"], p, "borderColor")
  list[#list + 1] = T("range", L["Margen"], p, "pad", { min = -10, max = 40, step = 1 })
end

-- Estilos de un clic
stylesSection = function(d, list)
  local styles = WGA.styles[d.regionType]
  if not styles then return end
  list[#list + 1] = { type = "header", label = L["Estilos de un clic"] }
  list[#list + 1] = { type = "desc", label = L["Cambian solo el aspecto. Si no te gusta, pulsa Deshacer."] }
  local btns = {}
  for i, st in ipairs(styles) do btns[i] = { label = st[1], icon = "estilos", tip = st[2], func = function() WGA.ApplyStyle(d, i); ctx.changed(true) end } end
  list[#list + 1] = { type = "buttons", list = btns, grid = 3 }
end

-- Cambios a todas las auras de un grupo a la vez
groupEditSection = function(id, list)
  local ids = WGA.Descendants(id)
  list[#list + 1] = { type = "header", label = L["Cambiar todas sus auras a la vez"] }
  if #ids == 0 then list[#list + 1] = { type = "desc", label = L["Grupo vacío."] } return end
  local by = {}
  for _, cid in ipairs(ids) do local rt = WGA.GetData(cid).regionType; by[rt] = (by[rt] or 0) + 1 end
  list[#list + 1] = { type = "desc", label = string.format(L["Afecta a las %d auras del grupo y de los grupos que tenga dentro. El valor que ves es el de la primera."], #ids) }
  -- pick devuelve las tablas que se cambian en cada aura
  local function many(kind, label, key, pick, extra)
    local s = extra or {}
    s.type, s.label = kind, label
    local first
    for _, cid in ipairs(ids) do first = first or pick(WGA.GetData(cid))[1] end
    if not first then return end
    s.get = function() return first[key] end
    s.set = function(v)
      for _, cid in ipairs(ids) do
        local hit = pick(WGA.GetData(cid))
        if hit[1] then
          WGA.Snapshot(cid)
          for _, t in ipairs(hit) do t[key] = type(v) == "table" and WGA.CopyTable(v) or v end
          WGA.Normalize(WGA.GetData(cid)); WGA.Reload(cid)
        end
      end
    end
    list[#list + 1] = s
  end
  local function all(d) return { d } end
  local function only(rt) return function(d) return d.regionType == rt and { d } or {} end end
  local function sized(d) return d.regionType ~= "text" and { d } or {} end
  local function texts(d) return d.regionType == "text" and { d } or d.texts or {} end
  many("range", L["Ancho"], "width", sized, { min = 1, max = 600, step = 1 })
  many("range", L["Alto"], "height", sized, { min = 1, max = 600, step = 1 })
  many("range", L["Opacidad"], "alpha", all, { min = 0, max = 1, step = 0.05, percent = true })
  many("select", L["Capa"], "strata", all, { options = STRATA })
  many("select", L["Fuente de los textos"], "font", texts, { options = mediaList("font") })
  many("range", L["Tamaño de los textos"], "size", texts, { min = 6, max = 64, step = 1 })
  many("select", L["Contorno de los textos"], "outline", texts, { options = OUTLINES })
  many("color", L["Color de los textos"], "color", texts)
  many("select", L["Textura de las barras"], "texture", only("bar"), { options = mediaList("statusbar") })
  many("color", L["Color de las barras"], "barColor", only("bar"))
  many("range", L["Recorte de los iconos"], "zoom", only("icon"), { min = 0, max = 0.4, step = 0.01, percent = true })
  many("toggle", L["Barrido en los iconos"], "swipe", only("icon"))
  for _, rt in ipairs({ "icon", "bar", "text" }) do
    if by[rt] then
      local btns = {}
      for i, st in ipairs(WGA.styles[rt]) do
        btns[i] = { label = st[1], icon = "estilos", tip = st[2], func = function()
          for _, cid in ipairs(ids) do local c = WGA.GetData(cid); if c.regionType == rt then WGA.Snapshot(cid); WGA.ApplyStyle(c, i); WGA.Reload(cid) end end
          ctx.changed(true)
        end }
      end
      list[#list + 1] = { type = "desc", label = string.format(({ icon = L["Estilo para los iconos (%d)"], bar = L["Estilo para las barras (%d)"], text = L["Estilo para los textos (%d)"] })[rt], by[rt]) }
      list[#list + 1] = { type = "buttons", list = btns, grid = 3 }
    end
  end
end

local function clonesSection(d, list)
  local uses = false
  for _, t in ipairs(d.triggers) do
    if WGA.UNIT_FILTER_TYPES[t.type] and WGA.MULTI_UNITS[t.unit] and t.multi == "clone" then uses = true end
    if (t.type == "aura" and (t.multi == "clone" or t.multi == "smart")) or (t.type == "bossmod" and t.multi == "clone") or (t.type == "groupcd" and t.multi == "clone") or (t.type == "combatlog" and t.clonePerEvent) or (t.type == "custom" and t.mode == "stateupdate") then uses = true end
  end
  if not uses then return end
  list[#list + 1] = { type = "header", label = L["Clones (una copia por coincidencia)"] }
  list[#list + 1] = T("select", L["Crecer hacia"], d.clones, "grow", { options = GROW })
  list[#list + 1] = T("range", L["Separación"], d.clones, "spacing", { min = -20, max = 100, step = 1 })
  list[#list + 1] = T("range", L["Máximo (0 = sin límite)"], d.clones, "limit", { min = 0, max = 40, step = 1 })
end

local function usesCustomText(d)
  if d.regionType == "text" then return string.find(d.text or "", "%%c") end
  for _, t in ipairs(d.texts or {}) do if string.find(t.text or "", "%%c") then return true end end
  return false
end

---------------------------------------------------------------------------
-- Pestaña: visualización
---------------------------------------------------------------------------
function O.Display(id, d)
  local list = {}
  local rt = d.regionType
  if rt == "icon" then
    list[#list + 1] = { type = "header", label = L["Icono"] }
    list[#list + 1] = T("toggle", L["Icono automático (del activador)"], d, "autoIcon", { desc = L["Usa el icono del hechizo u objeto que encuentra el activador."] })
    list[#list + 1] = T("icon", L["Icono propio (ruta o ID de hechizo)"], d, "icon", { preview = function(t) local n = tonumber(t); if n then return C.SpellIcon(n) end return t ~= "" and t or nil end })
    list[#list + 1] = iconPicker(d)
    list[#list + 1] = T("color", L["Color del icono"], d, "color")
    list[#list + 1] = T("toggle", L["Blanco y negro"], d, "desaturate")
    list[#list + 1] = T("range", L["Recorte del borde"], d, "zoom", { min = 0, max = 0.4, step = 0.01, percent = true })
    list[#list + 1] = T("toggle", L["No deformar el icono"], d, "keepAspect")
    list[#list + 1] = T("range", L["Mover la imagen X"], d, "texX", { min = -0.4, max = 0.4, step = 0.01, percent = true })
    list[#list + 1] = T("range", L["Mover la imagen Y"], d, "texY", { min = -0.4, max = 0.4, step = 0.01, percent = true })
    list[#list + 1] = T("toggle", L["Ayuda al pasar el ratón"], d, "hoverTip", { desc = L["Enseña la descripción del hechizo. Con esto encendido, el aura no deja pasar los clics."] })
    sizeAndPosition(d, list)
    stylesSection(d, list)
    list[#list + 1] = { type = "header", label = L["Barrido de reutilización"] }
    list[#list + 1] = T("toggle", L["Activar barrido"], d, "swipe")
    list[#list + 1] = T("toggle", L["Barrido al revés"], d, "swipeReverse")
    list[#list + 1] = T("toggle", L["Borde brillante del barrido"], d, "cooldownEdge")
    list[#list + 1] = T("toggle", L["Invertir"], d, "inverse")
    list[#list + 1] = T("toggle", L["Ocultar los números de otros addons"], d, "hideNumbers", { desc = L["OmniCC y parecidos no pondrán su cuenta encima de este icono."] })
    textsSection(d, list)
    glowBorderSection(d, list)
  elseif rt == "bar" then
    list[#list + 1] = { type = "header", label = L["Barra"] }
    list[#list + 1] = T("select", L["Textura"], d, "texture", { options = mediaList("statusbar") })
    list[#list + 1] = T("select", L["Orientación"], d, "orientation", { options = ORIENT, rebuild = true })
    list[#list + 1] = T("color", L["Color de la barra"], d, "barColor")
    list[#list + 1] = T("color", L["Color del fondo"], d, "bgColor")
    list[#list + 1] = T("select", L["Icono"], d, "iconPos", { options = ICONPOS })
    list[#list + 1] = T("toggle", L["Icono automático"], d, "autoIcon")
    list[#list + 1] = T("icon", L["Icono propio"], d, "icon", { preview = function(t) local n = tonumber(t); if n then return C.SpellIcon(n) end return t ~= "" and t or nil end })
    list[#list + 1] = iconPicker(d)
    list[#list + 1] = T("toggle", L["Chispa"], d, "spark", { rebuild = true })
    if d.spark then
      list[#list + 1] = T("color", L["Color de la chispa"], d, "sparkColor")
      list[#list + 1] = T("range", L["Ancho de la chispa (0 = auto)"], d, "sparkWidth", { min = 0, max = 64, step = 1 })
      list[#list + 1] = T("range", L["Alto de la chispa (0 = auto)"], d, "sparkHeight", { min = 0, max = 128, step = 1 })
      list[#list + 1] = T("icon", L["Textura de la chispa (vacío = normal)"], d, "sparkTexture")
      list[#list + 1] = T("select", L["Mezcla de la chispa"], d, "sparkBlend", { options = BLEND })
      list[#list + 1] = T("select", L["Mostrar la chispa"], d, "sparkShow", { options = opts("always", L["Mientras avanza"], "full", L["También con la barra llena"], "empty", L["También con la barra vacía"], "both", L["Siempre"]) })
      list[#list + 1] = T("range", L["Chispa: desplazamiento X"], d, "sparkX", { min = -50, max = 50, step = 1 })
      list[#list + 1] = T("range", L["Chispa: desplazamiento Y"], d, "sparkY", { min = -50, max = 50, step = 1 })
    end
    list[#list + 1] = T("toggle", L["Invertir llenado"], d, "inverse")
    list[#list + 1] = T("toggle", L["Degradado"], d, "gradient")
    list[#list + 1] = T("color", L["Color final del degradado"], d, "gradientColor")
    list[#list + 1] = T("select", L["Dirección del degradado"], d, "gradientDir", { options = opts("", L["La de la barra"], "HORIZONTAL", L["Horizontal"], "VERTICAL", L["Vertical"]) })
    list[#list + 1] = T("toggle", L["Movimiento suave"], d, "smooth")
    list[#list + 1] = T("select", L["Textura del fondo"], d, "bgTexture", { options = (function() local l = mediaList("statusbar"); table.insert(l, 1, { value = "", label = L["Color liso"] }) return l end)() })
    list[#list + 1] = T("color", L["Color del icono"], d, "iconColor")
    list[#list + 1] = T("range", L["Recorte del borde del icono"], d, "iconZoom", { min = 0, max = 0.4, step = 0.01, percent = true })
    list[#list + 1] = T("color", L["Color de los tramos encima de la barra"], d, "overlayColor")
    list[#list + 1] = T("toggle", L["Ayuda al pasar el ratón"], d, "hoverTip", { desc = L["Enseña la descripción del hechizo. Con esto encendido, el aura no deja pasar los clics."] })
    list[#list + 1] = { type = "header", label = L["Marcas"] }
    list[#list + 1] = T("input", L["Marcas en segundos (ej. 3, 6, 9)"], d, "ticks", { width = "full" })
    list[#list + 1] = T("toggle", L["Las marcas son porcentajes"], d, "ticksPercent")
    list[#list + 1] = T("color", L["Color de las marcas"], d, "tickColor")
    list[#list + 1] = T("range", L["Grosor de las marcas"], d, "tickWidth", { min = 1, max = 8, step = 1 })
    sizeAndPosition(d, list)
    stylesSection(d, list)
    textsSection(d, list)
    glowBorderSection(d, list)
  elseif rt == "text" then
    list[#list + 1] = { type = "header", label = L["Texto"] }
    list[#list + 1] = T("input", L["Texto (códigos: %n %s %t %d %p %v %m %u %c %tt1 %mc %caster %id)"], d, "text", { width = "full" })
    list[#list + 1] = T("select", L["Fuente"], d, "font", { options = mediaList("font") })
    list[#list + 1] = T("range", L["Tamaño de letra"], d, "size", { min = 6, max = 96, step = 1 })
    list[#list + 1] = T("select", L["Contorno"], d, "outline", { options = OUTLINES })
    list[#list + 1] = T("select", L["Alineación"], d, "justify", { options = JUSTIFY })
    list[#list + 1] = T("color", L["Color"], d, "color")
    list[#list + 1] = T("select", L["Formato de tiempo"], d, "timeFormat", { options = TIMEFMT })
    list[#list + 1] = T("range", L["Decimales"], d, "decimals", { min = 0, max = 3, step = 1 })
    list[#list + 1] = T("toggle", L["Abreviar números (12.5k)"], d, "abbreviate")
    list[#list + 1] = T("toggle", L["Nombre con color de clase"], d, "classColor")
    list[#list + 1] = T("range", L["Decimales solo por debajo de (segundos, 0 = siempre)"], d, "decimalsBelow", { min = 0, max = 60, step = 1 })
    list[#list + 1] = T("range", L["Recortar nombres a (letras, 0 = no)"], d, "maxChars", { min = 0, max = 30, step = 1 })
    list[#list + 1] = T("select", L["Formato de nombres"], d, "nameFormat", { options = NAMEFMT })
    list[#list + 1] = T("toggle", L["Sombra"], d, "shadow")
    list[#list + 1] = T("color", L["Color de la sombra"], d, "shadowColor")
    list[#list + 1] = T("range", L["Sombra X"], d, "shadowX", { min = -5, max = 5, step = 1 })
    list[#list + 1] = T("range", L["Sombra Y"], d, "shadowY", { min = -5, max = 5, step = 1 })
    list[#list + 1] = T("range", L["Ancho fijo (0 = automático)"], d, "fixedWidth", { min = 0, max = 600, step = 1 })
    list[#list + 1] = T("toggle", L["Varias líneas"], d, "wordWrap")
    sizeAndPosition(d, list, true)
    stylesSection(d, list)
    glowBorderSection(d, list)
  elseif rt == "texture" then
    list[#list + 1] = { type = "header", label = L["Textura"] }
    list[#list + 1] = T("select", L["Textura incluida"], d, "texture", { options = mediaList("texture") })
    list[#list + 1] = T("icon", L["Ruta de textura"], d, "texture")
    list[#list + 1] = { type = "buttons", list = { { label = L["Elegir de la galería"], func = function()
      if WGA.UI.ShowTexturePicker then WGA.UI.ShowTexturePicker(function(path) d.texture = path; ctx.changed(true) end) end
    end } } }
    list[#list + 1] = T("color", L["Color"], d, "color")
    list[#list + 1] = T("select", L["Mezcla"], d, "blend", { options = BLEND })
    list[#list + 1] = T("range", L["Rotación"], d, "rotation", { min = 0, max = 360, step = 1 })
    list[#list + 1] = T("toggle", L["Espejo"], d, "mirror")
    list[#list + 1] = T("toggle", L["Blanco y negro"], d, "desaturate")
    sizeAndPosition(d, list)
    glowBorderSection(d, list)
  elseif rt == "progresstexture" then
    list[#list + 1] = { type = "header", label = L["Textura de progreso"] }
    list[#list + 1] = T("select", L["Forma"], d, "mode", { options = opts("circular", L["Anillo de segmentos"], "radial", L["Textura propia en círculo"], "linear", L["Lineal"]), rebuild = true })
    if d.mode == "radial" then
      list[#list + 1] = T("icon", L["Textura (ruta)"], d, "texture")
      list[#list + 1] = T("select", L["Textura incluida"], d, "texture", { options = mediaList("texture") })
      list[#list + 1] = T("range", L["Detalle (celdas por lado)"], d, "cells", { min = 6, max = 24, step = 1 })
      list[#list + 1] = T("range", L["Ángulo de inicio"], d, "startAngle", { min = 0, max = 360, step = 5 })
      list[#list + 1] = T("toggle", L["Sentido del reloj"], d, "clockwise")
    elseif d.mode == "linear" then
      list[#list + 1] = T("select", L["Orientación"], d, "orientation", { options = ORIENT })
      list[#list + 1] = T("select", L["Textura"], d, "texture", { options = mediaList("statusbar") })
    else
      list[#list + 1] = T("range", L["Segmentos"], d, "segments", { min = 8, max = 120, step = 1 })
      list[#list + 1] = T("range", L["Grosor del anillo"], d, "thickness", { min = 1, max = 40, step = 1 })
      list[#list + 1] = T("range", L["Ángulo de inicio"], d, "startAngle", { min = 0, max = 360, step = 5 })
      list[#list + 1] = T("toggle", L["Sentido del reloj"], d, "clockwise")
    end
    if d.mode ~= "circular" then list[#list + 1] = T("icon", L["Textura del fondo (vacío = la misma)"], d, "bgTexture") end
    list[#list + 1] = T("toggle", L["Movimiento suave"], d, "smooth")
    list[#list + 1] = T("color", L["Color del progreso"], d, "fgColor")
    list[#list + 1] = T("color", L["Color del fondo"], d, "bgColor")
    list[#list + 1] = T("toggle", L["Invertir"], d, "inverse")
    list[#list + 1] = T("toggle", L["Mostrar icono"], d, "showIcon")
    list[#list + 1] = T("toggle", L["Icono automático"], d, "autoIcon")
    list[#list + 1] = T("icon", L["Icono propio"], d, "icon", { preview = function(t) local n = tonumber(t); if n then return C.SpellIcon(n) end return t ~= "" and t or nil end })
    sizeAndPosition(d, list)
    textsSection(d, list)
    glowBorderSection(d, list)
  elseif rt == "model" then
    list[#list + 1] = { type = "header", label = L["Modelo 3D"] }
    list[#list + 1] = T("toggle", L["Mostrar el modelo de una unidad"], d, "useUnit", { rebuild = true })
    if d.useUnit then list[#list + 1] = T("select", L["Unidad"], d, "unit", { options = singleUnits() })
    else list[#list + 1] = T("input", L["Ruta del modelo (.m2) o ID de visualización"], d, "model", { width = "full" }) end
    list[#list + 1] = T("range", L["Giro"], d, "facing", { min = 0, max = 360, step = 5 })
    list[#list + 1] = T("range", L["Escala del modelo"], d, "modelScale", { min = 0.1, max = 5, step = 0.05 })
    list[#list + 1] = T("range", L["Desplazamiento X"], d, "modelX", { min = -10, max = 10, step = 0.1 })
    list[#list + 1] = T("range", L["Desplazamiento Y"], d, "modelY", { min = -10, max = 10, step = 0.1 })
    list[#list + 1] = T("range", L["Distancia"], d, "modelZ", { min = -10, max = 10, step = 0.1 })
    sizeAndPosition(d, list)
    textsSection(d, list)
    glowBorderSection(d, list)
  elseif rt == "stopmotion" then
    list[#list + 1] = { type = "header", label = L["Animación por cuadros"] }
    list[#list + 1] = T("icon", L["Hoja de cuadros (ruta de textura)"], d, "texture")
    list[#list + 1] = T("range", L["Filas"], d, "rows", { min = 1, max = 32, step = 1 })
    list[#list + 1] = T("range", L["Columnas"], d, "columns", { min = 1, max = 32, step = 1 })
    list[#list + 1] = T("range", L["Cuadros"], d, "frames", { min = 1, max = 256, step = 1 })
    list[#list + 1] = T("range", L["Cuadros por segundo"], d, "fps", { min = 1, max = 60, step = 1 })
    list[#list + 1] = T("select", L["Reproducción"], d, "mode", { options = opts("loop", L["En bucle"], "once", L["Una vez"], "progress", L["Según el progreso"]) })
    list[#list + 1] = T("color", L["Color"], d, "color")
    list[#list + 1] = T("select", L["Mezcla"], d, "blend", { options = BLEND })
    sizeAndPosition(d, list)
    textsSection(d, list)
    glowBorderSection(d, list)
  elseif rt == "empty" then
    list[#list + 1] = { type = "desc", label = L["Sin imagen propia: solo textos y elementos extra."] }
    sizeAndPosition(d, list)
    textsSection(d, list)
  elseif rt == "group" then
    list[#list + 1] = { type = "desc", label = L["Un grupo mueve juntas todas sus auras. Las posiciones de cada aura son relativas al grupo."] }
    sizeAndPosition(d, list, true)
    groupEditSection(id, list)
    panelSection(d, list)
  elseif rt == "dynamicgroup" then
    list[#list + 1] = { type = "header", label = L["Grupo dinámico"] }
    list[#list + 1] = { type = "desc", label = L["Ordena automáticamente las auras visibles, sin dejar huecos."] }
    list[#list + 1] = T("select", L["Crecer hacia"], d, "grow", { options = GROW, rebuild = true })
    list[#list + 1] = T("select", L["Alineación"], d, "align", { options = ALIGN })
    list[#list + 1] = T("range", L["Separación"], d, "spacing", { min = -20, max = 100, step = 1 })
    list[#list + 1] = T("select", L["Orden"], d, "sort", { options = SORT, rebuild = true })
    if d.sort == "hybrid" then
      list[#list + 1] = T("input", L["Auras primero (nombres separados por comas, en orden)"], d, "hybridList", { width = "full" })
      list[#list + 1] = T("toggle", L["Las elegidas van al principio"], d, "hybridFirst")
      list[#list + 1] = T("toggle", L["El resto: más tiempo primero"], d, "hybridDescending")
    end
    if d.sort == "custom" then
      list[#list + 1] = T("code", L["Orden propio: function(a, b) return verdadero si a va antes end"], d, "sortCode", { height = 80,
        error = function() return WGA.errors[id .. ":sort"] or "" end })
    end
    list[#list + 1] = T("toggle", L["Animar los cambios de posición"], d, "animate")
    if d.grow == "CIRCLE" then
      list[#list + 1] = T("select", L["Tamaño del círculo"], d, "circleBy", { options = opts("radius", L["Radio fijo"], "spacing", L["Según la separación"]) })
      list[#list + 1] = T("range", L["Radio"], d, "radius", { min = 10, max = 400, step = 1 })
      list[#list + 1] = T("range", L["Arco (grados)"], d, "arc", { min = 30, max = 360, step = 5 })
      list[#list + 1] = T("range", L["Ángulo de inicio"], d, "startAngle", { min = 0, max = 360, step = 5 })
      list[#list + 1] = T("toggle", L["Sentido del reloj"], d, "clockwise")
    elseif d.grow == "UNITFRAME" then
      list[#list + 1] = { type = "desc", label = L["Cada copia se pone sobre el marco de su unidad (grupo, banda, ElvUI, Grid, VuhDo...). Úsalo con activadores de grupo y un clon por unidad."] }
      list[#list + 1] = T("select", L["Poner sobre"], d, "unitTarget", { options = opts("frame", L["Marco de unidad"], "nameplate", L["Placa de nombre"]) })
      list[#list + 1] = T("select", L["Punto sobre el marco"], d, "unitPoint", { options = POINTS })
      list[#list + 1] = T("range", L["Desplazamiento X"], d, "unitX", { min = -100, max = 100, step = 1 })
      list[#list + 1] = T("range", L["Desplazamiento Y"], d, "unitY", { min = -100, max = 100, step = 1 })
      list[#list + 1] = T("select", L["Varias en la misma unidad crecen hacia"], d, "unitGrow", { options = opts("RIGHT", L["Derecha"], "LEFT", L["Izquierda"], "UP", L["Arriba"], "DOWN", L["Abajo"]) })
    elseif d.grow == "CUSTOM" then
      list[#list + 1] = T("code", L["Posición propia: function(i, total, ancho, alto, estado) return x, y end"], d, "growCode", { height = 90,
        error = function() return WGA.errors[id .. ":grow"] or "" end })
    end
    if d.grow == "GRID" then list[#list + 1] = T("range", L["Columnas"], d, "columns", { min = 1, max = 20, step = 1 })
      list[#list + 1] = T("select", L["Orden de la cuadrícula"], d, "gridType", { options = GRIDS })
      list[#list + 1] = T("range", L["Separación entre líneas (-1 = la misma)"], d, "rowSpacing", { min = -1, max = 100, step = 1 })
    elseif d.grow ~= "CIRCLE" and d.grow ~= "UNITFRAME" and d.grow ~= "CUSTOM" then
      list[#list + 1] = T("range", L["Escalonado"], d, "stagger", { min = -50, max = 50, step = 1 })
    end
    list[#list + 1] = T("range", L["Máximo visibles (0 = sin límite)"], d, "limit", { min = 0, max = 40, step = 1 })
    sizeAndPosition(d, list, true)
    groupEditSection(id, list)
    panelSection(d, list)
  end
  if rt == "text" or rt == "texture" then O.SubsSection(d, list) end
  if not WGA.IsGroup(d) then
    clonesSection(d, list)
    if usesCustomText(d) then
      list[#list + 1] = { type = "header", label = L["Texto personalizado (%c)"] }
      list[#list + 1] = T("code", L["Función que devuelve los textos de %c, %c1, %c2..."], d, "customText", { height = 110,
        error = function() return WGA.errors[id .. ":customText"] or "" end })
    end
  end
  return list
end

---------------------------------------------------------------------------
-- Pestaña: activadores
---------------------------------------------------------------------------
local function triggerFields(t, i, d)
  local f = {}
  local function add(s) f[#f + 1] = s end
  -- filtro por número: casilla, operador y valor
  local function numberFilter(label, use, opKey, key)
    add(T("toggle", label, t, use, { rebuild = true }))
    if t[use] then
      add(T("select", L["Operador"], t, opKey, { options = OPERATORS }))
      add(T("input", L["Valor"], t, key, { numeric = true }))
    end
  end
  local function moreUnitFilters()
    add(T("input", L["Solo unidades con este nombre"], t, "filterName"))
    add(T("select", L["Con esta marca de banda"], t, "filterMark", { options = MARKS }))
    add(T("select", L["Jugadores o PNJ"], t, "filterPlayer", { options = opts("any", L["Da igual"], "yes", L["Solo jugadores"], "no", L["Solo PNJ"]) }))
    if t.unit == "group" or t.unit == "raid" or t.unit == "party" then add(T("toggle", L["Incluir mascotas"], t, "includePets")) end
  end
  -- unidad con sus filtros, para todos los activadores que miran una unidad
  local function unitFields()
    add(T("select", L["Unidad"], t, "unit", { options = units(), rebuild = true }))
    if WGA.MULTI_UNITS[t.unit] then
      add(T("select", L["Varias unidades"], t, "multi", { options = opts("clone", L["Un clon por unidad"], "first", L["La primera que coincida"], "count", L["Contar unidades"]), rebuild = true }))
      if t.multi == "count" then
        add(T("select", L["Operador de cantidad"], t, "countOp", { options = OPERATORS }))
        add(T("input", L["Cantidad de unidades"], t, "count", { numeric = true }))
      end
      add(T("toggle", L["Solo unidades a mi alcance"], t, "inRange"))
      add(T("select", L["Filtrar por rol"], t, "filterRole", { options = opts("any", L["Da igual"], "TANK", L["Tanque"], "HEALER", L["Sanador"], "DAMAGER", L["Daño"]) }))
      add(T("input", L["Filtrar por clase (ej. PRIEST, DRUID)"], t, "filterClass"))
      add(T("toggle", L["Ignorar muertos"], t, "ignoreDead"))
      add(T("toggle", L["Ignorarme a mí"], t, "ignoreSelf"))
    end
    add(T("input", L["Filtrar por ID de PNJ (separados por comas)"], t, "filterNpc"))
    add(T("select", L["Filtrar por actitud"], t, "filterHostility", { options = opts("any", L["Da igual"], "hostile", L["Hostil"], "friendly", L["Amistoso"]) }))
    moreUnitFilters()
  end
  if t.type == "aura" then
    add(T("input", L["Hechizos: nombres o IDs separados por comas"], t, "names", { width = "full" }))
    add(searchButton(L["Buscar hechizo y agregarlo"], appendName(t, "names")))
    add(T("select", L["Comparar nombre"], t, "matchMode", { options = opts("exact", L["Exacto"], "contains", L["Contiene"], "pattern", L["Patrón de Lua"]) }))
    local ulist = units()
    ulist[#ulist + 1] = { value = "multi", label = L["Varios objetivos (mis auras en cualquier enemigo)"] }
    add(T("select", L["Unidad"], t, "unit", { options = ulist, rebuild = true }))
    add(T("select", L["Tipo"], t, "harmful", { options = opts(false, L["Beneficio"], true, L["Perjuicio"], "both", L["Beneficios y perjuicios"]) }))
    add(T("select", L["Mostrar cuando"], t, "show", { options = opts("present", L["Está presente"], "missing", L["Falta"], "always", L["Siempre"]) }))
    add(T("select", L["Lanzador"], t, "caster", { options = opts("any", L["Cualquiera"], "mine", L["Solo mías"], "notmine", L["De otros"]) }))
    if MAJOR >= 3 then add(T("toggle", L["Solo robables / purgables"], t, "stealable")) end
    add(T("toggle", L["Leer números del texto de ayuda (%tt1, %tt2, %tt3)"], t, "tooltip"))
    add(T("toggle", L["Filtrar por cargas"], t, "useStacks", { rebuild = true }))
    if t.useStacks then
      add(T("select", L["Operador de cargas"], t, "stacksOp", { options = OPERATORS }))
      add(T("input", L["Cargas"], t, "stacks", { numeric = true }))
    end
    add(T("toggle", L["Filtrar por tiempo restante"], t, "useRemaining", { rebuild = true }))
    if t.useRemaining then
      add(T("select", L["Operador de tiempo"], t, "remainingOp", { options = OPERATORS }))
      add(T("input", L["Segundos"], t, "remaining", { numeric = true }))
    end
    add(T("input", L["Tipo de disipación (Magic, Curse, Poison, Disease)"], t, "dispel"))
    local multi = t.unit == "group" or t.unit == "party" or t.unit == "raid" or t.unit == "boss" or t.unit == "arena" or t.unit == "nameplate"
    add(T("input", L["Ignorar estas auras"], t, "ignoreNames"))
    add(T("select", L["Si hay varias, usar"], t, "pick", { options = opts("first", L["La primera"], "longest", L["La que más dura"], "shortest", L["La que menos dura"], "stacks", L["La de más cargas"]) }))
    numberFilter(L["Filtrar por duración total"], "useTotal", "totalOp", "total")
    numberFilter(L["Filtrar por número de auras en la unidad"], "useMatches", "matchesOp", "matches")
    add(T("toggle", L["Valer cualquier aura (sin nombres)"], t, "anyAura"))
    if t.show == "missing" then add(T("toggle", L["Avisar también si la unidad no existe"], t, "missingIfNoUnit")) end
    moreUnitFilters()
    if multi then
      add(T("toggle", L["Guardar quién la tiene y quién no (%{affected}, %{unaffected})"], t, "listAffected"))
      add(T("select", L["Varias unidades"], t, "multi", { options = opts("first", L["La primera que coincida"], "count", L["Contar unidades"], "clone", L["Un clon por unidad"], "smart", L["Grupo inteligente (clones + total)"]), rebuild = true }))
      add(T("toggle", L["Solo unidades a mi alcance"], t, "inRange"))
      add(T("select", L["Filtrar por rol"], t, "filterRole", { options = opts("any", L["Da igual"], "TANK", L["Tanque"], "HEALER", L["Sanador"], "DAMAGER", L["Daño"]) }))
      add(T("input", L["Filtrar por clase (ej. PRIEST, DRUID)"], t, "filterClass"))
      add(T("input", L["Filtrar por ID de PNJ (separados por comas)"], t, "filterNpc"))
      add(T("select", L["Filtrar por actitud"], t, "filterHostility", { options = opts("any", L["Da igual"], "hostile", L["Hostil"], "friendly", L["Amistoso"]) }))
      add(T("toggle", L["Ignorar muertos"], t, "ignoreDead"))
      add(T("toggle", L["Ignorar desconectados"], t, "ignoreDisconnected"))
      add(T("toggle", L["Ignorarme a mí"], t, "ignoreSelf"))
      add(T("toggle", L["Contar coincidencias por unidad (en cargas)"], t, "perUnitCount"))
      if t.multi == "count" or t.multi == "smart" then
        add(T("select", L["Operador"], t, "countOp", { options = OPERATORS }))
        add(T("input", L["Cantidad de unidades"], t, "count", { numeric = true }))
      end
    end
  elseif t.type == "cooldown" then
    add(T("input", t.isItem and L["Objeto: nombre o ID"] or L["Hechizo: nombre o ID"], t, "spell"))
    if not t.isItem then add(searchButton(nil, function(name) t.spell = name end)) end
    add(T("toggle", L["Es un objeto"], t, "isItem", { rebuild = true }))
    add(T("select", L["Mostrar cuando"], t, "show", { options = opts("cooldown", L["En reutilización"], "ready", L["Listo"], "always", L["Siempre"]) }))
    add(T("toggle", L["Ignorar tiempo global"], t, "ignoreGCD"))
    if not t.isItem then
      add(T("toggle", L["Listo solo si se puede usar (recursos)"], t, "checkUsable"))
      add(T("toggle", L["Listo solo si el objetivo está al alcance"], t, "checkRange"))
      numberFilter(L["Filtrar por cargas del hechizo"], "useCharges", "chargesOp", "charges")
    end
    if t.show ~= "ready" then numberFilter(L["Filtrar por tiempo restante"], "useRemaining", "remainingOp", "remaining") end
  elseif t.type == "health" or t.type == "power" then
    unitFields()
    if t.type == "power" and C.hasPowerTypes then add(T("select", L["Tipo de poder"], t, "powerType", { options = powerTypes() })) end
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Valor"], t, "value", { numeric = true }))
    add(T("toggle", L["Usar porcentaje"], t, "percent"))
  elseif t.type == "status" then
    add(T("select", L["Estado"], t, "state", { options = opts("combat", L["En combate"], "nocombat", L["Fuera de combate"], "target", L["Tiene objetivo"],
      "notarget", L["Sin objetivo"], "hostile", L["Objetivo hostil"], "friendly", L["Objetivo amistoso"], "dead", L["Muerto o fantasma"],
      "alive", L["Vivo"], "resting", L["Descansando"], "stealth", L["En sigilo"], "mounted", L["Montado"], "vehicle", L["En vehículo"],
      "pet", L["Tiene mascota"], "group", L["En grupo"], "raid", L["En banda"], "swimming", L["Nadando"], "flying", L["Volando"],
      "indoors", L["En interior"], "outdoors", L["Al aire libre"], "pvp", L["JcJ activado"], "always", L["Siempre"]) }))
  elseif t.type == "form" then
    local forms = { { value = 0, label = L["Sin forma"] } }
    for k = 1, (GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) do
      local _, name = GetShapeshiftFormInfo(k)
      forms[#forms + 1] = { value = k, label = k .. ": " .. tostring(name or "?") }
    end
    if #forms == 1 then for k = 1, 6 do forms[#forms + 1] = { value = k, label = tostring(k) } end end
    add(T("select", L["Forma / actitud"], t, "form", { options = forms }))
  elseif t.type == "combatlog" then
    add(T("input", L["Eventos (ej. SPELL_CAST_SUCCESS, SPELL_AURA_APPLIED)"], t, "subevents", { width = "full" }))
    add(T("input", L["Hechizos (vacío = todos)"], t, "spells", { width = "full" }))
    local srcs = opts("any", L["Cualquiera"], "player", L["Yo"], "target", L["Mi objetivo"], "focus", L["Mi foco"], "pet", L["Mi mascota"], "group", L["Mi grupo"], "hostile", L["Hostil"])
    add(T("select", L["Origen"], t, "source", { options = srcs }))
    add(T("input", L["Nombre del origen (opcional)"], t, "sourceName"))
    add(T("select", L["Destino"], t, "dest", { options = srcs }))
    add(T("input", L["Nombre del destino (opcional)"], t, "destName"))
    add(T("input", L["Mostrar durante (segundos)"], t, "duration", { numeric = true }))
    add(T("select", L["Escuela"], t, "school", { options = opts(0, L["Cualquiera"], 1, L["Física"], 2, L["Sagrado"], 4, L["Fuego"], 8, L["Naturaleza"], 16, L["Escarcha"], 32, L["Sombras"], 64, L["Arcano"]) }))
    add(T("input", L["Cantidad mínima (0 = cualquiera)"], t, "minAmount", { numeric = true }))
    add(T("toggle", L["Solo críticos"], t, "onlyCrit"))
    add(T("toggle", L["Solo golpes que matan (sobremuerte)"], t, "onlyOverkill"))
    add(T("toggle", L["Un clon por cada evento"], t, "clonePerEvent"))
    local kinds = opts("any", L["Da igual"], "player", L["Jugador"], "npc", L["PNJ"], "pet", L["Mascota"], "hostile", L["Hostil"], "neutral", L["Neutral"], "friendly", L["Amistoso"], "outsider", L["Fuera de mi grupo"])
    add(T("select", L["Tipo de origen"], t, "sourceType", { options = kinds }))
    add(T("input", L["ID de PNJ del origen"], t, "sourceNpc"))
    add(T("select", L["Tipo de destino"], t, "destType", { options = kinds }))
    add(T("input", L["ID de PNJ del destino"], t, "destNpc"))
    add(T("input", L["Tipo de fallo (ej. DODGE, PARRY, RESIST)"], t, "missType"))
    add(T("input", L["Hechizo cortado, disipado o robado"], t, "extraSpells"))
  elseif t.type == "cast" then
    unitFields()
    add(T("input", L["Hechizos (vacío = todos)"], t, "spells"))
    add(T("select", L["Tipo"], t, "castType", { options = opts("any", L["Cualquiera"], "cast", L["Lanzamiento"], "channel", L["Canalizado"]) }))
    add(T("select", L["Interrumpible"], t, "interruptible", { options = opts("any", L["Da igual"], "yes", L["Sí"], "no", L["No"]) }))
    add(T("select", L["Mostrar cuando"], t, "show", { options = opts("present", L["Está lanzando"], "missing", L["No está lanzando"]) }))
    numberFilter(L["Filtrar por tiempo restante"], "useRemaining", "remainingOp", "remaining")
    add(T("toggle", L["Solo si me apunta a mí"], t, "onMe"))
  elseif t.type == "totem" then
    add(T("select", L["Ranura"], t, "slot", { options = opts(0, L["Cualquiera"], 1, L["Fuego"], 2, L["Tierra"], 3, L["Agua"], 4, L["Aire"]) }))
    add(T("input", L["Nombre (opcional)"], t, "name"))
  elseif t.type == "runes" then
    add(T("select", L["Runa"], t, "rune", { options = opts(0, L["Contar runas listas"], 1, "1", 2, "2", 3, "3", 4, "4", 5, "5", 6, "6"), rebuild = true }))
    if t.rune == 0 then
      if GetRuneType then add(T("select", L["Tipo de runa"], t, "runeType", { options = opts(0, L["Cualquiera"], 1, L["Sangre"], 2, L["Profano"], 3, L["Escarcha"], 4, L["Muerte"]) })) end
      add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
      add(T("input", L["Runas"], t, "value", { numeric = true }))
    end
  elseif t.type == "combo" then
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Puntos"], t, "value", { numeric = true }))
  elseif t.type == "threat" then
    unitFields()
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Amenaza (%)"], t, "value", { numeric = true }))
    add(T("toggle", L["Solo si estoy tanqueando"], t, "tanking"))
  elseif t.type == "itemcount" then
    add(T("input", L["Objeto: nombre o ID"], t, "item"))
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Cantidad"], t, "value", { numeric = true }))
    add(T("toggle", L["Contar cargas"], t, "charges"))
  elseif t.type == "range" then
    add(T("select", L["Medir con"], t, "mode", { options = opts("spell", L["Un hechizo"], "yards", L["Metros aproximados"]), rebuild = true }))
    unitFields()
    if t.mode == "yards" then
      add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
      add(T("input", L["Metros (yardas)"], t, "yards", { numeric = true }))
    else
      add(T("input", L["Hechizo para medir el alcance"], t, "spell"))
      add(T("select", L["Mostrar cuando"], t, "show", { options = opts("out", L["Fuera de alcance"], "in", L["Al alcance"]) }))
    end
  elseif t.type == "bossmod" then
    add({ type = "desc", label = L["Usa las barras de Centinela Boss Mods, DBM o BigWigs si están cargados. Otros addons pueden usar WGAuras.BossTimerStart(id, texto, segundos, icono)."] })
    add(T("select", L["Qué seguir"], t, "what", { options = opts("timer", L["Barras de tiempo"], "warning", L["Avisos de Centinela"]), rebuild = true }))
    if t.what == "warning" then
      add(T("input", L["El aviso contiene (vacío = todos)"], t, "text", { width = "full" }))
      add(T("input", L["Mostrar durante (segundos)"], t, "warnDuration", { numeric = true }))
      return f
    end
    add(T("select", L["Addon"], t, "source", { options = opts("any", L["Cualquiera"], "centinela", "Centinela", "dbm", "DBM", "bigwigs", "BigWigs") }))
    add(T("input", L["Texto de la barra contiene (vacío = todas)"], t, "text", { width = "full" }))
    add(T("toggle", L["Filtrar por tiempo restante"], t, "useRemaining", { rebuild = true }))
    if t.useRemaining then
      add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
      add(T("input", L["Segundos"], t, "value", { numeric = true }))
    end
    add(T("select", L["Varias barras"], t, "multi", { options = opts("first", L["La que termina antes"], "clone", L["Un clon por barra"]) }))
  elseif t.type == "swing" then
    add(T("select", L["Mano"], t, "hand", { options = opts("main", L["Mano principal"], "off", L["Mano secundaria"], "ranged", L["A distancia"]) }))
  elseif t.type == "gcd" then
    add({ type = "desc", label = L["Se activa mientras corre el tiempo global de reutilización."] })
  elseif t.type == "conditions" then
    local keys = { { "combat", L["En combate"] }, { "alive", L["Vivo"] }, { "target", L["Tiene objetivo"] }, { "hostile", L["Objetivo hostil"] },
      { "mounted", L["Montado"] }, { "resting", L["Descansando"] }, { "stealth", L["En sigilo"] }, { "group", L["En grupo"] },
      { "raid", L["En banda"] }, { "vehicle", L["En vehículo"] }, { "pet", L["Tiene mascota"] }, { "moving", L["En movimiento"] }, { "indoors", L["En interior"] } }
    for _, k in ipairs(keys) do add(T("select", k[2], t, k[1], { options = YESNO })) end
  elseif t.type == "unitinfo" then
    unitFields()
    add(T("input", L["Clases (ej. MAGE, PRIEST; vacío = todas)"], t, "class"))
    add(T("select", L["Actitud"], t, "hostility", { options = opts("any", L["Da igual"], "hostile", L["Hostil"], "neutral", L["Neutral"], "friendly", L["Amistoso"]) }))
    add(T("select", L["Es jugador"], t, "isPlayer", { options = YESNO }))
    add(T("select", L["Clasificación"], t, "classification", { options = opts("any", L["Da igual"], "normal", L["Normal"], "elite", L["Élite"], "rare", L["Raro"], "rareelite", L["Raro élite"], "boss", L["Jefe"]) }))
    add(T("select", L["Marca de banda"], t, "raidMark", { options = opts(0, L["Da igual"], -1, L["Sin marca"], 1, L["Estrella"], 2, L["Círculo"], 3, L["Diamante"], 4, L["Triángulo"], 5, L["Luna"], 6, L["Cuadrado"], 7, L["Cruz"], 8, L["Calavera"]) }))
    add(T("input", L["Nivel mínimo (0 = sin límite)"], t, "minLevel", { numeric = true }))
    add(T("input", L["Nivel máximo (0 = sin límite)"], t, "maxLevel", { numeric = true }))
    add(T("input", L["Nombre (vacío = cualquiera)"], t, "name"))
    add(T("select", L["Rol"], t, "role", { options = opts("any", L["Da igual"], "TANK", L["Tanque"], "HEALER", L["Sanador"], "DAMAGER", L["Daño"]) }))
  elseif t.type == "equipment" then
    add(T("input", L["Objetos: nombres o IDs separados por comas"], t, "items", { width = "full" }))
    add(T("input", L["Cuántos equipados como mínimo"], t, "count", { numeric = true }))
  elseif t.type == "slotcd" then
    add(T("select", L["Ranura"], t, "slot", { options = opts(13, L["Abalorio 1"], 14, L["Abalorio 2"], 1, L["Cabeza"], 6, L["Cintura"], 10, L["Manos"], 15, L["Espalda"], 16, L["Mano principal"], 17, L["Mano secundaria"]) }))
    add(T("select", L["Mostrar cuando"], t, "show", { options = opts("cooldown", L["En reutilización"], "ready", L["Listo"], "always", L["Siempre"]) }))
  elseif t.type == "known" then
    local kinds = opts("spell", L["Hechizo"], "talent", L["Talento"], "glyph", L["Glifo"])
    if GetPvpTalentInfo then kinds[#kinds + 1] = { value = "pvptalent", label = L["Talento JcJ"] } end
    add(T("select", L["Tipo"], t, "kind", { options = kinds }))
    add(T("input", L["Nombre o ID"], t, "name"))
    add(T("toggle", L["Activar cuando NO se conoce"], t, "invert"))
  elseif t.type == "stat" then
    add(T("select", L["Estadística"], t, "stat", { options = opts("strength", L["Fuerza"], "agility", L["Agilidad"], "stamina", L["Aguante físico"], "intellect", L["Intelecto"],
      "spirit", L["Espíritu"], "attackpower", L["Poder de ataque"], "rangedap", L["Poder de ataque a distancia"], "spellpower", L["Poder con hechizos"],
      "healing", L["Sanación"], "crit", L["Crítico (%)"], "spellcrit", L["Crítico de hechizos (%)"], "haste", L["Celeridad (%)"], "spellhaste", L["Celeridad de hechizos (%)"],
      "hit", L["Golpe (%)"], "spellhit", L["Golpe con hechizos (%)"], "expertise", L["Pericia"], "armor", L["Armadura"], "dodge", L["Esquivar (%)"],
      "parry", L["Parar (%)"], "block", L["Bloquear (%)"], "mastery", L["Maestría"], "speed", L["Velocidad (%)"]) }))
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Valor"], t, "value", { numeric = true }))
  elseif t.type == "overlay" then
    add(T("input", L["Hechizos con brillo (vacío = cualquiera)"], t, "spells", { width = "full" }))
    add(searchButton(L["Buscar hechizo y agregarlo"], appendName(t, "spells")))
  elseif t.type == "chat" then
    add(T("input", L["Canales (SAY, YELL, PARTY, RAID, WHISPER, GUILD, MONSTER_YELL...)"], t, "channels", { width = "full" }))
    add(T("input", L["El mensaje contiene (vacío = cualquiera)"], t, "text", { width = "full" }))
    add(T("input", L["Remitente (vacío = cualquiera)"], t, "sender"))
    add(T("input", L["Mostrar durante (segundos)"], t, "duration", { numeric = true }))
  elseif t.type == "misc" then
    add(T("select", L["Qué revisar"], t, "kind", { options = opts("xp", L["Experiencia (%)"], "money", L["Oro"], "pethappiness", L["Felicidad de la mascota"],
      "stagger", L["Aplazamiento (%)"], "lossofcontrol", L["Pérdida de control"], "readycheck", L["Comprobación de banda"], "encounter", L["Encuentro con jefe"]), rebuild = true }))
    if t.kind == "xp" or t.kind == "money" or t.kind == "pethappiness" or t.kind == "stagger" then
      add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
      add(T("input", L["Valor"], t, "value", { numeric = true }))
    end
  elseif t.type == "currency" then
    add(T("input", L["Moneda: nombre, ID, honor o arena"], t, "currency", { width = "full" }))
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Cantidad"], t, "value", { numeric = true }))
  elseif t.type == "petbehavior" then
    add(T("select", L["Comportamiento"], t, "behavior", { options = opts("aggressive", L["Agresivo"], "defensive", L["Defensivo"], "passive", L["Pasivo"], "assist", L["Asistir"]) }))
  elseif t.type == "queued" then
    add(T("input", L["Hechizo en cola (ej. Golpe heroico)"], t, "spell"))
    add(searchButton(nil, function(name) t.spell = name end))
  elseif t.type == "itemtype" then
    add(T("input", L["Tipo de objeto (ej. Escudos, Varitas, Armas de dos manos)"], t, "itemType", { width = "full" }))
  elseif t.type == "groupcd" then
    add({ type = "desc", label = L["Muestra las reutilizaciones de tus compañeros de grupo que también usan WG Auras."] })
    add(T("input", L["Hechizos (nombres o IDs)"], t, "spells", { width = "full" }))
    add(searchButton(L["Buscar hechizo y agregarlo"], appendName(t, "spells")))
    add(T("select", L["Mostrar cuando"], t, "show", { options = opts("ready", L["Listo"], "cooldown", L["En reutilización"], "always", L["Siempre"]) }))
    add(T("select", L["Varios compañeros"], t, "multi", { options = opts("clone", L["Un clon por compañero"], "first", L["El primero"]) }))
  elseif t.type == "reputation" then
    add(T("toggle", L["Usar la facción que sigues en la barra"], t, "useWatched", { rebuild = true }))
    if not t.useWatched then add(T("input", L["Facción (nombre exacto)"], t, "faction", { width = "full" })) end
    local st = { { value = 0, label = L["Cualquiera"] } }
    for i, n in ipairs(WGA.standingNames or {}) do st[#st + 1] = { value = i, label = n } end
    add(T("select", L["Nivel mínimo"], t, "standing", { options = st }))
    add(T("select", L["Operador"], t, "op", { options = OPERATORS }))
    add(T("input", L["Progreso dentro del nivel (%)"], t, "value", { numeric = true }))
  elseif t.type == "gtfo" then
    add({ type = "desc", label = L["Necesita el addon GTFO. Se muestra cuando GTFO avisa que estás en algo que hace daño."] })
    add(T("select", L["Tipo de aviso"], t, "level", { options = opts(0, L["Cualquiera"], 1, L["Daño alto"], 2, L["Daño bajo"], 3, L["Daño de caída"], 4, L["Daño amistoso"]) }))
    add(T("input", L["Mostrar durante (segundos)"], t, "duration", { numeric = true }))
  elseif t.type == "cdevent" then
    add(T("select", L["Cuándo"], t, "event", { options = opts("ready", L["Al quedar lista"], "start", L["Al empezar la reutilización"], "charges", L["Al cambiar las cargas"]) }))
    add(T("input", L["Hechizo u objeto: nombre o ID"], t, "spell"))
    add(searchButton(nil, function(name) t.spell = name end))
    add(T("toggle", L["Es un objeto"], t, "isItem"))
    add(T("select", L["O una ranura de equipo"], t, "slot", { options = opts(0, L["Ninguna"], 13, L["Abalorio 1"], 14, L["Abalorio 2"], 6, L["Cintura"], 10, L["Manos"], 15, L["Espalda"]) }))
    add(T("input", L["Mostrar durante (segundos)"], t, "duration", { numeric = true }))
  elseif t.type == "classspec" then
    local cl = { { value = "", label = L["Cualquiera"] } }
    for _, c in ipairs(C.Classes()) do cl[#cl + 1] = { value = c, label = (O.CLASSNAMES and O.CLASSNAMES[c]) or c } end
    add(T("select", L["Clase"], t, "class", { options = cl }))
    add(T("select", L["Especialización / rama de talentos"], t, "spec", { options = opts(0, L["Cualquiera"], 1, L["Rama %d"]:format(1), 2, L["Rama %d"]:format(2), 3, L["Rama %d"]:format(3), 4, L["Rama %d"]:format(4)) }))
  elseif t.type == "weaponenchant" then
    add(T("select", L["Mano"], t, "hand", { options = opts("main", L["Mano principal"], "off", L["Mano secundaria"]) }))
    add(T("input", L["El encantamiento contiene (vacío = cualquiera)"], t, "text", { width = "full" }))
    add(T("select", L["Mostrar cuando"], t, "show", { options = opts("present", L["Está presente"], "missing", L["Falta"]) }))
    add(T("toggle", L["Filtrar por tiempo restante"], t, "useRemaining", { rebuild = true }))
    if t.useRemaining then
      add(T("select", L["Operador de tiempo"], t, "op", { options = OPERATORS }))
      add(T("input", L["Segundos"], t, "value", { numeric = true }))
    end
  elseif t.type == "spellcast" then
    unitFields()
    add(T("input", L["Hechizos (vacío = todos)"], t, "spells", { width = "full" }))
    add(searchButton(L["Buscar hechizo y agregarlo"], appendName(t, "spells")))
    add(T("input", L["Mostrar durante (segundos)"], t, "duration", { numeric = true }))
  elseif t.type == "combatevent" then
    add(T("select", L["Cuándo"], t, "event", { options = opts("enter", L["Entraste en combate"], "leave", L["Saliste de combate"], "encounterstart", L["Empezó el encuentro"], "encounterend", L["Terminó el encuentro"]) }))
    add(T("input", L["Mostrar durante (segundos)"], t, "duration", { numeric = true }))
  elseif t.type == "equipset" then
    add(T("input", L["Nombre del conjunto (del gestor de equipo)"], t, "set", { width = "full" }))
    add(T("toggle", L["Activar cuando NO está puesto"], t, "invert"))
  elseif t.type == "location" then
    add(T("input", L["Zonas (nombres separados por comas)"], t, "zone", { width = "full" }))
    add(T("input", L["Subzonas (separadas por comas)"], t, "subzone", { width = "full" }))
    add(T("input", L["ID de zona del mapa (separados por comas)"], t, "zoneId", { width = "full" }))
    add(T("select", L["Tipo de zona"], t, "instance", { options = opts("any", L["Cualquiera"], "none", L["Mundo abierto"], "party", L["Mazmorra"], "raid", L["Banda"], "pvp", L["Campo de batalla"], "arena", L["Arena"]) }))
  elseif t.type == "crowdcontrol" then
    add({ type = "desc", label = L["Se activa cuando pierdes el control del personaje (aturdido, miedo, encantado, silenciado en 5.x+...)."] })
  elseif t.type == "custom" then
    add(T("select", L["Modo"], t, "mode", { options = opts("status", L["Estado (se revisa siempre)"], "event", L["Por eventos"], "stateupdate", L["Estados múltiples (clones)"]), rebuild = true }))
    if t.mode == "status" then
      add(T("select", L["Revisar"], t, "check", { options = opts("update", L["Cada cierto tiempo"], "event", L["Solo con sus eventos"]), rebuild = true }))
    end
    if t.mode == "status" and t.check ~= "event" then
      add(T("input", L["Revisar cada (segundos)"], t, "every", { numeric = true }))
    else
      add({ type = "desc", label = L["Filtros: CLEU:SPELL_CAST_SUCCESS, UNIT_HEALTH:player:boss1, TRIGGER:2 (cuando cambia el activador 2) y FRAME_UPDATE (en cada cuadro)."] })
      add(T("input", L["Eventos (separados por comas)"], t, "events", { width = "full" }))
      if t.mode == "event" then add(T("input", L["Duración (segundos, 0 = hasta desactivar)"], t, "duration", { numeric = true })) end
    end
    local hint = (t.mode == "stateupdate") and L["function(allstates, event, ...) ... return true end"]
      or (t.mode == "event") and L["function(event, ...) return true end"] or L["function() return true, nombre, icono, cargas, duración, expiración end"]
    add({ type = "desc", label = hint })
    local errKey = d.id .. ":trigger" .. i
    add(T("code", L["Código del activador"], t, "code", { height = 140, error = function() return WGA.errors[errKey] or "" end }))
    if t.mode == "event" or t.check == "event" and t.mode == "status" then add(T("code", L["Código para desactivar (opcional)"], t, "untriggerCode", { height = 70 })) end
    if t.mode ~= "stateupdate" then
      add(T("code", L["Duración (opcional): function() return duración, expiración end"], t, "durationCode", { height = 60 }))
      add(T("code", L["Nombre (opcional): function() return \"texto\" end"], t, "nameCode", { height = 50 }))
      add(T("code", L["Icono (opcional): function() return ruta end"], t, "iconCode", { height = 50 }))
      add(T("code", L["Cargas (opcional): function() return número end"], t, "stacksCode", { height = 50 }))
    end
    add(T("code", L["Tramos sobre la barra (opcional): function(estado) return desde, hasta, r, g, b, a end"], t, "overlayCode", { height = 50 }))
  end
  return f
end

function O.Triggers(id, d)
  local list = {}
  local tr = d.triggers
  list[#list + 1] = { type = "header", label = L["Lógica"] }
  list[#list + 1] = T("select", L["Mostrar el aura cuando"], tr, "logic", { options = LOGIC, rebuild = true })
  local dyn = { { value = 0, label = L["El primero activo"] } }
  for i = 1, #tr do dyn[#dyn + 1] = { value = i, label = string.format(L["Activador %d"], i) } end
  list[#list + 1] = T("select", L["Información dinámica (nombre, icono, tiempo) de"], tr, "dynamic", { options = dyn })
  if tr.logic == "count" then list[#list + 1] = T("input", L["Cantidad mínima de activadores"], tr, "count", { numeric = true }) end
  if tr.logic == "custom" then
    list[#list + 1] = T("code", L["function(t) return t[1] and (t[2] or t[3]) end"], tr, "logicCode", { height = 70 })
  end
  list[#list + 1] = { type = "header", label = L["Activadores"] }
  for i, t in ipairs(tr) do
    local children = {
      { type = "select", label = L["Tipo de activador"], options = WGA.AvailableTriggerTypes,
        get = function() return t.type end,
        set = function(v)
          if v == t.type then return end
          local nt = WGA.CopyTable(WGA.triggerDefaults[v])
          for k in pairs(t) do t[k] = nil end
          for k, val in pairs(nt) do t[k] = val end
          ctx.changed(true)
        end },
    }
    for _, s in ipairs(triggerFields(t, i, d)) do children[#children + 1] = s end
    local actions = {}
    if i > 1 then actions[#actions + 1] = { label = L["Subir"], icon = "arriba", func = function() tr[i], tr[i - 1] = tr[i - 1], tr[i]; ctx.changed(true) end } end
    if i < #tr then actions[#actions + 1] = { label = L["Bajar"], icon = "abajo", func = function() tr[i], tr[i + 1] = tr[i + 1], tr[i]; ctx.changed(true) end } end
    actions[#actions + 1] = { label = L["Duplicar"], icon = "duplicar", func = function() table.insert(tr, i + 1, WGA.CopyTable(t)); ctx.changed(true) end }
    if #tr > 1 then actions[#actions + 1] = { label = L["Quitar"], icon = "cerrar", style = "danger", func = function() table.remove(tr, i); if (tr.dynamic or 0) > #tr then tr.dynamic = 1 end ctx.changed(true) end } end
    list[#list + 1] = { type = "group", label = string.format(L["Activador %d"], i), actions = actions, children = children }
  end
  list[#list + 1] = { type = "buttons", list = { { label = L["Agregar activador"], icon = "mas", style = "accent", func = function()
    table.insert(tr, WGA.CopyTable(WGA.triggerDefaults.aura)); ctx.changed(true)
  end } } }
  return list
end

---------------------------------------------------------------------------
-- Pestaña: condiciones
---------------------------------------------------------------------------
local VARS = {
  { value = "show", label = L["Activo"], kind = "bool" },
  { value = "remaining", label = L["Tiempo restante"], kind = "num" },
  { value = "duration", label = L["Duración total"], kind = "num" },
  { value = "stacks", label = L["Cargas"], kind = "num" },
  { value = "value", label = L["Valor"], kind = "num" },
  { value = "max", label = L["Máximo"], kind = "num" },
  { value = "percent", label = L["Porcentaje"], kind = "num" },
  { value = "charges", label = L["Cargas del hechizo"], kind = "num" },
  { value = "oncd", label = L["En reutilización"], kind = "bool" },
  { value = "usable", label = L["Se puede usar"], kind = "bool" },
  { value = "nousable", label = L["Faltan recursos"], kind = "bool" },
  { value = "inrange", label = L["Al alcance"], kind = "bool" },
  { value = "outrange", label = L["Fuera de alcance"], kind = "bool" },
  { value = "interruptible", label = L["Interrumpible"], kind = "bool" },
  { value = "inactive", label = L["Inactivo (falta o no está listo)"], kind = "bool" },
  { value = "elapsed", label = L["Tiempo transcurrido"], kind = "num" },
  { value = "always", label = L["Siempre"], kind = "bool" },
  { value = "incombat", label = L["Estoy en combate"], kind = "bool" },
  { value = "hastarget", label = L["Tengo objetivo"], kind = "bool" },
  { value = "attackable", label = L["Puedo atacar a mi objetivo"], kind = "bool" },
  { value = "encounter", label = L["Durante un encuentro"], kind = "bool" },
  { value = "code", label = L["Comprobación con Lua"], kind = "code" },
  { value = "field", label = L["Variable propia del estado (Lua)"], kind = "field" }
}
local function varKind(v) for _, o in ipairs(VARS) do if o.value == v then return o.kind end end return "num" end

local PROPS = {
  { value = "glow", label = L["Brillo"], kind = "bool", default = true },
  { value = "glowColor", label = L["Color del brillo"], kind = "color", default = { 1, 0.2, 0.2, 1 } },
  { value = "alpha", label = L["Opacidad"], kind = "range", default = 0.5 },
  { value = "color", label = L["Color (icono/textura)"], kind = "color", default = { 1, 0.3, 0.3, 1 } },
  { value = "desaturate", label = L["Blanco y negro"], kind = "bool", default = true },
  { value = "barColor", label = L["Color de la barra"], kind = "color", default = { 1, 0.2, 0.2, 1 } },
  { value = "bgColor", label = L["Color del fondo"], kind = "color", default = { 0.3, 0, 0, 0.6 } },
  { value = "textColor", label = L["Color de los textos"], kind = "color", default = { 1, 0.2, 0.2, 1 } },
  { value = "icon", label = L["Cambiar el icono (ruta o ID de hechizo)"], kind = "text", default = "" },
  { value = "gradient", label = L["Degradado"], kind = "bool", default = true },
  { value = "gradientColor", label = L["Color final del degradado"], kind = "color", default = { 1, 0.6, 0.1, 1 } },
  { value = "borderVisible", label = L["Borde visible"], kind = "bool", default = true },
  { value = "borderColor", label = L["Color del borde"], kind = "color", default = { 1, 0, 0, 1 } },
  { value = "inverse", label = L["Invertir barra"], kind = "bool", default = true },
  { value = "sound", label = L["Reproducir sonido"], kind = "sound", default = "Sound\\Interface\\RaidWarning.wav" },
  { value = "message", label = L["Enviar mensaje"], kind = "message", default = "%n" },
  { value = "text", label = L["Cambiar texto"], kind = "text", default = "%n" },
  { value = "fontSize", label = L["Tamaño de letra"], kind = "number", default = 18 },
  { value = "xOffset", label = L["Mover en X"], kind = "number", default = 10 },
  { value = "yOffset", label = L["Mover en Y"], kind = "number", default = 10 },
  { value = "width", label = L["Ancho"], kind = "number", default = 64 },
  { value = "height", label = L["Alto"], kind = "number", default = 64 },
  { value = "scale", label = L["Escala"], kind = "number", default = 1.2 },
  { value = "code", label = L["Ejecutar Lua (al cumplirse)"], kind = "code", default = "" },
}
local function propDef(p, list) for _, o in ipairs(list or PROPS) do if o.value == p then return o end end return (list or PROPS)[1] end
-- Cambios posibles para un aura, con los de sus elementos extra
local function propsFor(d)
  local out = {}
  for _, o in ipairs(PROPS) do out[#out + 1] = o end
  for i, t in ipairs(d.texts or {}) do
    local name = string.format(L["Texto %d"], i)
    out[#out + 1] = { value = "text:" .. i .. ":visible", label = string.format(L["%s: visible"], name), kind = "bool", default = true }
    out[#out + 1] = { value = "text:" .. i .. ":color", label = string.format(L["%s: color"], name), kind = "color", default = { 1, 0, 0, 1 } }
    out[#out + 1] = { value = "text:" .. i .. ":text", label = string.format(L["%s: contenido"], name), kind = "text", default = t.text }
    out[#out + 1] = { value = "text:" .. i .. ":size", label = string.format(L["%s: tamaño"], name), kind = "number", default = 18 }
  end
  for i, sd in ipairs(d.subs or {}) do
    local name = string.format("%d. %s", i, WGA.subNames[sd.type] or sd.type)
    out[#out + 1] = { value = "sub:" .. i .. ":visible", label = string.format(L["%s: visible"], name), kind = "bool", default = true }
    if sd.color then out[#out + 1] = { value = "sub:" .. i .. ":color", label = string.format(L["%s: color"], name), kind = "color", default = { 1, 0, 0, 1 } } end
  end
  return out
end

function O.Conditions(id, d)
  local list = {}
  list[#list + 1] = { type = "desc", label = L["Las condiciones cambian el aspecto del aura según su estado, por ejemplo brillar cuando quedan menos de 3 segundos."] }
  local trigOpts = {}
  for i = 1, #(d.triggers or {}) do trigOpts[#trigOpts + 1] = { value = i, label = string.format(L["Activador %d"], i) } end
  local props = propsFor(d)
  for ci, c in ipairs(d.conditions) do
    local children = {}
    if not WGA.IsGroup(d) then
      children[#children + 1] = T("select", L["Activador"], c, "trigger", { options = trigOpts })
    end
    children[#children + 1] = { type = "select", label = L["Si"], options = VARS, get = function() return c.var end,
      set = function(v)
        local wasBool = varKind(c.var) == "bool"
        c.var = v
        if varKind(v) == "bool" then c.op = "="; c.value = true elseif wasBool then c.op = "<"; c.value = 3 end
        ctx.changed(true)
      end }
    local function checkFields(k, out)
      if k.var == "code" then
        out[#out + 1] = T("code", L["function(estados) return verdadero si se cumple end"], k, "codeCheck", { height = 70 })
      elseif varKind(k.var) == "bool" then
        out[#out + 1] = T("select", L["Es"], k, "value", { options = opts(true, L["Verdadero"], false, L["Falso"]) })
      elseif varKind(k.var) == "field" then
        out[#out + 1] = T("input", L["Nombre de la variable"], k, "field")
        out[#out + 1] = T("select", L["Operador"], k, "op", { options = OPERATORS })
        out[#out + 1] = T("input", L["Valor (número o texto)"], k, "value")
      else
        out[#out + 1] = T("select", L["Operador"], k, "op", { options = OPERATORS })
        out[#out + 1] = T("input", L["Valor"], k, "value", { numeric = true })
      end
    end
    checkFields(c, children)
    if ci > 1 then children[#children + 1] = T("toggle", L["Solo si las anteriores no se cumplen (si no, entonces)"], c, "elseIf") end
    if type(c.extra) == "table" and #c.extra > 0 then
      children[#children + 1] = T("select", L["Combinar comprobaciones"], c, "combine", { options = opts("and", L["Todas (Y)"], "or", L["Cualquiera (O)"]) })
      -- cada comprobación, o un grupo de ellas con su propio Y / O
      local function rows(box, depth, prefix)
        for ki, k in ipairs(box) do
          local n = prefix .. (depth == 0 and ki + 1 or ki)
          local actions = { { label = L["Quitar comprobación"], icon = "cerrar", style = "danger", func = function() table.remove(box, ki); ctx.changed(true) end } }
          local mine, out = {}, children
          if type(k.checks) == "table" then
            mine[1] = T("select", L["Dentro de este grupo"], k, "combine", { options = opts("and", L["Todas (Y)"], "or", L["Cualquiera (O)"]) })
            local keep = children
            children = mine
            rows(k.checks, depth + 1, n .. ".")
            children = keep
            mine[#mine + 1] = { type = "buttons", list = { { label = L["Agregar comprobación"], icon = "mas", func = function()
              table.insert(k.checks, { trigger = c.trigger or 1, var = "stacks", op = ">=", value = 1 }); ctx.changed(true)
            end } } }
            out[#out + 1] = { type = "group", key = ci .. "g" .. n, label = string.format(L["Grupo de comprobaciones %s"], n), actions = actions, children = mine }
          else
            if not WGA.IsGroup(d) then mine[1] = T("select", L["Activador"], k, "trigger", { options = trigOpts }) end
            mine[#mine + 1] = T("select", L["Si"], k, "var", { options = VARS, rebuild = true })
            checkFields(k, mine)
            out[#out + 1] = { type = "group", key = ci .. "c" .. n, label = string.format(L["Comprobación %s"], n), actions = actions, children = mine }
          end
        end
      end
      rows(c.extra, 0, "")
    end
    children[#children + 1] = { type = "buttons", list = {
      { label = L["Agregar comprobación"], icon = "mas", func = function()
        c.extra = c.extra or {}
        table.insert(c.extra, { trigger = c.trigger or 1, var = "stacks", op = ">=", value = 1 })
        c.combine = c.combine or "and"
        ctx.changed(true)
      end },
      { label = L["Agregar grupo Y / O"], icon = "carpeta", tip = L["Un grupo se cumple por su cuenta: así puedes pedir «esto Y (esto otro O aquello)»."], func = function()
        c.extra = c.extra or {}
        c.combine = c.combine or "and"
        table.insert(c.extra, { combine = c.combine == "and" and "or" or "and", checks = {
          { trigger = c.trigger or 1, var = "stacks", op = ">=", value = 1 }, { trigger = c.trigger or 1, var = "remaining", op = "<", value = 3 } } })
        ctx.changed(true)
      end },
    } }
    for chi, ch in ipairs(c.changes) do
      local def = propDef(ch.prop, props)
      children[#children + 1] = { type = "select", label = string.format(L["Cambio %d"], chi), options = props,
        get = function() return ch.prop end,
        set = function(v)
          ch.prop = v
          local nd = propDef(v, props)
          ch.value = type(nd.default) == "table" and WGA.CopyTable(nd.default) or nd.default
          ctx.changed(true)
        end }
      if def.kind == "bool" then
        children[#children + 1] = T("select", L["A"], ch, "value", { options = opts(true, L["Activado"], false, L["Desactivado"]) })
      elseif def.kind == "color" then
        children[#children + 1] = T("color", L["Nuevo color"], ch, "value")
      elseif def.kind == "range" then
        children[#children + 1] = T("range", L["Nuevo valor"], ch, "value", { min = 0, max = 1, step = 0.05 })
      elseif def.kind == "sound" then
        children[#children + 1] = T("select", L["Sonido"], ch, "value", { options = mediaList("sound") })
        children[#children + 1] = T("input", L["Repetir el sonido cada (segundos, 0 = no)"], ch, "every", { numeric = true })
      elseif def.kind == "message" then
        children[#children + 1] = T("input", L["Mensaje"], ch, "value")
        children[#children + 1] = T("select", L["Canal"], ch, "channel", { options = CHANNELS, rebuild = true })
        if ch.channel == "WHISPER" then children[#children + 1] = T("input", L["Susurrar a (códigos permitidos, ej. %u)"], ch, "dest") end
      elseif def.kind == "text" then
        children[#children + 1] = T("input", L["Nuevo texto (códigos permitidos)"], ch, "value", { width = "full" })
      elseif def.kind == "number" then
        children[#children + 1] = T("input", L["Nuevo valor"], ch, "value", { numeric = true })
      elseif def.kind == "code" then
        children[#children + 1] = T("code", L["Código de Lua"], ch, "value", { height = 70, error = function() return WGA.errors[id .. ":condition" .. ci] or "" end })
      end
      children[#children + 1] = { type = "buttons", list = { { label = L["Quitar cambio"], func = function() table.remove(c.changes, chi); ctx.changed(true) end } } }
    end
    children[#children + 1] = { type = "buttons", list = { { label = L["Agregar cambio"], icon = "mas", style = "accent", func = function()
      table.insert(c.changes, { prop = "glow", value = true }); ctx.changed(true)
    end } } }
    local actions = {}
    if ci > 1 then actions[#actions + 1] = { label = L["Subir"], icon = "arriba", func = function() local cs = d.conditions; cs[ci], cs[ci - 1] = cs[ci - 1], cs[ci]; ctx.changed(true) end } end
    actions[#actions + 1] = { label = L["Quitar"], icon = "cerrar", style = "danger", func = function() table.remove(d.conditions, ci); ctx.changed(true) end }
    list[#list + 1] = { type = "group", label = string.format(L["Condición %d"], ci), actions = actions, children = children }
  end
  list[#list + 1] = { type = "buttons", list = { { label = L["Agregar condición"], icon = "mas", style = "accent", func = function()
    table.insert(d.conditions, { trigger = 1, var = "remaining", op = "<", value = 3, changes = { { prop = "glow", value = true } } })
    ctx.changed(true)
  end } } }
  return list
end

---------------------------------------------------------------------------
-- Pestaña: animaciones
---------------------------------------------------------------------------
function O.Animations(id, d)
  local list = {}
  local names = { start = L["Al aparecer"], main = L["Mientras está visible (repetida)"], finish = L["Al desaparecer"] }
  for _, phase in ipairs({ "start", "main", "finish" }) do
    local a = d.animation[phase]
    local children = {
      T("select", L["Animación"], a, "type", { options = ANIMS, rebuild = true }),
      T("range", a.relative and L["Duración (fracción de la duración del aura)"] or L["Duración (segundos)"], a, "duration", { min = 0.05, max = a.relative and 1 or 5, step = 0.05 }),
      T("toggle", L["Relativa a la duración del aura"], a, "relative", { rebuild = true }),
      T("select", L["Suavizado"], a, "easing", { options = opts("linear", L["Lineal"], "in", L["Acelerar"], "out", L["Frenar"], "inout", L["Acelerar y frenar"], "back", L["Rebote atrás"], "elastic", L["Elástico"]) }),
    }
    if a.type == "props" then
      children[#children + 1] = { type = "desc", label = L["Cada función recibe (progreso de 0 a 1, estado) y devuelve su valor. Deja vacías las que no uses."] }
      children[#children + 1] = T("code", L["Opacidad: return 0 a 1"], a, "alphaCode", { height = 46 })
      children[#children + 1] = T("code", L["Movimiento: return x, y"], a, "translateCode", { height = 46 })
      children[#children + 1] = T("code", L["Escala: return 1 = normal"], a, "scaleCode", { height = 46 })
      children[#children + 1] = T("code", L["Giro: return grados"], a, "rotateCode", { height = 46 })
      children[#children + 1] = T("code", L["Color: return r, g, b, a"], a, "colorCode", { height = 46 })
    end
    if a.type == "custom" then
      children[#children + 1] = { type = "desc", label = L["function(progreso, estado, fase) return opacidad, escala, x, y, giro end"] }
      children[#children + 1] = T("code", L["Animación propia"], a, "code", { height = 90, error = function() return WGA.errors[id .. ":anim_" .. phase] or "" end })
    end
    if a.type == "slide" or a.type == "bounce" or a.type == "shake" then
      children[#children + 1] = T("select", L["Dirección"], a, "dir", { options = DIRS })
      children[#children + 1] = T("range", L["Distancia"], a, "distance", { min = 1, max = 300, step = 1 })
    end
    list[#list + 1] = { type = "group", label = names[phase], children = children,
      actions = { { label = L["Probar"], icon = "probar", func = function() WGA.TestAnimation(id) end } } }
  end
  return list
end

---------------------------------------------------------------------------
-- Pestaña: acciones
---------------------------------------------------------------------------
function O.Actions(id, d)
  local list = {}
  local names = { onShow = L["Al mostrarse"], onHide = L["Al ocultarse"] }
  for _, key in ipairs({ "onShow", "onHide" }) do
    local a = d.actions[key]
    list[#list + 1] = { type = "group", label = names[key], children = {
      T("input", L["Mensaje (códigos permitidos)"], a, "message"),
      T("select", L["Canal"], a, "channel", { options = CHANNELS }),
      T("input", L["Susurrar a (códigos permitidos, ej. %u)"], a, "dest"),
      T("select", L["Sonido"], a, "sound", { options = mediaList("sound") }),
      T("input", L["Ruta de sonido propia"], a, "sound"),
      T("select", L["Canal de sonido"], a, "soundChannel", { options = opts("Master", L["General"], "SFX", L["Efectos"], "Music", L["Música"], "Ambience", L["Ambiente"]) }),
      { type = "buttons", list = { { label = L["Escuchar sonido"], func = function() C.PlaySound(a.sound, a.soundChannel) end } } },
      T("code", L["Código de Lua (se ejecuta en cada aparición)"], a, "code", { height = 90, error = function() return WGA.errors[id .. ":" .. key] or "" end }),
    } }
    if key == "onShow" then
      local kids = list[#list].children
      kids[#kids + 1] = T("input", L["Repetir el sonido cada (segundos, 0 = no)"], a, "repeatEvery", { numeric = true })
      kids[#kids + 1] = T("input", L["Brillar en otro marco: nombre del marco, accion:hechizo, unidad o placa"], a, "glowFrame", { width = "full" })
      kids[#kids + 1] = T("select", L["Tipo de brillo"], a, "glowType", { options = GLOWS })
      kids[#kids + 1] = T("color", L["Color del brillo"], a, "glowColor")
    end
  end
  list[#list + 1] = { type = "group", label = L["Al cargar"], children = {
    { type = "desc", label = L["Código que se ejecuta una vez cuando el aura se carga. Usa aura_env para guardar datos."] },
    T("code", L["Código de inicio"], d.actions, "init", { height = 110, error = function() return WGA.errors[id .. ":init"] or "" end }),
  } }
  return list
end

---------------------------------------------------------------------------
-- Pestaña: carga
---------------------------------------------------------------------------
function O.Load(id, d)
  local l = d.load
  local list = {}
  list[#list + 1] = { type = "desc", label = L["El aura solo funciona cuando se cumplen todas estas condiciones. Sin clases ni especializaciones marcadas, vale para todas."] }
  list[#list + 1] = { type = "header", label = L["Clase"] }
  for _, cls in ipairs(C.Classes()) do
    list[#list + 1] = { type = "toggle", label = CLASSNAMES[cls] or cls,
      get = function() return l.classes[cls] end,
      set = function(v) l.classes[cls] = v and true or nil; ctx.changed() end }
  end
  list[#list + 1] = { type = "header", label = L["Especialización / rama de talentos"] }
  for s = 1, (C.major >= 5 and 4 or 3) do
    list[#list + 1] = { type = "toggle", label = string.format(L["Rama %d"], s),
      get = function() return l.specs[s] end,
      set = function(v) l.specs[s] = v and true or nil; ctx.changed() end }
  end
  -- grupos de casillas: sin ninguna marcada, vale para todo
  local function set(label, key, options)
    list[#list + 1] = { type = "header", label = label }
    for _, o in ipairs(options) do
      list[#list + 1] = { type = "toggle", label = o.label, get = function() return l[key][o.value] end,
        set = function(v) l[key][o.value] = v and true or nil; ctx.changed() end }
    end
  end
  set(L["Grupo"], "groups", GROUPS_LOAD)
  set(L["Tipo de zona"], "instances", INSTANCES_LOAD)
  set(L["Tamaño de la zona"], "sizes", SIZES_LOAD)
  set(L["Dificultad"], "difficulties", DIFFS_LOAD)
  if C.major >= 3 then set(L["Rol"], "roles", ROLES_LOAD) end
  list[#list + 1] = { type = "header", label = L["Situación"] }
  list[#list + 1] = T("select", L["Combate"], l, "combat", { options = COMBAT })
  list[#list + 1] = T("select", L["Durante un encuentro"], l, "inEncounter", { options = YESNO })
  list[#list + 1] = T("select", L["Vivo"], l, "alive", { options = YESNO })
  list[#list + 1] = T("select", L["Descansando"], l, "resting", { options = YESNO })
  list[#list + 1] = T("select", L["JcJ activado"], l, "pvp", { options = YESNO })
  list[#list + 1] = T("select", L["Montado"], l, "mounted", { options = YESNO })
  if C.hasVehicles then list[#list + 1] = T("select", L["En vehículo"], l, "vehicle", { options = YESNO }) end
  list[#list + 1] = T("input", L["Zonas (nombres separados por comas)"], l, "zones")
  list[#list + 1] = T("input", L["Subzonas (nombres separados por comas)"], l, "subzones")
  list[#list + 1] = { type = "buttons", list = { { label = L["Añadir la zona actual"], func = function()
    local z = GetRealZoneText and GetRealZoneText() or ""
    if z ~= "" then l.zones = (C.trim(l.zones) == "" and z) or (l.zones .. ", " .. z); ctx.changed(true) end
  end } } }
  list[#list + 1] = T("input", L["Nivel mínimo (0 = cualquiera)"], l, "minLevel", { numeric = true })
  list[#list + 1] = T("input", L["Nivel máximo (0 = cualquiera)"], l, "maxLevel", { numeric = true })
  list[#list + 1] = T("input", L["Solo para estos personajes (nombres)"], l, "playerName")
  list[#list + 1] = { type = "header", label = L["Personaje y encuentro"] }
  list[#list + 1] = T("input", L["Razas (ej. Human, Orc; vacío = todas)"], l, "race")
  list[#list + 1] = T("select", L["Facción"], l, "faction", { options = opts("any", L["Da igual"], "Alliance", L["Alianza"], "Horde", L["Horda"]) })
  list[#list + 1] = T("select", L["Tamaño del grupo"], l, "groupSizeOp", { options = OPERATORS })
  list[#list + 1] = T("input", L["Jugadores en el grupo (0 = cualquiera)"], l, "groupSize", { numeric = true })
  list[#list + 1] = T("input", L["Hermandades (separadas por comas)"], l, "guild")
  list[#list + 1] = T("input", L["Reinos (separados por comas)"], l, "realm")
  list[#list + 1] = T("input", L["Encuentro (nombre del jefe, separado por comas)"], l, "encounter")
  list[#list + 1] = T("input", L["Solo con este talento"], l, "talent")
  if C.major >= 3 then list[#list + 1] = T("input", L["Solo con este glifo"], l, "glyph") end
  if GetPvpTalentInfo then list[#list + 1] = T("input", L["Solo con este talento JcJ"], l, "pvptalent") end
  list[#list + 1] = T("input", L["ID de encuentro (separados por comas)"], l, "encounterId")
  list[#list + 1] = T("input", L["Con este objeto equipado (nombre o ID)"], l, "itemEquipped")
  list[#list + 1] = T("input", L["Sin este objeto equipado (nombre o ID)"], l, "itemNotEquipped")
  list[#list + 1] = T("input", L["Si conozco este hechizo (nombre o ID)"], l, "spellKnown")
  list[#list + 1] = T("input", L["Si no conozco este hechizo (nombre o ID)"], l, "spellNotKnown")
  if GetCurrentMapAreaID then list[#list + 1] = T("input", L["ID de zona del mapa (separados por comas)"], l, "zoneId") end
  list[#list + 1] = T("select", L["Líder del grupo"], l, "leader", { options = YESNO })
  if C.major >= 5 then list[#list + 1] = T("select", L["En duelo de mascotas"], l, "petBattle", { options = opts("any", L["Da igual"], "no", L["No"]) }) end
  list[#list + 1] = T("toggle", L["Solo con las opciones abiertas (para probar)"], l, "optionsOnly")
  return list
end

---------------------------------------------------------------------------
-- Pestaña: personalizar (opciones de autor)
---------------------------------------------------------------------------
local OPT_TYPES = opts("toggle", L["Casilla"], "number", L["Número"], "range", L["Deslizador"], "select", L["Lista"],
  "multiselect", L["Selección múltiple"], "color", L["Color"], "input", L["Texto"], "header", L["Título"], "description", L["Descripción"],
  "group", L["Grupo de opciones"])

-- Controles para el usuario: se escriben en cfg (la tabla de config del nivel actual)
local function userOptions(items, cfg, list, depth)
  for _, o in ipairs(items or {}) do
    local function get()
      local v = cfg[o.key]
      if v == nil then v = o.default end
      return v
    end
    local function set(v) cfg[o.key] = v; ctx.changed() end
    local label = (o.name and o.name ~= "") and o.name or (o.key or "?")
    if o.type == "header" then list[#list + 1] = { type = "header", label = label }
    elseif o.type == "description" then list[#list + 1] = { type = "desc", label = label }
    elseif o.key and o.key ~= "" then
      if o.type == "toggle" then list[#list + 1] = { type = "toggle", label = label, desc = o.desc, get = function() return get() and true or false end, set = set }
      elseif o.type == "number" then list[#list + 1] = { type = "input", numeric = true, label = label, desc = o.desc, get = get, set = set }
      elseif o.type == "range" then list[#list + 1] = { type = "range", label = label, min = o.min or 0, max = o.max or 100, step = o.step or 1, get = function() return tonumber(get()) or 0 end, set = set }
      elseif o.type == "select" then
        local values = {}
        for i, v in ipairs(o.values or {}) do values[#values + 1] = { value = i, label = v } end
        list[#list + 1] = { type = "select", label = label, options = values, get = get, set = set }
      elseif o.type == "multiselect" then
        list[#list + 1] = { type = "header", label = label }
        for i, v in ipairs(o.values or {}) do
          list[#list + 1] = { type = "toggle", label = v,
            get = function() local t = get(); return type(t) == "table" and t[i] and true or false end,
            set = function(on)
              local t = cfg[o.key]
              if type(t) ~= "table" then t = WGA.CopyTable(type(o.default) == "table" and o.default or {}); cfg[o.key] = t end
              t[i] = on and true or false
              ctx.changed()
            end }
        end
      elseif o.type == "color" then list[#list + 1] = { type = "color", label = label, get = function() return get() or { 1, 1, 1, 1 } end, set = set }
      elseif o.type == "group" and depth < 4 then
        if type(cfg[o.key]) ~= "table" then cfg[o.key] = {} end
        local sub = cfg[o.key]
        if o.groupType == "array" then
          list[#list + 1] = { type = "header", label = label }
          for ei, entry in ipairs(sub) do
            local kids = {}
            userOptions(o.subOptions, entry, kids, depth + 1)
            list[#list + 1] = { type = "group", label = string.format("%s %d", label, ei), children = kids,
              actions = { { label = L["Quitar"], icon = "cerrar", style = "danger", func = function() table.remove(sub, ei); ctx.changed(true) end } } }
          end
          list[#list + 1] = { type = "buttons", list = { { label = L["+ Agregar entrada"], func = function() sub[#sub + 1] = {}; ctx.changed(true) end } } }
        else
          local kids = {}
          userOptions(o.subOptions, sub, kids, depth + 1)
          list[#list + 1] = { type = "group", label = label, children = kids }
        end
      else list[#list + 1] = { type = "input", label = label, desc = o.desc, get = function() return tostring(get() or "") end, set = set } end
    end
  end
end

-- Modo autor: crear y ordenar opciones (también dentro de grupos)
local function authorOptions(items, list, depth, prefix)
  for i, o in ipairs(items) do
    local children = {
      T("select", L["Tipo"], o, "type", { options = OPT_TYPES, rebuild = true }),
      T("input", L["Nombre visible"], o, "name"),
    }
    if o.type ~= "header" and o.type ~= "description" then
      children[#children + 1] = T("input", L["Clave (aura_env.config.clave)"], o, "key")
      children[#children + 1] = T("input", L["Ayuda"], o, "desc")
      if o.type == "toggle" then
        children[#children + 1] = { type = "toggle", label = L["Valor por defecto"], get = function() return o.default and true or false end, set = function(v) o.default = v; ctx.changed() end }
      elseif o.type == "number" or o.type == "range" then
        children[#children + 1] = T("input", L["Valor por defecto"], o, "default", { numeric = true })
        if o.type == "range" then
          children[#children + 1] = T("input", L["Mínimo"], o, "min", { numeric = true })
          children[#children + 1] = T("input", L["Máximo"], o, "max", { numeric = true })
          children[#children + 1] = T("input", L["Paso"], o, "step", { numeric = true })
        end
      elseif o.type == "select" or o.type == "multiselect" then
        children[#children + 1] = { type = "input", width = "full", label = L["Valores (separados por comas)"],
          get = function() return table.concat(o.values or {}, ", ") end,
          set = function(v) o.values = C.split(v, ","); ctx.changed(true) end }
        if o.type == "select" then children[#children + 1] = T("input", L["Valor por defecto (número de la opción)"], o, "default", { numeric = true }) end
      elseif o.type == "color" then
        children[#children + 1] = { type = "color", label = L["Valor por defecto"], get = function() return o.default or { 1, 1, 1, 1 } end, set = function(v) o.default = v; ctx.changed() end }
      elseif o.type == "group" then
        o.subOptions = o.subOptions or {}
        children[#children + 1] = T("select", L["Forma del grupo"], o, "groupType", { options = opts("simple", L["Un solo grupo"], "array", L["Lista de entradas"]) })
        if depth < 3 then authorOptions(o.subOptions, children, depth + 1, prefix .. i .. ".") end
        children[#children + 1] = { type = "buttons", list = { { label = L["+ Agregar opción dentro"], func = function()
          local n = #o.subOptions + 1
          table.insert(o.subOptions, { type = "toggle", key = "opcion" .. n, name = string.format(L["Opción %d"], n), default = true, desc = "" })
          ctx.changed(true)
        end } } }
      else
        children[#children + 1] = T("input", L["Valor por defecto"], o, "default")
      end
    end
    local actions = {}
    if i > 1 then actions[#actions + 1] = { label = L["Subir"], icon = "arriba", func = function() items[i], items[i - 1] = items[i - 1], items[i]; ctx.changed(true) end } end
    actions[#actions + 1] = { label = L["Quitar"], icon = "cerrar", style = "danger", func = function() table.remove(items, i); ctx.changed(true) end }
    list[#list + 1] = { type = "group", label = string.format(L["Opción %s"], prefix .. i), actions = actions, children = children }
  end
end

function O.Custom(id, d)
  local list = {}
  d.config = d.config or {}
  list[#list + 1] = { type = "desc", label = L["Ajustes que el autor del aura dejó para personalizarla. En Lua se leen con aura_env.config.clave."] }
  if #d.authorOptions == 0 then list[#list + 1] = { type = "desc", label = L["Esta aura no tiene opciones todavía. Créalas abajo, en Modo autor."] } end
  userOptions(d.authorOptions, d.config, list, 0)
  if #d.authorOptions > 0 then
    list[#list + 1] = { type = "buttons", list = { { label = L["Volver a los valores por defecto"], func = function() d.config = {}; ctx.changed(true) end } } }
  end
  list[#list + 1] = { type = "header", label = L["Modo autor: crear opciones"] }
  authorOptions(d.authorOptions, list, 0, "")
  list[#list + 1] = { type = "buttons", list = { { label = L["Agregar opción"], icon = "mas", style = "accent", func = function()
    local n = #d.authorOptions + 1
    table.insert(d.authorOptions, { type = "toggle", key = "opcion" .. n, name = string.format(L["Opción %d"], n), default = true, desc = "" })
    ctx.changed(true)
  end } } }
  return list
end

---------------------------------------------------------------------------
-- Pestaña: información
---------------------------------------------------------------------------
function O.Info(id, d)
  local list = {}
  list[#list + 1] = T("code", L["Descripción / notas"], d, "desc", { height = 140 })
  if WGA.IsGroup(d) then
    list[#list + 1] = { type = "header", label = L["Auras del grupo"] }
    for _, cid in ipairs(d.controlledChildren) do list[#list + 1] = { type = "desc", label = "• " .. cid } end
  end
  list[#list + 1] = { type = "header", label = L["Compartir"] }
  list[#list + 1] = { type = "buttons", list = {
    { label = L["Exportar texto"], style = "accent", func = function() WGA.ShowExport(id) end },
    { label = L["Enlazar en el chat"], func = function() if WGA.LinkToChat then WGA.LinkToChat(id) end end },
    { label = L["Exportar para WeakAuras"], func = function() WGA.ShowExport(id, true) end },
  } }
  list[#list + 1] = T("input", L["Versión (ej. 1.0.2)"], d, "version")
  list[#list + 1] = T("input", L["Enlace o lugar de origen"], d, "url", { width = "full" })
  list[#list + 1] = { type = "desc", label = L["Quien tenga WG Auras verá el enlace y podrá pedirte el aura con un clic durante 15 minutos."] }
  list[#list + 1] = { type = "header", label = L["Rendimiento y depuración"] }
  local pe = WGA.profile and WGA.profile.data and WGA.profile.data[id]
  list[#list + 1] = { type = "desc", label = pe and string.format(L["Último perfil: %.2f ms en %d pasadas (pico %.2f ms)."], pe.ms, pe.n, pe.peak)
    or L["Sin datos de perfil. Usa el botón o /wga perfil."] }
  list[#list + 1] = { type = "buttons", list = {
    { label = (WGA.profile and WGA.profile.running) and L["Detener perfil"] or L["Iniciar perfil"], func = function() WGA.ToggleProfile(); ctx.changed(true) end },
    { label = L["Borrar registro"], func = function() WGA.debugLogs[id] = nil; ctx.changed(true) end },
  } }
  local log = WGA.debugLogs and WGA.debugLogs[id]
  list[#list + 1] = { type = "desc", label = (log and #log > 0) and table.concat(log, "\n", math.max(1, #log - 14))
    or L["Registro vacío. En tu código usa aura_env.log(\"texto\") para escribir aquí."] }
  return list
end

function O.Build(tab, id, data, context)
  ctx = context
  local fn = ({ display = O.Display, triggers = O.Triggers, conditions = O.Conditions, animations = O.Animations,
    actions = O.Actions, load = O.Load, info = O.Info, custom = O.Custom })[tab]
  if not fn then return {} end
  return fn(id, data)
end
