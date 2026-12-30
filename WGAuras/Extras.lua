-- WarGames Auras - ayudas que WeakAuras no tiene
-- «¿Por qué no se ve?», traer las auras de WeakAuras y Pathwatch con un clic,
-- copias de seguridad automáticas y ahorro con pocos cuadros por segundo.
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L

---------------------------------------------------------------------------
-- ¿Por qué no se ve? Devuelve una lista de { nivel, texto }
---------------------------------------------------------------------------
local LOAD_NAMES = {
  classes = L["Clase"], specs = L["Especialización / rama de talentos"], combat = L["Combate"], group = L["Grupo"], groups = L["Grupo"], instance = L["Tipo de zona"],
  instances = L["Tipo de zona"], sizes = L["Tamaño de la zona"], difficulties = L["Dificultad"], difficulty = L["Dificultad"], roles = L["Rol"], role = L["Rol"],
  zones = L["Zonas"], zoneId = L["ID de zona del mapa"], subzones = L["Subzona"], minLevel = L["Nivel mínimo"], maxLevel = L["Nivel máximo"], playerName = L["Personaje"],
  race = L["Raza"], faction = L["Facción"], mounted = L["Montado"], vehicle = L["En vehículo"], groupSize = L["Tamaño del grupo"], encounter = L["Encuentro"], encounterId = L["ID de encuentro"],
  inEncounter = L["Durante un encuentro"], talent = L["Talento"], glyph = L["Glifo"], itemEquipped = L["Objeto equipado"], itemNotEquipped = L["Objeto no equipado"],
  spellKnown = L["Hechizo conocido"], spellNotKnown = L["Hechizo no conocido"], leader = L["Líder del grupo"], guild = L["Hermandad"], realm = L["Reino"], alive = L["Vivo"],
  pvp = L["JcJ activado"], resting = L["Descansando"], optionsOnly = L["Solo con las opciones abiertas"],
}
-- Prueba cada ajuste de carga por separado para saber cuáles fallan
function WGA.FailedLoad(data)
  local out = {}
  local base = WGA.defaults.common.load
  for k, v in pairs(data.load) do
    local def = base[k]
    local used
    if type(v) == "table" then used = next(v) ~= nil else used = v ~= def and v ~= "" and v ~= nil end
    if used then
      local probe = WGA.CopyTable(base)
      probe[k] = v
      if k == "groupSize" then probe.groupSizeOp = data.load.groupSizeOp end
      local ok, pass = pcall(WGA.PassesLoad, { enabled = true, load = probe, triggers = data.triggers, regionType = data.regionType }, GetTime())
      if ok and not pass then out[#out + 1] = LOAD_NAMES[k] or k end
    end
  end
  table.sort(out)
  return out
end

function WGA.Explain(id)
  local out = {}
  local function add(level, text) out[#out + 1] = { level, text } end
  local data = WGA.GetData(id)
  if not data then return out end
  if not data.enabled then add("error", L["Está apagada."]) end
  local p, guard = data.parent, 0
  while p and WGA.GetData(p) and guard < 20 do
    local pd = WGA.GetData(p)
    if not pd.enabled then add("error", string.format(L["Su grupo '%s' está apagado."], p)) end
    for _, name in ipairs(WGA.FailedLoad(pd)) do add("error", string.format(L["Carga del grupo '%s': no se cumple «%s»."], p, name)) end
    p, guard = pd.parent, guard + 1
  end
  for _, name in ipairs(WGA.FailedLoad(data)) do add("error", string.format(L["Carga: no se cumple «%s»."], name)) end
  if WGA.IsGroup(data) then
    if #(data.controlledChildren or {}) == 0 then add("warn", L["Grupo vacío."]) end
    if #out == 0 then add("info", L["El grupo funciona; mira cada aura por separado."]) end
    return out
  end
  local now, active = GetTime(), 0
  for i = 1, #data.triggers do
    local t = data.triggers[i]
    local fn = WGA.TriggerTypes[t.type]
    local name = t.type
    for _, o in ipairs(WGA.AvailableTriggerTypes()) do if (o.value or o[1]) == t.type then name = o.label or o[2] end end
    if t.unit and not (WGA.MULTI_UNITS[t.unit] or t.unit == "multi") and not UnitExists(t.unit) then
      add("warn", string.format(L["Activador %d (%s): la unidad «%s» no existe ahora."], i, name, t.unit))
    end
    if fn then
      local ok, on = pcall(fn, t, now, id, i)
      if not ok then add("error", string.format(L["Activador %d (%s): error: %s"], i, name, tostring(on)))
      elseif on then active = active + 1; add("info", string.format(L["Activador %d (%s): activo."], i, name))
      else add("warn", string.format(L["Activador %d (%s): no se cumple ahora."], i, name)) end
    end
  end
  local logic = data.triggers.logic
  if logic == "all" and active > 0 and active < #data.triggers then add("warn", L["Hacen falta todos los activadores a la vez. Si basta con uno, cambia la lógica a «Cualquiera activo»."])
  elseif logic == "none" and active > 0 then add("warn", L["La lógica pide que no haya ningún activador activo."]) end
  for key, err in pairs(WGA.errors or {}) do
    if err and err ~= "" and string.sub(key, 1, string.len(id) + 1) == id .. ":" then add("error", string.format(L["Error en su código (%s): %s"], string.sub(key, string.len(id) + 2), tostring(err))) end
  end
  if (data.alpha or 1) <= 0.02 then add("warn", L["Su opacidad es cero."]) end
  if (data.scale or 1) * (data.width or 10) < 3 then add("warn", L["Es demasiado pequeña para verse."]) end
  local st = WGA.displayStates and WGA.displayStates[id]
  if st and next(st) then
    local _, s = next(st)
    if s and s.changes and s.changes.alpha and s.changes.alpha <= 0.02 then add("warn", L["Una condición la vuelve transparente."]) end
    local w, h = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
    if not data.parent and (data.anchorTo or "screen") == "screen" and w > 0 and (math.abs(data.x or 0) > w / 2 or math.abs(data.y or 0) > h / 2) then
      add("error", L["Está fuera de la pantalla. Usa el botón Centrar."])
    end
    add("info", L["Se está mostrando ahora mismo."])
  end
  return out
end

---------------------------------------------------------------------------
-- Traer las auras de WeakAuras o Pathwatch (con su addon activado)
---------------------------------------------------------------------------
local SOURCES = { { "WeakAuras", "WeakAurasSaved" }, { "Pathwatch", "PathwatchSaved" } }
-- { { source, name, count, dup, build } } con las auras y grupos de primer nivel
function WGA.ForeignAuras()
  local out = {}
  for _, src in ipairs(SOURCES) do
    local saved = _G[src[2]]
    local all = type(saved) == "table" and saved.displays
    if type(all) == "table" then
      for wid, d in pairs(all) do
        if type(d) == "table" and not (d.parent and all[d.parent]) then
          local kids = {}
          local function walk(node, depth)
            for _, cid in ipairs(type(node.controlledChildren) == "table" and node.controlledChildren or {}) do
              local c = all[cid]
              if type(c) == "table" and depth < 12 then kids[#kids + 1] = c; walk(c, depth + 1) end
            end
          end
          walk(d, 1)
          local dup = (d.uid and WGA.FindByUid(d.uid)) or (WGA.GetData(wid) and wid) or nil
          out[#out + 1] = { source = src[1], name = wid, count = #kids, dup = dup, d = d, c = kids }
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.source ~= b.source then return a.source < b.source end return a.name < b.name end)
  return out
end
-- Convierte una copia: los datos del otro addon no se tocan
function WGA.ImportForeign(e)
  local wa = { d = WGA.CopyTable(e.d), c = {} }
  for i, c in ipairs(e.c) do wa.c[i] = WGA.CopyTable(c) end
  local pkg, err = WGA.ConvertWeakAuras(wa)
  if not pkg then return nil, err end
  -- si ya estaba, se actualiza conservando su posición, su grupo y tus opciones
  if e.dup and WGA.GetData(e.dup) then
    WGA.MakeBackup(L["Antes de actualizar"])
    return WGA.UpdateFromPackage(pkg, e.dup), pkg.notes
  end
  return WGA.ImportPackage(pkg, true), pkg.notes
end

---------------------------------------------------------------------------
-- Copias de seguridad: una al día, se guardan las tres últimas
---------------------------------------------------------------------------
local BACKUPS = 3
function WGA.MakeBackup(label)
  local db = WGA.db
  if not db or not next(db.auras) then return false end
  if type(db.backups) ~= "table" then db.backups = {} end
  local n = 0
  for _ in pairs(db.auras) do n = n + 1 end
  table.insert(db.backups, { time = time and time() or 0, label = label, count = n, auras = WGA.CopyTable(db.auras), order = WGA.CopyTable(db.order) })
  while #db.backups > BACKUPS do table.remove(db.backups, 1) end
  return true
end
function WGA.CheckBackup()
  local list = WGA.db and WGA.db.backups
  local last = type(list) == "table" and list[#list]
  if not last or (time and time() or 0) - (last.time or 0) > 86400 then return WGA.MakeBackup() end
  return false
end
-- Devuelve solo lo que falta (missingOnly) o deja todo como en la copia
function WGA.RestoreBackup(index, missingOnly)
  local db = WGA.db
  local b = type(db.backups) == "table" and db.backups[index]
  if not b then return 0 end
  if not missingOnly then
    local auras, order = WGA.CopyTable(b.auras), WGA.CopyTable(b.order)
    WGA.MakeBackup(L["Antes de restaurar"])
    local old = {}
    for id, d in pairs(db.auras) do old[#old + 1] = id; d.enabled = false end
    for _, id in ipairs(old) do WGA.Reload(id) end   -- retira de la pantalla lo que había
    db.auras, db.order = auras, order
    for _, d in pairs(auras) do WGA.Normalize(d) end
    WGA.ReloadAll()
    return b.count or 0
  end
  local n = 0
  local function bring(id, parent)
    local d = b.auras[id]
    if not d then return end
    local kids = d.controlledChildren
    if not db.auras[id] then
      local copy = WGA.CopyTable(d)
      copy.parent = nil
      if kids then copy.controlledChildren = {} end
      WGA.Add(copy, id, parent)
      n = n + 1
    end
    for _, cid in ipairs(kids or {}) do bring(cid, id) end
  end
  for _, id in ipairs(b.order) do bring(id) end
  return n
end

local waited = 0
local f = CreateFrame("Frame")
f:SetScript("OnUpdate", function(self, elapsed)
  waited = waited + elapsed
  if waited < 15 or not WGA.db or UnitAffectingCombat("player") then return end
  self:SetScript("OnUpdate", nil)
  WGA.CheckBackup()
end)
