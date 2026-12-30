-- WarGames Auras - visualizaciones: icono, barra, texto y textura, con textos
-- múltiples, bordes, brillos, animaciones, grupos y clones
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local PULSE = "Interface\\Buttons\\UI-ActionButton-Border"
local STAR = "Interface\\Cooldown\\star4"
local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"

local regions = {}        -- regions[id][key] = frame
local groupFrames = {}    -- groupFrames[id] = frame
local pools = { icon = {}, bar = {}, text = {}, texture = {}, progresstexture = {}, model = {}, stopmotion = {}, empty = {} }
local animated = {}       -- frames que necesitan actualización por cuadro
WGA.regionTable = regions
function WGA.RegionsOf(id) return regions[id] end
WGA.regions = setmetatable({}, { __index = function(_, id) return regions[id] and regions[id][""] end })

---------------------------------------------------------------------------
-- Texto con códigos
---------------------------------------------------------------------------
function WGA.FormatTime(t, fmt, decimals, below)
  if not t or t <= 0 then return "" end
  fmt = fmt or "auto"
  below = tonumber(below) or 0
  if below > 0 then
    -- decimales solo cuando queda menos de "below" segundos
    if t < below then return string.format("%." .. math.floor(math.max(0, math.min(3, tonumber(decimals) or 1))) .. "f", t) end
    if fmt == "decimal" then fmt = "seconds" elseif fmt == "auto" and t < 60 then fmt = "seconds" end
  end
  decimals = tonumber(decimals) or 1
  if fmt == "seconds" then return string.format("%d", math.floor(t + 0.5)) end
  if fmt == "decimal" then return string.format("%." .. math.floor(math.max(0, math.min(3, decimals))) .. "f", t) end
  if fmt == "mmss" then return string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60)) end
  if t >= 3600 then return string.format("%dh", math.floor(t / 3600 + 0.5)) end
  if t >= 60 then return string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60)) end
  if t >= 10 then return string.format("%d", math.floor(t)) end
  return string.format("%." .. math.floor(math.max(0, math.min(3, decimals))) .. "f", t)
end

-- 12500 -> 12.5k, 3400000 -> 3.4M
function WGA.Abbreviate(v)
  v = tonumber(v)
  if not v then return "" end
  local a = math.abs(v)
  if a >= 1e9 then return string.format("%.1fG", v / 1e9) end
  if a >= 1e6 then return string.format("%.1fM", v / 1e6) end
  if a >= 1e4 then return string.format("%.1fk", v / 1e3) end
  return tostring(math.floor(v + 0.5))
end

-- Recorta a n letras (no a n bytes: las tildes ocupan dos)
function WGA.CutText(s, n)
  n = tonumber(n) or 0
  if n <= 0 or string.len(s) <= n then return s end
  local count = 0
  for i = 1, string.len(s) do
    local b = string.byte(s, i)
    if b < 128 or b >= 192 then
      count = count + 1
      if count > n then return string.sub(s, 1, i - 1) end
    end
  end
  return s
end
local function nameOf(n, o)
  n = tostring(n or "")
  if not o then return n end
  if o.nameFormat == "norealm" then n = string.match(n, "^([^%-]+)") or n
  elseif o.nameFormat == "initials" then
    n = string.gsub(n, "(%S+)%s+", function(w) return WGA.CutText(w, 1) .. ". " end)
  end
  return WGA.CutText(n, o.maxChars)
end

local function classWrap(text, class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if not c or text == "" then return text end
  return string.format("|cff%02x%02x%02x%s|r", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), text)
end

local function remaining(st, now)
  if st.expires and st.expires > 0 then
    local r = st.expires - now
    if r > 0 then return r end
  end
  return 0
end

local LONG_TOKENS = { "src", "dst", "unit", "tt1", "tt2", "tt3", "tt", "mc", "caster", "id" }
local function num(v, o)
  if not v then return "" end
  if o and o.abbreviate then return WGA.Abbreviate(v) end
  return tostring(math.floor(v + 0.5))
end
local function tokenValue(key, st, now, o)
  local tf, dec, below = o and o.timeFormat, o and o.decimals, o and o.decimalsBelow
  if key == "n" then return nameOf(st.name, o)
  elseif key == "s" then return (st.stacks and st.stacks > 0) and tostring(st.stacks) or ""
  elseif key == "t" then return WGA.FormatTime(remaining(st, now), tf, dec, below)
  elseif key == "d" then return (st.duration and st.duration > 0) and WGA.FormatTime(st.duration, tf, dec) or ""
  elseif key == "p" then return st.percent and string.format("%d", math.floor(st.percent + 0.5)) or ""
  elseif key == "v" then return num(st.value, o)
  elseif key == "m" then return num(st.max, o)
  elseif key == "tt" then return st.tooltip or ""
  elseif key == "tt1" then return st.tt1 and num(st.tt1, o) or ""
  elseif key == "tt2" then return st.tt2 and num(st.tt2, o) or ""
  elseif key == "tt3" then return st.tt3 and num(st.tt3, o) or ""
  elseif key == "mc" then return st.matchCount and tostring(st.matchCount) or ""
  elseif key == "caster" then return nameOf(st.casterName, o)
  elseif key == "id" then return st.spellId and tostring(st.spellId) or ""
  elseif key == "u" or key == "unit" then
    local n = nameOf(st.unitName, o)
    if o and o.classColor then n = classWrap(n, st.unitClass) end
    return n
  elseif key == "src" then return nameOf(st.src, o)
  elseif key == "dst" then return nameOf(st.dst, o)
  elseif key == "c" then return st.custom and st.custom[1] ~= nil and tostring(st.custom[1]) or ""
  end
  return nil
end

-- Códigos: %t, %n... ; %2.t usa el activador 2; %{campo} o %campo leen una
-- variable propia del estado (como en WeakAuras)
function WGA.FormatText(fmt, st, now, o)
  if type(fmt) ~= "string" or fmt == "" then return "" end
  if not string.find(fmt, "%", 1, true) then return fmt end
  local out, i, n = {}, 1, string.len(fmt)
  while i <= n do
    local ch = string.sub(fmt, i, i)
    if ch == "%" and i < n then
      local nxt = string.sub(fmt, i + 1, i + 1)
      if nxt == "%" then
        out[#out + 1] = "%"; i = i + 2
      else
        local j = i + 1
        local brace = nxt == "{"
        if brace then j = j + 1 end
        local state = st
        local idx, rest = string.match(string.sub(fmt, j, j + 3), "^(%d+)%.()")
        if idx then
          local ts = st.triggerStates and st.triggerStates[tonumber(idx)]
          state = ts or {}
          j = j + rest - 1
        end
        local done = false
        if brace then
          local key, close = string.match(string.sub(fmt, j), "^([%w_]+)}()")
          if key then
            local v = tokenValue(key, state, now, o)
            if v == nil and state[key] ~= nil then
              local raw = state[key]
              if type(raw) == "number" and raw > now and string.find(key, "[tT]ime$") then v = WGA.FormatTime(raw - now, o and o.timeFormat, o and o.decimals, o and o.decimalsBelow)
              elseif type(raw) == "number" then v = raw == math.floor(raw) and tostring(raw) or string.format("%.1f", raw)
              else v = nameOf(raw, o) end
            end
            out[#out + 1] = v or ""
            i = j + close - 1
            done = true
          end
        end
        if not done then
          for _, tk in ipairs(LONG_TOKENS) do
            if string.sub(fmt, j, j + string.len(tk) - 1) == tk then
              out[#out + 1] = tokenValue(tk, state, now, o); i = j + string.len(tk); done = true; break
            end
          end
        end
        if not done then
          local c1 = string.sub(fmt, j, j)
          if c1 == "c" and string.match(string.sub(fmt, j + 1, j + 1), "%d") then
            local k = tonumber(string.sub(fmt, j + 1, j + 1))
            local v = state.custom and state.custom[k]
            out[#out + 1] = v ~= nil and tostring(v) or ""
            i = j + 2
          else
            local ident = string.match(string.sub(fmt, j), "^[%a_][%w_]*")
            if ident and string.len(ident) > 1 and state[ident] ~= nil and type(state[ident]) ~= "table" then
              out[#out + 1] = tostring(state[ident]); i = j + string.len(ident)
            else
              local v = tokenValue(c1, state, now, o)
              if v then out[#out + 1] = v; i = j + 1
              else out[#out + 1] = "%"; i = i + 1 end
            end
          end
        end
      end
    else
      out[#out + 1] = ch
      i = i + 1
    end
  end
  return table.concat(out)
end

---------------------------------------------------------------------------
-- Ayudas de dibujo
---------------------------------------------------------------------------
local function setText(fs, text)
  if fs.wText ~= text then fs.wText = text; fs:SetText(text) end
end
local function setTexture(tex, path)
  if tex.wPath ~= path then tex.wPath = path; tex:SetTexture(path) end
end
local function textStyle(fs, cfg)
  if cfg.shadow then
    local c = cfg.shadowColor or { 0, 0, 0, 1 }
    fs:SetShadowColor(c[1], c[2], c[3], c[4] or 1)
    fs:SetShadowOffset(tonumber(cfg.shadowX) or 1, tonumber(cfg.shadowY) or -1)
  else fs:SetShadowOffset(0, 0) end
  local w = tonumber(cfg.fixedWidth) or 0
  if w > 0 then fs:SetWidth(w) else fs:SetWidth(0) end
  if fs.SetWordWrap then pcall(fs.SetWordWrap, fs, cfg.wordWrap and true or false) end
end
WGA.ProgressOf = function(st, now, inverse) return WGA._progressOf(st, now, inverse) end
local function setFont(fs, font, size, outline)
  local ok = pcall(fs.SetFont, fs, font or "Fonts\\FRIZQT__.TTF", size or 12, outline or "")
  if not ok or not fs:GetFont() then fs:SetFont("Fonts\\FRIZQT__.TTF", size or 12, outline or "") end
end
local function pointFactors(p)
  local hx, hy = 0.5, 0.5
  if string.find(p, "LEFT") then hx = 0 elseif string.find(p, "RIGHT") then hx = 1 end
  if string.find(p, "TOP") then hy = 1 elseif string.find(p, "BOTTOM") then hy = 0 end
  return hx, hy
end

---------------------------------------------------------------------------
-- Borde
---------------------------------------------------------------------------
local function ensureBorder(f)
  if f.borderTex then return f.borderTex end
  local t = {}
  for i = 1, 4 do t[i] = f:CreateTexture(nil, "OVERLAY"); C.SetColorTexture(t[i], 0, 0, 0, 1) end
  f.borderTex = t
  return t
end
local BACKDROPS = {
  tooltip = { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 },
  dialog = { edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24 },
  glow = { edgeFile = "Interface\\Glues\\Common\\TextPanel-Border", edgeSize = 16 },
}
local function applyBorder(f, b, colorOverride)
  if f.borderFrame then f.borderFrame:Hide() end
  if not b or not b.enabled then
    if f.borderTex then for i = 1, 4 do f.borderTex[i]:Hide() end end
    return
  end
  local bd = BACKDROPS[b.style or "solid"]
  if bd then
    if f.borderTex then for i = 1, 4 do f.borderTex[i]:Hide() end end
    if not f.borderFrame then
      f.borderFrame = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
      f.borderFrame:SetFrameLevel(f:GetFrameLevel() + 5)
    end
    local e = bd.edgeSize * math.max(0.25, (b.size or 1) / 4 + 0.75)
    local inset = (tonumber(b.inset) or 0) - e / 4
    local bf = f.borderFrame
    bf:ClearAllPoints()
    bf:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    bf:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    if bf.SetBackdrop then
      bf:SetBackdrop({ edgeFile = bd.edgeFile, edgeSize = e })
      local c = colorOverride or b.color
      if bf.SetBackdropBorderColor then bf:SetBackdropBorderColor(c[1], c[2], c[3], c[4] or 1) end
    end
    bf:Show()
    return
  end
  local t = ensureBorder(f)
  local s = b.size or 1
  local c = colorOverride or b.color
  for i = 1, 4 do t[i]:ClearAllPoints(); C.SetColorTexture(t[i], c[1], c[2], c[3], c[4] or 1); t[i]:Show() end
  t[1]:SetPoint("TOPLEFT", f, "TOPLEFT", -s, s); t[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", s, s); t[1]:SetHeight(s)
  t[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -s, -s); t[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", s, -s); t[2]:SetHeight(s)
  t[3]:SetPoint("TOPLEFT", f, "TOPLEFT", -s, s); t[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -s, -s); t[3]:SetWidth(s)
  t[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", s, s); t[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", s, -s); t[4]:SetWidth(s)
end

---------------------------------------------------------------------------
-- Brillos propios: pulso, píxeles en movimiento y chispas
---------------------------------------------------------------------------
local function glowLayer(f)
  if not f.glowFrame then
    local g = CreateFrame("Frame", nil, f)
    g:SetAllPoints(f)
    g:SetFrameLevel(f:GetFrameLevel() + 5)
    f.glowFrame = g
    f.glowParts = {}
  end
  return f.glowFrame
end

local function setGlow(f, on, cfg, colorOverride)
  if not on then
    if f.glowFrame then f.glowFrame:Hide() end
    f.glowOn = false
    return
  end
  local g = glowLayer(f)
  local c = colorOverride or cfg.color
  local kind = cfg.type or "pixel"
  local n = (kind == "pulse") and 1 or math.max(1, math.min(24, tonumber(cfg.lines) or 8))
  for i = 1, math.max(n, #f.glowParts) do
    local tex = f.glowParts[i]
    if i <= n then
      if not tex then tex = g:CreateTexture(nil, "OVERLAY"); f.glowParts[i] = tex end
      tex:ClearAllPoints()
      if kind == "pulse" then
        tex:SetTexture(PULSE); tex:SetBlendMode("ADD")
        tex:SetPoint("CENTER", f, "CENTER", 0, 0)
        tex:SetWidth(f:GetWidth() * 1.8); tex:SetHeight(f:GetHeight() * 1.8)
        tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      elseif kind == "sparkle" then
        tex:SetTexture(STAR); tex:SetBlendMode("ADD")
        tex:SetWidth(12); tex:SetHeight(12)
        tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      else
        tex:SetTexture(FLAT); tex:SetBlendMode("BLEND")
        tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      end
      tex:Show()
    elseif tex then
      tex:Hide()
    end
  end
  f.glowKind, f.glowCount, f.glowCfg = kind, n, cfg
  f.glowTime = f.glowTime or 0
  f.glowOn = true
  g:Show()
  animated[f] = true
end

-- posición a lo largo del perímetro: devuelve x, y desde la esquina superior izquierda y el lado
-- Brillo sobre un marco ajeno (botón de acción, marco por nombre)
local externalGlows = {}
local function findActionButtons(spell)
  local out = {}
  local icon = spell and (C.SpellIcon(tonumber(spell) or spell))
  local name = spell and C.SpellName(tonumber(spell) or spell)
  if not icon and not name then return out end
  local bars = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton",
    "BonusActionButton", "ElvUI_Bar1Button", "ElvUI_Bar2Button", "ElvUI_Bar3Button", "ElvUI_Bar4Button", "ElvUI_Bar5Button",
    "BT4Button", "DominosActionButton" }
  for _, prefix in ipairs(bars) do
    for i = 1, (prefix == "BT4Button" and 120 or (prefix == "DominosActionButton" and 60 or 12)) do
      local b = _G[prefix .. i]
      if b and b.IsVisible and b:IsVisible() then
        local slot = b.action or (b.GetAttribute and b:GetAttribute("action"))
        local tex = slot and GetActionTexture and GetActionTexture(slot)
        if tex and icon and tex == icon then out[#out + 1] = b end
      end
    end
  end
  return out
end
function WGA.SetExternalGlow(owner, target, on, cfg)
  local frames = {}
  if type(target) == "string" and target ~= "" then
    local spell = string.match(target, "^accion:(.+)$") or string.match(target, "^action:(.+)$")
    if spell then frames = findActionButtons(C.trim(spell))
    elseif target == "unidad" or target == "placa" then
      local fr = cfg and cfg.unit and (target == "unidad" and WGA.FrameForUnit(cfg.unit) or target == "placa" and WGA.NameplateFor(cfg.unit))
      if fr then frames = { fr } end
    elseif type(_G[target]) == "table" and _G[target].CreateTexture then frames = { _G[target] } end
  end
  local prev = externalGlows[owner]
  if prev then for _, fr in ipairs(prev) do fr.wgaGlowOwners = fr.wgaGlowOwners or {}; fr.wgaGlowOwners[owner] = nil; if not next(fr.wgaGlowOwners) then WGA.GlowOn(fr, false) end end end
  externalGlows[owner] = nil
  if not on then return end
  for _, fr in ipairs(frames) do
    fr.wgaGlowOwners = fr.wgaGlowOwners or {}
    fr.wgaGlowOwners[owner] = true
    WGA.GlowOn(fr, true, cfg)
  end
  externalGlows[owner] = frames
end

WGA.ApplyBorder = function(f, b, c) return applyBorder(f, b, c) end
function WGA.GlowOn(fr, on, cfg)
  setGlow(fr, on, cfg or { type = "pixel", color = { 1, 0.85, 0.25, 1 }, lines = 8, speed = 0.3, thickness = 2 })
end

local function perimeterPoint(pos, w, h)
  if pos < w then return pos, 0, 1 end
  pos = pos - w
  if pos < h then return w, -pos, 2 end
  pos = pos - h
  if pos < w then return w - pos, -h, 3 end
  pos = pos - w
  return 0, -h + pos, 4
end

local function animateGlow(f, elapsed)
  if not f.glowOn then return end
  f.glowTime = f.glowTime + elapsed
  local t = f.glowTime
  local cfg = f.glowCfg
  if f.glowKind == "pulse" then
    f.glowParts[1]:SetAlpha(0.5 + 0.5 * math.sin(t * 6))
    return
  end
  local w, h = f:GetWidth(), f:GetHeight()
  local per = 2 * (w + h)
  if per <= 0 then return end
  local speed = tonumber(cfg.speed) or 0.3
  local n = f.glowCount
  local phase = (t * speed * per) % per
  local thick = tonumber(cfg.thickness) or 2
  local segLen = math.max(2, per / n * 0.45)
  for i = 1, n do
    local tex = f.glowParts[i]
    local pos = (phase + (i - 1) * per / n) % per
    local x, y, side = perimeterPoint(pos, w, h)
    tex:ClearAllPoints()
    if f.glowKind == "sparkle" then
      tex:SetPoint("CENTER", f, "TOPLEFT", x, y)
      tex:SetAlpha(0.4 + 0.6 * math.abs(math.sin(t * 3 + i)))
    else
      local len = segLen
      if side == 1 then
        len = math.min(len, w - x); tex:SetWidth(math.max(1, len)); tex:SetHeight(thick)
        tex:SetPoint("TOPLEFT", f, "TOPLEFT", x, thick)
      elseif side == 2 then
        len = math.min(len, h + y); tex:SetWidth(thick); tex:SetHeight(math.max(1, len))
        tex:SetPoint("TOPLEFT", f, "TOPLEFT", w, y)
      elseif side == 3 then
        len = math.min(len, x); tex:SetWidth(math.max(1, len)); tex:SetHeight(thick)
        tex:SetPoint("TOPRIGHT", f, "TOPLEFT", x, y)
      else
        len = math.min(len, -y); tex:SetWidth(thick); tex:SetHeight(math.max(1, len))
        tex:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", 0, y)
      end
    end
  end
end

---------------------------------------------------------------------------
-- Arrastrar para mover
---------------------------------------------------------------------------
-- Marcos de unidad conocidos (Blizzard y addons comunes)
local UNIT_FRAMES = {
  player = { "ElvUF_Player", "SUFUnitplayer", "oUF_Player", "XPerl_Player", "PlayerFrame" },
  target = { "ElvUF_Target", "SUFUnittarget", "oUF_Target", "XPerl_Target", "TargetFrame" },
  focus = { "ElvUF_Focus", "SUFUnitfocus", "oUF_Focus", "XPerl_Focus", "FocusFrame" },
  pet = { "ElvUF_Pet", "SUFUnitpet", "oUF_Pet", "XPerl_Player_Pet", "PetFrame" },
  targettarget = { "ElvUF_TargetTarget", "SUFUnittargettarget", "oUF_TargetTarget", "TargetFrameToT", "TargetofTargetFrame" },
}
local function unitFrameFor(unit)
  local list = UNIT_FRAMES[unit]
  if not list then
    local n = string.match(unit or "", "^party(%d)$")
    if n then list = { "ElvUF_PartyGroup1UnitButton" .. n, "SUFHeaderpartyUnitButton" .. n, "PartyMemberFrame" .. n } end
  end
  if not list then
    local b = string.match(unit or "", "^boss(%d)$")
    if b then list = { "ElvUF_Boss" .. b, "SUFHeaderbossUnitButton" .. b, "Boss" .. b .. "TargetFrame" } end
  end
  for _, name in ipairs(list or {}) do
    local f = _G[name]
    if type(f) == "table" and f.IsShown and f:IsShown() then return f end
  end
  return nil
end
local RAID_PATTERNS = { "CompactRaidFrame%d", "CompactPartyFrameMember%d", "ElvUF_RaidGroup%dUnitButton%d", "ElvUF_Raid40Group%dUnitButton%d",
  "ElvUF_PartyGroup1UnitButton%d", "VuhDoPanel1Button%d", "GridLayoutHeader%dUnitButton%d", "Grid2LayoutHeader%dUnitButton%d",
  "HealBot_Action_HealUnit%d", "SUFHeaderraidUnitButton%d", "SUFHeaderpartyUnitButton%d", "XPerl_Raid_Grp%dUnitButton%d" }
local frameCache, frameCacheTime = {}, 0
local function frameUnit(f) return f.unit or (f.GetAttribute and f:GetAttribute("unit")) end
function WGA.FrameForUnit(unit)
  if not unit then return nil end
  local f = unitFrameFor(unit)
  if f then return f end
  local now = GetTime()
  if now - frameCacheTime > 1 then C.wipe(frameCache); frameCacheTime = now end
  if frameCache[unit] ~= nil then return frameCache[unit] or nil end
  for _, pat in ipairs(RAID_PATTERNS) do
    local two = select(2, string.gsub(pat, "%%d", "")) == 2
    for a = 1, two and 8 or 40 do
      for b = 1, two and 5 or 1 do
        local name = two and string.format(pat, a, b) or string.format(pat, a)
        local fr = _G[name]
        if type(fr) == "table" and fr.IsShown and fr:IsShown() then
          local u = frameUnit(fr)
          if u and UnitIsUnit and UnitIsUnit(u, unit) then frameCache[unit] = fr; return fr end
        end
      end
    end
  end
  frameCache[unit] = false
  return nil
end

local function nameplateFor(unit)
  if unit and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if ok and plate then return plate end
  end
  return nil
end

WGA.NameplateFor = nameplateFor
WGA.UnitFrameFor = function(unit) return WGA.FrameForUnit(unit) end

-- Marco al que se ancla un aura de primer nivel; nil = no se puede mostrar ahora
function WGA.ResolveAnchor(data, unit, id)
  local kind = data.anchorTo or "screen"
  if kind == "aura" then
    local target = data.anchorFrame
    if target and target ~= id and target ~= "" then
      local list = regions[target]
      local f = list and list[""]
      if f and f:IsShown() then return f end
      if groupFrames[target] then return groupFrames[target] end
    end
    return UIParent
  elseif kind == "frame" then
    local f = data.anchorFrame and _G[data.anchorFrame]
    if type(f) == "table" and f.GetCenter then return f end
    return UIParent
  elseif kind == "unitframe" then
    local u = unit or (data.anchorUnit ~= "state" and data.anchorUnit) or "player"
    return WGA.FrameForUnit(u) or UIParent
  elseif kind == "nameplate" then
    return nameplateFor(unit or data.anchorUnit)
  elseif kind == "code" and data.anchorCode and data.anchorCode ~= "" then
    local fn = WGA.Compile(data.anchorCode, id, "anchor")
    if fn then
      local ok, f = pcall(fn)
      if ok and type(f) == "table" and f.GetCenter then return f end
      if not ok then WGA.ReportError(id, "anchor", f) end
    end
    return UIParent
  end
  return UIParent
end

local function anchorParent(data)
  if data.parent then
    local g = groupFrames[data.parent]
    if g then return g end
  end
  return WGA.ResolveAnchor(data) or UIParent
end

local function offsetFrom(f, point, ref, refPoint)
  local fes, res = f:GetEffectiveScale(), ref:GetEffectiveScale()
  local hx, hy = pointFactors(point)
  local rx, ry = pointFactors(refPoint)
  local left, bottom, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
  local rl, rb, rw, rh = ref:GetLeft(), ref:GetBottom(), ref:GetWidth(), ref:GetHeight()
  if not (left and rl) then return 0, 0 end
  local px, py = (left + w * hx) * fes, (bottom + h * hy) * fes
  local qx, qy = (rl + rw * rx) * res, (rb + rh * ry) * res
  return math.floor((px - qx) / fes + 0.5), math.floor((py - qy) / fes + 0.5)
end

local function onDragStart(self)
  if not self.draggable then return end
  self.isMoving = true
  self:StartMoving()
end

local function onDragStop(self)
  if not self.isMoving then return end
  self.isMoving = false
  self:StopMovingOrSizing()
  local data = WGA.GetData(self.auraId)
  if not data then return end
  if self.isGroupFrame and data.parent then
    local ref = groupFrames[data.parent] or UIParent
    data.x, data.y = offsetFrom(self, "CENTER", ref, "CENTER")
  elseif self.isGroupFrame then
    data.x, data.y = offsetFrom(self, data.point, WGA.ResolveAnchor(data, nil, self.auraId) or UIParent, data.anchorPoint)
  else
    data.x, data.y = offsetFrom(self, data.point, anchorParent(data), data.parent and "CENTER" or data.anchorPoint)
  end
  WGA.Reload(self.auraId)
  WGA.Fire("MOVED", self.auraId)
end

local function onMouseUp(self, button)
  button = button or arg1
  if self.auraId and button == "LeftButton" and not self.isMoving then WGA.Fire("PICK", self.auraId) end
end

-- Ayuda del hechizo al pasar el ratón (opción del aura)
local function onHover(self)
  local st = self.state
  if not (self.data and self.data.hoverTip and st) then return end
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
  local done
  if st.unit and st.index and not st.preview then
    done = pcall(GameTooltip.SetUnitAura, GameTooltip, st.unit, st.index, st.harmful and "HARMFUL" or "HELPFUL") and (GameTooltip:NumLines() or 0) > 0
  end
  if not done and tonumber(st.spellId) then done = pcall(GameTooltip.SetHyperlink, GameTooltip, "spell:" .. st.spellId) and (GameTooltip:NumLines() or 0) > 0 end
  if not done then
    GameTooltip:AddLine(tostring(st.name or self.auraId), 1, 0.82, 0)
    if (st.stacks or 0) > 1 then GameTooltip:AddLine(string.format(L["Cargas: %d"], st.stacks), 1, 1, 1) end
  end
  GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Constructores
---------------------------------------------------------------------------
local function baseFrame()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", onDragStart)
  f:SetScript("OnDragStop", onDragStop)
  f:SetScript("OnMouseUp", onMouseUp)
  f:SetScript("OnEnter", onHover)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local mover = f:CreateTexture(nil, "OVERLAY")
  mover:SetAllPoints(f)
  C.SetColorTexture(mover, 0.2, 0.6, 1, 0.22)
  mover:Hide()
  f.mover = mover
  f.texts = {}
  return f
end

local builders = {}
builders.icon = function()
  local f = baseFrame()
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetAllPoints(f)
  f.cooldown = C.CreateCooldown(f)
  f.cooldown:SetAllPoints(f)
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints(f)
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 4)
  return f
end
builders.bar = function()
  local f = baseFrame()
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.barArea = CreateFrame("Frame", nil, f)
  f.fill = f.barArea:CreateTexture(nil, "ARTWORK")
  f.spark = f.barArea:CreateTexture(nil, "OVERLAY")
  f.spark:SetTexture(SPARK)
  f.spark:SetBlendMode("ADD")
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints(f)
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 4)
  return f
end
builders.text = function()
  local f = baseFrame()
  f.label = f:CreateFontString(nil, "OVERLAY")
  f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
  return f
end
builders.texture = function()
  local f = baseFrame()
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetAllPoints(f)
  return f
end

builders.progresstexture = function()
  local f = baseFrame()
  f.bgTex = f:CreateTexture(nil, "BACKGROUND")
  f.fgTex = f:CreateTexture(nil, "ARTWORK")
  f.icon = f:CreateTexture(nil, "BORDER")
  f.segs = {}
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints(f)
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 4)
  return f
end
builders.model = function()
  local f = baseFrame()
  local ok, m = pcall(CreateFrame, "PlayerModel", nil, f)
  if ok and m then f.model = m; m:SetAllPoints(f) end
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints(f)
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 4)
  return f
end
-- Región vacía: solo un marco para textos y elementos extra
builders.empty = function()
  local f = baseFrame()
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints(f)
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 4)
  return f
end
builders.stopmotion = function()
  local f = baseFrame()
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetAllPoints(f)
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints(f)
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 4)
  return f
end

-- Marcas sobre la barra (segundos o porcentajes)
local function setupTicks(f, data)
  f.tickList = {}
  for _, v in ipairs(C.split(data.ticks or "", ",")) do
    local n = tonumber(v)
    if n then f.tickList[#f.tickList + 1] = n end
  end
  f.tickTex = f.tickTex or {}
  for i = #f.tickList + 1, #f.tickTex do f.tickTex[i]:Hide() end
end
local function updateTicks(f, st, data)
  if not f.tickList or #f.tickList == 0 then return end
  local vertical = string.find(data.orientation, "VERTICAL") ~= nil
  local inverse = data.orientation == "HORIZONTAL_INVERSE" or data.orientation == "VERTICAL_INVERSE"
  local total = data.ticksPercent and 100 or ((st.duration and st.duration > 0) and st.duration or (st.max and st.max > 0 and st.max) or 0)
  local c = data.tickColor or { 1, 1, 1, 0.8 }
  for i, v in ipairs(f.tickList) do
    local t = f.tickTex[i]
    if not t then t = f.barArea:CreateTexture(nil, "OVERLAY"); f.tickTex[i] = t end
    if total > 0 and v >= 0 and v <= total then
      local p = v / total
      if inverse then p = 1 - p end
      C.SetColorTexture(t, c[1], c[2], c[3], c[4] or 1)
      t:ClearAllPoints()
      local w = tonumber(data.tickWidth) or 2
      if vertical then
        t:SetHeight(w); t:SetWidth(f.barW)
        t:SetPoint("CENTER", f.barArea, "BOTTOM", 0, f.barH * p)
      else
        t:SetWidth(w); t:SetHeight(f.barH)
        t:SetPoint("CENTER", f.barArea, "LEFT", f.barW * p, 0)
      end
      t:Show()
    else
      t:Hide()
    end
  end
end

-- Textura de progreso: lineal (se recorta) o circular (anillo de segmentos)
local function setupProgress(f, data)
  local bc, fc = data.bgColor, data.fgColor
  f.icon:ClearAllPoints()
  f.cells = f.cells or {}
  for _, t in ipairs(f.cells) do t:Hide() end
  f.cellCount = 0
  if data.mode == "radial" then
    -- textura propia recortada en círculo: se divide en celdas y cada una se
    -- muestra según su ángulo respecto del centro
    f.bgTex:Hide(); f.fgTex:Hide()
    for i = 1, #f.segs do f.segs[i]:Hide() end
    f.segCount = 0
    local n = math.max(6, math.min(24, tonumber(data.cells) or 16))
    local W, H = data.width, data.height
    local start = math.rad(tonumber(data.startAngle) or 90)
    local k = 0
    for row = 0, n - 1 do
      for col = 0, n - 1 do
        k = k + 1
        local t = f.cells[k]
        if not t then t = f:CreateTexture(nil, "ARTWORK"); f.cells[k] = t end
        t:SetTexture(data.texture)
        t:SetWidth(W / n + 0.5); t:SetHeight(H / n + 0.5)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", f, "TOPLEFT", col * W / n, -row * H / n)
        t:SetTexCoord(col / n, (col + 1) / n, row / n, (row + 1) / n)
        local cx, cy = (col + 0.5) / n - 0.5, 0.5 - (row + 0.5) / n
        local a = math.atan2(cy, cx)
        local rel = data.clockwise and (start - a) or (a - start)
        rel = rel % (2 * math.pi)
        t.frac = rel / (2 * math.pi)
        t:Show()
      end
    end
    f.cellCount = k
    f.icon:SetWidth(math.min(W, H) * 0.5); f.icon:SetHeight(math.min(W, H) * 0.5)
    f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
  elseif data.mode == "circular" then
    f.bgTex:Hide(); f.fgTex:Hide()
    local n = math.max(8, math.min(120, tonumber(data.segments) or 36))
    local th = math.max(1, tonumber(data.thickness) or 6)
    local r = (math.min(data.width, data.height) - th) / 2
    for i = 1, n do
      local t = f.segs[i]
      if not t then t = f:CreateTexture(nil, "ARTWORK"); f.segs[i] = t end
      t:SetTexture(data.texture)
      local a = math.rad((tonumber(data.startAngle) or 90) + (data.clockwise and -1 or 1) * (i - 0.5) * 360 / n)
      local sz = math.max(th, 2 * math.pi * r / n * 1.15)
      t:SetWidth(sz); t:SetHeight(th)
      C.SetTexRotation(t, math.deg(a) + 90)
      t:ClearAllPoints()
      t:SetPoint("CENTER", f, "CENTER", math.cos(a) * r, math.sin(a) * r)
      t:SetVertexColor(bc[1], bc[2], bc[3], bc[4] or 1)
      t:Show()
    end
    for i = n + 1, #f.segs do f.segs[i]:Hide() end
    f.segCount = n
    local inner = math.max(1, 2 * r - th * 1.2)
    f.icon:SetWidth(inner * 0.72); f.icon:SetHeight(inner * 0.72)
    f.icon:SetPoint("CENTER", f, "CENTER", 0, 0)
  else
    for i = 1, #f.segs do f.segs[i]:Hide() end
    f.segCount = 0
    f.bgTex:SetTexture(data.bgTexture ~= "" and data.bgTexture or data.texture); f.bgTex:SetAllPoints(f)
    f.bgTex:SetVertexColor(bc[1], bc[2], bc[3], bc[4] or 1); f.bgTex:Show()
    f.fgTex:SetTexture(data.texture)
    f.fgTex:SetVertexColor(fc[1], fc[2], fc[3], fc[4] or 1); f.fgTex:Show()
    f.icon:SetAllPoints(f)
  end
  f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  if data.showIcon then f.icon:Show() else f.icon:Hide() end
  f.icon.wPath = nil
  f.lastP = nil
end

local function setupTexts(f, data)
  local list = data.texts or {}
  for i, cfg in ipairs(list) do
    local fs = f.texts[i]
    if not fs then fs = f.textLayer:CreateFontString(nil, "OVERLAY"); f.texts[i] = fs end
    setFont(fs, cfg.font, cfg.size, cfg.outline)
    textStyle(fs, cfg)
    fs.curSize = cfg.size
    local col = cfg.color or { 1, 1, 1, 1 }
    fs:SetTextColor(col[1], col[2], col[3], col[4] or 1)
    fs:SetJustifyH(cfg.justify or "CENTER")
    fs:ClearAllPoints()
    local rel = (cfg.relPoint and cfg.relPoint ~= "") and cfg.relPoint or cfg.point
    local to = (cfg.relTo == "icon" and f.kind == "bar" and f.icon) or (cfg.relTo == "bar" and f.barArea) or f
    fs:SetPoint(cfg.point or "CENTER", to, rel or "CENTER", cfg.x or 0, cfg.y or 0)
    fs.cfg = cfg
    fs.wText = nil
    fs:Show()
  end
  for i = #list + 1, #f.texts do f.texts[i]:Hide(); f.texts[i].cfg = nil end
end

local function setup(f, id, key, data)
  f.auraId, f.cloneKey, f.data = id, key, data
  f:SetWidth(math.max(1, data.width)); f:SetHeight(math.max(1, data.height))
  f.baseScale = math.max(0.1, tonumber(data.scale) or 1)
  f:SetScale(f.baseScale)
  pcall(f.SetFrameStrata, f, data.strata or "MEDIUM")
  f.baseAlpha = math.max(0, math.min(1, tonumber(data.alpha) or 1))
  f.lastStart, f.lastDur, f.smoothP = nil, nil, nil
  f.curW, f.curH, f.condDX, f.condDY, f.condScale = data.width, data.height, 0, 0, nil
  local kind = f.kind
  if kind == "icon" then
    local z = math.max(0, math.min(0.45, tonumber(data.zoom) or 0.07))
    local zx, zy = z, z
    if data.keepAspect and data.width > 0 and data.height > 0 then
      -- sin deformar: se recorta el lado que sobra
      local r = data.width / data.height
      if r > 1 then zy = 0.5 - (0.5 - z) / r elseif r < 1 then zx = 0.5 - (0.5 - z) * r end
    end
    -- al desplazar la imagen nunca se sale de sus bordes
    local ox = math.max(-zx, math.min(zx, tonumber(data.texX) or 0))
    local oy = math.max(-zy, math.min(zy, tonumber(data.texY) or 0))
    f.icon:SetTexCoord(zx + ox, 1 - zx + ox, zy - oy, 1 - zy - oy)
    f.cooldown.noCooldownCount = data.hideNumbers and true or nil   -- lo leen OmniCC y los que cuentan como él
    f.cooldown.noOCC = f.cooldown.noCooldownCount
    if f.cooldown.SetDrawEdge then pcall(f.cooldown.SetDrawEdge, f.cooldown, data.cooldownEdge and true or false) end
    f.icon.wPath = nil
    local c = data.color
    f.icon:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    if f.cooldown.SetReverse then f.cooldown:SetReverse((data.swipeReverse and true or false) ~= (data.inverse and true or false)) end
    setupTexts(f, data)
  elseif kind == "bar" then
    f.setBg = function(c)
      if data.bgTexture ~= "" then f.bg:SetTexture(data.bgTexture); f.bg:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      else f.bg:SetVertexColor(1, 1, 1, 1); C.SetColorTexture(f.bg, c[1], c[2], c[3], c[4] or 1) end
    end
    f.setBg(data.bgColor)
    f.bg:SetAllPoints(f)
    f.smoothP = nil
    f.fill:SetTexture(data.texture)
    local vertical = string.find(data.orientation, "VERTICAL") ~= nil
    f.barArea:ClearAllPoints()
    f.icon:ClearAllPoints()
    local w, h = data.width, data.height
    local isz = vertical and w or h
    if data.iconPos == "NONE" then
      f.icon:Hide()
      f.barArea:SetAllPoints(f)
    else
      f.icon:Show()
      f.icon:SetWidth(isz); f.icon:SetHeight(isz)
      local iz = math.max(0, math.min(0.45, tonumber(data.iconZoom) or 0.07))
      f.icon:SetTexCoord(iz, 1 - iz, iz, 1 - iz)
      local ic = data.iconColor or { 1, 1, 1, 1 }
      f.icon:SetVertexColor(ic[1], ic[2], ic[3], ic[4] or 1)
      f.icon.wPath = nil
      if vertical then
        if data.iconPos == "RIGHT" then
          f.icon:SetPoint("TOP", f, "TOP", 0, 0)
          f.barArea:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -isz); f.barArea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        else
          f.icon:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
          f.barArea:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); f.barArea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, isz)
        end
      else
        if data.iconPos == "RIGHT" then
          f.icon:SetPoint("RIGHT", f, "RIGHT", 0, 0)
          f.barArea:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); f.barArea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -isz, 0)
        else
          f.icon:SetPoint("LEFT", f, "LEFT", 0, 0)
          f.barArea:SetPoint("TOPLEFT", f, "TOPLEFT", isz, 0); f.barArea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        end
      end
    end
    f.barW = vertical and w or (data.iconPos == "NONE" and w or w - isz)
    f.barH = vertical and (data.iconPos == "NONE" and h or h - isz) or h
    local sw, sh = tonumber(data.sparkWidth) or 0, tonumber(data.sparkHeight) or 0
    f.spark:SetTexture(data.sparkTexture ~= "" and data.sparkTexture or SPARK)
    pcall(f.spark.SetBlendMode, f.spark, data.sparkBlend or "ADD")
    f.spark:SetWidth(sw > 0 and sw or (vertical and f.barW * 2.2 or 16))
    f.spark:SetHeight(sh > 0 and sh or (vertical and 16 or f.barH * 2.2))
    local sc = data.sparkColor or { 1, 1, 1, 1 }
    f.spark:SetVertexColor(sc[1], sc[2], sc[3], sc[4] or 1)
    f.lastP = nil
    setupTicks(f, data)
    setupTexts(f, data)
  elseif kind == "text" then
    setFont(f.label, data.font, data.size, data.outline)
    textStyle(f.label, data)
    f.label.curSize = data.size
    f.label:SetJustifyH(data.justify or "CENTER")
    local c = data.color
    f.label:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    f.label.wText = nil
  elseif kind == "texture" then
    f.tex:SetTexture(data.texture)
    f.tex:SetBlendMode(data.blend or "BLEND")
    local c = data.color
    f.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    C.Desaturate(f.tex, data.desaturate)
    C.SetTexRotation(f.tex, data.rotation or 0, data.mirror)
  elseif kind == "progresstexture" then
    setupProgress(f, data)
    setupTexts(f, data)
  elseif kind == "model" then
    local m = f.model
    if m then
      if m.ClearModel then pcall(m.ClearModel, m) end
      if data.useUnit then pcall(m.SetUnit, m, data.unit or "target")
      else
        local mid = tonumber(data.model)
        if mid and m.SetDisplayInfo then pcall(m.SetDisplayInfo, m, mid) else pcall(m.SetModel, m, data.model or "") end
      end
      if m.SetModelScale then pcall(m.SetModelScale, m, tonumber(data.modelScale) or 1) end
      pcall(m.SetPosition, m, tonumber(data.modelZ) or 0, tonumber(data.modelX) or 0, tonumber(data.modelY) or 0)
      pcall(m.SetFacing, m, math.rad(tonumber(data.facing) or 0))
    end
    setupTexts(f, data)
  elseif kind == "empty" then
    setupTexts(f, data)
  elseif kind == "stopmotion" then
    f.tex:SetTexture(data.texture)
    pcall(f.tex.SetBlendMode, f.tex, data.blend or "ADD")
    local c = data.color
    f.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    f.smStart = GetTime()
    f.smFrame = nil
    setupTexts(f, data)
  end
  applyBorder(f, data.border)
  setGlow(f, false)
  if WGA.SetupSubs then WGA.SetupSubs(f, data) end
  -- posición base
  f.anchor = { data.point, anchorParent(data), data.parent and "CENTER" or data.anchorPoint, data.x, data.y }
  local editable = WGA.Previewed(id)
  local parent = data.parent and WGA.GetData(data.parent)
  f.draggable = editable and key == "" and not (parent and parent.regionType == "dynamicgroup")
    and data.anchorTo ~= "cursor" and data.anchorTo ~= "nameplate"
  f:EnableMouse((editable or data.hoverTip) and true or false)
  -- el velo azul solo sale al mover todas; el aura elegida se marca con su recuadro (UI/Editor.lua)
  if editable and WGA.unlocked then f.mover:Show() else f.mover:Hide() end
end

-- Vuelve a aplicar los datos a un aura visible sin quitarla de la pantalla (para cambiarla con el ratón)
function WGA.Restyle(id)
  local data = WGA.GetData(id)
  for key, f in pairs(regions[id] or {}) do
    if data and f.kind == data.regionType then
      setup(f, id, key, data)
      if not (f.anchor and data.parent) then WGA.ApplyPosition(f) end
    end
  end
  WGA.RequestUpdate()
end

local function applyPosition(f)
  local a = f.anchor
  if not a then return end
  local s = f.animScale or 1
  f:ClearAllPoints()
  f:SetPoint(a[1], a[2], a[3], ((a[4] or 0) + (f.animDX or 0) + (f.condDX or 0)) / s, ((a[5] or 0) + (f.animDY or 0) + (f.condDY or 0)) / s)
end
WGA.ApplyPosition = applyPosition

---------------------------------------------------------------------------
-- Ciclo de vida
---------------------------------------------------------------------------
-- Un aura cuyo código toca su región puede colgarle texturas o botones propios.
-- Esa región no vuelve al montón común: se guarda para la misma aura.
local kept = {}
local function acquire(kind, id)
  local f = id and kept[id]
  if f and f.kind == kind then kept[id] = nil
  else
    f = table.remove(pools[kind]) or builders[kind]()
    -- región:Color(r, g, b, a), como en WeakAuras; sin valores vuelve al normal
    f.Color = f.Color or function(self, r, g, b, a) self.codeColor = r and { r, g or 1, b or 1, a or 1 } or nil; WGA.RequestUpdate() end
    f.GetColor = f.GetColor or function(self) local c = self.codeColor or { 1, 1, 1, 1 }; return c[1], c[2], c[3], c[4] end
    f.bar = f.bar or f.barArea
  end
  f.kind = kind
  f.finishing = nil
  f.animPhase, f.animT, f.animDX, f.animDY, f.animScale, f.animAlpha, f.animRot = nil, 0, 0, 0, 1, 1, 0
  return f
end

local function release(f)
  if WGA.HideSubs then WGA.HideSubs(f) end
  f:Hide()
  f:EnableMouse(false)
  setGlow(f, false)
  if f.cooldown then C.ClearCooldown(f.cooldown) end
  animated[f] = nil
  local id = f.auraId
  f.auraId, f.data, f.state, f.finishing, f.codeColor = nil, nil, nil, nil, nil
  if f.touched then
    if not kept[f.touched] then kept[f.touched] = f end   -- si ya hay una guardada, esta sobra
    return id
  end
  table.insert(pools[f.kind], f)
end

function WGA.ReleaseRegions(id)
  local list = regions[id]
  if list then
    for key, f in pairs(list) do release(f) end
    regions[id] = nil
  end
  local g = groupFrames[id]
  if g then g:Hide() end
end

local function startAnim(f, phase)
  local a = f.data and f.data.animation[phase]
  if a and a.type ~= "none" then
    f.animPhase, f.animT = phase, 0
    animated[f] = true
    return true
  end
  return false
end

---------------------------------------------------------------------------
-- Mostrar / actualizar / ocultar
---------------------------------------------------------------------------
local function progressOf(st, now, inverse, data)
  if not st then return 0 end
  local p
  local lo, hi = data and tonumber(data.progressMin) or 0, data and tonumber(data.progressMax) or 0
  if lo ~= 0 or hi ~= 0 then
    local v, m
    if st.value and (st.max or 0) > 0 then v, m = st.value, st.max else v, m = remaining(st, now), st.duration or 0 end
    if hi == 0 then hi = m end
    p = hi > lo and (v - lo) / (hi - lo) or 1
  elseif st.max and st.max > 0 and st.value then p = st.value / st.max
  elseif st.duration and st.duration > 0 and st.expires and st.expires > 0 then p = remaining(st, now) / st.duration
  else p = 1 end
  if inverse then p = 1 - p end
  if p < 0 then p = 0 elseif p > 1 then p = 1 end
  return p
end

WGA._progressOf = progressOf
-- Un icono puede ser una ruta o el id de un hechizo
function WGA.IconOf(v)
  local n = tonumber(v)
  if n then return C.SpellIcon(n) or v end
  return v
end
local function updateTexts(f, st, now, colorOverride)
  local ch = st.changes
  for i, fs in ipairs(f.texts) do
    local cfg = fs.cfg
    if cfg then
      local k = "text:" .. i .. ":"
      local visible = cfg.visible ~= false
      if ch and ch[k .. "visible"] ~= nil then visible = ch[k .. "visible"] and true or false end
      if not visible then
        if fs:IsShown() then fs:Hide() end
      else
        if not fs:IsShown() then fs:Show() end
        local tpl = ch and (ch[k .. "text"] or (i == 1 and ch.text)) or cfg.text
        setText(fs, WGA.FormatText(tpl, st, now, cfg))
        local size = ch and tonumber(ch[k .. "size"] or ch.fontSize) or cfg.size
        if fs.curSize ~= size then fs.curSize = size; setFont(fs, cfg.font, size, cfg.outline) end
        local col = ch and ch[k .. "color"] or colorOverride
        if col then fs:SetTextColor(col[1], col[2], col[3], col[4] or 1)
        elseif fs.colorOverridden then
          local c = cfg.color; fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
        end
        fs.colorOverridden = col and true or nil
      end
    end
  end
end

local function updateBar(f, st, now, data, ch)
  local inverse = (data.inverse and true or false) ~= (st.inverse and true or false)
  if ch and ch.inverse ~= nil then inverse = ch.inverse end
  local p = progressOf(st, now, inverse, data)
  if data.smooth then
    -- avance suave hacia el valor nuevo
    local from = f.smoothP or p
    p = math.abs(p - from) < 0.004 and p or from + (p - from) * 0.4
    f.smoothP = p
  end
  local c = ch and ch.barColor or f.codeColor or data.barColor
  local gradient = data.gradient
  if ch and ch.gradient ~= nil then gradient = ch.gradient end
  if gradient and f.fill.SetGradientAlpha then
    local g = ch and ch.gradientColor or data.gradientColor or c
    local vertical = data.gradientDir == "VERTICAL" or (data.gradientDir ~= "HORIZONTAL" and string.find(data.orientation, "VERTICAL") ~= nil)
    f.wasGradient = true
    f.fill:SetVertexColor(1, 1, 1, 1)
    f.fill:SetGradientAlpha(vertical and "VERTICAL" or "HORIZONTAL", c[1], c[2], c[3], c[4] or 1, g[1], g[2], g[3], g[4] or 1)
  else
    if f.wasGradient and f.fill.SetGradientAlpha then f.wasGradient = nil; f.fill:SetGradientAlpha("HORIZONTAL", 1, 1, 1, 1, 1, 1, 1, 1) end
    f.fill:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
  end
  updateTicks(f, st, data)
  if WGA.UpdateOverlays then WGA.UpdateOverlays(f, st, data) end
  if ch and ch.bgColor then f.setBg(ch.bgColor); f.bgOverridden = true
  elseif f.bgOverridden then f.setBg(data.bgColor); f.bgOverridden = nil end
  if f.lastP == p then return end
  f.lastP = p
  local o = data.orientation
  local W, H = f.barW, f.barH
  local sx, sy = tonumber(data.sparkX) or 0, tonumber(data.sparkY) or 0
  f.fill:ClearAllPoints()
  f.spark:ClearAllPoints()
  if p <= 0.001 then
    f.fill:Hide()
    if data.spark and (data.sparkShow == "empty" or data.sparkShow == "both") then
      f.spark:SetPoint("CENTER", f.barArea, (o == "HORIZONTAL_INVERSE" and "RIGHT") or (o == "VERTICAL" and "BOTTOM") or (o == "VERTICAL_INVERSE" and "TOP") or "LEFT", sx, sy)
      f.spark:Show()
    else f.spark:Hide() end
    return
  end
  f.fill:Show()
  if o == "HORIZONTAL_INVERSE" then
    f.fill:SetPoint("TOPRIGHT", f.barArea, "TOPRIGHT"); f.fill:SetPoint("BOTTOMRIGHT", f.barArea, "BOTTOMRIGHT")
    f.fill:SetWidth(W * p); f.fill:SetTexCoord(1 - p, 1, 0, 1)
    f.spark:SetPoint("CENTER", f.barArea, "RIGHT", -W * p + sx, sy)
  elseif o == "VERTICAL" then
    f.fill:SetPoint("BOTTOMLEFT", f.barArea, "BOTTOMLEFT"); f.fill:SetPoint("BOTTOMRIGHT", f.barArea, "BOTTOMRIGHT")
    f.fill:SetHeight(H * p); f.fill:SetTexCoord(0, 1, 1 - p, 1)
    f.spark:SetPoint("CENTER", f.barArea, "BOTTOM", sx, H * p + sy)
  elseif o == "VERTICAL_INVERSE" then
    f.fill:SetPoint("TOPLEFT", f.barArea, "TOPLEFT"); f.fill:SetPoint("TOPRIGHT", f.barArea, "TOPRIGHT")
    f.fill:SetHeight(H * p); f.fill:SetTexCoord(0, 1, 0, p)
    f.spark:SetPoint("CENTER", f.barArea, "TOP", sx, -H * p + sy)
  else
    f.fill:SetPoint("TOPLEFT", f.barArea, "TOPLEFT"); f.fill:SetPoint("BOTTOMLEFT", f.barArea, "BOTTOMLEFT")
    f.fill:SetWidth(W * p); f.fill:SetTexCoord(0, p, 0, 1)
    f.spark:SetPoint("CENTER", f.barArea, "LEFT", W * p + sx, sy)
  end
  local when = data.sparkShow
  if data.spark and (p < 0.999 or when == "full" or when == "both") then f.spark:Show() else f.spark:Hide() end
end

-- Devuelve true si la región ya estaba visible
function WGA.ShowRegion(id, key, st, data, now)
  local kind = data.regionType
  if not builders[kind] then kind = "icon" end
  regions[id] = regions[id] or {}
  local f = regions[id][key]
  local wasShown = f and f:IsShown() and not f.finishing
  if f and f.kind ~= kind then release(f); f = nil; wasShown = false end
  if not f then
    f = acquire(kind, id)
    regions[id][key] = f
    setup(f, id, key, data)
  end
  if f.finishing then f.finishing = nil; f.animPhase = nil end
  f.state = st
  local ch = st.changes
  if not f:IsShown() or not wasShown then
    applyPosition(f)
    f:Show()
    if not startAnim(f, "start") then startAnim(f, "main") end
  end
  -- contenido
  if kind == "icon" then
    setTexture(f.icon, ch and ch.icon and WGA.IconOf(ch.icon) or st.icon)
    local desat = data.desaturate
    if ch and ch.desaturate ~= nil then desat = ch.desaturate end
    if f.desat ~= desat then f.desat = desat; C.Desaturate(f.icon, desat) end
    local c = ch and ch.color or f.codeColor or data.color
    f.icon:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    local rem = remaining(st, now)
    if data.swipe and st.duration and st.duration > 0 and rem > 0 then
      local start = st.expires - st.duration
      if f.lastStart ~= start or f.lastDur ~= st.duration then
        f.cooldown:Show()
        f.cooldown:SetCooldown(start, st.duration)
        f.lastStart, f.lastDur = start, st.duration
      end
    elseif f.lastStart then
      C.ClearCooldown(f.cooldown)
      f.lastStart, f.lastDur = nil, nil
    end
    updateTexts(f, st, now, ch and ch.textColor)
  elseif kind == "bar" then
    if data.iconPos ~= "NONE" then setTexture(f.icon, ch and ch.icon and WGA.IconOf(ch.icon) or st.icon) end
    updateBar(f, st, now, data, ch)
    updateTexts(f, st, now, ch and ch.textColor)
  elseif kind == "text" then
    setText(f.label, WGA.FormatText(ch and ch.text or data.text, st, now, data))
    local size = ch and tonumber(ch.fontSize) or data.size
    if f.label.curSize ~= size then f.label.curSize = size; setFont(f.label, data.font, size, data.outline) end
    local c = ch and ch.textColor or ch and ch.color or f.codeColor or data.color
    f.label:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    local fixed = tonumber(data.fixedWidth) or 0
    local w = fixed > 0 and fixed or (f.label:GetStringWidth() or 0)
    if w > 0 then f:SetWidth(math.max(8, w)) end
    local h = (data.wordWrap and fixed > 0 and f.label.GetStringHeight) and f.label:GetStringHeight() or 0
    f:SetHeight(math.max(8, (data.size or 14) + 4, h))
  elseif kind == "texture" then
    local c = ch and ch.color or f.codeColor or data.color
    f.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    local desat = data.desaturate
    if ch and ch.desaturate ~= nil then desat = ch.desaturate end
    C.Desaturate(f.tex, desat)
  elseif kind == "progresstexture" then
    if data.showIcon then
      local ic = st.icon
      if not data.autoIcon and data.icon ~= "" then ic = tonumber(data.icon) and C.SpellIcon(tonumber(data.icon)) or data.icon end
      setTexture(f.icon, ic)
    end
    local inverse = (data.inverse and true or false) ~= (st.inverse and true or false)
    local p = progressOf(st, now, inverse, data)
    if data.smooth then
      local from = f.smoothP or p
      p = math.abs(p - from) < 0.004 and p or from + (p - from) * 0.4
      f.smoothP = p
    end
    local fc = ch and ch.barColor or ch and ch.color or f.codeColor or data.fgColor
    local bc = data.bgColor
    if f.cellCount and f.cellCount > 0 then
      local q = math.floor(p * 200 + 0.5)
      if f.lastP ~= q or ch ~= f.lastCh then
        f.lastP, f.lastCh = q, ch
        for i = 1, f.cellCount do
          local t = f.cells[i]
          if t.frac <= p then t:SetVertexColor(fc[1], fc[2], fc[3], fc[4] or 1)
          else t:SetVertexColor(bc[1], bc[2], bc[3], bc[4] or 1) end
        end
      end
    elseif f.segCount and f.segCount > 0 then
      local lit = math.floor(p * f.segCount + 0.5)
      if f.lastP ~= lit or ch ~= f.lastCh then
        f.lastP, f.lastCh = lit, ch
        for i = 1, f.segCount do
          local cc = i <= lit and fc or bc
          f.segs[i]:SetVertexColor(cc[1], cc[2], cc[3], cc[4] or 1)
        end
      end
    elseif f.lastP ~= p then
      f.lastP = p
      local o = data.orientation
      f.fgTex:SetVertexColor(fc[1], fc[2], fc[3], fc[4] or 1)
      f.fgTex:ClearAllPoints()
      if p <= 0.001 then f.fgTex:Hide() else
        f.fgTex:Show()
        local W, H = data.width, data.height
        if o == "VERTICAL" then
          f.fgTex:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT"); f.fgTex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT")
          f.fgTex:SetHeight(H * p); f.fgTex:SetTexCoord(0, 1, 1 - p, 1)
        elseif o == "VERTICAL_INVERSE" then
          f.fgTex:SetPoint("TOPLEFT", f, "TOPLEFT"); f.fgTex:SetPoint("TOPRIGHT", f, "TOPRIGHT")
          f.fgTex:SetHeight(H * p); f.fgTex:SetTexCoord(0, 1, 0, p)
        elseif o == "HORIZONTAL_INVERSE" then
          f.fgTex:SetPoint("TOPRIGHT", f, "TOPRIGHT"); f.fgTex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT")
          f.fgTex:SetWidth(W * p); f.fgTex:SetTexCoord(1 - p, 1, 0, 1)
        else
          f.fgTex:SetPoint("TOPLEFT", f, "TOPLEFT"); f.fgTex:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT")
          f.fgTex:SetWidth(W * p); f.fgTex:SetTexCoord(0, p, 0, 1)
        end
      end
    end
    updateTexts(f, st, now, ch and ch.textColor)
  elseif kind == "model" then
    if data.useUnit and f.model and f.modelUnitGUID ~= UnitGUID(data.unit or "target") then
      f.modelUnitGUID = UnitGUID(data.unit or "target")
      pcall(f.model.SetUnit, f.model, data.unit or "target")
    end
    updateTexts(f, st, now, ch and ch.textColor)
  elseif kind == "empty" then
    updateTexts(f, st, now, ch and ch.textColor)
  elseif kind == "stopmotion" then
    local rows, cols = math.max(1, tonumber(data.rows) or 1), math.max(1, tonumber(data.columns) or 1)
    local frames = math.max(1, math.min(rows * cols, tonumber(data.frames) or 1))
    local k
    if data.mode == "progress" then
      k = math.floor(progressOf(st, now, not st.inverse, data) * (frames - 1) + 0.5)
    elseif data.mode == "once" then
      k = math.min(frames - 1, math.floor((now - (f.smStart or now)) * (tonumber(data.fps) or 15)))
    else
      k = math.floor((now - (f.smStart or now)) * (tonumber(data.fps) or 15)) % frames
    end
    if k ~= f.smFrame then
      f.smFrame = k
      local r, cidx = math.floor(k / cols), k % cols
      f.tex:SetTexCoord(cidx / cols, (cidx + 1) / cols, r / rows, (r + 1) / rows)
    end
    local c = ch and ch.color or f.codeColor or data.color
    f.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    updateTexts(f, st, now, ch and ch.textColor)
  end
  if WGA.UpdateSubs then WGA.UpdateSubs(f, st, now, data, ch) end
  -- cambios de tamaño y posición por condiciones
  local dx, dy = ch and tonumber(ch.xOffset) or 0, ch and tonumber(ch.yOffset) or 0
  if dx ~= (f.condDX or 0) or dy ~= (f.condDY or 0) then f.condDX, f.condDY = dx, dy; applyPosition(f) end
  if kind ~= "text" then
    local w, h = ch and tonumber(ch.width) or data.width, ch and tonumber(ch.height) or data.height
    if f.curW ~= w or f.curH ~= h then f.curW, f.curH = w, h; f:SetWidth(math.max(1, w)); f:SetHeight(math.max(1, h)) end
  end
  local cs = ch and tonumber(ch.scale)
  if (cs or 1) ~= (f.condScale or 1) then f.condScale = cs; f:SetScale(f.baseScale * (cs or 1) * (f.animScale or 1)) end
  -- brillo y borde
  local glowOn = data.glow.enabled
  if ch and ch.glow ~= nil then glowOn = ch.glow end
  local gc = ch and ch.glowColor
  if glowOn ~= f.glowOn or (glowOn and f.glowColor ~= gc) then
    setGlow(f, glowOn, data.glow, gc)
    f.glowColor = gc
  end
  if ch and (ch.borderColor or ch.borderVisible ~= nil) then
    local b = data.border
    local on = b.enabled
    if ch.borderVisible ~= nil then on = ch.borderVisible end
    applyBorder(f, { enabled = on, style = b.style, size = b.size, inset = b.inset, color = b.color }, ch.borderColor); f.borderOverridden = true
  elseif f.borderOverridden then applyBorder(f, data.border); f.borderOverridden = nil end
  f.condAlpha = ch and tonumber(ch.alpha) or 1
  f:SetAlpha(f.baseAlpha * f.condAlpha * (f.animAlpha or 1))
  return wasShown and true or false
end

-- La región que ve el código de un aura; existe aunque todavía no se muestre
function WGA.RegionForCode(id)
  local data = WGA.GetData(id)
  if not data or WGA.IsGroup(data) then return groupFrames[id] end
  local list = regions[id]
  local f = list and (list[""] or select(2, next(list))) or kept[id]
  if not f then
    f = acquire(builders[data.regionType] and data.regionType or "icon")
    setup(f, id, "", data)
    f:Hide()
    kept[id] = f
  end
  f.touched, f.id = id, id
  return f
end

function WGA.HideRegion(id, key)
  local list = regions[id]
  local f = list and list[key]
  if not f then return end
  if f.finishing then return end
  if f:IsShown() and startAnim(f, "finish") then
    f.finishing = true
    return
  end
  list[key] = nil
  release(f)
end

---------------------------------------------------------------------------
-- Animaciones por cuadro
---------------------------------------------------------------------------
local DIRS = { up = { 0, 1 }, down = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }

local EASE = {
  linear = function(p) return p end,
  ["in"] = function(p) return p * p end,
  out = function(p) return 1 - (1 - p) * (1 - p) end,
  inout = function(p) if p < 0.5 then return 2 * p * p end return 1 - 2 * (1 - p) * (1 - p) end,
  back = function(p) local c = 1.70158; return 1 + (c + 1) * (p - 1) ^ 3 + c * (p - 1) ^ 2 end,
  elastic = function(p) if p == 0 or p == 1 then return p end return 2 ^ (-10 * p) * math.sin((p * 10 - 0.75) * (2 * math.pi) / 3) + 1 end,
}
WGA.Easing = EASE
-- Animación por propiedad: cada una con su función (opacidad, movimiento, escala, giro, color)
function WGA.AnimProps(f, a, p, phase)
  local function run(code, key, ...)
    if not code or code == "" then return nil end
    local fn = WGA.Compile(code, f.auraId, "anim_" .. phase .. "_" .. key)
    if not fn then return nil end
    local res = { pcall(fn, p, f.state, ...) }
    if not res[1] then WGA.ReportError(f.auraId, "anim_" .. phase .. "_" .. key, res[2]); return nil end
    return unpack(res, 2)
  end
  local alpha = tonumber((run(a.alphaCode, "alpha"))) or 1
  local x, y = run(a.translateCode, "translate")
  local sc = tonumber((run(a.scaleCode, "scale"))) or 1
  local rot = tonumber((run(a.rotateCode, "rotate"))) or 0
  local r, g, b, ca = run(a.colorCode, "color")
  if r then
    local tex = f.icon or f.tex or f.fill
    if tex then tex:SetVertexColor(tonumber(r) or 1, tonumber(g) or 1, tonumber(b) or 1, tonumber(ca) or 1) end
    f.animColored = true
  end
  return alpha, sc, tonumber(x) or 0, tonumber(y) or 0, rot
end
local function animStep(f, elapsed)
  local phase = f.animPhase
  if not phase then return false end
  local a = f.data.animation[phase]
  f.animT = f.animT + elapsed
  local dur = math.max(0.05, tonumber(a.duration) or 0.3)
  if a.relative and f.state and (f.state.duration or 0) > 0 then
    -- duración como porcentaje de la duración del aura (1 = toda)
    dur = math.max(0.05, f.state.duration * (tonumber(a.duration) or 1))
  end
  local t = f.animT
  local rawP = math.min(1, t / dur)
  local p = (EASE[a.easing or "linear"] or EASE.linear)(rawP)
  local alpha, scale, dx, dy, rot = 1, 1, 0, 0, 0
  local dist = tonumber(a.distance) or 30
  local d = DIRS[a.dir or "up"] or DIRS.up
  local kind = a.type
  if phase == "start" or phase == "finish" then
    local k = (phase == "start") and (1 - p) or p  -- 1 = fuera, 0 = en su sitio
    if kind == "fade" then alpha = 1 - k
    elseif kind == "zoom" then scale = 1 - 0.7 * k; alpha = 1 - k
    elseif kind == "slide" then dx, dy = -d[1] * dist * k, -d[2] * dist * k; alpha = 1 - k
      if phase == "finish" then dx, dy = d[1] * dist * k, d[2] * dist * k end
    elseif kind == "bounce" then dy = math.abs(math.cos(p * math.pi * 2.5)) * dist * k
    elseif kind == "pulse" then scale = 1 + 0.25 * math.sin(p * math.pi)
    elseif kind == "flash" then alpha = (math.floor(p * 6) % 2 == 0) and 1 or 0.3
    elseif kind == "shake" then dx = math.sin(t * 50) * 4 * (1 - p)
    elseif kind == "spin" then rot = 360 * p
    elseif kind == "props" then
      alpha, scale, dx, dy, rot = WGA.AnimProps(f, a, p, phase)
    elseif kind == "custom" then
      local fn = WGA.Compile(a.code, f.auraId, "anim_" .. phase)
      if fn then
        local ok, ra, rs, rx, ry, rr = pcall(fn, p, f.state, phase)
        if ok then alpha, scale, dx, dy, rot = tonumber(ra) or 1, tonumber(rs) or 1, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rr) or 0
        else WGA.ReportError(f.auraId, "anim_" .. phase, ra) end
      end
    end
    if rawP >= 1 then
      if phase == "start" then
        f.animPhase = nil
        if not startAnim(f, "main") then f.animDX, f.animDY, f.animScale, f.animAlpha, f.animRot = 0, 0, 1, 1, 0 end
        return true
      else
        f.animPhase = nil
        f.animDX, f.animDY, f.animScale, f.animAlpha, f.animRot = 0, 0, 1, 1, 0
        local list = regions[f.auraId]
        if list and list[f.cloneKey] == f then list[f.cloneKey] = nil end
        release(f)
        return false
      end
    end
  else -- bucle principal
    local cyc = (t % dur) / dur
    if kind == "pulse" then scale = 1 + 0.12 * math.sin(cyc * math.pi * 2)
    elseif kind == "flash" then alpha = 0.35 + 0.65 * math.abs(math.cos(cyc * math.pi))
    elseif kind == "bounce" then dy = math.abs(math.sin(cyc * math.pi)) * dist
    elseif kind == "shake" then dx = math.sin(t * 40) * math.max(1, dist / 3)
    elseif kind == "fade" then alpha = 0.5 + 0.5 * math.cos(cyc * math.pi * 2)
    elseif kind == "zoom" then scale = 1 + 0.2 * math.abs(math.sin(cyc * math.pi))
    elseif kind == "slide" then dx, dy = d[1] * dist * math.sin(cyc * math.pi * 2), d[2] * dist * math.sin(cyc * math.pi * 2)
    elseif kind == "spin" then rot = 360 * cyc
    elseif kind == "props" then
      alpha, scale, dx, dy, rot = WGA.AnimProps(f, a, (EASE[a.easing or "linear"] or EASE.linear)(cyc), "main")
    elseif kind == "custom" then
      local fn = WGA.Compile(a.code, f.auraId, "anim_main")
      if fn then
        local ok, ra, rs, rx, ry, rr = pcall(fn, (EASE[a.easing or "linear"] or EASE.linear)(cyc), f.state, "main")
        if ok then alpha, scale, dx, dy, rot = tonumber(ra) or 1, tonumber(rs) or 1, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rr) or 0
        else WGA.ReportError(f.auraId, "anim_main", ra) end
      end
    end
  end
  f.animAlpha, f.animScale, f.animDX, f.animDY, f.animRot = alpha, scale, dx, dy, rot
  f:SetScale(f.baseScale * scale * (f.condScale or 1))
  applyPosition(f)
  f:SetAlpha(f.baseAlpha * (f.condAlpha or 1) * alpha)
  if rot ~= 0 or f.rotated then
    local tex = f.kind == "icon" and f.icon or f.kind == "texture" and f.tex
    if tex then
      if f.kind == "icon" then
        local z = tonumber(f.data.zoom) or 0.07
        C.SetTexRotation(tex, rot, false, z)
      else
        C.SetTexRotation(tex, (f.data.rotation or 0) + rot, f.data.mirror)
      end
      f.rotated = rot ~= 0
    end
  end
  return true
end

function WGA.Animate(elapsed)
  for f in pairs(animated) do
    local keep = false
    if f.animPhase then keep = animStep(f, elapsed) or keep end
    if f.glowOn then animateGlow(f, elapsed); keep = true end
    if not keep and not f.animPhase then animated[f] = nil end
  end
end

---------------------------------------------------------------------------
-- Grupos (se pueden anidar: grupos y grupos dinámicos dentro de grupos)
---------------------------------------------------------------------------
local function groupFrame(id, data, editable)
  local g = groupFrames[id]
  if not g then
    g = CreateFrame("Frame", nil, UIParent)
    g:SetWidth(1); g:SetHeight(1)
    g:SetMovable(true)
    g:SetClampedToScreen(true)
    g:RegisterForDrag("LeftButton")
    g.isGroupFrame = true
    g:SetScript("OnDragStart", function(self)
      if self.draggable then
        self.isMoving = true
        self:StartMoving()
      end
    end)
    g:SetScript("OnDragStop", onDragStop)
    g:SetScript("OnMouseUp", onMouseUp)
    local h = g:CreateTexture(nil, "OVERLAY")
    h:SetPoint("CENTER", g, "CENTER", 0, 0)
    h:SetWidth(18); h:SetHeight(18)
    C.SetColorTexture(h, 1, 0.6, 0.1, 0.6)
    g.handle = h
    local label = g:CreateFontString(nil, "OVERLAY")
    label:SetFont("Fonts\\ARIALN.TTF", 11, "OUTLINE")
    label:SetPoint("BOTTOM", h, "TOP", 0, 2)
    g.label = label
    groupFrames[id] = g
  end
  g.auraId = id
  if editable then
    g:SetWidth(18); g:SetHeight(18)
    g.handle:Show(); g.label:SetText(id); g.label:Show()
  else
    g:SetWidth(1); g:SetHeight(1)
    g.handle:Hide(); g.label:Hide()
  end
  g:EnableMouse(editable and true or false)
  g:Show()
  return g
end
WGA.GroupFrame = function(id) return groupFrames[id] end

local function sortedKeys(list)
  local keys = {}
  for k in pairs(list) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end

-- caja de una pieza colocada con (punto, x, y) y tamaño w x h, relativa al centro del padre
local function boxOf(point, x, y, w, h)
  local hx, hy = pointFactors(point)
  local left, bottom = x - hx * w, y - hy * h
  return left, bottom, left + w, bottom + h
end

local function grow(b, l, bo, r, t)
  if not b.l then b.l, b.b, b.r, b.t = l, bo, r, t return end
  if l < b.l then b.l = l end
  if bo < b.b then b.b = bo end
  if r > b.r then b.r = r end
  if t > b.t then b.t = t end
end

local function remainingOf(el, now)
  if el.isGroup then return el.minRemaining or math.huge end
  local st = el.frame.state
  if not st or not st.expires or st.expires <= 0 then return math.huge end
  return st.expires - now
end

-- Coloca una pieza: región o grupo hijo. (point, x, y) relativo al centro de "origin".
local currentGroupId
local unitStacks = setmetatable({}, { __mode = "k" })
local animK = 1 -- fracción del camino que avanza una pieza animada en esta pasada
local function placeElement(el, origin, point, x, y, animate)
  if animate and not el.isGroup then
    local f = el.frame
    if f.slideX and f.slideOrigin == origin and f.slidePoint == point then
      x = f.slideX + (x - f.slideX) * animK
      y = f.slideY + (y - f.slideY) * animK
    end
    f.slideX, f.slideY, f.slideOrigin, f.slidePoint = x, y, origin, point
  end
  if el.isGroup then
    local left, bottom = boxOf(point, x, y, el.w, el.h)
    local g = el.groupFrame
    g:ClearAllPoints()
    g:SetPoint("CENTER", origin, "CENTER", left - el.box.l, bottom - el.box.b)
  else
    local f = el.frame
    f.anchor = { point, origin, "CENTER", x / f.baseScale, y / f.baseScale }
    applyPosition(f)
  end
end

-- Ordena piezas en fila, columna o cuadrícula (grupo dinámico o clones)
local function placeSequence(els, cfg, origin, bounds, baseX, baseY)
  local animate = cfg.animate
  if unitStacks[cfg] then C.wipe(unitStacks[cfg]) end
  local growDir, spacing, limit, align, cols = cfg.grow, tonumber(cfg.spacing) or 2, tonumber(cfg.limit) or 0, cfg.align or "CENTER", math.max(1, tonumber(cfg.columns) or 4)
  baseX, baseY = baseX or 0, baseY or 0
  local n = #els
  if limit > 0 and n > limit then
    for i = limit + 1, n do
      if els[i].isGroup then els[i].groupFrame:Hide() else els[i].frame:Hide() end
    end
    n = limit
  end
  local horizontal = growDir == "RIGHT" or growDir == "LEFT" or growDir == "HCENTER"
  local total = 0
  for i = 1, n do total = total + (horizontal and els[i].w or els[i].h) end
  total = total + spacing * math.max(0, n - 1)
  local cursor = 0
  for i = 1, n do
    local el = els[i]
    if el.isGroup then el.groupFrame:Show() else el.frame:Show() end
    local w, h = el.w, el.h
    local point, x, y
    if growDir == "RIGHT" then point, x, y = (align == "LEFT" and "TOPLEFT") or (align == "RIGHT" and "BOTTOMLEFT") or "LEFT", cursor, 0; cursor = cursor + w + spacing
    elseif growDir == "LEFT" then point, x, y = (align == "LEFT" and "TOPRIGHT") or (align == "RIGHT" and "BOTTOMRIGHT") or "RIGHT", -cursor, 0; cursor = cursor + w + spacing
    elseif growDir == "UP" then point, x, y = (align == "LEFT" and "BOTTOMLEFT") or (align == "RIGHT" and "BOTTOMRIGHT") or "BOTTOM", 0, cursor; cursor = cursor + h + spacing
    elseif growDir == "HCENTER" then point, x, y = "LEFT", -total / 2 + cursor, 0; cursor = cursor + w + spacing
    elseif growDir == "VCENTER" then point, x, y = "TOP", 0, total / 2 - cursor; cursor = cursor + h + spacing
    elseif growDir == "GRID" then
      -- gridType: primera letra hacia dónde avanza la línea, segunda hacia dónde van las líneas
      local gt = cfg.gridType or "RD"
      local rowGap = (tonumber(cfg.rowSpacing) or -1) >= 0 and cfg.rowSpacing or spacing
      local k1, k2 = (i - 1) % cols, math.floor((i - 1) / cols)
      local a, b = string.sub(gt, 1, 1), string.sub(gt, 2, 2)
      if a == "H" or b == "H" or a == "V" or b == "V" then
        -- líneas centradas
        local inLine = math.min(cols, n - k2 * cols)
        local off = k1 - (inLine - 1) / 2
        if a == "H" then point, x, y = "CENTER", off * (w + spacing), (b == "U" and 1 or -1) * k2 * (h + rowGap)
        else point, x, y = "CENTER", (b == "L" and -1 or 1) * k2 * (w + rowGap), -off * (h + spacing) end
      else
        local horizontalLine = a == "R" or a == "L"
        local cx, cy = horizontalLine and k1 or k2, horizontalLine and k2 or k1
        local dirX = (a == "L" or b == "L") and -1 or 1
        local dirY = (a == "U" or b == "U") and 1 or -1
        local gx, gy = horizontalLine and spacing or rowGap, horizontalLine and rowGap or spacing
        point = (dirY == 1 and "BOTTOM" or "TOP") .. (dirX == 1 and "LEFT" or "RIGHT")
        x, y = dirX * cx * (w + gx), dirY * cy * (h + gy)
      end
    elseif growDir == "CIRCLE" then
      local r = tonumber(cfg.radius) or 60
      if cfg.circleBy == "spacing" then r = math.max(1, n * (math.max(w, h) + spacing) / (2 * math.pi)) end
      local step = (tonumber(cfg.arc) or 360) / ((tonumber(cfg.arc) or 360) >= 360 and n or math.max(1, n - 1))
      local a = math.rad((tonumber(cfg.startAngle) or 90) - (i - 1) * step * (cfg.clockwise == false and -1 or 1))
      point, x, y = "CENTER", math.cos(a) * r, math.sin(a) * r
    elseif growDir == "UNITFRAME" then
      local st = el.frame and el.frame.state
      local unit = st and st.unit
      local target
      if unit then if cfg.unitTarget == "nameplate" then target = nameplateFor(unit) else target = WGA.FrameForUnit(unit) end end
      local stack = unitStacks[cfg] or {}
      unitStacks[cfg] = stack
      local n2 = stack[unit or ""] or 0
      stack[unit or ""] = n2 + 1
      local step = n2 * (w + spacing)
      local dir = cfg.unitGrow or "RIGHT"
      local ox = (dir == "RIGHT" and step) or (dir == "LEFT" and -step) or 0
      local oy = (dir == "UP" and step) or (dir == "DOWN" and -step) or 0
      if target and not el.isGroup then
        local f = el.frame
        f.anchor = { cfg.unitPoint or "CENTER", target, cfg.unitPoint or "CENTER", (tonumber(cfg.unitX) or 0) + ox, (tonumber(cfg.unitY) or 0) + oy }
        applyPosition(f)
        f:Show()
      elseif not el.isGroup then
        el.frame.anchor = { "CENTER", UIParent, "BOTTOMLEFT", -20000, -20000 }
        applyPosition(el.frame)
      end
      point, x, y = nil, 0, 0
    elseif growDir == "CUSTOM" then
      local fn = WGA.Compile(cfg.growCode, currentGroupId or "?", "grow")
      local ok, cx, cy = false, 0, 0
      if fn then ok, cx, cy = pcall(fn, i, n, w, h, el.state or (el.frame and el.frame.state)) end
      if not ok and cx then WGA.ReportError(currentGroupId or "?", "grow", cx); cx = 0 end
      point, x, y = "CENTER", tonumber(cx) or 0, tonumber(cy) or 0
    else point, x, y = (align == "LEFT" and "TOPLEFT") or (align == "RIGHT" and "TOPRIGHT") or "TOP", 0, -cursor; cursor = cursor + h + spacing end
    local stagger = tonumber(cfg.stagger) or 0
    if point and stagger ~= 0 and growDir ~= "GRID" and growDir ~= "CIRCLE" and growDir ~= "CUSTOM" then
      if horizontal then y = y + (i - 1) * stagger else x = x + (i - 1) * stagger end
    end
    if point then
      x, y = x + baseX, y + baseY
      placeElement(el, origin, point, x, y, animate)
      if bounds then grow(bounds, boxOf(point, x, y, w, h)) end
    end
  end
end

local function regionElements(id, out)
  local list = regions[id]
  if not list then return out end
  for _, key in ipairs(sortedKeys(list)) do
    local f = list[key]
    out[#out + 1] = { frame = f, w = f:GetWidth() * f.baseScale, h = f:GetHeight() * f.baseScale }
  end
  return out
end

local layoutGroup
-- Coloca las regiones de un aura (y sus clones) dentro de un grupo estático o en la pantalla
local OFFSCREEN = -20000
local function placeAuraStatic(id, data, origin, bounds)
  local els = regionElements(id, {})
  if #els == 0 then return end
  local kind = (origin == UIParent) and (data.anchorTo or "screen") or "screen"
  if kind == "cursor" then
    local cx, cy = GetCursorPosition()
    local sc = UIParent:GetEffectiveScale()
    for i, el in ipairs(els) do
      local f = el.frame
      f.anchor = { data.point, UIParent, "BOTTOMLEFT", (cx / sc + data.x) / f.baseScale + (i - 1) * (el.w + (data.clones.spacing or 2)), (cy / sc + data.y) / f.baseScale }
      applyPosition(f)
    end
    return
  elseif kind == "nameplate" or (kind == "unitframe" and (#els > 1 or data.anchorUnit == "state")) then
    -- una copia por unidad, cada una sobre su placa o su marco
    for _, el in ipairs(els) do
      local f = el.frame
      local unit = f.state and f.state.unit or (data.anchorUnit ~= "state" and data.anchorUnit) or "target"
      local target = WGA.ResolveAnchor(data, unit, id)
      if target then
        f.anchor = { data.point, target, data.anchorPoint, data.x, data.y }
      else
        f.anchor = { "CENTER", UIParent, "BOTTOMLEFT", OFFSCREEN, OFFSCREEN }
      end
      applyPosition(f)
    end
    return
  elseif kind ~= "screen" then
    origin = WGA.ResolveAnchor(data, nil, id) or UIParent
  end
  if #els == 1 then
    local f = els[1].frame
    if not f.anchor or f.anchor[2] ~= origin or f.anchor[4] ~= data.x or f.anchor[5] ~= data.y or f.anchor[1] ~= data.point then
      f.anchor = { data.point, origin, (origin == UIParent or not data.parent) and data.anchorPoint or "CENTER", data.x, data.y }
      applyPosition(f)
    end
    if bounds then grow(bounds, boxOf(data.point, data.x * f.baseScale, data.y * f.baseScale, els[1].w, els[1].h)) end
  else
    -- clones: en fila desde la posición del aura
    local first = els[1]
    local hx, hy = pointFactors(data.point)
    local cfg = data.clones
    local bx = data.x + (0.5 - hx) * first.w
    local by = data.y + (0.5 - hy) * first.h
    local adj = { grow = cfg.grow, spacing = cfg.spacing, limit = cfg.limit, align = "CENTER" }
    -- se alinea el primer clon con la posición guardada
    if adj.grow == "RIGHT" then bx = bx - first.w / 2 elseif adj.grow == "LEFT" then bx = bx + first.w / 2
    elseif adj.grow == "UP" then by = by - first.h / 2 elseif adj.grow == "DOWN" then by = by + first.h / 2 end
    placeSequence(els, adj, origin, bounds, bx, by)
  end
end

-- Devuelve la pieza que representa a un grupo (con su caja) tras colocar su contenido
layoutGroup = function(id, data, now, editable, depth)
  local g = groupFrame(id, data, editable)
  local parentData = data.parent and WGA.db.auras[data.parent]
  g.draggable = editable and WGA.Previewed(id) and not (parentData and parentData.regionType == "dynamicgroup")
  local bounds = {}
  local minRem = math.huge
  if data.regionType == "group" then
    for _, cid in ipairs(data.controlledChildren) do
      local cd = WGA.db.auras[cid]
      if cd then
        if WGA.IsGroup(cd) and depth < 20 then
          local el = layoutGroup(cid, cd, now, editable, depth + 1)
          if el then
            if el.box.l then
              -- un grupo hijo se coloca con su propio desplazamiento dentro del grupo estático
              el.groupFrame:ClearAllPoints()
              el.groupFrame:SetPoint("CENTER", g, "CENTER", cd.x, cd.y)
              grow(bounds, cd.x + el.box.l, cd.y + el.box.b, cd.x + el.box.r, cd.y + el.box.t)
              if el.minRemaining < minRem then minRem = el.minRemaining end
            else
              el.groupFrame:ClearAllPoints()
              el.groupFrame:SetPoint("CENTER", g, "CENTER", cd.x, cd.y)
            end
          end
        else
          placeAuraStatic(cid, cd, g, bounds)
          for _, el in ipairs(regionElements(cid, {})) do
            local r = remainingOf(el, now)
            if r < minRem then minRem = r end
          end
        end
      end
    end
  else
    local els = {}
    for _, cid in ipairs(data.controlledChildren) do
      local cd = WGA.db.auras[cid]
      if cd then
        if WGA.IsGroup(cd) and depth < 20 then
          local el = layoutGroup(cid, cd, now, editable, depth + 1)
          if el and el.box.l then els[#els + 1] = el end
        else
          regionElements(cid, els)
        end
      end
    end
    if data.sort == "ascending" then table.sort(els, function(a, b) return remainingOf(a, now) < remainingOf(b, now) end)
    elseif data.sort == "descending" then table.sort(els, function(a, b) return remainingOf(a, now) > remainingOf(b, now) end)
    elseif data.sort == "hybrid" then
      local rank = {}
      for k, hid in ipairs(C.split(data.hybridList or "", ",")) do rank[C.trim(hid)] = k end
      local function key(el) return el.frame and el.frame.auraId end
      table.sort(els, function(a, b)
        local ra, rb = rank[key(a) or ""], rank[key(b) or ""]
        if ra and rb then return ra < rb end
        if ra or rb then
          if data.hybridFirst ~= false then return ra ~= nil end
          return rb ~= nil
        end
        if data.hybridDescending then return remainingOf(a, now) > remainingOf(b, now) end
        return remainingOf(a, now) < remainingOf(b, now)
      end)
    elseif data.sort == "name" then table.sort(els, function(a, b)
      local sa, sb = a.frame and a.frame.state, b.frame and b.frame.state
      return tostring(sa and sa.name or "") < tostring(sb and sb.name or "") end)
    elseif data.sort == "custom" then
      local fn = WGA.Compile(data.sortCode, id, "sort")
      if fn then
        local function info(el)
          local st = el.frame and el.frame.state or {}
          return { name = st.name, stacks = st.stacks, remaining = remainingOf(el, now), unit = st.unit, id = el.frame and el.frame.auraId, state = st }
        end
        local ok, err = pcall(table.sort, els, function(a, b) return fn(info(a), info(b)) and true or false end)
        if not ok then WGA.ReportError(id, "sort", err) end
      end
    end
    currentGroupId = id
    for _, el in ipairs(els) do
      local r = remainingOf(el, now)
      if r < minRem then minRem = r end
    end
    placeSequence(els, data, g, bounds)
  end
  local pn = data.panel
  if pn and pn.enabled and bounds.l then
    local bg = g.panel
    if not bg then
      bg = CreateFrame("Frame", nil, g)
      bg.tex = bg:CreateTexture(nil, "BACKGROUND"); bg.tex:SetAllPoints(bg)
      g.panel = bg
    end
    bg:SetFrameStrata("BACKGROUND")
    local pad = tonumber(pn.pad) or 0
    bg:ClearAllPoints()
    bg:SetPoint("BOTTOMLEFT", g, "CENTER", bounds.l - pad, bounds.b - pad)
    bg:SetPoint("TOPRIGHT", g, "CENTER", bounds.r + pad, bounds.t + pad)
    local key = table.concat({ pn.style, pn.size, table.concat(pn.color, ","), table.concat(pn.borderColor, ",") }, "/")
    if bg.key ~= key then
      bg.key = key
      C.SetColorTexture(bg.tex, pn.color[1], pn.color[2], pn.color[3], pn.color[4] or 1)
      applyBorder(bg, { enabled = (tonumber(pn.size) or 0) > 0, style = pn.style, size = pn.size, color = pn.borderColor })
    end
    bg:Show()
  elseif g.panel then g.panel:Hide() end
  local el = { isGroup = true, groupFrame = g, box = bounds, minRemaining = minRem }
  if bounds.l then el.w, el.h = bounds.r - bounds.l, bounds.t - bounds.b end
  return el
end

local lastLayout
function WGA.LayoutGroups(now)
  local db = WGA.db
  local dt = lastLayout and (now - lastLayout) or 1
  lastLayout = now
  animK = math.max(0.05, math.min(1, dt * 12))
  for _, id in ipairs(db.order) do
    local data = db.auras[id]
    if data and WGA.IsGroup(data) then
      local editable = WGA.Previewed(id) or (WGA.previewId ~= nil and WGA.IsDescendant(WGA.previewId, id))
      layoutGroup(id, data, now, editable, 0)
      local g = groupFrames[id]
      g:ClearAllPoints()
      g:SetScale(math.max(0.1, tonumber(data.scale) or 1))
      local target = WGA.ResolveAnchor(data, nil, id) or UIParent
      g:SetPoint(data.point, target, data.anchorPoint, data.x, data.y)
    elseif data then
      local list = regions[id]
      if list and next(list) and (next(list, (next(list))) or (data.anchorTo and data.anchorTo ~= "screen")) then
        placeAuraStatic(id, data, UIParent, nil)
      end
    end
  end
end

function WGA.TestAnimation(id)
  local list = regions[id]
  if not list then return end
  for _, f in pairs(list) do
    if not startAnim(f, "start") then startAnim(f, "main") end
  end
end
