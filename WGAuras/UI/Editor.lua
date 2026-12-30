-- WarGames Auras - edición en pantalla: recuadro con tiradores para cambiar el tamaño del aura
-- elegida, rueda y flechas del teclado; y el panel del simulador
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L
local S = WGA.Skin
local COL = S.colors
local UI = WGA.UI

---------------------------------------------------------------------------
-- Recuadro del aura elegida
---------------------------------------------------------------------------
local E = CreateFrame("Frame", nil, UIParent)
E:Hide()
local HANDLES = { { "TOPLEFT", -1, 1 }, { "TOP", 0, 1 }, { "TOPRIGHT", 1, 1 }, { "RIGHT", 1, 0 }, { "BOTTOMRIGHT", 1, -1 }, { "BOTTOM", 0, -1 }, { "BOTTOMLEFT", -1, -1 }, { "LEFT", -1, 0 } }
E.handles = {}
local built, sizing

local function factors(p)
  local x = string.find(p, "LEFT") and 0 or string.find(p, "RIGHT") and 1 or 0.5
  local y = string.find(p, "BOTTOM") and 0 or string.find(p, "TOP") and 1 or 0.5
  return x, y
end
local function inDynamic(data)
  local p = data.parent and WGA.GetData(data.parent)
  return p and p.regionType == "dynamicgroup"
end

-- Región visible del aura (la primera copia si tiene varias)
local function regionOf(id)
  local r = WGA.regions[id]
  if r and r:IsShown() then return r end
  for _, f in pairs(WGA.RegionsOf(id) or {}) do if f:IsShown() then return f end end
end

-- Cambia el tamaño dejando quieto el lado contrario al que se arrastra
function UI.ResizeBy(data, start, dx, dy, dw, dh)
  if data.regionType == "text" then
    data.size = math.max(6, math.min(96, math.floor(start.size * math.max(0.1, (start.h + dh) / math.max(1, start.h)) + 0.5)))
    return
  end
  local w, h = start.w + dw, start.h + dh
  if WGA.db.window.lockRatio or (IsShiftKeyDown and IsShiftKeyDown()) then
    -- manda el lado que más ha cambiado
    local k = (dx ~= 0 and dy ~= 0) and (math.abs(dw / start.w) > math.abs(dh / start.h) and w / start.w or h / start.h) or (dx ~= 0 and w / start.w or h / start.h)
    w, h = start.w * k, start.h * k
  end
  w, h = math.max(4, math.min(1000, math.floor(w + 0.5))), math.max(4, math.min(1000, math.floor(h + 0.5)))
  data.width, data.height = w, h
  if inDynamic(data) then return end   -- el grupo decide dónde va
  local fx, fy = factors(data.point)
  local gw, gh = w - start.w, h - start.h
  local ax, ay = dx < 0 and 1 or dx > 0 and 0 or 0.5, dy < 0 and 1 or dy > 0 and 0 or 0.5   -- parte que no se mueve
  data.x = math.floor(start.x + gw * (fx - ax) + 0.5)
  data.y = math.floor(start.y + gh * (fy - ay) + 0.5)
end

local function startOf(data, f)
  return { w = data.regionType == "text" and f:GetWidth() or data.width, h = data.regionType == "text" and f:GetHeight() or data.height, x = data.x or 0, y = data.y or 0, size = data.size }
end

local pending
local function later(id) pending = { id = id, at = GetTime() + 0.5 } end   -- la rueda y las flechas se guardan juntas

local function wheel(delta)
  local id = UI.Selected()
  local data, f = id and WGA.GetData(id), id and regionOf(id)
  if not data or not f then return end
  local st = startOf(data, f)
  local step = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or 2
  if data.regionType == "text" then data.size = math.max(6, math.min(96, data.size + (delta > 0 and 1 or -1)))
  else
    -- la rueda siempre conserva la proporción y crece desde el centro
    local nw = math.max(4, st.w + (delta > 0 and step or -step))
    local nh = math.max(4, math.floor(st.h * nw / st.w + 0.5))
    data.width, data.height = nw, nh
    if not inDynamic(data) then
      local fx, fy = factors(data.point)
      data.x = math.floor(st.x + (nw - st.w) * (fx - 0.5) + 0.5); data.y = math.floor(st.y + (nh - st.h) * (fy - 0.5) + 0.5)
    end
  end
  WGA.Restyle(id)
  later(id)
end

-- Las flechas empujan el aura mientras el ratón está encima. En combate el juego no deja cambiar teclas.
local keys = CreateFrame("Button", "WGAurasEmpujar", UIParent)
local MOVES = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }
keys:SetScript("OnClick", function(self, button)
  button = button or arg1
  local far = string.sub(button or "", 1, 1) == "S"
  local m = MOVES[far and string.sub(button, 2) or button]
  local id = UI.Selected()
  local data = id and WGA.GetData(id)
  if not m or not data or inDynamic(data) then return end
  local k = far and 10 or 1
  data.x, data.y = (data.x or 0) + m[1] * k, (data.y or 0) + m[2] * k
  WGA.Restyle(id)
  later(id)
end)
local bound = false
local function bindKeys(on)
  if on == bound or not SetOverrideBindingClick or (InCombatLockdown and InCombatLockdown()) then return end
  bound = on
  if on then
    for k in pairs(MOVES) do
      SetOverrideBindingClick(keys, true, k, "WGAurasEmpujar", k)
      SetOverrideBindingClick(keys, true, "SHIFT-" .. k, "WGAurasEmpujar", "S" .. k)
    end
  else ClearOverrideBindings(keys) end
end

local function build()
  built = true
  local a = COL.accent
  E.lines = {}
  for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 1 }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local t = S.Tex(E, "OVERLAY", a)
    if p[3] then t:SetHeight(1) else t:SetWidth(1) end
    t:SetPoint(p[1], E, p[1], 0, 0); t:SetPoint(p[2], E, p[2], 0, 0)
    E.lines[i] = t
  end
  E.label = S.Text(E, 11, COL.text); E.label:SetFont(S.FONT, 11, "OUTLINE")
  E.label:SetPoint("TOP", E, "BOTTOM", 0, -8); E.label:SetJustifyH("CENTER")
  -- guías del centro de la pantalla
  E.vx = S.Tex(E, "BACKGROUND", { a[1], a[2], a[3], 0.7 }); E.vx:SetWidth(1); E.vx:SetPoint("TOP", UIParent, "TOP", 0, 0); E.vx:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
  E.vy = S.Tex(E, "BACKGROUND", { a[1], a[2], a[3], 0.7 }); E.vy:SetHeight(1); E.vy:SetPoint("LEFT", UIParent, "LEFT", 0, 0); E.vy:SetPoint("RIGHT", UIParent, "RIGHT", 0, 0)
  E.vx:Hide(); E.vy:Hide()
  for i, h in ipairs(HANDLES) do
    local b = CreateFrame("Button", nil, E)
    b:SetWidth(10); b:SetHeight(10)
    b:SetPoint("CENTER", E, h[1], 0, 0)
    S.Backdrop(b, { 1, 1, 1, 1 }, a, 1)
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(a[1], a[2], a[3], 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropColor(1, 1, 1, 1) end)
    b:SetScript("OnMouseDown", function()
      local id = UI.Selected()
      local data, f = id and WGA.GetData(id), id and regionOf(id)
      if not data or not f then return end
      local st = startOf(data, f)
      st.cx, st.cy = GetCursorPosition()
      st.scale = f:GetEffectiveScale()
      st.dx, st.dy, st.id = h[2], h[3], id
      sizing = st
    end)
    b:SetScript("OnMouseUp", function()
      if sizing then local id = sizing.id; sizing = nil; WGA.Fire("RESIZED", id) end
    end)
    b.corner = h[2] ~= 0 and h[3] ~= 0
    E.handles[i] = b
  end
  E:EnableMouseWheel(true)
  E:SetScript("OnMouseWheel", function(self, delta) wheel(delta or arg1) end)
end

local function place(f)
  E:SetParent(UIParent)
  E:SetFrameStrata(f:GetFrameStrata() or "MEDIUM")
  E:SetFrameLevel((f:GetFrameLevel() or 1) + 12)
  for _, h in ipairs(E.handles) do h:SetFrameLevel(E:GetFrameLevel() + 2) end
  local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
  local l, b = f:GetLeft(), f:GetBottom()
  if not l then return false end
  E:ClearAllPoints()
  E:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * k - 1, b * k - 1)
  E:SetWidth(math.max(4, f:GetWidth() * k) + 2); E:SetHeight(math.max(4, f:GetHeight() * k) + 2)
  return true
end

local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function()
  local open = WGA.db and WGA.IsOptionsOpen and WGA.IsOptionsOpen()
  local id = open and UI.Selected() or nil
  if pending and (GetTime() >= pending.at or pending.id ~= id) then
    local p = pending; pending = nil
    if WGA.GetData(p.id) then if open and p.id == id then WGA.Fire("RESIZED", p.id) else WGA.Reload(p.id) end end
  end
  local data = id and WGA.GetData(id)
  local f = data and not WGA.IsGroup(data) and data.anchorTo ~= "nameplate" and regionOf(id)
  if not f then
    if E:IsShown() then E:Hide() end
    sizing = nil
    if bound then bindKeys(false) end
    return
  end
  if not built then build() end
  if sizing then
    if sizing.id ~= id or (IsMouseButtonDown and not IsMouseButtonDown("LeftButton")) then
      local was = sizing.id; sizing = nil
      if was == id then WGA.Fire("RESIZED", id) end
      return
    end
    local cx, cy = GetCursorPosition()
    local dw, dh = (cx - sizing.cx) / sizing.scale * sizing.dx, (cy - sizing.cy) / sizing.scale * sizing.dy
    if dw ~= sizing.lw or dh ~= sizing.lh then
      sizing.lw, sizing.lh = dw, dh
      UI.ResizeBy(data, sizing, sizing.dx, sizing.dy, dw, dh)
      WGA.Restyle(id)
      f = regionOf(id) or f
    end
  end
  if not place(f) then return end
  local text = data.regionType == "text"
  for _, h in ipairs(E.handles) do if h.corner or not text then h:Show() else h:Hide() end end
  if text then E.label:SetText(string.format(L["Letra %d    X %d  Y %d"], data.size, data.x or 0, data.y or 0))
  else E.label:SetText(string.format("%d x %d    X %d  Y %d", data.width, data.height, data.x or 0, data.y or 0)) end
  E:Show()
  -- guías al arrastrar cerca del centro
  if f.isMoving then
    local x, y = f:GetCenter()
    local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local ux, uy = UIParent:GetCenter()
    if x and math.abs(x * k - ux) < 6 then E.vx:Show() else E.vx:Hide() end
    if y and math.abs(y * k - uy) < 6 then E.vy:Show() else E.vy:Hide() end
  else E.vx:Hide(); E.vy:Hide() end
  local cx, cy = GetCursorPosition()
  local s = E:GetEffectiveScale()
  local l, b = E:GetLeft() or 0, E:GetBottom() or 0
  bindKeys(cx / s >= l and cx / s <= l + E:GetWidth() and cy / s >= b and cy / s <= b + E:GetHeight())
end)
UI.editor = E

---------------------------------------------------------------------------
-- Panel del simulador
---------------------------------------------------------------------------
function UI.BuildSim(parent)
  local p = S.Panel(parent, COL.input, COL.accent)
  p:SetHeight(108)
  p:Hide()
  UI.simPanel = p
  local title = S.Text(p, 13, COL.text, S.FONT_TITLE)
  title:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -8); title:SetText(L["Simulador"])
  local hint = S.Text(p, 10, COL.muted)
  hint:SetPoint("LEFT", title, "RIGHT", 10, -1); hint:SetText(L["Así se vería el aura. Solo lo ves tú y no suena nada."])
  local close = S.Glyph(p, "cerrar", 12, L["Cerrar"])
  close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -5, -4)
  close:SetScript("OnClick", function() UI.ToggleSim() end)
  p.play = S.Glyph(p, "probar", 15, L["Correr el tiempo"])
  p.play:SetPoint("TOPLEFT", p, "TOPLEFT", 8, -40)
  p.play:SetScript("OnClick", function() local s = WGA.sim; if s then s.play = not s.play; s.t0 = nil; UI.RefreshSim() end end)
  p.fields = {}
  local function field(key, label, min, max, step, percent)
    local fs = S.Text(p, 11, COL.muted); fs:SetText(label)
    local s = S.Slider(p, 100); s.percent = percent; s:SetRange(min, max, step)
    s:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
    s.onChange = function(v) if WGA.sim then WGA.sim[key] = v; if key == "progress" then WGA.sim.play = false; WGA.sim.t0 = nil; UI.RefreshSim() end end end
    p.fields[#p.fields + 1] = { key = key, text = fs, slider = s }
  end
  field("progress", L["Tiempo o valor que queda"], 0, 1, 0.01, true)
  field("duration", L["Duración (segundos)"], 1, 120, 1)
  field("stacks", L["Cargas"], 0, 20, 1)
  p.checks = {}
  for i, c in ipairs({ { "inactive", L["Inactiva"] }, { "oncd", L["En reutilización"] }, { "nousable", L["Faltan recursos"] }, { "outrange", L["Fuera de alcance"] }, { "shielded", L["No interrumpible"] } }) do
    local k = S.Check(p, c[2])
    k.key = c[1]
    k.onChange = function(v) if WGA.sim then WGA.sim[c[1]] = v or nil end end
    p.checks[i] = k
  end
  local function arrange()
    local w = (p:GetWidth() or 500) - 46
    local fw = math.floor((w - 24) / 3)
    for i, f in ipairs(p.fields) do
      f.text:ClearAllPoints(); f.text:SetPoint("TOPLEFT", p, "TOPLEFT", 36 + (i - 1) * (fw + 12), -30)
      f.slider:SetWidth(fw)
    end
    local cw = math.floor((w + 26) / 5)
    for i, k in ipairs(p.checks) do k:ClearAllPoints(); k:SetPoint("TOPLEFT", p, "TOPLEFT", 10 + (i - 1) * cw, -78); k:SetWidth(cw - 4) end
  end
  p:SetScript("OnSizeChanged", arrange)
  p:SetScript("OnShow", arrange)
  -- mientras corre, el deslizador acompaña
  p:SetScript("OnUpdate", function(self) if WGA.sim and WGA.sim.play then self.fields[1].slider:SetValue(math.floor(WGA.sim.progress * 100 + 0.5) / 100) end end)
  return p
end

function UI.RefreshSim()
  local p, s = UI.simPanel, WGA.sim
  if not p then return end
  local on = s and s.id == UI.Selected()
  if on then p:Show() else p:Hide() end
  UI.PlaceScroll()
  if not on then return end
  for _, f in ipairs(p.fields) do f.slider:SetValue(s[f.key]) end
  for _, k in ipairs(p.checks) do k:SetChecked(s[k.key]) end
  p.play:SetGlyph(s.play and "pausa" or "probar"); p.play.tipTitle = s.play and L["Parar el tiempo"] or L["Correr el tiempo"]
end

function UI.ToggleSim()
  local id = UI.Selected()
  local data = id and WGA.GetData(id)
  if WGA.sim then WGA.StopSim() elseif data and not WGA.IsGroup(data) then WGA.StartSim(id) end
  UI.RefreshSim()
  UI.RefreshHeader()
end
