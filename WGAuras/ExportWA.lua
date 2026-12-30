-- WarGames Auras - exportar en formato WeakAuras ("!" + DEFLATE + texto serializado)
-- Escritura propia: serializador de texto compatible, bloques DEFLATE sin
-- comprimir y codificación imprimible de 6 bits.
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

---------------------------------------------------------------------------
-- Serializador de texto (formato "^1 ... ^^")
---------------------------------------------------------------------------
local function escape(ch)
  local n = string.byte(ch)
  if n == 30 then return "~z"
  elseif n <= 32 then return "~" .. string.char(n + 64)
  elseif n == 94 then return "~}"
  elseif n == 126 then return "~|"
  elseif n == 127 then return "~{" end
end

local function frexp(v)
  if v == 0 then return 0, 0 end
  local e = math.floor(math.log(math.abs(v)) / math.log(2)) + 1
  local m = v / 2 ^ e
  if math.abs(m) >= 1 then m = m / 2; e = e + 1 elseif math.abs(m) < 0.5 then m = m * 2; e = e - 1 end
  return m, e
end

local function serializeValue(v, out, depth)
  local t = type(v)
  if t == "string" then
    out[#out + 1] = "^S" .. string.gsub(v, "[%c \94\126\127]", escape)
  elseif t == "number" then
    if v == math.floor(v) and math.abs(v) < 2 ^ 53 then
      out[#out + 1] = "^N" .. string.format("%d", v)
    elseif v ~= v then
      out[#out + 1] = "^N" .. "nan"
    else
      local m, e = frexp(v)
      out[#out + 1] = "^F" .. string.format("%.0f", m * 2 ^ 53) .. "^f" .. tostring(e - 53)
    end
  elseif t == "boolean" then
    out[#out + 1] = v and "^B" or "^b"
  elseif t == "table" then
    if depth > 40 then error("tabla demasiado profunda") end
    out[#out + 1] = "^T"
    for k, val in pairs(v) do
      local kt, vt = type(k), type(val)
      if (kt == "string" or kt == "number" or kt == "boolean") and (vt ~= "function" and vt ~= "userdata" and vt ~= "thread") then
        serializeValue(k, out, depth + 1)
        serializeValue(val, out, depth + 1)
      end
    end
    out[#out + 1] = "^t"
  else
    out[#out + 1] = "^Z"
  end
end

function WGA.SerializeText(v)
  local out = { "^1" }
  serializeValue(v, out, 0)
  out[#out + 1] = "^^"
  return table.concat(out)
end

---------------------------------------------------------------------------
-- DEFLATE con bloques guardados (válido para cualquier lector DEFLATE)
---------------------------------------------------------------------------
function WGA.DeflateStored(data)
  local out, pos, n = {}, 1, string.len(data)
  if n == 0 then return string.char(1, 0, 0, 255, 255) end
  while pos <= n do
    local len = math.min(65535, n - pos + 1)
    local final = (pos + len > n) and 1 or 0
    local nlen = 65535 - len
    out[#out + 1] = string.char(final, len % 256, math.floor(len / 256), nlen % 256, math.floor(nlen / 256))
    out[#out + 1] = string.sub(data, pos, pos + len - 1)
    pos = pos + len
  end
  return table.concat(out)
end

---------------------------------------------------------------------------
-- Codificación imprimible (3 bytes -> 4 caracteres, 6 bits por carácter)
---------------------------------------------------------------------------
local ALPHA = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789()"
local CHARS = {}
for i = 1, 64 do CHARS[i - 1] = string.sub(ALPHA, i, i) end
function WGA.EncodeForPrint(data)
  local out, n, i = {}, string.len(data), 1
  while i + 2 <= n do
    local a, b, c = string.byte(data, i, i + 2)
    local v = a + b * 256 + c * 65536
    out[#out + 1] = CHARS[v % 64] .. CHARS[math.floor(v / 64) % 64] .. CHARS[math.floor(v / 4096) % 64] .. CHARS[math.floor(v / 262144) % 64]
    i = i + 3
  end
  local rest = n - i + 1
  if rest > 0 then
    local v, mult = 0, 1
    for k = i, n do v = v + string.byte(data, k) * mult; mult = mult * 256 end
    local bits = rest * 8
    local count = math.ceil(bits / 6)
    for _ = 1, count do out[#out + 1] = CHARS[v % 64]; v = math.floor(v / 64) end
  end
  return table.concat(out)
end

---------------------------------------------------------------------------
-- Conversión de un aura de WG Auras a la estructura de WeakAuras
---------------------------------------------------------------------------
local REGION = { icon = "icon", bar = "aurabar", text = "text", texture = "texture", progresstexture = "progresstexture",
  model = "model", stopmotion = "stopmotion", group = "group", dynamicgroup = "dynamicgroup", empty = "empty" }
local GROW = { RIGHT = "RIGHT", LEFT = "LEFT", UP = "UP", DOWN = "DOWN", HCENTER = "HORIZONTAL", VCENTER = "VERTICAL", GRID = "GRID", CIRCLE = "CIRCLE" }
local OPS = { ["<"] = "<", ["<="] = "<=", [">"] = ">", [">="] = ">=", ["="] = "==", ["~="] = "~=" }

local function splitList(text)
  local list = {}
  for _, s in ipairs(WGA.Compat.split(text or "", ",")) do list[#list + 1] = s end
  return list
end

-- Filtros de unidad con los nombres que usa WeakAuras
local function exportFilters(t, tr)
  local function has(v) return type(v) == "string" and C.trim(v) ~= "" end
  local isAura = t.type == "aura"
  if t.filterRole and t.filterRole ~= "any" then
    if isAura then tr.useGroupRole, tr.group_role = true, { [t.filterRole] = true }
    else tr.use_role, tr.role = true, { single = t.filterRole, multi = { [t.filterRole] = true } } end
  end
  if has(t.filterClass) then
    local multi, first = {}, nil
    for _, c in ipairs(splitList(t.filterClass)) do c = string.upper(c); multi[c] = true; first = first or c end
    local flag = next(multi, (next(multi))) == nil   -- true: una sola; false: varias
    if isAura then tr.useClass, tr.class = true, multi else tr.use_class, tr.class = flag, { single = first, multi = multi } end
  end
  if has(t.filterNpc) then if isAura then tr.useNpcId, tr.npcId = true, t.filterNpc else tr.use_npcId, tr.npcId = true, t.filterNpc end end
  if has(t.filterName) then if isAura then tr.useUnitName, tr.unitName = true, t.filterName else tr.use_namerealm, tr.namerealm = true, t.filterName end end
  if (tonumber(t.filterMark) or 0) > 0 then if isAura then tr.useRaidMarkIndex, tr.raidMarkIndex = true, t.filterMark else tr.use_raidMarkIndex, tr.raidMarkIndex = true, t.filterMark end end
  if t.filterHostility and t.filterHostility ~= "any" then if isAura then tr.useHostility, tr.hostility = true, t.filterHostility else tr.use_hostility, tr.hostility = true, t.filterHostility end end
  if not isAura and t.filterPlayer and t.filterPlayer ~= "any" then tr.use_character, tr.character = true, t.filterPlayer == "yes" and "player" or "npc" end
  local p = isAura and "" or "use_"
  if t.ignoreSelf then tr[p .. "ignoreSelf"] = true end
  if t.ignoreDead then tr[p .. "ignoreDead"] = true end
  if t.ignoreDisconnected then tr[p .. "ignoreDisconnected"] = true end
  if t.includePets then tr[p .. "includePets"] = isAura and "PlayersAndPets" or true end
  if t.inRange then tr[p .. "inRange"] = true end
end

local convertBase
local function convertTrigger(t, notes)
  local tr, un = convertBase(t, notes)
  if tr and (t.type == "aura" or WGA.UNIT_FILTER_TYPES[t.type]) then exportFilters(t, tr) end
  return tr, un
end
convertBase = function(t, notes)
  local ty = t.type
  if ty == "aura" then
    local names, ids = {}, {}
    for _, s in ipairs(splitList(t.names)) do if tonumber(s) then ids[#ids + 1] = s else names[#names + 1] = s end end
    local tr = { type = "aura2", unit = (t.unit == "group" and "group") or t.unit, debuffType = (t.harmful == "both" and "BOTH") or (t.harmful and "HARMFUL") or "HELPFUL",
      useName = #names > 0, auranames = names, useExactSpellId = #ids > 0, auraspellids = ids,
      matchesShowOn = (t.show == "missing" and "showOnMissing") or (t.show == "always" and "showAlways") or "showOnActive" }
    if t.own or t.caster == "mine" then tr.ownOnly = true elseif t.caster == "notmine" then tr.ownOnly = false end
    if t.useStacks then tr.useStacks, tr.stacksOperator, tr.stacks = true, OPS[t.stacksOp] or ">=", tostring(t.stacks) end
    if t.useRemaining then tr.useRem, tr.remOperator, tr.rem = true, OPS[t.remainingOp] or "<", tostring(t.remaining) end
    if t.multi == "clone" or t.multi == "smart" then tr.showClones = true end
    if t.multi == "count" or t.multi == "smart" then tr.useGroup_count, tr.group_countOperator, tr.group_count = true, OPS[t.countOp] or ">=", tostring(t.count) end
    if t.tooltip then tr.fetchTooltip = true end
    return tr
  elseif ty == "cooldown" then
    local tr = { type = t.isItem and "item" or "spell", event = t.isItem and "Cooldown Progress (Item)" or "Cooldown Progress (Spell)",
      genericShowOn = (t.show == "ready" and "showOnReady") or (t.show == "always" and "showAlways") or "showOnCooldown" }
    if t.isItem then tr.itemName = tonumber(t.spell) or t.spell else tr.spellName = tonumber(t.spell) or t.spell end
    return tr
  elseif ty == "health" or ty == "power" then
    local tr = { type = "unit", event = ty == "health" and "Health" or "Power", unit = t.unit }
    if ty == "health" then
      if t.percent then tr.use_percenthealth, tr.percenthealth, tr.percenthealth_operator = true, { tostring(t.value) }, { OPS[t.op] or "<=" }
      else tr.use_health, tr.health, tr.health_operator = true, { tostring(t.value) }, { OPS[t.op] or "<=" } end
    else
      if (t.powerType or -1) >= 0 then tr.use_powertype, tr.powertype = true, t.powerType end
      if t.percent then tr.use_percentpower, tr.percentpower, tr.percentpower_operator = true, { tostring(t.value) }, { OPS[t.op] or ">=" }
      else tr.use_power, tr.power, tr.power_operator = true, { tostring(t.value) }, { OPS[t.op] or ">=" } end
    end
    return tr
  elseif ty == "cast" then
    return { type = "unit", event = "Cast", unit = t.unit }
  elseif ty == "combatlog" then
    local sub = string.upper(splitList(t.subevents)[1] or "SPELL_CAST_SUCCESS")
    local prefix, suffix = string.match(sub, "^(SPELL_PERIODIC)(_.+)$")
    if not prefix then prefix, suffix = string.match(sub, "^(%u+)(_.+)$") end
    return { type = "combatlog", event = "Combat Log", subeventPrefix = prefix or "SPELL", subeventSuffix = suffix or "_CAST_SUCCESS",
      duration = tostring(t.duration or 5), use_spellName = (t.spells or "") ~= "" or nil, spellName = (t.spells or "") ~= "" and t.spells or nil }
  elseif ty == "custom" then
    local tr = { type = "custom", custom = t.code, custom_type = (t.mode == "stateupdate" and "stateupdate") or (t.mode == "event" and "event") or "status",
      check = t.mode == "status" and "update" or "event", events = t.events }
    if t.mode == "event" and (t.duration or 0) > 0 then tr.custom_hide = "timed"; tr.duration = tostring(t.duration) end
    if t.untriggerCode and t.untriggerCode ~= "" then tr.custom_hide = "custom" end
    return tr, t.untriggerCode ~= "" and { custom = t.untriggerCode } or nil
  elseif ty == "totem" then
    return { type = "spell", event = "Totem", use_totemType = (t.slot or 0) > 0 or nil, totemType = t.slot }
  elseif ty == "swing" then
    return { type = "unit", event = "Swing Timer", hand = t.hand }
  elseif ty == "gcd" then
    return { type = "spell", event = "Global Cooldown" }
  elseif ty == "runes" then
    return { type = "unit", event = "Death Knight Rune", rune = t.rune, use_rune = (t.rune or 0) > 0 or nil }
  elseif ty == "combo" then
    return { type = "unit", event = "Power", unit = "player", use_powertype = true, powertype = 4, use_power = true, power = { tostring(t.value or 0) }, power_operator = { OPS[t.op] or ">=" } }
  elseif ty == "threat" then
    return { type = "unit", event = "Threat Situation", unit = t.unit or "target" }
  elseif ty == "form" then
    return { type = "unit", event = "Stance/Form/Aura", use_form = true, form = { single = t.form } }
  elseif ty == "status" or ty == "conditions" then
    local tr = { type = "unit", event = "Conditions", unit = "player" }
    local st = ty == "status" and t.state or nil
    local map = { combat = "use_incombat", mounted = "use_mounted", resting = "use_resting", alive = "use_alive", dead = "use_dead",
      vehicle = "use_vehicle", moving = "use_moving", stealthed = "use_HasStealth", pvp = "use_pvpflagged" }
    if st and map[st] then tr[map[st]] = true
    elseif ty == "conditions" then
      for k, v in pairs(t) do
        if map[k] and (v == "yes" or v == "no") then tr[map[k]] = v == "yes" end
      end
    else tr.use_alwaystrue = true end
    return tr
  elseif ty == "itemcount" then
    return { type = "item", event = "Item Count", itemName = tonumber(t.item) or t.item, use_count = true, count = tostring(t.value or 1), count_operator = OPS[t.op] or ">=" }
  elseif ty == "range" then
    return { type = "unit", event = "Range Check", unit = t.unit or "target", range = tostring(t.yards or t.value or 40), range_operator = "<=" }
  elseif ty == "equipment" then
    return { type = "item", event = "Item Equipped", itemName = splitList(t.items)[1] }
  elseif ty == "slotcd" then
    return { type = "item", event = "Cooldown Progress (Equipment Slot)", itemSlot = t.slot,
      genericShowOn = (t.show == "ready" and "showOnReady") or (t.show == "always" and "showAlways") or "showOnCooldown" }
  elseif ty == "known" then
    if t.kind == "talent" then return { type = "unit", event = "Talent Known", talentName = t.name, use_inverse = t.invert or nil } end
    return { type = "spell", event = "Spell Known", spellName = tonumber(t.name) or t.name, use_inverse = t.invert or nil }
  elseif ty == "stat" then
    local map = { strength = "strength", agility = "agility", stamina = "stamina", intellect = "intellect", spirit = "spirit",
      crit = "criticalrating", haste = "hasterating", mastery = "masteryrating", armor = "armorrating", dodge = "dodgerating", parry = "parryrating", block = "blockpercent" }
    local key = map[t.stat] or "strength"
    return { type = "unit", event = "Character Stats", ["use_" .. key] = true, [key] = tostring(t.value or 0), [key .. "_operator"] = OPS[t.op] or ">=" }
  elseif ty == "overlay" then
    return { type = "spell", event = "Spell Activation Overlay", spellName = splitList(t.spells)[1] }
  elseif ty == "chat" then
    return { type = "event", event = "Chat Message", use_message = (t.text or "") ~= "" or nil, message = t.text, message_operator = "find('%s')",
      use_sourceName = (t.sender or "") ~= "" or nil, sourceName = t.sender, duration = tostring(t.duration or 5) }
  elseif ty == "misc" then
    if t.kind == "xp" then return { type = "unit", event = "Experience", use_percentXP = true, percentXP = tostring(t.value or 0), percentXP_operator = OPS[t.op] or ">=" } end
    if t.kind == "money" then return { type = "unit", event = "Money", use_money = true, money = tostring((t.value or 0) * 10000), money_operator = OPS[t.op] or ">=" } end
    if t.kind == "readycheck" then return { type = "event", event = "Ready Check", duration = tostring(t.duration or 30) } end
    if t.kind == "lossofcontrol" then return { type = "unit", event = "Crowd Controlled" } end
    if t.kind == "encounter" then return { type = "event", event = "Encounter Events", eventtype = "ENCOUNTER_START" } end
  elseif ty == "bossmod" then
    local isWarn = t.what == "warning"
    return { type = "addons", event = isWarn and "Boss Mod Announce" or "Boss Mod Timer", use_message = (t.text or "") ~= "" or nil,
      message = t.text, message_operator = "find('%s')", use_remaining = t.useRemaining or nil, remaining = tostring(t.value or 5), remaining_operator = OPS[t.op] or "<=" }
  elseif ty == "currency" then
    return { type = "unit", event = "Currency", currencyId = tonumber(t.currency) or t.currency, use_value = true, value = tostring(t.value or 0), value_operator = OPS[t.op] or ">=" }
  elseif ty == "petbehavior" then
    return { type = "unit", event = "Pet Behavior", use_behavior = true, behavior = t.behavior }
  elseif ty == "queued" then
    return { type = "spell", event = "Queued Action", spellName = t.spell }
  elseif ty == "itemtype" then
    return { type = "item", event = "Item Type Equipped", itemTypeName = { single = t.itemType } }
  elseif ty == "reputation" then
    return { type = "unit", event = "Faction Reputation", use_watched = t.useWatched or nil, use_standing = (t.standing or 0) > 0 or nil, standing = t.standing }
  elseif ty == "gtfo" then
    return { type = "addons", event = "GTFO", use_alertType = (t.level or 0) > 0 or nil, alertType = t.level, duration = tostring(t.duration or 3) }
  elseif ty == "cdevent" then
    if (t.slot or 0) > 0 then return { type = "item", event = "Cooldown Ready (Equipment Slot)", itemSlot = t.slot, duration = tostring(t.duration or 3) } end
    if t.isItem then return { type = "item", event = "Cooldown Ready (Item)", itemName = tonumber(t.spell) or t.spell, duration = tostring(t.duration or 3) } end
    return { type = "spell", event = t.event == "charges" and "Charges Changed" or "Cooldown Ready (Spell)", spellName = tonumber(t.spell) or t.spell, duration = tostring(t.duration or 3) }
  elseif ty == "classspec" then
    return { type = "unit", event = "Class/Spec" }
  elseif ty == "weaponenchant" then
    return { type = "item", event = "Weapon Enchant", weapon = t.hand, use_enchant = (t.text or "") ~= "" or nil, enchant = t.text,
      showOn = t.show == "missing" and "showOnMissing" or "showOnActive" }
  elseif ty == "spellcast" then
    return { type = "event", event = "Spell Cast Succeeded", unit = t.unit, use_spellName = (t.spells or "") ~= "" or nil, spellName = splitList(t.spells)[1], duration = tostring(t.duration or 3) }
  elseif ty == "combatevent" then
    local ev = (t.event == "leave" and "PLAYER_REGEN_ENABLED") or (t.event == "encounterstart" and "ENCOUNTER_START") or (t.event == "encounterend" and "ENCOUNTER_END") or "PLAYER_REGEN_DISABLED"
    return { type = "event", event = (ev == "ENCOUNTER_START" or ev == "ENCOUNTER_END") and "Encounter Events" or "Combat Events", eventtype = ev, duration = tostring(t.duration or 3) }
  elseif ty == "equipset" then
    return { type = "item", event = "Equipment Set", use_itemSetName = true, itemSetName = t.set, inverse = t.invert or nil }
  elseif ty == "location" then
    return { type = "unit", event = "Location", use_zone = (t.zone or "") ~= "" or nil, zone = t.zone, use_subzone = (t.subzone or "") ~= "" or nil, subzone = t.subzone,
      use_zoneId = (t.zoneId or "") ~= "" or nil, zoneId = t.zoneId }
  elseif ty == "crowdcontrol" then
    return { type = "unit", event = "Crowd Controlled" }
  elseif ty == "unitinfo" then
    return { type = "unit", event = "Unit Characteristics", unit = t.unit or "target" }
  elseif ty == "groupcd" then
    notes[#notes + 1] = L["Las reutilizaciones de compañeros son propias de WG Auras; en WeakAuras quedan como 'siempre'."]
    return { type = "unit", event = "Conditions", unit = "player", use_alwaystrue = true }
  end
  notes[#notes + 1] = string.format(L["El activador '%s' no existe en WeakAuras; se exportó como 'siempre'."], tostring(ty))
  return { type = "unit", event = "Conditions", unit = "player", use_alwaystrue = true }
end

local POINT_TO_ANCHOR = { CENTER = "INNER_CENTER", TOP = "INNER_TOP", BOTTOM = "INNER_BOTTOM", LEFT = "INNER_LEFT", RIGHT = "INNER_RIGHT",
  TOPLEFT = "INNER_TOPLEFT", TOPRIGHT = "INNER_TOPRIGHT", BOTTOMLEFT = "INNER_BOTTOMLEFT", BOTTOMRIGHT = "INNER_BOTTOMRIGHT" }

local function waText(s)
  -- WG Auras: %t restante, %d duración. WeakAuras: %p restante, %t duración
  s = string.gsub(s or "", "%%(%a+%d?)", function(k)
    if k == "t" then return "%p" elseif k == "d" then return "%t" elseif k == "u" then return "%unit"
    elseif k == "src" then return "%sourceName" elseif k == "dst" then return "%destName" end
    return "%" .. k
  end)
  return s
end

local function textAnchorOut(t)
  local rel = (t.relPoint and t.relPoint ~= "") and t.relPoint or t.point or "CENTER"
  if t.relTo == "icon" then return "ICON_" .. rel end
  if t.relPoint and t.relPoint ~= "" and t.relPoint ~= t.point then return "OUTER_" .. rel end
  return POINT_TO_ANCHOR[rel] or "INNER_CENTER"
end

local function exportLoad(d, data)
  local l = data.load
  if next(l.specs or {}) then d.load.use_spec = false; d.load.spec = { multi = {} }; for k in pairs(l.specs) do d.load.spec.multi[k] = true end end
  if l.mounted == "yes" then d.load.use_mounted = true elseif l.mounted == "no" then d.load.use_mounted = false end
  if l.vehicle == "yes" then d.load.use_vehicle = true elseif l.vehicle == "no" then d.load.use_vehicle = false end
  if (l.playerName or "") ~= "" then d.load.use_name, d.load.name = true, l.playerName end
  if (l.zones or "") ~= "" then d.load.use_zone, d.load.zone = true, l.zones end
  if (l.zoneId or "") ~= "" then d.load.use_zoneIds, d.load.zoneIds = true, l.zoneId end
  if (l.minLevel or 0) > 0 then d.load.use_level, d.load.level, d.load.level_operator = true, tostring(l.minLevel), ">=" end
  if l.faction ~= "any" and l.faction then d.load.use_faction, d.load.faction = true, { single = l.faction } end
  if (l.encounterId or "") ~= "" then d.load.use_encounterid, d.load.encounterid = true, l.encounterId end
  if (l.itemEquipped or "") ~= "" then d.load.use_itemequiped, d.load.itemequiped = true, { splitList(l.itemEquipped)[1] } end
  if (l.spellKnown or "") ~= "" then d.load.use_spellknown, d.load.spellknown = true, tonumber(l.spellKnown) or l.spellKnown end
  if (l.talent or "") ~= "" then
    for _, tk in ipairs(splitList(l.talent)) do
      local neg, idx = string.match(tk, "^(!?)#(%d+)$")
      if idx then d.load.use_talent = false; d.load.talent = d.load.talent or { multi = {} }; d.load.talent.multi[tonumber(idx)] = neg ~= "!" end
    end
  end
  local function multi(key, set, map)
    if not next(set or {}) then return end
    local m = {}
    for k in pairs(set) do m[map and map[k] or k] = true end
    d.load["use_" .. key], d.load[key] = false, { multi = m }
  end
  multi("role", l.roles)
  multi("instance_type", l.instances)
  multi("size", l.sizes)
  multi("difficulty", l.difficulties)
  multi("ingroup", l.groups, { party = "group" })
  local function tri(key, v) if v == "yes" then d.load["use_" .. key] = true elseif v == "no" then d.load["use_" .. key] = false end end
  tri("alive", l.alive); tri("pvpmode", l.pvp); tri("encounter", l.inEncounter); tri("resting", l.resting)
  if (l.subzones or "") ~= "" then d.load.use_subzone, d.load.subzone = true, l.subzones end
  if (l.guild or "") ~= "" then d.load.use_guildcheck, d.load.guildcheck = true, l.guild end
  if (l.itemNotEquipped or "") ~= "" then d.load.use_not_itemequiped, d.load.not_itemequiped = true, splitList(l.itemNotEquipped) end
  if (l.spellNotKnown or "") ~= "" then d.load.use_not_spellknown, d.load.not_spellknown = true, tonumber(l.spellNotKnown) or l.spellNotKnown end
  if (l.groupSize or 0) > 0 then d.load.use_groupSize, d.load.groupSize, d.load.groupSize_operator = true, tostring(l.groupSize), l.groupSizeOp == "=" and "==" or l.groupSizeOp end
end

function WGA.ToWeakAuras(id, data, notes)
  local rt = REGION[data.regionType] or "icon"
  local d = {
    id = id, uid = data.uid, regionType = rt, internalVersion = 70,
    xOffset = data.x or 0, yOffset = data.y or 0, selfPoint = data.point or "CENTER", anchorPoint = data.anchorPoint or "CENTER",
    anchorFrameType = "SCREEN", width = data.width, height = data.height, alpha = data.alpha or 1, desc = data.desc,
    load = { use_class = nil, class = { multi = {} } }, conditions = {}, subRegions = {}, authorOptions = {}, config = {},
    animation = { start = { type = "none" }, main = { type = "none" }, finish = { type = "none" } },
    actions = { start = {}, finish = {}, init = {} },
  }
  if data.parent then d.parent = data.parent end
  if next(data.load.classes or {}) then
    d.load.use_class = false
    for cls in pairs(data.load.classes) do d.load.class.multi[cls] = true end
  end
  if data.load.combat == "in" then d.load.use_combat = true elseif data.load.combat == "out" then d.load.use_combat = false end
  exportLoad(d, data)
  if rt == "group" or rt == "dynamicgroup" then
    d.controlledChildren = {}
    local pn = data.panel
    if pn and pn.enabled then
      d.border, d.backdropColor, d.borderColor, d.borderSize, d.borderOffset = true, pn.color, pn.borderColor, pn.size, pn.pad
      d.borderEdge = pn.style == "tooltip" and "Blizzard Tooltip" or "Square Full White"
    end
    for _, cid in ipairs(data.controlledChildren or {}) do d.controlledChildren[#d.controlledChildren + 1] = cid end
    if rt == "dynamicgroup" then
      d.grow = GROW[data.grow] or "DOWN"
      d.space = data.spacing
      d.sort = (data.sort == "ascending" or data.sort == "descending") and data.sort or "none"
      d.gridWidth = data.columns
      d.useLimit = (data.limit or 0) > 0
      d.limit = data.limit
      d.align = data.align
      d.radius = data.radius
      d.stagger, d.animate = data.stagger, data.animate
      d.gridType = data.gridType
      local rowGap = (data.rowSpacing or -1) >= 0 and data.rowSpacing or data.spacing
      if string.find(string.sub(data.gridType or "RD", 1, 1), "[RLH]") then d.columnSpace, d.rowSpace = data.spacing, rowGap else d.rowSpace, d.columnSpace = data.spacing, rowGap end
      d.constantFactor = data.circleBy == "spacing" and "SPACING" or "RADIUS"
    end
    return d
  end
  -- activadores
  d.triggers = { disjunctive = (data.triggers.logic == "any" and "any") or (data.triggers.logic == "custom" and "custom") or "all",
    activeTriggerMode = (data.triggers.dynamic or 0) > 0 and data.triggers.dynamic or -10 }
  for i = 1, #data.triggers do
    local tr, untr = convertTrigger(data.triggers[i], notes)
    d.triggers[i] = { trigger = tr, untrigger = untr or {} }
  end
  -- aspecto
  if rt == "icon" then
    d.color = data.color
    d.desaturate = data.desaturate
    d.cooldown = data.swipe
    d.inverse = data.inverse
    d.iconSource = data.autoIcon and -1 or 0
    if data.icon ~= "" then d.displayIcon = tonumber(data.icon) or data.icon end
    d.zoom = math.max(0, ((data.zoom or 0.07) - 0.07) / 0.3)
    d.texXOffset, d.texYOffset, d.cooldownTextDisabled = data.texX, data.texY, data.hideNumbers or nil
    d.keepAspectRatio, d.cooldownEdge = data.keepAspect, data.cooldownEdge
  elseif rt == "aurabar" then
    d.texture = data.texture
    d.barColor = data.barColor
    d.backgroundColor = data.bgColor
    d.orientation = data.orientation
    d.icon = data.iconPos ~= "NONE"
    d.icon_side = data.iconPos == "RIGHT" and "RIGHT" or "LEFT"
    d.spark = data.spark
    d.enableGradient, d.barColor2 = data.gradient, data.gradientColor
    d.gradientOrientation = data.gradientDir ~= "" and data.gradientDir or (string.find(data.orientation, "VERTICAL") and "VERTICAL" or "HORIZONTAL")
    d.smoothProgress, d.icon_color = data.smooth, data.iconColor
    if data.sparkTexture ~= "" then d.sparkTexture = data.sparkTexture end
    d.sparkBlendMode, d.sparkOffsetX, d.sparkOffsetY = data.sparkBlend, data.sparkX, data.sparkY
    d.inverse = data.inverse
  elseif rt == "text" then
    d.displayText = waText(data.text)
    d.fontSize = data.size
    d.font = "Friz Quadrata TT"
    d.outline = (data.outline == "" and "None") or data.outline
    d.color = data.color
    d.justify = data.justify
  elseif rt == "texture" then
    d.texture = data.texture
    d.color = data.color
    d.blendMode = data.blend
    d.rotation = data.rotation
    d.mirror = data.mirror
    d.desaturate = data.desaturate
  elseif rt == "progresstexture" then
    d.foregroundTexture = data.texture
    d.foregroundColor = data.fgColor
    d.backgroundColor = data.bgColor
    d.orientation = (data.mode == "linear" and data.orientation) or (data.clockwise and "CLOCKWISE" or "ANTICLOCKWISE")
    d.inverse = data.inverse
  elseif rt == "stopmotion" then
    d.foregroundTexture = data.texture
    d.customForegroundRows, d.customForegroundColumns, d.customForegroundFrames = data.rows, data.columns, data.frames
    d.frameRate = data.fps
    d.animationType = data.mode == "progress" and "progress" or "loop"
  elseif rt == "model" then
    d.model_path = data.model
    d.modelIsUnit = data.useUnit
  end
  for _, t in ipairs(data.texts or {}) do
    d.subRegions[#d.subRegions + 1] = { type = "subtext", text_text = waText(t.text), text_fontSize = t.size, text_color = t.color,
      text_anchorPoint = textAnchorOut(t), anchor_point = textAnchorOut(t), anchorXOffset = t.x, anchorYOffset = t.y,
      text_selfPoint = t.point or "CENTER", text_anchorXOffset = t.x, text_anchorYOffset = t.y,
      text_justify = t.justify, text_visible = t.visible ~= false, text_outline = (t.outline == "" and "None") or t.outline, text_shadowColor = t.shadowColor }
  end
  if data.glow and data.glow.enabled ~= nil then
    d.subRegions[#d.subRegions + 1] = { type = "subglow", glow = data.glow.enabled, glowType = ({ pixel = "Pixel", pulse = "buttonOverlay", sparkle = "ACShine" })[data.glow.type] or "Pixel",
      useGlowColor = true, glowColor = data.glow.color, glowLines = data.glow.lines, glowFrequency = data.glow.speed, glowThickness = data.glow.thickness }
  end
  if data.border and data.border.enabled then
    d.subRegions[#d.subRegions + 1] = { type = "subborder", border_visible = true, border_size = data.border.size, border_color = data.border.color }
  end
  -- más elementos
  for _, sd in ipairs(data.subs or {}) do
    if sd.type == "glow" then
      d.subRegions[#d.subRegions + 1] = { type = "subglow", glow = sd.enabled, glowType = ({ pixel = "Pixel", pulse = "buttonOverlay", sparkle = "ACShine" })[sd.glowType] or "Pixel",
        useGlowColor = true, glowColor = sd.color, glowLines = sd.lines, glowFrequency = sd.speed, glowThickness = sd.thickness }
    elseif sd.type == "border" then
      d.subRegions[#d.subRegions + 1] = { type = "subborder", border_visible = sd.enabled, border_size = sd.size, border_color = sd.color, border_offset = sd.inset }
    elseif sd.type == "tick" then
      d.subRegions[#d.subRegions + 1] = { type = "subtick", tick_visible = sd.enabled, tick_placements = { tostring(sd.position) },
        tick_placement_mode = sd.percent and "AtPercent" or "AtValue", tick_color = sd.color, tick_thickness = sd.width }
    elseif sd.type == "texture" then
      d.subRegions[#d.subRegions + 1] = { type = "subtexture", textureVisible = sd.enabled, textureTexture = sd.texture, textureColor = sd.color,
        textureBlendMode = sd.blend, width = sd.width, height = sd.height, rotation = sd.rotation }
    elseif sd.type == "model" then
      d.subRegions[#d.subRegions + 1] = { type = "submodel", model_visible = sd.enabled, model_path = sd.model, model_fileId = tostring(sd.model) }
    elseif sd.type == "background" then
      d.subRegions[#d.subRegions + 1] = { type = "subbackground" }
    elseif sd.type == "stopmotion" then
      d.subRegions[#d.subRegions + 1] = { type = "substopmotion", stopmotionVisible = sd.enabled, stopmotionTexture = sd.texture, stopmotionColor = sd.color,
        stopmotionBlendMode = sd.blend, customRows = sd.rows, customColumns = sd.columns, customFrames = sd.frames, frameRate = sd.fps,
        animationType = sd.mode == "progress" and "progress" or "loop", width = sd.width, height = sd.height }
    elseif sd.type == "linear" then
      d.subRegions[#d.subRegions + 1] = { type = "sublineartexture", linearTextureVisible = sd.enabled, linearTextureColor = sd.color,
        linearTextureOrientation = sd.orientation, linearTextureInverse = sd.inverse }
    elseif sd.type == "circular" then
      d.subRegions[#d.subRegions + 1] = { type = "subcirculartexture", circularTextureVisible = sd.enabled, circularTextureColor = sd.color,
        circularTextureClockwise = sd.clockwise, circularTextureInverse = sd.inverse, circularTextureStartAngle = 90 - (sd.startAngle or 90) }
    end
  end
  -- anclaje
  local at = data.anchorTo or "screen"
  if at == "aura" then d.anchorFrameType, d.anchorFrameFrame = "SELECTFRAME", "WeakAuras:" .. tostring(data.anchorFrame)
  elseif at == "frame" then d.anchorFrameType, d.anchorFrameFrame = "SELECTFRAME", data.anchorFrame
  elseif at == "cursor" then d.anchorFrameType = "MOUSE"
  elseif at == "unitframe" then d.anchorFrameType = "UNITFRAME"
  elseif at == "nameplate" then d.anchorFrameType = data.anchorUnit == "player" and "PRD" or "NAMEPLATE"
  elseif at == "code" then d.anchorFrameType, d.customAnchor = "CUSTOM", data.anchorCode end
  if data.enabled == false then d.load.use_never = true end
  -- opciones de autor
  local function authorOut(list)
    local out = {}
    for _, o in ipairs(list or {}) do
      local x = { type = o.type, key = o.key, name = o.name, desc = o.desc, default = o.default, min = o.min, max = o.max, step = o.step, values = o.values, width = 1 }
      if o.type == "header" or o.type == "description" then x.text = o.name end
      if o.type == "group" then x.groupType = o.groupType or "simple"; x.subOptions = authorOut(o.subOptions); x.collapse = false; x.limitType = "none"; x.size = 10 end
      out[#out + 1] = x
    end
    return out
  end
  d.authorOptions = authorOut(data.authorOptions)
  d.config = WGA.CopyTable(data.config or {})
  -- animaciones
  local WAANIM = { fade = "fade", slide = "slidetop", zoom = "grow", bounce = "bounce", pulse = "pulse", flash = "alphaPulse", shake = "shake", spin = "spin" }
  for _, phase in ipairs({ "start", "main", "finish" }) do
    local an = data.animation and data.animation[phase]
    if an and an.type and an.type ~= "none" then
      if an.type == "props" then
        local x = { type = "custom", duration = tostring(an.duration or 0.5), duration_type = an.relative and "relative" or "seconds", easeType = "none" }
        local function fn(code, args, call) if code and code ~= "" then return "function(" .. args .. ")\n  local f = " .. code .. "\n  return " .. call .. "\nend" end end
        if (an.alphaCode or "") ~= "" then x.use_alpha, x.alphaType, x.alphaFunc = true, "custom", fn(an.alphaCode, "progress, start, delta", "f(progress)") end
        if (an.translateCode or "") ~= "" then x.use_translate, x.translateType, x.translateFunc = true, "custom", fn(an.translateCode, "progress, startX, startY, deltaX, deltaY", "f(progress)") end
        if (an.scaleCode or "") ~= "" then x.use_scale, x.scaleType, x.scaleFunc = true, "custom", fn(an.scaleCode, "progress, startX, startY, scaleX, scaleY", "f(progress), f(progress)") end
        if (an.rotateCode or "") ~= "" then x.use_rotate, x.rotateType, x.rotateFunc = true, "custom", fn(an.rotateCode, "progress, start, delta", "f(progress)") end
        if (an.colorCode or "") ~= "" then x.use_color, x.colorType, x.colorFunc = true, "custom", fn(an.colorCode, "progress, r1, g1, b1, a1, r2, g2, b2, a2", "f(progress)") end
        d.animation[phase] = x
      elseif WAANIM[an.type] then
        d.animation[phase] = { type = "preset", preset = WAANIM[an.type], duration = tostring(an.duration or 0.3), duration_type = "seconds" }
      else
        notes[#notes + 1] = string.format(L["La animación '%s' no existe en WeakAuras; no se exportó."], tostring(an.type))
      end
    end
  end
  -- acciones
  local a = data.actions
  if a.onShow.message ~= "" then d.actions.start.do_message, d.actions.start.message, d.actions.start.message_type = true, waText(a.onShow.message), a.onShow.channel end
  if a.onShow.sound ~= "" then d.actions.start.do_sound, d.actions.start.sound = true, a.onShow.sound end
  if a.onShow.code ~= "" then d.actions.start.do_custom, d.actions.start.custom = true, a.onShow.code end
  if a.onHide.code ~= "" then d.actions.finish.do_custom, d.actions.finish.custom = true, a.onHide.code end
  if a.init ~= "" then d.actions.init.do_custom, d.actions.init.custom = true, a.init end
  -- condiciones
  local glowIndex, borderIndex, textIndex
  for i, sr in ipairs(d.subRegions) do
    if sr.type == "subglow" and not glowIndex then glowIndex = i end
    if sr.type == "subborder" and not borderIndex then borderIndex = i end
    if sr.type == "subtext" and not textIndex then textIndex = i end
  end
  if not glowIndex and next(data.conditions) then
    d.subRegions[#d.subRegions + 1] = { type = "subglow", glow = false, glowType = "Pixel", useGlowColor = false }
    glowIndex = #d.subRegions
  end
  local VAR = { show = "show", remaining = "expirationTime", duration = "duration", stacks = "stacks", oncd = "onCooldown",
    nousable = "insufficientResources", usable = "spellUsable", inrange = "spellInRange", percent = "percenthealth",
    value = "value", max = "total", charges = "charges", interruptible = "interruptible" }
  local BOOL = { show = true, onCooldown = true, insufficientResources = true, spellUsable = true, spellInRange = true, interruptible = true }
  local GLOBAL = { always = "alwaystrue", incombat = "incombat", hastarget = "hastarget", attackable = "attackabletarget" }
  local function check(c)
    if GLOBAL[c.var] then return { trigger = -1, variable = GLOBAL[c.var], value = (c.value == true or c.value == 1) and 1 or 0 } end
    local var = c.var == "field" and c.field or VAR[c.var]
    if c.var == "inactive" then return { trigger = c.trigger or 1, variable = "show", value = 0 } end
    if c.var == "outrange" then return { trigger = c.trigger or 1, variable = "spellInRange", value = 0 } end
    if not var then notes[#notes + 1] = string.format(L["La condición sobre '%s' no existe en WeakAuras; no se exportó."], tostring(c.var)); return nil end
    local k = { trigger = c.trigger or 1, variable = var }
    if BOOL[var] then k.value = (c.value == true or c.value == 1) and 1 or 0
    else k.op = (c.op == "=" and "==") or c.op or "=="; k.value = tostring(c.value or 0) end
    return k
  end
  if data.hoverTip then d.useTooltip = true end
  local function change(ch)
    local p, v = ch.prop, ch.value
    if p == "glow" and glowIndex then return { property = "sub." .. glowIndex .. ".glow", value = v and true or false } end
    if p == "glowColor" and glowIndex then return { property = "sub." .. glowIndex .. ".glowColor", value = v } end
    if p == "textColor" and textIndex then return { property = "sub." .. textIndex .. ".text_color", value = v } end
    if p == "text" and textIndex then return { property = "sub." .. textIndex .. ".text_text", value = waText(tostring(v or "")) } end
    if p == "fontSize" and textIndex then return { property = "sub." .. textIndex .. ".text_fontSize", value = v } end
    if p == "borderColor" and borderIndex then return { property = "sub." .. borderIndex .. ".border_color", value = v } end
    if p == "alpha" or p == "color" or p == "desaturate" or p == "inverse" or p == "width" or p == "height" then return { property = p, value = v } end
    if p == "barColor" then return { property = "barColor", value = v } end
    if p == "bgColor" then return { property = "backgroundColor", value = v } end
    if p == "xOffset" then return { property = "xOffsetRelative", value = v } end
    if p == "yOffset" then return { property = "yOffsetRelative", value = v } end
    if p == "scale" then return { property = rt == "icon" and "zoom" or "scale", value = v } end
    if p == "sound" then return { property = "sound", value = { sound = v, sound_type = "Play", sound_channel = ch.channel } } end
    if p == "message" then return { property = "chat", value = { message = waText(tostring(v or "")), message_type = ch.channel or "PRINT" } } end
    if p == "code" then return { property = "customcode", value = { custom = tostring(v or "") } } end
    notes[#notes + 1] = string.format(L["El cambio '%s' no existe en WeakAuras; no se exportó."], tostring(p))
    return nil
  end
  for _, c in ipairs(data.conditions or {}) do
    local first = check(c)
    if first then
      local out = { check = first, changes = {} }
      if type(c.extra) == "table" and #c.extra > 0 then
        local list = { first }
        local function nested(k)
          if type(k.checks) ~= "table" then return check(k) end
          local out = {}
          for _, x in ipairs(k.checks) do local y = nested(x); if y then out[#out + 1] = y end end
          return #out > 0 and { trigger = -2, variable = k.combine == "or" and "OR" or "AND", checks = out } or nil
        end
        for _, k in ipairs(c.extra) do local x = nested(k); if x then list[#list + 1] = x end end
        out.check = { trigger = -2, variable = c.combine == "or" and "OR" or "AND", checks = list }
      end
      if c.elseIf then out.linked = true end
      for _, ch in ipairs(c.changes or {}) do local x = change(ch); if x then out.changes[#out.changes + 1] = x end end
      d.conditions[#d.conditions + 1] = out
    end
  end
  return d
end

-- Texto para pegar en WeakAuras
function WGA.ExportWeakAuras(id)
  local data = WGA.GetData(id)
  if not data then return nil end
  local notes = {}
  local payload = { m = "d", d = WGA.ToWeakAuras(id, data, notes), c = {}, s = "5.22.1", v = 1421 }
  payload.d.parent = nil
  if WGA.IsGroup(data) then
    local function walk(g, depth)
      if depth > 20 then return end
      for _, cid in ipairs(g.controlledChildren) do
        local c = WGA.GetData(cid)
        if c then
          payload.c[#payload.c + 1] = WGA.ToWeakAuras(cid, c, notes)
          if WGA.IsGroup(c) then walk(c, depth + 1) end
        end
      end
    end
    walk(data, 0)
  end
  return "!" .. WGA.EncodeForPrint(WGA.DeflateStored(WGA.SerializeText(payload))), notes
end
