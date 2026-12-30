-- WarGames Auras - funciones propias: simulador de estado, estilos, plantillas del jugador,
-- plantillas con lo que llevas puesto, alinear y repartir, y cambios a todo un grupo
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

---------------------------------------------------------------------------
-- Qué auras se enseñan aunque no toquen: la elegida, las del grupo elegido
-- y las que tienen el ojo encendido en la lista
---------------------------------------------------------------------------
WGA.shown = {}
function WGA.Previewed(id)
  if WGA.unlocked then return true end
  local p = WGA.previewId
  if p and (p == id or WGA.IsDescendant(id, p)) then return true end
  if not (WGA.IsOptionsOpen and WGA.IsOptionsOpen()) then return false end
  local guard = 0
  while id and guard < 20 do
    if WGA.shown[id] then return true end
    local d = WGA.GetData(id)
    id, guard = d and d.parent, guard + 1
  end
  return false
end

---------------------------------------------------------------------------
-- Simulador: el aura se dibuja con el estado que tú eliges, y sus condiciones
-- reaccionan como en combate. No suena nada ni se escribe en el chat.
---------------------------------------------------------------------------
local VALUE_TYPES = { health = true, power = true, threat = true, itemcount = true, combo = true, stat = true, currency = true }
function WGA.StartSim(id)
  WGA.sim = { id = id, progress = 0.7, duration = 12, stacks = 3, play = false }
  WGA.RequestUpdate()
  return WGA.sim
end
function WGA.StopSim()
  local s = WGA.sim
  WGA.sim = nil
  if s and WGA.GetData(s.id) then WGA.Reload(s.id) end
end
function WGA.SimState(data, now, id, real)
  local sim = WGA.sim
  local s = WGA.PreviewState(data, now, id)
  if real then for k, v in pairs(real) do s[k] = v end end
  if sim.play then
    sim.t0 = sim.t0 or (now - (1 - sim.progress) * sim.duration)
    local left = sim.duration - (now - sim.t0) % sim.duration
    sim.progress = left / sim.duration
  else sim.t0 = nil end
  s.preview, s.id, s.cloneKey, s.condActive, s.changes = true, id, "", nil, nil
  s.stacks, s.charges = sim.stacks, sim.stacks
  s.percent = sim.progress * 100
  local first = data.triggers and data.triggers[1]
  if first and VALUE_TYPES[first.type] then
    s.max = (real and (real.max or 0) > 0 and real.max) or 100
    s.value, s.duration, s.expires = math.floor(s.max * sim.progress + 0.5), 0, 0
  else
    s.value, s.max = nil, nil
    s.duration, s.expires = sim.duration, sim.inactive and 0 or now + sim.duration * sim.progress
    if sim.inactive then s.duration = 0 end
  end
  s.inactive, s.oncd = sim.inactive or false, sim.oncd or false
  s.usable, s.inRange = not sim.nousable, not sim.outrange
  s.interruptible = not sim.shielded
  s.dynamicIndex, s.triggerStates, s.triggerResults = 1, {}, {}
  for i = 1, #(data.triggers or {}) do
    s.triggerStates[i] = s
    s.triggerResults[i] = { active = not sim.inactive }
  end
  return s
end

---------------------------------------------------------------------------
-- Estilos de un clic: solo cambian el aspecto, nunca los activadores
---------------------------------------------------------------------------
local BARS = "Interface\\AddOns\\WGAuras\\Media\\Barras\\"
local TITLE, PLAIN = "Fonts\\FRIZQT__.TTF", "Fonts\\ARIALN.TTF"
local function border(d, size, r, g, b, inset) d.border.enabled, d.border.size, d.border.style, d.border.color, d.border.inset = size > 0, math.max(1, size), "solid", { r or 0, g or 0, b or 0, 1 }, inset or 0 end
local function glow(d, kind, r, g, b) d.glow.enabled = kind and true or false; if kind then d.glow.type, d.glow.color = kind, { r, g, b, 1 } end end
-- el texto que cuenta el tiempo (se crea si no hay) y el de las cargas
local function textWith(d, pattern, make)
  for _, t in ipairs(d.texts) do if string.find(t.text or "", pattern) then return t end end
  if make then local t = WGA.NewSubText(make); d.texts[#d.texts + 1] = t; return t end
end
local function put(t, fields) if t then for k, v in pairs(fields) do t[k] = v end end end
local function iconTexts(d, time, stacks)
  local h = d.height
  put(textWith(d, "%%[tp]", time and { text = "%t" }), time and { visible = true, size = math.max(8, math.floor(h * time[1])), point = time[2], relPoint = time[3] or "", x = 0, y = time[4] or 0, justify = "CENTER", font = TITLE, outline = "OUTLINE", color = time[5] or { 1, 1, 1, 1 } } or { visible = false })
  put(textWith(d, "%%s"), { size = math.max(8, math.floor(h * (stacks or 0.3))), point = "BOTTOMRIGHT", relPoint = "", x = -2, y = 2, justify = "RIGHT", font = TITLE, outline = "OUTLINE" })
end
local function barTexts(d, k, font, outline, color)
  local size = math.max(8, math.floor(d.height * k))
  for _, t in ipairs(d.texts) do t.size, t.font, t.outline = size, font, outline; if color then t.color = WGA.CopyTable(color) end end
end
WGA.styles = {
  icon = {
    { L["Limpio"], L["Borde negro fino y el tiempo en el centro."], function(d) d.zoom, d.swipe, d.cooldownEdge = 0.08, true, false; border(d, 1); glow(d); iconTexts(d, { 0.42, "CENTER" }) end },
    { L["Cuenta grande"], L["El tiempo manda: número enorme y sin barrido."], function(d) d.zoom, d.swipe = 0.08, false; border(d, 1); glow(d); iconTexts(d, { 0.62, "CENTER", "", 0, { 1, 0.9, 0.35, 1 } }) end },
    { L["Tiempo debajo"], L["Icono despejado con el tiempo bajo el borde."], function(d) d.zoom, d.swipe = 0.08, true; border(d, 1); glow(d); iconTexts(d, { 0.34, "TOP", "BOTTOM", -2 }) end },
    { L["Neón"], L["Borde y brillo azules."], function(d) d.zoom = 0.1; border(d, 2, 0.15, 0.75, 1, -1); glow(d, "pixel", 0.25, 0.85, 1); iconTexts(d, { 0.42, "CENTER" }) end },
    { L["Dorado"], L["Marco dorado para lo importante."], function(d) d.zoom = 0.1; border(d, 2, 0.95, 0.74, 0.25, -1); glow(d); iconTexts(d, { 0.42, "CENTER", "", 0, { 1, 0.86, 0.45, 1 } }) end },
    { L["Alerta"], L["Grande, con pulso y brillo rojo: imposible no verlo."], function(d) d.width, d.height, d.zoom = 72, 72, 0.08; border(d, 2, 0.9, 0.15, 0.15, -1); glow(d, "pulse", 1, 0.25, 0.2); d.animation.start.type, d.animation.main.type = "zoom", "pulse"; iconTexts(d, { 0.46, "CENTER" }) end },
    { L["Discreto"], L["Sin borde ni textos y algo transparente."], function(d) d.zoom, d.alpha = 0.08, 0.75; border(d, 0); glow(d); d.animation.main.type = "none"; iconTexts(d, nil) end },
  },
  bar = {
    { L["Cristal"], L["Barra con reflejo, borde fino y chispa."], function(d) d.texture, d.spark, d.gradient, d.bgColor = BARS .. "cristal", true, false, { 0, 0, 0, 0.6 }; border(d, 1); barTexts(d, 0.55, TITLE, "OUTLINE") end },
    { L["Plana"], L["Color liso, sin chispa ni adornos."], function(d) d.texture, d.spark, d.gradient, d.bgColor = BARS .. "lisa", false, false, { 0.05, 0.05, 0.07, 0.85 }; border(d, 1); barTexts(d, 0.55, PLAIN, "") end },
    { L["Fina"], L["Línea delgada con los textos encima."], function(d) d.height, d.texture, d.spark, d.gradient, d.iconPos = 8, BARS .. "suave", true, false, "NONE"; border(d, 1); barTexts(d, 1.4, TITLE, "OUTLINE")
      for _, t in ipairs(d.texts) do local side = string.find(t.point, "RIGHT") and "RIGHT" or "LEFT"; t.point, t.relPoint, t.relTo, t.x, t.y = "BOTTOM" .. side, "TOP" .. side, "", 0, 2 end end },
    { L["Degradado Ocaso"], L["Del naranja al morado con brillo suave."], function(d) d.texture, d.gradient, d.barColor, d.gradientColor, d.gradientDir = BARS .. "suave", true, { 1, 0.45, 0.12, 1 }, { 0.55, 0.15, 0.75, 1 }, "HORIZONTAL"; border(d, 1); barTexts(d, 0.55, TITLE, "OUTLINE") end },
    { L["Metal"], L["Textura metálica y borde dorado."], function(d) d.texture, d.gradient, d.spark = BARS .. "metal", false, true; border(d, 2, 0.78, 0.6, 0.25, -1); barTexts(d, 0.55, TITLE, "OUTLINE", { 1, 0.93, 0.78, 1 }) end },
    { L["Jefe"], L["Ancha y alta para avisos de encuentro."], function(d) d.width, d.height, d.texture, d.gradient, d.spark = 320, 30, BARS .. "segmentos", false, true; border(d, 1); barTexts(d, 0.58, TITLE, "OUTLINE") end },
  },
  text = {
    { L["Título"], L["Grande, con contorno y sombra."], function(d) d.size, d.font, d.outline, d.shadow = 28, TITLE, "OUTLINE", true end },
    { L["Alerta"], L["Rojo, enorme y con parpadeo."], function(d) d.size, d.font, d.outline, d.color, d.animation.start.type, d.animation.main.type = 36, TITLE, "THICKOUTLINE", { 1, 0.25, 0.2, 1 }, "zoom", "flash" end },
    { L["Discreto"], L["Pequeño y gris claro."], function(d) d.size, d.font, d.outline, d.color, d.animation.main.type = 13, PLAIN, "", { 0.8, 0.82, 0.86, 0.9 }, "none" end },
  },
}
function WGA.ApplyStyle(data, index)
  local st = WGA.styles[data.regionType]
  st = st and st[index]
  if not st then return false end
  st[3](data)
  WGA.Normalize(data)
  return true
end

---------------------------------------------------------------------------
-- Auras que hay dentro de un grupo, a cualquier profundidad
---------------------------------------------------------------------------
function WGA.Descendants(id)
  local out = {}
  local function walk(gid, depth)
    local g = WGA.GetData(gid)
    if not g or depth > 20 then return end
    for _, cid in ipairs(g.controlledChildren or {}) do
      local c = WGA.GetData(cid)
      if c then if WGA.IsGroup(c) then walk(cid, depth + 1) else out[#out + 1] = cid end end
    end
  end
  walk(id, 0)
  return out
end

---------------------------------------------------------------------------
-- Plantillas del jugador: cualquier aura o grupo guardado para repetirlo
---------------------------------------------------------------------------
function WGA.MyTemplates()
  if type(WGA.db.myTemplates) ~= "table" then WGA.db.myTemplates = {} end
  return WGA.db.myTemplates
end
function WGA.SaveTemplate(id)
  local data = WGA.GetData(id)
  local text = data and WGA.ExportString(id)
  if not text then return false end
  local list = WGA.MyTemplates()
  local e = { name = id, text = text, kind = data.regionType, icon = WGA.UI and WGA.UI.IconFor(id, data) or nil, count = WGA.IsGroup(data) and #WGA.Descendants(id) or nil, time = time() }
  for i, o in ipairs(list) do if o.name == id then list[i] = e return true end end
  list[#list + 1] = e
  return true
end
function WGA.CreateFromMine(index, parentId)
  local e = WGA.MyTemplates()[index]
  local pkg, err = nil, nil
  if e then pkg, err = WGA.ParseImport(e.text) end
  if not pkg then return nil, err end
  local id = WGA.ImportPackage(pkg)
  if id and parentId and not WGA.IsGroup(WGA.GetData(id)) then WGA.MoveTo(id, parentId, nil) end
  return id
end

---------------------------------------------------------------------------
-- «Ahora mismo»: auras hechas con lo que llevas puesto en este momento
---------------------------------------------------------------------------
local function make(rt, name, trigger, fields)
  return function(parentId)
    local d = WGA.NewData(rt)
    local t = WGA.CopyTable(WGA.triggerDefaults[trigger.type])
    for k, v in pairs(trigger) do t[k] = v end
    d.triggers[1] = t
    for k, v in pairs(fields or {}) do d[k] = v end
    return WGA.Add(d, name, parentId)
  end
end
function WGA.LiveTemplates()
  local out = {}
  local function auras(title, unit, filter, harmful, own, rt)
    local list = { title = title }
    for i = 1, 40 do
      local name, _, icon, count, _, duration, _, caster = UnitAura(unit, i, filter)
      if not name then break end
      list[#list + 1] = { icon = icon, name = name, desc = ((duration or 0) > 0 and string.format(L["Dura %d s"], duration + 0.5) or L["Sin límite de tiempo"]) .. ((count or 0) > 1 and (" · " .. string.format(L["%d cargas"], count)) or ""),
        create = make(rt, name, { type = "aura", names = name, unit = unit, harmful = harmful, own = own and (caster == "player" or caster == "pet") or false }) }
    end
    if #list > 0 then out[#out + 1] = list end
  end
  auras(L["Beneficios que llevas"], "player", "HELPFUL", false, false, "icon")
  auras(L["Perjuicios que llevas"], "player", "HARMFUL", true, false, "icon")
  if UnitExists("target") and not UnitIsUnit("target", "player") then
    auras(L["Perjuicios de tu objetivo"], "target", "HARMFUL", true, true, "bar")
    auras(L["Beneficios de tu objetivo"], "target", "HELPFUL", false, false, "icon")
  end
  -- abalorios
  local gear = { title = L["Tus abalorios"] }
  for _, slot in ipairs({ 13, 14 }) do
    local icon = GetInventoryItemTexture("player", slot)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
    if icon then
      local name = link and string.match(link, "%[(.-)%]") or string.format(L["Abalorio %d"], slot - 12)
      gear[#gear + 1] = { icon = icon, name = name, desc = L["Reutilización del abalorio que lleves en ese hueco."],
        create = make("icon", string.format(L["Abalorio %d"], slot - 12), { type = "slotcd", slot = slot, show = "always" }, { conditions = { { trigger = 1, var = "oncd", op = "=", value = true, changes = { { prop = "desaturate", value = true } } } } }) }
    end
  end
  if #gear > 0 then out[#out + 1] = gear end
  -- hechizos del libro con reutilización, los que están recargando primero
  if GetNumSpellTabs and GetSpellTabInfo and GetSpellName then
    local cds, seen = { title = L["Hechizos que están recargando"] }, {}
    for tab = 1, GetNumSpellTabs() do
      local _, _, offset, n = GetSpellTabInfo(tab)
      for i = (offset or 0) + 1, (offset or 0) + (n or 0) do
        local name = GetSpellName(i, "spell")
        local start, dur = GetSpellCooldown(i, "spell")
        if name and not seen[name] and (dur or 0) > 1.5 and (start or 0) > 0 and #cds < 30 then
          seen[name] = true
          cds[#cds + 1] = { icon = GetSpellTexture and GetSpellTexture(i, "spell") or C.SpellIcon(name), name = name, desc = string.format(L["Recarga de %d s"], dur + 0.5),
            create = make("icon", name, { type = "cooldown", spell = name, show = "always" }, { conditions = { { trigger = 1, var = "oncd", op = "=", value = true, changes = { { prop = "desaturate", value = true } } } } }) }
        end
      end
    end
    if #cds > 0 then out[#out + 1] = cds end
  end
  return out
end

---------------------------------------------------------------------------
-- Alinear, repartir e igualar varias auras elegidas en la lista
---------------------------------------------------------------------------
local FACTOR = { LEFT = 0, RIGHT = 1, BOTTOM = 0, TOP = 1 }
local function factors(p)
  local x = string.find(p, "LEFT") and FACTOR.LEFT or string.find(p, "RIGHT") and FACTOR.RIGHT or 0.5
  local y = string.find(p, "BOTTOM") and FACTOR.BOTTOM or string.find(p, "TOP") and FACTOR.TOP or 0.5
  return x, y
end
function WGA.AlignAuras(ids, mode)
  local list, first = {}, nil
  for _, id in ipairs(ids) do
    local d = WGA.GetData(id)
    local parent = d and d.parent and WGA.GetData(d.parent)
    if d and not WGA.IsGroup(d) and not (parent and parent.regionType == "dynamicgroup") then
      first = first or d
      -- solo se comparan auras que se miden desde el mismo sitio
      if d.parent == first.parent and (d.parent or (d.anchorTo == first.anchorTo and d.anchorPoint == first.anchorPoint)) then
        local fx, fy = factors(d.point)
        list[#list + 1] = { id = id, d = d, fx = fx, fy = fy, l = d.x - d.width * fx, b = d.y - d.height * fy }
      end
    end
  end
  if #list < 2 then return 0 end
  for _, e in ipairs(list) do WGA.Snapshot(e.id) end   -- cada una se puede deshacer
  local ref = list[1]
  local function each(fn) for _, e in ipairs(list) do fn(e) end end
  if mode == "size" then each(function(e) e.d.width, e.d.height = ref.d.width, ref.d.height end)
  elseif mode == "left" then each(function(e) e.l = ref.l end)
  elseif mode == "right" then each(function(e) e.l = ref.l + ref.d.width - e.d.width end)
  elseif mode == "center" then each(function(e) e.l = ref.l + (ref.d.width - e.d.width) / 2 end)
  elseif mode == "top" then each(function(e) e.b = ref.b + ref.d.height - e.d.height end)
  elseif mode == "bottom" then each(function(e) e.b = ref.b end)
  elseif mode == "middle" then each(function(e) e.b = ref.b + (ref.d.height - e.d.height) / 2 end)
  elseif mode == "row" or mode == "column" then
    -- misma separación entre todas, sin mover la primera ni la última
    local pos, size = mode == "row" and "l" or "b", mode == "row" and "width" or "height"
    table.sort(list, function(a, b) return a[pos] < b[pos] end)
    local last, used = list[#list], 0
    each(function(e) used = used + e.d[size] end)
    local gap = (last[pos] + last.d[size] - list[1][pos] - used) / (#list - 1)
    local at = list[1][pos]
    each(function(e) e[pos] = at; at = at + e.d[size] + gap end)
  end
  each(function(e)
    e.d.x, e.d.y = math.floor(e.l + e.d.width * e.fx + 0.5), math.floor(e.b + e.d.height * e.fy + 0.5)
    WGA.Reload(e.id)
  end)
  return #list
end

---------------------------------------------------------------------------
-- Texto por el que se encuentra un aura en la lista: nombre y hechizos que usa
---------------------------------------------------------------------------
function WGA.SearchText(id)
  local d = WGA.GetData(id)
  local t = { id }
  for i = 1, #(d and d.triggers or {}) do
    local tr = d.triggers[i]
    for _, k in ipairs({ "names", "spell", "spells", "item", "name" }) do if type(tr[k]) == "string" then t[#t + 1] = tr[k] end end
  end
  return string.lower(table.concat(t, " "))
end
