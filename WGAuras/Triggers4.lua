-- WarGames Auras - los activadores que faltaban frente a WeakAuras:
-- reputación, GTFO, listo/cargas de reutilización, clase y especialización,
-- encantamiento de arma, hechizo lanzado, entrar o salir de combate, encuentro,
-- conjunto de equipo, ubicación, perjuicios en varios objetivos y control perdido.
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local T = WGA.TriggerTypes
local QUESTION = WGA.QUESTION_ICON or "Interface\\Icons\\INV_Misc_QuestionMark"
local D = WGA.triggerDefaults

D.reputation = { type = "reputation", faction = "", useWatched = true, op = ">=", value = 0, standing = 0 }
D.gtfo = { type = "gtfo", level = 0, duration = 3 }
D.cdevent = { type = "cdevent", spell = "", isItem = false, slot = 0, event = "ready", duration = 3 }
D.classspec = { type = "classspec", class = "", spec = 0 }
D.weaponenchant = { type = "weaponenchant", hand = "main", text = "", show = "present", useRemaining = false, op = "<", value = 60 }
D.spellcast = { type = "spellcast", unit = "player", spells = "", duration = 3 }
D.combatevent = { type = "combatevent", event = "enter", duration = 3 }
D.equipset = { type = "equipset", set = "", invert = false }
D.location = { type = "location", zone = "", subzone = "", zoneId = "", instance = "any" }
D.crowdcontrol = { type = "crowdcontrol" }

local TC, PT = WGA.TYPE_CAT, WGA.POLL_TYPES
TC.reputation, TC.gtfo, TC.cdevent, TC.classspec = "state", "gtfo", "cooldown", "state"
TC.weaponenchant, TC.spellcast, TC.combatevent, TC.equipset = "items", "spellcast", "state", "items"
TC.location, TC.crowdcontrol = "state", "aura"
PT.weaponenchant, PT.location, PT.reputation, PT.crowdcontrol = true, true, true, true

local function compare(a, op, b) return WGA.Compare(a, op, b) end
local function spellList(text)
  local out = {}
  for _, p in ipairs(C.split(text or "", ",")) do
    p = C.trim(p)
    if p ~= "" then
      local id = tonumber(p)
      out[#out + 1] = { name = string.lower(id and (GetSpellInfo(id) or p) or p), id = id }
    end
  end
  return out
end
local function inList(list, name, id)
  if #list == 0 then return true end
  local low = string.lower(name or "")
  for _, e in ipairs(list) do if (e.id and e.id == id) or e.name == low then return true end end
  return false
end

---------------------------------------------------------------------------
-- Reputación
---------------------------------------------------------------------------
local STANDING = { L["Odiado"], L["Hostil"], L["Adverso"], L["Neutral"], L["Amistoso"], L["Honorable"], L["Reverenciado"], L["Exaltado"] }
WGA.standingNames = STANDING
function C.FactionInfo(name)
  if (name == nil or name == "") and GetWatchedFactionInfo then
    local n, standing, min, max, value = GetWatchedFactionInfo()
    if n then return n, standing, min, max, value end
    return nil
  end
  if not GetNumFactions then return nil end
  local want = string.lower(name or "")
  for i = 1, GetNumFactions() do
    local n, _, standing, min, max, value, _, _, isHeader = GetFactionInfo(i)
    if n and not isHeader and string.lower(n) == want then return n, standing, min, max, value end
  end
  return nil
end
T.reputation = function(tr)
  local n, standing, min, max, value = C.FactionInfo(tr.useWatched and "" or tr.faction)
  if not n then return false end
  local cur, total = (value or 0) - (min or 0), math.max(1, (max or 1) - (min or 0))
  if tr.standing and tr.standing > 0 and (standing or 0) < tr.standing then return false end
  local pct = cur / total * 100
  return compare(pct, tr.op, tr.value), { name = n, value = cur, max = total, percent = pct, stacks = standing or 0,
    standing = STANDING[standing or 4] or "", icon = "Interface\\Icons\\Achievement_Reputation_01" }
end

---------------------------------------------------------------------------
-- GTFO (addon de alertas de daño en el suelo)
---------------------------------------------------------------------------
local gtfoAlert
local GTFO_NAMES = { L["Daño alto"], L["Daño bajo"], L["Daño de caída"], L["Daño amistoso"] }
local function hookGTFO()
  local g = rawget(_G, "GTFO")
  if type(g) ~= "table" or g.wgaHooked then return end
  local fn = rawget(_G, "GTFO_PlaySound") and "GTFO_PlaySound" or nil
  local function onAlert(level)
    level = tonumber(level) or 1
    gtfoAlert = { level = level, time = GetTime() }
    WGA.RequestUpdate("gtfo")
  end
  if fn then hooksecurefunc(fn, onAlert); g.wgaHooked = true
  elseif type(g.PlaySound) == "function" then hooksecurefunc(g, "PlaySound", function(_, level) onAlert(level) end); g.wgaHooked = true end
end
WGA.HookGTFO = hookGTFO
function WGA.GTFOAlert(level) gtfoAlert = { level = tonumber(level) or 1, time = GetTime() }; WGA.RequestUpdate("gtfo") end
T.gtfo = function(tr, now)
  hookGTFO()
  if not gtfoAlert then return false end
  local dur = tonumber(tr.duration) or 3
  if now - gtfoAlert.time > dur then return false end
  if tr.level and tr.level > 0 and gtfoAlert.level ~= tr.level then return false end
  return true, { name = GTFO_NAMES[gtfoAlert.level] or "GTFO", icon = "Interface\\Icons\\Spell_Fire_Fire", stacks = gtfoAlert.level,
    duration = dur, expires = gtfoAlert.time + dur }
end

---------------------------------------------------------------------------
-- Reutilización lista / cargas cambiadas (como evento: se muestra unos segundos)
---------------------------------------------------------------------------
local cdState = {}
local function cdNow(tr)
  local key = tonumber(tr.spell) or tr.spell
  if tr.slot and tr.slot > 0 then
    local s, d = GetInventoryItemCooldown("player", tr.slot)
    return (s or 0) > 0 and (d or 0) > 1.6, 0, GetInventoryItemTexture("player", tr.slot)
  elseif tr.isItem then
    local s, d = C.ItemCooldown(key)
    local _, icon = C.ItemInfo(key)
    return (s or 0) > 0 and (d or 0) > 1.6, 0, icon
  end
  local s, d, _, charges = C.SpellCooldown(key)
  return (s or 0) > 0 and (d or 0) > 1.6, charges or 0, C.SpellIcon(key)
end
T.cdevent = function(tr, now, id, index)
  local key = tostring(id) .. ":" .. tostring(index)
  local onCd, charges, icon = cdNow(tr)
  local st = cdState[key]
  if not st then st = { onCd = onCd, charges = charges }; cdState[key] = st end
  if tr.event == "ready" and st.onCd and not onCd then st.fired = now end
  if tr.event == "charges" and charges ~= st.charges then st.fired = now end
  if tr.event == "start" and not st.onCd and onCd then st.fired = now end
  st.onCd, st.charges = onCd, charges
  local dur = tonumber(tr.duration) or 3
  if not st.fired or now - st.fired > dur then return false end
  return true, { name = tr.slot > 0 and (GetInventoryItemLink and GetInventoryItemLink("player", tr.slot) or "") or (tr.isItem and C.ItemInfo(tonumber(tr.spell) or tr.spell)) or C.SpellName(tonumber(tr.spell) or tr.spell) or tr.spell,
    icon = icon or QUESTION, stacks = charges, duration = dur, expires = st.fired + dur }
end

---------------------------------------------------------------------------
-- Clase y especialización
---------------------------------------------------------------------------
T.classspec = function(tr)
  local _, cls = UnitClass("player")
  if tr.class ~= "" and string.upper(tr.class) ~= cls then return false end
  local spec = C.SpecIndex and C.SpecIndex() or 1
  if tr.spec and tr.spec > 0 and spec ~= tr.spec then return false end
  return true, { name = (WGA.Options and WGA.Options.CLASSNAMES and WGA.Options.CLASSNAMES[cls]) or cls, stacks = spec }
end

---------------------------------------------------------------------------
-- Encantamiento temporal de arma (venenos, piedras, armas de chamán...)
---------------------------------------------------------------------------
local scanTip
local function enchantText(slot)
  if not CreateFrame then return "" end
  if not scanTip then
    scanTip = CreateFrame("GameTooltip", "WGAurasScanTip", UIParent, "GameTooltipTemplate")
  end
  scanTip:SetOwner(UIParent, "ANCHOR_NONE")
  scanTip:SetInventoryItem("player", slot)
  local out = {}
  for i = 1, scanTip:NumLines() or 0 do
    local fs = _G["WGAurasScanTipTextLeft" .. i]
    local txt = fs and fs:GetText()
    if txt and string.find(txt, "%(%d+") then out[#out + 1] = txt end
  end
  scanTip:Hide()
  return table.concat(out, " ")
end
T.weaponenchant = function(tr, now)
  if not GetWeaponEnchantInfo then return false end
  local hasMain, mainExp, mainCharges, a4, hasOff, offExp, offCharges = GetWeaponEnchantInfo()
  if type(a4) == "boolean" then hasOff, offExp, offCharges = a4, hasOff, offExp end -- 7.x agrega el id del encantamiento
  local has, ms, charges, slot
  if tr.hand == "off" then has, ms, charges, slot = hasOff, offExp, offCharges, 17 else has, ms, charges, slot = hasMain, mainExp, mainCharges, 16 end
  local remaining = (ms or 0) / 1000
  local name = has and enchantText(slot) or ""
  if has and tr.text ~= "" and not string.find(string.lower(name), string.lower(tr.text), 1, true) then has = false end
  if has and tr.useRemaining and not compare(remaining, tr.op, tr.value) then has = false end
  local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", slot) or QUESTION
  if tr.show == "missing" then
    if has then return false end
    return true, { name = L["Sin encantamiento"], icon = icon, stacks = 0, inactive = true }
  end
  if not has then return false end
  return true, { name = name ~= "" and name or L["Encantamiento de arma"], icon = icon, stacks = charges or 0,
    duration = 0, expires = remaining > 0 and (now + remaining) or 0 }
end

---------------------------------------------------------------------------
-- Hechizo lanzado con éxito (UNIT_SPELLCAST_SUCCEEDED)
---------------------------------------------------------------------------
local casts = {}
WGA.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, a2, a3, a4, a5)
  if not unit then return end
  -- 2.4-3.3: unit, name, rank; 4.x: unit, name, rank, lineID, spellID; 7.x: unit, name, rank, lineID, spellID
  local name, spellId = a2, tonumber(a5) or tonumber(a4)
  if type(name) ~= "string" or name == "" then name = spellId and GetSpellInfo(spellId) or tostring(a3) end
  casts[unit] = { name = name, spellId = spellId, time = GetTime() }
  WGA.RequestUpdate("spellcast")
end)
T.spellcast = function(tr, now)
  local u = tr.unit or "player"
  local c = casts[u]
  local dur = tonumber(tr.duration) or 3
  if not c or now - c.time > dur then return false end
  if not inList(spellList(tr.spells), c.name, c.spellId) then return false end
  return true, { name = c.name, spellId = c.spellId, icon = C.SpellIcon(c.spellId or c.name) or QUESTION, stacks = 0,
    duration = dur, expires = c.time + dur, unit = u, unitName = UnitName(u) }
end

---------------------------------------------------------------------------
-- Entrar o salir de combate, y empezar o terminar un encuentro (eventos)
---------------------------------------------------------------------------
local combatEvents = {}
local function mark(kind) combatEvents[kind] = GetTime(); WGA.RequestUpdate("state") end
WGA.RegisterEvent("PLAYER_REGEN_DISABLED", function() mark("enter") end)
WGA.RegisterEvent("PLAYER_REGEN_ENABLED", function() mark("leave") end)
WGA.RegisterEvent("ENCOUNTER_START", function() mark("encounterstart") end)
WGA.RegisterEvent("ENCOUNTER_END", function() mark("encounterend") end)
WGA.On("CENTINELA_START", function() mark("encounterstart") end)
local COMBAT_NAMES = { enter = L["Entraste en combate"], leave = L["Saliste de combate"], encounterstart = L["Empezó el encuentro"], encounterend = L["Terminó el encuentro"] }
T.combatevent = function(tr, now)
  local t = combatEvents[tr.event]
  local dur = tonumber(tr.duration) or 3
  if not t or now - t > dur then return false end
  return true, { name = COMBAT_NAMES[tr.event] or "", stacks = 0, duration = dur, expires = t + dur, icon = "Interface\\Icons\\Ability_DualWield" }
end

---------------------------------------------------------------------------
-- Conjunto de equipo (gestor de equipo de 3.1 en adelante)
---------------------------------------------------------------------------
function C.EquipmentSetActive(name)
  name = string.lower(C.trim(name or ""))
  if name == "" then return false end
  if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs then
    for _, sid in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
      local n, icon, _, isEquipped = C_EquipmentSet.GetEquipmentSetInfo(sid)
      if n and string.lower(n) == name then return isEquipped and true or false, n, icon end
    end
  elseif GetNumEquipmentSets then
    for i = 1, GetNumEquipmentSets() do
      local n, icon, _, isEquipped = GetEquipmentSetInfo(i)
      if n and string.lower(n) == name then
        if isEquipped == nil and GetEquipmentSetItemIDs then
          local ids = GetEquipmentSetItemIDs(n)
          isEquipped = true
          for slot, itemId in pairs(ids or {}) do
            if itemId and itemId > 1 and GetInventoryItemID("player", slot) ~= itemId then isEquipped = false break end
          end
        end
        return isEquipped and true or false, n, icon and ("Interface\\Icons\\" .. tostring(icon)) or nil
      end
    end
  end
  return false
end
T.equipset = function(tr)
  local on, n, icon = C.EquipmentSetActive(tr.set)
  if tr.invert then on = not on end
  if not on then return false end
  return true, { name = n or tr.set, icon = icon or "Interface\\Icons\\INV_Chest_Plate06", stacks = 0 }
end

---------------------------------------------------------------------------
-- Ubicación (zona, subzona, ID de zona y tipo de instancia)
---------------------------------------------------------------------------
local function anyMatch(text, value)
  text = C.trim(text or "")
  if text == "" then return true end
  value = string.lower(tostring(value or ""))
  for _, p in ipairs(C.split(text, ",")) do if string.lower(C.trim(p)) == value then return true end end
  return false
end
T.location = function(tr)
  local zone = GetRealZoneText and GetRealZoneText() or (GetZoneText and GetZoneText()) or ""
  local subzone = GetSubZoneText and GetSubZoneText() or ""
  local zoneId = C.ZoneId()
  if not anyMatch(tr.zone, zone) or not anyMatch(tr.subzone, subzone) or not anyMatch(tr.zoneId, zoneId) then return false end
  if tr.instance ~= "any" then
    local inInstance, kind = IsInInstance()
    if (inInstance and kind or "none") ~= tr.instance then return false end
  end
  return true, { name = subzone ~= "" and (zone .. " - " .. subzone) or zone, stacks = 0, value = zoneId, icon = "Interface\\Icons\\INV_Misc_Map_01" }
end

---------------------------------------------------------------------------
-- Control perdido: 5.x+ con su propia lista; antes con HasFullControl
---------------------------------------------------------------------------
T.crowdcontrol = function(_, now)
  if C_LossOfControl and C_LossOfControl.GetNumEvents and (C_LossOfControl.GetNumEvents() or 0) > 0 then
    local _, spellId, text, icon, start, _, duration = C_LossOfControl.GetEventInfo(1)
    return true, { name = text or "", icon = icon or C.SpellIcon(spellId) or QUESTION, stacks = 0, spellId = spellId,
      duration = duration or 0, expires = (start and duration) and (start + duration) or 0 }
  end
  if HasFullControl and not HasFullControl() then
    -- se busca el perjuicio que más dura para mostrar su icono y tiempo
    local best
    for _, a in ipairs(WGA.GetAuras("player", true, now)) do
      if a.duration and a.duration > 0 and a.duration <= 20 and (not best or (a.expires or 0) > (best.expires or 0)) then best = a end
    end
    return true, { name = best and best.name or L["Pérdida de control"], icon = best and best.icon or "Interface\\Icons\\Spell_Frost_Stun",
      stacks = 0, duration = best and best.duration or 0, expires = best and best.expires or 0, spellId = best and best.spellId }
  end
  return false
end

---------------------------------------------------------------------------
-- Perjuicios en varios objetivos (unidad "multi"): tus auras en cualquier
-- enemigo, seguidas por el registro de combate. La duración se aprende al verla
-- en tu objetivo, foco o bajo el ratón.
---------------------------------------------------------------------------
local multi = {}      -- [guid] = { [nombre] = { ... } }
local learned = {}    -- [nombre] = duración vista
WGA.multiAuras = multi
local function learn()
  for _, u in ipairs({ "target", "focus", "mouseover" }) do
    if UnitExists(u) then
      local guid = UnitGUID(u)
      for _, harmful in ipairs({ true, false }) do
        for _, a in ipairs(WGA.GetAuras(u, harmful, GetTime())) do
          if (a.caster == "player" or a.caster == "pet") and a.duration and a.duration > 0 then
            learned[a.name] = a.duration
            local e = guid and multi[guid] and multi[guid][a.name]
            if e then e.expires, e.duration, e.count = a.expires, a.duration, a.count end
          end
        end
      end
    end
  end
end
local function onLog(...)
  local e = C.ParseCombatLog(...)
  if not e or not e.subevent or e.sourceGUID ~= UnitGUID("player") then
    if e and e.subevent == "UNIT_DIED" and e.destGUID then multi[e.destGUID] = nil; WGA.RequestUpdate("aura") end
    return
  end
  local sub, name = e.subevent, e.spellName
  if not name or not e.destGUID then return end
  if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" or sub == "SPELL_AURA_APPLIED_DOSE" then
    multi[e.destGUID] = multi[e.destGUID] or {}
    local now = GetTime()
    local dur = learned[name] or 0
    local x = multi[e.destGUID][name] or {}
    x.name, x.spellId, x.destName, x.harmful = name, e.spellId, e.destName, e.auraType == "DEBUFF"
    x.duration, x.expires = dur, dur > 0 and (now + dur) or 0
    x.count = sub == "SPELL_AURA_APPLIED_DOSE" and (e.amount or 1) or (x.count or 1)
    multi[e.destGUID][name] = x
    WGA.RequestUpdate("aura")
  elseif sub == "SPELL_AURA_REMOVED" then
    if multi[e.destGUID] then multi[e.destGUID][name] = nil end
    WGA.RequestUpdate("aura")
  end
end
WGA.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", function(_, ...)
  if C.major >= 8 and CombatLogGetCurrentEventInfo then onLog(CombatLogGetCurrentEventInfo()) else onLog(...) end
end)
WGA.RegisterEvent("PLAYER_REGEN_ENABLED", function() C.wipe(multi) end)
local baseAura = T.aura
T.aura = function(tr, now, ...)
  if tr.unit ~= "multi" then return baseAura(tr, now, ...) end
  learn()
  local list = WGA.ParseAuraList(tr.names)
  local clones, found = {}, nil
  for guid, byName in pairs(multi) do
    for name, x in pairs(byName) do
      if x.expires > 0 and x.expires <= now then byName[name] = nil
      elseif (tr.harmful == "both" or (x.harmful == (tr.harmful and true or false))) and WGA.MatchAuraName(list, x.name, x.spellId, tr.matchMode) then
        local st = { name = x.name, icon = C.SpellIcon(x.spellId or x.name) or QUESTION, stacks = x.count or 0, duration = x.duration, expires = x.expires,
          unitName = x.destName, destName = x.destName, spellId = x.spellId, cloneKey = guid .. name }
        clones[#clones + 1] = st
        found = found or st
      end
    end
  end
  if tr.show == "missing" then return found == nil, found or { name = "", icon = QUESTION, stacks = 0, inactive = true } end
  if not found then return false end
  table.sort(clones, function(a, b) return (a.expires or 0) < (b.expires or 0) end)
  found = clones[1]
  if tr.multi == "clone" or tr.multi == "smart" then return true, found, clones end
  found.unitCount = #clones
  return true, found
end

---------------------------------------------------------------------------
-- Talentos JcJ (7.x) para el activador de conocidos y para Carga
---------------------------------------------------------------------------
function WGA.PvpTalentKnown(name)
  if not GetPvpTalentInfo then return false end
  local want = string.lower(C.trim(name or ""))
  local wantId = tonumber(want)
  local group = GetActiveSpecGroup and GetActiveSpecGroup() or 1
  for row = 1, 6 do
    for col = 1, 3 do
      local tid, n, _, selected = GetPvpTalentInfo(row, col, group)
      if selected and (tid == wantId or (n and string.lower(n) == want)) then return true end
    end
  end
  return false
end

---------------------------------------------------------------------------
-- Tipos disponibles
---------------------------------------------------------------------------
local baseAvailable = WGA.AvailableTriggerTypes
function WGA.AvailableTriggerTypes()
  local list = baseAvailable()
  local extra = {
    { "cdevent", L["Reutilización lista o cargas cambiadas (evento)"] },
    { "spellcast", L["Hechizo lanzado con éxito"] },
    { "weaponenchant", L["Encantamiento de arma"] },
    { "reputation", L["Reputación"] },
    { "classspec", L["Clase y especialización"] },
    { "combatevent", L["Entrar o salir de combate / encuentro"] },
    { "location", L["Ubicación"] },
    { "crowdcontrol", L["Control perdido (aturdido, miedo...)"] },
    { "gtfo", L["GTFO (daño en el suelo)"] },
  }
  if GetNumEquipmentSets or (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then table.insert(extra, 4, { "equipset", L["Conjunto de equipo"] }) end
  for _, e in ipairs(extra) do table.insert(list, #list, e) end
  return list
end
