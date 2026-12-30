-- WarGames Auras - compartir auras por el chat
-- Se envía texto simple "[WG Auras: Jugador - Aura]". Quien tenga WG Auras lo ve
-- como enlace; al pulsarlo pide el aura por mensajes de addon y la revisa antes
-- de importarla. Solo se responde por auras enlazadas hace poco.
WGAuras = WGAuras or {}
local WGA = WGAuras
-- luacheck: globals SetItemRef
local L = WGA.L

local PREFIX = "WGAuras"
local CHUNK = 200
local LINK_TTL = 15 * 60
local linked = {}     -- [nombre del aura] = momento en que se enlazó
local incoming = {}   -- [remitente] = { total, parts, name }
local requested = {}  -- [remitente .. aura] = momento de la petición

if RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix, PREFIX)
elseif C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end

local function send(msg, target)
  if SendAddonMessage then pcall(SendAddonMessage, PREFIX, msg, "WHISPER", target)
  elseif C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "WHISPER", target) end
end

local function shortName(name) return (string.match(name or "", "^([^%-]+)") or name or "") end

-- Texto para pegar en el chat
function WGA.ChatLinkText(id)
  linked[id] = GetTime()
  return string.format("[WG Auras: %s - %s]", WGA.playerName or UnitName("player") or "?", id)
end

-- Inserta el enlace en la caja de chat abierta (o la abre)
function WGA.LinkToChat(id)
  if not WGA.GetData(id) then return false end
  local text = WGA.ChatLinkText(id)
  local box = (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()) or ChatFrameEditBox
  if box and box.Insert then
    if box.IsShown and not box:IsShown() and box.Show then box:Show() end
    box:Insert(text)
    if box.SetFocus then box:SetFocus() end
    return true
  end
  WGA.Print(text)
  return false
end

-- Convierte el texto en un enlace que se puede pulsar (solo en tu pantalla)
local function filter(_, _, msg, ...)
  if type(msg) ~= "string" or not string.find(msg, "[WG Auras: ", 1, true) then return false end
  local out = string.gsub(msg, "%[WG Auras: ([^%]]-) %- ([^%]]+)%]", function(player, aura)
    return string.format("|cff3fa0ff|Hwgauras:%s:%s|h[WG Auras: %s - %s]|h|r", player, aura, player, aura)
  end)
  return false, out, ...
end
WGA.ChatFilter = filter
if ChatFrame_AddMessageEventFilter then
  for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_BATTLEGROUND", "CHAT_MSG_BATTLEGROUND_LEADER",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_BN_WHISPER" }) do
    pcall(ChatFrame_AddMessageEventFilter, e, filter)
  end
end

-- Pide el aura al pulsar el enlace
-- La biblioteca y el paquete de banda dejan pedir un aura sin enlazarla
function WGA.MarkShareable(id, seconds) linked[id] = GetTime() + (seconds or 3600) - LINK_TTL end
function WGA.RequestAura(player, aura)
  player = shortName(player)
  if player == "" or not aura then return end
  if player == (WGA.playerName or UnitName("player")) then
    if WGA.GetData(aura) then WGA.UI.Select(aura); SlashCmdList["WGAURAS"]("") end
    return
  end
  requested[player .. "\0" .. aura] = GetTime()
  send("REQ\t" .. aura, player)
  WGA.Print(string.format(L["Pidiendo '%s' a %s..."], aura, player))
end

if SetItemRef and hooksecurefunc then
  local orig = SetItemRef
  SetItemRef = function(link, text, button, ...)
    if type(link) == "string" and string.sub(link, 1, 8) == "wgauras:" then
      local player, aura = string.match(link, "^wgauras:([^:]+):(.+)$")
      if IsShiftKeyDown and IsShiftKeyDown() then
        local box = (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()) or ChatFrameEditBox
        if box and box.Insert then box:Insert(string.format("[WG Auras: %s - %s]", player or "?", aura or "?")) end
        return
      end
      WGA.RequestAura(player, aura)
      return
    end
    return orig(link, text, button, ...)
  end
end

-- Mensajes entre jugadores: salen de una cola para no pasar el límite del juego
-- (mandarlos todos de golpe puede desconectar)
local MAX_CHUNKS, PER_SECOND = 1500, 8
local queue = {}
local budget = 0
local pump = CreateFrame("Frame")
pump:Hide()
pump:SetScript("OnUpdate", function(self, elapsed)
  budget = math.min(4, budget + elapsed * PER_SECOND)
  while budget >= 1 do
    local q = queue[1]
    if not q then self:Hide() return end
    budget = budget - 1
    if q.i == 0 then send("BEGIN\t" .. q.total .. "\t" .. q.aura, q.target)
    else send("P\t" .. q.i .. "\t" .. string.sub(q.str, (q.i - 1) * CHUNK + 1, q.i * CHUNK), q.target) end
    q.i = q.i + 1
    if q.i > q.total then table.remove(queue, 1) end
  end
end)
WGA.shareQueue = queue
local function sendAura(aura, target)
  local str = WGA.ExportString(aura)
  if not str then send("ERR\tnoexiste", target) return end
  local total = math.ceil(string.len(str) / CHUNK)
  if total > MAX_CHUNKS then
    WGA.Print(string.format(L["'%s' es demasiado grande para enviarla por el chat (%d KB). Expórtala como texto."], aura, math.ceil(string.len(str) / 1024)))
    send("ERR\tgrande", target)
    return
  end
  queue[#queue + 1] = { str = str, total = total, i = 0, target = target, aura = aura }
  pump:Show()
end
WGA.SendAuraTo = sendAura

function WGA.OnAddonMessage(prefix, msg, _, sender)
  if prefix ~= PREFIX or type(msg) ~= "string" then return end
  sender = shortName(sender)
  local kind, a, b = string.match(msg, "^(%u+)\t?([^\t]*)\t?(.*)$")
  if kind == "REQ" then
    local when = linked[a]
    if when and GetTime() - when < LINK_TTL and WGA.GetData(a) then sendAura(a, sender)
    else send("ERR\tnoenlazada", sender) end
  elseif kind == "BEGIN" then
    local total = tonumber(a)
    if not total or total < 1 or total > MAX_CHUNKS then return end
    if not requested[sender .. "\0" .. b] then return end -- no la pedimos
    incoming[sender] = { total = total, parts = {}, got = 0, name = b }
  elseif kind == "P" then
    local t = incoming[sender]
    local i = tonumber(a)
    if not t or not i or i < 1 or i > t.total or t.parts[i] then return end
    t.parts[i] = b
    t.got = t.got + 1
    if t.total >= 40 and t.got % math.ceil(t.total / 4) == 0 and t.got < t.total then
      WGA.Print(string.format(L["Recibiendo '%s': %d%%"], t.name, math.floor(t.got / t.total * 100)))
    end
    if t.got == t.total then
      incoming[sender] = nil
      requested[sender .. "\0" .. t.name] = nil
      local str = table.concat(t.parts)
      WGA.Print(string.format(L["Recibida '%s' de %s. Revísala antes de importar."], t.name, sender))
      if WGA.UI and WGA.UI.ShowImport then
        SlashCmdList["WGAURAS"]("")
        WGA.UI.ShowImport(str, sender)
      end
    end
  elseif kind == "ERR" and a == "grande" then
    WGA.Print(string.format(L["El aura de %s es demasiado grande para el chat. Pídele el texto exportado."], sender))
  elseif kind == "ERR" then
    WGA.Print(string.format(L["%s no pudo enviar el aura (puede que el enlace sea viejo)."], sender))
  end
end
WGA.RegisterEvent("CHAT_MSG_ADDON", function(_, prefix, msg, channel, sender) WGA.OnAddonMessage(prefix, msg, channel, sender) end)
