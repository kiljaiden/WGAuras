-- WarGames Auras - activadores adicionales: módulos de jefes, golpes, tiempo
-- global, estados combinados, unidades, equipo, hechizos conocidos,
-- estadísticas, alertas de hechizo, chat y otros
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local T = WGA.TriggerTypes
local QUESTION = WGA.QUESTION_ICON
local MAJOR = C.major

local D = WGA.triggerDefaults
D.bossmod = { type = "bossmod", what = "timer", warnDuration = 4, source = "any", text = "", useRemaining = false, op = "<=", value = 5, multi = "first" }
D.swing = { type = "swing", hand = "main" }
D.gcd = { type = "gcd" }
D.conditions = { type = "conditions", combat = "any", alive = "any", target = "any", hostile = "any", mounted = "any",
  resting = "any", stealth = "any", group = "any", raid = "any", vehicle = "any", pet = "any", moving = "any", indoors = "any" }
D.unitinfo = { type = "unitinfo", unit = "target", class = "", hostility = "any", isPlayer = "any", classification = "any",
  raidMark = 0, minLevel = 0, maxLevel = 0, name = "", role = "any" }
D.equipment = { type = "equipment", items = "", count = 1 }
D.slotcd = { type = "slotcd", slot = 13, show = "cooldown" }
D.known = { type = "known", kind = "spell", name = "", invert = false }
D.stat = { type = "stat", stat = "attackpower", op = ">=", value = 0 }
D.overlay = { type = "overlay", spells = "" }
D.chat = { type = "chat", channels = "SAY, YELL, PARTY, RAID, RAID_WARNING, WHISPER, GUILD", text = "", sender = "", duration = 5 }
D.misc = { type = "misc", kind = "xp", op = ">=", value = 0, duration = 30 }
D.runes.runeType = 0

local function compare(a, op, b) return WGA.Compare(a, op, b) end

---------------------------------------------------------------------------
-- Módulos de jefes (DBM y BigWigs): se usan solo si están cargados
---------------------------------------------------------------------------
local bars = {}
WGA.bossBars = bars
local function sourceOf(key)
  if string.sub(key, 1, 3) == "cen" then return "centinela" end
  if string.sub(key, 1, 2) == "bw" then return "bigwigs" end
  if string.sub(key, 1, 3) == "dbm" or string.sub(key, 1, 3) == "dbt" then return "dbm" end
  return "other"
end
local function addBar(key, text, duration, icon)
  duration = tonumber(duration) or 0
  if duration <= 0 then return end
  bars[key] = { text = tostring(text or ""), duration = duration, expires = GetTime() + duration, icon = icon, source = sourceOf(key) }
  WGA.RequestUpdate("bossmod")
end
local function removeBar(key) bars[key] = nil; WGA.RequestUpdate("bossmod") end
local function removePrefix(prefix)
  local n = string.len(prefix)
  for k in pairs(bars) do if string.sub(k, 1, n) == prefix then bars[k] = nil end end
  WGA.RequestUpdate("bossmod")
end

-- API pública para cualquier addon de temporizadores (pensada para Centinela):
--   WGAuras.BossTimerStart(id, texto, segundos, icono)
--   WGAuras.BossTimerStop(id)        WGAuras.BossTimerStopAll()
function WGA.BossTimerStart(id, text, duration, icon) addBar("cen" .. tostring(id or text), text, duration, icon) end
function WGA.BossTimerStop(id) removeBar("cen" .. tostring(id)) end
function WGA.BossTimerStopAll() removePrefix("cen") end

-- Centinela Suite (Centinela_BossMods): se usan sus barras (Centinela.BM.Bars) y,
-- si no están, sus eventos propios CENTINELA_* repartidos con Centinela:Listen
local centinelaHooked, centinelaBars = false, false
local warnings = {}
WGA.centinelaWarnings = warnings
local encounterCen
local function clean(text) return (string.gsub(string.gsub(tostring(text or ""), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")) end
local function hookCentinela()
  local cen = rawget(_G, "Centinela")
  if type(cen) ~= "table" then return end
  local Bars = type(cen.BM) == "table" and cen.BM.Bars or cen.Bars
  if type(Bars) == "table" and type(Bars.Start) == "function" and not centinelaBars then
    centinelaBars = true
    hooksecurefunc(Bars, "Start", function(self, id)
      local bar = self.Get and self:Get(id)
      if not bar or not bar.endTime then return end
      local key = "cen" .. tostring(id)
      bars[key] = { text = clean(bar.text), duration = bar.duration or 0, expires = bar.endTime, icon = bar.icon,
        source = "centinela", spellId = bar.spellId, kind = bar.color }
      WGA.RequestUpdate("bossmod")
    end)
    if Bars.Stop then hooksecurefunc(Bars, "Stop", function(_, id) removeBar("cen" .. tostring(id)) end) end
    if Bars.StopPrefix then hooksecurefunc(Bars, "StopPrefix", function(_, prefix) removePrefix("cen" .. tostring(prefix)) end) end
    if Bars.StopAll then hooksecurefunc(Bars, "StopAll", function() removePrefix("cen") end) end
    if Bars.AddTime then
      hooksecurefunc(Bars, "AddTime", function(self, id)
        local bar = self.Get and self:Get(id)
        local b = bars["cen" .. tostring(id)]
        if bar and b then b.expires, b.duration = bar.endTime, bar.duration; WGA.RequestUpdate("bossmod") end
      end)
    end
  end
  if type(cen.Listen) == "function" and not centinelaHooked then
    if not centinelaBars then
      cen:Listen("CENTINELA_TIMER_START", function(id, text, duration, spellId)
        WGA.BossTimerStart(id, clean(text), duration, spellId and C.SpellIcon(spellId) or nil)
      end, WGA)
      cen:Listen("CENTINELA_TIMER_STOP", function(id)
        id = tostring(id or "")
        if string.sub(id, -1) == ":" then removePrefix("cen" .. id) else WGA.BossTimerStop(id) end
      end, WGA)
    end
    local function warn(kind, spellId, text, modId)
      warnings[#warnings + 1] = { text = clean(text), kind = kind, spellId = spellId, modId = modId, time = GetTime(),
        icon = spellId and C.SpellIcon(spellId) or nil }
      while #warnings > 20 do table.remove(warnings, 1) end
      WGA.RequestUpdate("bossmod")
    end
    cen:Listen("CENTINELA_WARNING", warn, WGA)
    cen:Listen("CENTINELA_SPECIAL", warn, WGA)
    cen:Listen("CENTINELA_ENCOUNTER_START", function(modId, name) encounterCen = { id = modId, name = name, start = GetTime() }; WGA.Fire("CENTINELA_START"); WGA.RequestUpdate() end, WGA)
    cen:Listen("CENTINELA_ENCOUNTER_END", function() encounterCen = nil; removePrefix("cen"); WGA.RequestUpdate() end, WGA)
    centinelaHooked = true
  end
end
function WGA.CentinelaEncounter() return encounterCen end
WGA.HookCentinela = hookCentinela

local bossHooked = false
function WGA.HookBossMods()
  hookCentinela()
  if bossHooked then return end
  -- DBM con llamadas de aviso
  if type(DBM) == "table" and type(DBM.RegisterCallback) == "function" then
    pcall(DBM.RegisterCallback, DBM, "DBM_TimerStart", function(_, id, msg, timer, icon) addBar("dbm" .. tostring(id), msg, timer, icon) end)
    pcall(DBM.RegisterCallback, DBM, "DBM_TimerStop", function(_, id) removeBar("dbm" .. tostring(id)) end)
    bossHooked = true
  elseif type(DBM) == "table" and type(DBM.Bars) == "table" and type(DBM.Bars.CreateBar) == "function" then
    -- DBM antiguo: se observa su módulo de barras
    hooksecurefunc(DBM.Bars, "CreateBar", function(_, timer, id, icon) addBar("dbt" .. tostring(id), id, timer, icon) end)
    if type(DBM.Bars.CancelBar) == "function" then hooksecurefunc(DBM.Bars, "CancelBar", function(_, id) removeBar("dbt" .. tostring(id)) end) end
    bossHooked = true
  end
  -- BigWigs
  local function bwStart(_, _, _, text, time, icon) addBar("bw" .. tostring(text), text, time, icon) end
  local function bwStop(_, _, text) removeBar("bw" .. tostring(text)) end
  local function bwStopAll() for k in pairs(bars) do if string.sub(k, 1, 2) == "bw" then bars[k] = nil end end end
  if type(BigWigsLoader) == "table" and type(BigWigsLoader.RegisterMessage) == "function" then
    local owner = {}
    pcall(BigWigsLoader.RegisterMessage, owner, "BigWigs_StartBar", bwStart)
    pcall(BigWigsLoader.RegisterMessage, owner, "BigWigs_StopBar", bwStop)
    pcall(BigWigsLoader.RegisterMessage, owner, "BigWigs_StopBars", bwStopAll)
    bossHooked = true
  elseif type(BigWigs) == "table" and LibStub then
    local ok, AceEvent = pcall(LibStub, "AceEvent-3.0", true)
    if ok and AceEvent then
      local owner = {}
      AceEvent:Embed(owner)
      pcall(owner.RegisterMessage, owner, "BigWigs_StartBar", bwStart)
      pcall(owner.RegisterMessage, owner, "BigWigs_StopBar", bwStop)
      pcall(owner.RegisterMessage, owner, "BigWigs_StopBars", bwStopAll)
      bossHooked = true
    end
  end
end
WGA.RegisterEvent("PLAYER_LOGIN", function() WGA.HookBossMods() end)
WGA.RegisterEvent("ADDON_LOADED", function()
  if WGA.db and (not bossHooked or not centinelaBars) then WGA.HookBossMods() end
end)

T.bossmod = function(tr, now)
  local filter = string.lower(C.trim(tr.text or ""))
  if tr.what == "warning" then
    for i = #warnings, 1, -1 do
      local w = warnings[i]
      local dur = tonumber(tr.warnDuration) or 4
      if now - w.time > dur then break end
      if filter == "" or string.find(string.lower(w.text), filter, 1, true) then
        return true, { name = w.text, icon = w.icon or QUESTION, stacks = 0, duration = dur, expires = w.time + dur, spellId = w.spellId }
      end
    end
    return false
  end
  local best, clones
  for key, b in pairs(bars) do
    if b.expires <= now then bars[key] = nil
    elseif (tr.source == nil or tr.source == "any" or tr.source == b.source)
      and (filter == "" or string.find(string.lower(b.text), filter, 1, true)) then
      local rem = b.expires - now
      if not tr.useRemaining or compare(rem, tr.op, tr.value) then
        local st = { name = b.text, icon = b.icon or QUESTION, stacks = 0, duration = b.duration, expires = b.expires, cloneKey = key, spellId = b.spellId }
        if not best or b.expires < best.expires then best = st end
        if tr.multi == "clone" then clones = clones or {}; clones[#clones + 1] = st end
      end
    end
  end
  if not best then return false end
  return true, best, clones
end

---------------------------------------------------------------------------
-- Temporizador de golpes
---------------------------------------------------------------------------
local swings = { main = {}, off = {}, ranged = {} }
WGA.swings = swings
local function startSwing(hand, speed)
  speed = tonumber(speed)
  if not speed or speed <= 0 then return end
  swings[hand].start, swings[hand].duration = GetTime(), speed
  WGA.RequestUpdate("combatlog")
end
WGA.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", function(_, ...)
  local e = C.ParseCombatLog(...)
  if e.sourceGUID ~= UnitGUID("player") then return end
  local sub = e.subevent
  if sub == "SWING_DAMAGE" or sub == "SWING_MISSED" then
    local main, off = UnitAttackSpeed("player")
    if off and off > 0 then
      -- con dos armas se alternan: la que va a terminar primero es la que golpeó
      local m, o = swings.main, swings.off
      local now = GetTime()
      local mLeft = m.start and (m.start + m.duration - now) or 0
      local oLeft = o.start and (o.start + o.duration - now) or 0
      if mLeft <= oLeft then startSwing("main", main) else startSwing("off", off) end
    else
      startSwing("main", main)
    end
  end
end)
WGA.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, spell)
  if unit ~= "player" then return end
  local name = type(spell) == "number" and GetSpellInfo(spell) or spell
  local auto, shoot = GetSpellInfo(75), GetSpellInfo(5019)
  if name and (name == auto or name == shoot) then
    local speed = UnitRangedDamage and UnitRangedDamage("player")
    startSwing("ranged", speed)
  end
end)

T.swing = function(tr, now)
  local s = swings[tr.hand] or swings.main
  if not s.start or s.start + s.duration <= now then return false end
  local names = { main = L["Mano derecha"], off = L["Mano izquierda"], ranged = L["A distancia"] }
  local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", tr.hand == "off" and 17 or (tr.hand == "ranged" and 18 or 16))
  return true, { name = names[tr.hand] or "", icon = icon or QUESTION, stacks = 0, duration = s.duration, expires = s.start + s.duration }
end

---------------------------------------------------------------------------
-- Tiempo global de reutilización
---------------------------------------------------------------------------
function C.GCD()
  local start, duration = 0, 0
  if MAJOR >= 3 then
    local ok, s, d = pcall(GetSpellCooldown, 61304)
    if ok and s then start, duration = s, d end
  end
  if (duration or 0) == 0 and GetSpellBookItemName == nil and GetSpellName then
    for i = 1, 30 do
      local ok, s, d = pcall(GetSpellCooldown, i, "spell")
      if ok and s and d and d > 0 and d <= 1.6 then start, duration = s, d break end
    end
  end
  return start or 0, duration or 0
end

T.gcd = function(tr, now)
  local start, duration = C.GCD()
  if duration <= 0 or start + duration <= now then return false end
  return true, { name = L["Tiempo global"], icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", stacks = 0, duration = duration, expires = start + duration }
end

---------------------------------------------------------------------------
-- Varios estados a la vez
---------------------------------------------------------------------------
local triChecks = {
  combat = function() return UnitAffectingCombat("player") end,
  alive = function() return not UnitIsDeadOrGhost("player") end,
  target = function() return UnitExists("target") end,
  hostile = function() return UnitExists("target") and UnitCanAttack("player", "target") end,
  mounted = function() return C.IsMounted() end,
  resting = function() return IsResting() end,
  stealth = function() return IsStealthed() end,
  group = function() return C.GroupInfo() ~= "solo" end,
  raid = function() return C.GroupInfo() == "raid" end,
  vehicle = function() return C.InVehicle() end,
  pet = function() return UnitExists("pet") end,
  moving = function() return GetUnitSpeed and (GetUnitSpeed("player") or 0) > 0 end,
  indoors = function() return C.IsIndoors() end,
}
WGA.TriChecks = triChecks
T.conditions = function(tr)
  for key, fn in pairs(triChecks) do
    local want = tr[key]
    if want == "yes" and not fn() then return false end
    if want == "no" and fn() then return false end
  end
  return true, { name = "", stacks = 0 }
end

---------------------------------------------------------------------------
-- Características de una unidad
---------------------------------------------------------------------------
function C.UnitRole(unit)
  if UnitGroupRolesAssigned then
    local a, b, c = UnitGroupRolesAssigned(unit)
    if type(a) == "string" then return a end
    if a then return "TANK" elseif b then return "HEALER" elseif c then return "DAMAGER" end
  end
  return "NONE"
end

T.unitinfo = function(tr)
  local u = C.trim(tr.unit or "")
  if u == "" or not UnitExists(u) then return false end
  if tr.class ~= "" then
    local _, cls = UnitClass(u)
    local ok = false
    for _, c in ipairs(C.split(string.upper(tr.class), ",")) do if c == cls then ok = true break end end
    if not ok then return false end
  end
  if tr.hostility ~= "any" then
    local r = UnitReaction and UnitReaction(u, "player") or 4
    local kind = (r <= 3 and "hostile") or (r == 4 and "neutral") or "friendly"
    if UnitCanAttack("player", u) and kind ~= "hostile" and r <= 4 then kind = "hostile" end
    if kind ~= tr.hostility then return false end
  end
  if tr.isPlayer == "yes" and not UnitIsPlayer(u) then return false end
  if tr.isPlayer == "no" and UnitIsPlayer(u) then return false end
  if tr.classification ~= "any" then
    local c = UnitClassification and UnitClassification(u) or "normal"
    if tr.classification == "boss" then
      if c ~= "worldboss" and (UnitLevel(u) or 0) ~= -1 then return false end
    elseif tr.classification == "elite" then
      if c ~= "elite" and c ~= "rareelite" and c ~= "worldboss" then return false end
    elseif c ~= tr.classification then return false end
  end
  local mark = GetRaidTargetIndex and GetRaidTargetIndex(u) or nil
  if tr.raidMark and tr.raidMark > 0 and mark ~= tr.raidMark then return false end
  if tr.raidMark == -1 and mark then return false end
  local lvl = UnitLevel(u) or 0
  if (tr.minLevel or 0) > 0 and lvl ~= -1 and lvl < tr.minLevel then return false end
  if (tr.maxLevel or 0) > 0 and (lvl == -1 or lvl > tr.maxLevel) then return false end
  if tr.name ~= "" and not string.find(string.lower(UnitName(u) or ""), string.lower(tr.name), 1, true) then return false end
  if tr.role ~= "any" and C.UnitRole(u) ~= tr.role then return false end
  local icon = mark and ("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. mark) or QUESTION
  return true, { name = UnitName(u) or "", unitName = UnitName(u), unit = u, icon = icon, stacks = 0, value = lvl }
end

---------------------------------------------------------------------------
-- Equipo
---------------------------------------------------------------------------
T.equipment = function(tr)
  local list = C.split(tr.items or "", ",")
  if #list == 0 then return false end
  local count, icon = 0, nil
  for _, item in ipairs(list) do
    local key = tonumber(item) or item
    if IsEquippedItem and IsEquippedItem(key) then
      count = count + 1
      icon = icon or select(2, C.ItemInfo(key))
    end
  end
  return count >= (tonumber(tr.count) or 1), { name = L["Equipo"], icon = icon or QUESTION, stacks = count, value = count, max = #list }
end

T.slotcd = function(tr, now)
  local slot = tonumber(tr.slot) or 13
  if not GetInventoryItemCooldown then return false end
  local start, duration, enabled = GetInventoryItemCooldown("player", slot)
  local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
  if not icon then return false end
  local onCD = start and start > 0 and duration and duration > 1.5 and enabled ~= 0 and start + duration > now
  local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
  local name = link and string.match(link, "%[(.-)%]") or ""
  local st = { name = name, icon = icon, stacks = 0, duration = onCD and duration or 0, expires = onCD and (start + duration) or 0, oncd = onCD and true or false, inactive = onCD and true or false }
  if tr.show == "ready" then return not onCD, st elseif tr.show == "cooldown" then return onCD and true or false, st end
  return true, st
end

---------------------------------------------------------------------------
-- Hechizo, talento o glifo conocido
---------------------------------------------------------------------------
local function talentByIndex(index)
  if MAJOR >= 7 and GetTalentInfo then
    local tier, col = math.ceil(index / 3), (index - 1) % 3 + 1
    local group = GetActiveSpecGroup and GetActiveSpecGroup() or 1
    local ok, _, _, icon, selected = pcall(GetTalentInfo, tier, col, group)
    return ok and selected and true or false, icon
  elseif MAJOR >= 5 and GetTalentInfo then
    local ok, _, icon, _, _, selected = pcall(GetTalentInfo, index)
    return ok and selected and true or false, icon
  elseif GetTalentInfo then
    local tab, num = math.ceil(index / 40), (index - 1) % 40 + 1
    local _, icon, _, _, rank = GetTalentInfo(tab, num)
    return (rank or 0) > 0, icon
  end
  return false
end
local function talentKnown(name)
  name = string.lower(name)
  local idx = tonumber(string.match(name, "^#(%d+)$"))
  if idx then return talentByIndex(idx) end
  if MAJOR >= 7 and GetTalentInfo then
    local group = GetActiveSpecGroup and GetActiveSpecGroup() or 1
    for tier = 1, 7 do for col = 1, 3 do
      local ok, _, tname, icon, selected = pcall(GetTalentInfo, tier, col, group)
      if ok and tname and string.lower(tname) == name then return selected and true or false, icon end
    end end
    return false
  elseif MAJOR >= 5 and GetTalentInfo then
    for i = 1, 18 do
      local ok, tname, icon, _, _, selected = pcall(GetTalentInfo, i)
      if ok and tname and string.lower(tname) == name then return selected and true or false, icon end
    end
    return false
  elseif GetNumTalentTabs and GetTalentInfo then
    for tab = 1, GetNumTalentTabs() do
      for i = 1, (GetNumTalents and GetNumTalents(tab) or 0) do
        local tname, icon, _, _, rank = GetTalentInfo(tab, i)
        if tname and string.lower(tname) == name then return (rank or 0) > 0, icon end
      end
    end
  end
  return false
end

WGA.TalentKnown = function(n) return (talentKnown(n)) end
-- Lista de talentos: "a, b" basta con uno; "!c" no debe estar
function WGA.TalentListOK(text, check)
  check = check or WGA.TalentKnown
  local want, anyOk = false, false
  for _, p in ipairs(C.split(text or "", ",")) do
    p = C.trim(p)
    if string.sub(p, 1, 1) == "!" then
      if check(string.sub(p, 2)) then return false end
    elseif p ~= "" then
      want = true
      if check(p) then anyOk = true end
    end
  end
  return (not want) or anyOk
end
local function glyphKnown(name)
  if not GetNumGlyphSockets or not GetGlyphSocketInfo then return false end
  local target = tonumber(name) and GetSpellInfo(tonumber(name)) or name
  target = string.lower(target or "")
  for i = 1, GetNumGlyphSockets() do
    local r = { GetGlyphSocketInfo(i) }
    for j = 3, #r do
      if type(r[j]) == "number" then
        local n = GetSpellInfo(r[j])
        if n and string.lower(n) == target then return true end
      end
    end
  end
  return false
end
WGA.GlyphKnown = glyphKnown

T.known = function(tr)
  local name = C.trim(tr.name or "")
  if name == "" then return false end
  local known, icon = false, nil
  if tr.kind == "talent" then known, icon = talentKnown(name)
  elseif tr.kind == "glyph" then known = glyphKnown(name)
  elseif tr.kind == "pvptalent" then known = WGA.PvpTalentKnown and WGA.PvpTalentKnown(name) or false
  else
    local id = tonumber(name)
    if id and IsSpellKnown then known = IsSpellKnown(id)
    else
      local n = GetSpellInfo(id or name)
      known = n ~= nil and (not id or (GetSpellInfo(n) ~= nil))
    end
    icon = C.SpellIcon(tonumber(name) or name)
  end
  if tr.invert then known = not known end
  return known and true or false, { name = name, icon = icon or QUESTION, stacks = 0 }
end

---------------------------------------------------------------------------
-- Estadísticas
---------------------------------------------------------------------------
local function rating(index) return GetCombatRatingBonus and GetCombatRatingBonus(index) or 0 end
local statFns = {
  strength = function() return select(2, UnitStat("player", 1)) end,
  agility = function() return select(2, UnitStat("player", 2)) end,
  stamina = function() return select(2, UnitStat("player", 3)) end,
  intellect = function() return select(2, UnitStat("player", 4)) end,
  spirit = function() return UnitStat("player", 5) and select(2, UnitStat("player", 5)) or 0 end,
  attackpower = function() local b, p, n = UnitAttackPower("player"); return (b or 0) + (p or 0) + (n or 0) end,
  rangedap = function() local b, p, n = UnitRangedAttackPower("player"); return (b or 0) + (p or 0) + (n or 0) end,
  spellpower = function() return GetSpellBonusDamage and GetSpellBonusDamage(2) or 0 end,
  healing = function() return GetSpellBonusHealing and GetSpellBonusHealing() or 0 end,
  crit = function() return GetCritChance and GetCritChance() or 0 end,
  spellcrit = function() return GetSpellCritChance and GetSpellCritChance(2) or 0 end,
  haste = function() if GetHaste then return GetHaste() end return rating(18) end,
  spellhaste = function() if GetHaste then return GetHaste() end return rating(20) end,
  hit = function() return rating(6) end,
  spellhit = function() return rating(8) end,
  expertise = function() return GetExpertise and GetExpertise() or 0 end,
  armor = function() local _, eff = UnitArmor("player"); return eff or 0 end,
  dodge = function() return GetDodgeChance and GetDodgeChance() or 0 end,
  parry = function() return GetParryChance and GetParryChance() or 0 end,
  block = function() return GetBlockChance and GetBlockChance() or 0 end,
  mastery = function() return GetMastery and GetMastery() or 0 end,
  speed = function() return GetUnitSpeed and (GetUnitSpeed("player") or 0) / 7 * 100 or 0 end,
}
WGA.StatFns = statFns
T.stat = function(tr)
  local fn = statFns[tr.stat]
  if not fn then return false end
  local ok, v = pcall(fn)
  v = ok and tonumber(v) or 0
  return compare(v, tr.op, tr.value), { name = tostring(tr.stat), stacks = 0, value = math.floor(v * 100 + 0.5) / 100 }
end

---------------------------------------------------------------------------
-- Alertas de hechizo (brillos de proc)
---------------------------------------------------------------------------
local overlays = {}
local function overlayOn(_, spellId) if spellId then overlays[spellId] = GetTime(); WGA.RequestUpdate("overlay") end end
local function overlayOff(_, spellId) if spellId then overlays[spellId] = nil; WGA.RequestUpdate("overlay") end end
WGA.RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", overlayOn)
WGA.RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", overlayOff)
WGA.RegisterEvent("SPELL_ACTIVATION_OVERLAY_SHOW", overlayOn)
WGA.RegisterEvent("SPELL_ACTIVATION_OVERLAY_HIDE", function(_, spellId) if spellId then overlays[spellId] = nil else C.wipe(overlays) end WGA.RequestUpdate("overlay") end)
WGA.overlays = overlays

T.overlay = function(tr)
  local list = WGA.ParseList(tr.spells)
  for id in pairs(overlays) do
    local name = GetSpellInfo(id)
    if #list == 0 or WGA.MatchName(list, name, id) then
      return true, { name = name or "", icon = C.SpellIcon(id) or QUESTION, stacks = 0 }
    end
  end
  return false
end

---------------------------------------------------------------------------
-- Mensajes de chat
---------------------------------------------------------------------------
local chatHits = {}
local chatRegistered = {}
local function onChat(event, msg, sender)
  local channel = string.gsub(event, "^CHAT_MSG_", "")
  if not WGA.db then return end
  local now = GetTime()
  for id, data in pairs(WGA.db.auras) do
    for i, tr in ipairs(data.triggers or {}) do
      if tr.type == "chat" and WGA.IsLoaded(id) then
        local okCh = false
        for _, ch in ipairs(C.split(string.upper(tr.channels or ""), ",")) do if ch == channel then okCh = true break end end
        if okCh and (tr.text == "" or string.find(string.lower(msg or ""), string.lower(tr.text), 1, true))
          and (tr.sender == "" or string.find(string.lower(sender or ""), string.lower(tr.sender), 1, true)) then
          chatHits[id .. ":" .. i] = { msg = msg, sender = sender, expires = now + (tonumber(tr.duration) or 5), duration = tonumber(tr.duration) or 5 }
          WGA.RequestUpdate("chat")
        end
      end
    end
  end
end
function WGA.RebuildChat()
  if not WGA.db then return end
  for _, data in pairs(WGA.db.auras) do
    for _, tr in ipairs(data.triggers or {}) do
      if tr.type == "chat" then
        for _, ch in ipairs(C.split(string.upper(tr.channels or ""), ",")) do
          local ev = "CHAT_MSG_" .. ch
          if not chatRegistered[ev] then chatRegistered[ev] = true; WGA.RegisterEvent(ev, onChat) end
        end
      end
    end
  end
end
T.chat = function(tr, now, id, index)
  local hit = chatHits[id .. ":" .. index]
  if not hit or hit.expires <= now then return false end
  return true, { name = hit.msg or "", src = hit.sender, unitName = hit.sender, icon = "Interface\\Icons\\INV_Misc_Note_01", stacks = 0, duration = hit.duration, expires = hit.expires }
end

---------------------------------------------------------------------------
-- Otros: experiencia, dinero, mascota, aguante, pérdida de control,
-- comprobación de banda y encuentro
---------------------------------------------------------------------------
local readyUntil, encounter = 0, nil
WGA.RegisterEvent("READY_CHECK", function(_, _, timeout) readyUntil = GetTime() + (tonumber(timeout) or 30); WGA.RequestUpdate() end)
WGA.RegisterEvent("READY_CHECK_FINISHED", function() readyUntil = 0; WGA.RequestUpdate() end)
WGA.RegisterEvent("ENCOUNTER_START", function(_, eid, name) encounter = { id = eid, name = name, start = GetTime() }; WGA.RequestUpdate() end)
WGA.RegisterEvent("ENCOUNTER_END", function() encounter = nil; WGA.RequestUpdate() end)
function WGA.CurrentEncounterId() return encounter and tonumber(encounter.id) or nil end

T.misc = function(tr, now)
  local k = tr.kind
  if k == "xp" then
    local xp, max = UnitXP("player") or 0, UnitXPMax("player") or 1
    local pct = max > 0 and xp / max * 100 or 0
    return compare(pct, tr.op, tr.value), { name = L["Experiencia"], value = xp, max = max, percent = pct, stacks = 0 }
  elseif k == "money" then
    local gold = (GetMoney() or 0) / 10000
    return compare(gold, tr.op, tr.value), { name = L["Oro"], value = math.floor(gold), stacks = 0, icon = "Interface\\Icons\\INV_Misc_Coin_01" }
  elseif k == "pethappiness" then
    if not GetPetHappiness or not UnitExists("pet") then return false end
    local h = GetPetHappiness() or 0
    return compare(h, tr.op, tr.value), { name = UnitName("pet") or "", value = h, max = 3, stacks = h }
  elseif k == "stagger" then
    if not UnitStagger then return false end
    local s, max = UnitStagger("player") or 0, UnitHealthMax("player") or 1
    local pct = max > 0 and s / max * 100 or 0
    return compare(pct, tr.op, tr.value), { name = L["Aguante"], value = s, max = max, percent = pct, stacks = 0 }
  elseif k == "lossofcontrol" then
    if not (C_LossOfControl and C_LossOfControl.GetNumEvents) then return false end
    if (C_LossOfControl.GetNumEvents() or 0) == 0 then return false end
    local _, spellId, text, icon, start, _, duration = C_LossOfControl.GetEventInfo(1)
    return true, { name = text or "", icon = icon or C.SpellIcon(spellId) or QUESTION, stacks = 0,
      duration = duration or 0, expires = (start and duration) and (start + duration) or 0 }
  elseif k == "readycheck" then
    if readyUntil <= now then return false end
    return true, { name = L["Comprobación de banda"], icon = "Interface\\RaidFrame\\ReadyCheck-Waiting", stacks = 0, duration = tr.duration, expires = readyUntil }
  elseif k == "encounter" then
    local ce = WGA.CentinelaEncounter and WGA.CentinelaEncounter()
    if ce then return true, { name = ce.name or "", stacks = 0 } end
    if encounter then return true, { name = encounter.name or "", stacks = 0 } end
    if UnitExists("boss1") and UnitAffectingCombat("player") then return true, { name = UnitName("boss1") or "", stacks = 0 } end
    return false
  end
  return false
end

---------------------------------------------------------------------------
-- Tipos disponibles en este cliente
---------------------------------------------------------------------------
local baseAvailable = WGA.AvailableTriggerTypes
function WGA.AvailableTriggerTypes()
  local list = baseAvailable()
  local extra = {
    { "bossmod", L["Temporizador de jefe (DBM / BigWigs / Centinela)"] },
    { "swing", L["Temporizador de golpes"] },
    { "gcd", L["Tiempo global (GCD)"] },
    { "conditions", L["Varios estados a la vez"] },
    { "unitinfo", L["Características de una unidad"] },
    { "equipment", L["Objetos equipados / conjunto"] },
    { "slotcd", L["Reutilización de ranura de equipo"] },
    { "known", L["Hechizo, talento o glifo conocido"] },
    { "stat", L["Estadística del personaje"] },
    { "overlay", L["Alerta de hechizo (brillo de proc)"] },
    { "chat", L["Mensaje de chat"] },
    { "misc", L["Otros (experiencia, oro, mascota, encuentro...)"] },
  }
  for _, e in ipairs(extra) do table.insert(list, #list, e) end
  return list
end
