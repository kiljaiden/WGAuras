-- WarGames Auras - capa de compatibilidad entre clientes
-- Una sola base de código para 2.4.3, 3.3.5, 4.3.4, 5.4.8 y 7.3.5.
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = {}
WGA.Compat = C

local version = GetBuildInfo and GetBuildInfo() or "3.3.5"
C.version = version
C.major = tonumber(string.match(version, "^(%d+)")) or 3
local MAJOR = C.major

-- Extensiones opcionales del cliente (AwesomeWotlk en 3.3.5, AwesomeTBC en 2.4.3):
-- agregan unidades de placas de nombre. WG Auras funciona igual sin ellas.
C.hasNameplateUnits = (type(C_NamePlate) == "table" and type(C_NamePlate.GetNamePlateForUnit) == "function") or MAJOR >= 7
C.hasBossUnits = MAJOR >= 4 or (MAJOR == 3)
C.hasFocus = true
C.hasSpellIdOnAuras = UnitAura ~= nil
C.hasTotems = GetTotemInfo ~= nil
C.hasRunes = GetRuneCooldown ~= nil
C.hasThreat = UnitDetailedThreatSituation ~= nil
C.hasCastInfo = UnitCastingInfo ~= nil
C.hasPowerTypes = UnitPower ~= nil
C.hasVehicles = UnitInVehicle ~= nil
C.hasCharges = GetSpellCharges ~= nil

---------------------------------------------------------------------------
-- utilidades de Lua que algunos clientes no traen
---------------------------------------------------------------------------
function C.wipe(t)
  for k in pairs(t) do t[k] = nil end
  return t
end

function C.trim(s)
  if type(s) ~= "string" then return "" end
  return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

function C.split(s, sep)
  local out = {}
  for part in string.gmatch(s or "", "[^" .. (sep or ",") .. "]+") do
    part = C.trim(part)
    if part ~= "" then out[#out + 1] = part end
  end
  return out
end

function C.SetColorTexture(tex, r, g, b, a)
  if tex.SetColorTexture then
    tex:SetColorTexture(r, g, b, a or 1)
  else
    tex:SetTexture(r, g, b, a or 1)
  end
end

function C.Desaturate(tex, on)
  if tex.SetDesaturated then pcall(tex.SetDesaturated, tex, on and true or false) end
end

function C.SetMinResize(frame, w, h)
  if frame.SetResizeBounds then frame:SetResizeBounds(w, h)
  elseif frame.SetMinResize then frame:SetMinResize(w, h) end
end

function C.SafeRegisterEvent(frame, event)
  return pcall(frame.RegisterEvent, frame, event)
end

function C.PlaySound(path, channel)
  if not path or path == "" then return end
  if MAJOR >= 3 then pcall(PlaySoundFile, path, channel or "Master") else pcall(PlaySoundFile, path) end
end

-- Dificultad de la instancia: "normal", "heroic", "10", "25", "10h", "25h", "challenge", "lfr" o "none"
-- Id del mapa donde está el jugador, aunque tenga abierto el mapa de otra zona
local zoneId
function C.ZoneId(refresh)
  if refresh or not zoneId then
    if GetCurrentMapAreaID then
      if not (WorldMapFrame and WorldMapFrame.IsShown and WorldMapFrame:IsShown()) then
        if SetMapToCurrentZone then pcall(SetMapToCurrentZone) end
        zoneId = tonumber(GetCurrentMapAreaID()) or zoneId
      end
    elseif C_Map and C_Map.GetBestMapForUnit then zoneId = C_Map.GetBestMapForUnit("player") end
  end
  return zoneId or 0
end

-- Tamaño del sitio: "none", "party", "ten", "twenty", "twentyfive", "fortyman", "pvp" o "arena"
function C.InstanceSize()
  local inInstance, kind = IsInInstance()
  if not inInstance or not kind then return "none" end
  if kind ~= "raid" then return kind end
  local max = GetInstanceInfo and tonumber((select(5, GetInstanceInfo())))
  if max == 10 then return "ten" elseif max == 20 then return "twenty" elseif max == 40 then return "fortyman" elseif max == 25 then return "twentyfive" end
  local d = C.Difficulty()
  return (d == "10" or d == "10h") and "ten" or "twentyfive"
end

function C.Difficulty()
  local inInstance, kind = IsInInstance()
  if not inInstance then return "none" end
  local diff
  if GetInstanceInfo then diff = select(3, GetInstanceInfo()) end
  diff = tonumber(diff) or (GetInstanceDifficulty and GetInstanceDifficulty()) or 1
  if kind == "raid" then
    if MAJOR >= 4 then
      local map = { [3] = "10", [4] = "25", [5] = "10h", [6] = "25h", [7] = "lfr", [14] = "normal", [15] = "heroic", [16] = "mythic", [17] = "lfr" }
      return map[diff] or "normal"
    end
    local map = { [1] = "10", [2] = "25", [3] = "10h", [4] = "25h" }
    return map[diff] or "10"
  end
  if MAJOR >= 4 then
    local map = { [1] = "normal", [2] = "heroic", [8] = "challenge", [23] = "mythic" }
    return map[diff] or "normal"
  end
  return diff >= 2 and "heroic" or "normal"
end

---------------------------------------------------------------------------
-- Auras: devuelve name, icon, count, debuffType, duration, expirationTime, caster, spellId
---------------------------------------------------------------------------
function C.UnitAura(unit, index, harmful)
  if UnitAura then
    local name, _, icon, count, dtype, duration, expires, caster, stealable, _, spellId =
      UnitAura(unit, index, harmful and "HARMFUL" or "HELPFUL")
    if not name then return nil end
    return name, icon, count or 0, dtype, duration or 0, expires or 0, caster, spellId, stealable
  end
  -- 2.4.3: funciones separadas, tiempo restante en vez de expiración, sin lanzador ni ID.
  local name, icon, count, dtype, duration, timeLeft, _
  if harmful then
    name, _, icon, count, dtype, duration, timeLeft = UnitDebuff(unit, index)
  else
    name, _, icon, count, duration, timeLeft = UnitBuff(unit, index)
  end
  if not name then return nil end
  local expires, caster = 0, nil
  if timeLeft and timeLeft > 0 then
    expires = GetTime() + timeLeft
    caster = "player" -- en 2.4.3 solo tus propias auras traen tiempo restante
  end
  return name, icon, count or 0, dtype, duration or 0, expires, caster, nil, nil
end

-- Lee el texto de ayuda de un aura con un tooltip oculto y saca sus números
local scanTip
function C.AuraTooltip(unit, index, harmful)
  if not index then return "", nil, nil, nil end
  if not scanTip then
    scanTip = CreateFrame("GameTooltip", "WGAurasScanTooltip", nil, "GameTooltipTemplate")
    if scanTip.SetOwner then scanTip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE") end
  end
  if scanTip.ClearLines then scanTip:ClearLines() end
  if scanTip.SetOwner then scanTip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE") end
  local ok = pcall(harmful and scanTip.SetUnitDebuff or scanTip.SetUnitBuff, scanTip, unit, index)
  if not ok then return "", nil, nil, nil end
  local line = _G["WGAurasScanTooltipTextLeft2"]
  local text = line and line.GetText and line:GetText() or ""
  text = text or ""
  local nums = {}
  for num in string.gmatch(text, "%d[%d%.,]*") do
    local clean = string.gsub(num, ",", "")
    clean = string.gsub(clean, "%.$", "")
    nums[#nums + 1] = tonumber(clean)
    if #nums == 3 then break end
  end
  return text, nums[1], nums[2], nums[3]
end

-- Alcance de un miembro del grupo (si el cliente lo permite)
function C.UnitInRange(unit)
  if unit == "player" then return true end
  if UnitInRange then
    local inRange, checked = UnitInRange(unit)
    if checked == false then return true end
    return inRange and true or false
  end
  if CheckInteractDistance then return CheckInteractDistance(unit, 4) and true or false end
  return true
end

---------------------------------------------------------------------------
-- Poder
---------------------------------------------------------------------------
function C.UnitPower(unit, ptype)
  if UnitPower then
    if ptype then return UnitPower(unit, ptype) or 0 end
    return UnitPower(unit) or 0
  end
  return UnitMana(unit) or 0
end

function C.UnitPowerMax(unit, ptype)
  if UnitPowerMax then
    if ptype then return UnitPowerMax(unit, ptype) or 0 end
    return UnitPowerMax(unit) or 0
  end
  return UnitManaMax(unit) or 0
end

-- tipos de poder disponibles en este cliente: { valor, nombre }
function C.PowerTypes()
  local list = { { -1, "Actual" }, { 0, "Maná" }, { 1, "Ira" }, { 3, "Energía" } }
  if MAJOR >= 3 then list[#list + 1] = { 2, "Enfoque" } end
  if MAJOR >= 3 then list[#list + 1] = { 6, "Poder rúnico" } end
  if MAJOR >= 4 then
    list[#list + 1] = { 7, "Fragmentos de alma" }
    list[#list + 1] = { 8, "Poder lunar/Eclipse" }
    list[#list + 1] = { 9, "Poder sagrado" }
    list[#list + 1] = { 10, "Poder alternativo (jefes)" }
  end
  if MAJOR >= 5 then
    list[#list + 1] = { 12, "Chi" }
    list[#list + 1] = { 13, "Orbes de sombra / Locura" }
  end
  if MAJOR >= 7 then
    list[#list + 1] = { 4, "Puntos de combo" }
    list[#list + 1] = { 11, "Maelstrom" }
    list[#list + 1] = { 16, "Cargas arcanas" }
    list[#list + 1] = { 17, "Furia" }
    list[#list + 1] = { 18, "Dolor" }
  end
  return list
end

function C.ComboPoints()
  if MAJOR >= 6 and UnitPower then return UnitPower("player", 4) or 0, UnitPowerMax("player", 4) or 5 end
  if GetComboPoints then return GetComboPoints("player", "target") or 0, 5 end
  return 0, 5
end

---------------------------------------------------------------------------
-- Hechizos y objetos
---------------------------------------------------------------------------
function C.SpellName(spell)
  if type(spell) == "number" then return (GetSpellInfo(spell)) end
  return spell
end

function C.SpellIcon(spell)
  if spell == nil or spell == "" then return nil end
  local _, _, icon = GetSpellInfo(spell)
  return icon
end

function C.ItemInfo(item)
  if item == nil or item == "" then return nil end
  local name, link, _, _, _, _, _, _, _, icon = GetItemInfo(item)
  local id
  if link then id = tonumber(string.match(link, "item:(%d+)")) end
  return name, icon, id
end

local function isEnabled(v) return v and v ~= 0 end

-- start, duration, enabled, charges, maxCharges
function C.SpellCooldown(spell)
  local name = C.SpellName(spell)
  if not name then return nil end
  local ok, start, duration, enabled = pcall(GetSpellCooldown, name)
  if not ok or start == nil then return nil end
  if GetSpellCharges then
    local ok2, charges, maxCharges, cStart, cDuration = pcall(GetSpellCharges, name)
    if ok2 and charges and maxCharges and maxCharges > 1 then
      if charges == 0 and cStart then return cStart, cDuration, true, charges, maxCharges end
      return 0, 0, true, charges, maxCharges, cStart, cDuration
    end
  end
  return start, duration, isEnabled(enabled), nil, nil
end

local function bagItemCooldown(itemId)
  if GetContainerNumSlots and GetContainerItemLink and GetContainerItemCooldown then
    for bag = 0, 4 do
      for slot = 1, (GetContainerNumSlots(bag) or 0) do
        local link = GetContainerItemLink(bag, slot)
        if link and tonumber(string.match(link, "item:(%d+)")) == itemId then
          return GetContainerItemCooldown(bag, slot)
        end
      end
    end
  end
  if GetInventoryItemLink and GetInventoryItemCooldown then
    for slot = 1, 19 do
      local link = GetInventoryItemLink("player", slot)
      if link and tonumber(string.match(link, "item:(%d+)")) == itemId then
        return GetInventoryItemCooldown("player", slot)
      end
    end
  end
  return nil
end

function C.ItemCooldown(item)
  local _, _, id = C.ItemInfo(item)
  id = id or tonumber(item)
  if not id then return nil end
  if GetItemCooldown then
    local ok, start, duration, enabled = pcall(GetItemCooldown, id)
    if ok and start then return start, duration, isEnabled(enabled) end
  end
  local start, duration, enabled = bagItemCooldown(id)
  if start then return start, duration, isEnabled(enabled) end
  return nil
end

function C.IsUsableSpell(spell)
  local name = C.SpellName(spell)
  if not name or not IsUsableSpell then return true, false end
  local ok, usable, noMana = pcall(IsUsableSpell, name)
  if not ok then return true, false end
  return usable and true or false, noMana and true or false
end

function C.SpellInRange(spell, unit)
  local name = C.SpellName(spell)
  if not name or not IsSpellInRange or not UnitExists(unit) then return nil end
  local ok, r = pcall(IsSpellInRange, name, unit)
  if not ok or r == nil then return nil end
  return r == 1 or r == true
end

---------------------------------------------------------------------------
-- Lanzamientos: name, icon, startSec, endSec, notInterruptible, isChannel
---------------------------------------------------------------------------
function C.UnitCast(unit)
  if UnitCastingInfo then
    local name, _, _, icon, startMs, endMs, _, _, notInt = UnitCastingInfo(unit)
    if name then return name, icon, startMs / 1000, endMs / 1000, notInt and true or false, false end
  end
  if UnitChannelInfo then
    local name, _, _, icon, startMs, endMs, _, notInt = UnitChannelInfo(unit)
    if name then return name, icon, startMs / 1000, endMs / 1000, notInt and true or false, true end
  end
  return nil
end

---------------------------------------------------------------------------
-- Registro de combate: devuelve una tabla normalizada para cualquier cliente
---------------------------------------------------------------------------
function C.ParseCombatLog(...)
  local e, _ = {}, nil
  if MAJOR >= 4 then
    -- 4.2+: timestamp, event, hideCaster, srcGUID, srcName, srcFlags, srcRaidFlags,
    --       dstGUID, dstName, dstFlags, dstRaidFlags, ...
    e.timestamp, e.subevent, _, e.sourceGUID, e.sourceName, e.sourceFlags, _,
      e.destGUID, e.destName, e.destFlags, _ = ...
    e.offset = 12
  else
    -- 2.4.3 / 3.3.5: timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...
    e.timestamp, e.subevent, e.sourceGUID, e.sourceName, e.sourceFlags,
      e.destGUID, e.destName, e.destFlags = ...
    e.offset = 9
  end
  local sub = e.subevent or ""
  if string.find(sub, "^SPELL") or string.find(sub, "^RANGE") or sub == "DAMAGE_SHIELD" or sub == "DAMAGE_SPLIT" then
    e.spellId, e.spellName, e.spellSchool = select(e.offset, ...)
    local a1, a2, a3, a4 = select(e.offset + 3, ...)
    if string.find(sub, "_DAMAGE$") then
      e.amount = a1
      if MAJOR >= 3 then e.overkill = (tonumber(a2) or -1) > 0 and a2 or nil; e.critical = select(e.offset + 9, ...)
      else e.critical = select(e.offset + 8, ...) end
    elseif string.find(sub, "_HEAL$") then
      e.amount = a1
      if MAJOR >= 3 then e.overheal = a2; e.critical = MAJOR >= 4 and select(e.offset + 7, ...) or a4 else e.critical = a2 end
    elseif string.find(sub, "AURA_APPLIED_DOSE$") or string.find(sub, "AURA_REMOVED_DOSE$") then e.amount = a2
    elseif string.find(sub, "_MISSED$") then e.missType = a1 end
    e.school = a3 and nil
    e.extraSpellId = (string.find(sub, "_INTERRUPT$") or string.find(sub, "_DISPEL$")) and a1 or nil
    e.extraSpellName = e.extraSpellId and a2 or nil
    e.auraType = string.find(sub, "^SPELL_AURA") and a1 or nil
    e.unused = a4
  elseif string.find(sub, "^SWING_DAMAGE") then
    e.amount = select(e.offset, ...)
    e.spellSchool = 1
    if MAJOR >= 3 then
      local over = select(e.offset + 1, ...)   -- a una variable: select devuelve también lo que sigue
      over = tonumber(over)
      e.overkill = over and over > 0 and over or nil
      e.critical = select(e.offset + 6, ...)
    else e.critical = select(e.offset + 5, ...) end
  elseif sub == "SWING_MISSED" then
    e.missType = select(e.offset, ...)
  end
  return e
end

---------------------------------------------------------------------------
-- Grupo
---------------------------------------------------------------------------
function C.GroupInfo()
  if IsInRaid and GetNumGroupMembers then
    local n = GetNumGroupMembers() or 0
    if IsInRaid() then return "raid", n end
    if n > 0 then return "party", n - 1 end
    return "solo", 0
  end
  local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
  if raid > 0 then return "raid", raid end
  local party = GetNumPartyMembers and GetNumPartyMembers() or 0
  if party > 0 then return "party", party end
  return "solo", 0
end

-- lista de unidades para "grupo"
function C.GroupUnits(out)
  out = C.wipe(out or {})
  local kind, n = C.GroupInfo()
  if kind == "raid" then
    for i = 1, n do out[#out + 1] = "raid" .. i end
  else
    out[1] = "player"
    if kind == "party" then for i = 1, n do out[#out + 1] = "party" .. i end end
  end
  return out
end

function C.NameplateUnits(out)
  out = C.wipe(out or {})
  if not C.hasNameplateUnits then return out end
  for i = 1, 40 do
    local u = "nameplate" .. i
    if UnitExists(u) then out[#out + 1] = u end
  end
  return out
end

---------------------------------------------------------------------------
-- Especialización (1..4) y clase
---------------------------------------------------------------------------
function C.SpecIndex()
  if GetSpecialization then return GetSpecialization() or 0 end
  if GetPrimaryTalentTree then return GetPrimaryTalentTree() or 0 end
  if GetNumTalentTabs and GetTalentTabInfo then
    local best, bestPoints = 0, 0
    for i = 1, (GetNumTalentTabs() or 0) do
      local _, _, points = GetTalentTabInfo(i)
      points = tonumber(points) or 0
      if points > bestPoints then best, bestPoints = i, points end
    end
    return best
  end
  return 0
end

function C.Classes()
  local list = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
  if MAJOR >= 3 then list[#list + 1] = "DEATHKNIGHT" end
  if MAJOR >= 5 then list[#list + 1] = "MONK" end
  if MAJOR >= 7 then list[#list + 1] = "DEMONHUNTER" end
  return list
end

---------------------------------------------------------------------------
-- Marcos de reutilización
---------------------------------------------------------------------------
function C.CreateCooldown(parent)
  local ok, cd = pcall(CreateFrame, "Cooldown", nil, parent, "CooldownFrameTemplate")
  if not ok or not cd then cd = CreateFrame("Cooldown", nil, parent) end
  if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
  if cd.SetDrawEdge then pcall(cd.SetDrawEdge, cd, false) end
  return cd
end

function C.ClearCooldown(cd)
  if cd.Clear then cd:Clear() else cd:SetCooldown(0, 0) end
  cd:Hide()
end

function C.IsMounted() return IsMounted and IsMounted() and true or false end
function C.InVehicle() return UnitInVehicle and UnitInVehicle("player") and true or false end
function C.IsFlying() return IsFlying and IsFlying() and true or false end
function C.IsSwimming() return IsSwimming and IsSwimming() and true or false end
function C.IsIndoors() return IsIndoors and IsIndoors() and true or false end

-- Rotación de una textura cambiando sus coordenadas (sirve en todos los clientes)
function C.SetTexRotation(tex, degrees, mirror, inset)
  inset = inset or 0
  local a = math.rad(degrees or 0)
  local cos, sin = math.cos(a), math.sin(a)
  local function rot(x, y)
    x, y = x - 0.5, y - 0.5
    return 0.5 + x * cos - y * sin, 0.5 + x * sin + y * cos
  end
  local l, r, t, b = inset, 1 - inset, inset, 1 - inset
  if mirror then l, r = r, l end
  local ulx, uly = rot(l, t)
  local llx, lly = rot(l, b)
  local urx, ury = rot(r, t)
  local lrx, lry = rot(r, b)
  tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end
