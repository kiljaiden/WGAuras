-- WarGames Auras - núcleo: datos guardados, valores por defecto, eventos y comandos
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L
local C = WGA.Compat

WGA.name = "WGAuras"
WGA.title = "WarGames Auras"
WGA.version = "5.1.1"
WGA.DB_VERSION = 2
WGA.unlocked = false

local CHAT_PREFIX = "|cff33ccffWG Auras|r: "
function WGA.Print(msg) DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. tostring(msg)) end

---------------------------------------------------------------------------
-- Tablas
---------------------------------------------------------------------------
local function copy(src)
  if type(src) ~= "table" then return src end
  local t = {}
  for k, v in pairs(src) do t[k] = copy(v) end
  return t
end
WGA.CopyTable = copy

-- Completa claves faltantes y corrige tipos equivocados. Las listas (arrays) del
-- valor por defecto solo se copian si faltan.
-- claves que pueden guardar más de un tipo (harmful: true, false o "both")
local MIXED = { harmful = true }
local function fill(t, defaults)
  for k, dv in pairs(defaults) do
    local v = t[k]
    if type(dv) == "table" then
      if type(v) ~= "table" then t[k] = copy(dv)
      elseif dv[1] == nil then fill(v, dv) end
    elseif v == nil or (type(v) ~= type(dv) and not MIXED[k]) then
      t[k] = dv
    end
  end
  return t
end
WGA.Fill = fill

---------------------------------------------------------------------------
-- Valores por defecto
---------------------------------------------------------------------------
local WHITE = { 1, 1, 1, 1 }
local function text(t) return fill(t, { text = "", point = "CENTER", relPoint = "", x = 0, y = 0, size = 12, font = "Fonts\\FRIZQT__.TTF", outline = "OUTLINE", color = copy(WHITE), justify = "CENTER",
  timeFormat = "auto", decimals = 1, abbreviate = false, classColor = false, shadow = false, fixedWidth = 0, wordWrap = false,
  visible = true, relTo = "", maxChars = 0, decimalsBelow = 0, nameFormat = "" }) end
WGA.NewSubText = text

WGA.defaults = {}
WGA.LOGO = "Interface\\AddOns\\WGAuras\\Media\\logo"
WGA.EMBLEM = "Interface\\AddOns\\WGAuras\\Media\\emblem"
WGA.defaults.common = {
  enabled = true,
  x = 0, y = 0,
  point = "CENTER", anchorPoint = "CENTER", anchorTo = "screen", anchorFrame = "", anchorUnit = "target", anchorCode = "",
  width = 48, height = 48,
  alpha = 1, scale = 1,
  strata = "MEDIUM",
  triggers = { logic = "all", dynamic = 1, count = 1 },
  conditions = {},
  animation = {
    start = { type = "none", duration = 0.3, dir = "up", distance = 30, easing = "linear", relative = false, code = "",
      alphaCode = "", translateCode = "", scaleCode = "", rotateCode = "", colorCode = "" },
    main = { type = "none", duration = 1, dir = "up", distance = 6, easing = "linear", relative = false, code = "",
      alphaCode = "", translateCode = "", scaleCode = "", rotateCode = "", colorCode = "" },
    finish = { type = "none", duration = 0.3, dir = "down", distance = 30, easing = "linear", relative = false, code = "",
      alphaCode = "", translateCode = "", scaleCode = "", rotateCode = "", colorCode = "" },
  },
  actions = {
    onShow = { message = "", channel = "PRINT", sound = "", code = "", soundChannel = "Master", repeatEvery = 0,
      glowFrame = "", glowType = "pixel", glowColor = { 1, 0.85, 0.25, 1 }, dest = "" },
    onHide = { message = "", channel = "PRINT", sound = "", code = "", soundChannel = "Master", dest = "" },
    init = "",
  },
  load = {
    classes = {}, specs = {}, combat = "any", group = "any", instance = "any",
    zones = "", minLevel = 0, maxLevel = 0, playerName = "", mounted = "any", vehicle = "any",
    itemEquipped = "", spellKnown = "", zoneId = "", leader = "any", petBattle = "any",
    role = "any", race = "", faction = "any", difficulty = "any", groupSize = 0, encounter = "", talent = "", glyph = "", optionsOnly = false,
    pvptalent = "", encounterId = "",
  },
  glow = { enabled = false, type = "pixel", color = { 1, 0.85, 0.25, 1 }, lines = 8, speed = 0.3, thickness = 2 },
  border = { enabled = false, size = 1, color = { 0, 0, 0, 1 }, style = "solid", inset = 0 },
  clones = { grow = "RIGHT", spacing = 2, limit = 0 },
  progressFrom = 0, iconFrom = 0, progressMin = 0, progressMax = 0,
  desc = "",
  authorOptions = {},
  config = {},
  subs = {},
  version = "", url = "",
}

WGA.defaults.icon = {
  width = 48, height = 48,
  icon = "", autoIcon = true, zoom = 0.07, texX = 0, texY = 0, hoverTip = false, hideNumbers = false,
  color = copy(WHITE), desaturate = false,
  swipe = true, swipeReverse = false, inverse = false, keepAspect = false, cooldownEdge = false,
  texts = {},
}
WGA.defaults.bar = {
  width = 220, height = 22, hoverTip = false,
  orientation = "HORIZONTAL", texture = "Interface\\TargetingFrame\\UI-StatusBar",
  barColor = { 0.2, 0.6, 1, 1 }, bgColor = { 0, 0, 0, 0.55 },
  iconPos = "LEFT", icon = "", autoIcon = true, spark = true, inverse = false,
  ticks = "", ticksPercent = false, tickColor = { 1, 1, 1, 0.8 }, tickWidth = 2,
  gradient = false, gradientColor = { 0.6, 0.1, 1, 1 }, sparkColor = { 1, 1, 1, 1 }, sparkWidth = 0, sparkHeight = 0,
  sparkTexture = "", sparkBlend = "ADD", sparkShow = "always", sparkX = 0, sparkY = 0, gradientDir = "", smooth = false,
  iconColor = { 1, 1, 1, 1 }, iconZoom = 0.07, bgTexture = "", overlayColor = { 1, 1, 1, 0.45 },
  texts = {},
}
WGA.defaults.text = {
  width = 120, height = 20,
  text = "%n", size = 16, font = "Fonts\\FRIZQT__.TTF", outline = "OUTLINE", color = copy(WHITE), justify = "CENTER",
  timeFormat = "auto", decimals = 1, abbreviate = false, classColor = false, shadow = false, fixedWidth = 0, wordWrap = false,
  maxChars = 0, decimalsBelow = 0, nameFormat = "",
}
WGA.defaults.texture = {
  width = 128, height = 128,
  texture = "Interface\\Cooldown\\star4", color = copy(WHITE), blend = "ADD",
  rotation = 0, mirror = false, desaturate = false,
}
WGA.defaults.progresstexture = {
  width = 64, height = 64, mode = "circular", orientation = "HORIZONTAL",
  texture = "Interface\\Buttons\\WHITE8X8", fgColor = { 1, 0.8, 0.1, 1 }, bgColor = { 0, 0, 0, 0.5 },
  segments = 36, thickness = 6, startAngle = 90, clockwise = true, cells = 16, inverse = false, icon = "", autoIcon = true, showIcon = true,
  bgTexture = "", smooth = false,
  texts = {},
}
WGA.defaults.model = {
  width = 120, height = 120, model = "Creature\\Wisp\\Wisp.m2", useUnit = false, unit = "target",
  facing = 0, modelX = 0, modelY = 0, modelZ = 0, modelScale = 1, texts = {},
}
WGA.defaults.stopmotion = {
  width = 64, height = 64, texture = "Interface\\Cooldown\\star4", rows = 1, columns = 1, frames = 1,
  fps = 15, mode = "loop", color = { 1, 1, 1, 1 }, blend = "ADD", texts = {},
}
WGA.defaults.empty = { width = 64, height = 64, texts = {} }
local function panel() return { enabled = false, color = { 0, 0, 0, 0.5 }, borderColor = { 0, 0, 0, 1 }, style = "solid", size = 1, pad = 4 } end
WGA.defaults.group = { width = 32, height = 32, controlledChildren = {}, panel = panel() }
WGA.defaults.dynamicgroup = {
  width = 32, height = 32, controlledChildren = {},
  grow = "RIGHT", spacing = 2, sort = "none", columns = 4, limit = 0, align = "CENTER",
  radius = 60, arc = 360, startAngle = 90, clockwise = true, animate = false, hybridList = "", hybridFirst = true, hybridDescending = false,
  panel = panel(), rowSpacing = -1, gridType = "RD", stagger = 0, circleBy = "radius", unitTarget = "frame",
  unitGrow = "RIGHT", unitPoint = "TOPRIGHT", unitX = 0, unitY = 0,
  growCode = "function(i, total, w, h, state)\n  return (i - 1) * (w + 2), 0\nend",
  sortCode = "function(a, b)\n  return (a.remaining or 0) < (b.remaining or 0)\nend",
}

WGA.triggerDefaults = {
  aura = { type = "aura", unit = "player", harmful = false, names = "", own = false, show = "present",
    useStacks = false, stacksOp = ">=", stacks = 1, useRemaining = false, remainingOp = "<", remaining = 5,
    multi = "first", countOp = ">=", count = 1, dispel = "", caster = "any", matchMode = "exact", stealable = false,
    inRange = false, tooltip = false, filterRole = "any", filterClass = "", filterNpc = "", filterHostility = "any",
    ignoreDead = false, ignoreDisconnected = false, ignoreSelf = false, perUnitCount = false },
  cooldown = { type = "cooldown", spell = "", isItem = false, show = "cooldown", ignoreGCD = true,
    checkUsable = false, checkRange = false },
  health = { type = "health", unit = "player", op = "<=", value = 35, percent = true },
  power = { type = "power", unit = "player", powerType = -1, op = ">=", value = 0, percent = true },
  status = { type = "status", state = "combat" },
  form = { type = "form", form = 1 },
  combatlog = { type = "combatlog", school = 0, minAmount = 0, onlyCrit = false, onlyOverkill = false, clonePerEvent = false,
    subevents = "SPELL_CAST_SUCCESS", source = "any", sourceName = "",
    dest = "any", destName = "", spells = "", duration = 5 },
  cast = { type = "cast", unit = "target", spells = "", castType = "any", interruptible = "any" },
  totem = { type = "totem", slot = 0, name = "" },
  runes = { type = "runes", rune = 0, op = ">=", value = 1 },
  combo = { type = "combo", op = ">=", value = 5 },
  threat = { type = "threat", unit = "target", op = ">=", value = 80, tanking = false },
  itemcount = { type = "itemcount", item = "", op = ">=", value = 1, charges = false },
  range = { type = "range", spell = "", unit = "target", show = "out", mode = "spell", yards = 40, op = "<=" },
  custom = { type = "custom", mode = "status", every = 0.1, events = "", duration = 0,
    code = "function()\n  return UnitHealth(\"player\") < UnitHealthMax(\"player\")\nend",
    durationCode = "", nameCode = "", iconCode = "", stacksCode = "", untriggerCode = "" },
}

WGA.conditionDefault = { trigger = 1, var = "remaining", op = "<", value = 3, changes = {} }
WGA.changeDefault = { prop = "glow", value = true }

function WGA.IsGroup(data) return data.regionType == "group" or data.regionType == "dynamicgroup" end

local UID_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
function WGA.NewUid()
  local t = {}
  for i = 1, 11 do local k = math.random(1, 62); t[i] = string.sub(UID_CHARS, k, k) end
  return table.concat(t)
end
-- Compara versiones tipo "1.2.10": 1 si a es más nueva, -1 si es más vieja, 0 si son iguales
function WGA.CompareVersions(a, b)
  local function parts(v) local t = {} for n in string.gmatch(tostring(v or ""), "%d+") do t[#t + 1] = tonumber(n) end return t end
  local pa, pb = parts(a), parts(b)
  for i = 1, math.max(#pa, #pb) do
    local x, y = pa[i] or 0, pb[i] or 0
    if x > y then return 1 elseif x < y then return -1 end
  end
  return 0
end
function WGA.FindByUid(uid)
  if not uid or uid == "" or not WGA.db then return nil end
  for id, d in pairs(WGA.db.auras) do if d.uid == uid then return id end end
  return nil
end

function WGA.Normalize(data)
  if type(data.uid) ~= "string" or data.uid == "" then data.uid = WGA.NewUid() end
  local rt = data.regionType
  if not WGA.defaults[rt] then rt = "icon"; data.regionType = rt end
  fill(data, WGA.defaults[rt])
  fill(data, WGA.defaults.common)
  if not WGA.IsGroup(data) then
    local tr = data.triggers
    if tr[1] == nil then tr[1] = copy(WGA.triggerDefaults.aura) end
    for i = 1, #tr do
      local d = WGA.triggerDefaults[tr[i].type] or WGA.triggerDefaults.aura
      fill(tr[i], d)
    end
    if (data.triggers.dynamic or 1) > #tr then data.triggers.dynamic = 1 end
    if data.texts then for _, t in ipairs(data.texts) do text(t) end end
  end
  -- en condiciones el valor puede ser número, booleano, texto o color: solo se completan faltantes
  for _, c in ipairs(data.conditions) do
    for k, v in pairs(WGA.conditionDefault) do if c[k] == nil then c[k] = copy(v) end end
    if type(c.changes) ~= "table" then c.changes = {} end
    for _, ch in ipairs(c.changes) do
      if ch.prop == nil then ch.prop = "glow" end
      if ch.value == nil then ch.value = true end
    end
  end
  if type(data.load.classes) ~= "table" then data.load.classes = {} end
  if type(data.load.specs) ~= "table" then data.load.specs = {} end
  return data
end

function WGA.NewData(regionType)
  local data = { regionType = regionType or "icon" }
  WGA.Normalize(data)
  if regionType == "icon" then
    data.texts = { text({ text = "%s", point = "BOTTOMRIGHT", x = -2, y = 2, size = 12, justify = "RIGHT" }),
                   text({ text = "%t", point = "CENTER", size = 15 }) }
  elseif regionType == "bar" then
    data.texts = { text({ text = "%n", point = "LEFT", x = 4, justify = "LEFT" }),
                   text({ text = "%t", point = "RIGHT", x = -4, justify = "RIGHT" }) }
  elseif regionType == "progresstexture" then
    data.texts = { text({ text = "%t", point = "CENTER", size = 14 }) }
  end
  return data
end

---------------------------------------------------------------------------
-- Datos guardados y migración desde la 1.x
---------------------------------------------------------------------------
local function migrateV1(old)
  local data = WGA.NewData(old.display and old.display.type or "icon")
  data.enabled = old.enabled ~= false
  local d, t = old.display or {}, old.trigger or {}
  data.x, data.y = d.x or 0, d.y or 0
  data.width, data.height, data.alpha = d.width or data.width, d.height or data.height, d.alpha or 1
  if d.iconPath and d.iconPath ~= "" then data.icon, data.autoIcon = d.iconPath, false end
  if data.regionType == "icon" then
    data.swipe, data.desaturate = d.showSwipe ~= false, d.desaturate and true or false
    if d.showStacks == false then data.texts[1].text = "" end
    if d.showTimer == false then data.texts[2].text = "" end
    if d.text and d.text ~= "" and d.text ~= "%n" then
      data.texts[#data.texts + 1] = text({ text = d.text, point = "TOP", y = -2, size = d.fontSize or 12 })
      data.texts[#data.texts].point = "BOTTOM"
    end
  elseif data.regionType == "bar" then
    data.barColor = d.barColor or data.barColor
    data.iconPos = d.barIcon == false and "NONE" or "LEFT"
    data.texts[1].text = d.text or "%n"
    if d.showTimer == false then data.texts[2].text = "" end
  else
    data.text, data.size, data.color = d.text or "%n", d.fontSize or 16, d.textColor or data.color
  end
  local tr = { type = t.type or "aura" }
  if tr.type == "state" then tr.type = "status" end
  for k, v in pairs(t) do if k ~= "type" and k ~= "invert" and k ~= "cdShow" then tr[k] = v end end
  if t.type == "aura" then tr.show = t.invert and "missing" or "present" end
  if t.type == "cooldown" then tr.show = t.cdShow or "cooldown" end
  data.triggers = { logic = "all", dynamic = 1, count = 1, tr }
  if t.invert and t.type ~= "aura" then data.triggers.logic = "none" end
  data.glow.enabled = old.effects and old.effects.glow and true or false
  data.glow.type = "pulse"
  if old.effects and old.effects.sound and old.effects.sound ~= "" then data.actions.onShow.sound = old.effects.sound end
  if old.load then
    for _, cls in ipairs(C.split(string.upper(old.load.classes or ""), ",")) do data.load.classes[cls] = true end
    data.load.combat = old.load.combat or "any"
  end
  return WGA.Normalize(data)
end

local function initDB()
  if type(WGAurasDB) ~= "table" then WGAurasDB = {} end
  local db = WGAurasDB
  if type(db.auras) ~= "table" then db.auras = {} end
  if type(db.order) ~= "table" then db.order = {} end
  if type(db.minimap) ~= "table" then db.minimap = { angle = 200, hide = false } end
  if db.locale and (db.locale == "es" or WGA.Locales[db.locale]) then WGA.lang = db.locale end
  if type(db.window) ~= "table" then db.window = {} end
  if (db.version or 1) < 2 then
    for id, old in pairs(db.auras) do db.auras[id] = migrateV1(old) end
  end
  db.version = WGA.DB_VERSION
  -- la lista de orden contiene solo auras de primer nivel
  local seen, order = {}, {}
  for _, id in ipairs(db.order) do
    local data = db.auras[id]
    if data and not seen[id] and not data.parent then seen[id] = true; order[#order + 1] = id end
  end
  for id, data in pairs(db.auras) do
    WGA.Normalize(data)
    if data.parent and not (db.auras[data.parent] and WGA.IsGroup(db.auras[data.parent])) then data.parent = nil end
    if not data.parent and not seen[id] then order[#order + 1] = id end
  end
  db.order = order
  for id, data in pairs(db.auras) do
    data.id = id
    if WGA.IsGroup(data) then
      local kids = {}
      for _, cid in ipairs(data.controlledChildren) do
        local c = db.auras[cid]
        if c and c.parent == id then kids[#kids + 1] = cid end
      end
      data.controlledChildren = kids
    end
  end
  WGA.db = db
end
WGA.InitDB = initDB
WGA.MigrateV1 = migrateV1

---------------------------------------------------------------------------
-- Altas, bajas y cambios
---------------------------------------------------------------------------
function WGA.GetData(id) return WGA.db and WGA.db.auras[id] end

function WGA.UniqueName(base)
  base = C.trim(base or "")
  if base == "" then base = L["Aura nueva"] end
  if not WGA.db.auras[base] then return base end
  local root = string.gsub(base, " %d+$", "")
  local i = 2
  while WGA.db.auras[root .. " " .. i] do i = i + 1 end
  return root .. " " .. i
end

local function changedStructure()
  WGA.Fire("STRUCTURE")
end

-- Inserta data; si parentId es un grupo, lo agrega como hijo.
function WGA.Add(data, name, parentId, afterId)
  local id = WGA.UniqueName(name)
  WGA.Normalize(data)
  data.id = id
  data.parent = nil
  WGA.db.auras[id] = data
  local parent = parentId and WGA.db.auras[parentId]
  if parent and WGA.IsGroup(parent) then
    data.parent = parentId
    table.insert(parent.controlledChildren, id)
  else
    local pos = #WGA.db.order + 1
    if afterId then
      for i, v in ipairs(WGA.db.order) do if v == afterId then pos = i + 1 break end end
    end
    table.insert(WGA.db.order, pos, id)
  end
  WGA.Reload(id)
  changedStructure()
  return id
end

local function removeFromList(list, id)
  for i, v in ipairs(list) do if v == id then table.remove(list, i) return i end end
end

function WGA.Delete(id, noTrash)
  local data = WGA.db.auras[id]
  if not data then return end
  if not noTrash and not WGA.deletingChildren then WGA.Trash(id) end
  if WGA.IsGroup(data) then
    local was = WGA.deletingChildren
    WGA.deletingChildren = true
    for _, cid in ipairs(copy(data.controlledChildren)) do WGA.Delete(cid, true) end
    WGA.deletingChildren = was
  end
  WGA.Unload(id)
  if data.parent and WGA.db.auras[data.parent] then
    removeFromList(WGA.db.auras[data.parent].controlledChildren, id)
    WGA.Reload(data.parent)
  else
    removeFromList(WGA.db.order, id)
  end
  WGA.db.auras[id] = nil
  changedStructure()
end

---------------------------------------------------------------------------
-- Papelera, deshacer, convertir y copiar ajustes
---------------------------------------------------------------------------
-- Guarda un aura (con sus hijos) en la papelera antes de borrarla
function WGA.Trash(id)
  local data = WGA.db.auras[id]
  if not data or not WGA.ExportString then return end
  local ok, str = pcall(WGA.ExportString, id)
  if not ok or not str then return end
  WGA.db.trash = WGA.db.trash or {}
  table.insert(WGA.db.trash, 1, { id = id, str = str, time = time and time() or 0, kind = data.regionType })
  while #WGA.db.trash > 30 do table.remove(WGA.db.trash) end
end
function WGA.RestoreTrash(index)
  local e = WGA.db.trash and WGA.db.trash[index]
  if not e then return nil end
  local newId = WGA.ImportString(e.str)
  if newId then table.remove(WGA.db.trash, index) end
  return newId
end

-- Instantáneas para deshacer (solo en esta sesión)
local undo = {}
WGA.undoStack = undo
function WGA.Snapshot(id, state)
  local data = state or WGA.db.auras[id]
  if not data then return end
  local stack = undo[id] or {}
  undo[id] = stack
  local last = stack[#stack]
  local now = GetTime()
  if last and now - last.time < 1.5 then return end
  stack[#stack + 1] = { time = now, data = state and data or copy(data) }
  while #stack > 25 do table.remove(stack, 1) end
end
local redo = {}
function WGA.CanUndo(id) return undo[id] and #undo[id] > 0 end
function WGA.CanRedo(id) return redo[id] and #redo[id] > 0 end
function WGA.ClearRedo(id) redo[id] = nil end
local function restore(id, snapData)
  local cur = WGA.db.auras[id]
  local restored = copy(snapData)
  restored.parent, restored.controlledChildren = cur.parent, cur.controlledChildren
  WGA.db.auras[id] = restored
  WGA.Reload(id)
  if restored.parent then WGA.Reload(restored.parent) end
end
function WGA.Redo(id)
  local stack = redo[id]
  local snap = stack and table.remove(stack)
  if not snap or not WGA.db.auras[id] then return false end
  local u = undo[id] or {}
  undo[id] = u
  u[#u + 1] = { time = 0, data = copy(WGA.db.auras[id]) }
  restore(id, snap.data)
  return true
end
function WGA.Undo(id)
  local stack = undo[id]
  local snap = stack and table.remove(stack)
  if not snap or not WGA.db.auras[id] then return false end
  redo[id] = redo[id] or {}
  table.insert(redo[id], { time = 0, data = copy(WGA.db.auras[id]) })
  local cur = WGA.db.auras[id]
  local restored = copy(snap.data)
  restored.parent, restored.controlledChildren = cur.parent, cur.controlledChildren
  WGA.db.auras[id] = restored
  WGA.Reload(id)
  if restored.parent then WGA.Reload(restored.parent) end
  return true
end

-- Cambia el tipo de visualización conservando activadores, condiciones y demás
local KEEP_ON_CONVERT = { "triggers", "conditions", "load", "actions", "animation", "x", "y", "point", "anchorPoint", "anchorTo",
  "anchorFrame", "anchorUnit", "parent", "enabled", "alpha", "scale", "strata", "desc", "authorOptions", "config", "glow", "border", "clones", "uid" }
function WGA.ConvertRegion(id, newType)
  local data = WGA.db.auras[id]
  if not data or WGA.IsGroup(data) or not WGA.defaults[newType] or WGA.IsGroup({ regionType = newType }) then return false end
  local nd = WGA.NewData(newType)
  for _, k in ipairs(KEEP_ON_CONVERT) do if data[k] ~= nil then nd[k] = copy(data[k]) end end
  if data.icon and nd.icon ~= nil then nd.icon, nd.autoIcon = data.icon, data.autoIcon end
  WGA.Snapshot(id)
  WGA.Unload(id)
  WGA.db.auras[id] = WGA.Normalize(nd)
  WGA.Reload(id)
  return true
end

-- Copiar y pegar partes de un aura en otra
local clipboard
local PARTS = {
  display = function(src, dst)
    local keep = {}
    for _, k in ipairs({ "triggers", "conditions", "load", "actions", "animation", "parent", "controlledChildren", "x", "y", "enabled", "uid", "authorOptions", "config", "anchorTo", "anchorFrame", "anchorUnit" }) do keep[k] = dst[k] end
    if src.regionType ~= dst.regionType then return false end
    for k in pairs(dst) do dst[k] = nil end
    for k, v in pairs(copy(src)) do dst[k] = v end
    for k, v in pairs(keep) do dst[k] = v end
    return true
  end,
  triggers = function(src, dst) dst.triggers = copy(src.triggers); return true end,
  conditions = function(src, dst) dst.conditions = copy(src.conditions); return true end,
  load = function(src, dst) dst.load = copy(src.load); return true end,
  animation = function(src, dst) dst.animation = copy(src.animation); return true end,
  actions = function(src, dst) dst.actions = copy(src.actions); return true end,
}
function WGA.CopySettings(id)
  local data = WGA.db.auras[id]
  if data then clipboard = copy(data) end
  return clipboard ~= nil
end
function WGA.HasClipboard() return clipboard ~= nil end
function WGA.PasteSettings(id, part)
  local data = WGA.db.auras[id]
  local fn = PARTS[part]
  if not data or not clipboard or not fn then return false end
  if WGA.IsGroup(data) and part ~= "display" and part ~= "conditions" and part ~= "animation" then return false end
  WGA.Snapshot(id)
  local ok = fn(clipboard, data)
  WGA.Normalize(data)
  WGA.Reload(id)
  return ok
end

function WGA.Rename(id, newName)
  newName = C.trim(newName or "")
  local data = WGA.db.auras[id]
  if not data or newName == "" or newName == id then return id end
  if WGA.db.auras[newName] then WGA.Print(L["Ese nombre ya está en uso."]) return id end
  WGA.Unload(id)
  WGA.db.auras[newName] = data
  WGA.db.auras[id] = nil
  data.id = newName
  local list = data.parent and WGA.db.auras[data.parent].controlledChildren or WGA.db.order
  for i, v in ipairs(list) do if v == id then list[i] = newName end end
  if WGA.IsGroup(data) then
    for _, cid in ipairs(data.controlledChildren) do WGA.db.auras[cid].parent = newName end
  end
  WGA.Reload(newName)
  changedStructure()
  return newName
end

-- Mueve un aura dentro de su lista (dir = -1 arriba, 1 abajo)
function WGA.Move(id, dir)
  local data = WGA.db.auras[id]
  if not data then return end
  local list = data.parent and WGA.db.auras[data.parent].controlledChildren or WGA.db.order
  for i, v in ipairs(list) do
    if v == id then
      local j = i + dir
      if j >= 1 and j <= #list then list[i], list[j] = list[j], list[i] end
      break
    end
  end
  if data.parent then WGA.Reload(data.parent) end
  changedStructure()
end

-- ¿"ancestor" contiene (directa o indirectamente) a "id"?
function WGA.IsDescendant(id, ancestor)
  local data = WGA.db.auras[id]
  local guard = 0
  while data and data.parent and guard < 50 do
    if data.parent == ancestor then return true end
    data = WGA.db.auras[data.parent]
    guard = guard + 1
  end
  return false
end

-- Posición acumulada a través de grupos estáticos (para no mover el aura al cambiarla de grupo)
local function absPos(id)
  local data = WGA.db.auras[id]
  if not data then return 0, 0 end
  local x, y = data.x or 0, data.y or 0
  local p = data.parent and WGA.db.auras[data.parent]
  local guard = 0
  while p and guard < 50 do
    if p.regionType ~= "group" then break end
    x, y = x + (p.x or 0), y + (p.y or 0)
    p = p.parent and WGA.db.auras[p.parent]
    guard = guard + 1
  end
  return x, y
end
WGA.AbsPos = absPos

-- Grupos válidos como destino para "id" (no puede ser ella misma ni una de sus hijas)
function WGA.GroupTargets(id)
  local out = {}
  for _, gid in ipairs(WGA.IterateOrdered()) do
    local g = WGA.db.auras[gid]
    if g and WGA.IsGroup(g) and gid ~= id and not WGA.IsDescendant(gid, id) then out[#out + 1] = gid end
  end
  return out
end

-- Mueve un aura (o grupo) a parentId (nil = primer nivel) en la posición index
function WGA.MoveTo(id, parentId, index)
  local data = WGA.db.auras[id]
  if not data then return false end
  local parent = parentId and WGA.db.auras[parentId]
  if parentId and (not parent or not WGA.IsGroup(parent)) then return false end
  if parentId == id or (parentId and WGA.IsDescendant(parentId, id)) then return false end
  local oldParent = data.parent
  local ax, ay = absPos(id)
  local oldList = oldParent and WGA.db.auras[oldParent].controlledChildren or WGA.db.order
  local oldIndex = removeFromList(oldList, id)
  data.parent = parentId
  local list = parent and parent.controlledChildren or WGA.db.order
  if oldList == list and oldIndex and index and index > oldIndex then index = index - 1 end
  if not index or index > #list + 1 then index = #list + 1 end
  if index < 1 then index = 1 end
  table.insert(list, index, id)
  if oldParent ~= parentId then
    -- conserva la posición en pantalla cuando entra o sale de grupos estáticos
    local px, py = 0, 0
    if parent and parent.regionType == "group" then px, py = absPos(parentId) end
    if not parent or parent.regionType == "group" then data.x, data.y = ax - px, ay - py end
  end
  WGA.Reload(id)
  if oldParent and WGA.db.auras[oldParent] then WGA.Reload(oldParent) end
  if parentId then WGA.Reload(parentId) end
  changedStructure()
  return true
end

-- Cambia el grupo de un aura o grupo (nil = sacarla del grupo)
function WGA.SetParent(id, parentId)
  local data = WGA.db.auras[id]
  if not data or data.parent == parentId then return false end
  return WGA.MoveTo(id, parentId, nil)
end

-- Crea un grupo nuevo en el lugar del aura y la mete dentro
function WGA.WrapInGroup(id, kind)
  local data = WGA.db.auras[id]
  if not data then return nil end
  local g = WGA.NewData(kind or "group")
  local ax, ay = absPos(id)
  local px, py = 0, 0
  local parent = data.parent and WGA.db.auras[data.parent]
  if parent and parent.regionType == "group" then px, py = absPos(data.parent) end
  g.x, g.y = ax - px, ay - py
  local list = parent and parent.controlledChildren or WGA.db.order
  local pos
  for i, v in ipairs(list) do if v == id then pos = i break end end
  local gid = WGA.Add(g, (kind == "dynamicgroup") and L["Grupo dinámico"] or L["Grupo"], data.parent)
  WGA.MoveTo(gid, data.parent, pos)
  WGA.MoveTo(id, gid, 1)
  return gid
end

-- Todas las auras en orden: cada grupo seguido de su contenido (recursivo)
function WGA.IterateOrdered()
  local out = {}
  local function walk(list, depth)
    if depth > 20 then return end
    for _, id in ipairs(list) do
      local data = WGA.db.auras[id]
      if data then
        out[#out + 1] = id
        if WGA.IsGroup(data) then walk(data.controlledChildren, depth + 1) end
      end
    end
  end
  walk(WGA.db.order, 0)
  return out
end

-- ¿Algún grupo padre está desactivado?
function WGA.AncestorsEnabled(data)
  local guard = 0
  local p = data.parent and WGA.db.auras[data.parent]
  while p and guard < 50 do
    if not p.enabled then return false end
    p = p.parent and WGA.db.auras[p.parent]
    guard = guard + 1
  end
  return true
end

---------------------------------------------------------------------------
-- Mensajes internos (la interfaz se entera de los cambios)
---------------------------------------------------------------------------
local listeners = {}
function WGA.On(msg, fn)
  listeners[msg] = listeners[msg] or {}
  table.insert(listeners[msg], fn)
end
function WGA.Fire(msg, ...)
  if not listeners[msg] then return end
  for _, fn in ipairs(listeners[msg]) do fn(...) end
end

---------------------------------------------------------------------------
-- Eventos del juego, multiplexados
---------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame", "WGAurasEvents", UIParent)
WGA.eventFrame = eventFrame
local handlers = {}
function WGA.RegisterEvent(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    C.SafeRegisterEvent(eventFrame, event)
  end
  table.insert(handlers[event], fn)
end

-- Un error en un oyente se avisa, pero los demás siguen recibiendo el evento
local function call(fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then
    local h = geterrorhandler and geterrorhandler()
    if h then h(err) else WGA.Print(tostring(err)) end
  end
end

eventFrame:SetScript("OnEvent", function(self, event, ...)
  event = event or _G.event -- 2.4.3
  local list = handlers[event]
  if not list then return end
  if select("#", ...) == 0 and _G.arg1 ~= nil then
    -- 2.4.3 puede entregar los argumentos solo como globales
    for _, fn in ipairs(list) do call(fn, event, _G.arg1, _G.arg2, _G.arg3, _G.arg4, _G.arg5, _G.arg6, _G.arg7, _G.arg8, _G.arg9, _G.arg10, _G.arg11, _G.arg12, _G.arg13, _G.arg14, _G.arg15, _G.arg16, _G.arg17, _G.arg18, _G.arg19, _G.arg20) end
    return
  end
  for _, fn in ipairs(list) do call(fn, event, ...) end
end)

WGA.RegisterEvent("ADDON_LOADED", function(_, name)
  if name == WGA.name then initDB() end
end)

WGA.RegisterEvent("PLAYER_LOGIN", function()
  if not WGA.db then initDB() end
  local _, class = UnitClass("player")
  WGA.playerClass = class
  WGA.playerName = UnitName("player")
  WGA.loginTime = GetTime()
  if WGA.media and WGA.media.Collect then WGA.media.Collect() end
  WGA.CreateMinimapButton()
  WGA.Start()
  WGA.Print(WGA.title .. " " .. WGA.version .. " " .. L["cargado. Escribe /wga para abrir las opciones."])
end)

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
SLASH_WGAURAS1 = "/wga"
SLASH_WGAURAS2 = "/wgauras"
SlashCmdList["WGAURAS"] = function(msg)
  msg = string.lower(C.trim(msg or ""))
  if msg == "lock" or msg == "bloquear" then
    WGA.SetUnlocked(false)
  elseif msg == "unlock" or msg == "desbloquear" then
    WGA.SetUnlocked(true)
  elseif msg == "grid" or msg == "cuadricula" or msg == "cuadrícula" then
    WGA.ToggleGrid()
  elseif string.sub(msg, 1, 5) == "crea " or string.sub(msg, 1, 6) == "crear " then
    local id, err = WGA.AssistantCreate(string.match(msg, "^%a+%s+(.+)$"))
    WGA.Print(id and string.format(L["Creada: %s"], id) or err)
  elseif WGA.UI and WGA.UI.ShowAssistant and (msg == "asistente" or msg == "paquetes" or msg == "doctor" or msg == "ensayo" or msg == "grabador"
      or msg == "biblioteca" or msg == "disposiciones" or msg == "perfiles" or msg == "avisos") then
    local map = { asistente = "ShowAssistant", paquetes = "ShowLauncher", doctor = "ShowDoctor", ensayo = "ShowRehearsals", grabador = "ShowFight",
      biblioteca = "ShowLibrary", disposiciones = "ShowLayouts", perfiles = "ShowProfiles", avisos = "ShowBossEvents" }
    WGA.UI[map[msg]]()
  elseif msg == "transmision" or msg == "transmisión" or msg == "streamer" then
    WGA.SetStreamerMode(not WGA.StreamerMode())
  elseif msg == "imanes" then
    WGA.db.magnets = WGA.db.magnets == false
    WGA.Print(WGA.db.magnets and L["Imanes encendidos."] or L["Imanes apagados."])
  elseif string.sub(msg, 1, 6) == "idioma" or string.sub(msg, 1, 8) == "language" then
    local lang = string.match(msg, "%s(%a%a)$")
    if lang == "es" or (lang and WGA.Locales[lang]) then
      WGA.db.locale = lang
      WGA.lang = lang
      WGA.Print(lang == "en" and "Language set to English. Type /reload to update every window." or "Idioma: español. Escribe /reload para actualizar todas las ventanas.")
    else
      WGA.Print(L["Uso: /wga idioma es o /wga idioma en"])
    end
  elseif msg == "perfil" or msg == "profile" then
    WGA.ToggleProfile()
  elseif string.sub(msg, 1, 6) == "enlace" or string.sub(msg, 1, 4) == "link" then
    local name = C.trim(string.match(msg, "^%S+%s+(.+)$") or "")
    for id in pairs(WGA.db.auras) do if string.lower(id) == name then WGA.LinkToChat(id) break end end
  elseif msg == "minimap" or msg == "minimapa" then
    WGA.db.minimap.hide = not WGA.db.minimap.hide
    WGA.UpdateMinimapButton()
  elseif msg == "reset" then
    if WGAurasConfig then WGAurasConfig:ClearAllPoints(); WGAurasConfig:SetPoint("CENTER", UIParent, "CENTER") end
  elseif msg == "help" or msg == "ayuda" or msg == "?" then
    WGA.Print(L["Comandos: /wga (opciones), /wga unlock, /wga lock, /wga grid, /wga perfil, /wga minimap, /wga reset"])
    WGA.Print(L["Novedades: /wga crea <frase>, /wga asistente, /wga avisos, /wga ensayo, /wga grabador, /wga doctor, /wga biblioteca, /wga disposiciones, /wga perfiles, /wga paquetes, /wga transmision, /wga imanes, /wga idioma es|en"])
  else
    WGA.ToggleOptions()
  end
end

function WGA.SetUnlocked(on)
  WGA.unlocked = on and true or false
  WGA.ReloadAll()
  WGA.Print(WGA.unlocked and L["Auras desbloqueadas: arrástralas para moverlas. /wga lock para terminar."] or L["Auras bloqueadas."])
  WGA.Fire("LOCK")
end

---------------------------------------------------------------------------
-- Cuadrícula de ayuda para alinear auras (/wga grid)
local gridFrame
function WGA.ToggleGrid(size)
  if gridFrame and gridFrame:IsShown() and not size then gridFrame:Hide() return end
  size = tonumber(size) or 32
  if not gridFrame then
    gridFrame = CreateFrame("Frame", nil, UIParent)
    gridFrame:SetAllPoints(UIParent)
    gridFrame:SetFrameStrata("BACKGROUND")
    gridFrame.lines = {}
  end
  for _, t in ipairs(gridFrame.lines) do t:Hide() end
  local w, h = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
  local n = 0
  local function line(vertical, offset, center)
    n = n + 1
    local t = gridFrame.lines[n]
    if not t then t = gridFrame:CreateTexture(nil, "BACKGROUND"); gridFrame.lines[n] = t end
    C.SetColorTexture(t, center and 1 or 0, center and 0.2 or 0, center and 0.2 or 0, center and 0.7 or 0.45)
    t:ClearAllPoints()
    if vertical then t:SetWidth(1); t:SetHeight(h); t:SetPoint("TOP", gridFrame, "TOP", offset, 0)
    else t:SetHeight(1); t:SetWidth(w); t:SetPoint("LEFT", gridFrame, "LEFT", 0, offset) end
    t:Show()
  end
  for x = 0, w / 2, size do line(true, x, x == 0); if x > 0 then line(true, -x) end end
  for y = 0, h / 2, size do line(false, y, y == 0); if y > 0 then line(false, -y) end end
  gridFrame:Show()
end

-- Botón del minimapa (propio, sin librerías)
---------------------------------------------------------------------------
local minimapButton
local function placeMinimapButton()
  local angle = math.rad(WGA.db.minimap.angle or 200)
  minimapButton:ClearAllPoints()
  minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * 80, math.sin(angle) * 80)
end

function WGA.UpdateMinimapButton()
  if not minimapButton then return end
  if WGA.db.minimap.hide then minimapButton:Hide() else minimapButton:Show(); placeMinimapButton() end
end

function WGA.CreateMinimapButton()
  if minimapButton or not Minimap then return end
  local b = CreateFrame("Button", "WGAurasMinimapButton", Minimap)
  minimapButton = b
  b:SetWidth(31); b:SetHeight(31)
  b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = b:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture(WGA.EMBLEM)
  icon:SetWidth(21); icon:SetHeight(21)
  icon:SetPoint("TOPLEFT", 6, -5)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetWidth(53); border:SetHeight(53)
  border:SetPoint("TOPLEFT")
  b:SetScript("OnClick", function(self, button)
    button = button or arg1
    if button == "RightButton" then WGA.SetUnlocked(not WGA.unlocked) else WGA.ToggleOptions() end
  end)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local px, py = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      local deg = math.deg(math.atan2(py / scale - my, px / scale - mx))
      if deg < 0 then deg = deg + 360 end
      WGA.db.minimap.angle = deg
      placeMinimapButton()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(WGA.title .. " " .. WGA.version)
    GameTooltip:AddLine(L["Clic izquierdo: opciones"], 1, 1, 1)
    GameTooltip:AddLine(L["Clic derecho: bloquear o desbloquear auras"], 1, 1, 1)
    GameTooltip:AddLine(L["Arrastrar: mover este botón"], 1, 1, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  WGA.UpdateMinimapButton()
end

---------------------------------------------------------------------------
-- Medios: fuentes, texturas de barra y sonidos (más los de LibSharedMedia si
-- otro addon la carga; se usa solo si existe)
---------------------------------------------------------------------------
local media = {
  font = {
    { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" }, { "Fonts\\ARIALN.TTF", "Arial Narrow" },
    { "Fonts\\skurri.ttf", "Skurri" }, { "Fonts\\MORPHEUS.ttf", "Morpheus" },
  },
  statusbar = {
    { "Interface\\TargetingFrame\\UI-StatusBar", "Blizzard" },
    { "Interface\\ChatFrame\\ChatFrameBackground", L["Plana"] },
    { "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", L["Banda"] },
    { "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar", L["Habilidades"] },
    { "Interface\\Buttons\\WHITE8X8", L["Blanca"] },
    { "Interface\\Tooltips\\UI-Tooltip-Background", L["Ventana de ayuda"] },
    { "Interface\\DialogFrame\\UI-DialogBox-Background", L["Diálogo"] },
  },
  sound = {
    { "", L["Ninguno"] },
    { "Sound\\Interface\\RaidWarning.wav", L["Alerta de banda"] },
    { "Sound\\Interface\\AlarmClockWarning3.wav", L["Despertador"] },
    { "Sound\\Doodad\\BellTollAlliance.wav", L["Campana"] },
    { "Sound\\Interface\\MapPing.wav", L["Señal de mapa"] },
    { "Sound\\Interface\\iQuestComplete.wav", L["Misión completa"] },
    { "Sound\\Interface\\LevelUp.wav", L["Subir de nivel"] },
    { "Sound\\Interface\\PickUp\\PutDownRing.wav", L["Anillo"] },
    { "Sound\\Interface\\AlarmClockWarning1.wav", L["Despertador 1"] },
    { "Sound\\Interface\\AlarmClockWarning2.wav", L["Despertador 2"] },
    { "Sound\\Doodad\\BellTollHorde.wav", L["Campana de la Horda"] },
    { "Sound\\Interface\\igQuestFailed.wav", L["Misión fallida"] },
    { "Sound\\Interface\\ReadyCheck.wav", L["Comprobación de banda"] },
    { "Sound\\Interface\\iPlayerInviteA.wav", L["Invitación"] },
    { "Sound\\Interface\\AuctionWindowOpen.wav", L["Subasta"] },
    { "Sound\\Spells\\ShaysBell.wav", L["Campanilla"] },
    { "Sound\\Interface\\iCreateCharacterA.wav", L["Brillo mágico"] },
    { "Sound\\Interface\\iAbilitiesTurnPageA.wav", L["Página"] },
    { "Sound\\Interface\\MagicClick.wav", L["Clic mágico"] },
    { "Sound\\Interface\\Glyph_MajorCreate.wav", L["Glifo (3.x+)"] },
  },
  texture = {
    { "Interface\\AddOns\\WGAuras\\Media\\logo", L["Logo Comunidad Wargames"] },
    { "Interface\\AddOns\\WGAuras\\Media\\emblem", L["Emblema Wargames"] },
    { "Interface\\Buttons\\UI-ActionButton-Border", L["Borde brillante"] },
    { "Interface\\ChatFrame\\ChatFrameBackground", L["Cuadrado liso"] },
    { "Interface\\Cooldown\\star4", L["Estrella"] },
    { "Interface\\Cooldown\\ping4", L["Pulso"] },
    { "Interface\\Spellbook\\UI-Spellbook-SpellBackground", L["Fondo de hechizo"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcons", L["Marcas de banda"] },
    { "Interface\\Icons\\INV_Misc_QuestionMark", L["Interrogación"] },
    { "Interface\\Buttons\\WHITE8X8", L["Blanco"] },
    { "Interface\\Buttons\\UI-Quickslot2", L["Ranura"] },
    { "Interface\\Buttons\\CheckButtonHilight", L["Resaltado"] },
    { "Interface\\FullScreenTextures\\LowHealth", L["Borde rojo de pantalla"] },
    { "Interface\\FullScreenTextures\\OutOfControl", L["Borde de pérdida de control"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", L["Estrella de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_2", L["Círculo de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_3", L["Diamante de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4", L["Triángulo de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5", L["Luna de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6", L["Cuadrado de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7", L["Cruz de banda"] },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", L["Calavera de banda"] },
    { "Interface\\Minimap\\MiniMap-TrackingBorder", L["Anillo del minimapa"] },
    { "Interface\\RaidFrame\\ReadyCheck-Ready", L["Listo"] },
    { "Interface\\RaidFrame\\ReadyCheck-NotReady", L["No listo"] },
    { "Interface\\Tooltips\\UI-Tooltip-Background", L["Fondo de ayuda"] },
  },
}
WGA.media = media
if C.major >= 3 then
  -- alertas de hechizo (3.1 en adelante)
  for _, e in ipairs({ { "Art_of_War", L["Alerta: arte de la guerra"] }, { "Hot_Streak", L["Alerta: racha caliente"] },
    { "Eclipse_Sun", L["Alerta: eclipse solar"] }, { "Eclipse_Moon", L["Alerta: eclipse lunar"] } }) do
    table.insert(media.texture, 1, { "Textures\\SpellActivationOverlays\\" .. e[1], e[2] })
  end
end
function media.Collect()
  if not LibStub then return end
  local ok, LSM = pcall(LibStub, "LibSharedMedia-3.0", true)
  if not ok or not LSM then return end
  local map = { font = "font", statusbar = "statusbar", sound = "sound" }
  for kind, lsmKind in pairs(map) do
    local known = {}
    for _, e in ipairs(media[kind]) do known[e[1]] = true end
    local ok2, list = pcall(LSM.HashTable, LSM, lsmKind)
    if ok2 and type(list) == "table" then
      for name, path in pairs(list) do
        if type(path) == "string" and not known[path] then
          media[kind][#media[kind] + 1] = { path, name }
          known[path] = true
        end
      end
    end
  end
end
