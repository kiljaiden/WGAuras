-- WarGames Auras - activadores
-- Cada tipo devuelve: activo (bool), estado (tabla) y opcionalmente una lista
-- de estados para clones.
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
WGA.QUESTION_ICON = QUESTION
WGA.runtime = {}

local function runtimeFor(id, index)
  local r = WGA.runtime[id]
  if not r then r = { triggers = {}, env = {} }; WGA.runtime[id] = r end
  local t = r.triggers[index]
  if not t then t = {}; r.triggers[index] = t end
  return t, r
end
WGA.TriggerRuntime = runtimeFor

function WGA.ResetRuntime(id) WGA.runtime[id] = nil end

local function compare(a, op, b)
  a, b = tonumber(a) or 0, tonumber(b) or 0
  if op == "<" then return a < b
  elseif op == "<=" then return a <= b
  elseif op == ">" then return a > b
  elseif op == ">=" then return a >= b
  elseif op == "=" or op == "==" then return a == b
  elseif op == "~=" or op == "!=" then return a ~= b end
  return false
end
WGA.Compare = compare

---------------------------------------------------------------------------
-- Listas "nombre, 12345, otro" (con caché)
---------------------------------------------------------------------------
local parsed = {}
local function parseList(text)
  text = text or ""
  local p = parsed[text]
  if p then return p end
  p = {}
  for _, entry in ipairs(C.split(text, ",")) do
    local id = tonumber(entry)
    local anyRank = string.match(entry, "^~(%d+)$")   -- ~12345: el nombre de ese hechizo, sin importar el rango
    if anyRank then p[#p + 1] = { nameId = tonumber(anyRank), name = string.lower(GetSpellInfo(tonumber(anyRank)) or "?" .. anyRank) }
    elseif id then p[#p + 1] = { id = id } else p[#p + 1] = { name = string.lower(entry) } end
  end
  parsed[text] = p
  return p
end
WGA.ParseList = parseList

local function matchName(list, name, spellId, mode)
  if not name then return false end
  local lname = string.lower(name)
  for _, e in ipairs(list) do
    if e.id then
      if spellId then
        if spellId == e.id then return true end
      else
        local n = GetSpellInfo(e.id)
        if n and n == name then return true end
      end
    elseif mode == "contains" then
      if string.find(lname, e.name, 1, true) then return true end
    elseif mode == "pattern" then
      local ok, r = pcall(string.find, lname, e.name)
      if ok and r then return true end
    elseif e.name == lname then
      return true
    end
  end
  return false
end
WGA.MatchName = matchName

local function listIcon(list)
  for _, e in ipairs(list) do
    local icon = C.SpellIcon(e.id or e.nameId or e.name)
    if icon then return icon end
  end
  return QUESTION
end
local function listName(list)
  for _, e in ipairs(list) do
    if e.id then local n = GetSpellInfo(e.id); if n then return n end
    elseif e.name then return e.name end
  end
  return ""
end

---------------------------------------------------------------------------
-- Caché de auras por unidad
---------------------------------------------------------------------------
local auraCache, auraCacheTime = {}, {}
function WGA.InvalidateAuraCache(unit)
  if unit then auraCache[unit] = nil else C.wipe(auraCache); C.wipe(auraCacheTime) end
end

local getAuras
function getAuras(unit, harmful, now)
  local byUnit = auraCache[unit]
  if not byUnit or now - (auraCacheTime[unit] or 0) > 0.5 then
    byUnit = {}
    auraCache[unit] = byUnit
    auraCacheTime[unit] = now
  end
  if harmful == "both" then
    local both = byUnit.x
    if not both then
      both = {}
      for _, a in ipairs(getAuras(unit, false, now)) do both[#both + 1] = a end
      for _, a in ipairs(getAuras(unit, true, now)) do both[#both + 1] = a end
      byUnit.x = both
    end
    return both
  end
  local key = harmful and "h" or "b"
  local list = byUnit[key]
  if not list then
    list = {}
    if UnitExists(unit) then
      for i = 1, 40 do
        local name, icon, count, dtype, duration, expires, caster, spellId, stealable = C.UnitAura(unit, i, harmful)
        if not name then break end
        list[#list + 1] = { name = name, icon = icon, count = count, dtype = dtype, duration = duration,
          expires = expires, caster = caster, spellId = spellId, stealable = stealable, index = i, harmful = harmful and true or false }
      end
    end
    byUnit[key] = list
  end
  return list
end

local multiUnits = {}
local unitsFor
local function petOf(u)
  if u == "player" then return "pet" end
  local kind, n = string.match(u, "^(%a+)(%d+)$")
  return (kind == "party" or kind == "raid") and (kind .. "pet" .. n) or nil
end
function unitsFor(unit, out, pets)
  if pets then
    local list = unitsFor(unit, out)
    for i = 1, #list do local p = petOf(list[i]); if p then list[#list + 1] = p end end
    return list
  end
  out = C.wipe(out or {})
  if unit == "group" then return C.GroupUnits(out)
  elseif unit == "party" then
    out[1] = "player"
    local kind, n = C.GroupInfo()
    if kind == "party" then for i = 1, n do out[#out + 1] = "party" .. i end end
    if kind == "raid" then for i = 1, 4 do out[#out + 1] = "party" .. i end end
    return out
  elseif unit == "raid" then
    local kind, n = C.GroupInfo()
    if kind == "raid" then for i = 1, n do out[#out + 1] = "raid" .. i end end
    return out
  elseif unit == "boss" then for i = 1, 5 do out[#out + 1] = "boss" .. i end return out
  elseif unit == "arena" then for i = 1, 5 do out[#out + 1] = "arena" .. i end return out
  elseif unit == "nameplate" then return C.NameplateUnits(out) end
  out[1] = unit
  return out
end
WGA.UnitsFor = unitsFor

-- Filtros de unidad para grupos, jefes, arena y placas
local function npcIdOf(unit)
  local guid = UnitGUID(unit)
  if not guid then return nil end
  local id = string.match(guid, "^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)") -- 6.0+
  if id then return tonumber(id) end
  if string.sub(guid, 1, 2) == "0x" then return tonumber(string.sub(guid, 9, 12), 16) end -- 2.4 a 5.4
  return nil
end
WGA.NpcIdOf = npcIdOf
function WGA.UnitPassesFilters(tr, u)
  if not UnitExists(u) then return true end
  if tr.ignoreSelf and UnitIsUnit and UnitIsUnit(u, "player") then return false end
  if tr.ignoreDead and UnitIsDeadOrGhost(u) then return false end
  if tr.ignoreDisconnected and UnitIsConnected and not UnitIsConnected(u) then return false end
  if tr.filterRole and tr.filterRole ~= "any" and C.UnitRole and C.UnitRole(u) ~= tr.filterRole then return false end
  if tr.filterClass and tr.filterClass ~= "" then
    local _, cls = UnitClass(u)
    local ok = false
    for _, c in ipairs(C.split(string.upper(tr.filterClass), ",")) do if c == cls then ok = true break end end
    if not ok then return false end
  end
  if tr.filterNpc and tr.filterNpc ~= "" then
    local nid = npcIdOf(u)
    local ok = false
    for _, c in ipairs(C.split(tr.filterNpc, ",")) do if tonumber(c) == nid then ok = true break end end
    if not ok then return false end
  end
  if tr.filterName and tr.filterName ~= "" and not matchName(parseList(tr.filterName), UnitName(u)) then return false end
  if tr.filterMark and tr.filterMark ~= 0 then
    local mark = GetRaidTargetIndex and GetRaidTargetIndex(u) or 0
    if tr.filterMark == -1 then if mark == 0 then return false end elseif mark ~= tr.filterMark then return false end
  end
  if tr.filterPlayer == "yes" and not UnitIsPlayer(u) then return false end
  if tr.filterPlayer == "no" and UnitIsPlayer(u) then return false end
  if tr.filterHostility == "hostile" and not UnitCanAttack("player", u) then return false end
  if tr.filterHostility == "friendly" and UnitCanAttack("player", u) then return false end
  return true
end

WGA.GetAuras = getAuras
WGA.ParseAuraList = function(names) return parseList(names) end
WGA.MatchAuraName = function(list, name, id, mode) return matchName(list, name, id, mode) end
local function isMine(caster) return caster == "player" or caster == "pet" or caster == "vehicle" end
local function findAura(trigger, unit, list, now)
  local casterMode = trigger.caster or "any"
  if trigger.own and casterMode == "any" then casterMode = "mine" end
  local ignored = trigger.ignoreNames and trigger.ignoreNames ~= "" and parseList(trigger.ignoreNames)
  local pick = trigger.pick or "first"
  local best, bestKey, total, stacks = nil, nil, 0, 0
  for _, a in ipairs(getAuras(unit, trigger.harmful, now)) do
    if (casterMode == "any" or (casterMode == "mine" and isMine(a.caster)) or (casterMode == "notmine" and not isMine(a.caster)))
      and (not trigger.stealable or a.stealable)
      and (trigger.dispel == "" or (a.dtype and a.dtype ~= "" and string.find(string.lower(trigger.dispel), string.lower(a.dtype), 1, true)))
      and (list[1].any or matchName(list, a.name, a.spellId, trigger.matchMode))
      and not (ignored and matchName(ignored, a.name, a.spellId)) then
      local ok = true
      if trigger.useStacks and not compare(a.count, trigger.stacksOp, trigger.stacks) then ok = false end
      local rem = (a.expires and a.expires > 0) and (a.expires - now) or 0
      if ok and trigger.useRemaining and not compare(rem, trigger.remainingOp, trigger.remaining) then ok = false end
      if ok and trigger.useTotal and not compare(a.duration or 0, trigger.totalOp, trigger.total) then ok = false end
      if ok then
        total, stacks = total + 1, stacks + math.max(1, a.count or 1)
        local key = 0
        if pick == "longest" then key = rem > 0 and rem or math.huge
        elseif pick == "shortest" then key = -(rem > 0 and rem or math.huge)
        elseif pick == "stacks" then key = a.count or 0 end
        if not best or key > bestKey then best, bestKey = a, key end
        if pick == "first" and not trigger.perUnitCount and not trigger.useMatches then break end
      end
    end
  end
  if trigger.useMatches and not compare(total, trigger.matchesOp, trigger.matches) then return nil, total, stacks end
  return best, total, stacks
end

---------------------------------------------------------------------------
-- Tipos de activador
---------------------------------------------------------------------------
local T = {}
WGA.TriggerTypes = T

T.aura = function(tr, now)
  local list = parseList(tr.names)
  if #list == 0 and tr.dispel == "" and not tr.stealable and not tr.anyAura then return false end
  if #list == 0 then list = { { any = true } } end
  local units = unitsFor(tr.unit, multiUnits, tr.includePets)
  local found, count, clones = nil, 0, nil
  local missingUnits
  local exists, affected, unaffected = 0, tr.listAffected and {} or nil, tr.listAffected and {} or nil
  for _, u in ipairs(units) do
    local a, perUnit, perStacks
    local valid = UnitExists(u) and not (tr.inRange and u ~= "player" and not C.UnitInRange(u)) and WGA.UnitPassesFilters(tr, u)
    if valid then
      exists = exists + 1
      a, perUnit, perStacks = findAura(tr, u, list, now)
      if affected then local l = a and affected or unaffected; l[#l + 1] = UnitName(u) or u end
    end
    if a then
      count = count + 1
      local st = { name = a.name, icon = a.icon, stacks = tr.perUnitCount and perUnit or a.count, duration = a.duration, expires = a.expires,
        unitCount = perUnit, totalStacks = perStacks,
        unit = u, unitName = UnitName(u), spellId = a.spellId, cloneKey = u, unitClass = select(2, UnitClass(u)),
        caster = a.caster, casterName = a.caster and UnitName(a.caster) or nil, stealable = a.stealable }
      if tr.tooltip then
        st.tooltip, st.tt1, st.tt2, st.tt3 = C.AuraTooltip(u, a.index, a.harmful)
      end
      found = found or st
      if (tr.multi == "clone" or tr.multi == "smart") and tr.show ~= "missing" then clones = clones or {}; clones[#clones + 1] = st end
    elseif valid then
      missingUnits = missingUnits or {}
      missingUnits[#missingUnits + 1] = u
    end
  end
  local placeholder = { name = listName(list), icon = listIcon(list), stacks = 0, duration = 0, expires = 0 }
  if tr.show == "missing" then
    if tr.multi == "clone" and missingUnits then
      clones = {}
      for _, u in ipairs(missingUnits) do
        clones[#clones + 1] = { name = UnitName(u) or u, icon = placeholder.icon, stacks = 0, duration = 0, expires = 0,
          unit = u, unitName = UnitName(u), cloneKey = u, inactive = true }
      end
      return #clones > 0, clones[1], clones
    end
    if found then return false, found end
    placeholder.inactive = true
    return true, placeholder
  end
  local function extra(st)
    st.matchCount, st.unitsTotal = count, exists
    if affected then st.affected, st.unaffected = table.concat(affected, ", "), table.concat(unaffected, ", ") end
  end
  extra(placeholder)
  if found then extra(found) end
  if clones then for _, c in ipairs(clones) do extra(c) end end
  if tr.missingIfNoUnit == false and exists == 0 then return false, placeholder end
  if tr.multi == "count" then
    local st = found or placeholder
    st.stacks = count
    return compare(count, tr.countOp, tr.count), st
  end
  if tr.multi == "smart" then
    -- grupo inteligente: un clon por unidad y el total en %mc
    if found and compare(count, tr.countOp, tr.count) then return true, found, clones end
    return false, found or placeholder
  end
  if found then return true, found, clones end
  if tr.show == "always" then placeholder.inactive = true; return true, placeholder end
  return false, placeholder
end

T.cooldown = function(tr, now)
  local spell = C.trim(tr.spell)
  if spell == "" then return false end
  local key = tonumber(spell) or spell
  local name, icon, start, duration, enabled, charges, maxCharges
  if tr.isItem then
    name, icon = C.ItemInfo(key)
    start, duration, enabled = C.ItemCooldown(key)
  else
    name, icon = C.SpellName(key), C.SpellIcon(key)
    start, duration, enabled, charges, maxCharges = C.SpellCooldown(key)
  end
  if not start then return false, { name = name or spell, icon = icon or QUESTION } end
  local gcd = tr.ignoreGCD and 1.5 or 0
  local onCD = enabled and start > 0 and duration > gcd and (start + duration) > now
  local st = { name = name or spell, icon = icon or QUESTION, stacks = charges or 0, charges = charges, maxCharges = maxCharges,
    duration = onCD and duration or 0, expires = onCD and (start + duration) or 0, oncd = onCD and true or false }
  if not tr.isItem then
    st.usable = C.IsUsableSpell(key)
    st.inRange = C.SpellInRange(key, "target")
  end
  local ready = not onCD
  if tr.checkUsable and st.usable == false then ready = false end
  if tr.checkRange and st.inRange == false then ready = false end
  if tr.useCharges and not compare(charges or 0, tr.chargesOp, tr.charges) then return false, st end
  if tr.useRemaining and not (onCD and compare(st.expires - now, tr.remainingOp, tr.remaining)) then return false, st end
  st.inactive = not ready
  if tr.show == "ready" then return ready, st
  elseif tr.show == "cooldown" then return onCD and true or false, st end
  return true, st
end

local function unitValue(tr, value, max)
  local u = tr.unit
  if not u or not UnitExists(u) then return false end
  local percent = (max and max > 0) and (value / max * 100) or 0
  local st = { name = UnitName(u) or "", unit = u, unitName = UnitName(u), value = value, max = max, percent = percent, stacks = 0 }
  return compare(tr.percent and percent or value, tr.op, tr.value), st
end

T.health = function(tr)
  local u = tr.unit
  if not UnitExists(u) then return false end
  return unitValue(tr, UnitHealth(u) or 0, UnitHealthMax(u) or 0)
end

T.power = function(tr)
  local u = tr.unit
  if not UnitExists(u) then return false end
  local pt = (tr.powerType and tr.powerType >= 0) and tr.powerType or nil
  return unitValue(tr, C.UnitPower(u, pt), C.UnitPowerMax(u, pt))
end

local statusChecks = {
  combat = function() return UnitAffectingCombat("player") end,
  nocombat = function() return not UnitAffectingCombat("player") end,
  target = function() return UnitExists("target") end,
  notarget = function() return not UnitExists("target") end,
  hostile = function() return UnitExists("target") and UnitCanAttack("player", "target") end,
  friendly = function() return UnitExists("target") and UnitIsFriend("player", "target") end,
  dead = function() return UnitIsDeadOrGhost("player") end,
  alive = function() return not UnitIsDeadOrGhost("player") end,
  resting = function() return IsResting() end,
  stealth = function() return IsStealthed() end,
  mounted = function() return C.IsMounted() end,
  vehicle = function() return C.InVehicle() end,
  pet = function() return UnitExists("pet") end,
  group = function() return C.GroupInfo() ~= "solo" end,
  raid = function() return C.GroupInfo() == "raid" end,
  swimming = function() return C.IsSwimming() end,
  flying = function() return C.IsFlying() end,
  indoors = function() return C.IsIndoors() end,
  outdoors = function() return not C.IsIndoors() end,
  pvp = function() return UnitIsPVP and UnitIsPVP("player") end,
  always = function() return true end,
}
WGA.StatusChecks = statusChecks

T.status = function(tr)
  local fn = statusChecks[tr.state] or statusChecks.always
  return fn() and true or false, { name = "", stacks = 0 }
end

T.form = function(tr)
  local current = GetShapeshiftForm and GetShapeshiftForm() or 0
  local icon, name
  if GetShapeshiftFormInfo and tr.form > 0 then icon, name = GetShapeshiftFormInfo(tr.form) end
  return current == tr.form, { name = name or "", icon = icon or QUESTION, stacks = 0 }
end

T.combatlog = function(tr, now, id, index)
  local rt = runtimeFor(id, index)
  local events = rt.events
  if not events then return false end
  local latest, active = nil, 0
  for i = #events, 1, -1 do
    local e = events[i]
    if e.expires <= now then table.remove(events, i)
    else
      active = active + 1
      latest = latest or e
    end
  end
  if not latest then return false end
  local st = { name = latest.name, icon = latest.icon, stacks = active, duration = tr.duration, expires = latest.expires,
    src = latest.source, dst = latest.dest, value = latest.amount, critical = latest.critical, spellId = latest.spellId,
    missType = latest.missType, subevent = latest.subevent, sourceGUID = latest.sourceGUID, destGUID = latest.destGUID,
    extraSpellId = latest.extraSpellId, extraSpellName = latest.extraSpellName }
  if tr.clonePerEvent then
    local clones = {}
    for _, e in ipairs(events) do
      clones[#clones + 1] = { name = e.name, icon = e.icon, stacks = 0, duration = tr.duration, expires = e.expires,
        src = e.source, dst = e.dest, value = e.amount, critical = e.critical, spellId = e.spellId, cloneKey = "e" .. tostring(e.seq),
        missType = e.missType, subevent = e.subevent, sourceGUID = e.sourceGUID, destGUID = e.destGUID,
        extraSpellId = e.extraSpellId, extraSpellName = e.extraSpellName }
    end
    return true, st, clones
  end
  return true, st
end

T.cast = function(tr, now)
  local u = tr.unit
  if not UnitExists(u) then return false end
  local name, icon, startT, endT, notInt, isChannel = C.UnitCast(u)
  if tr.show == "missing" then
    return not name, { name = UnitName(u) or "", icon = QUESTION, stacks = 0, unit = u, unitName = UnitName(u), inactive = true }
  end
  if not name then return false end
  if tr.castType == "cast" and isChannel then return false end
  if tr.castType == "channel" and not isChannel then return false end
  if tr.interruptible == "yes" and notInt then return false end
  if tr.interruptible == "no" and not notInt then return false end
  local list = parseList(tr.spells)
  if #list > 0 and not matchName(list, name, nil) then return false end
  local st = { name = name, icon = icon or QUESTION, stacks = 0, duration = endT - startT, expires = endT,
    unit = u, unitName = UnitName(u), interruptible = not notInt, channel = isChannel }
  if isChannel then st.inverse = true end
  if tr.useRemaining and not compare(endT - now, tr.remainingOp, tr.remaining) then return false, st end
  local dest = u == "player" and "target" or (u .. "target")
  if UnitExists(dest) then st.destUnit, st.dst = dest, UnitName(dest) end
  if tr.onMe and not (UnitIsUnit and UnitIsUnit(dest, "player")) then return false, st end
  return true, st
end

T.totem = function(tr)
  if not GetTotemInfo then return false end
  local first, last = 1, 4
  if tr.slot and tr.slot > 0 then first, last = tr.slot, tr.slot end
  local filter = C.trim(tr.name or "")
  for slot = first, last do
    local have, name, start, duration, icon = GetTotemInfo(slot)
    if have and name and name ~= "" and (filter == "" or string.find(string.lower(name), string.lower(filter), 1, true)) then
      return true, { name = name, icon = icon or QUESTION, stacks = 0, duration = duration or 0, expires = (start or 0) + (duration or 0) }
    end
  end
  return false
end

T.runes = function(tr, now)
  if not GetRuneCooldown then return false end
  if tr.rune and tr.rune > 0 then
    local start, duration, ready = GetRuneCooldown(tr.rune)
    if start == nil then return false end
    local onCD = not ready and start > 0
    local st = { name = string.format(L["Runa %d"], tr.rune), icon = "Interface\\PlayerFrame\\UI-PlayerFrame-Deathknight-Blood", stacks = 0,
      duration = onCD and duration or 0, expires = onCD and (start + duration) or 0, inactive = onCD }
    return true, st
  end
  local count = 0
  local want = tonumber(tr.runeType) or 0
  for i = 1, 6 do
    local _, _, ready = GetRuneCooldown(i)
    local kind = (GetRuneType and GetRuneType(i)) or 0
    if ready and (want == 0 or kind == want) then count = count + 1 end
  end
  return compare(count, tr.op, tr.value), { name = L["Runas listas"], stacks = count, value = count, max = 6 }
end

T.combo = function(tr)
  local points, max = C.ComboPoints()
  return compare(points, tr.op, tr.value), { name = L["Puntos de combo"], stacks = points, value = points, max = max, percent = max > 0 and points / max * 100 or 0 }
end

T.threat = function(tr)
  if not UnitDetailedThreatSituation then return false end
  if not UnitExists(tr.unit) then return false end
  local tanking, _, scaled = UnitDetailedThreatSituation("player", tr.unit)
  scaled = scaled or 0
  if tr.tanking and not tanking then return false end
  return compare(scaled, tr.op, tr.value), { name = UnitName(tr.unit) or "", stacks = 0, value = scaled, max = 100, percent = scaled, unit = tr.unit }
end

T.itemcount = function(tr)
  local item = C.trim(tr.item)
  if item == "" then return false end
  local key = tonumber(item) or item
  local count = GetItemCount(key, false, tr.charges) or 0
  local name, icon = C.ItemInfo(key)
  return compare(count, tr.op, tr.value), { name = name or item, icon = icon or QUESTION, stacks = count, value = count }
end

-- Distancia aproximada en metros (yardas) a una unidad: se prueban los hechizos
-- del libro con alcance conocido y las distancias de interacción del juego.
local rangeSpells, rangeSpellsTime
local function collectRangeSpells()
  rangeSpells = {}
  local i = 1
  while true do
    local name = GetSpellName and GetSpellName(i, "spell") or (GetSpellBookItemName and GetSpellBookItemName(i, "spell"))
    if not name then break end
    local info = { GetSpellInfo(name) }
    local maxR = C.major >= 4 and info[6] or info[9]
    maxR = tonumber(maxR)
    if maxR and maxR > 0 and maxR < 100 then
      local harmful = IsHarmfulSpell and IsHarmfulSpell(i, "spell")
      local helpful = IsHelpfulSpell and IsHelpfulSpell(i, "spell")
      rangeSpells[#rangeSpells + 1] = { name = name, range = maxR, harmful = harmful and true or false, helpful = helpful and true or false }
    end
    i = i + 1
    if i > 1000 then break end
  end
  table.sort(rangeSpells, function(a, b) return a.range < b.range end)
  rangeSpellsTime = GetTime()
end
WGA.RegisterEvent("SPELLS_CHANGED", function() rangeSpells = nil end)
function WGA.EstimateRange(unit)
  if not UnitExists(unit) then return nil end
  if UnitIsUnit and UnitIsUnit(unit, "player") then return 0, 0 end
  if not rangeSpells or (GetTime() - (rangeSpellsTime or 0)) > 300 then collectRangeSpells() end
  local minR, maxR = 0, nil
  local hostile = UnitCanAttack("player", unit)
  local checks = {}
  for _, sp in ipairs(rangeSpells) do
    if (hostile and sp.harmful) or (not hostile and sp.helpful) then checks[#checks + 1] = { sp.range, function() return IsSpellInRange(sp.name, unit) end } end
  end
  if CheckInteractDistance then
    checks[#checks + 1] = { 10, function() return CheckInteractDistance(unit, 3) and 1 or 0 end }
    checks[#checks + 1] = { 11, function() return CheckInteractDistance(unit, 2) and 1 or 0 end }
    checks[#checks + 1] = { 28, function() return CheckInteractDistance(unit, 4) and 1 or 0 end }
  end
  if C.UnitInRange and (string.find(unit, "^party") or string.find(unit, "^raid")) then
    checks[#checks + 1] = { 40, function() return C.UnitInRange(unit) and 1 or 0 end }
  end
  table.sort(checks, function(a, b) return a[1] < b[1] end)
  for _, c in ipairs(checks) do
    local r = c[2]()
    if r == 1 then maxR = maxR and math.min(maxR, c[1]) or c[1]
    elseif r == 0 and c[1] > minR then minR = c[1] end
  end
  if maxR and maxR < minR then maxR = minR end
  return minR, maxR
end

T.range = function(tr)
  if tr.mode == "yards" then
    local minR, maxR = WGA.EstimateRange(tr.unit)
    if not minR then return false end
    local dist = maxR or (minR + 5)
    local st = { name = UnitName(tr.unit) or "", icon = QUESTION, stacks = 0, value = dist, minRange = minR, maxRange = maxR or 0 }
    return WGA.Compare(dist, tr.op or "<=", tonumber(tr.yards) or 40), st
  end
  local spell = C.trim(tr.spell)
  if spell == "" then return false end
  local key = tonumber(spell) or spell
  local inRange = C.SpellInRange(key, tr.unit)
  if inRange == nil then return false end
  local st = { name = UnitName(tr.unit) or "", icon = C.SpellIcon(key) or QUESTION, stacks = 0, inRange = inRange }
  if tr.show == "in" then return inRange, st end
  return not inRange, st
end

---------------------------------------------------------------------------
-- Activadores de Lua propio
---------------------------------------------------------------------------
-- valores de las opciones de autor (valor guardado o el de por defecto)
-- Opciones de autor ya resueltas (valor del usuario o por defecto), con grupos
-- simples (tabla) y grupos en lista (tabla de entradas), como en WeakAuras
local function resolveLevel(opts, conf, depth)
  local cfg = {}
  for _, opt in ipairs(opts or {}) do
    if opt.key and opt.key ~= "" and opt.type ~= "header" and opt.type ~= "description" then
      local v = conf and conf[opt.key]
      if opt.type == "group" and depth < 5 then
        if opt.groupType == "array" then
          local out = {}
          for i, entry in ipairs(type(v) == "table" and v or {}) do out[i] = resolveLevel(opt.subOptions, entry, depth + 1) end
          v = out
        else
          v = resolveLevel(opt.subOptions, type(v) == "table" and v or {}, depth + 1)
        end
      else
        if v == nil then v = opt.default end
        if opt.type == "multiselect" and type(v) ~= "table" then v = {} end
        if type(v) == "table" then v = WGA.CopyTable(v) end
      end
      cfg[opt.key] = v
    end
  end
  return cfg
end
function WGA.ResolveConfig(data)
  if not data or type(data.authorOptions) ~= "table" then return {} end
  return resolveLevel(data.authorOptions, data.config, 0)
end

-- Funciones parecidas a las de WeakAuras para el código propio
local timers = {}
local timerFrame = CreateFrame("Frame")
timerFrame:Hide()
timerFrame:SetScript("OnUpdate", function()
  local now = GetTime()
  for i = #timers, 1, -1 do
    local t = timers[i]
    if t.cancelled then table.remove(timers, i)
    elseif now >= t.at then
      local ok, err = pcall(t.fn, unpack(t.args))
      if not ok then WGA.Print(tostring(err)) end
      if t.every then t.at = now + t.every else table.remove(timers, i) end
    end
  end
  if #timers == 0 then timerFrame:Hide() end
end)
local timerApi = {}
function timerApi:ScheduleTimer(fn, delay, ...)
  local t = { fn = fn, at = GetTime() + (tonumber(delay) or 0), args = { ... } }
  timers[#timers + 1] = t
  timerFrame:Show()
  return t
end
function timerApi:ScheduleRepeatingTimer(fn, every, ...)
  local t = self:ScheduleTimer(fn, every, ...)
  t.every = math.max(0.01, tonumber(every) or 1)
  return t
end
function timerApi:CancelTimer(t) if type(t) == "table" then t.cancelled = true end end
function timerApi:CancelAllTimers() for _, t in ipairs(timers) do t.cancelled = true end end
function timerApi:TimeLeft(t) return type(t) == "table" and math.max(0, t.at - GetTime()) or 0 end
WGA.Timer = timerApi

local shimCache
function WGA.ApiShim()
  if shimCache then return shimCache end
  shimCache = {
    GetData = function(x) return WGA.GetData(x) end,
    ScanEvents = function(...) WGA.ScanEvents(...) end,
    IsOptionsOpen = function() return WGA.IsOptionsOpen and WGA.IsOptionsOpen() or false end,
    GetRegion = function(x, key) local l = WGA.regionTable and WGA.regionTable[x]; return l and l[key or ""] end,
    timer = timerApi,
    IsAuraActive = function(x) local st = WGA.displayStates[x]; return st and next(st) ~= nil or false end,
    GetActiveTriggers = function(x) local st = WGA.displayStates[x]; local s1 = st and (st[""] or select(2, next(st))); return s1 and s1.triggerResults end,
    GetTriggerStateForTrigger = function(x, i) local st = WGA.displayStates[x]; local s1 = st and (st[""] or select(2, next(st))); return s1 and s1.triggerStates and s1.triggerStates[i] end,
    GetSpellCooldown = function(spell) return C.SpellCooldown(spell) end,
    GetSpellName = function(spell) return C.SpellName(spell) end,
    UnitBuff = function(unit, spell)
      for i = 1, 40 do local n, ic, c, dt, d, e, ca, sid = C.UnitAura(unit, i, false); if not n then break end
        if n == spell or sid == spell then return n, ic, c, dt, d, e, ca, sid end end
    end,
    UnitDebuff = function(unit, spell)
      for i = 1, 40 do local n, ic, c, dt, d, e, ca, sid = C.UnitAura(unit, i, true); if not n then break end
        if n == spell or sid == spell then return n, ic, c, dt, d, e, ca, sid end end
    end,
    IsClassic = function() return C.major < 3 end,
    IsWrath = function() return C.major == 3 end,
    BuildInfo = select(4, GetBuildInfo and GetBuildInfo() or 0),
    me = UnitName("player"),
    myGUID = UnitGUID and UnitGUID("player"),
    Print = function(...) WGA.Print(...) end,
    prettyPrint = function(...) WGA.Print(...) end,
    versionString = "WG Auras " .. tostring(WGA.version or ""),
    IsSpellKnown = function(spell) local id = tonumber(spell); if id and IsSpellKnown then return IsSpellKnown(id) end return GetSpellInfo(spell) ~= nil end,
    IsSpellKnownIncludingPet = function(spell) local id = tonumber(spell); if id and IsSpellKnown then return IsSpellKnown(id) or IsSpellKnown(id, true) end return GetSpellInfo(spell) ~= nil end,
    GetRange = function(unit) return WGA.EstimateRange(unit) end,
    CheckRange = function(unit, range, op) local _, maxR = WGA.EstimateRange(unit); if not maxR then return false end return WGA.Compare(maxR, op or "<=", range) end,
    ShowOverlayGlow = function(frame) if frame then WGA.GlowOn(frame, true, { type = "pulse" }) end end,
    HideOverlayGlow = function(frame) if frame then WGA.GlowOn(frame, false) end end,
    GetUnitFrame = function(unit) return WGA.UnitFrameFor and WGA.UnitFrameFor(unit) end,
    GetUnitNameplate = function(unit) return C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit) end,
    UnitExistsFixed = function(unit) return UnitExists(unit) end,
    CurrentEncounter = function() local id = WGA.CurrentEncounterId and WGA.CurrentEncounterId(); return id and { id = id } or nil end,
    InstanceType = function() local _, t = IsInInstance(); return t end,
    UnitStagger = function(unit) return UnitStagger and UnitStagger(unit) or 0 end,
    WatchNamePlates = function() end,   -- las placas ya se vigilan solas
    WatchUnitChange = function() end,
    IterateGroupMembers = function(...) return WGA.GroupIterator(...) end,
    UnitRaidRole = function(unit) return C.UnitRole and C.UnitRole(unit) end,
    GetHSVTransition = function(...) return WGA.HueBlend(...) end,
    RaidFlagToIndex = function(flags)
      for i = 0, 7 do if math.floor((tonumber(flags) or 0) / 2 ^ i) % 2 == 1 then return i + 1 end end
      return 0
    end,
    CalculatedGcdDuration = function() return 1.5 end,
    GetNumSetItemsEquipped = function(setName) local on = C.EquipmentSetActive and C.EquipmentSetActive(setName); return on and 1 or 0, 1 end,
    IsAuraLoaded = function(x) return WGA.IsLoaded and WGA.IsLoaded(x) or false end,
    ScheduleTimer = function(fn, delay, ...) return timerApi:ScheduleTimer(fn, delay, ...) end,
    CancelTimer = function(t) return timerApi:CancelTimer(t) end,
    GetAuraTooltipInfo = function(unit, index, filter) return C.AuraTooltip(unit, index, filter == "HARMFUL") end,
  }
  return shimCache
end

local function makeEnv(id)
  local _, r = runtimeFor(id, 0)
  if not r.sandbox then
    r.env.id = id
    r.env.config = WGA.ResolveConfig(WGA.GetData(id))
    r.env.log = function(...) WGA.Log(id, ...) end
    -- aura_env.region y aura_env.state se leen siempre al momento
    local data = WGA.GetData(id)
    if data then
      if type(data.saved) ~= "table" then data.saved = {} end
      r.env.saved = data.saved
    end
    setmetatable(r.env, { __index = function(_, k)
      if k == "region" then return WGA.RegionForCode(id)
      elseif k == "state" then local st = WGA.displayStates[id]; return st and (st[""] or select(2, next(st)))
      elseif k == "states" then return WGA.displayStates[id] end
    end })
    r.sandbox = WGA.NewSandbox(id, r.env)
  end
  return r.sandbox
end
WGA.MakeEnv = makeEnv

-- Compila "function(...) ... end" y devuelve la función o nil, error
local compiled = {}
function WGA.Compile(code, id, kind)
  if type(code) ~= "string" or not string.find(code, "%S") then return nil end
  local key = (id or "") .. "\0" .. (kind or "") .. "\0" .. code
  local c = compiled[key]
  if c then return c.fn, c.err end
  local chunk, err = loadstring("return " .. code, "WGA:" .. tostring(id) .. ":" .. tostring(kind))
  local fn
  if chunk then
    setfenv(chunk, makeEnv(id or "?"))
    local ok, res = pcall(chunk)
    if ok and type(res) == "function" then fn = res
    elseif ok then err = L["El código debe ser una función: function() ... end"]
    else err = res end
  end
  compiled[key] = { fn = fn, err = err }
  return fn, err
end
function WGA.ClearCompiled(id)
  if not id then C.wipe(compiled) return end
  local mine = id .. "\0"
  for k in pairs(compiled) do if string.sub(k, 1, string.len(mine)) == mine then compiled[k] = nil end end
end

function WGA.RunCode(code, id, kind, ...)
  local fn, err = WGA.Compile(code, id, kind)
  if not fn then
    if err then WGA.ReportError(id, kind, err) end
    return nil
  end
  local res = { pcall(fn, ...) }
  if not res[1] then WGA.ReportError(id, kind, res[2]) return nil end
  table.remove(res, 1)
  return unpack(res)
end

WGA.errors = {}
function WGA.ReportError(id, kind, err)
  local key = tostring(id) .. ":" .. tostring(kind)
  if WGA.errors[key] ~= tostring(err) then
    WGA.errors[key] = tostring(err)
    WGA.Print(string.format(L["Error en el código de '%s' (%s): %s"], tostring(id), tostring(kind), tostring(err)))
    WGA.Fire("ERROR", id)
  end
end

-- Métodos cómodos para los estados múltiples: allstates:Update(clave, estado),
-- :Get(clave, campo), :Remove(clave) y :RemoveAll()
local STATES = {}
STATES.__index = STATES
function STATES:Update(key, new)
  local s = rawget(self, key)
  if type(s) ~= "table" then s = {}; rawset(self, key, s) end
  for k, v in pairs(type(new) == "table" and new or {}) do s[k] = v end
  if s.show == nil then s.show = true end
  s.changed = true
  return true
end
function STATES:Replace(key, new) rawset(self, key, nil); return STATES.Update(self, key, new) end
function STATES:Get(key, field)
  local s = rawget(self, key)
  if type(s) ~= "table" then return nil end
  if field == nil then return s end
  return s[field]
end
function STATES:Remove(key)
  local s = rawget(self, key)
  if type(s) ~= "table" then return false end
  s.show, s.changed = false, true
  return true
end
function STATES:RemoveAll()
  local any = false
  for _, s in pairs(self) do if type(s) == "table" then s.show, s.changed = false, true; any = true end end
  return any
end
function WGA.NewStates() return setmetatable({}, STATES) end

local function optional(code) return type(code) == "string" and code ~= "" end
-- Modo "estado": se ejecuta cada cierto tiempo o, si lo pide, solo con sus eventos
local function runStatus(tr, rt, now, id, index, ...)
  local show, name, icon, stacks, duration, expires, value, max = WGA.RunCode(tr.code, id, "trigger" .. index, ...)
  if show and optional(tr.durationCode) then
    local d, e, static = WGA.RunCode(tr.durationCode, id, "duration" .. index)
    if static then value, max = d, e          -- valor y máximo en lugar de tiempo
    elseif type(d) == "number" then
      duration = d
      expires = (type(e) == "number" and e > 0) and e or (d > 0 and now + d) or 0
    end
  end
  if show and optional(tr.nameCode) then name = WGA.RunCode(tr.nameCode, id, "name" .. index) end
  if show and optional(tr.iconCode) then icon = WGA.RunCode(tr.iconCode, id, "icon" .. index) end
  if show and optional(tr.stacksCode) then stacks = WGA.RunCode(tr.stacksCode, id, "stacks" .. index) end
  if show then rt.show = true
  elseif optional(tr.untriggerCode) and tr.check == "event" then
    -- con código para desactivar, solo ese código lo apaga
    if rt.show and WGA.RunCode(tr.untriggerCode, id, "untrigger" .. index, ...) then rt.show = false end
    if rt.show then return end
  else rt.show = false end
  rt.state = { name = name and tostring(name) or "", icon = icon, stacks = tonumber(stacks) or 0,
    duration = tonumber(duration) or 0, expires = tonumber(expires) or 0, value = tonumber(value), max = tonumber(max) }
  if rt.state.value and rt.state.max and rt.state.max > 0 then rt.state.percent = rt.state.value / rt.state.max * 100 end
end

T.custom = function(tr, now, id, index)
  local rt = runtimeFor(id, index)
  if tr.mode == "event" then
    if rt.expires and rt.expires > 0 and rt.expires <= now then rt.active = false; rt.expires = nil end
    if not rt.active then return false end
    return true, { name = rt.name or "", icon = rt.icon, stacks = rt.stacks or 0, duration = rt.duration or 0, expires = rt.expires or 0,
      value = rt.value, max = rt.max, percent = rt.value and rt.max and rt.max > 0 and rt.value / rt.max * 100 or nil }
  end
  if tr.mode == "stateupdate" then
    local all = rt.allstates
    if not all then return false end
    local clones
    for key, s in pairs(all) do
      if type(s) == "table" then
        local static = s.progressType == "static"
        local exp = not static and tonumber(s.expirationTime) or 0
        if s.autoHide and exp > 0 and exp <= now then s.show = false end
        if not s.show then all[key] = nil
        else
          local st = { name = s.name and tostring(s.name) or "", icon = s.icon, stacks = tonumber(s.stacks) or 0,
            duration = not static and tonumber(s.duration) or 0, expires = exp, value = tonumber(s.value), max = tonumber(s.total),
            unit = s.unit, cloneKey = tostring(key), inverse = s.inverse, tooltip = s.tooltip }
          if s.paused and tonumber(s.remaining) then st.value, st.max, st.expires = tonumber(s.remaining), st.duration, 0 end
          if st.value and st.max and st.max > 0 then st.percent = st.value / st.max * 100 end
          -- variables propias del estado (para condiciones, orden y textos)
          for k, v in pairs(s) do
            if st[k] == nil and type(k) == "string" and type(v) ~= "function" then st[k] = v end
          end
          if st.unit and not st.unitName and UnitExists(st.unit) then st.unitName, st.unitClass = UnitName(st.unit), select(2, UnitClass(st.unit)) end
          clones = clones or {}
          clones[#clones + 1] = st
        end
      end
    end
    if not clones then return false end
    table.sort(clones, function(a, b)
      local ia, ib = tonumber(a.index), tonumber(b.index)
      if ia and ib and ia ~= ib then return ia < ib end
      return a.cloneKey < b.cloneKey
    end)
    return true, clones[1], clones
  end
  if tr.check ~= "event" and (not rt.last or now - rt.last >= (tonumber(tr.every) or 0.1)) then
    rt.last = now
    runStatus(tr, rt, now, id, index)
  end
  return rt.show, rt.state
end

---------------------------------------------------------------------------
-- Eventos para el Lua propio. Se admiten los filtros de WeakAuras:
--   CLEU:SPELL_CAST_SUCCESS:SPELL_HEAL   solo esos subeventos
--   UNIT_HEALTH:player:boss1:raid        solo esas unidades
--   TRIGGER:2                            cuando cambia el activador 2
--   FRAME_UPDATE                         en cada cuadro
-- Solo corren las auras cargadas.
---------------------------------------------------------------------------
local customListeners = {}  -- evento -> { { id, index, any, subs, units } }
local function unitGroup(u)
  local kind = string.match(u, "^(%a+)%d+$")
  if u == "player" or u == "pet" then return "group" end
  return kind
end
local function listens(ref, ...)
  if ref.any then return true end
  if ref.subs then local _, sub = ...; return sub and ref.subs[sub] or false end
  local u = ...
  if type(u) ~= "string" then return false end
  if ref.units[u] then return true end
  local g = unitGroup(u)
  if not g then return false end
  return ref.units[g] or ((g == "party" or g == "raid") and ref.units.group) or false
end

-- Ejecuta un activador de Lua con un evento; devuelve true si algo pudo cambiar
local function runCustom(id, index, tr, now, event, ...)
  local rt = runtimeFor(id, index)
  if tr.mode == "stateupdate" then
    rt.allstates = rt.allstates or WGA.NewStates()
    return WGA.RunCode(tr.code, id, "trigger" .. index, rt.allstates, event, ...) and true or false
  elseif tr.mode == "event" then
    if WGA.RunCode(tr.code, id, "trigger" .. index, event, ...) then
      rt.active, rt.value, rt.max = true, nil, nil
      rt.name = optional(tr.nameCode) and WGA.RunCode(tr.nameCode, id, "name" .. index) or nil
      rt.icon = optional(tr.iconCode) and WGA.RunCode(tr.iconCode, id, "icon" .. index) or nil
      rt.stacks = optional(tr.stacksCode) and tonumber(WGA.RunCode(tr.stacksCode, id, "stacks" .. index)) or nil
      local d = tonumber(tr.duration) or 0
      rt.expires = nil
      if optional(tr.durationCode) then
        local dd, ee, static = WGA.RunCode(tr.durationCode, id, "duration" .. index)
        if static then rt.value, rt.max = tonumber(dd), tonumber(ee)
        else
          if tonumber(dd) then d = tonumber(dd) end
          if tonumber(ee) then rt.expires = tonumber(ee) end
        end
      end
      rt.duration = d
      if not rt.expires or rt.expires <= now then rt.expires = d > 0 and now + d or 0 end
      return true
    elseif rt.active and optional(tr.untriggerCode) and WGA.RunCode(tr.untriggerCode, id, "untrigger" .. index, event, ...) then
      rt.active = false; rt.expires = nil
      return true
    end
    return false
  end
  local was = rt.show
  runStatus(tr, rt, now, id, index, event, ...)
  return was or rt.show or false
end
WGA.RunCustomTrigger = runCustom

local function dispatchCustom(event, ...)
  local list = customListeners[event]
  if not list then return end
  local now = GetTime()
  local changed = false
  for i = 1, #list do
    local ref = list[i]
    if WGA.IsLoaded(ref.id) and listens(ref, ...) then
      local data = WGA.GetData(ref.id)
      local tr = data and data.triggers[ref.index]
      if tr and tr.type == "custom" and runCustom(ref.id, ref.index, tr, now, event, ...) then changed = true end
      if event ~= "FRAME_UPDATE" then changed = true end
    end
  end
  if changed then WGA.RequestUpdate("custom") end
end
function WGA.HasListeners(event) return customListeners[event] ~= nil end

-- Al cargarse el aura, sus activadores de Lua reciben "STATUS" una vez
function WGA.StartCustom(id, data)
  local now = GetTime()
  for i = 1, #data.triggers do
    local tr = data.triggers[i]
    if tr.type == "custom" and (tr.mode == "stateupdate" or (tr.mode == "status" and tr.check == "event")
      or (tr.mode == "event" and string.find(tr.events or "", "STATUS", 1, true))) then runCustom(id, i, tr, now, "STATUS") end
  end
end

-- "A:x:y, B" -> lista de { evento, { x, y } }
function WGA.ParseEvents(text)
  local out = {}
  for token in string.gmatch(text or "", "[^%s,]+") do
    local ev, rest = string.match(token, "^([^:]+):?(.*)$")
    if ev then
      if ev == "CLEU" then ev = "COMBAT_LOG_EVENT_UNFILTERED" end
      local filters = {}
      for p in string.gmatch(rest, "[^:]+") do filters[#filters + 1] = p end
      out[#out + 1] = { ev, filters }
    end
  end
  return out
end

local registeredGameEvents = {}
function WGA.RebuildCustomEvents()
  C.wipe(customListeners)
  if not WGA.db then return end
  for id, data in pairs(WGA.db.auras) do
    for i, tr in ipairs(data.triggers or {}) do
      if tr.type == "custom" and (tr.mode == "event" or tr.mode == "stateupdate" or tr.check == "event") then
        local mine = {}   -- una sola entrada por activador y evento
        for _, e in ipairs(WGA.ParseEvents(tr.events)) do
          local ev, filters = e[1], e[2]
          if ev ~= "TRIGGER" then
            local ref = mine[ev]
            if not ref then
              ref = { id = id, index = i }
              mine[ev] = ref
              customListeners[ev] = customListeners[ev] or {}
              table.insert(customListeners[ev], ref)
            end
            local isLog, isUnit = ev == "COMBAT_LOG_EVENT_UNFILTERED", string.find(ev, "^UNIT_") ~= nil
            if #filters == 0 or not (isLog or isUnit) then ref.any = true
            else
              local field = isLog and "subs" or "units"
              ref[field] = ref[field] or {}
              for _, p in ipairs(filters) do ref[field][isLog and string.upper(p) or string.lower(p)] = true end
            end
            if not registeredGameEvents[ev] and ev ~= "FRAME_UPDATE" and ev ~= "STATUS" and ev ~= "OPTIONS" and string.match(ev, "^[A-Z_%d]+$") then
              registeredGameEvents[ev] = true
              WGA.RegisterEvent(ev, dispatchCustom)
            end
          end
        end
      end
    end
  end
end

function WGA.ScanEvents(event, ...) dispatchCustom(event, ...) end

---------------------------------------------------------------------------
-- Registro de combate
---------------------------------------------------------------------------
local COMBATLOG_MINE, COMBATLOG_PARTY, COMBATLOG_RAID = 1, 2, 4
local function unitMatches(filter, guid, flags, name, nameFilter)
  if filter == "any" or filter == nil then
  elseif filter == "player" then if guid ~= UnitGUID("player") then return false end
  elseif filter == "target" or filter == "focus" or filter == "pet" then if not UnitExists(filter) or guid ~= UnitGUID(filter) then return false end
  elseif filter == "group" then
    local aff = (tonumber(flags) or 0) % 8
    if aff ~= COMBATLOG_MINE and aff ~= COMBATLOG_PARTY and aff ~= COMBATLOG_RAID then return false end
  elseif filter == "hostile" then
    if math.floor((tonumber(flags) or 0) / 64) % 2 ~= 1 then return false end -- COMBATLOG_OBJECT_REACTION_HOSTILE = 0x40
  elseif filter == "none" then if guid and guid ~= "" and guid ~= "0x0000000000000000" then return false end end
  if nameFilter and nameFilter ~= "" then
    if not name or not string.find(string.lower(name), string.lower(nameFilter), 1, true) then return false end
  end
  return true
end

local clTriggers = {}   -- lista de { id, index }
function WGA.RebuildCombatLog()
  C.wipe(clTriggers)
  if not WGA.db then return end
  for id, data in pairs(WGA.db.auras) do
    if data.triggers then
      for i, tr in ipairs(data.triggers) do
        if tr.type == "combatlog" then clTriggers[#clTriggers + 1] = { id = id, index = i } end
      end
    end
  end
end

WGA.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", function(_, ...)
  if #clTriggers == 0 then return end
  local e = C.ParseCombatLog(...)
  if not e.subevent then return end
  local now = GetTime()
  local any = false
  for _, ref in ipairs(clTriggers) do
    local data = WGA.GetData(ref.id)
    local tr = data and data.triggers[ref.index]
    if tr and WGA.IsLoaded(ref.id) then
      local subs = parseList(tr.subevents)
      local okSub = #subs == 0
      for _, s in ipairs(subs) do if s.name == string.lower(e.subevent) then okSub = true break end end
      if okSub and unitMatches(tr.source, e.sourceGUID, e.sourceFlags, e.sourceName, tr.sourceName)
        and unitMatches(tr.dest, e.destGUID, e.destFlags, e.destName, tr.destName) then
        local spells = parseList(tr.spells)
        local extraOk = true
        local school = tonumber(tr.school) or 0
        if school > 0 and not (e.spellSchool and bit and bit.band and bit.band(e.spellSchool, school) > 0 or e.spellSchool == school) then extraOk = false end
        if (tonumber(tr.minAmount) or 0) > 0 and (tonumber(e.amount) or 0) < tr.minAmount then extraOk = false end
        if tr.onlyCrit and not e.critical then extraOk = false end
        if tr.onlyOverkill and not e.overkill then extraOk = false end
        if extraOk and WGA.CombatLogExtra and not WGA.CombatLogExtra(tr, e) then extraOk = false end
        if extraOk and (#spells == 0 or matchName(spells, e.spellName, e.spellId)) then
          local rt = runtimeFor(ref.id, ref.index)
          rt.events = rt.events or {}
          local icon = e.spellId and C.SpellIcon(e.spellId) or (e.spellName and C.SpellIcon(e.spellName))
          rt.seq = (rt.seq or 0) + 1
          table.insert(rt.events, { expires = now + (tonumber(tr.duration) or 5), name = e.spellName or e.subevent,
            icon = icon or QUESTION, source = e.sourceName, dest = e.destName, amount = e.amount, seq = rt.seq,
            critical = e.critical, overkill = e.overkill, spellId = e.spellId, missType = e.missType, subevent = e.subevent,
            sourceGUID = e.sourceGUID, destGUID = e.destGUID, extraSpellId = e.extraSpellId, extraSpellName = e.extraSpellName })
          if #rt.events > 50 then table.remove(rt.events, 1) end
          any = true
        end
      end
    end
  end
  if any then WGA.RequestUpdate("combatlog") end
end)

---------------------------------------------------------------------------
-- Lista de tipos para la interfaz (solo los que el cliente admite)
---------------------------------------------------------------------------
function WGA.AvailableTriggerTypes()
  local list = {
    { "aura", L["Aura (beneficio/perjuicio)"] },
    { "cooldown", L["Reutilización"] },
    { "health", L["Salud"] },
    { "power", L["Poder"] },
    { "status", L["Estado del jugador"] },
    { "form", L["Forma / actitud"] },
    { "combatlog", L["Registro de combate"] },
  }
  if C.hasCastInfo then list[#list + 1] = { "cast", L["Lanzamiento"] } end
  if C.hasTotems then list[#list + 1] = { "totem", L["Tótem"] } end
  if C.hasRunes then list[#list + 1] = { "runes", L["Runas"] } end
  list[#list + 1] = { "combo", L["Puntos de combo"] }
  if C.hasThreat then list[#list + 1] = { "threat", L["Amenaza"] } end
  list[#list + 1] = { "itemcount", L["Cantidad de objeto"] }
  list[#list + 1] = { "range", L["Alcance"] }
  list[#list + 1] = { "custom", L["Lua propio"] }
  return list
end
