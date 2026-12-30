-- WarGames Auras - entorno del código propio
-- El Lua de un aura (propia o importada) corre en un entorno aparte: ve las
-- funciones del juego, pero no las que gastan oro, mandan correo, borran cosas,
-- tocan la hermandad o ejecutan código fuera de aquí. Lo que un aura guarda en
-- una variable global lo pueden leer las demás auras, sin ensuciar el juego.
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L

local function set(text)
  local t = {}
  for w in string.gmatch(text, "%S+") do t[w] = true end
  return t
end

local BLOCKED = set([[
  SendMail SetSendMailMoney SetSendMailCOD ClickSendMailItemButton TakeInboxMoney TakeInboxItem AutoLootMailItem DeleteInboxItem ReturnInboxItem
  AcceptTrade InitiateTrade SetTradeMoney AddTradeMoney PickupTradeMoney ClickTradeButton PickupPlayerMoney DropCursorMoney
  DepositGuildBankMoney WithdrawGuildBankMoney PickupGuildBankItem PickupGuildBankMoney AutoStoreGuildBankItem SplitGuildBankItem BuyGuildBankTab
  GuildDisband GuildUninvite GuildInvite GuildPromote GuildDemote GuildSetLeader GuildLeave GuildSetMOTD SetGuildInfoText GuildControlSaveRank
  GuildControlDelRank GuildControlAddRank GuildControlSetRankFlag GuildRosterSetPublicNote GuildRosterSetOfficerNote
  DeleteCursorItem UseContainerItem BuyMerchantItem BuybackItem PickupMerchantItem SellCursorItem StartAuction PlaceAuctionBid CancelAuction PostAuction
  LearnTalent LearnPreviewTalents ConfirmTalentWipe BuyTrainerService AbandonSkill AbandonQuest SetAbandonQuest GetQuestReward
  RunScript RunMacro RunMacroText CreateMacro EditMacro DeleteMacro SaveBindings SetBinding SetBindingMacro SetBindingClick SetBindingSpell
  SetBindingItem LoadBindings ConsoleExec Logout Quit ForceQuit ForceLogout CancelLogout ReloadUI
  EnableAddOn DisableAddOn EnableAllAddOns DisableAllAddOns UninviteUnit LeaveParty LeaveBattlefield ConvertToRaid PromoteToLeader SetLootMethod
  hash_SlashCmdList SlashCmdList ChatEdit_SendText ChatEdit_ParseText ChatEdit_OnEnterPressed ChatFrame_OpenChat MacroExecuteLine SecureCmdOptionParse_Run
  StaticPopupDialogs StaticPopup_Show StaticPopup_OnClick AcceptGuild AcceptGroup ConfirmBindOnUse ConfirmLootRoll RequestRaidInfo_Reset ResetInstances
  setfenv dofile loadfile EnumerateFrames debuginfo
  WGAurasDB WeakAurasSaved WeakAurasOptionsSaved PathwatchSaved PathwatchOptionsSaved
]])
local BLOCKED_PREFIX = { "SendMail%u", "OpenMail%u", "TradeFrame", "StaticPopup%d", "ChatFrame%d+EditBox", "ChatFrameEditBox", "MacroFrame",
  "MerchantFrame", "MerchantItem%d", "GuildBankFrame", "AuctionFrame", "WGAuras%u" }

local warned = {}
local function denied(id, name)
  local key = tostring(id) .. ":" .. name
  if warned[key] then return end
  warned[key] = true
  WGA.Print(string.format(L["'%s' intentó usar %s. WG Auras no lo permite en el código de las auras."], tostring(id), name))
end
function WGA.IsBlocked(name)
  if type(name) ~= "string" then return false end
  if BLOCKED[name] then return true end
  for _, p in ipairs(BLOCKED_PREFIX) do if string.find(name, "^" .. p) then return true end end
  return false
end

local shared = {}            -- variables globales que crean las auras
WGA.sharedGlobals = shared

-- Lo que el código ve como WGAuras: la misma API que WeakAuras y las barras de jefe
local publicApi
local function api()
  if publicApi then return publicApi end
  local shim = WGA.ApiShim()
  publicApi = setmetatable({ version = WGA.version,
    BossTimerStart = function(...) return WGA.BossTimerStart(...) end,
    BossTimerStop = function(...) return WGA.BossTimerStop(...) end,
    BossTimerStopAll = function() return WGA.BossTimerStopAll() end,
    FormatTime = function(...) return WGA.FormatTime(...) end,
    Abbreviate = function(...) return WGA.Abbreviate(...) end,
    RequestUpdate = function() WGA.RequestUpdate() end,
  }, { __index = shim, __metatable = false })
  return publicApi
end

---------------------------------------------------------------------------
-- Ayudas que muchas auras de WeakAuras dan por hechas
---------------------------------------------------------------------------
-- for unidad in WA_IterateGroupMembers() do ... end
function WGA.GroupIterator(reversed, forceParty)
  local raid = GetNumRaidMembers and GetNumRaidMembers() or (IsInRaid and IsInRaid() and GetNumGroupMembers()) or 0
  local list = {}
  if raid > 0 and not forceParty then for i = 1, raid do list[i] = "raid" .. i end
  else
    list[1] = "player"
    for i = 1, 4 do if UnitExists("party" .. i) then list[#list + 1] = "party" .. i end end
  end
  local i, n = reversed and #list + 1 or 0, #list
  return function()
    i = i + (reversed and -1 or 1)
    if i >= 1 and i <= n then return list[i] end
  end
end

local function toHSV(r, g, b)
  local hi, lo = math.max(r, g, b), math.min(r, g, b)
  local d = hi - lo
  local h = 0
  if d > 0 then
    if hi == r then h = ((g - b) / d) % 6 elseif hi == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
  end
  return h / 6, hi > 0 and d / hi or 0, hi
end
local function toRGB(h, s, v)
  local function k(n)
    local x = (n + h * 6) % 6
    return v - v * s * math.max(0, math.min(x, 4 - x, 1))
  end
  return k(5), k(3), k(1)
end
-- Mezcla dos colores girando el tono por el camino más corto
function WGA.HueBlend(p, r1, g1, b1, a1, r2, g2, b2, a2)
  p = math.max(0, math.min(1, tonumber(p) or 0))
  local h1, s1, v1 = toHSV(r1, g1, b1)
  local h2, s2, v2 = toHSV(r2, g2, b2)
  if s1 == 0 then h1 = h2 elseif s2 == 0 then h2 = h1 end
  local dh = h2 - h1
  if dh > 0.5 then dh = dh - 1 elseif dh < -0.5 then dh = dh + 1 end
  local r, g, b = toRGB((h1 + dh * p) % 1, s1 + (s2 - s1) * p, v1 + (v2 - v1) * p)
  a1, a2 = a1 or 1, a2 or 1
  return r, g, b, a1 + (a2 - a1) * p
end

-- UnitAura del cliente, buscando por nombre o por id
local function unitAura(unit, spell, filter)
  for i = 1, 40 do
    local name = UnitAura(unit, i, filter)
    if not name then return nil end
    local id = select(11, UnitAura(unit, i, filter))
    if name == spell or (tonumber(spell) and id == tonumber(spell)) then return UnitAura(unit, i, filter) end
  end
end
local function classColored(unit)
  if not unit or not UnitExists(unit) then return "" end
  local _, class = UnitClass(unit)
  local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""]
  local name = UnitName(unit) or ""
  if not c then return name end
  return string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, name)
end
local HELPERS = {
  WA_IterateGroupMembers = function(...) return WGA.GroupIterator(...) end,
  WA_GetUnitAura = unitAura,
  WA_GetUnitBuff = function(unit, spell, filter) return unitAura(unit, spell, filter and (filter .. "|HELPFUL") or "HELPFUL") end,
  WA_GetUnitDebuff = function(unit, spell, filter) return unitAura(unit, spell, filter and (filter .. "|HARMFUL") or "HARMFUL") end,
  WA_ClassColorName = classColored,
  WA_Utf8Sub = function(text, n) return WGA.CutText(tostring(text or ""), n) end,
}

-- Entorno de un aura. "env" es su aura_env.
function WGA.NewSandbox(id, env)
  local box = {}
  local own = {}
  local function read(name)
    local v = own[name]
    if v ~= nil then return v end
    if shared[name] ~= nil then return shared[name] end
    if HELPERS[name] then return HELPERS[name] end
    if WGA.IsBlocked(name) then
      local g = _G[name]
      if type(g) == "function" then return function() denied(id, name) end end
      if g ~= nil then denied(id, name) end
      return nil
    end
    return _G[name]
  end
  own._G = box
  own.aura_env = env
  own.WeakAuras = WGA.ApiShim()
  own.Pathwatch = own.WeakAuras
  own.WGAuras = api()
  own.getglobal = read
  own.setglobal = function(k, v) box[k] = v end
  own.getfenv = function() return box end
  own.loadstring = function(code, name)
    local fn, err = loadstring(code, name)
    if fn then setfenv(fn, box) end
    return fn, err
  end
  own.securecall = function(fn, ...)
    if type(fn) == "string" then fn = read(fn) end
    if type(fn) == "function" then return fn(...) end
  end
  setmetatable(box, {
    __metatable = false,
    __index = function(_, name) return read(name) end,
    __newindex = function(_, name, value)
      -- un nombre del juego solo cambia para esta aura; los nuevos se comparten
      if own[name] ~= nil or (_G[name] ~= nil and shared[name] == nil) then own[name] = value else shared[name] = value end
    end,
  })
  return box
end
