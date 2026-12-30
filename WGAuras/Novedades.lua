-- WarGames Auras - novedades que WeakAuras nunca tuvo
-- Voces de Centinela, estadísticas de uso, historial de versiones, modo transmisión,
-- imanes, disposiciones, perfiles, doctor de auras, preparar para otra versión,
-- asistente en español, grabador de pelea, ensayo de encuentro, biblioteca Wargames,
-- paquete de banda y paquetes del launcher.
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

local function db() return WGA.db end
local function sub(t, k) if type(t[k]) ~= "table" then t[k] = {} end return t[k] end
local function uidOf(id) local d = WGA.GetData(id); return d and d.uid end
local function idOfUid(uid) return WGA.FindByUid and WGA.FindByUid(uid) end

---------------------------------------------------------------------------
-- 14. Voces en español (las de Centinela Boss Mods)
---------------------------------------------------------------------------
local VOICE = {
  aesoon = "Daño en área pronto", attacktank = "Ataca al tanque", bigmob = "Esbirro grande", bombrun = "Bomba, corre",
  carefly = "Cuidado arriba", center = "Al centro", changemt = "Cambio de tanque", dead = "Muerto", defensive = "Usa defensivo",
  dispelboss = "Disipa al jefe", dispelnow = "Disipa ya", dontmove = "No te muevas", dpshard = "Daño a tope", dpsmore = "Más daño",
  dpsslow = "Baja el daño", dpsstop = "Para el daño", enrage = "Enfurecido", farfromline = "Lejos de la línea", fearsoon = "Miedo pronto",
  findmc = "Busca al controlado", findshelter = "Busca refugio", findshield = "Busca el escudo", flamessoon = "Llamas pronto",
  frenzy = "Frenesí", gather = "Júntense", gathershare = "Júntense a compartir", healall = "Curen a todos", helpdispel = "Ayuda a disipar",
  helpsoak = "Ayuda a absorber", iceorbmove = "Orbe de hielo, muévete", justrun = "Corre", keepmove = "Sigue moviéndote",
  kickcast = "Interrumpe", killmob = "Mata al esbirro", left = "Izquierda", linegather = "Fórmense en línea", linesoon = "Línea pronto",
  meteorrun = "Meteoro, corre", mobsoon = "Esbirros pronto", moveboss = "Mueve al jefe", movecenter = "Muévete al centro",
  movetotank = "Ve con el tanque", nextphasesoon = "Siguiente fase pronto", pfive = "Fase cinco", pfour = "Fase cuatro",
  phasechange = "Cambio de fase", pone = "Fase uno", pthree = "Fase tres", ptwo = "Fase dos", right = "Derecha", runaway = "Aléjate",
  runin = "Entra", runout = "Sal", runtoedge = "Ve al borde", safenow = "Ya es seguro", scatter = "Sepárense", shockwave = "Onda de choque",
  silencesoon = "Silencio pronto", specialsoon = "Especial pronto", stackhigh = "Muchas cargas", stopattack = "Deja de atacar",
  stopcast = "Deja de lanzar", stopmove = "Deja de moverte", takedamage = "Recibe daño", tankheal = "Curen al tanque",
  targetchange = "Cambia de objetivo", targetyou = "Vas tú", tauntboss = "Provoca al jefe", trannow = "Transición ya",
  turnaway = "Date la vuelta", useitem = "Usa el objeto", watchfeet = "Mira tus pies", watchstep = "Cuidado donde pisas",
}
WGA.voiceNames = VOICE
local VOICE_PATH = "Interface\\AddOns\\Centinela_BossMods\\Media\\Voces\\%s\\%s.ogg"
function WGA.CollectVoices()
  local cen = rawget(_G, "Centinela")
  local voices = type(cen) == "table" and type(cen.VoiceOwn) == "table" and cen.VoiceOwn
  if not voices then return 0 end
  local files = type(cen.VoiceFiles) == "table" and cen.VoiceFiles or VOICE
  local known, n = {}, 0
  for _, e in ipairs(WGA.media.sound) do known[e[1]] = true end
  local keys = {}
  for k in pairs(files) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, v in ipairs(voices) do
    local who = type(v) == "table" and v[1] or tostring(v)
    for _, k in ipairs(keys) do
      local path = string.format(VOICE_PATH, who, k)
      if not known[path] then
        WGA.media.sound[#WGA.media.sound + 1] = { path, string.format("%s: %s", who, L[VOICE[k] or k]) }
        known[path] = true
        n = n + 1
      end
    end
  end
  return n
end
do
  local orig = WGA.media.Collect
  WGA.media.Collect = function(...) if orig then orig(...) end WGA.CollectVoices() end
end

---------------------------------------------------------------------------
-- 13. Estadísticas de uso (por uid, así sobreviven a los cambios de nombre)
---------------------------------------------------------------------------
local visible = {}
local function statFor(id)
  local uid = uidOf(id)
  if not uid or not db() then return nil end
  local s = sub(db(), "stats")
  if type(s[uid]) ~= "table" then s[uid] = { shows = 0, seconds = 0 } end
  return s[uid]
end
function WGA.UsageStats(id)
  local uid = uidOf(id)
  local s = uid and db() and db().stats and db().stats[uid]
  return s and s.shows or 0, s and s.seconds or 0, s and s.last
end
local statTicker = CreateFrame("Frame")
local statElapsed = 0
statTicker:SetScript("OnUpdate", function(_, el)
  statElapsed = statElapsed + (el or 0)
  if statElapsed < 1 then return end
  if not db() or not WGA.displayStates then statElapsed = 0 return end
  local preview = WGA.IsOptionsOpen and WGA.IsOptionsOpen()
  for id, st in pairs(WGA.displayStates) do
    local on = next(st) ~= nil
    if on and not visible[id] and not preview then
      local s = statFor(id)
      if s then s.shows = s.shows + 1; s.last = time and time() or 0 end
    end
    if on and not preview then local s = statFor(id); if s then s.seconds = s.seconds + statElapsed end end
    visible[id] = on or nil
  end
  for id in pairs(visible) do if not WGA.displayStates[id] then visible[id] = nil end end
  statElapsed = 0
end)

---------------------------------------------------------------------------
-- 15. Historial de versiones de cada aura (guardado entre sesiones)
---------------------------------------------------------------------------
local HISTORY_MAX = 10
function WGA.RecordHistory(id, force, fromData)
  local data = fromData or WGA.GetData(id)
  if not data or not data.uid or not db() then return end
  local h = sub(sub(db(), "history"), data.uid)
  local now = time and time() or 0
  local last = h[#h]
  if not force and last and now - (last.time or 0) < 300 then return end
  local copy = WGA.CopyTable(data)
  copy.controlledChildren, copy.parent = nil, nil
  h[#h + 1] = { time = now, name = id, version = data.version, data = copy }
  while #h > HISTORY_MAX do table.remove(h, 1) end
end
function WGA.HistoryList(id)
  local uid = uidOf(id)
  return uid and db() and db().history and db().history[uid] or {}
end
function WGA.RestoreHistory(id, index)
  local data = WGA.GetData(id)
  local e = WGA.HistoryList(id)[index]
  if not data or not e then return false end
  WGA.RecordHistory(id, true)
  WGA.Snapshot(id)
  local keep = { parent = data.parent, controlledChildren = data.controlledChildren, uid = data.uid }
  for k in pairs(data) do data[k] = nil end
  for k, v in pairs(WGA.CopyTable(e.data)) do data[k] = v end
  for k, v in pairs(keep) do data[k] = v end
  WGA.Normalize(data)
  WGA.Reload(id)
  return true
end
do
  local orig = WGA.Snapshot
  WGA.Snapshot = function(id, state, ...)
    WGA.RecordHistory(id, false, state)
    return orig(id, state, ...)
  end
end

---------------------------------------------------------------------------
-- 16. Modo transmisión: oculta nombres de jugadores en los textos
---------------------------------------------------------------------------
local NAME_FIELDS = { "name", "caster", "casterName", "sourceName", "destName", "unitName", "sender" }
local masked = {}
local function maskName(n)
  if type(n) ~= "string" or n == "" then return n end
  if not masked[n] then
    masked.count = (masked.count or 0) + 1
    masked[n] = string.format(L["Jugador %d"], masked.count)
  end
  return masked[n]
end
local function isPlayerName(n)
  if type(n) ~= "string" or n == "" then return false end
  if n == UnitName("player") then return true end
  for _, u in ipairs({ "target", "focus", "targettarget", "mouseover", "party1", "party2", "party3", "party4" }) do
    if UnitExists(u) and UnitIsPlayer(u) and UnitName(u) == n then return true end
  end
  for i = 1, 40 do local u = "raid" .. i; if UnitExists(u) and UnitName(u) == n then return true end end
  return false
end
function WGA.StreamerMode() return db() and db().streamer and true or false end
function WGA.SetStreamerMode(on)
  db().streamer = on and true or nil
  masked = {}
  WGA.RequestUpdate()
  WGA.Print(on and L["Modo transmisión activado: los nombres de jugadores se ocultan."] or L["Modo transmisión desactivado."])
end
do
  local orig = WGA.FormatText
  WGA.FormatText = function(text, st, ...)
    if WGA.StreamerMode() and type(st) == "table" then
      local proxy = setmetatable({}, { __index = st })
      for _, f in ipairs(NAME_FIELDS) do
        local v = st[f]
        if isPlayerName(v) then proxy[f] = maskName(v) end
      end
      local out = orig(text, proxy, ...)
      local me = UnitName("player")
      if me and type(out) == "string" then out = string.gsub(out, me, maskName(me)) end
      return out
    end
    return orig(text, st, ...)
  end
end

---------------------------------------------------------------------------
-- 10. Imanes al arrastrar: se alinean con otras auras y con el centro
---------------------------------------------------------------------------
local SNAP = 8
function WGA.SnapPosition(id)
  local data = WGA.GetData(id)
  if not data or db().magnets == false then return false end
  local x, y = data.x or 0, data.y or 0
  local w, h = data.width or 0, data.height or 0
  local bestX, bestY, dx, dy = nil, nil, SNAP + 1, SNAP + 1
  local function try(cx, cy)
    if cx and math.abs(cx - x) < dx then bestX, dx = cx, math.abs(cx - x) end
    if cy and math.abs(cy - y) < dy then bestY, dy = cy, math.abs(cy - y) end
  end
  if not data.parent then try(0, 0) end
  for oid, o in pairs(WGA.db.auras) do
    if oid ~= id and o.parent == data.parent and not WGA.IsGroup(o) and o.point == data.point and o.anchorPoint == data.anchorPoint
      and (o.anchorTo or "screen") == (data.anchorTo or "screen") then
      local ox, oy, ow, oh = o.x or 0, o.y or 0, o.width or 0, o.height or 0
      try(ox, oy)
      try(ox + (ow + w) / 2 + 2, nil); try(ox - (ow + w) / 2 - 2, nil)
      try(nil, oy + (oh + h) / 2 + 2); try(nil, oy - (oh + h) / 2 - 2)
    end
  end
  local changed = false
  if bestX and bestX ~= x then data.x = math.floor(bestX + 0.5); changed = true end
  if bestY and bestY ~= y then data.y = math.floor(bestY + 0.5); changed = true end
  if changed then WGA.Reload(id) end
  return changed
end
WGA.On("MOVED", function(id) if not WGA.snapping then WGA.snapping = true; pcall(WGA.SnapPosition, id); WGA.snapping = nil end end)

---------------------------------------------------------------------------
-- 8. Disposiciones por situación (posiciones guardadas con nombre)
---------------------------------------------------------------------------
local POS_FIELDS = { "x", "y", "point", "anchorPoint", "width", "height", "scale" }
function WGA.SaveLayout(name)
  local t = {}
  for _, d in pairs(WGA.db.auras) do
    if d.uid then
      local p = {}
      for _, f in ipairs(POS_FIELDS) do p[f] = d[f] end
      t[d.uid] = p
    end
  end
  sub(db(), "layouts")[name] = t
  return name
end
function WGA.ApplyLayout(name)
  local t = db().layouts and db().layouts[name]
  if not t then return false end
  local n = 0
  for uid, p in pairs(t) do
    local id = idOfUid(uid)
    local d = id and WGA.GetData(id)
    if d then for _, f in ipairs(POS_FIELDS) do if p[f] ~= nil then d[f] = p[f] end end; n = n + 1 end
  end
  db().activeLayout = name
  WGA.ReloadAll()
  return n
end
function WGA.DeleteLayout(name) if db().layouts then db().layouts[name] = nil end end
WGA.situations = { { "solo", L["Solo"] }, { "party", L["En grupo"] }, { "raid", L["En banda"] }, { "arena", L["Arena"] }, { "pvp", L["Campo de batalla"] } }
function WGA.CurrentSituation()
  local inInstance, kind = IsInInstance()
  if inInstance and kind == "arena" then return "arena" end
  if inInstance and kind == "pvp" then return "pvp" end
  local g = C.GroupInfo()
  if g == "raid" then return "raid" end
  if g == "party" then return "party" end
  return "solo"
end
local lastSituation
local function checkSituation(force)
  if not db() then return end
  local auto = db().layoutAuto
  local s = WGA.CurrentSituation()
  if s == lastSituation and not force then return end
  lastSituation = s
  local name = type(auto) == "table" and auto[s]
  if name and db().layouts and db().layouts[name] and db().activeLayout ~= name then WGA.ApplyLayout(name) end
end
WGA.CheckSituation = checkSituation
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "GROUP_ROSTER_UPDATE" }) do
  pcall(WGA.RegisterEvent, ev, function() checkSituation() end)
end

---------------------------------------------------------------------------
-- 9. Perfiles por personaje y especialización (qué auras quedan activas)
---------------------------------------------------------------------------
function WGA.ProfileKey()
  local spec = C.SpecIndex and C.SpecIndex() or 1
  return string.format("%s-%s:%s", UnitName("player") or "?", GetRealmName and GetRealmName() or "", tostring(spec))
end
function WGA.SaveProfile(name)
  local off = {}
  for _, d in pairs(WGA.db.auras) do if d.uid and not d.enabled then off[d.uid] = true end end
  sub(db(), "profiles")[name] = { off = off }
  return name
end
function WGA.ApplyProfile(name)
  local p = db().profiles and db().profiles[name]
  if not p then return false end
  for _, d in pairs(WGA.db.auras) do if d.uid then d.enabled = not p.off[d.uid] end end
  db().activeProfile = name
  WGA.ReloadAll()
  return true
end
function WGA.AssignProfile(name) sub(db(), "profileFor")[WGA.ProfileKey()] = name end
function WGA.CheckProfile()
  if not db() or not db().profileFor then return end
  local name = db().profileFor[WGA.ProfileKey()]
  if name and name ~= db().activeProfile then WGA.ApplyProfile(name) end
end
for _, ev in ipairs({ "PLAYER_LOGIN", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_SPECIALIZATION_CHANGED" }) do
  pcall(WGA.RegisterEvent, ev, function() if WGA.db then WGA.CheckProfile() end end)
end

---------------------------------------------------------------------------
-- 12. Preparar para otra versión del juego: IDs de hechizo a nombres
---------------------------------------------------------------------------
local SPELL_FIELDS = { names = true, spell = true, spells = true, name = true }
local MIN_CLIENT = { overlay = 3, runes = 3, petbattle = 5, currency = 2, alternate = 4 }
function WGA.PrepareForVersion(id)
  local n, notes = 0, {}
  local function fix(data)
    for ti, t in ipairs(data.triggers or {}) do
      for f in pairs(SPELL_FIELDS) do
        if type(t[f]) == "string" and t[f] ~= "" then
          local parts = C.split(t[f], ",")
          for i, p in ipairs(parts) do
            local num = tonumber(C.trim(p))
            local nm = num and GetSpellInfo(num)
            if nm then parts[i] = nm; n = n + 1 end
          end
          t[f] = table.concat(parts, ", ")
        end
      end
      local need = MIN_CLIENT[t.type]
      if need then notes[#notes + 1] = string.format(L["Activador %d (%s) necesita el cliente %d.x o más nuevo."], ti, t.type, need) end
    end
    for _, cid in ipairs(data.controlledChildren or {}) do local c = WGA.GetData(cid); if c then fix(c) end end
  end
  local data = WGA.GetData(id)
  if not data then return 0, notes end
  WGA.Snapshot(id)
  fix(data)
  WGA.ReloadAll()
  return n, notes
end

---------------------------------------------------------------------------
-- 11. Doctor de auras: busca problemas comunes
---------------------------------------------------------------------------
local errorsSeen = {}
WGA.On("ERROR", function(id, msg) if id then errorsSeen[id] = msg or L["falló su código en esta sesión"] end end)
local CLASS_MIN = { MONK = 5, DEMONHUNTER = 7, DEATHKNIGHT = 3 }
local CODE_FIELDS = { "code", "untriggerCode", "durationCode", "nameCode", "iconCode", "stacksCode", "overlayCode" }
function WGA.Diagnose()
  local out = {}
  local function add(id, level, text) out[#out + 1] = { id = id, level = level, text = text } end
  local uids = {}
  local weekAgo = (time and time() or 0) - 7 * 86400
  for id, d in pairs(WGA.db.auras) do
    if d.uid then
      if uids[d.uid] then add(id, "warn", string.format(L["Comparte su identificador con '%s'; al actualizar podría pisarla."], uids[d.uid])) end
      uids[d.uid] = id
    end
    if WGA.IsGroup(d) then
      if #(d.controlledChildren or {}) == 0 then add(id, "info", L["Grupo vacío."]) end
    else
      for ti, t in ipairs(d.triggers or {}) do
        if t.type == "aura" and C.trim(t.names or "") == "" and t.show ~= "missing" and not t.anyAura and not t.stealable and (t.dispel or "") == "" then add(id, "warn", string.format(L["Activador %d: no tiene nombres de hechizo."], ti)) end
        if t.type == "cooldown" and C.trim(t.spell or "") == "" then add(id, "warn", string.format(L["Activador %d: falta el hechizo."], ti)) end
        for f in pairs(SPELL_FIELDS) do
          if type(t[f]) == "string" then
            for _, p in ipairs(C.split(t[f], ",")) do
              local num = tonumber(C.trim(p))
              if num and not GetSpellInfo(num) then add(id, "error", string.format(L["Activador %d: el hechizo %d no existe en este cliente."], ti, num)) end
            end
          end
        end
        for _, f in ipairs(CODE_FIELDS) do
          if type(t[f]) == "string" and C.trim(t[f]) ~= "" and WGA.CheckLua then
            local ok, err = WGA.CheckLua(t[f])
            if not ok then add(id, "error", string.format(L["Activador %d: error de escritura en el código: %s"], ti, tostring(err))) end
          end
        end
        if t.type == "custom" and tonumber(t.every) and tonumber(t.every) > 0 and tonumber(t.every) < 0.05 then
          add(id, "warn", string.format(L["Activador %d: revisa el código muy seguido (más de 20 veces por segundo)."], ti))
        end
      end
      if (d.anchorTo == "frame") and d.anchorFrame and d.anchorFrame ~= "" and not rawget(_G, d.anchorFrame) then
        add(id, "warn", string.format(L["Está anclada al marco '%s', que no existe ahora."], d.anchorFrame))
      end
      local shows, _, last = WGA.UsageStats(id)
      if d.enabled and shows == 0 and (not last or last < weekAgo) and d.uid and db().stats and next(db().stats) then
        add(id, "info", L["No se ha mostrado nunca desde que se guardan estadísticas."])
      end
    end
    for cls in pairs(d.load and d.load.classes or {}) do
      if CLASS_MIN[cls] and C.major < CLASS_MIN[cls] then add(id, "error", string.format(L["Se carga solo para %s, que no existe en este cliente."], cls)) end
    end
    for _, k in ipairs({ "texture", "bgTexture", "sparkTexture" }) do
      local addon = WGA.MissingMedia(d[k])
      if addon then add(id, "warn", string.format(L["Usa un archivo de %s, que no está en este cliente. Cámbialo desde la galería: Cambiar medios que faltan."], addon)) end
    end
    if errorsSeen[id] then add(id, "error", string.format(L["Último error: %s"], errorsSeen[id])) end
  end
  local order = { error = 1, warn = 2, info = 3 }
  table.sort(out, function(a, b) if order[a.level] ~= order[b.level] then return order[a.level] < order[b.level] end return a.id < b.id end)
  return out
end

---------------------------------------------------------------------------
-- 4. Asistente en español: crea un aura a partir de una frase
---------------------------------------------------------------------------
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n", ["ü"] = "u",
  ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ñ"] = "n" }
-- Pasa a minúsculas sin tildes y recuerda de qué byte del original sale cada letra
local function normMap(s)
  s = s or ""
  local out, map = {}, {}
  local i, n = 1, string.len(s)
  while i <= n do
    local two = string.sub(s, i, i + 1)
    if ACCENTS[two] then out[#out + 1] = ACCENTS[two]; map[#out] = i; i = i + 2
    else out[#out + 1] = string.lower(string.sub(s, i, i)); map[#out] = i; i = i + 1 end
  end
  map[#out + 1] = n + 1
  return table.concat(out), map
end
local function norm(s) return (normMap(s)) end
local function spellFrom(raw)
  raw = C.trim(raw or "")
  raw = string.gsub(raw, "^[\"'«]", ""); raw = string.gsub(raw, "[\"'»%.!]$", "")
  local cache = WGA.SpellCache and WGA.SpellCache.byName
  local e = cache and cache[string.lower(raw)]
  if e then return e.name end
  local nm = GetSpellInfo(raw)
  return nm or raw
end
-- Quita los modificadores del final y devuelve el texto limpio y las opciones
local MODS = {
  { "con sonido", "sound" }, { "con brillo", "glow" }, { "grande", "big" }, { "en el objetivo", "target" }, { "en mi objetivo", "target" },
  { "en el foco", "focus" }, { "en mi", "player" }, { "en mí", "player" }, { "en combate", "combat" }, { "como barra", "bar" },
}
local function stripMods(rest)
  local opts = {}
  local changed = true
  while changed do
    changed = false
    local low, map = normMap(rest)
    for _, m in ipairs(MODS) do
      local key = norm(m[1])
      local s = string.find(low, "%s*" .. key .. "%s*$")
      if s then rest = string.sub(rest, 1, map[s] - 1); opts[m[2]] = true; changed = true; break end
      local s2, e2 = string.find(low, "%s+" .. key .. "%s+")
      if s2 then rest = string.sub(rest, 1, map[s2] - 1) .. " " .. string.sub(rest, map[e2 + 1]); opts[m[2]] = true; changed = true; break end
    end
  end
  return C.trim(rest), opts
end
local RULES = {
  -- { patrón sobre el texto normalizado, tipo }
  { "me falt[ae] (.+)$", "missing" }, { "falt[ae] (.+)$", "missing" }, { "no tengo (.+)$", "missing" },
  { "reutilizacion de (.+)$", "cd" }, { "enfriamiento de (.+)$", "cd" }, { "cd de (.+)$", "cd" }, { "cuando (.+) este listo$", "cd" },
  { "cuando (.+) este lista$", "cd" },
  { "salud .-(%d+)", "health" }, { "vida .-(%d+)", "health" },
  { "mana .-(%d+)", "mana" },
  { "barra de (.+)$", "bar" },
  { "perjuicio (.+)$", "debuff" }, { "debuff (.+)$", "debuff" }, { "dot (.+)$", "debuff" }, { "sangrado (.+)$", "debuff" },
  { "cuando salte (.+)$", "proc" }, { "proc de (.+)$", "proc" }, { "cuando se active (.+)$", "proc" },
  { "cuando tenga (.+)$", "buff" }, { "cuando tengo (.+)$", "buff" }, { "beneficio (.+)$", "buff" }, { "buff (.+)$", "buff" },
  { "^muestra (.+)$", "buff" }, { "^avisame de (.+)$", "buff" },
}
function WGA.AssistantParse(phrase)
  phrase = C.trim(phrase or "")
  if phrase == "" then return nil, L["Escribe qué aura quieres, por ejemplo: avísame cuando me falte Intelecto Arcano."] end
  local base, opts = stripMods(phrase)
  local low = norm(base)
  low = string.gsub(low, "^avisame ", ""); low = string.gsub(low, "^quiero ", ""); low = string.gsub(low, "^ponme ", "")
  local kind, capture
  for _, r in ipairs(RULES) do
    local c = string.match(low, r[1])
    if c then kind, capture = r[2], c break end
  end
  if not kind and (opts.target or opts.focus) then kind, capture = "debuff", C.trim(low) end
  if not kind then return nil, L["No entendí la frase. Prueba con: falta X, reutilización de X, cuando salte X, X en el objetivo, salud menor a 35."] end
  -- recupera el nombre con mayúsculas y tildes desde la frase original
  local function original(c)
    local nb, map = normMap(base)
    local st = string.find(nb, c, 1, true)
    if not st then return c end
    return string.sub(base, map[st], map[st + string.len(c)] - 1)
  end
  local d, name
  local size = opts.big and 64 or 44
  if kind == "health" or kind == "mana" then
    local pct = tonumber(capture) or 35
    d = WGA.NewData("text")
    d.text = kind == "health" and L["¡SALUD BAJA! %p%"] or L["¡MANÁ BAJO! %p%"]
    d.fontSize = opts.big and 32 or 24
    local t = WGA.CopyTable(WGA.triggerDefaults[kind == "health" and "health" or "power"])
    t.unit, t.percent, t.op, t.value = opts.target and "target" or "player", true, "<", pct
    if kind == "mana" then t.powerType = 0 end
    d.triggers[1] = t
    name = string.format(kind == "health" and L["Salud menor a %d%%"] or L["Maná menor a %d%%"], pct)
  else
    local spell = spellFrom(original(capture))
    if spell == "" then return nil, L["Falta el nombre del hechizo."] end
    local item = { ({ missing = "buff", cd = "cd", proc = "proc", buff = "buff", debuff = "debuff", bar = "debuff" })[kind], spell }
    if opts.target and kind ~= "cd" then item[1] = "debuff" end
    d = WGA.NewData((kind == "bar" or opts.bar) and "bar" or "icon")
    local t
    if item[1] == "cd" then
      t = WGA.CopyTable(WGA.triggerDefaults.cooldown); t.spell, t.show = spell, "always"
      d.conditions = { { trigger = 1, var = "oncd", op = "=", value = false, changes = { { prop = "glow", value = true } } },
        { trigger = 1, var = "oncd", op = "=", value = true, changes = { { prop = "desaturate", value = true } } } }
    else
      t = WGA.CopyTable(WGA.triggerDefaults.aura); t.names = spell
      if item[1] == "debuff" then t.unit = opts.focus and "focus" or "target"; t.harmful = true; t.caster = "mine" else t.unit = "player" end
      if kind == "missing" then t.show = "missing"; d.glow.enabled = true; d.desaturate = true end
      if kind == "proc" or opts.glow then d.glow.enabled = true end
    end
    d.triggers[1] = t
    name = spell
    if kind == "missing" then name = string.format(L["Falta %s"], spell) elseif kind == "cd" then name = string.format(L["Reutilización: %s"], spell) end
  end
  if d.regionType ~= "text" then d.width, d.height = (d.regionType == "bar") and 220 or size, (d.regionType == "bar") and 22 or size end
  if opts.combat then d.load.combat = "in" end
  if opts.sound then d.actions.onShow.sound = "Sound\\Interface\\RaidWarning.wav" end
  return d, name
end
function WGA.AssistantCreate(phrase, parentId)
  local d, name = WGA.AssistantParse(phrase)
  if not d then return nil, name end
  return WGA.Add(d, name, parentId), name
end

---------------------------------------------------------------------------
-- 3. Grabador de pelea: propone auras con lo que pasó en tu última pelea
---------------------------------------------------------------------------
local fight
local fightFrame = CreateFrame("Frame")
local function bump(t, key, extra)
  local e = t[key]
  if not e then e = { count = 0 }; t[key] = e end
  e.count = e.count + 1
  for k, v in pairs(extra or {}) do e[k] = v end
end
local function onCombatLog(...)
  if not fight then return end
  local e = C.ParseCombatLog(...)
  if not e or not e.spellId then return end
  local me = UnitGUID("player")
  local ev = e.subevent
  if e.sourceGUID == me and ev == "SPELL_CAST_SUCCESS" then
    local _, d = C.SpellCooldown(e.spellId)
    bump(fight.casts, e.spellId, (d and d > 1.6) and { cd = true } or nil)
  elseif ev == "SPELL_AURA_APPLIED" or ev == "SPELL_AURA_REFRESH" then
    local harmful = e.auraType == "DEBUFF"
    if e.destGUID == me and not harmful then bump(fight.buffs, e.spellId, { self = e.sourceGUID == me })
    elseif e.destGUID == me and harmful then bump(fight.taken, e.spellId)
    elseif e.sourceGUID == me and harmful then bump(fight.dots, e.spellId) end
  end
end
WGA.RegisterEvent("PLAYER_REGEN_DISABLED", function()
  fight = { start = GetTime(), casts = {}, buffs = {}, dots = {}, taken = {} }
end)
WGA.RegisterEvent("PLAYER_REGEN_ENABLED", function()
  if fight and GetTime() - fight.start >= 15 then fight.duration = GetTime() - fight.start; WGA.lastFight = fight end
  fight = nil
end)
WGA.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", function(_, ...)
  if fight then
    if C.major >= 8 and CombatLogGetCurrentEventInfo then onCombatLog(CombatLogGetCurrentEventInfo()) else onCombatLog(...) end
  end
end)
WGA.fightFrame = fightFrame
function WGA.FightSuggestions(f)
  f = f or WGA.lastFight
  local out = {}
  if not f then return out end
  local have = {}
  for _, d in pairs(WGA.db.auras) do
    for _, t in ipairs(d.triggers or {}) do
      for k in pairs(SPELL_FIELDS) do if type(t[k]) == "string" then have[string.lower(t[k])] = true end end
    end
  end
  local function addList(src, kind, filter, max)
    local list = {}
    for sid, e in pairs(src) do if not filter or filter(e) then list[#list + 1] = { sid, e.count } end end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    for i = 1, math.min(max, #list) do
      local sid = list[i][1]
      local nm = GetSpellInfo(sid)
      if nm and not have[string.lower(nm)] then out[#out + 1] = { kind, sid, count = list[i][2] } end
    end
  end
  addList(f.casts, "cd", function(e) return e.cd end, 4)
  addList(f.buffs, "proc", function(e) return e.self end, 3)
  addList(f.dots, "debuff", nil, 3)
  addList(f.taken, "pdebuff", function(e) return e.count >= 2 end, 3)
  return out
end

---------------------------------------------------------------------------
-- 2. Ensayo de encuentro: graba las barras y avisos de una pelea y los repite
---------------------------------------------------------------------------
local rec
local recFrame = CreateFrame("Frame")
recFrame:Hide()
recFrame:SetScript("OnUpdate", function()
  if not rec then recFrame:Hide() return end
  local now = GetTime()
  for key, b in pairs(WGA.bossBars) do
    if not rec.seen[key] and not string.find(key, "^cenens") then
      rec.seen[key] = true
      rec.events[#rec.events + 1] = { t = now - rec.start, kind = "bar", text = b.text, duration = b.duration, icon = b.icon }
    end
  end
  for key in pairs(rec.seen) do if not WGA.bossBars[key] then rec.seen[key] = nil end end
  local w = WGA.centinelaWarnings
  while rec.warn < #w do
    rec.warn = rec.warn + 1
    local x = w[rec.warn]
    if x and not x.rehearsal then rec.events[#rec.events + 1] = { t = x.time - rec.start, kind = "warning", text = x.text, icon = x.icon, spellId = x.spellId } end
  end
end)
function WGA.StartRecording(name)
  rec = { name = name or L["Pelea grabada"], start = GetTime(), events = {}, seen = {}, warn = #WGA.centinelaWarnings }
  recFrame:Show()
end
function WGA.StopRecording()
  if not rec then return nil end
  local r = rec
  rec = nil
  recFrame:Hide()
  if #r.events == 0 then return nil end
  local list = sub(db(), "rehearsals")
  table.insert(list, 1, { name = r.name, date = date and date("%d/%m %H:%M") or "", length = GetTime() - r.start, events = r.events })
  while #list > 10 do table.remove(list) end
  return list[1]
end
function WGA.IsRecording() return rec ~= nil end
WGA.RegisterEvent("PLAYER_REGEN_DISABLED", function()
  if db() and db().autoRecord ~= false and (WGA.CentinelaEncounter() or (IsInInstance() and UnitExists("boss1"))) and not rec then
    local enc = WGA.CentinelaEncounter()
    WGA.StartRecording(enc and enc.name or (UnitName("boss1") or L["Pelea grabada"]))
  end
end)
WGA.RegisterEvent("PLAYER_REGEN_ENABLED", function() if rec then WGA.StopRecording() end end)

-- Un ensayo de ejemplo para probar sin grabar
WGA.demoRehearsal = { name = L["Ejemplo: jefe de práctica"], date = "", length = 40, events = {
  { t = 0, kind = "bar", text = L["Golpe de fuego"], duration = 10, icon = "Interface\\Icons\\Spell_Fire_Fireball02" },
  { t = 0, kind = "bar", text = L["Fase dos"], duration = 30, icon = "Interface\\Icons\\Spell_Shadow_DeathScream" },
  { t = 10, kind = "warning", text = L["¡Sal del fuego!"], icon = "Interface\\Icons\\Spell_Fire_Fire" },
  { t = 12, kind = "bar", text = L["Golpe de fuego"], duration = 10, icon = "Interface\\Icons\\Spell_Fire_Fireball02" },
  { t = 22, kind = "warning", text = L["¡Sal del fuego!"], icon = "Interface\\Icons\\Spell_Fire_Fire" },
  { t = 30, kind = "warning", text = L["Fase dos"], icon = "Interface\\Icons\\Spell_Shadow_DeathScream" },
} }
local playing = {}
function WGA.StopRehearsal()
  for _, t in ipairs(playing) do WGA.Timer:CancelTimer(t) end
  playing = {}
  for k in pairs(WGA.bossBars) do if string.find(k, "^cenens") then WGA.bossBars[k] = nil end end
  WGA.RequestUpdate("bossmod")
end
function WGA.PlayRehearsal(r, speed)
  WGA.StopRehearsal()
  if type(r) ~= "table" then return false end
  speed = speed or 1
  for i, e in ipairs(r.events or {}) do
    playing[#playing + 1] = WGA.Timer:ScheduleTimer(function()
      if e.kind == "bar" then WGA.BossTimerStart("ens" .. i, e.text, (e.duration or 5) / speed, e.icon)
      else
        local w = WGA.centinelaWarnings
        w[#w + 1] = { text = e.text, icon = e.icon, spellId = e.spellId, time = GetTime(), rehearsal = true }
        while #w > 20 do table.remove(w, 1) end
        WGA.RequestUpdate("bossmod")
      end
    end, (e.t or 0) / speed)
  end
  WGA.Print(string.format(L["Ensayo: %s (%d sucesos)."], r.name or "?", #(r.events or {})))
  return true
end

---------------------------------------------------------------------------
-- 1. Aviso o barra de Centinela a aura en un clic
---------------------------------------------------------------------------
function WGA.RecentBossEvents()
  local out, seen = {}, {}
  local w = WGA.centinelaWarnings
  for i = #w, 1, -1 do
    local x = w[i]
    if x.text and x.text ~= "" and not seen["w" .. x.text] then seen["w" .. x.text] = true; out[#out + 1] = { kind = "warning", text = x.text, icon = x.icon } end
  end
  for _, b in pairs(WGA.bossBars) do
    if b.text and b.text ~= "" and not seen["b" .. b.text] then seen["b" .. b.text] = true; out[#out + 1] = { kind = "bar", text = b.text, icon = b.icon, source = b.source } end
  end
  for _, r in ipairs(db() and db().rehearsals or {}) do
    for _, e in ipairs(r.events) do
      local key = (e.kind == "bar" and "b" or "w") .. tostring(e.text)
      if not seen[key] then seen[key] = true; out[#out + 1] = { kind = e.kind, text = e.text, icon = e.icon, from = r.name } end
    end
  end
  return out
end
function WGA.CreateFromBossEvent(e, parentId)
  local d = WGA.NewData(e.kind == "bar" and "bar" or "text")
  local t = WGA.CopyTable(WGA.triggerDefaults.bossmod)
  t.text = e.text
  if e.kind == "warning" then
    t.what = "warning"
    d.text = "%n"
    d.fontSize = 26
    d.actions.onShow.sound = "Sound\\Interface\\RaidWarning.wav"
  else
    t.what = "timer"
    d.width, d.height = 240, 22
    d.conditions = { { trigger = 1, var = "remaining", op = "<", value = 5, changes = { { prop = "glow", value = true } } } }
  end
  d.triggers[1] = t
  local cleanName = string.sub(string.gsub(e.text, "[|\n]", ""), 1, 40)
  return WGA.Add(d, (e.kind == "bar" and L["Barra: %s"] or L["Aviso: %s"]):format(cleanName), parentId)
end

---------------------------------------------------------------------------
-- 5 y 6. Biblioteca Wargames (hermandad) y paquete de banda
---------------------------------------------------------------------------
local LIB = "WGALib"
if RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix, LIB)
elseif C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, LIB) end
local function libSend(msg, channel, target)
  if SendAddonMessage then pcall(SendAddonMessage, LIB, msg, channel, target)
  elseif C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, LIB, msg, channel, target) end
end
WGA.library = { remote = {} }
local function shortName(n) return (string.match(n or "", "^([^%-]+)") or n or "") end
function WGA.IsPublished(id) local u = uidOf(id); return u and db().published and db().published[u] or false end
local function announce(id, channel, target)
  local d = WGA.GetData(id)
  if not d or not d.uid then return end
  if WGA.MarkShareable then WGA.MarkShareable(id) end
  libSend(string.format("ANN\t%s\t%s\t%s", id, tostring(d.version or ""), d.uid), channel or "GUILD", target)
end
function WGA.Publish(id, on)
  local u = uidOf(id)
  if not u then return false end
  sub(db(), "published")[u] = on and true or nil
  if on then announce(id) end
  return true
end
function WGA.AnnounceLibrary(channel, target)
  for uid in pairs(db() and db().published or {}) do
    local id = idOfUid(uid)
    if id then announce(id, channel, target) end
  end
end
function WGA.RefreshLibrary()
  if IsInGuild and IsInGuild() then libSend("WHO", "GUILD") end
end
local offers = {}
WGA.raidOffers = offers
function WGA.PushToRaid(id)
  local d = WGA.GetData(id)
  if not d then return false end
  if WGA.MarkShareable then WGA.MarkShareable(id) end
  local g = C.GroupInfo()
  if g ~= "raid" and g ~= "party" then return false end
  libSend(string.format("OFFER\t%s\t%s", id, tostring(d.version or "")), g == "raid" and "RAID" or "PARTY")
  return true
end
local lastWho = {}
function WGA.OnLibraryMessage(prefix, msg, channel, sender)
  if prefix ~= LIB or type(msg) ~= "string" then return end
  sender = shortName(sender)
  if sender == UnitName("player") then return end
  local kind, a, b, c = string.match(msg, "^(%u+)\t?([^\t]*)\t?([^\t]*)\t?(.*)$")
  if kind == "WHO" then
    if GetTime() - (lastWho[sender] or -60) < 30 then return end
    lastWho[sender] = GetTime()
    WGA.AnnounceLibrary("WHISPER", sender)
  elseif kind == "ANN" then
    local r = WGA.library.remote
    r[sender] = r[sender] or {}
    r[sender][c] = { name = a, version = b, time = GetTime() }
    local mine = idOfUid(c)
    local md = mine and WGA.GetData(mine)
    if md and b ~= "" and WGA.CompareVersions and WGA.CompareVersions(b, md.version or "") > 0 then
      local seen = sub(db(), "libSeen")
      if seen[c] ~= b then
        seen[c] = b
        WGA.Print(string.format(L["Hay una versión nueva de '%s' (%s) en la biblioteca de %s."], mine, b, sender))
      end
    end
    WGA.Fire("LIBRARY")
  elseif kind == "OFFER" then
    offers[#offers + 1] = { from = sender, name = a, version = b, time = GetTime() }
    while #offers > 10 do table.remove(offers, 1) end
    WGA.Fire("OFFER", sender, a, b)
    if WGA.UI and WGA.UI.ShowOffer then WGA.UI.ShowOffer(sender, a, b) end
  end
end
WGA.RegisterEvent("CHAT_MSG_ADDON", function(_, prefix, msg, channel, sender) WGA.OnLibraryMessage(prefix, msg, channel, sender) end)
function WGA.AcceptOffer(sender, name)
  for i = #offers, 1, -1 do if offers[i].from == sender and offers[i].name == name then table.remove(offers, i) end end
  WGA.RequestAura(sender, name)
end
function WGA.LibraryEntries()
  local out = {}
  for sender, list in pairs(WGA.library.remote) do
    for uid, e in pairs(list) do out[#out + 1] = { from = sender, uid = uid, name = e.name, version = e.version, mine = idOfUid(uid) } end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

---------------------------------------------------------------------------
-- 17. Paquetes del launcher (addon WGAuras_Paquetes)
---------------------------------------------------------------------------
-- WGAuras_Paquetes define: WGAurasPaquetes = { { nombre = "", version = "", texto = "!WGA2!...", descripcion = "" }, ... }
function WGA.LauncherPackages()
  local list = rawget(_G, "WGAurasPaquetes")
  local out = {}
  if type(list) ~= "table" then return out end
  for _, p in ipairs(list) do
    if type(p) == "table" and type(p.texto) == "string" then
      local pkg = WGA.ParseImport(p.texto)
      if pkg then
        local target = WGA.FindUpdateTarget and WGA.FindUpdateTarget(pkg)
        local td = target and WGA.GetData(target)
        local state = "nuevo"
        if td then
          local v = p.version or pkg.data.version or ""
          state = (v ~= "" and WGA.CompareVersions(v, td.version or "") > 0) and "actualizar" or "instalado"
        end
        out[#out + 1] = { name = p.nombre or pkg.name, version = p.version or pkg.data.version, desc = p.descripcion, pkg = pkg, target = target, state = state }
      end
    end
  end
  return out
end
function WGA.InstallLauncherPackage(e)
  if not e then return nil end
  if e.target then return WGA.UpdateFromPackage(e.pkg, e.target) end
  return WGA.ImportPackage(e.pkg)
end
function WGA.CheckLauncher()
  local pending = 0
  for _, e in ipairs(WGA.LauncherPackages()) do
    if e.state ~= "instalado" then
      local seen = sub(db(), "launcherSeen")
      local key = tostring(e.name) .. "@" .. tostring(e.version)
      if not seen[key] then seen[key] = true; pending = pending + 1 end
    end
  end
  if pending > 0 then WGA.Print(string.format(L["El launcher trae %d paquete(s) nuevos o con actualización. Escribe /wga paquetes para verlos."], pending)) end
  return pending
end
WGA.RegisterEvent("PLAYER_LOGIN", function()
  if WGA.Timer then
    WGA.Timer:ScheduleTimer(function() WGA.CheckLauncher(); WGA.AnnounceLibrary(); WGA.CheckSituation() end, 8)
  end
end)
