-- WarGames Auras - más activadores: moneda, comportamiento de mascota,
-- acción en cola, tipo de objeto equipado y reutilizaciones de compañeros
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local T = WGA.TriggerTypes
local QUESTION = WGA.QUESTION_ICON

local D = WGA.triggerDefaults
D.currency = { type = "currency", currency = "", op = ">=", value = 0 }
D.petbehavior = { type = "petbehavior", behavior = "passive" }
D.queued = { type = "queued", spell = "" }
D.itemtype = { type = "itemtype", itemType = "" }
D.groupcd = { type = "groupcd", spells = "", show = "ready", multi = "clone" }

local function compare(a, op, b) return WGA.Compare(a, op, b) end

---------------------------------------------------------------------------
-- Moneda (honor, arena, emblemas, monedas de 4.x+)
---------------------------------------------------------------------------
local function currencyInfo(key)
  local k = string.lower(C.trim(key or ""))
  if k == "" then return nil end
  if k == "honor" or k == "honor points" then
    if GetHonorCurrency then return L["Puntos de honor"], GetHonorCurrency() or 0, "Interface\\PVPFrame\\PVP-Currency-" .. (UnitFactionGroup("player") or "Alliance") end
  elseif k == "arena" or k == "arena points" then
    if GetArenaCurrency then return L["Puntos de arena"], GetArenaCurrency() or 0, "Interface\\PVPFrame\\PVP-ArenaPoints-Icon" end
  end
  local id = tonumber(k)
  if id and GetCurrencyInfo then
    local name, amount, icon = GetCurrencyInfo(id)
    if name and name ~= "" then
      if icon and type(icon) == "string" and not string.find(icon, "\\", 1, true) then icon = "Interface\\Icons\\" .. icon end
      return name, amount or 0, icon
    end
  end
  if GetCurrencyListSize and GetCurrencyListInfo then
    for i = 1, GetCurrencyListSize() do
      local name, isHeader, _, _, _, count, _, icon = GetCurrencyListInfo(i)
      if name and not isHeader and (string.lower(name) == k) then return name, count or 0, icon end
    end
  end
  -- en 2.4.3 los emblemas son objetos
  local count = GetItemCount and GetItemCount(tonumber(key) or key, true)
  if count and count > 0 then
    local name, icon = C.ItemInfo(tonumber(key) or key)
    return name or key, count, icon
  end
  return nil
end
WGA.CurrencyInfo = currencyInfo
T.currency = function(tr)
  local name, amount, icon = currencyInfo(tr.currency)
  if not name then return false end
  return compare(amount, tr.op, tr.value), { name = name, icon = icon or QUESTION, stacks = amount, value = amount }
end

---------------------------------------------------------------------------
-- Comportamiento de la mascota
---------------------------------------------------------------------------
local BEHAVIORS = { aggressive = "PET_MODE_AGGRESSIVE", defensive = "PET_MODE_DEFENSIVE", passive = "PET_MODE_PASSIVE", assist = "PET_MODE_ASSIST" }
T.petbehavior = function(tr)
  if not UnitExists("pet") or not GetPetActionInfo then return false end
  local want = BEHAVIORS[tr.behavior or "passive"]
  for i = 1, 10 do
    local name, _, icon, isToken, isActive = GetPetActionInfo(i)
    if name == want and isActive then
      if isToken and _G[icon] then icon = _G[icon] end
      return true, { name = _G[name] or name, icon = icon or QUESTION, stacks = 0 }
    end
  end
  return false
end

---------------------------------------------------------------------------
-- Acción en cola (golpe heroico, rajar y similares)
---------------------------------------------------------------------------
T.queued = function(tr)
  local spell = C.trim(tr.spell or "")
  if spell == "" or not IsCurrentSpell then return false end
  local key = tonumber(spell) or spell
  local ok, cur = pcall(IsCurrentSpell, key)
  if not ok or not cur then return false end
  return true, { name = C.SpellName(key) or spell, icon = C.SpellIcon(key) or QUESTION, stacks = 0 }
end

---------------------------------------------------------------------------
-- Tipo de objeto equipado (escudo, arma de dos manos, varita...)
---------------------------------------------------------------------------
T.itemtype = function(tr)
  local list = C.split(tr.itemType or "", ",")
  if #list == 0 or not IsEquippedItemType then return false end
  for _, t in ipairs(list) do
    if IsEquippedItemType(t) then return true, { name = t, icon = QUESTION, stacks = 0 } end
  end
  return false
end

---------------------------------------------------------------------------
-- Reutilizaciones de compañeros con WG Auras (se comparten por mensajes de addon)
---------------------------------------------------------------------------
local PREFIX = "WGAurasCD"
if RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix, PREFIX) end
local groupCDs = {}   -- [jugador] = { [hechizo] = { start, duration, icon } }
WGA.groupCDs = groupCDs
local watched = {}    -- hechizos propios que alguien vigila (de todas las auras)

function WGA.RebuildGroupCDWatch()
  C.wipe(watched)
  if not WGA.db then return end
  for _, data in pairs(WGA.db.auras) do
    for _, t in ipairs(data.triggers or {}) do
      if t.type == "groupcd" then
        for _, e in ipairs(WGA.ParseList(t.spells)) do
          local name = e.id and C.SpellName(e.id) or e.name
          if name then watched[string.lower(name)] = true end
        end
      end
    end
  end
end

local function channel()
  local kind = C.GroupInfo()
  if kind == "raid" then return "RAID" elseif kind == "party" then return "PARTY" end
  return nil
end
local lastSent = {}
local function broadcast()
  local ch = channel()
  if not ch or not next(watched) then return end
  for lname in pairs(watched) do
    local start, duration = C.SpellCooldown(lname)
    if start then
      local key = lname .. ":" .. tostring(start)
      if lastSent[lname] ~= key and (duration or 0) > 1.6 then
        lastSent[lname] = key
        local rem = math.max(0, start + duration - GetTime())
        if SendAddonMessage then pcall(SendAddonMessage, PREFIX, string.format("%s\t%.1f\t%.1f", lname, rem, duration), ch) end
      end
    end
  end
end
WGA.RegisterEvent("SPELL_UPDATE_COOLDOWN", function() if next(watched) then broadcast() end end)
WGA.RegisterEvent("CHAT_MSG_ADDON", function(_, prefix, msg, _, sender)
  if prefix ~= PREFIX or type(msg) ~= "string" then return end
  local spell, rem, dur = string.match(msg, "^([^\t]+)\t([%d%.]+)\t([%d%.]+)$")
  if not spell then return end
  sender = string.match(sender or "", "^([^%-]+)") or sender
  groupCDs[sender] = groupCDs[sender] or {}
  groupCDs[sender][spell] = { start = GetTime() + tonumber(rem) - tonumber(dur), duration = tonumber(dur) }
  WGA.RequestUpdate("groupcd")
end)
function WGA.ReceiveGroupCD(sender, spell, remaining, duration)
  groupCDs[sender] = groupCDs[sender] or {}
  groupCDs[sender][string.lower(spell)] = { start = GetTime() + remaining - duration, duration = duration }
  WGA.RequestUpdate("groupcd")
end

T.groupcd = function(tr, now)
  local list = WGA.ParseList(tr.spells)
  if #list == 0 then return false end
  local clones, first
  for player, spells in pairs(groupCDs) do
    for _, e in ipairs(list) do
      local name = e.id and C.SpellName(e.id) or e.name
      local cd = name and spells[string.lower(name)]
      if cd then
        local ready = now >= cd.start + cd.duration
        if tr.show == "always" or (tr.show == "ready" and ready) or (tr.show == "cooldown" and not ready) then
          local st = { name = player, icon = C.SpellIcon(e.id or name) or QUESTION, stacks = 0, unitName = player,
            duration = ready and 0 or cd.duration, expires = ready and 0 or (cd.start + cd.duration), cloneKey = player .. ":" .. name,
            inactive = not ready }
          first = first or st
          clones = clones or {}
          clones[#clones + 1] = st
        end
      end
    end
  end
  if not first then return false end
  if tr.multi ~= "clone" then return true, first end
  table.sort(clones, function(a, b) return a.cloneKey < b.cloneKey end)
  return true, clones[1], clones
end

---------------------------------------------------------------------------
-- Tipos disponibles
---------------------------------------------------------------------------
local baseAvailable = WGA.AvailableTriggerTypes
function WGA.AvailableTriggerTypes()
  local list = baseAvailable()
  local extra = {
    { "currency", L["Moneda (honor, arena, emblemas...)"] },
    { "itemtype", L["Tipo de objeto equipado"] },
    { "queued", L["Acción en cola"] },
    { "groupcd", L["Reutilizaciones de compañeros (WG Auras)"] },
  }
  if GetPetActionInfo then table.insert(extra, 2, { "petbehavior", L["Comportamiento de la mascota"] }) end
  for _, e in ipairs(extra) do table.insert(list, #list, e) end
  return list
end
