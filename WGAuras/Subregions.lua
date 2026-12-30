-- WarGames Auras - elementos extra dentro de un aura: brillos, bordes, marcas,
-- texturas y modelos (además de los textos). Cada uno tiene su propia
-- configuración y las condiciones pueden cambiarlo ("sub:N:propiedad").
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

WGA.subDefaults = {
  glow = { type = "glow", enabled = true, glowType = "pixel", color = { 1, 0.85, 0.25, 1 }, lines = 8, speed = 0.3, thickness = 2 },
  border = { type = "border", enabled = true, style = "solid", size = 2, color = { 1, 1, 1, 1 }, inset = 0 },
  tick = { type = "tick", enabled = true, position = 50, percent = true, color = { 1, 1, 1, 0.9 }, width = 2, length = 100, vertical = false },
  texture = { type = "texture", enabled = true, texture = "Interface\\Cooldown\\star4", color = { 1, 1, 1, 1 }, blend = "ADD",
    width = 64, height = 64, point = "CENTER", x = 0, y = 0, rotation = 0, layer = "OVERLAY" },
  model = { type = "model", enabled = true, model = "Spells\\Holy_Precast_Uber_Hand.m2", width = 64, height = 64, point = "CENTER",
    x = 0, y = 0, facing = 0, modelScale = 1 },
  background = { type = "background", enabled = true, color = { 0, 0, 0, 0.5 }, inset = 0 },
  stopmotion = { type = "stopmotion", enabled = true, texture = "Interface\\Cooldown\\star4", rows = 1, columns = 1, frames = 1, fps = 15,
    mode = "loop", color = { 1, 1, 1, 1 }, blend = "ADD", width = 64, height = 64, point = "CENTER", x = 0, y = 0 },
  linear = { type = "linear", enabled = true, texture = "Interface\\Buttons\\WHITE8X8", color = { 1, 0.8, 0.1, 0.8 }, orientation = "HORIZONTAL",
    inverse = false, inset = 0 },
  circular = { type = "circular", enabled = true, color = { 1, 0.8, 0.1, 1 }, bgColor = { 0, 0, 0, 0.4 }, segments = 24, size = 6,
    inverse = false, clockwise = true, startAngle = 90, scale = 1 },
}
WGA.subNames = { glow = L["Brillo"], border = L["Borde"], tick = L["Marca"], texture = L["Textura"], model = L["Modelo 3D"], background = L["Fondo"],
  stopmotion = L["Animación por cuadros"], linear = L["Barra de progreso"], circular = L["Anillo de progreso"] }

function WGA.NewSub(kind)
  local d = WGA.subDefaults[kind]
  return d and WGA.CopyTable(d) or nil
end

local function holder(f, i, kind)
  f.subFrames = f.subFrames or {}
  local h = f.subFrames[i]
  if h and h.kind ~= kind then h:Hide(); h = nil end
  if not h then
    if kind == "model" then
      local ok, m = pcall(CreateFrame, "PlayerModel", nil, f)
      h = ok and m or CreateFrame("Frame", nil, f)
    else
      h = CreateFrame("Frame", nil, f)
    end
    h.kind = kind
    f.subFrames[i] = h
  end
  return h
end

function WGA.HideSubs(f)
  for _, h in ipairs(f.subFrames or {}) do
    if h.kind == "glow" then WGA.GlowOn(h, false) end
    h:Hide()
  end
end

function WGA.SetupSubs(f, data)
  local subs = data.subs or {}
  WGA.HideSubs(f)
  for i, sd in ipairs(subs) do
    local h = holder(f, i, sd.type)
    h:ClearAllPoints()
    h.cfg = sd
    if sd.type == "glow" or sd.type == "border" then
      h:SetAllPoints(f)
      h:SetFrameLevel(f:GetFrameLevel() + 3)
      if sd.type == "border" then WGA.ApplyBorder(h, { enabled = true, style = sd.style, size = sd.size, color = sd.color, inset = sd.inset }) end
    elseif sd.type == "background" then
      h:SetPoint("TOPLEFT", f, "TOPLEFT", -(sd.inset or 0), sd.inset or 0)
      h:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", sd.inset or 0, -(sd.inset or 0))
      h:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
      h.tex = h.tex or h:CreateTexture(nil, "BACKGROUND")
      h.tex:SetAllPoints(h)
      local c = sd.color
      C.SetColorTexture(h.tex, c[1], c[2], c[3], c[4] or 1)
    elseif sd.type == "tick" then
      h:SetAllPoints(f)
      h:SetFrameLevel(f:GetFrameLevel() + 2)
      h.tex = h.tex or h:CreateTexture(nil, "OVERLAY")
    elseif sd.type == "texture" then
      h:SetWidth(math.max(1, sd.width)); h:SetHeight(math.max(1, sd.height))
      h:SetPoint(sd.point or "CENTER", f, sd.point or "CENTER", sd.x or 0, sd.y or 0)
      h:SetFrameLevel(f:GetFrameLevel() + 2)
      h.tex = h.tex or h:CreateTexture(nil, "OVERLAY")
      h.tex:SetAllPoints(h)
      h.tex:SetTexture(sd.texture)
      pcall(h.tex.SetBlendMode, h.tex, sd.blend or "BLEND")
      C.SetTexRotation(h.tex, sd.rotation or 0)
    elseif sd.type == "stopmotion" then
      h:SetWidth(math.max(1, sd.width)); h:SetHeight(math.max(1, sd.height))
      h:SetPoint(sd.point or "CENTER", f, sd.point or "CENTER", sd.x or 0, sd.y or 0)
      h:SetFrameLevel(f:GetFrameLevel() + 2)
      h.tex = h.tex or h:CreateTexture(nil, "OVERLAY")
      h.tex:SetAllPoints(h)
      h.tex:SetTexture(sd.texture)
      pcall(h.tex.SetBlendMode, h.tex, sd.blend or "ADD")
      h.smStart, h.smFrame = GetTime(), nil
    elseif sd.type == "linear" then
      h:SetPoint("TOPLEFT", f, "TOPLEFT", sd.inset or 0, -(sd.inset or 0))
      h:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(sd.inset or 0), sd.inset or 0)
      h:SetFrameLevel(f:GetFrameLevel() + 1)
      h.tex = h.tex or h:CreateTexture(nil, "ARTWORK")
      h.tex:SetTexture(sd.texture)
      h.lastP = nil
    elseif sd.type == "circular" then
      h:SetAllPoints(f)
      h:SetFrameLevel(f:GetFrameLevel() + 2)
      h.segs = h.segs or {}
      local n = math.max(4, math.min(72, tonumber(sd.segments) or 24))
      local W, H = (f:GetWidth() or 40) * (sd.scale or 1), (f:GetHeight() or 40) * (sd.scale or 1)
      local r = math.min(W, H) / 2 - (sd.size or 6) / 2
      for k = 1, n do
        local t = h.segs[k] or h:CreateTexture(nil, "OVERLAY")
        h.segs[k] = t
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetWidth(sd.size or 6); t:SetHeight(sd.size or 6)
        local a = math.rad((sd.startAngle or 90) + (sd.clockwise and -1 or 1) * (k - 0.5) * 360 / n)
        t:ClearAllPoints()
        t:SetPoint("CENTER", h, "CENTER", math.cos(a) * r, math.sin(a) * r)
        t:Show()
      end
      for k = n + 1, #h.segs do h.segs[k]:Hide() end
      h.segN, h.lastP = n, nil
    elseif sd.type == "model" then
      h:SetWidth(math.max(1, sd.width)); h:SetHeight(math.max(1, sd.height))
      h:SetPoint(sd.point or "CENTER", f, sd.point or "CENTER", sd.x or 0, sd.y or 0)
      if h.SetModel then
        local mid = tonumber(sd.model)
        if mid and h.SetDisplayInfo then pcall(h.SetDisplayInfo, h, mid) else pcall(h.SetModel, h, sd.model or "") end
        if h.SetModelScale then pcall(h.SetModelScale, h, tonumber(sd.modelScale) or 1) end
        pcall(h.SetFacing, h, math.rad(tonumber(sd.facing) or 0))
      end
    end
    h.on = nil
  end
end

-- Lee un cambio de condición para el elemento i
local function subChange(ch, i, prop)
  if not ch then return nil end
  return ch["sub:" .. i .. ":" .. prop]
end

function WGA.UpdateSubs(f, st, now, data, ch)
  local subs = data.subs
  if not subs or not f.subFrames then return end
  for i, sd in ipairs(subs) do
    local h = f.subFrames[i]
    if h then
      local visible = sd.enabled
      local v = subChange(ch, i, "visible")
      if v ~= nil then visible = v and true or false end
      local color = subChange(ch, i, "color") or sd.color
      if sd.type == "glow" then
        local key = visible and tostring(color) or false
        if h.on ~= key then
          h.on = key
          if visible then
            h:Show()
            WGA.GlowOn(h, true, { type = sd.glowType, color = color, lines = sd.lines, speed = sd.speed, thickness = sd.thickness })
          else
            WGA.GlowOn(h, false); h:Hide()
          end
        end
      elseif sd.type == "border" then
        if visible then
          h:Show()
          if h.lastColor ~= color then h.lastColor = color; WGA.ApplyBorder(h, { enabled = true, style = sd.style, size = sd.size, color = color, inset = sd.inset }) end
        else h:Hide() end
      elseif sd.type == "tick" then
        if visible then
          local total = sd.percent and 100 or ((st.duration and st.duration > 0) and st.duration or (st.max and st.max > 0 and st.max) or 0)
          local pos = tonumber(sd.position) or 0
          if total > 0 and pos >= 0 and pos <= total then
            local p = pos / total
            local W, H = f:GetWidth() or 1, f:GetHeight() or 1
            local c = color
            C.SetColorTexture(h.tex, c[1], c[2], c[3], c[4] or 1)
            h.tex:ClearAllPoints()
            local len = (tonumber(sd.length) or 100) / 100
            if sd.vertical then
              h.tex:SetHeight(tonumber(sd.width) or 2); h.tex:SetWidth(W * len)
              h.tex:SetPoint("CENTER", h, "BOTTOM", 0, H * p)
            else
              h.tex:SetWidth(tonumber(sd.width) or 2); h.tex:SetHeight(H * len)
              h.tex:SetPoint("CENTER", h, "LEFT", W * p, 0)
            end
            h:Show(); h.tex:Show()
          else h:Hide() end
        else h:Hide() end
      elseif sd.type == "texture" or sd.type == "background" then
        if visible then
          h:Show()
          if sd.type == "texture" then h.tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
          else C.SetColorTexture(h.tex, color[1], color[2], color[3], color[4] or 1) end
        else h:Hide() end
      elseif sd.type == "model" then
        if visible then h:Show() else h:Hide() end
      elseif sd.type == "stopmotion" then
        if visible then
          h:Show()
          local rows, cols = math.max(1, tonumber(sd.rows) or 1), math.max(1, tonumber(sd.columns) or 1)
          local frames = math.max(1, math.min(rows * cols, tonumber(sd.frames) or 1))
          local k
          if sd.mode == "progress" then k = math.floor(WGA._progressOf(st, now, not st.inverse, data) * (frames - 1) + 0.5)
          else k = math.floor((now - (h.smStart or now)) * (tonumber(sd.fps) or 15)) % frames end
          if k ~= h.smFrame then
            h.smFrame = k
            local r, c2 = math.floor(k / cols), k % cols
            h.tex:SetTexCoord(c2 / cols, (c2 + 1) / cols, r / rows, (r + 1) / rows)
          end
          h.tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
        else h:Hide() end
      elseif sd.type == "linear" then
        if visible then
          h:Show()
          local p = WGA._progressOf(st, now, sd.inverse, data)
          if p ~= h.lastP then
            h.lastP = p
            local W, H = h:GetWidth() or 1, h:GetHeight() or 1
            h.tex:ClearAllPoints()
            if p <= 0.001 then h.tex:Hide() else
              h.tex:Show()
              if sd.orientation == "VERTICAL" then
                h.tex:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT"); h.tex:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT"); h.tex:SetHeight(H * p)
              else
                h.tex:SetPoint("TOPLEFT", h, "TOPLEFT"); h.tex:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT"); h.tex:SetWidth(W * p)
              end
            end
          end
          h.tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
        else h:Hide() end
      elseif sd.type == "circular" then
        if visible then
          h:Show()
          local p = WGA._progressOf(st, now, sd.inverse, data)
          local lit = math.floor(p * (h.segN or 0) + 0.5)
          if lit ~= h.lastP or h.lastColor ~= color then
            h.lastP, h.lastColor = lit, color
            local bg = sd.bgColor or { 0, 0, 0, 0.4 }
            for k2 = 1, h.segN or 0 do
              local cc = k2 <= lit and color or bg
              h.segs[k2]:SetVertexColor(cc[1], cc[2], cc[3], cc[4] or 1)
            end
          end
        else h:Hide() end
      end
    end
  end
  for i = #subs + 1, #f.subFrames do
    local h = f.subFrames[i]
    if h.kind == "glow" then WGA.GlowOn(h, false) end
    h:Hide()
  end
end

---------------------------------------------------------------------------
-- Tramos sobre la barra: partes de un estado que se pintan encima (escudos,
-- sanación que llega...). Un activador de Lua los devuelve en overlayCode:
--   function(estado) return desde, hasta, r, g, b, a end   (en unidades del valor)
---------------------------------------------------------------------------
function WGA.UpdateOverlays(f, st, data)
  local list = st.overlays
  f.overlayTex = f.overlayTex or {}
  local n = 0
  local total = (st.max and st.max > 0 and st.max) or (st.duration or 0)
  if list and total > 0 and f.barArea then
    local vertical = string.find(data.orientation, "VERTICAL") ~= nil
    local inverse = data.orientation == "HORIZONTAL_INVERSE" or data.orientation == "VERTICAL_INVERSE"
    for _, o in ipairs(list) do
      local a, b = math.max(0, math.min(1, (o[1] or 0) / total)), math.max(0, math.min(1, (o[2] or 0) / total))
      if b > a then
        n = n + 1
        local t = f.overlayTex[n]
        if not t then t = f.barArea:CreateTexture(nil, "OVERLAY"); f.overlayTex[n] = t end
        t:SetTexture(data.texture)
        local c = data.overlayColor
        t:SetVertexColor(o[3] or c[1], o[4] or c[2], o[5] or c[3], o[6] or c[4] or 1)
        t:ClearAllPoints()
        if vertical then
          t:SetWidth(f.barW); t:SetHeight(f.barH * (b - a))
          if inverse then t:SetPoint("TOP", f.barArea, "TOP", 0, -f.barH * a) else t:SetPoint("BOTTOM", f.barArea, "BOTTOM", 0, f.barH * a) end
        else
          t:SetHeight(f.barH); t:SetWidth(f.barW * (b - a))
          if inverse then t:SetPoint("RIGHT", f.barArea, "RIGHT", -f.barW * a, 0) else t:SetPoint("LEFT", f.barArea, "LEFT", f.barW * a, 0) end
        end
        t:Show()
      end
    end
  end
  for i = n + 1, #f.overlayTex do f.overlayTex[i]:Hide() end
end
