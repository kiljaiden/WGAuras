-- WarGames Auras - conversión de auras exportadas desde WeakAuras
-- Traduce los datos de WeakAuras al modelo de WG Auras. Lo que no tiene
-- equivalente se anota en pkg.notes para mostrarlo al importar.
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L
local C = WGA.Compat

local convertAuthorOptions
local function num(v, default)
  if type(v) == "table" then v = v[1] end
  return tonumber(v) or default
end
local function str(v, default)
  if type(v) == "table" then v = v[1] end
  if v == nil then return default end
  return tostring(v)
end
local function op(v, default)
  v = str(v, default or ">=")
  if v == "==" then return "=" end
  if v == "!=" then return "~=" end
  return v
end
local function color(c, default)
  if type(c) == "table" and tonumber(c[1]) then
    return { tonumber(c[1]) or 1, tonumber(c[2]) or 1, tonumber(c[3]) or 1, tonumber(c[4]) or 1 }
  end
  return default and WGA.CopyTable(default) or { 1, 1, 1, 1 }
end

-- WeakAuras: %p = tiempo restante, %t = duración total. WG Auras: %t y %d.
local TOKEN_MAP = { p = "t", t = "d", n = "n", s = "s", i = "", c = "c", unit = "u", sourceName = "src", destName = "dst",
  tooltip = "tt", tooltip1 = "tt1", tooltip2 = "tt2", tooltip3 = "tt3", matchCount = "mc", spellId = "id", casterName = "caster",
  value = "v", total = "m", stacks = "s", name = "n", icon = "", percenthealth = "p", percentpower = "p", health = "v", power = "v",
  maxhealth = "m", maxpower = "m", duration = "d", progress = "t",
  unitName = "u", destUnitName = "dst", expirationTime = "t", affected = "{affected}", unaffected = "{unaffected}", totalStacks = "{totalStacks}",
  unitCount = "{unitsTotal}", maxUnitCount = "{unitsTotal}", stackSum = "{totalStacks}" }
local function convertText(s)
  if type(s) ~= "string" then return "" end
  s = string.gsub(s, "%%({?)(%d*)%.?([%a_][%w_]*)(}?)", function(open, idx, key, close)
    local pre = (idx ~= "" and (idx .. ".") or "")
    local mapped = TOKEN_MAP[key]
    if mapped == nil then
      if open == "{" and close == "}" then return "%{" .. pre .. key .. "}" end
      local first = string.sub(key, 1, 1)
      mapped = TOKEN_MAP[first]
      if mapped and string.len(key) <= 2 then return "%" .. pre .. mapped .. string.sub(key, 2) end
      return "%{" .. pre .. key .. "}"
    end
    if mapped == "" then return "" end
    local own = string.match(mapped, "^{(.+)}$")
    if own then return "%{" .. pre .. own .. "}" end
    return "%" .. pre .. mapped
  end)
  return s
end
WGA.ConvertWAText = convertText

local STRATA = { [2] = "BACKGROUND", [3] = "LOW", [4] = "MEDIUM", [5] = "HIGH", [6] = "DIALOG", [7] = "FULLSCREEN", [8] = "FULLSCREEN_DIALOG", [9] = "TOOLTIP" }

local function mediaPath(value, kind, default)
  if type(value) ~= "string" or value == "" then return default end
  if string.find(value, "\\") or string.find(value, "/") then return WGA.MediaFor(value, kind) end
  for _, e in ipairs(WGA.media[kind] or {}) do
    if e[2] == value then return e[1] end
  end
  return default
end

-- anclas de texto de WeakAuras -> punto del texto y punto de la región
local OUTER = {
  OUTER_TOP = { "BOTTOM", "TOP" }, OUTER_BOTTOM = { "TOP", "BOTTOM" },
  OUTER_LEFT = { "RIGHT", "LEFT" }, OUTER_RIGHT = { "LEFT", "RIGHT" },
  OUTER_TOPLEFT = { "BOTTOMLEFT", "TOPLEFT" }, OUTER_TOPRIGHT = { "BOTTOMRIGHT", "TOPRIGHT" },
  OUTER_BOTTOMLEFT = { "TOPLEFT", "BOTTOMLEFT" }, OUTER_BOTTOMRIGHT = { "TOPRIGHT", "BOTTOMRIGHT" },
  OUTER_LEFTTOP = { "TOPRIGHT", "TOPLEFT" }, OUTER_LEFTBOTTOM = { "BOTTOMRIGHT", "BOTTOMLEFT" },
  OUTER_RIGHTTOP = { "TOPLEFT", "TOPRIGHT" }, OUTER_RIGHTBOTTOM = { "BOTTOMLEFT", "BOTTOMRIGHT" },
}
local function textAnchor(a)
  a = type(a) == "string" and a or "CENTER"
  if OUTER[a] then return OUTER[a][1], OUTER[a][2] end
  local inner = string.match(a, "^INNER_(.+)$") or string.match(a, "^ICON_(.+)$") or string.match(a, "^SPARK_?(.*)$") or a
  local valid = { CENTER = 1, TOP = 1, BOTTOM = 1, LEFT = 1, RIGHT = 1, TOPLEFT = 1, TOPRIGHT = 1, BOTTOMLEFT = 1, BOTTOMRIGHT = 1 }
  if not valid[inner] then inner = "CENTER" end
  return inner, inner
end

-- Formato de los números y nombres de un texto ("..._format_1.unitName_abbreviate"...)
local function textFormat(src, prefix, out)
  local plen = string.len(prefix)
  local function each(suffix, fn)
    for k, v in pairs(src) do
      if type(k) == "string" and string.sub(k, 1, plen) == prefix and string.sub(k, -string.len(suffix)) == suffix then fn(v, string.sub(k, plen + 1, -string.len(suffix) - 1)) end
    end
  end
  local precision, threshold
  each("_time_precision", function(v, tk) if tk == "p" or not precision then precision = tonumber(v) end end)
  each("_time_dynamic_threshold", function(v, tk) if tk == "p" or not threshold then threshold = tonumber(v) end end)
  if precision then out.decimals = math.max(0, math.min(3, precision)) end
  if threshold and precision and precision > 0 then
    if threshold > 0 then out.decimalsBelow = threshold else out.decimals, out.timeFormat = 0, "seconds" end
  end
  each("_format", function(v) if v == "BigNumber" then out.abbreviate = true end end)
  each("_color", function(v) if v == "class" then out.classColor = true end end)
  each("_realm_name", function(v) if v == "never" and out.nameFormat == "" then out.nameFormat = "norealm" end end)
  local cut, max
  each("_abbreviate", function(v) if v == true then cut = true end end)
  each("_abbreviate_max", function(v) max = tonumber(v) or max end)
  if cut then out.maxChars = max or 8 end
end

local function shadowOf(src, prefix, out)
  local x, y = num(src[prefix .. "shadowXOffset"], 0), num(src[prefix .. "shadowYOffset"], 0)
  if x ~= 0 or y ~= 0 then
    out.shadow, out.shadowX, out.shadowY = true, x, y
    out.shadowColor = color(src[prefix .. "shadowColor"], { 0, 0, 0, 1 })
  end
  if src[prefix .. "automaticWidth"] == "Fixed" then
    out.fixedWidth = num(src[prefix .. "fixedWidth"], 0)
    out.wordWrap = src[prefix .. "wordWrap"] ~= "Elide"
  end
end

local function newText(t, isBar)
  -- las versiones nuevas guardan anchor_point; las antiguas, text_anchorPoint
  local anchor = t.anchor_point or t.text_anchorPoint or t.anchorPoint
  local point, rel = textAnchor(anchor)
  if type(t.text_selfPoint) == "string" and t.text_selfPoint ~= "AUTO" then point = t.text_selfPoint end
  local relTo = ""
  if isBar and type(anchor) == "string" then
    if string.find(anchor, "^ICON_") then relTo = "icon" elseif string.find(anchor, "^INNER_") then relTo = "bar" end
  end
  local ox, oy = num(t.text_anchorXOffset, 0), num(t.text_anchorYOffset, 0)
  if t.anchor_point or t.text_anchorXOffset == nil then ox = num(t.anchorXOffset, ox) end
  if t.anchor_point or t.text_anchorYOffset == nil then oy = num(t.anchorYOffset, oy) end
  local justify = t.text_justify or (string.find(point, "LEFT") and "LEFT") or (string.find(point, "RIGHT") and "RIGHT") or "CENTER"
  local out = WGA.NewSubText({
    text = convertText(t.text_text or ""),
    point = point, relPoint = rel, relTo = relTo,
    x = ox, y = oy,
    size = num(t.text_fontSize, 12),
    font = mediaPath(t.text_font, "font", "Fonts\\FRIZQT__.TTF"),
    outline = (t.text_fontType == "None" or t.text_fontType == "") and "" or (t.text_fontType or "OUTLINE"),
    color = color(t.text_color),
    justify = justify,
    visible = t.text_visible ~= false,
  })
  textFormat(t, "text_text_format_", out)
  shadowOf(t, "text_", out)
  return out
end

local GLOW_TYPES = { buttonOverlay = "pulse", Pixel = "pixel", ACShine = "sparkle", Proc = "pulse" }

local function convertSubRegions(src, data, notes)
  local texts = {}
  local seenGlow, seenBorder = false, false
  data.subs = data.subs or {}
  local where = {}          -- [número en WeakAuras] = "text:i", "sub:i", "glow" o "border"
  data.importMap = where
  for n, sr in ipairs(type(src.subRegions) == "table" and src.subRegions or {}) do
    if type(sr) == "table" then
      local before = #data.subs
      if sr.type == "subtext" then
        local t = newText(sr, src.regionType == "aurabar")
        texts[#texts + 1] = t
        where[n] = "text:" .. #texts
      elseif sr.type == "subglow" then
        if not seenGlow then
          seenGlow = true
          where[n] = "glow"
          data.glow.enabled = sr.glow and true or false
          data.glow.type = GLOW_TYPES[sr.glowType] or "pixel"
          if sr.useGlowColor and sr.glowColor then data.glow.color = color(sr.glowColor) end
          data.glow.lines = num(sr.glowLines, 8)
          data.glow.speed = num(sr.glowFrequency, 0.25)
          data.glow.thickness = num(sr.glowThickness, 2)
        else
          local g = WGA.NewSub("glow")
          g.enabled = sr.glow and true or false
          g.glowType = GLOW_TYPES[sr.glowType] or "pixel"
          if sr.useGlowColor and sr.glowColor then g.color = color(sr.glowColor) end
          g.lines, g.speed, g.thickness = num(sr.glowLines, 8), num(sr.glowFrequency, 0.25), num(sr.glowThickness, 2)
          data.subs[#data.subs + 1] = g
        end
      elseif sr.type == "subborder" then
        if not seenBorder then
          seenBorder = true
          where[n] = "border"
          data.border.enabled = sr.border_visible and true or false
          data.border.size = num(sr.border_size, 1)
          data.border.color = color(sr.border_color, { 0, 0, 0, 1 })
        else
          local b = WGA.NewSub("border")
          b.enabled = sr.border_visible and true or false
          b.size, b.color = num(sr.border_size, 1), color(sr.border_color, { 0, 0, 0, 1 })
          data.subs[#data.subs + 1] = b
        end
      elseif sr.type == "subtick" then
        local tk = WGA.NewSub("tick")
        tk.position = num(type(sr.tick_placements) == "table" and sr.tick_placements[1] or sr.tick_placement, 50)
        tk.percent = sr.tick_placement_mode ~= "AtValue"
        tk.color = color(sr.tick_color, tk.color)
        tk.width = num(sr.tick_thickness, 2)
        if sr.automatic_length == false then
          local across = string.find(tostring(src.orientation or ""), "VERTICAL") and num(src.width, 1) or num(src.height, 1)
          tk.length = math.max(1, math.min(100, num(sr.tick_length, across) / math.max(1, across) * 100))
        end
        tk.vertical = string.find(tostring(src.orientation or ""), "VERTICAL") ~= nil
        tk.enabled = sr.tick_visible ~= false
        data.subs[#data.subs + 1] = tk
      elseif sr.type == "subtexture" then
        local tx = WGA.NewSub("texture")
        if type(sr.textureTexture) == "string" and sr.textureTexture ~= "" then tx.texture = sr.textureTexture end
        tx.color = color(sr.textureColor, tx.color)
        tx.blend = sr.textureBlendMode or "ADD"
        tx.width, tx.height = num(sr.width, data.width or 64), num(sr.height, data.height or 64)
        tx.enabled = sr.textureVisible ~= false
        data.subs[#data.subs + 1] = tx
      elseif sr.type == "submodel" then
        local m = WGA.NewSub("model")
        m.model = tostring(sr.model_fileId or sr.model_path or m.model)
        m.enabled = sr.model_visible ~= false
        data.subs[#data.subs + 1] = m
      elseif sr.type == "substopmotion" then
        local sm = WGA.NewSub("stopmotion")
        local tex = mediaPath(sr.stopmotionTexture, "texture", sm.texture)
        sm.texture = tex
        sm.rows, sm.columns = num(sr.customRows, 16), num(sr.customColumns, 16)
        sm.frames = num(sr.customFrames, 0) > 0 and num(sr.customFrames, 1) or sm.rows * sm.columns
        sm.fps = num(sr.frameRate, 15)
        sm.mode = sr.animationType == "progress" and "progress" or "loop"
        sm.color = color(sr.stopmotionColor, sm.color)
        sm.blend = sr.stopmotionBlendMode or "BLEND"
        sm.width, sm.height = num(sr.width, data.width or 32), num(sr.height, data.height or 32)
        sm.enabled = sr.stopmotionVisible ~= false
        data.subs[#data.subs + 1] = sm
      elseif sr.type == "sublineartexture" then
        local ln = WGA.NewSub("linear")
        ln.color = color(sr.linearTextureColor, ln.color)
        ln.orientation = (sr.linearTextureOrientation == "VERTICAL" or sr.linearTextureOrientation == "VERTICAL_INVERSE") and "VERTICAL" or "HORIZONTAL"
        ln.inverse = sr.linearTextureInverse and true or false
        ln.enabled = sr.linearTextureVisible ~= false
        data.subs[#data.subs + 1] = ln
      elseif sr.type == "subcirculartexture" then
        local cr = WGA.NewSub("circular")
        cr.color = color(sr.circularTextureColor, cr.color)
        cr.clockwise = sr.circularTextureClockwise ~= false
        cr.inverse = sr.circularTextureInverse and true or false
        cr.startAngle = 90 - num(sr.circularTextureStartAngle, 0)
        cr.scale = num(sr.scale, 1)
        cr.enabled = sr.circularTextureVisible ~= false
        data.subs[#data.subs + 1] = cr
      elseif sr.type == "subbackground" and data.regionType ~= "bar" and data.regionType ~= "icon" then
        data.subs[#data.subs + 1] = WGA.NewSub("background")
      elseif sr.type ~= "subbackground" and sr.type ~= "subforeground" then
        notes[#notes + 1] = string.format(L["Elemento '%s' no disponible; se omitió."], tostring(sr.type))
      end
      if #data.subs > before then where[n] = "sub:" .. #data.subs end
    end
  end
  -- formato antiguo de textos
  for i = 1, 2 do
    local key = "text" .. i
    if type(src[key]) == "string" and src[key .. "Enabled"] ~= false then
      local point, rel = textAnchor(src[key .. "Point"])
      texts[#texts + 1] = WGA.NewSubText({ text = convertText(src[key]), point = point, relPoint = rel,
        size = num(src[key .. "FontSize"], 12), color = color(src[key .. "Color"]),
        font = mediaPath(src[key .. "Font"], "font", "Fonts\\FRIZQT__.TTF") })
    end
  end
  if src.displayTextLeft or src.displayTextRight then
    if src.displayTextLeft then texts[#texts + 1] = WGA.NewSubText({ text = convertText(src.displayTextLeft), point = "LEFT", relPoint = "LEFT", x = 4, justify = "LEFT", size = num(src.textSize, 12) }) end
    if src.displayTextRight then texts[#texts + 1] = WGA.NewSubText({ text = convertText(src.displayTextRight), point = "RIGHT", relPoint = "RIGHT", x = -4, justify = "RIGHT", size = num(src.timerSize or src.textSize, 12) }) end
  end
  if src.displayStacks and data.regionType == "icon" and #texts == 0 then
    texts[#texts + 1] = WGA.NewSubText({ text = convertText(src.displayStacks), point = "BOTTOMRIGHT", relPoint = "BOTTOMRIGHT", x = -2, y = 2, justify = "RIGHT" })
  end
  data.texts = texts
end

---------------------------------------------------------------------------
-- Activadores
---------------------------------------------------------------------------
local UNIT_MAP = { player = "player", target = "target", focus = "focus", pet = "pet", targettarget = "targettarget",
  group = "group", party = "party", raid = "raid", boss = "boss", arena = "arena", nameplate = "nameplate",
  mouseover = "mouseover", member = "group", multi = "multi", focustarget = "focustarget", pettarget = "pettarget",
  vehicle = "vehicle", softenemy = "target", softfriend = "target", none = "player" }
for i = 1, 5 do UNIT_MAP["boss" .. i], UNIT_MAP["arena" .. i], UNIT_MAP["party" .. i] = "boss" .. i, "arena" .. i, i < 5 and "party" .. i or nil end

local function listToText(t)
  if type(t) == "table" then
    local out = {}
    for _, v in ipairs(t) do if v ~= nil and tostring(v) ~= "" then out[#out + 1] = tostring(v) end end
    return table.concat(out, ", ")
  end
  if t == nil then return "" end
  return tostring(t)
end

local function joinLists(a, b)
  local s1, s2 = listToText(a), listToText(b)
  if s1 ~= "" and s2 ~= "" then return s1 .. ", " .. s2 end
  return s1 ~= "" and s1 or s2
end

local function unitOf(t, notes)
  local u = UNIT_MAP[t.unit or "player"]
  if t.unit == "member" and t.specificUnit then u = tostring(t.specificUnit) end   -- unidad escrita a mano
  if not u then
    notes[#notes + 1] = string.format(L["Unidad '%s' no disponible; se usó el objetivo."], tostring(t.unit))
    u = "target"
  end
  if u == "nameplate" and not C.hasNameplateUnits then
    notes[#notes + 1] = L["Las unidades de placas requieren AwesomeWotlk/AwesomeTBC en este cliente."]
  end
  return u
end

-- "single" vale con use_x = true; "multi" con use_x = false. Mezclarlos cuela
-- valores viejos que WeakAuras guarda pero no usa.
local function chosen(field, use)
  local out = {}
  if use == nil then return out end
  if type(field) ~= "table" then if use and field ~= nil then out[field] = true end return out end
  if use == true then
    if field.single ~= nil then out[field.single] = true end
  elseif type(field.multi) == "table" then
    for k, v in pairs(field.multi) do if v then out[k] = true end end
  end
  return out
end
local function keysText(set)
  local list = {}
  for k in pairs(set) do list[#list + 1] = tostring(k) end
  table.sort(list)
  return table.concat(list, ", ")
end
local function rangeOf(ops, values, default)
  if type(values) == "table" then
    return op(type(ops) == "table" and ops[1] or ops, default), num(values[1], 0)
  end
  return op(ops, default), num(values, 0)
end
local function unitFilters(t, tr)
  if t.use_npcId and t.npcId then tr.filterNpc = tostring(t.npcId) end
  if t.use_hostility and t.hostility then tr.filterHostility = t.hostility end
  if t.use_attackable == true then tr.filterHostility = "hostile" end
  if t.use_character and t.character then tr.filterPlayer = t.character == "player" and "yes" or "no" end
  if (t.use_namerealm or t.use_name) and (t.namerealm or t.name) then tr.filterName = str(t.namerealm or t.name, "") end
  if t.use_raidMarkIndex and t.raidMarkIndex then tr.filterMark = num(t.raidMarkIndex, 0) end
  if t.use_class ~= nil and t.class then tr.filterClass = keysText(chosen(t.class, t.use_class)) end
  if t.use_role ~= nil and t.role then local k = next(chosen(t.role, t.use_role)); if k then tr.filterRole = k end end
  if t.use_ignoreSelf then tr.ignoreSelf = true end
  if t.use_ignoreDead then tr.ignoreDead = true end
  if t.use_ignoreDisconnected then tr.ignoreDisconnected = true end
  if t.use_includePets then tr.includePets = true end
  if t.use_inRange then tr.inRange = true end
  tr.multi = "clone"
  return tr
end
-- En "auranames" un número vale por el nombre de ese hechizo, con cualquier rango
local function byName(list)
  local out = {}
  for _, v in ipairs(type(list) == "table" and list or { list }) do
    local s = tostring(v or "")
    if s ~= "" then out[#out + 1] = tonumber(s) and ("~" .. tonumber(s)) or s end
  end
  return table.concat(out, ", ")
end

local function convertAura(t, notes, legacy)
  local tr = WGA.CopyTable(WGA.triggerDefaults.aura)
  tr.unit = unitOf(t, notes)
  if legacy then
    tr.names = joinLists(t.names, t.spellIds)
    tr.show = t.buffShowOn == "showOnMissing" and "missing" or "present"
    if t.useCount then tr.useStacks, tr.stacksOp, tr.stacks = true, op(t.countOperator), num(t.count, 1) end
    if t.useRem then tr.useRemaining, tr.remainingOp, tr.remaining = true, op(t.remOperator, "<"), num(t.rem, 5) end
  else
    local names = {}
    if t.useName ~= false then names[#names + 1] = byName(t.auranames) end
    if t.useExactSpellId then names[#names + 1] = listToText(t.auraspellids) end
    if t.useNamePattern and t.namePattern_name then
      local o = tostring(t.namePattern_operator or "find('%s')")
      tr.matchMode = string.find(o, "match", 1, true) and "pattern" or (o == "==" and "exact" or "contains")
      names[#names + 1] = tostring(t.namePattern_name)
    end
    local all = {}
    for _, s in ipairs(names) do if s ~= "" then all[#all + 1] = s end end
    tr.names = table.concat(all, ", ")
    local show = t.matchesShowOn or "showOnActive"
    tr.show = (show == "showOnMissing" and "missing") or (show == "showAlways" and "always") or "present"
    if t.useStacks then tr.useStacks, tr.stacksOp, tr.stacks = true, op(t.stacksOperator), num(t.stacks, 1) end
    if t.useRem then tr.useRemaining, tr.remainingOp, tr.remaining = true, op(t.remOperator, "<"), num(t.rem, 5) end
    if t.useGroup_count then tr.multi, tr.countOp, tr.count = "count", op(t.group_countOperator), num(t.group_count, 1) end
    if t.showClones then tr.multi = (t.useGroup_count and "smart") or "clone" end
    if t.useStealable or t.isStealable then tr.stealable = true end
    if t.fetchTooltip then tr.tooltip = true end
    if t.ignoreOutOfRange or t.inRange then tr.inRange = true end
    if t.useActualSpec or t.useGroupRole then
      local r = type(t.group_role) == "table" and next(t.group_role) or t.group_role
      if r == "TANK" or r == "HEALER" or r == "DAMAGER" then tr.filterRole = r end
    end
    if t.useUnitName and t.unitName then tr.filterName = str(t.unitName, "") end
    if t.useRaidMarkIndex and t.raidMarkIndex then tr.filterMark = num(t.raidMarkIndex, 0) end
    if t.useTotal then tr.useTotal, tr.totalOp, tr.total = true, op(t.totalOperator, ">="), num(t.total, 0) end
    local ignore = {}
    if t.useIgnoreName then ignore[#ignore + 1] = byName(t.ignoreAuraNames) end
    if t.useIgnoreExactSpellId then ignore[#ignore + 1] = listToText(t.ignoreAuraSpellids) end
    tr.ignoreNames = table.concat(ignore, ", ")
    if t.useAffected then tr.listAffected = true end
    if t.includePets then tr.includePets = true end
    tr.pick = (t.combineMode == "showHighest" and "longest") or (t.combineMode == "showLowest" and "shortest") or "first"
    if show == "showOnMatches" and t.useMatch_count then tr.useMatches, tr.matchesOp, tr.matches = true, op(t.match_countOperator), num(t.match_count, 1) end
    if t.unitExists == false and tr.show == "missing" and t.unit ~= "player" then tr.missingIfNoUnit = false end
    if tr.names == "" then tr.anyAura = true end
    if t.useClass and t.class then
      local list = {}
      if type(t.class) == "table" then for k, v in pairs(t.class) do if v then list[#list + 1] = k end end else list[1] = tostring(t.class) end
      tr.filterClass = table.concat(list, ",")
    end
    if t.useNpcId and t.npcId then tr.filterNpc = tostring(t.npcId) end
    if t.useHostility and t.hostility then tr.filterHostility = t.hostility end
    if t.ignoreDead then tr.ignoreDead = true end
    if t.ignoreDisconnected then tr.ignoreDisconnected = true end
    if t.ignoreSelf then tr.ignoreSelf = true end
    if t.perUnitMode == "all" or t.useMatch_count then tr.perUnitCount = t.perUnitMode == "all" end
    if t.useDebuffClass and type(t.debuffClass) == "table" then
      local classes = {}
      for k, v in pairs(t.debuffClass) do
        if v then classes[#classes + 1] = string.upper(string.sub(tostring(k), 1, 1)) .. string.sub(tostring(k), 2) end
      end
      table.sort(classes)
      tr.dispel = table.concat(classes, ",")
    end
  end
  if t.debuffType == "HARMFUL" then tr.harmful = true
  elseif t.debuffType == "BOTH" then tr.harmful = "both" end
  tr.own = t.ownOnly == true
  tr.caster = (t.ownOnly == true and "mine") or (t.ownOnly == false and "notmine") or "any"
  if tr.names == "" and tr.show ~= "missing" and tr.dispel == "" and not tr.stealable then notes[#notes + 1] = L["Un activador de aura no tenía nombres de hechizo."] end
  return tr
end

local function convertStatus(t, ev, notes)
  local tr = WGA.CopyTable(WGA.triggerDefaults.status)
  if t.use_incombat == true then tr.state = "combat"
  elseif t.use_incombat == false then tr.state = "nocombat"
  elseif t.use_alive == false then tr.state = "dead"
  elseif t.use_mounted == true then tr.state = "mounted"
  elseif t.use_resting == true then tr.state = "resting"
  elseif t.use_vehicle == true then tr.state = "vehicle"
  elseif t.use_HasPet == true then tr.state = "pet"
  elseif t.use_ingroup or t.use_ingroup == false then tr.state = "group"
  else tr.state = "always" end
  if ev ~= "Conditions" then notes[#notes + 1] = string.format(L["Activador '%s' convertido a un estado aproximado."], tostring(ev)) end
  return tr
end

-- Filtros que sí importan en cada activador: si uno está puesto y la conversión no
-- lo lee, se avisa. Lo demás son restos de otros tipos que WeakAuras no borra.
local MATTER = {
  ["Combat Log"] = "sourceNpcId destNpcId sourceFlags sourceFlags2 sourceFlags3 destFlags destFlags2 destFlags3 sourceRaidFlags destRaidFlags missType auraType extraSpellName extraSpellId sourceUnit destUnit sourceName destName spellId spellName spellSchool amount overkill overhealing critical number absorbed resisted blocked",
  ["Health"] = "npcId hostility class role raidMarkIndex namerealm deficit effectivehealth percenthealth health showAbsorb showIncomingHeal inRange",
  ["Power"] = "npcId hostility class role raidMarkIndex namerealm deficit power percentpower powertype inRange showCost",
  ["Cast"] = "npcId hostility class role raidMarkIndex namerealm remaining castType interruptible destUnit destName destNamerealm inverse spellNames spellIds inRange",
  ["Cooldown Progress (Spell)"] = "remaining charges spellCount trackcharge matchedRune showgcd showlossofcontrol",
  ["Unit Characteristics"] = "level npcId name namerealm race specId afk dnd attackable inCombat raidMarkIndex class hostility character classification role inRange",
  ["Item Count"] = "includeBank count includeCharges",
  ["Threat Situation"] = "status aggro threatpct rawthreatpct threatvalue",
}
local rawConvert
local function convertTrigger(entry, notes)
  local src = entry.trigger or entry
  if type(src) ~= "table" then return WGA.CopyTable(WGA.triggerDefaults.status) end
  local read = {}
  local seen = setmetatable({}, { __index = function(_, k) read[k] = true return src[k] end })
  local tr = rawConvert({ trigger = seen, untrigger = entry.untrigger }, notes)
  local matter = src.type ~= "custom" and src.type ~= "aura2" and MATTER[src.event or ""]
  if matter then
    for k in string.gmatch(matter, "%S+") do
      if src["use_" .. k] ~= nil and src[k] ~= nil and src[k] ~= "" and not read["use_" .. k] then
        notes[#notes + 1] = string.format(L["El filtro '%s' del activador '%s' no se convirtió; revísalo."], k, tostring(src.event))
      end
    end
  end
  return tr
end
function rawConvert(entry, notes)
  local t = entry.trigger
  local ty, ev = t.type, t.event
  if ty == "aura2" then return convertAura(t, notes, false) end
  if ty == "aura" then return convertAura(t, notes, true) end
  if ty == "custom" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.custom)
    tr.code = t.custom or tr.code
    tr.durationCode = t.customDuration or ""
    tr.nameCode = t.customName or ""
    tr.iconCode = t.customIcon or ""
    tr.stacksCode = t.customStacks or ""
    tr.mode = t.custom_type or "status"
    tr.events = t.events or ""
    tr.overlayCode = type(t.customOverlay1) == "string" and t.customOverlay1 or ""
    if entry.untrigger and type(entry.untrigger.custom) == "string" then tr.untriggerCode = entry.untrigger.custom end
    if tr.mode == "status" then
      tr.check = t.check == "event" and "event" or "update"
      if t.check == "update" then tr.every = 0.05 end
    elseif tr.mode == "event" then
      if t.custom_hide == "timed" or t.custom_hide == nil then
        tr.duration = t.dynamicDuration and 0 or num(t.duration, 1)
        tr.untriggerCode = ""
      else tr.duration = 0 end
    elseif t.check == "update" then
      tr.events = tr.events .. " FRAME_UPDATE"
    end
    return tr
  end
  ev = ev or ""
  local function dur(default) return num(t.duration, default or 3) end
  if ev == "Cooldown Ready (Spell)" or ev == "Charges Changed" or ev == "Cooldown Ready (Item)" or ev == "Cooldown Ready (Equipment Slot)" then
    -- son eventos en WeakAuras: se muestran unos segundos al ocurrir
    local tr = WGA.CopyTable(WGA.triggerDefaults.cdevent)
    tr.event = ev == "Charges Changed" and "charges" or "ready"
    tr.spell = str(t.spellName or t.realSpellName or t.itemName, "")
    tr.isItem = ev == "Cooldown Ready (Item)"
    if ev == "Cooldown Ready (Equipment Slot)" then tr.slot = num(t.itemSlot, 13) end
    tr.duration = dur(3)
    return tr
  elseif ev == "Spell Cast Succeeded" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.spellcast)
    tr.unit = UNIT_MAP[t.unit or "player"] or "player"
    tr.spells = str(t.spellName or t.spellNames or t.spellIds, "")
    tr.duration = dur(3)
    return tr
  elseif ev == "Faction Reputation" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.reputation)
    tr.useWatched = t.use_watched ~= false and not t.factionID
    if t.factionID then tr.useWatched = false; tr.faction = (GetFactionInfoByID and GetFactionInfoByID(t.factionID)) or tostring(t.factionID) end
    if t.use_standing and t.standing then tr.standing = num(t.standing, 0) end
    return tr
  elseif ev == "GTFO" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.gtfo)
    tr.level = t.use_alertType and num(t.alertType, 0) or 0
    tr.duration = dur(3)
    return tr
  elseif ev == "Class/Spec" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.classspec)
    if type(t.specId) == "table" and t.specId.single then tr.spec = num(t.specId.single, 0) % 10 end
    return tr
  elseif ev == "Weapon Enchant" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.weaponenchant)
    tr.hand = (t.weapon == "off") and "off" or "main"
    tr.text = str(t.enchant, "")
    tr.show = t.showOn == "showOnMissing" and "missing" or "present"
    if t.use_remaining then tr.useRemaining, tr.op, tr.value = true, op(t.remaining_operator, "<"), num(t.remaining, 60) end
    return tr
  elseif ev == "Combat Events" or ev == "Encounter Events" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.combatevent)
    local e = str(t.eventtype, "")
    tr.event = (e == "PLAYER_REGEN_ENABLED" and "leave") or (e == "ENCOUNTER_START" and "encounterstart") or (e == "ENCOUNTER_END" and "encounterend") or "enter"
    tr.duration = dur(3)
    return tr
  elseif ev == "Equipment Set" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.equipset)
    tr.set = str(t.itemSetName, "")
    tr.invert = t.inverse and true or false
    return tr
  elseif ev == "Location" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.location)
    if t.use_zone then tr.zone = str(t.zone, "") end
    if t.use_subzone then tr.subzone = str(t.subzone, "") end
    if t.use_zoneId then tr.zoneId = str(t.zoneId, "") end
    return tr
  elseif ev == "Crowd Controlled" then
    return WGA.CopyTable(WGA.triggerDefaults.crowdcontrol)
  elseif ev == "Experience" or ev == "Money" or ev == "Ready Check" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.misc)
    tr.kind = (ev == "Experience" and "xp") or (ev == "Money" and "money") or "readycheck"
    if ev == "Experience" and t.use_percentXP then tr.op, tr.value = op(t.percentXP_operator, ">="), num(t.percentXP, 0) end
    if ev == "Money" and t.use_money then tr.op, tr.value = op(t.money_operator, ">="), num(t.money, 0) / 10000 end
    return tr
  end
  if ev == "Cooldown Progress (Equipment Slot)" or ev == "Cooldown Progress (Slot)" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.slotcd)
    tr.slot = num(t.itemSlot, 13)
    tr.show = (t.genericShowOn == "showOnReady" and "ready") or (t.genericShowOn == "showAlways" and "always") or "cooldown"
    return tr
  elseif ev == "Cooldown Progress (Spell)" or ev == "Spell Usable" or ev == "Action Usable" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.cooldown)
    tr.spell = str(t.spellName or t.realSpellName, "")
    local show = t.genericShowOn
    if ev == "Cooldown Ready (Spell)" then show = "showOnReady" end
    tr.show = (show == "showOnReady" and "ready") or (show == "showAlways" and "always") or "cooldown"
    if ev == "Spell Usable" or ev == "Action Usable" then tr.show, tr.checkUsable = "ready", true end
    if t.use_inverse or t.inverse then tr.show = tr.show == "ready" and "cooldown" or tr.show end
    tr.checkRange = t.use_targetRequired and true or false
    if t.use_remaining and tr.show ~= "ready" then tr.useRemaining = true; tr.remainingOp, tr.remaining = rangeOf(t.remaining_operator, t.remaining, "<=") end
    if t.use_charges then tr.useCharges = true; tr.chargesOp, tr.charges = rangeOf(t.charges_operator, t.charges, ">=") end
    return tr
  elseif ev == "Cooldown Progress (Item)" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.cooldown)
    tr.isItem, tr.spell = true, str(t.itemName, "")
    tr.show = (t.genericShowOn == "showOnReady" or ev == "Cooldown Ready (Item)") and "ready" or (t.genericShowOn == "showAlways" and "always") or "cooldown"
    return tr
  elseif ev == "Item Count" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.itemcount)
    tr.item, tr.op, tr.value = str(t.itemName, ""), op(t.count_operator), num(t.count, 1)
    tr.charges = t.use_includeCharges and true or false
    return tr
  elseif ev == "Health" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.health)
    tr.unit = unitOf(t, notes)
    unitFilters(t, tr)
    if t.use_percenthealth then tr.percent, tr.op, tr.value = true, op(t.percenthealth_operator, "<="), num(t.percenthealth, 35)
    elseif t.use_health then tr.percent, tr.op, tr.value = false, op(t.health_operator, "<="), num(t.health, 0)
    else tr.percent, tr.op, tr.value = true, ">=", 0 end
    return tr
  elseif ev == "Power" or ev == "Combo Points" then
    if ev == "Combo Points" or num(t.powertype) == 4 then
      local tr = WGA.CopyTable(WGA.triggerDefaults.combo)
      tr.op, tr.value = op(t.combopoints_operator or t.power_operator), num(t.combopoints or t.power, 0)
      return tr
    end
    local tr = WGA.CopyTable(WGA.triggerDefaults.power)
    tr.unit = unitOf(t, notes)
    unitFilters(t, tr)
    tr.powerType = t.use_powertype and num(t.powertype, -1) or -1
    if t.use_percentpower then tr.percent, tr.op, tr.value = true, op(t.percentpower_operator), num(t.percentpower, 0)
    elseif t.use_power then tr.percent, tr.op, tr.value = false, op(t.power_operator), num(t.power, 0)
    else tr.percent, tr.op, tr.value = true, ">=", 0 end
    return tr
  elseif ev == "Cast" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.cast)
    tr.unit = unitOf(t, notes)
    unitFilters(t, tr)
    if t.use_inverse then tr.show = "missing" end
    if t.use_remaining then tr.useRemaining = true; tr.remainingOp, tr.remaining = rangeOf(t.remaining_operator, t.remaining, "<=") end
    if t.use_destUnit and t.destUnit == "player" then tr.onMe = true end
    if (t.use_spellIds and t.spellIds) or (t.use_spellNames and t.spellNames) then
      local parts = {}
      if t.use_spellNames and t.spellNames then parts[#parts + 1] = byName(t.spellNames) end
      if t.use_spellIds and t.spellIds then parts[#parts + 1] = listToText(t.spellIds) end
      tr.spells = table.concat(parts, ", ")
    elseif t.use_spellName or t.use_spellId then tr.spells = joinLists(t.spellName, t.spellId) end
    if t.use_castType then tr.castType = t.castType == "channel" and "channel" or "cast" end
    if t.use_interruptible == true then tr.interruptible = "yes" elseif t.use_interruptible == false then tr.interruptible = "no" end
    return tr
  elseif ev == "Combat Log" or ty == "combatlog" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.combatlog)
    local prefix, suffix = t.subeventPrefix or "SPELL", t.subeventSuffix or "_CAST_SUCCESS"
    if prefix == "ENVIRONMENTAL" or prefix == "SWING" or prefix == "UNIT_DIED" or prefix == "PARTY_KILL" then
      tr.subevents = prefix == "SWING" and ("SWING" .. suffix) or prefix
    else
      tr.subevents = prefix .. suffix
    end
    if t.use_sourceUnit and t.sourceUnit then tr.source = t.sourceUnit end
    if t.use_destUnit and t.destUnit then tr.dest = t.destUnit end
    if t.use_sourceName then tr.sourceName = str(t.sourceName, "") end
    if t.use_destName then tr.destName = str(t.destName, "") end
    if t.use_sourceNpcId then tr.sourceNpc = str(t.sourceNpcId, "") end
    if t.use_destNpcId then tr.destNpc = str(t.destNpcId, "") end
    if t.use_missType and t.missType then tr.missType = str(t.missType, "") end
    if t.use_extraSpellName or t.use_extraSpellId then tr.extraSpells = joinLists(t.use_extraSpellName and t.extraSpellName or nil, t.use_extraSpellId and t.extraSpellId or nil) end
    for _, side in ipairs({ "source", "dest" }) do
      local g = t["use_" .. side .. "Flags"] and t[side .. "Flags"]
      if g == "InGroup" then tr[side] = "group" elseif g == "Mine" then tr[side] = "player" elseif g == "NotInGroup" then tr[side .. "Type"] = "outsider" end
      local react = t["use_" .. side .. "Flags2"] and t[side .. "Flags2"]
      if react then tr[side .. "Type"] = string.lower(tostring(react)) end
      local kind = t["use_" .. side .. "Flags3"] and t[side .. "Flags3"]
      if kind == "Player" then tr[side .. "Type"] = "player" elseif kind == "NPC" then tr[side .. "Type"] = "npc"
      elseif kind == "Pet" or kind == "Guardian" then tr[side .. "Type"] = "pet" end
    end
    if t.use_spellName or t.use_spellId then tr.spells = joinLists(t.use_spellName and t.spellName or nil, t.use_spellId and t.spellId or nil) end
    tr.duration = num(t.duration, 5)
    if t.use_spellSchool and t.spellSchool then tr.school = num(t.spellSchool, 0) end
    if t.use_amount and t.amount then
      local o, v = rangeOf(t.amount_operator, t.amount, ">=")
      if o == ">=" or o == ">" then tr.minAmount = v else notes[#notes + 1] = L["El registro de combate solo filtra por cantidad mínima."] end
    end
    if t.use_critical then tr.onlyCrit = true end
    if t.use_overkill then tr.onlyOverkill = true end
    if t.use_cloneId then tr.clonePerEvent = true end
    return tr
  elseif ev == "Stance/Form/Aura" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.form)
    tr.form = num(type(t.form) == "table" and (t.form.single or t.form[1]) or t.form, 1)
    return tr
  elseif ev == "Totem" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.totem)
    tr.slot = t.use_totemType and num(t.totemType, 0) or 0
    tr.name = t.use_totemName and str(t.totemName, "") or ""
    return tr
  elseif ev == "Death Knight Rune" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.runes)
    tr.rune = t.use_rune and num(t.rune, 0) or 0
    return tr
  elseif ev == "Threat Situation" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.threat)
    tr.unit = t.threatUnit and UNIT_MAP[t.threatUnit] or "target"
    if t.use_aggro then tr.tanking = true end
    if t.use_status and num(t.status, 0) >= 2 then tr.tanking = true end
    if t.use_threatpct then tr.op, tr.value = rangeOf(t.threatpct_operator, t.threatpct, ">=") else tr.op, tr.value = ">=", 0 end
    return tr
  elseif ev == "Range Check" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.range)
    tr.unit = UNIT_MAP[t.unit or "target"] or "target"
    if t.spellName and str(t.spellName, "") ~= "" then tr.spell = str(t.spellName, "")
    else tr.mode, tr.yards, tr.op = "yards", num(t.range, 40), op(t.range_operator, "<=") end
    return tr
  elseif ev == "Conditions" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.conditions)
    local map = { use_incombat = "combat", use_alive = "alive", use_mounted = "mounted", use_resting = "resting", use_HasStealth = "stealth",
      use_ingroup = "group", use_vehicle = "vehicle", use_HasPet = "pet", use_moving = "moving", use_IsIndoors = "indoors", use_hastarget = "target" }
    local any = false
    for k, v in pairs(map) do
      if t[k] == true then tr[v] = "yes"; any = true elseif t[k] == false then tr[v] = "no"; any = true end
    end
    if t.use_alwaystrue or not any then return convertStatus(t, ev, notes) end
    return tr
  elseif ev == "Unit Characteristics" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.unitinfo)
    tr.unit = UNIT_MAP[t.unit or "target"] or "target"
    unitFilters(t, tr)
    if t.use_class ~= nil and t.class then tr.class = keysText(chosen(t.class, t.use_class)) end
    if t.use_level and t.level then
      local o, v = rangeOf(t.level_operator, t.level, ">=")
      if o == ">=" or o == ">" then tr.minLevel = o == ">" and v + 1 or v elseif o == "<=" or o == "<" then tr.maxLevel = o == "<" and v - 1 or v else tr.minLevel, tr.maxLevel = v, v end
    end
    if t.use_hostility and t.hostility then tr.hostility = t.hostility end
    if t.use_character then tr.isPlayer = t.character == "player" and "yes" or "no" end
    if t.use_classification and type(t.classification) == "table" then tr.classification = t.classification.single or next(t.classification.multi or {}) or "any" end
    return tr
  elseif ev == "Currency" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.currency)
    tr.currency = str(t.currencyId or t.currency, "")
    if t.use_value then tr.op, tr.value = op(t.value_operator, ">="), num(t.value, 0) end
    return tr
  elseif ev == "Pet Behavior" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.petbehavior)
    tr.behavior = (t.behavior == "assist" and "assist") or (t.behavior == "aggressive" and "aggressive") or (t.behavior == "defensive" and "defensive") or "passive"
    return tr
  elseif ev == "Queued Action" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.queued)
    tr.spell = str(t.spellName, "")
    return tr
  elseif ev == "Item Type Equipped" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.itemtype)
    tr.itemType = str(t.itemTypeName, "")
    if tr.itemType == "" then notes[#notes + 1] = L["Tipo de objeto equipado: escribe el tipo en el activador."] end
    return tr
  elseif ev == "Alternate Power" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.power)
    tr.powerType = 10
    if t.use_power then tr.op, tr.value = op(t.power_operator, ">="), num(t.power, 0) end
    return tr
  elseif ev == "Swing Timer" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.swing)
    tr.hand = (t.hand == "off" and "off") or (t.hand == "ranged" and "ranged") or "main"
    return tr
  elseif ev == "Global Cooldown" then
    return WGA.CopyTable(WGA.triggerDefaults.gcd)
  elseif ev == "Spell Known" or ev == "Talent Known" or ev == "Talent Selected" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.known)
    tr.kind = (ev == "Spell Known") and "spell" or "talent"
    tr.name = str(t.spellName or t.talentName, "")
    tr.invert = t.use_inverse and true or false
    return tr
  elseif ev == "Item Equipped" or ev == "Item Set Equipped" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.equipment)
    tr.items = str(t.itemName, "")
    if ev == "Item Set Equipped" then notes[#notes + 1] = L["Conjunto de objetos: escribe sus piezas en el activador de objetos equipados."] end
    return tr
  elseif ev == "Character Stats" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.stat)
    local map = { strength = "strength", agility = "agility", stamina = "stamina", intellect = "intellect", spirit = "spirit",
      criticalrating = "crit", hasterating = "haste", masteryrating = "mastery", armorrating = "armor", dodgerating = "dodge", parryrating = "parry", blockpercent = "block" }
    for k, v in pairs(map) do
      if t["use_" .. k] then tr.stat = v; tr.op = op(t[k .. "_operator"], ">="); tr.value = num(t[k], 0) break end
    end
    return tr
  elseif ev == "Spell Activation Overlay" or ev == "Spell Activation Overlay Glow" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.overlay)
    tr.spells = str(t.spellName, "")
    return tr
  elseif ev == "Chat Message" then
    local tr = WGA.CopyTable(WGA.triggerDefaults.chat)
    tr.text = str(t.message, "")
    tr.sender = str(t.sourceName, "")
    if t.use_messageType and t.messageType then tr.channels = tostring(t.messageType):gsub("^CHAT_MSG_", "") end
    return tr
  elseif ty == "addons" or string.find(tostring(ev or ""), "Timer", 1, true) and (string.find(tostring(ev or ""), "DBM", 1, true) or string.find(tostring(ev or ""), "BigWigs", 1, true) or string.find(tostring(ev or ""), "Boss Mod", 1, true)) then
    local tr = WGA.CopyTable(WGA.triggerDefaults.bossmod)
    tr.text = str(t.text or t.message, "")
    tr.source = (string.find(tostring(ev or ""), "DBM", 1, true) and "dbm") or (string.find(tostring(ev or ""), "BigWigs", 1, true) and "bigwigs") or "any"
    if string.find(tostring(ev or ""), "Announce", 1, true) or string.find(tostring(ev or ""), "Message", 1, true) then tr.what = "warning"; tr.source = "any" end
    if t.use_remaining and t.remaining then tr.useRemaining, tr.op, tr.value = true, op(t.remaining_operator, "<="), num(t.remaining, 5) end
    if t.use_cloneId then tr.multi = "clone" end
    return tr
  end
  notes[#notes + 1] = string.format(L["Activador '%s' no disponible; se dejó como 'siempre'."], tostring(ev ~= "" and ev or ty))
  local tr = WGA.CopyTable(WGA.triggerDefaults.status)
  tr.state = "always"
  return tr
end

local function convertTriggers(src, data, notes)
  local list = {}
  local tr = src.triggers
  if type(tr) == "table" and type(tr[1]) == "table" then
    for i = 1, #tr do list[#list + 1] = convertTrigger(tr[i], notes) end
    data.triggers.logic = (tr.disjunctive == "any" and "any") or (tr.disjunctive == "custom" and "custom") or "all"
    if tr.customTriggerLogic and tr.disjunctive == "custom" then data.triggers.logicCode = tr.customTriggerLogic end
    local mode = num(tr.activeTriggerMode, -10)
    data.triggers.dynamic = mode >= 1 and mode or 0
  elseif type(src.trigger) == "table" then
    list[1] = convertTrigger({ trigger = src.trigger, untrigger = src.untrigger }, notes)
    for _, extra in ipairs(type(src.additional_triggers) == "table" and src.additional_triggers or {}) do
      list[#list + 1] = convertTrigger(extra, notes)
    end
    data.triggers.logic = (src.disjunctive == "any" or src.disjunctive == true) and "any" or "all"
    data.triggers.dynamic = 0
  end
  if #list == 0 then list[1] = WGA.CopyTable(WGA.triggerDefaults.status) end
  for i, t in ipairs(list) do data.triggers[i] = t end
end

---------------------------------------------------------------------------
-- Condiciones, animaciones, acciones y carga
---------------------------------------------------------------------------
local VAR_MAP = { show = "show", buffed = "show", expirationTime = "remaining", duration = "duration",
  stacks = "stacks", onCooldown = "oncd", insufficientResources = "nousable", spellUsable = "usable",
  spellInRange = "inrange", percenthealth = "percent", percentpower = "percent", health = "value",
  elapsedTime = "elapsed", alwaystrue = "always", incombat = "incombat", hastarget = "hastarget", attackabletarget = "attackable", encounter = "encounter",
  power = "value", charges = "charges", value = "value", total = "max", interruptible = "interruptible" }

local function convertChange(ch, notes, map)
  local prop, v = ch.property, ch.value
  if type(prop) ~= "string" then return nil end
  local index, subProp = string.match(prop, "^sub%.(%d+)%.(.+)$")
  local at = index and map and map[tonumber(index)]
  if subProp then
    local on = v and true or false
    if at and string.sub(at, 1, 5) == "text:" then
      if subProp == "text_visible" then return { prop = at .. ":visible", value = on }
      elseif subProp == "text_color" then return { prop = at .. ":color", value = color(v) }
      elseif subProp == "text_text" then return { prop = at .. ":text", value = convertText(tostring(v or "")) }
      elseif subProp == "text_fontSize" then return { prop = at .. ":size", value = num(v, 12) } end
    elseif at == "glow" then
      if subProp == "glow" then return { prop = "glow", value = on } end
      if subProp == "glowColor" then return { prop = "glowColor", value = color(v) } end
    elseif at == "border" and subProp == "border_color" then return { prop = "borderColor", value = color(v) }
    elseif at == "border" and subProp == "border_visible" then return { prop = "borderVisible", value = on }
    elseif at and string.sub(at, 1, 4) == "sub:" then
      if subProp == "glow" or string.find(string.lower(subProp), "visible$") then return { prop = at .. ":visible", value = on } end
      if string.find(string.lower(subProp), "color$") then return { prop = at .. ":color", value = color(v) } end
    end
    notes[#notes + 1] = string.format(L["Cambio de condición '%s' no disponible."], prop)
    return nil
  end
  if prop == "displayIcon" or prop == "icon" and type(v) ~= "boolean" then return { prop = "icon", value = tostring(v or "") } end
  if prop == "enableGradient" then return { prop = "gradient", value = v and true or false } end
  if prop == "barColor2" then return { prop = "gradientColor", value = color(v) } end
  if prop == "foregroundColor" then return { prop = "barColor", value = color(v) } end
  if prop == "alpha" then return { prop = "alpha", value = num(v, 1) } end
  if prop == "color" or prop == "iconColor" then return { prop = "color", value = color(v) } end
  if prop == "barColor" then return { prop = "barColor", value = color(v) } end
  if prop == "backgroundColor" then return { prop = "bgColor", value = color(v) } end
  if prop == "desaturate" then return { prop = "desaturate", value = v and true or false } end
  if prop == "glow" then return { prop = "glow", value = v and true or false } end
  if prop == "sound" and type(v) == "table" then
    if v.sound_type == "Stop" then return nil end
    local s = v.sound == " custom" and v.sound_path or v.sound or v.sound_path
    return { prop = "sound", value = WGA.MediaFor(tostring(s or ""), "sound"), channel = v.sound_channel or "Master", every = v.sound_type == "Loop" and num(v.sound_repeat, 1) or nil }
  end
  if prop == "chat" and type(v) == "table" then return { prop = "message", value = convertText(v.message or ""), channel = v.message_type or "PRINT", dest = v.message_dest and convertText(tostring(v.message_dest)) or nil } end
  if prop == "inverse" then return { prop = "inverse", value = v and true or false } end
  if prop == "displayText" then return { prop = "text", value = convertText(tostring(v or "")) } end
  if prop == "fontSize" then return { prop = "fontSize", value = num(v, 12) } end
  if prop == "xOffsetRelative" then return { prop = "xOffset", value = num(v, 0) } end
  if prop == "yOffsetRelative" then return { prop = "yOffset", value = num(v, 0) } end
  if prop == "width" then return { prop = "width", value = num(v, 32) } end
  if prop == "height" then return { prop = "height", value = num(v, 32) } end
  if prop == "zoom" or prop == "scale" then return { prop = "scale", value = num(v, 1) } end
  if prop == "customcode" and type(v) == "table" then return { prop = "code", value = tostring(v.custom or "") } end
  notes[#notes + 1] = string.format(L["Cambio de condición '%s' no disponible."], prop)
  return nil
end

local function convertCheck(base)
  local var = VAR_MAP[base.variable or ""]
  local c
  if base.variable == "customcheck" then
    c = { trigger = 1, var = "code", op = "=", value = true, codeCheck = type(base.value) == "string" and base.value or "" }
  elseif var then
    c = { trigger = num(base.trigger, 1), var = var, op = op(base.op, "=="), value = base.value }
    if var == "show" or var == "oncd" or var == "nousable" or var == "usable" or var == "inrange" or var == "interruptible" or var == "always"
      or var == "incombat" or var == "hastarget" or var == "attackable" or var == "encounter" then
      c.op, c.value = "=", (tonumber(base.value) or (base.value and 1 or 0)) == 1
      if var == "always" then c.value = true end
    else
      c.value = num(base.value, 0)
    end
  elseif type(base.variable) == "string" and base.variable ~= "" and num(base.trigger, 1) >= 1 then
    -- variable propia de un activador personalizado
    c = { trigger = num(base.trigger, 1), var = "field", field = base.variable, op = op(base.op, "=="), value = base.value }
    if type(c.value) == "boolean" then c.op = "=" end
  end
  if c and c.trigger < 1 then c.trigger = 1 end
  return c
end

local function convertConditions(src, data, notes)
  data.conditions = {}
  for _, cond in ipairs(type(src.conditions) == "table" and src.conditions or {}) do
    local check = type(cond) == "table" and cond.check
    if type(check) == "table" then
      -- lo anidado del mismo tipo (Y dentro de Y) se aplana; lo de otro tipo queda como grupo
      local function groupOf(k, depth)
        local kind, out = k.variable == "OR" and "or" or "and", {}
        for _, x in ipairs(k.checks) do
          if type(x) == "table" then
            if type(x.checks) == "table" then
              if depth < 6 then
                local g = groupOf(x, depth + 1)
                if g.combine == kind or #g.checks < 2 then for _, y in ipairs(g.checks) do out[#out + 1] = y end else out[#out + 1] = g end
              end
            else
              local converted = convertCheck(x)
              if converted then out[#out + 1] = converted else notes[#notes + 1] = string.format(L["Condición sobre '%s' no disponible."], tostring(x.variable)) end
            end
          end
        end
        return { combine = kind, checks = out }
      end
      local all = groupOf(type(check.checks) == "table" and check or { variable = "AND", checks = { check } }, 0)
      local c
      for i, k in ipairs(all.checks) do if not k.checks then c = k; table.remove(all.checks, i) break end end
      if not c and #all.checks > 0 then   -- solo hay grupos: la primera comprobación no cambia el resultado
        c = { trigger = 1, var = "always", op = "=", value = all.combine == "and" }
      end
      if c then
        c.changes = {}
        if #all.checks > 0 then c.extra = all.checks end
      end
      if c then
        c.elseIf = cond.linked and #data.conditions > 0 or nil
        c.combine = (check.trigger == -2 and check.variable == "OR") and "or" or "and"
        for _, ch in ipairs(type(cond.changes) == "table" and cond.changes or {}) do
          local converted = convertChange(ch, notes, data.importMap)
          if converted then c.changes[#c.changes + 1] = converted end
        end
        if #c.changes > 0 or #(cond.changes or {}) == 0 then data.conditions[#data.conditions + 1] = c end
      end
    end
  end
end

local ANIM = {
  fade = { "fade" }, slidetop = { "slide", "down" }, slidebottom = { "slide", "up" }, slideleft = { "slide", "right" },
  slideright = { "slide", "left" }, slidetopright = { "slide", "down" }, slidetopleft = { "slide", "down" },
  slidebottomleft = { "slide", "up" }, slidebottomright = { "slide", "up" }, grow = { "zoom" }, shrink = { "zoom" },
  spiral = { "zoom" }, bounceDecay = { "bounce" }, pulse = { "pulse" }, alphaPulse = { "flash" }, bounce = { "bounce" },
  shake = { "shake" }, flash = { "flash" }, spin = { "spin" }, wobble = { "shake" }, spiralandpulse = { "pulse" },
}
local function convertAnimation(src, data, notes)
  local anim = type(src.animation) == "table" and src.animation or {}
  for _, phase in ipairs({ "start", "main", "finish" }) do
    local a = anim[phase]
    if type(a) == "table" and a.type == "preset" and a.preset then
      local m = ANIM[a.preset]
      if m then
        data.animation[phase].type = m[1]
        if m[2] then data.animation[phase].dir = m[2] end
        data.animation[phase].duration = num(a.duration, data.animation[phase].duration)
      else
        notes[#notes + 1] = string.format(L["Animación '%s' no disponible."], tostring(a.preset))
      end
    elseif type(a) == "table" and a.type == "custom" then
      -- animación propia de WeakAuras: cada propiedad pasa a código por propiedad
      local d = data.animation[phase]
      d.type = "props"
      d.duration = num(a.duration, 0.5)
      d.relative = a.duration_type == "relative"
      if a.easeType and a.easeType ~= "none" then d.easing = (a.easeType == "easeIn" and "in") or (a.easeType == "easeOut" and "out") or "inout" end
      local function wrap(fn, call)
        return "function(p, state)\n  local f = " .. fn .. "\n  return " .. call .. "\nend"
      end
      local baseAlpha = num(src.alpha, 1)
      if a.use_alpha then
        local delta = num(a.alpha, 0) - baseAlpha
        if a.alphaType == "custom" and type(a.alphaFunc) == "string" then d.alphaCode = wrap(a.alphaFunc, "f(p, " .. baseAlpha .. ", " .. delta .. ")")
        elseif a.alphaType == "alphaPulse" then d.alphaCode = "function(p) return " .. baseAlpha .. " + " .. delta .. " * (0.5 - 0.5 * math.cos(p * math.pi * 2)) end"
        else d.alphaCode = "function(p) return " .. baseAlpha .. " + " .. delta .. " * p end" end
      end
      if a.use_translate then
        local x, y = num(a.x, 0), num(a.y, 0)
        if a.translateType == "custom" and type(a.translateFunc) == "string" then d.translateCode = wrap(a.translateFunc, "f(p, 0, 0, " .. x .. ", " .. y .. ")")
        elseif a.translateType == "circle" then d.translateCode = "function(p) return " .. x .. " * math.cos(p * math.pi * 2), " .. y .. " * math.sin(p * math.pi * 2) end"
        elseif a.translateType == "spiral" then d.translateCode = "function(p) return " .. x .. " * p * math.cos(p * math.pi * 2), " .. y .. " * p * math.sin(p * math.pi * 2) end"
        elseif a.translateType == "bounce" then d.translateCode = "function(p) return " .. x .. " * math.abs(math.sin(p * math.pi * 2)), " .. y .. " * math.abs(math.sin(p * math.pi * 2)) end"
        else d.translateCode = "function(p) return " .. x .. " * p, " .. y .. " * p end" end
      end
      if a.use_scale then
        local sx = num(a.scalex, 1)
        if a.scaleType == "custom" and type(a.scaleFunc) == "string" then d.scaleCode = wrap(a.scaleFunc, "(f(p, 1, 1, " .. sx .. ", " .. num(a.scaley, 1) .. "))")
        elseif a.scaleType == "pulse" then d.scaleCode = "function(p) return 1 + (" .. sx .. " - 1) * math.sin(p * math.pi) end"
        else d.scaleCode = "function(p) return 1 + (" .. sx .. " - 1) * p end" end
      end
      if a.use_rotate then
        local r = num(a.rotate, 0)
        if a.rotateType == "custom" and type(a.rotateFunc) == "string" then d.rotateCode = wrap(a.rotateFunc, "f(p, 0, " .. r .. ")")
        elseif a.rotateType == "circle" or a.rotateType == "spin" then d.rotateCode = "function(p) return 360 * p end"
        else d.rotateCode = "function(p) return " .. r .. " * p end" end
      end
      if a.use_color then
        local c1 = type(src.color) == "table" and src.color or { 1, 1, 1, 1 }
        local c2 = { num(a.colorR, 1), num(a.colorG, 1), num(a.colorB, 1), num(a.colorA, 1) }
        local args = table.concat({ c1[1] or 1, c1[2] or 1, c1[3] or 1, c1[4] or 1, c2[1], c2[2], c2[3], c2[4] }, ", ")
        if a.colorType == "custom" and type(a.colorFunc) == "string" then d.colorCode = wrap(a.colorFunc, "f(p, " .. args .. ")")
        else
          d.colorCode = "function(p) local a = { " .. args .. " }\n  return a[1] + (a[5] - a[1]) * p, a[2] + (a[6] - a[2]) * p, a[3] + (a[7] - a[3]) * p, a[4] + (a[8] - a[4]) * p end"
        end
      end
    end
  end
end

local function convertActions(src, data)
  local act = type(src.actions) == "table" and src.actions or {}
  local map = { start = "onShow", finish = "onHide" }
  for waKey, key in pairs(map) do
    local a = act[waKey]
    if type(a) == "table" then
      if a.do_message then
        data.actions[key].message = convertText(a.message or "")
        data.actions[key].channel = a.message_type or "PRINT"
        data.actions[key].dest = a.message_dest and convertText(tostring(a.message_dest)) or ""
      end
      if a.do_sound and a.sound then
        local s = a.sound == " custom" and a.sound_path or a.sound
        data.actions[key].sound = WGA.MediaFor(tostring(s or ""), "sound")
        data.actions[key].soundChannel = a.sound_channel or "Master"
        if key == "onShow" and a.do_loop then data.actions[key].repeatEvery = num(a.sound_repeat, 1) end
      end
      if key == "onShow" and a.do_glow and a.glow_action ~= "hide" then
        local kind = a.glow_frame_type
        local o = data.actions.onShow
        o.glowFrame = (kind == "UNITFRAME" and "unidad") or (kind == "NAMEPLATE" and "placa") or tostring(a.glow_frame or "")
        o.glowType = GLOW_TYPES[a.glow_type] or "pulse"
        if a.use_glow_color and a.glow_color then o.glowColor = color(a.glow_color) end
      end
      if a.do_custom and a.custom then data.actions[key].code = a.custom end
    end
  end
  if type(act.init) == "table" and act.init.do_custom and act.init.custom then data.actions.init = act.init.custom end
end

local SIZES = { none = "none", party = "party", ten = "ten", twenty = "twenty", twentyfive = "twentyfive", fortyman = "fortyman", pvp = "pvp", arena = "arena",
  solo = "none", ratedpvp = "pvp", ratedarena = "arena" }
local GROUPS = { solo = "solo", group = "party", raid = "raid" }
local LOAD_KNOWN = {}
for k in string.gmatch([[never class spec class_and_spec combat mounted vehicle vehicleUi name zone subzone zoneIds zoneId level size instance_type difficulty role
  race faction encounterid encounter ingroup groupSize talent talent2 talent3 glyph itemequiped not_itemequiped spellknown not_spellknown pvptalent
  guildcheck realm alive pvpmode group_leader exact_spellknown resting]], "%S+") do LOAD_KNOWN[k] = true end

local function convertLoad(src, data, notes)
  local l = type(src.load) == "table" and src.load or {}
  local out = data.load
  if l.use_never then data.enabled = false end
  if l.use_class ~= nil then out.classes = chosen(l.class, l.use_class) end
  if l.use_class_and_spec ~= nil or l.use_spec ~= nil then
    out.specs = {}
    for k in pairs(l.use_class_and_spec ~= nil and chosen(l.class_and_spec, l.use_class_and_spec) or chosen(l.spec, l.use_spec)) do
      if tonumber(k) then out.specs[tonumber(k) > 10 and tonumber(k) % 10 or tonumber(k)] = true end
    end
  end
  if l.use_alive == true then out.alive = "yes" elseif l.use_alive == false then out.alive = "no" end
  if l.use_pvpmode == true then out.pvp = "yes" elseif l.use_pvpmode == false then out.pvp = "no" end
  if l.use_resting == true then out.resting = "yes" elseif l.use_resting == false then out.resting = "no" end
  if l.use_encounter == true then out.inEncounter = "yes" elseif l.use_encounter == false then out.inEncounter = "no" end
  if l.use_vehicleUi == true then out.vehicle = "yes" elseif l.use_vehicleUi == false then out.vehicle = "no" end
  if l.use_group_leader ~= nil and next(chosen(l.group_leader, l.use_group_leader)) then
    if chosen(l.group_leader, l.use_group_leader).LEADER then out.leader = "yes" end
  end
  if l.use_subzone and l.subzone then out.subzones = tostring(l.subzone) end
  if l.use_zoneIds and l.zoneIds then out.zoneId = tostring(l.zoneIds) end
  if l.use_guildcheck and type(l.guildcheck) == "string" then out.guild = l.guildcheck end
  if l.use_realm and l.realm then out.realm = type(l.realm) == "table" and keysText(chosen(l.realm, l.use_realm)) or tostring(l.realm) end
  if l.use_not_itemequiped and l.not_itemequiped then out.itemNotEquipped = listToText(l.not_itemequiped) end
  if l.use_not_spellknown and l.not_spellknown then out.spellNotKnown = listToText(l.not_spellknown) end
  if l.use_groupSize and l.groupSize then out.groupSizeOp, out.groupSize = rangeOf(l.groupSize_operator, l.groupSize, "=") end
  for k in pairs(chosen(l.ingroup, l.use_ingroup)) do if GROUPS[k] then out.groups[GROUPS[k]] = true end end
  for k in pairs(chosen(l.difficulty, l.use_difficulty)) do if k ~= "none" then out.difficulties[k] = true end end
  for k in pairs(chosen(l.size, l.use_size)) do
    if SIZES[k] then out.sizes[SIZES[k]] = true
    elseif k == "flexible" then out.sizes.ten, out.sizes.twentyfive = true, true end
  end
  for k, v in pairs(l) do
    local name = type(k) == "string" and string.match(k, "^use_(.+)$")
    if name and v ~= nil and not LOAD_KNOWN[name] and (v == true or next(chosen(l[name], v))) then
      notes[#notes + 1] = string.format(L["La condición de carga '%s' no se convirtió; revísala."], name)
    end
  end
  if l.use_combat == true then data.load.combat = "in" elseif l.use_combat == false then data.load.combat = "out" end
  if l.use_mounted == true then data.load.mounted = "yes" elseif l.use_mounted == false then data.load.mounted = "no" end
  if l.use_vehicle == true then data.load.vehicle = "yes" elseif l.use_vehicle == false then data.load.vehicle = "no" end
  if l.use_name and l.name then data.load.playerName = tostring(l.name) end
  if l.use_zone and l.zone then data.load.zones = tostring(l.zone) end
  if l.use_level and l.level then
    local lvl, o = num(l.level, 0), op(l.level_operator)
    if o == ">=" or o == ">" then data.load.minLevel = o == ">" and lvl + 1 or lvl elseif o == "<=" or o == "<" then data.load.maxLevel = o == "<" and lvl - 1 or lvl
    else data.load.minLevel, data.load.maxLevel = lvl, lvl end
  end
  for k in pairs(chosen(l.instance_type, l.use_instance_type)) do
    if k == "party" or k == "raid" or k == "pvp" or k == "arena" or k == "none" then out.instances[k] = true end
  end
  for k in pairs(chosen(l.role, l.use_role)) do if k == "TANK" or k == "HEALER" or k == "DAMAGER" then out.roles[k] = true end end
  if l.use_race ~= nil then out.race = keysText(chosen(l.race, l.use_race)) end
  local fac = chosen(l.faction, l.use_faction)
  if fac.Alliance and not fac.Horde then out.faction = "Alliance" elseif fac.Horde and not fac.Alliance then out.faction = "Horde" end
  if l.use_encounterid and l.encounterid then data.load.encounterId = tostring(l.encounterid) end
  -- talentos por posición: "#índice" (true = debe tenerlo, false = no debe)
  local function talentField(field, use)
    if use == nil or type(field) ~= "table" then return nil end
    local list = {}
    if use == true then
      return field.single ~= nil and "#" .. tostring(field.single) or nil
    end
    if field.multi == nil and field.single ~= nil then list[#list + 1] = (use == false and "!" or "") .. "#" .. tostring(field.single) end
    if type(field.multi) == "table" then
      for k, v in pairs(field.multi) do
        if v == true then list[#list + 1] = "#" .. tostring(k) elseif v == false then list[#list + 1] = "!#" .. tostring(k) end
      end
    end
    return #list > 0 and table.concat(list, ", ") or nil
  end
  local tl = {}
  for _, f in ipairs({ { l.talent, l.use_talent }, { l.talent2, l.use_talent2 }, { l.talent3, l.use_talent3 } }) do
    local t = talentField(f[1], f[2]); if t then tl[#tl + 1] = t end
  end
  if #tl > 0 then data.load.talent = table.concat(tl, ", ") end
  if l.use_glyph ~= nil and type(l.glyph) == "table" then
    local gl = {}
    if l.glyph.single ~= nil then gl[#gl + 1] = (l.use_glyph == false and "!" or "") .. tostring(l.glyph.single) end
    if type(l.glyph.multi) == "table" then for k, v in pairs(l.glyph.multi) do gl[#gl + 1] = (v == false and "!" or "") .. tostring(k) end end
    data.load.glyph = table.concat(gl, ", ")
  end
  if l.use_itemequiped and l.itemequiped then
    local it = type(l.itemequiped) == "table" and l.itemequiped or { l.itemequiped }
    local list = {}
    for _, v in pairs(it) do list[#list + 1] = tostring(v) end
    data.load.itemEquipped = table.concat(list, ", ")
  end
  if l.use_spellknown and l.spellknown then data.load.spellKnown = listToText(l.spellknown) end
  if l.use_zoneId and l.zoneId then data.load.zoneId = tostring(l.zoneId) end
  if l.use_pvptalent ~= nil and type(l.pvptalent) == "table" and l.pvptalent.single then data.load.pvptalent = tostring(l.pvptalent.single) end
end

---------------------------------------------------------------------------
-- Opciones de autor (estructura muy parecida en WeakAuras)
---------------------------------------------------------------------------
function convertAuthorOptions(src, data)
  data.authorOptions, data.config = {}, {}
  local function walk(list, depth)
    local out = {}
    for _, o in ipairs(type(list) == "table" and list or {}) do
      if type(o) == "table" then
        local t = o.type
        local opt = { type = t, key = o.key, name = tostring(o.name or o.text or ""), desc = o.desc and tostring(o.desc) or "",
          default = o.default, min = tonumber(o.min), max = tonumber(o.max), step = tonumber(o.step) }
        if t == "group" then
          opt.groupType = o.groupType == "array" and "array" or "simple"
          opt.subOptions = depth < 4 and walk(o.subOptions, depth + 1) or {}
          opt.default = nil
          if not opt.key or opt.key == "" then
            -- grupo sin clave: sus opciones quedan al mismo nivel, con título
            out[#out + 1] = { type = "header", name = opt.name }
            for _, so in ipairs(opt.subOptions) do out[#out + 1] = so end
            opt = nil
          end
        elseif t == "space" then opt.type = "description"; opt.name = " "
        elseif t == "description" or t == "header" then opt.name = tostring(o.text or o.name or "")
        elseif t == "select" or t == "multiselect" then
          opt.values = {}
          for _, v in ipairs(type(o.values) == "table" and o.values or {}) do opt.values[#opt.values + 1] = tostring(v) end
          if t == "multiselect" and type(o.default) ~= "table" then opt.default = {} end
        elseif t == "color" then opt.default = color(o.default)
        elseif t ~= "toggle" and t ~= "number" and t ~= "range" and t ~= "input" then
          opt.type = "input"
          if type(opt.default) == "table" then opt.default = "" end
        end
        if opt then out[#out + 1] = opt end
      end
    end
    return out
  end
  data.authorOptions = walk(src.authorOptions, 0)
  if type(src.config) == "table" then data.config = WGA.CopyTable(src.config) end
end

---------------------------------------------------------------------------
-- Región
---------------------------------------------------------------------------
local REGION_MAP = { icon = "icon", aurabar = "bar", text = "text", texture = "texture", empty = "empty",
  progresstexture = "progresstexture", stopmotion = "stopmotion", model = "model", group = "group", dynamicgroup = "dynamicgroup" }
local GROW_MAP = { DOWN = "DOWN", UP = "UP", LEFT = "LEFT", RIGHT = "RIGHT", HORIZONTAL = "HCENTER", VERTICAL = "VCENTER", GRID = "GRID",
  CIRCLE = "CIRCLE", COUNTERCIRCLE = "CIRCLE", CUSTOM = "CUSTOM" }

local function convertOne(src, notes)
  local rt = REGION_MAP[src.regionType or "icon"]
  if not rt then
    notes[#notes + 1] = string.format(L["Tipo de visualización '%s' no disponible; se usó icono."], tostring(src.regionType))
    rt = "icon"
  end
  local data = WGA.NewData(rt)
  data.id = src.id
  if type(src.uid) == "string" and src.uid ~= "" then data.uid = "wa" .. src.uid end
  if src.semver or src.version then data.version = tostring(src.semver or src.version) end
  if type(src.url) == "string" then data.url = src.url end
  if type(src.information) == "table" and type(src.information.saved) == "table" then data.saved = WGA.CopyTable(src.information.saved) end
  data.desc = type(src.desc) == "string" and src.desc or ""
  data.x, data.y = num(src.xOffset, 0), num(src.yOffset, 0)
  data.point = src.selfPoint or "CENTER"
  data.anchorPoint = src.anchorPoint or "CENTER"
  local aft = src.anchorFrameType
  if aft == "SELECTFRAME" and type(src.anchorFrameFrame) == "string" then
    local target = string.match(src.anchorFrameFrame, "^WeakAuras:(.+)$") or string.match(src.anchorFrameFrame, "^Pathwatch:(.+)$")
    if target then data.anchorTo, data.anchorFrame = "aura", target
    else data.anchorTo, data.anchorFrame = "frame", src.anchorFrameFrame end
  elseif aft == "MOUSE" then data.anchorTo = "cursor"
  elseif aft == "UNITFRAME" then data.anchorTo = "unitframe"; data.anchorUnit = "state"
  elseif aft == "NAMEPLATE" then data.anchorTo = "nameplate"; data.anchorUnit = "state"
  elseif aft == "PRD" then data.anchorTo = "nameplate"; data.anchorUnit = "player"
  elseif aft == "CUSTOM" then data.anchorTo = "code"; data.anchorCode = type(src.customAnchor) == "string" and src.customAnchor or "function() return UIParent end"
  elseif aft and aft ~= "SCREEN" and aft ~= "PARENT" then
    notes[#notes + 1] = string.format(L["Anclaje a '%s' no disponible; se ancló a la pantalla."], tostring(aft))
  end
  data.width, data.height = num(src.width, data.width), num(src.height, data.height)
  data.alpha = num(src.alpha, 1)
  if type(src.progressSource) == "table" and num(src.progressSource[1], -1) >= 1 then data.progressFrom = num(src.progressSource[1], 0) end
  if num(src.iconSource, -1) >= 1 then data.iconFrom = num(src.iconSource, 0) end
  if src.useAdjustededMin and tostring(src.adjustedMin or ""):find("^[%d%.]+$") then data.progressMin = num(src.adjustedMin, 0) end
  if src.useAdjustededMax and tostring(src.adjustedMax or ""):find("^[%d%.]+$") then data.progressMax = num(src.adjustedMax, 0) end
  data.strata = STRATA[num(src.frameStrata, 1)] or "MEDIUM"
  if rt == "icon" then
    data.color = color(src.color)
    data.desaturate = src.desaturate and true or false
    data.swipe = src.cooldown ~= false
    data.inverse = src.inverse and true or false
    data.swipeReverse = src.cooldownSwipe == false
    data.keepAspect = src.keepAspectRatio and true or false
    data.cooldownEdge = src.cooldownEdge and true or false
    data.zoom = math.min(0.3, num(src.zoom, 0) * 0.3 + 0.07)
    data.texX, data.texY, data.hideNumbers = num(src.texXOffset, 0), num(src.texYOffset, 0), src.cooldownTextDisabled and true or false
    data.hoverTip = src.useTooltip and true or false
    local manual = src.iconSource == 0 or (src.iconSource == nil and src.auto == false)
    if manual and src.displayIcon then data.icon, data.autoIcon = tostring(src.displayIcon), false
    elseif src.displayIcon then data.icon = tostring(src.displayIcon) end
    convertSubRegions(src, data, notes)
  elseif rt == "bar" then
    data.texture = mediaPath(src.texture, "statusbar", data.texture)
    data.barColor = color(src.barColor, data.barColor)
    data.bgColor = color(src.backgroundColor, data.bgColor)
    data.orientation = src.orientation or "HORIZONTAL"
    data.iconPos = (src.icon == false and "NONE") or (src.icon_side == "RIGHT" and "RIGHT") or "LEFT"
    data.spark = src.spark and true or false
    if src.spark then
      data.sparkColor = color(src.sparkColor, data.sparkColor)
      data.sparkWidth, data.sparkHeight = num(src.sparkWidth, 0), num(src.sparkHeight, 0)
      if type(src.sparkTexture) == "string" then data.sparkTexture = WGA.MediaFor(src.sparkTexture, "texture") end
      data.sparkBlend = src.sparkBlendMode or "ADD"
      data.sparkX, data.sparkY = num(src.sparkOffsetX, 0), num(src.sparkOffsetY, 0)
      -- en WeakAuras se elige cuándo se oculta; aquí, cuándo se ve además en los extremos
      data.sparkShow = (src.sparkHidden == "NEVER" and "both") or (src.sparkHidden == "FULL" and "empty") or (src.sparkHidden == "EMPTY" and "full") or "always"
    end
    data.gradient = src.enableGradient and true or false
    data.gradientColor = color(src.barColor2, data.gradientColor)
    data.gradientDir = src.gradientOrientation or ""
    data.smooth = src.smoothProgress and true or false
    data.iconColor = color(src.icon_color, data.iconColor)
    data.iconZoom = math.min(0.3, num(src.zoom, 0) * 0.3 + 0.07)
    data.hoverTip = src.useTooltip and true or false
    if type(src.backgroundTexture) == "string" and src.backgroundTexture ~= "" and src.sameTexture == false then data.bgTexture = WGA.MediaFor(src.backgroundTexture, "texture") end
    if type(src.overlays) == "table" and src.overlays[1] then data.overlayColor = color(src.overlays[1], data.overlayColor) end
    data.inverse = src.inverse and true or false
    if src.displayIcon then data.icon = tostring(src.displayIcon); data.autoIcon = src.iconSource ~= 0 end
    convertSubRegions(src, data, notes)
  elseif rt == "text" then
    data.text = convertText(src.displayText or "%n")
    data.size = num(src.fontSize, 14)
    data.font = mediaPath(src.font, "font", data.font)
    data.outline = (src.outline == "None") and "" or (src.outline or "OUTLINE")
    data.color = color(src.color)
    data.justify = src.justify or "CENTER"
    textFormat(src, "displayText_format_", data)
    shadowOf(src, "", data)
    if src.subRegions then convertSubRegions(src, data, notes) data.texts = nil end
  elseif rt == "texture" then
    data.texture = (type(src.texture) == "string" and src.texture ~= "") and src.texture or (type(src.foregroundTexture) == "string" and src.foregroundTexture) or data.texture
    data.color = color(src.color or src.foregroundColor)
    data.blend = src.blendMode or "BLEND"
    data.rotation = num(src.rotation or src.rotate, 0)
    data.mirror = src.mirror and true or false
    data.desaturate = src.desaturate and true or false
  elseif rt == "progresstexture" then
    data.mode = (src.orientation == "CLOCKWISE" or src.orientation == "ANTICLOCKWISE") and "circular" or "linear"
    data.clockwise = src.orientation ~= "ANTICLOCKWISE"
    if data.mode == "linear" then
      local map = { HORIZONTAL = "HORIZONTAL", HORIZONTAL_INVERSE = "HORIZONTAL_INVERSE", VERTICAL = "VERTICAL", VERTICAL_INVERSE = "VERTICAL_INVERSE" }
      data.orientation = map[src.orientation or ""] or "HORIZONTAL"
      if type(src.foregroundTexture) == "string" and src.foregroundTexture ~= "" then data.texture = src.foregroundTexture end
    end
    data.fgColor = color(src.foregroundColor, data.fgColor)
    data.bgColor = color(src.backgroundColor, data.bgColor)
    data.inverse = src.inverse and true or false
    data.startAngle = 90 - num(src.startAngle, 0)
    data.showIcon = false
    data.smooth = src.smoothProgress and true or false
    convertSubRegions(src, data, notes)
  elseif rt == "model" then
    if src.modelIsUnit then data.useUnit, data.unit = true, tostring(src.model_fileId or src.model_path or "target")
    else data.model = tostring(src.model_fileId or src.model_path or src.modelDisplayInfo or data.model) end
    data.facing = math.deg(num(src.rotation, 0)) % 360
    data.modelX, data.modelY, data.modelZ = num(src.model_x, 0), num(src.model_y, 0), num(src.model_z, 0)
    data.modelScale = num(src.scale, 1)
    convertSubRegions(src, data, notes)
  elseif rt == "stopmotion" then
    if type(src.foregroundTexture) == "string" and src.foregroundTexture ~= "" then data.texture = src.foregroundTexture end
    data.rows, data.columns = num(src.customForegroundRows, 1), num(src.customForegroundColumns, 1)
    data.frames = num(src.customForegroundFrames, data.rows * data.columns)
    data.fps = num(src.frameRate, 15)
    data.mode = (src.animationType == "progress" and "progress") or (src.animationType == "background" and "loop") or "loop"
    data.color = color(src.foregroundColor, data.color)
    data.blend = src.blendMode or "ADD"
    if src.foregroundTexture and not string.find(tostring(src.foregroundTexture), "\\") then
      notes[#notes + 1] = L["La animación por cuadros usa una textura de WeakAuras que puede no estar en tu cliente."]
    end
  elseif rt == "dynamicgroup" then
    data.grow = GROW_MAP[src.grow or "DOWN"] or "DOWN"
    if not GROW_MAP[src.grow or "DOWN"] then notes[#notes + 1] = string.format(L["Crecimiento '%s' no disponible."], tostring(src.grow)) end
    data.spacing = num(src.space, 2)
    data.stagger = num(src.stagger, 0)
    data.animate = src.animate and true or false
    if src.grow == "GRID" then
      data.gridType = type(src.gridType) == "string" and string.sub(src.gridType, 1, 2) or "RD"
      local line = string.find(string.sub(data.gridType, 1, 1), "[RLH]") ~= nil
      data.spacing = num(line and src.columnSpace or src.rowSpace, 1)
      data.rowSpacing = num(line and src.rowSpace or src.columnSpace, 1)
    end
    if src.useAnchorPerUnit then
      data.grow = "UNITFRAME"
      data.unitTarget = src.anchorPerUnit == "NAMEPLATE" and "nameplate" or "frame"
      data.unitPoint, data.unitX, data.unitY = src.anchorPoint or "CENTER", num(src.xOffset, 0), num(src.yOffset, 0)
      data.unitGrow = ({ LEFT = "LEFT", UP = "UP", DOWN = "DOWN" })[src.grow or ""] or "RIGHT"
    end
    data.sort = (src.sort == "ascending" or src.sort == "descending") and src.sort or "none"
    if src.sort == "hybrid" then
      data.sort = "hybrid"
      local list = {}
      for hid, on in pairs(type(src.sortHybridTable) == "table" and src.sortHybridTable or {}) do if on then list[#list + 1] = hid end end
      table.sort(list)
      data.hybridList = table.concat(list, ", ")
      data.hybridFirst = src.hybridPosition ~= "hybridLast"
      data.hybridDescending = src.hybridSortMode == "descending"
    elseif src.sort == "custom" and type(src.customSort) == "string" then
      data.sort = "custom"
      data.sortCode = "function(a, b)\n  local f = " .. src.customSort .. "\n  local function wrap(x) return { region = { state = x.state, id = x.id }, data = WeakAuras.GetData(x.id) or {} } end\n  return f(wrap(a), wrap(b))\nend"
    end
    if src.grow == "CUSTOM" and type(src.customGrow) == "string" then
      data.growCode = "function(i, total, w, h, state)\n  if i == 1 or not aura_env.__grow then\n    local f = " .. src.customGrow ..
        "\n    local pos, regions = {}, {}\n    for k = 1, total do regions[k] = { region = { width = w, height = h, state = state }, data = {} } end\n    pcall(f, pos, regions)\n    aura_env.__grow = pos\n  end\n  local p = aura_env.__grow[i]\n  if type(p) == \"table\" then return p[1] or 0, p[2] or 0 end\n  return 0, 0\nend"
    end
    data.columns = num(src.gridWidth, 4)
    data.limit = src.useLimit and num(src.limit, 0) or 0
    data.align = src.align or "CENTER"
    if src.grow == "COUNTERCIRCLE" then data.clockwise = false end
    if src.constantFactor == "SPACING" then data.circleBy = "spacing" end
    if src.grow == "CIRCLE" or src.grow == "COUNTERCIRCLE" then
      data.radius = num(src.radius, 60); data.arc = num(src.arcLength, 360); data.startAngle = num(src.rotation, 90)
    end
  end
  if rt ~= "group" and rt ~= "dynamicgroup" then
    convertTriggers(src, data, notes)
  end
  if (rt == "group" or rt == "dynamicgroup") and (src.border or src.backdropColor and src.border ~= nil) and src.border ~= false then
    data.panel = { enabled = true, color = color(src.backdropColor, { 0, 0, 0, 0.5 }), borderColor = color(src.borderColor, { 0, 0, 0, 1 }),
      style = string.find(tostring(src.borderEdge or ""), "Tooltip") and "tooltip" or "solid", size = num(src.borderSize, 1), pad = num(src.borderOffset, 4) }
  end
  convertAuthorOptions(src, data)
  convertConditions(src, data, notes)
  convertAnimation(src, data, notes)
  convertActions(src, data)
  convertLoad(src, data, notes)
  data.importMap = nil
  -- los medios de WeakAuras que no estén en el cliente pasan a la colección propia
  for _, k in ipairs({ "texture", "bgTexture" }) do
    if type(data[k]) == "string" and data[k] ~= "" then data[k] = WGA.MediaFor(data[k], rt == "bar" and "statusbar" or "texture") end
  end
  for _, s in ipairs(data.subs or {}) do if type(s.texture) == "string" then s.texture = WGA.MediaFor(s.texture, "texture") end end
  return WGA.Normalize(data)
end

-- Entrada: tabla de WeakAuras { d = datos, c = hijos }. Salida: paquete de importación.
function WGA.ConvertWeakAuras(wa)
  if type(wa) ~= "table" then return nil, L["Texto de WeakAuras dañado (datos)."] end
  local main = wa.d or wa
  if type(main) ~= "table" or not (main.id or main.regionType) then return nil, L["El texto de WeakAuras no contiene un aura."] end
  local notes = {}
  local function noteFor(id, list)
    for _, n in ipairs(list) do notes[#notes + 1] = (id and (tostring(id) .. ": ") or "") .. n end
  end
  local mainNotes = {}
  local data = convertOne(main, mainNotes)
  noteFor(main.id, mainNotes)
  local children = {}
  if type(wa.c) == "table" then
    for _, child in ipairs(wa.c) do
      if type(child) == "table" then
        local childNotes = {}
        local cd = convertOne(child, childNotes)
        cd.importParent = child.parent
        children[#children + 1] = cd
        noteFor(child.id, childNotes)
      end
    end
  end
  if (data.regionType == "group" or data.regionType == "dynamicgroup") then
    -- los hijos de un grupo estático usan posiciones relativas al grupo
    -- (igual que en WeakAuras), así que se conservan
  elseif #children > 0 then
    notes[#notes + 1] = L["El aura principal no era un grupo; se importaron solo sus datos."]
    children = {}
  end
  return { name = main.id, data = data, children = children, notes = notes }
end
