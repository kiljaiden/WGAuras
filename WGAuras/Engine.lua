-- WarGames Auras - motor: carga, combinación de activadores, condiciones,
-- acciones y bucle de actualización
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

WGA.UPDATE_INTERVAL = 0.05
WGA.loaded = {}
WGA.displayStates = {}     -- displayStates[id] = { [cloneKey] = state }

---------------------------------------------------------------------------
-- Carga
---------------------------------------------------------------------------
local specCache, specTime = 0, -10
local function currentSpec(now)
  if now - specTime > 2 then specCache = C.SpecIndex(); specTime = now end
  return specCache
end
WGA.RegisterEvent("PLAYER_TALENT_UPDATE", function() specTime = -10 end)
WGA.RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", function() specTime = -10 end)
WGA.RegisterEvent("CHARACTER_POINTS_CHANGED", function() specTime = -10 end)

local function anyKey(t) return next(t) ~= nil end

local function yesNo(setting, value)
  if setting == "yes" then return value and true or false end
  if setting == "no" then return not value end
  return true
end

function WGA.PassesLoad(data, now)
  if not data.enabled then return false end
  local l = data.load
  if anyKey(l.classes) and not l.classes[WGA.playerClass or ""] then return false end
  if anyKey(l.specs) and not l.specs[currentSpec(now)] then return false end
  if l.combat == "in" and not UnitAffectingCombat("player") then return false end
  if l.combat == "out" and UnitAffectingCombat("player") then return false end
  if l.group ~= "any" and C.GroupInfo() ~= l.group then return false end
  if l.instance ~= "any" then
    local inInstance, kind = IsInInstance()
    kind = inInstance and kind or "none"
    if kind ~= l.instance then return false end
  end
  if l.zones ~= "" then
    local zone, sub = string.lower(GetRealZoneText() or ""), string.lower(GetSubZoneText and GetSubZoneText() or "")
    local ok = false
    for _, z in ipairs(C.split(string.lower(l.zones), ",")) do
      if z == zone or z == sub then ok = true break end
    end
    if not ok then return false end
  end
  if (l.minLevel or 0) > 0 or (l.maxLevel or 0) > 0 then
    local lvl = UnitLevel("player") or 0
    if l.minLevel > 0 and lvl < l.minLevel then return false end
    if l.maxLevel > 0 and lvl > l.maxLevel then return false end
  end
  if l.playerName ~= "" then
    local ok = false
    for _, n in ipairs(C.split(string.lower(l.playerName), ",")) do
      if n == string.lower(WGA.playerName or "") then ok = true break end
    end
    if not ok then return false end
  end
  if not yesNo(l.mounted, C.IsMounted()) then return false end
  if not yesNo(l.vehicle, C.InVehicle()) then return false end
  if l.role and l.role ~= "any" and C.UnitRole("player") ~= l.role then return false end
  if l.race and l.race ~= "" then
    local _, race = UnitRace("player")
    local ok = false
    for _, r in ipairs(C.split(string.lower(l.race), ",")) do if r == string.lower(race or "") then ok = true break end end
    if not ok then return false end
  end
  if l.faction and l.faction ~= "any" and UnitFactionGroup("player") ~= l.faction then return false end
  if l.difficulty and l.difficulty ~= "any" and C.Difficulty() ~= l.difficulty then return false end
  if (l.groupSize or 0) > 0 then
    local _, n = C.GroupInfo()
    if not WGA.Compare((n or 0) + (C.GroupInfo() == "raid" and 0 or 1), l.groupSizeOp, l.groupSize) then return false end
  end
  if l.encounter and l.encounter ~= "" then
    local ce = WGA.CentinelaEncounter and WGA.CentinelaEncounter()
    local cur = ce and string.lower(tostring(ce.name or "")) or (UnitExists("boss1") and string.lower(UnitName("boss1") or "")) or ""
    local ok = false
    for _, e in ipairs(C.split(string.lower(l.encounter), ",")) do if e ~= "" and string.find(cur, e, 1, true) then ok = true break end end
    if not ok then return false end
  end
  if l.talent and l.talent ~= "" and WGA.TalentListOK and not WGA.TalentListOK(l.talent) then return false end
  if l.glyph and l.glyph ~= "" and WGA.GlyphKnown and not WGA.TalentListOK(l.glyph, WGA.GlyphKnown) then return false end
  if l.pvptalent and l.pvptalent ~= "" and WGA.PvpTalentKnown and not WGA.PvpTalentKnown(l.pvptalent) then return false end
  if l.encounterId and l.encounterId ~= "" then
    local cur = WGA.CurrentEncounterId and WGA.CurrentEncounterId()
    local ok = false
    for _, p in ipairs(C.split(l.encounterId, ",")) do if tonumber(p) and tonumber(p) == cur then ok = true end end
    if not ok then return false end
  end
  if WGA.PassesLoadExtra and not WGA.PassesLoadExtra(l) then return false end
  if l.optionsOnly and not (WGA.IsOptionsOpen and WGA.IsOptionsOpen()) then return false end
  if l.itemEquipped and l.itemEquipped ~= "" then
    local ok = false
    for _, it in ipairs(C.split(l.itemEquipped, ",")) do if IsEquippedItem and IsEquippedItem(tonumber(it) or it) then ok = true break end end
    if not ok then return false end
  end
  if l.spellKnown and l.spellKnown ~= "" then
    local ok = false
    for _, s in ipairs(C.split(l.spellKnown, ",")) do if WGA.KnowsSpell(s) then ok = true break end end
    if not ok then return false end
  end
  if l.zoneId and l.zoneId ~= "" then
    local cur = C.ZoneId()
    local ok = false
    for _, z in ipairs(C.split(l.zoneId, ",")) do if tonumber(z) == cur then ok = true break end end
    if not ok then return false end
  end
  if l.leader and l.leader ~= "any" then
    local isLeader = (UnitIsGroupLeader and UnitIsGroupLeader("player")) or (IsPartyLeader and IsPartyLeader()) or (IsRaidLeader and IsRaidLeader()) or false
    if (l.leader == "yes") ~= (isLeader and true or false) then return false end
  end
  if l.petBattle == "no" and C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle() then return false end
  return true
end

function WGA.IsLoaded(id) return WGA.loaded[id] and true or false end

---------------------------------------------------------------------------
-- Código de Lua en bloque (acciones e inicio, como en WeakAuras)
---------------------------------------------------------------------------
local chunks = {}
function WGA.RunChunk(code, id, kind)
  if type(code) ~= "string" or not string.find(code, "%S") then return end
  local key = tostring(id) .. "\0" .. kind .. "\0" .. code
  local fn = chunks[key]
  if fn == nil then
    local chunk, err = loadstring(code, "WGA:" .. tostring(id) .. ":" .. kind)
    if not chunk then
      -- también se acepta "function() ... end"
      local f = WGA.Compile(code, id, kind)
      if f then chunk = f else WGA.ReportError(id, kind, err) chunks[key] = false return end
    else
      setfenv(chunk, WGA.MakeEnv(id))
    end
    fn = chunk
    chunks[key] = fn
  end
  if not fn then return end
  local ok, err = pcall(fn)
  if not ok then WGA.ReportError(id, kind, err) end
end

---------------------------------------------------------------------------
-- Mensajes de chat de las acciones
---------------------------------------------------------------------------
local function sendMessage(text, channel, dest)
  if not text or text == "" then return end
  if channel == "PRINT" or not channel then
    DEFAULT_CHAT_FRAME:AddMessage(text)
    return
  end
  if channel == "COMBAT" then
    if CombatText_AddMessage and COMBAT_TEXT_SCROLL_FUNCTION then CombatText_AddMessage(text, COMBAT_TEXT_SCROLL_FUNCTION, 1, 1, 1) else UIErrorsFrame:AddMessage(text, 1, 1, 1) end
    return
  elseif channel == "ERROR" then UIErrorsFrame:AddMessage(text, 1, 0.3, 0.3) return
  elseif channel == "WHISPER" then
    if dest and dest ~= "" then pcall(SendChatMessage, text, "WHISPER", nil, dest) end
    return
  elseif channel == "SMARTRAID" then
    local where = C.GroupInfo()
    local _, inst = IsInInstance()
    channel = (inst == "pvp" and "BATTLEGROUND") or (where == "raid" and "RAID") or (where == "party" and "PARTY") or "SAY"
  end
  local kind = C.GroupInfo()
  if channel == "RAID" and kind ~= "raid" then channel = (kind == "party") and "PARTY" or nil end
  if channel == "PARTY" and kind == "solo" then channel = nil end
  if channel == "RAID_WARNING" and kind == "solo" then channel = nil end
  if channel == "GUILD" and not (IsInGuild and IsInGuild()) then channel = nil end
  if not channel then DEFAULT_CHAT_FRAME:AddMessage(text) return end
  pcall(SendChatMessage, text, channel)
end
WGA.SendMessage = sendMessage

---------------------------------------------------------------------------
-- Combinación de activadores
---------------------------------------------------------------------------
local function combine(data, results, id)
  local tr = data.triggers
  local n = #tr
  local logic = tr.logic
  if logic == "any" then
    for i = 1, n do if results[i].active then return true end end
    return false
  elseif logic == "none" then
    for i = 1, n do if results[i].active then return false end end
    return true
  elseif logic == "count" then
    local c = 0
    for i = 1, n do if results[i].active then c = c + 1 end end
    return c >= (tonumber(tr.count) or 1)
  elseif logic == "custom" and tr.logicCode and tr.logicCode ~= "" then
    local flags = {}
    for i = 1, n do flags[i] = results[i].active and true or false end
    return WGA.RunCode(tr.logicCode, id, "logic", flags) and true or false
  end
  for i = 1, n do if not results[i].active then return false end end
  return true
end

local function textsUseCustom(data)
  if data.regionType == "text" then return string.find(data.text or "", "%%{?%d*%.?c") ~= nil end
  for _, t in ipairs(data.texts or {}) do if string.find(t.text or "", "%%{?%d*%.?c") then return true end end
  return false
end

---------------------------------------------------------------------------
-- Condiciones
---------------------------------------------------------------------------
local function condValue(var, st, result, now, field)
  if var == "show" then return result and result.active and true or false
  elseif var == "always" then return true
  elseif var == "incombat" then return UnitAffectingCombat("player") and true or false
  elseif var == "hastarget" then return UnitExists("target") and true or false
  elseif var == "attackable" then return UnitExists("target") and UnitCanAttack("player", "target") and true or false
  elseif var == "encounter" then return WGA.InEncounter() end
  if not st then return nil end
  if var == "field" then
    local v = field and field ~= "" and st[field]
    if type(v) == "boolean" then return v end
    return tonumber(v) or v
  end
  if var == "remaining" then
    if st.expires and st.expires > 0 then return math.max(0, st.expires - now) end
    return 0
  elseif var == "elapsed" then
    if st.expires and st.expires > 0 and (st.duration or 0) > 0 then return math.max(0, now - (st.expires - st.duration)) end
    return 0
  elseif var == "duration" then return st.duration or 0
  elseif var == "stacks" then return st.stacks or 0
  elseif var == "value" then return st.value or 0
  elseif var == "max" then return st.max or 0
  elseif var == "percent" then return st.percent or 0
  elseif var == "charges" then return st.charges or st.stacks or 0
  elseif var == "oncd" then return st.oncd and true or false
  elseif var == "usable" then return st.usable ~= false
  elseif var == "nousable" then return st.usable == false
  elseif var == "inrange" then return st.inRange ~= false
  elseif var == "outrange" then return st.inRange == false
  elseif var == "interruptible" then return st.interruptible and true or false
  elseif var == "inactive" then return st.inactive and true or false
  end
  return nil
end

local function testCondition(c, v)
  if v == nil then return false end
  if type(v) == "string" then
    local want = tostring(c.value or "")
    if c.op == "~=" then return v ~= want end
    if c.op == "<" or c.op == ">" or c.op == "<=" or c.op == ">=" then return WGA.Compare(tonumber(v) or 0, c.op, tonumber(want) or 0) end
    return v == want
  end
  if type(v) == "boolean" then
    local want = c.value
    if type(want) ~= "boolean" then want = (tonumber(want) or 0) ~= 0 end
    if c.op == "~=" then return v ~= want end
    return v == want
  end
  return WGA.Compare(v, c.op, c.value)
end

-- Devuelve la tabla de cambios activos y dispara sonidos/mensajes al entrar
local function evaluateConditions(data, display, now, id)
  local out = nil
  local prev = display.condActive or {}
  local cur = {}
  local lastPass = false
  for ci, c in ipairs(data.conditions) do
    local function check(k)
      if k.var == "code" then
        WGA.MakeEnv(id).aura_env.state = display
        return WGA.RunCode(k.codeCheck, id, "check" .. ci, display.triggerStates) and true or false
      end
      local idx = k.trigger or 1
      local st = (idx == (display.dynamicIndex or 1)) and display or (display.triggerStates and display.triggerStates[idx])
      local result = display.triggerResults and display.triggerResults[idx]
      return testCondition(k, condValue(k.var, st, result, now, k.field))
    end
    -- una comprobación puede ser un grupo { checks = {...}, combine = "and" | "or" }, dentro de otro si hace falta
    local function verify(k, depth)
      if type(k.checks) ~= "table" then return check(k) end
      if depth > 6 or #k.checks == 0 then return false end
      for _, x in ipairs(k.checks) do
        local r = verify(x, depth + 1)
        if k.combine == "or" then if r then return true end elseif not r then return false end
      end
      return k.combine ~= "or"
    end
    local pass = check(c)
    if type(c.extra) == "table" then
      for _, k in ipairs(c.extra) do
        if c.combine == "or" then pass = pass or verify(k, 0) else pass = pass and verify(k, 0) end
      end
    end
    if c.elseIf and ci > 1 and lastPass then pass = false end
    if not c.elseIf then lastPass = pass else lastPass = lastPass or pass end
    if pass then
      cur[ci] = true
      out = out or {}
      for _, ch in ipairs(c.changes) do
        if ch.prop == "sound" or ch.prop == "message" or ch.prop == "code" then
          local again = prev[ci] and ch.prop == "sound" and (tonumber(ch.every) or 0) > 0 and now >= (display.loops and display.loops[ch] or 0)
          if (not prev[ci] or again) and not display.preview and not (WGA.IsOptionsOpen and WGA.IsOptionsOpen()) then
            if ch.prop == "sound" then
              C.PlaySound(ch.value, ch.channel)
              if (tonumber(ch.every) or 0) > 0 then display.loops = display.loops or {}; display.loops[ch] = now + ch.every end
            elseif ch.prop == "code" then WGA.MakeEnv(id).aura_env.state = display; WGA.RunChunk(ch.value, id, "condition" .. ci)
            else sendMessage(WGA.FormatText(ch.value, display, now), ch.channel, WGA.FormatText(ch.dest or "", display, now)) end
          end
        else
          out[ch.prop] = ch.value
        end
      end
    end
  end
  display.condActive = cur
  return out
end

---------------------------------------------------------------------------
-- Evaluación de una aura
---------------------------------------------------------------------------
local function evaluate(id, data, now)
  local results = {}
  local tr = data.triggers
  for i = 1, #tr do
    local t = tr[i]
    local fn = WGA.TriggerTypes[t.type]
    local r = { active = false }
    if t.type == "custom" then WGA.NotifyWatchers(id, i, t, results, now) end
    if fn then
      local ok, active, st, clones = pcall(fn, t, now, id, i)
      if ok then
        r.active, r.state, r.clones = active and true or false, st, clones
      else
        WGA.ReportError(id, "trigger" .. i, active)
      end
    end
    results[i] = r
  end
  if not combine(data, results, id) then return nil end
  local dyn = tr.dynamic or 1
  if dyn == 0 or not results[dyn] then
    dyn = 1
    for i = 1, #tr do if results[i].active then dyn = i break end end
  end
  local base = results[dyn]
  local progress = (data.progressFrom or 0) > 0 and results[data.progressFrom] and results[data.progressFrom].state
  local iconState = (data.iconFrom or 0) > 0 and results[data.iconFrom] and results[data.iconFrom].state
  local list = {}
  local triggerStates = {}
  for i = 1, #tr do triggerStates[i] = results[i].active and results[i].state or nil end
  local sources = base.clones or { base.state or {} }
  for _, st in ipairs(sources) do
    local s = {}
    for k, v in pairs(st) do s[k] = v end
    s.cloneKey = base.clones and (st.cloneKey or tostring(_)) or ""
    s.dynamicIndex = dyn
    s.triggerStates = triggerStates
    s.triggerResults = results
    s.id = id
    if progress then s.duration, s.expires, s.value, s.max, s.percent = progress.duration, progress.expires, progress.value, progress.max, progress.percent end
    local dt = tr[dyn]
    if dt.type == "custom" and dt.overlayCode and dt.overlayCode ~= "" then
      WGA.MakeEnv(id).aura_env.state = s
      local o = { WGA.RunCode(dt.overlayCode, id, "overlay" .. dyn, s) }
      if o[1] then s.overlays = { o } end
    end
    if iconState and iconState.icon then s.icon = iconState.icon end
    -- icono automático o manual
    if (data.regionType == "icon" or data.regionType == "bar") and (not data.autoIcon or not s.icon) and data.icon ~= "" then
      s.icon = WGA.IconOf(data.icon)
    end
    s.icon = s.icon or WGA.QUESTION_ICON
    list[#list + 1] = s
  end
  if textsUseCustom(data) and data.customText and data.customText ~= "" then
    for _, s in ipairs(list) do
      WGA.MakeEnv(id).aura_env.state = s
      s.custom = { WGA.RunCode(data.customText, id, "customText", s) }
    end
  end
  return list
end

---------------------------------------------------------------------------
-- Ciclo principal
---------------------------------------------------------------------------
local driver = CreateFrame("Frame", "WGAurasDriver", UIParent)
WGA.driver = driver
local acc, force, started = 0, true, false
WGA.MIN_INTERVAL = 0.025
local fpsTime, fpsLow = 0, false
function WGA.LowFPS()
  if not WGA.db or WGA.db.saver == false or not GetFramerate then return false end
  local now = GetTime()
  if now - fpsTime > 1 then
    fpsTime = now
    local fps = GetFramerate() or 60
    fpsLow = fps > 0 and fps < (fpsLow and 28 or 22)
  end
  return fpsLow
end

---------------------------------------------------------------------------
-- Motor por eventos: cada aura se revisa solo cuando llega un evento que le
-- importa, cuando vence uno de sus tiempos o cuando toca su revisión periódica.
-- Las auras visibles con tiempo se redibujan sin volver a revisar activadores.
---------------------------------------------------------------------------
local dirty = { all = true, cats = {} }
WGA.FULL_INTERVAL = 1.0     -- revisión completa de seguridad
WGA.POLL_INTERVAL = 0.2     -- activadores que no tienen eventos (alcance, estadísticas...)
WGA.eventDriven = true
local nextCheck = {}        -- [id] = momento de la próxima revisión obligada
local catCache = {}         -- [id] = { cats = {...}, units = {...}, poll = número o nil }
WGA.engineStats = { evaluated = 0, refreshed = 0, skipped = 0 }

function WGA.RequestUpdate(cat, unit)
  force = true
  if not cat then dirty.all = true return end
  local c = dirty.cats[cat]
  if unit and c ~= true then
    c = c or {}
    c[unit] = true
    dirty.cats[cat] = c
  else
    dirty.cats[cat] = true
  end
end

local TYPE_CAT = { aura = "aura", cooldown = "cooldown", slotcd = "cooldown", gcd = "cooldown", health = "health",
  power = "power", combo = "power", runes = "power", status = "state", conditions = "state", form = "state",
  unitinfo = "state", combatlog = "combatlog", swing = "combatlog", cast = "cast", totem = "totem", threat = "threat",
  itemcount = "items", equipment = "items", bossmod = "bossmod", known = "spells", overlay = "overlay", chat = "chat",
  currency = "items", petbehavior = "state", queued = "cooldown", groupcd = "groupcd" }
local POLL_TYPES = { range = true, stat = true, misc = true, unitinfo = true }
WGA.TYPE_CAT, WGA.POLL_TYPES = TYPE_CAT, POLL_TYPES

local function categoriesOf(id, data)
  local c = catCache[id]
  if c then return c end
  c = { cats = {}, units = {}, poll = nil }
  for i = 1, #data.triggers do
    local t = data.triggers[i]
    local ty = t.type
    if ty == "custom" then
      if t.mode == "status" and t.check ~= "event" then c.poll = math.min(c.poll or 99, math.max(0, tonumber(t.every) or 0.1))
      else c.cats.custom = true end
    else
      local cat = TYPE_CAT[ty]
      if cat then c.cats[cat] = true end
      if POLL_TYPES[ty] or t.useRemaining or (ty == "cooldown" and (t.checkRange or t.checkUsable)) then
        c.poll = math.min(c.poll or 99, WGA.POLL_INTERVAL)
      end
      if t.unit and WGA.UnitNeedsPoll(t.unit) then c.poll = math.min(c.poll or 99, WGA.POLL_INTERVAL) end
      if t.filterMark and t.filterMark ~= 0 then c.poll = math.min(c.poll or 99, WGA.POLL_INTERVAL) end
      if t.unit then c.units[t.unit] = true end
    end
  end
  if next(data.conditions) then c.cats.state = true end
  catCache[id] = c
  return c
end
local orderCache
function WGA.InvalidateCategories(id)
  orderCache = nil
  if id then catCache[id] = nil; nextCheck[id] = nil else C.wipe(catCache) end end

local MULTI = { group = true, party = true, raid = true, boss = true, arena = true, nameplate = true }
local function unitMatches(units, dirtyUnits)
  if dirtyUnits == true then return true end
  for u in pairs(units) do
    if MULTI[u] then return true end
    if dirtyUnits[u] then return true end
  end
  -- la unidad pedida puede ser un alias (target también es raidN, etc.)
  return dirtyUnits.target and (units.targettarget) and true or false
end

local function needsEval(id, data, now)
  local nc = nextCheck[id]
  if nc and now >= nc then return true end
  local c = categoriesOf(id, data)
  for cat in pairs(c.cats) do
    local d = dirty.cats[cat]
    if d then
      if cat == "aura" or cat == "health" or cat == "cast" then
        if unitMatches(c.units, d) then return true end
      else
        return true
      end
    end
  end
  return false
end

-- Próxima revisión obligada: cuando vence un tiempo o toca la revisión periódica
local function scheduleNext(id, data, list, now)
  local c = categoriesOf(id, data)
  local t = c.poll and (now + c.poll) or nil
  for _, s in ipairs(list or {}) do
    local e = s.expires
    if e and e > now and (not t or e + 0.01 < t) then t = e + 0.01 end
  end
  nextCheck[id] = t
end

local function hideAll(id)
  local states = WGA.displayStates[id]
  if states then
    for key in pairs(states) do WGA.HideRegion(id, key) end
    WGA.displayStates[id] = nil
  end
end

---------------------------------------------------------------------------
-- Perfilador: cuánto tiempo gasta cada aura (/wga perfil)
---------------------------------------------------------------------------
local clock = debugprofilestop or function() return GetTime() * 1000 end
WGA.profile = { running = false, data = {}, start = 0 }
function WGA.StartProfile()
  WGA.profile.running, WGA.profile.data, WGA.profile.start = true, {}, GetTime()
  WGA.Print(L["Perfilador iniciado. Escribe /wga perfil otra vez para ver el resultado."])
end
function WGA.ProfileReport(max)
  local p = WGA.profile
  local list, total = {}, 0
  for id, e in pairs(p.data) do list[#list + 1] = { id = id, ms = e.ms, n = e.n, peak = e.peak }; total = total + e.ms end
  table.sort(list, function(a, b) return a.ms > b.ms end)
  local secs = math.max(0.001, GetTime() - p.start)
  return list, total, secs, max
end
function WGA.StopProfile()
  local list, total, secs = WGA.ProfileReport()
  WGA.profile.running = false
  WGA.Print(string.format(L["Perfil de %.1f s: %.2f ms en total (%.2f ms por segundo)."], secs, total, total / secs))
  for i = 1, math.min(10, #list) do
    local e = list[i]
    WGA.Print(string.format("  %d. %s: %.2f ms (%.3f ms por pasada, pico %.2f ms)", i, e.id, e.ms, e.ms / math.max(1, e.n), e.peak))
  end
  return list
end
function WGA.ToggleProfile() if WGA.profile.running then return WGA.StopProfile() end WGA.StartProfile() end

-- Registro de depuración por aura (aura_env.log en el código propio)
WGA.debugLogs = {}
function WGA.Log(id, ...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  local log = WGA.debugLogs[id] or {}
  WGA.debugLogs[id] = log
  log[#log + 1] = string.format("[%.1f] %s", GetTime(), table.concat(parts, " "))
  while #log > 50 do table.remove(log, 1) end
end

local lastFull = 0
local function refreshOnly(id, data, now)
  local states = WGA.displayStates[id]
  if not states then WGA.engineStats.skipped = WGA.engineStats.skipped + 1 return end
  WGA.engineStats.refreshed = WGA.engineStats.refreshed + 1
  for key, s in pairs(states) do
    s.changes = evaluateConditions(data, s, now, id)
    WGA.ShowRegion(id, key, s, data, now)
  end
end

function WGA.UpdateAll()
  local now = GetTime()
  local db = WGA.db
  local prof = WGA.profile.running and WGA.profile.data
  local full = dirty.all or not WGA.eventDriven or WGA.unlocked or WGA.previewId ~= nil or (now - lastFull) >= WGA.FULL_INTERVAL
    or (WGA.IsOptionsOpen and WGA.IsOptionsOpen())
  if full then lastFull = now; orderCache = nil end
  local order = orderCache or WGA.IterateOrdered()
  orderCache = order
  for _, id in ipairs(order) do
    local data = db.auras[id]
    local t0 = prof and clock()
    if data and not WGA.IsGroup(data) and not full and not needsEval(id, data, now) then
      refreshOnly(id, data, now)
    elseif data and not WGA.IsGroup(data) then
      WGA.engineStats.evaluated = WGA.engineStats.evaluated + 1
      local loaded = WGA.PassesLoad(data, now) and WGA.AncestorsEnabled(data)
      if loaded and not WGA.loaded[id] then
        WGA.loaded[id] = true
        WGA.RunChunk(data.actions.init, id, "init")
        WGA.StartCustom(id, data)
      elseif not loaded and WGA.loaded[id] then
        WGA.loaded[id] = nil
        if WGA.runtime[id] then WGA.runtime[id].triggers = {} end
      end
      local list = loaded and evaluate(id, data, now) or nil
      scheduleNext(id, data, list, now)
      if WGA.sim and WGA.sim.id == id and WGA.IsOptionsOpen and WGA.IsOptionsOpen() then
        list = { WGA.SimState(data, now, id, list and list[1]) }
      elseif not list and WGA.Previewed(id) and data.enabled then
        list = { WGA.PreviewState(data, now, id) }
      end
      local old = WGA.displayStates[id] or {}
      local new = {}
      if list then
        for _, s in ipairs(list) do
          local key = s.cloneKey or ""
          local prev = old[key]
          if prev then s.condActive, s.loops = prev.condActive, prev.loops end
          s.changes = evaluateConditions(data, s, now, id)
          new[key] = s
          local wasShown = WGA.ShowRegion(id, key, s, data, now)
          local quiet = s.preview or (WGA.IsOptionsOpen and WGA.IsOptionsOpen())
          local a = data.actions.onShow
          if wasShown and not quiet and (tonumber(a.repeatEvery) or 0) > 0 and a.sound ~= "" then
            s.nextSound = (prev and prev.nextSound) or (now + a.repeatEvery)
            if now >= s.nextSound then C.PlaySound(a.sound, a.soundChannel); s.nextSound = now + a.repeatEvery end
          end
          if not wasShown and not quiet then
            if (tonumber(a.repeatEvery) or 0) > 0 then s.nextSound = now + a.repeatEvery end
            if a.glowFrame and a.glowFrame ~= "" then
              WGA.SetExternalGlow(id .. "\0" .. key, a.glowFrame, true, { unit = s.unit, type = a.glowType, color = a.glowColor, lines = 8, speed = 0.3, thickness = 2 })
            end
            if a.sound ~= "" and now - (WGA.loginTime or 0) > 3 then C.PlaySound(a.sound, a.soundChannel) end
            if a.message ~= "" then sendMessage(WGA.FormatText(a.message, s, now), a.channel, WGA.FormatText(a.dest or "", s, now)) end
            if a.code ~= "" then WGA.MakeEnv(id).aura_env.state = s; WGA.RunChunk(a.code, id, "onShow") end
          end
        end
      end
      for key, s in pairs(old) do
        if not new[key] then
          WGA.HideRegion(id, key)
          if data.actions.onShow.glowFrame ~= "" then WGA.SetExternalGlow(id .. "\0" .. key, nil, false) end
          if not s.preview and not (WGA.IsOptionsOpen and WGA.IsOptionsOpen()) then
            local a = data.actions.onHide
            if a.sound ~= "" then C.PlaySound(a.sound, a.soundChannel) end
            if a.message ~= "" then sendMessage(WGA.FormatText(a.message, s, now), a.channel, WGA.FormatText(a.dest or "", s, now)) end
            if a.code ~= "" then WGA.MakeEnv(id).aura_env.state = s; WGA.RunChunk(a.code, id, "onHide") end
          end
        end
      end
      WGA.displayStates[id] = next(new) and new or nil
    end
    if prof and t0 then
      local dt = clock() - t0
      local e = prof[id] or { ms = 0, n = 0, peak = 0 }
      prof[id] = e
      e.ms, e.n = e.ms + dt, e.n + 1
      if dt > e.peak then e.peak = dt end
    end
  end
  dirty.all = false
  C.wipe(dirty.cats)
  WGA.LayoutGroups(now)
end

driver:SetScript("OnUpdate", function(self, elapsed)
  elapsed = elapsed or arg1 or 0
  if not started then return end
  acc = acc + elapsed
  if WGA.HasListeners("FRAME_UPDATE") then WGA.ScanEvents("FRAME_UPDATE", elapsed) end
  -- varios eventos seguidos se juntan en una sola pasada; con pocos cuadros por
  -- segundo las pasadas se espacian solas para no cargar más el juego
  local slow = WGA.LowFPS()
  if (force and acc >= (slow and 0.1 or WGA.MIN_INTERVAL)) or acc >= (slow and 0.1 or WGA.UPDATE_INTERVAL) then
    acc = 0
    force = false
    WGA.UpdateAll()
  end
  WGA.Animate(elapsed)
end)

function WGA.Start()
  WGA.RebuildCombatLog()
  WGA.RebuildCustomEvents()
  if WGA.RebuildChat then WGA.RebuildChat() end
  if WGA.RebuildGroupCDWatch then WGA.RebuildGroupCDWatch() end
  started = true
  force = true
end

-- Vuelve a crear la visualización de un aura tras un cambio de opciones
function WGA.Reload(id)
  if not WGA.db then return end
  WGA.InvalidateCategories()
  hideAll(id)
  WGA.ReleaseRegions(id)
  WGA.loaded[id] = nil
  WGA.ResetRuntime(id)
  WGA.ClearCompiled(id)
  local mine = tostring(id) .. "\0"
  for k in pairs(chunks) do if string.sub(k, 1, string.len(mine)) == mine then chunks[k] = nil end end
  WGA.errors = {}
  local data = WGA.db.auras[id]
  if data and WGA.IsGroup(data) then
    local function walk(g, depth)
      if depth > 20 then return end
      for _, cid in ipairs(g.controlledChildren) do
        hideAll(cid); WGA.ReleaseRegions(cid); WGA.loaded[cid] = nil
        local c = WGA.db.auras[cid]
        if c and WGA.IsGroup(c) then walk(c, depth + 1) end
      end
    end
    walk(data, 0)
  end
  WGA.RebuildCombatLog()
  WGA.RebuildCustomEvents()
  if WGA.RebuildChat then WGA.RebuildChat() end
  if WGA.RebuildGroupCDWatch then WGA.RebuildGroupCDWatch() end
  WGA.RequestUpdate()
end

function WGA.Unload(id)
  hideAll(id)
  WGA.ReleaseRegions(id)
  WGA.loaded[id] = nil
  WGA.ResetRuntime(id)
end

function WGA.ReloadAll()
  if not WGA.db then return end
  for id in pairs(WGA.db.auras) do hideAll(id); WGA.ReleaseRegions(id); WGA.loaded[id] = nil end
  WGA.RequestUpdate()
end

-- Eventos que piden actualizar al momento, con la categoría a la que afectan
local EVENT_CATS = {
  UNIT_AURA = "aura", UNIT_HEALTH = "health", UNIT_MAXHEALTH = "health", UNIT_HEALTH_FREQUENT = "health",
  UNIT_DISPLAYPOWER = "power", UNIT_POWER = "power", UNIT_POWER_FREQUENT = "power", UNIT_MAXPOWER = "power", UNIT_MANA = "power",
  UNIT_RAGE = "power", UNIT_ENERGY = "power", UNIT_RUNIC_POWER = "power", UNIT_COMBO_POINTS = "power",
  RUNE_POWER_UPDATE = "power", RUNE_TYPE_UPDATE = "power",
  SPELL_UPDATE_COOLDOWN = "cooldown", ACTIONBAR_UPDATE_COOLDOWN = "cooldown", BAG_UPDATE_COOLDOWN = "cooldown",
  SPELL_UPDATE_USABLE = "cooldown", SPELL_UPDATE_CHARGES = "cooldown", ACTIONBAR_UPDATE_STATE = "cooldown",
  UNIT_SPELLCAST_START = "cast", UNIT_SPELLCAST_STOP = "cast", UNIT_SPELLCAST_CHANNEL_START = "cast",
  UNIT_SPELLCAST_CHANNEL_STOP = "cast", UNIT_SPELLCAST_INTERRUPTED = "cast", UNIT_SPELLCAST_FAILED = "cast",
  UNIT_SPELLCAST_DELAYED = "cast", UNIT_SPELLCAST_CHANNEL_UPDATE = "cast", UNIT_SPELLCAST_INTERRUPTIBLE = "cast",
  UNIT_SPELLCAST_NOT_INTERRUPTIBLE = "cast",
  PLAYER_TOTEM_UPDATE = "totem", UNIT_THREAT_LIST_UPDATE = "threat", UNIT_THREAT_SITUATION_UPDATE = "threat",
  BAG_UPDATE = "items", UNIT_INVENTORY_CHANGED = "items", PLAYER_EQUIPMENT_CHANGED = "items", CURRENCY_DISPLAY_UPDATE = "items",
  UPDATE_SHAPESHIFT_FORM = "state", UPDATE_SHAPESHIFT_FORMS = "state", UNIT_FLAGS = "state", PLAYER_UPDATE_RESTING = "state",
  PET_BAR_UPDATE = "state", UNIT_PET = "state", UNIT_ENTERED_VEHICLE = "state", UNIT_EXITED_VEHICLE = "state",
  LEARNED_SPELL_IN_TAB = "spells", CHARACTER_POINTS_CHANGED = "spells", PLAYER_TALENT_UPDATE = "spells", GLYPH_UPDATED = "spells",
}
-- Estos cambian la carga o muchas cosas a la vez: se revisa todo
local FULL_EVENTS = { "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE",
  "GROUP_ROSTER_UPDATE", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_LEVEL_UP", "ACTIVE_TALENT_GROUP_CHANGED",
  "PLAYER_SPECIALIZATION_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_ROLES_ASSIGNED" }
local function onEvent(event, unit)
  if event == "UNIT_AURA" then WGA.InvalidateAuraCache(unit)
  elseif event == "PLAYER_TARGET_CHANGED" then WGA.InvalidateAuraCache("target")
  elseif event == "PLAYER_FOCUS_CHANGED" then WGA.InvalidateAuraCache("focus")
  elseif event == "UNIT_PET" then WGA.InvalidateAuraCache("pet")
  elseif event == "PLAYER_ENTERING_WORLD" or string.find(event, "ROSTER") or string.find(event, "PARTY") or string.find(event, "NAME_PLATE") then
    WGA.InvalidateAuraCache()
  end
  local cat = EVENT_CATS[event]
  if cat then
    WGA.RequestUpdate(cat, type(unit) == "string" and unit or nil)
    if cat == "aura" and unit == "player" then WGA.RequestUpdate("state") end
    if event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_INVENTORY_CHANGED" then WGA.RequestUpdate("cooldown") end
    if cat == "spells" then WGA.RequestUpdate() end
  else
    WGA.RequestUpdate()
  end
end
for e in pairs(EVENT_CATS) do WGA.RegisterEvent(e, onEvent) end
for _, e in ipairs(FULL_EVENTS) do WGA.RegisterEvent(e, onEvent) end

-- Estado de ejemplo para colocar auras mientras están desbloqueadas
function WGA.PreviewState(data, now, id)
  local tr = data.triggers and data.triggers[1] or {}
  local icon = (data.icon ~= nil and data.icon ~= "") and data.icon or nil
  if not icon and tr.type == "aura" then
    local list = WGA.ParseList(tr.names)
    if list[1] then icon = C.SpellIcon(list[1].id or list[1].name) end
  elseif not icon and tr.type == "cooldown" and tr.spell ~= "" then
    local key = tonumber(tr.spell) or tr.spell
    icon = tr.isItem and select(2, C.ItemInfo(key)) or C.SpellIcon(key)
  end
  local cycle = 10
  return {
    preview = true, id = id, cloneKey = "", name = id, icon = icon or WGA.QUESTION_ICON,
    stacks = 3, duration = cycle, expires = now + cycle - (now % cycle),
    value = 70, max = 100, percent = 70, unitName = UnitName("player"),
  }
end
