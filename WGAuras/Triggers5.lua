-- WarGames Auras - varias unidades y filtros para todos los activadores de unidad,
-- filtros del registro de combate, activadores que miran a otros y carga ampliada
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local T = WGA.TriggerTypes
local D = WGA.triggerDefaults

---------------------------------------------------------------------------
-- Valores por defecto añadidos
---------------------------------------------------------------------------
local function add(ty, t) for k, v in pairs(t) do if D[ty][k] == nil then D[ty][k] = v end end end
local FILTERS = { multi = "clone", countOp = ">=", count = 1, inRange = false, includePets = false,
  filterRole = "any", filterClass = "", filterNpc = "", filterHostility = "any", filterName = "", filterMark = 0, filterPlayer = "any",
  ignoreDead = false, ignoreDisconnected = false, ignoreSelf = false }
WGA.UNIT_FILTER_TYPES = { health = true, power = true, cast = true, threat = true, unitinfo = true, range = true }
for ty in pairs(WGA.UNIT_FILTER_TYPES) do add(ty, FILTERS) end
add("aura", { includePets = false, filterName = "", filterMark = 0, filterPlayer = "any", ignoreNames = "", pick = "first",
  useTotal = false, totalOp = ">=", total = 10, useMatches = false, matchesOp = ">=", matches = 1, listAffected = false,
  anyAura = false, missingIfNoUnit = true })
add("cooldown", { useCharges = false, chargesOp = ">=", charges = 1, useRemaining = false, remainingOp = "<=", remaining = 5 })
add("cast", { show = "present", useRemaining = false, remainingOp = "<=", remaining = 1, onMe = false })
add("combatlog", { sourceNpc = "", destNpc = "", sourceType = "any", destType = "any", missType = "", extraSpells = "", sourceGuid = "" })
add("custom", { check = "update", overlayCode = "" })

---------------------------------------------------------------------------
-- Un activador de unidad sobre "banda", "jefes", "placas"...: se evalúa cada
-- unidad que pasa los filtros y se devuelve una copia por unidad
---------------------------------------------------------------------------
local MULTI = { group = true, party = true, raid = true, boss = true, arena = true, nameplate = true }
WGA.MULTI_UNITS = MULTI
local views = setmetatable({}, { __mode = "k" })
local function viewOf(tr)
  local v = views[tr]
  if not v then v = setmetatable({}, { __index = tr }); views[tr] = v end
  return v
end
local units = {}
local function overUnits(base)
  return function(tr, now, id, index)
    if not MULTI[tr.unit] then
      if UnitExists(tr.unit) and not WGA.UnitPassesFilters(tr, tr.unit) then return false end
      return base(tr, now, id, index)
    end
    local view = viewOf(tr)
    local clones, seen = {}, 0
    for _, u in ipairs(WGA.UnitsFor(tr.unit, units, tr.includePets)) do
      if UnitExists(u) and not (tr.inRange and u ~= "player" and not C.UnitInRange(u)) and WGA.UnitPassesFilters(tr, u) then
        seen = seen + 1
        view.unit = u
        local ok, st = base(view, now, id, index)
        if ok and st then
          st.cloneKey, st.unit, st.unitName, st.unitClass = u, u, UnitName(u), select(2, UnitClass(u))
          clones[#clones + 1] = st
        end
      end
    end
    local n = #clones
    if tr.multi == "count" then
      local st = clones[1] or { name = "", stacks = 0 }
      st.stacks, st.matchCount, st.unitsTotal, st.cloneKey = n, n, seen, nil
      return WGA.Compare(n, tr.countOp, tr.count), st
    end
    if n == 0 then return false end
    for i = 1, n do clones[i].matchCount, clones[i].unitsTotal = n, seen end
    if tr.multi == "first" then return true, clones[1] end
    return true, clones[1], clones
  end
end
for ty in pairs(WGA.UNIT_FILTER_TYPES) do T[ty] = overUnits(T[ty]) end

-- Quién necesita revisión periódica: unidades sin eventos fiables en el juego
local NO_EVENTS = { targettarget = true, focustarget = true, pettarget = true, mouseover = true, boss = true, nameplate = true, arena = true }
function WGA.UnitNeedsPoll(unit)
  if not unit then return false end
  return NO_EVENTS[unit] or string.find(unit, "^boss%d") ~= nil or string.find(unit, "^arena%d") ~= nil or string.find(unit, "%dtarget$") ~= nil
end

---------------------------------------------------------------------------
-- Registro de combate: PNJ, tipo de unidad, fallo y hechizo cortado o disipado
---------------------------------------------------------------------------
local function npcFromGuid(guid)
  if type(guid) ~= "string" then return nil end
  local id = string.match(guid, "^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)")
  if id then return tonumber(id) end
  if string.sub(guid, 1, 2) == "0x" then return tonumber(string.sub(guid, 9, 12), 16) end
  return nil
end
WGA.NpcFromGuid = npcFromGuid
local function listHas(text, value)
  for _, p in ipairs(C.split(text, ",")) do if tonumber(p) == value then return true end end
  return false
end
local function flag(flags, bit0) return math.floor((tonumber(flags) or 0) / bit0) % 2 == 1 end
local KIND = {
  any = function() return true end,
  player = function(f) return flag(f, 0x400) end,
  npc = function(f) return flag(f, 0x800) end,
  pet = function(f) return flag(f, 0x1000) or flag(f, 0x2000) end,
  friendly = function(f) return flag(f, 0x10) end,
  neutral = function(f) return flag(f, 0x20) end,
  hostile = function(f) return flag(f, 0x40) end,
  outsider = function(f) return flag(f, 0x8) end,
}
function WGA.CombatLogExtra(tr, e)
  if tr.sourceNpc and tr.sourceNpc ~= "" and not listHas(tr.sourceNpc, npcFromGuid(e.sourceGUID)) then return false end
  if tr.destNpc and tr.destNpc ~= "" and not listHas(tr.destNpc, npcFromGuid(e.destGUID)) then return false end
  if not (KIND[tr.sourceType or "any"] or KIND.any)(e.sourceFlags) then return false end
  if not (KIND[tr.destType or "any"] or KIND.any)(e.destFlags) then return false end
  if tr.missType and tr.missType ~= "" and not string.find("," .. string.gsub(string.upper(tr.missType), "%s", "") .. ",", "," .. tostring(e.missType) .. ",", 1, true) then return false end
  if tr.extraSpells and tr.extraSpells ~= "" and not WGA.MatchName(WGA.ParseList(tr.extraSpells), e.extraSpellName, e.extraSpellId) then return false end
  return true
end

---------------------------------------------------------------------------
-- TRIGGER:n en un activador de Lua: se ejecuta cuando cambia el activador n
---------------------------------------------------------------------------
local function signature(r)
  local parts = { r.active and "1" or "0" }
  for _, s in ipairs(r.active and (r.clones or { r.state }) or {}) do
    parts[#parts + 1] = table.concat({ tostring(s.cloneKey), tostring(s.name), tostring(s.stacks), tostring(s.expires), tostring(s.value) }, ":")
  end
  return table.concat(parts, "|")
end
function WGA.NotifyWatchers(id, index, tr, results, now)
  if tr.type ~= "custom" or not string.find(tr.events or "", "TRIGGER:", 1, true) then return end
  local rt = WGA.TriggerRuntime(id, index)
  rt.watch = rt.watch or {}
  for _, e in ipairs(WGA.ParseEvents(tr.events)) do
    if e[1] == "TRIGGER" then
      for _, p in ipairs(e[2]) do
        local n = tonumber(p)
        local r = n and n ~= index and results[n]
        if r then
          local sig = signature(r)
          if rt.watch[n] ~= sig then
            rt.watch[n] = sig
            local states = {}
            for _, s in ipairs(r.active and (r.clones or { r.state }) or {}) do states[s.cloneKey or ""] = s end
            WGA.RunCustomTrigger(id, index, tr, now, "TRIGGER", n, states)
          end
        end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Carga: varios valores a la vez y condiciones nuevas
---------------------------------------------------------------------------
local loadDefaults = WGA.defaults.common.load
for _, k in ipairs({ "instances", "sizes", "difficulties", "roles", "groups" }) do loadDefaults[k] = {} end
for k, v in pairs({ subzones = "", itemNotEquipped = "", spellNotKnown = "", guild = "", realm = "", alive = "any", pvp = "any",
  inEncounter = "any", resting = "any", groupSizeOp = "=" }) do loadDefaults[k] = v end

-- Los ajustes de un solo valor de la 4.x pasan a los de varios
local OLD = { instance = "instances", role = "roles", group = "groups", difficulty = "difficulties" }
local baseNormalize = WGA.Normalize
function WGA.Normalize(data)
  baseNormalize(data)
  local l = data.load
  for old, new in pairs(OLD) do
    if type(l[new]) ~= "table" then l[new] = {} end
    if l[old] and l[old] ~= "any" then l[new][l[old]] = true; l[old] = "any" end
  end
  if type(l.sizes) ~= "table" then l.sizes = {} end
  return data
end

local HEROIC = { heroic = true, ["10h"] = true, ["25h"] = true }
local NORMAL = { normal = true, ["10"] = true, ["25"] = true }
function WGA.DifficultyMatches(set, cur)
  if set[cur] then return true end
  return (set.heroic and HEROIC[cur]) or (set.normal and NORMAL[cur]) or false
end
local function yes(setting, value)
  if setting == "yes" then return value and true or false end
  if setting == "no" then return not value end
  return true
end
local function inText(text, value)
  value = string.lower(tostring(value or ""))
  for _, p in ipairs(C.split(string.lower(text), ",")) do if p == value then return true end end
  return false
end
local function knows(spell)
  local key = tonumber(spell) or spell
  if IsSpellKnown and tonumber(key) and IsSpellKnown(key) then return true end
  return GetSpellInfo(key) ~= nil and C.SpellCooldown(key) ~= nil
end
WGA.KnowsSpell = knows

-- Devuelve true, o false y la clave de lo que falla (la usa «¿Por qué no se ve?»)
function WGA.PassesLoadExtra(l)
  if next(l.instances) then
    local inside, kind = IsInInstance()
    if not l.instances[inside and kind or "none"] then return false, "instances" end
  end
  if next(l.groups) and not l.groups[(C.GroupInfo())] then return false, "groups" end
  if next(l.roles) and not l.roles[C.UnitRole("player")] then return false, "roles" end
  if next(l.sizes) and not l.sizes[C.InstanceSize()] then return false, "sizes" end
  if next(l.difficulties) and not WGA.DifficultyMatches(l.difficulties, C.Difficulty()) then return false, "difficulties" end
  if l.subzones ~= "" and not inText(l.subzones, GetSubZoneText and GetSubZoneText() or "") then return false, "subzones" end
  if l.itemNotEquipped ~= "" and IsEquippedItem then
    for _, it in ipairs(C.split(l.itemNotEquipped, ",")) do if IsEquippedItem(tonumber(it) or it) then return false, "itemNotEquipped" end end
  end
  if l.spellNotKnown ~= "" then
    for _, s in ipairs(C.split(l.spellNotKnown, ",")) do if knows(s) then return false, "spellNotKnown" end end
  end
  if l.guild ~= "" and not inText(l.guild, GetGuildInfo and GetGuildInfo("player") or "") then return false, "guild" end
  if l.realm ~= "" and not inText(l.realm, GetRealmName and GetRealmName() or "") then return false, "realm" end
  if not yes(l.alive, not UnitIsDeadOrGhost("player")) then return false, "alive" end
  if not yes(l.pvp, UnitIsPVP and UnitIsPVP("player")) then return false, "pvp" end
  if not yes(l.resting, IsResting and IsResting()) then return false, "resting" end
  if not yes(l.inEncounter, WGA.InEncounter()) then return false, "inEncounter" end
  return true
end
function WGA.InEncounter()
  if WGA.CentinelaEncounter and WGA.CentinelaEncounter() then return true end
  if WGA.CurrentEncounterId and WGA.CurrentEncounterId() then return true end
  for i = 1, 4 do if UnitExists("boss" .. i) and UnitAffectingCombat("boss" .. i) then return true end end
  return false
end

local function zoneChanged() C.ZoneId(true) end
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }) do WGA.RegisterEvent(e, zoneChanged) end
for _, e in ipairs({ "ZONE_CHANGED_INDOORS", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "RAID_TARGET_UPDATE",
  "PLAYER_GUILD_UPDATE", "PLAYER_FLAGS_CHANGED", "PLAYER_DIFFICULTY_CHANGED", "UPDATE_INSTANCE_INFO" }) do
  WGA.RegisterEvent(e, function() WGA.RequestUpdate() end)
end
