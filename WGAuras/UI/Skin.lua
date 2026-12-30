-- WarGames Auras - controles visuales propios con estilo moderno plano
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

local S = {}
WGA.Skin = S

local FLAT = "Interface\\ChatFrame\\ChatFrameBackground"
S.FLAT = FLAT
S.FONT = "Fonts\\FRIZQT__.TTF"
S.FONT_TITLE = "Fonts\\FRIZQT__.TTF"
S.FONT_EPIC = "Interface\\AddOns\\WGAuras\\Media\\Letras\\Cinzel.ttf"
local ARTE = "Interface\\AddOns\\WGAuras\\Media\\Arte\\"
S.ARTE = ARTE
S.colors = {
  bg = { 0.045, 0.052, 0.075, 0.97 },
  panel = { 0.070, 0.080, 0.112, 0.98 },
  panel2 = { 0.215, 0.240, 0.310, 1 },
  glass = { 0.030, 0.038, 0.060, 0.80 },
  gold = { 1.00, 0.80, 0.42, 1 },
  line = { 0.32, 0.36, 0.46, 0.8 },
  input = { 0.022, 0.027, 0.042, 0.92 },
  border = { 0.40, 0.45, 0.56, 1 },
  borderHi = { 0.30, 0.66, 1.00, 1 },
  accent = { 0.25, 0.62, 1.00, 1 },
  accent2 = { 1.00, 0.60, 0.15, 1 },
  danger = { 0.85, 0.26, 0.26, 1 },
  ok = { 0.30, 0.80, 0.40, 1 },
  text = { 0.95, 0.95, 0.97, 1 },
  muted = { 0.66, 0.69, 0.77, 1 },
  hover = { 1, 1, 1, 0.06 },
  selected = { 0.25, 0.62, 1.00, 0.22 },
}
local COL = S.colors

-- Temas de la ventana: arte de Media/Temas/<tema> (hecho con herramientas/crear_temas.py).
-- Las tablas de color se cambian por dentro: quien ya las tenga ve el color nuevo.
S.themes = {
  { "hielo", L["Ciudadela helada"], accent = { 0.28, 0.80, 0.96 }, gold = { 0.76, 0.92, 0.98 }, text = { 0.86, 0.92, 0.95 }, muted = { 0.56, 0.67, 0.74 } },
  { "realeza", L["Sala del trono"], accent = { 1.00, 0.74, 0.30 }, gold = { 1.00, 0.87, 0.60 }, text = { 0.95, 0.91, 0.82 }, muted = { 0.71, 0.67, 0.60 } },
  { "arcano", L["Arcano moderno"], accent = { 0.62, 0.48, 1.00 }, gold = { 0.89, 0.86, 0.98 }, text = { 0.92, 0.91, 0.95 }, muted = { 0.63, 0.61, 0.71 } },
  { "forja", L["Forja del dragón"], accent = { 1.00, 0.52, 0.14 }, gold = { 0.99, 0.87, 0.67 }, text = { 0.95, 0.90, 0.83 }, muted = { 0.70, 0.64, 0.57 } },
}
-- Medidas del arte en la hoja original (956 x 536): margen del título y del cuerpo { izquierda, arriba, derecha, abajo },
-- lo que ocupan las esquinas, el medallón { x, y, radio }, el alto de la cabecera de sección y el hueco del marco de icono
S.metrics = {
  hielo = { title = { 106, 25, 32, 72 }, body = { 42, 80, 44, 33 }, caps = { 135, 110, 105, 100 }, medal = { 56, 53, 48 }, head = 40, hole = 0.143 },
  realeza = { title = { 104, 19, 52, 61 }, body = { 40, 70, 40, 41 }, caps = { 150, 125, 95, 105 }, medal = { 59, 53, 43 }, head = 34, hole = 0.207 },
  arcano = { title = { 84, 8, 18, 57 }, body = { 33, 63, 33, 30 }, caps = { 135, 135, 85, 90 }, medal = { 42, 39, 38 }, head = 34, hole = 0.182 },
  forja = { title = { 126, 36, 40, 81 }, body = { 62, 90, 62, 48 }, caps = { 290, 110, 290, 90 }, medal = { 80, 50, 47 }, head = 38, hole = 0.141 },
}
-- Piezas: ancho y alto del dibujo, y lo que ocupan sus extremos (a los lados; arriba y abajo si también se protegen)
local P = {
  hielo = { panel = { 620, 74, 20, 20 }, seccion = { 1362, 144, 395 }, fila = { 620, 122, 36, 36 }, fila_sel = { 620, 122, 36, 36 }, boton = { 293, 82, 30 }, boton_luz = { 293, 83, 36 }, boton_color = { 293, 82, 34 }, boton_bajo = { 293, 82, 30 },
    pestana = { 293, 82, 30, 24, "boton" }, pestana_sel = { 293, 83, 36, 28, "boton_luz" }, carril = { 619, 27, 26 }, campo = { 620, 74, 20, 20 }, placa = { 592, 99, 190 } },
  realeza = { panel = { 815, 636, 26, 26 }, seccion = { 1264, 110, 170 }, fila = { 617, 109, 28, 28 }, fila_sel = { 617, 109, 40, 40 }, boton = { 289, 73, 44 }, boton_luz = { 296, 79, 36 }, boton_color = { 306, 74, 70 }, boton_bajo = { 289, 73, 30 },
    pestana = { 60, 116, 22, 24 }, pestana_sel = { 67, 123, 26, 28 }, carril = { 620, 32, 26 }, campo = { 612, 81, 20, 20 }, placa = { 608, 103, 205 } },
  arcano = { panel = { 770, 620, 26, 26 }, seccion = { 1312, 116, 190 }, fila = { 633, 103, 28, 28 }, fila_sel = { 637, 107, 40, 40 }, boton = { 302, 80, 40 }, boton_luz = { 309, 88, 44 }, boton_color = { 301, 80, 40 }, boton_bajo = { 302, 80, 40 },
    pestana = { 94, 95, 34, 34 }, pestana_sel = { 99, 104, 38, 38 }, carril = { 633, 31, 26 }, campo = { 633, 102, 24, 24 }, placa = { 638, 156, 170 } },
  forja = { panel = { 787, 553, 26, 26 }, seccion = { 1268, 131, 185 }, fila = { 602, 98, 34, 34 }, fila_sel = { 609, 105, 40, 40 }, boton = { 283, 87, 34 }, boton_luz = { 286, 89, 36 }, boton_color = { 283, 87, 36 }, boton_bajo = { 283, 87, 34 },
    pestana = { 112, 149, 0 }, pestana_sel = { 114, 152, 0 }, carril = { 604, 36, 30 }, campo = { 601, 90, 24, 24 }, placa = { 606, 125, 195 } },
}
S.theme = "hielo"
function S.SetTheme(key)
  if not P[key] then key = "hielo" end
  S.theme = key
  for _, t in ipairs(S.themes) do
    if t[1] == key then
      local function put(c, v) c[1], c[2], c[3] = v[1], v[2], v[3] end
      for _, c in ipairs({ COL.accent, COL.borderHi, COL.selected }) do put(c, t.accent) end
      put(COL.gold, t.gold); put(COL.text, t.text); put(COL.muted, t.muted)
    end
  end
end
-- el tema se decide antes de crear el primer control, sea cual sea la ventana que se abra
local ready = false
function S.Ready()
  if ready or not (WGA.db and WGA.db.window) then return end
  ready = true
  S.SetTheme(WGA.db.window.theme or "hielo")
end
function S.TemaPath(name) S.Ready(); return "Interface\\AddOns\\WGAuras\\Media\\Temas\\" .. S.theme .. "\\" .. name end
function S.Hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

-- Iconos propios de la ventana (blancos: se tiñen)
local ICONS = "Interface\\AddOns\\WGAuras\\Media\\UI\\"
function S.IconPath(name) return ICONS .. name end
function S.Icon(parent, name, size, color, layer)
  local t = parent:CreateTexture(nil, layer or "OVERLAY")
  t:SetTexture(ICONS .. name)
  t:SetWidth(size or 16); t:SetHeight(size or 16)
  local c = color or COL.text
  t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
  return t
end

local counter = 0
local function uname(kind)
  counter = counter + 1
  return "WGAurasUI" .. kind .. counter
end
S.uname = uname

-- Sin edge: borde de metal con relieve. Con edge: borde liso de ese grosor (piezas muy pequeñas).
function S.Backdrop(f, bg, border, edge, button)
  if edge then f:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, tile = false, edgeSize = edge, insets = { left = 0, right = 0, top = 0, bottom = 0 } })
  else f:SetBackdrop({ bgFile = button and ARTE .. "fondo_boton" or FLAT, edgeFile = ARTE .. (button and "borde_boton" or "borde_panel"), tile = false, edgeSize = 10, insets = { left = 1, right = 1, top = 1, bottom = 1 } }) end
  bg = bg or COL.panel
  border = border or COL.border
  f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
  f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

function S.Panel(parent, bg, border)
  S.Ready()
  local f = CreateFrame("Frame", nil, parent)
  if bg == COL.input then f.piece = S.Piece(f, "campo", "BACKGROUND", { k = 0.36 })
  elseif bg == COL.glass or bg == COL.bg or bg == COL.panel then f.piece = S.Piece(f, "panel", "BACKGROUND", { k = 0.55 })
  else S.Backdrop(f, bg, border) end
  return f
end

function S.Text(parent, size, color, font, layer)
  S.Ready()
  local fs = parent:CreateFontString(nil, layer or "OVERLAY")
  fs:SetFont(font or S.FONT, size or 12, "")
  local c = color or COL.text
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:SetJustifyH("LEFT")
  return fs
end

function S.Tex(parent, layer, color)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  if color then C.SetColorTexture(t, color[1], color[2], color[3], color[4] or 1) end
  return t
end

function S.Tooltip(f, title, text)
  f.tipTitle, f.tipText = title, text
  if f.tipHooked then return end   -- los controles se reutilizan: el enganche se pone una sola vez
  f.tipHooked = true
  local oldEnter, oldLeave = f:GetScript("OnEnter"), f:GetScript("OnLeave")
  f:SetScript("OnEnter", function(self, ...)
    if oldEnter then oldEnter(self, ...) end
    if self.tipTitle then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(self.tipTitle, 1, 0.82, 0)
      if self.tipText and self.tipText ~= "" then GameTooltip:AddLine(self.tipText, 1, 1, 1, true) end
      GameTooltip:Show()
    end
  end)
  f:SetScript("OnLeave", function(self, ...)
    if oldLeave then oldLeave(self, ...) end
    GameTooltip:Hide()
  end)
end

---------------------------------------------------------------------------
-- Arte de la ventana
---------------------------------------------------------------------------
function S.Art(parent, name, layer, color, add)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetTexture(ARTE .. name)
  if color then t:SetVertexColor(color[1], color[2], color[3], color[4] or 1) end
  if add then t:SetBlendMode("ADD") end
  return t
end
-- Pieza del tema que crece sin deformar sus extremos. opt: k (escala de las esquinas), l, t, r, b (lo que sobresale), color, add
local NAMES = { "tl", "t", "tr", "l", "c", "r", "bl", "b", "br" }
local Piece = {}
Piece.__index = Piece
function Piece:Set(name)
  if self.name == name then return self end
  self.name = name
  local def = P[S.theme][name]
  local path = S.TemaPath(def[5] or name)
  local cx, cy = def[3] / def[1], (def[4] or 0) / def[2]
  local U, V = { 0, cx, 1 - cx, 1 }, { 0, cy, 1 - cy, 1 }
  for i, n in ipairs(NAMES) do
    local col, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
    local t = self[n]
    t:SetTexture(path); t:SetTexCoord(U[col], U[col + 1], V[row], V[row + 1])
  end
  self.def = def
  self:Fit()
  return self
end
function Piece:Fit()
  local o, d, f = self.opt, self.def, self.frame
  local w, h = (f:GetWidth() or 0) + (o.l or 0) + (o.r or 0), (f:GetHeight() or 0) + (o.t or 0) + (o.b or 0)
  if w <= 0 or h <= 0 then return end
  local k = d[4] and (o.k or 0.40) or h / d[2]
  local cw, ch = math.min(d[3] * k, w / 2 - 0.5), math.min((d[4] or 0) * k, h / 2 - 0.5)
  if self.cw == cw and self.ch == ch then return end
  self.cw, self.ch = cw, ch
  cw, ch = math.max(0.01, cw), math.max(0.01, ch)
  for _, n in ipairs({ "tl", "tr", "bl", "br" }) do self[n]:SetWidth(cw); self[n]:SetHeight(ch) end
end
local function all(name) return function(self, ...) for _, n in ipairs(NAMES) do local t = self[n]; t[name](t, ...) end end end
Piece.Show, Piece.Hide, Piece.SetAlpha, Piece.SetVertexColor, Piece.SetBlendMode = all("Show"), all("Hide"), all("SetAlpha"), all("SetVertexColor"), all("SetBlendMode")
-- El juego no siempre avisa del tamaño nuevo de un control que estaba oculto (se reutilizan): tras cada cambio
-- se repasan en los dos fotogramas siguientes las piezas que se ven.
local pieces, pending = {}, 0
local refitter = CreateFrame("Frame")
refitter:Hide()
refitter:SetScript("OnUpdate", function(self)
  for _, p in ipairs(pieces) do if p.frame:IsVisible() then p:Fit() end end
  pending = pending - 1
  if pending <= 0 then self:Hide() end
end)
function S.Refit() pending = 2; refitter:Show() end
function S.Piece(f, name, layer, opt)
  S.Ready()
  local o = opt or {}
  local p = setmetatable({ frame = f, opt = o }, Piece)
  for _, n in ipairs(NAMES) do p[n] = f:CreateTexture(nil, layer or "BACKGROUND") end
  p.tl:SetPoint("TOPLEFT", f, "TOPLEFT", -(o.l or 0), o.t or 0)
  p.tr:SetPoint("TOPRIGHT", f, "TOPRIGHT", o.r or 0, o.t or 0)
  p.bl:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -(o.l or 0), -(o.b or 0))
  p.br:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o.r or 0, -(o.b or 0))
  local function between(t, a, pa, b, pb) t:SetPoint("TOPLEFT", a, pa, 0, 0); t:SetPoint("BOTTOMRIGHT", b, pb, 0, 0) end
  between(p.t, p.tl, "TOPRIGHT", p.tr, "BOTTOMLEFT"); between(p.b, p.bl, "TOPRIGHT", p.br, "BOTTOMLEFT")
  between(p.l, p.tl, "BOTTOMLEFT", p.bl, "TOPRIGHT"); between(p.r, p.tr, "BOTTOMLEFT", p.br, "TOPRIGHT")
  between(p.c, p.tl, "BOTTOMRIGHT", p.br, "TOPLEFT")
  p:Set(name)
  if o.color then p:SetVertexColor(o.color[1], o.color[2], o.color[3], o.color[4] or 1) end
  if o.add then p:SetBlendMode("ADD") end
  f:HookScript("OnSizeChanged", function() p:Fit(); S.Refit() end)
  f:HookScript("OnShow", S.Refit)
  pieces[#pieces + 1] = p
  S.Refit()
  return p
end
-- La ventana entera: el marco conserva sus esquinas y el medallón
function S.Window(f, zoom)
  S.Ready()
  local c = S.metrics[S.theme].caps
  local W, H = 956, 536
  local U, V = { 0, c[1] / W, 1 - c[3] / W, 1 }, { 0, c[2] / H, 1 - c[4] / H, 1 }
  local g = {}
  for i = 1, 9 do
    local col, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
    local t = f:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(S.TemaPath("ventana")); t:SetTexCoord(U[col], U[col + 1], V[row], V[row + 1]); g[i] = t
  end
  local z = zoom
  g[1]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); g[1]:SetWidth(c[1] * z); g[1]:SetHeight(c[2] * z)
  g[3]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0); g[3]:SetWidth(c[3] * z); g[3]:SetHeight(c[2] * z)
  g[7]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0); g[7]:SetWidth(c[1] * z); g[7]:SetHeight(c[4] * z)
  g[9]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0); g[9]:SetWidth(c[3] * z); g[9]:SetHeight(c[4] * z)
  for _, e in ipairs({ { 2, 1, "TOPRIGHT", 3, "BOTTOMLEFT" }, { 8, 7, "TOPRIGHT", 9, "BOTTOMLEFT" }, { 4, 1, "BOTTOMLEFT", 7, "TOPRIGHT" }, { 6, 3, "BOTTOMLEFT", 9, "TOPRIGHT" }, { 5, 1, "BOTTOMRIGHT", 9, "TOPLEFT" } }) do
    g[e[1]]:SetPoint("TOPLEFT", g[e[2]], e[3], 0, 0); g[e[1]]:SetPoint("BOTTOMRIGHT", g[e[4]], e[5], 0, 0)
  end
  return g
end
-- Marco del tema alrededor de un icono de ese tamaño
function S.IconFrame(parent, icon, size)
  S.Ready()
  local h = S.metrics[S.theme].hole
  local pad = (size or 36) * h / (1 - 2 * h) + 1
  local t = parent:CreateTexture(nil, "OVERLAY")
  t:SetTexture(S.TemaPath("marco_icono"))
  t:SetPoint("TOPLEFT", icon, "TOPLEFT", -pad, pad); t:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", pad, -pad)
  return t
end
-- Resplandor al pasar el ratón
function S.Hover(b, alpha)
  local a = COL.accent
  local t = S.Art(b, "halo", "HIGHLIGHT", { a[1], a[2], a[3], alpha or 0.55 }, true)
  t:SetTexCoord(0.12, 0.88, 0.2, 0.8)
  t:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  return t
end
-- Gira una textura con sus coordenadas (vale en todas las versiones del juego)
function S.Rotate(t, a)
  local c, s = math.cos(a) * 0.5, math.sin(a) * 0.5
  t:SetTexCoord(0.5 - c + s, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c)
end
-- Pavesas que suben por delante del escenario
function S.Embers(f, n)
  local list = {}
  local function born(p, anywhere)
    p.x, p.life, p.age = math.random(), 4 + math.random() * 6, anywhere and math.random() * 6 or 0
    p.v, p.sway, p.size = 14 + math.random() * 26, math.random() * 6, 5 + math.random() * 9
    p:SetWidth(p.size); p:SetHeight(p.size)
  end
  for i = 1, n do
    local g = i % 3 == 0
    local p = S.Art(f, "pavesa", "OVERLAY", g and COL.gold or COL.accent, true)
    born(p, true); list[i] = p
  end
  return function(el)
    local w, h = f:GetWidth(), f:GetHeight()
    for _, p in ipairs(list) do
      p.age = p.age + el
      local y = p.age * p.v
      if p.age > p.life or y > h then born(p); y = 0 end
      p:ClearAllPoints()
      p:SetPoint("CENTER", f, "BOTTOMLEFT", p.x * w + math.sin(p.age * 1.3 + p.sway) * 12, y)
      p:SetAlpha(math.sin(math.pi * math.min(1, p.age / p.life)) * 0.85)
    end
  end
end

-- Luz suave de arriba a abajo para que las superficies no se vean planas
function S.Shine(f, k)
  local t = f:CreateTexture(nil, "BORDER")
  t:SetTexture(FLAT)
  t:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  if t.SetGradientAlpha then t:SetGradientAlpha("VERTICAL", 0, 0, 0, k or 0.16, 1, 1, 1, (k or 0.16) * 0.35) else t:Hide() end
  return t
end

---------------------------------------------------------------------------
-- Botón plano
---------------------------------------------------------------------------
function S.Button(parent, text, width, height, style)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(width or 90)
  b:SetHeight(height or 24)
  S.Ready()
  b.piece = S.Piece(b, "boton", "BACKGROUND")
  S.Piece(b, "boton_luz", "HIGHLIGHT", { add = true, color = { 1, 1, 1, 0.45 } })
  b.lit = S.Piece(b, "boton_luz", "BORDER"); b.lit:Hide()
  b.label = S.Text(b, 12, COL.text)
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetJustifyH("CENTER")
  b.label:SetText(text or "")
  b.label:SetShadowColor(0, 0, 0, 1); b.label:SetShadowOffset(1, -1)
  function b:SetStyle(s)
    self.piece:Set(s == "accent" and "boton_color" or "boton")
    if s == "danger" then self.piece:SetVertexColor(1, 0.45, 0.42) else self.piece:SetVertexColor(1, 1, 1) end
    local c = s == "accent" and { 1, 1, 1 } or COL.gold
    self.label:SetTextColor(c[1], c[2], c[3], 1)
  end
  b:SetStyle(style)
  if style == "accent" then   -- destello que cruza el botón principal
    local s = S.Art(b, "barrido", "ARTWORK", { 1, 1, 1, 0.45 }, true)
    s:SetWidth(34)
    local t = 0
    b:SetScript("OnUpdate", function(self, el)
      t = (t + (el or arg1 or 0)) % 5
      if t > 1 or WGA.db.window.noFx then s:Hide() return end
      local x = 20 + t * math.max(1, self:GetWidth() - 40)
      s:Show(); s:SetPoint("TOP", self, "TOPLEFT", x, -4); s:SetPoint("BOTTOM", self, "BOTTOMLEFT", x, 4)
    end)
  end
  b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.label:SetPoint("CENTER", self, "CENTER", (self.iconShift or 0) + 1, -1) end end)
  b:SetScript("OnMouseUp", function(self) self.label:SetPoint("CENTER", self, "CENTER", self.iconShift or 0, 0) end)
  function b:SetLabel(t) self.label:SetText(t or "") end
  function b:SetActive(on)
    if on then self.lit:Show() else self.lit:Hide() end
  end
  return b
end

-- El medallón de un tema, recortado de su ventana
function S.Medal(t, theme)
  S.Ready()
  local m = S.metrics[theme or S.theme].medal
  t:SetTexture("Interface\\AddOns\\WGAuras\\Media\\Temas\\" .. (theme or S.theme) .. "\\ventana")
  t:SetTexCoord((m[1] - m[3]) / 956, (m[1] + m[3]) / 956, (m[2] - m[3]) / 536, (m[2] + m[3]) / 536)
end

-- El emblema de la Comunidad Wargames en redondo, para la firma
function S.Emblem(parent, size, layer)
  local t = parent:CreateTexture(nil, layer or "OVERLAY")
  t:SetTexture("Interface\\AddOns\\WGAuras\\Media\\emblema_firma")
  t:SetWidth(size); t:SetHeight(size)
  return t
end

function S.IconButton(parent, texture, size, tip, tipText)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(size or 22); b:SetHeight(size or 22)
  S.Backdrop(b, COL.panel2, COL.border)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
  b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
  b.icon:SetTexture(texture)
  if string.find(texture or "", "Icons") then b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
  local hl = S.Tex(b, "HIGHLIGHT", { 1, 1, 1, 0.12 })
  hl:SetAllPoints(b)
  if tip then S.Tooltip(b, tip, tipText) end
  return b
end

-- Botón de icono plano: gris en reposo, blanco (o rojo) al pasar el ratón
function S.Glyph(parent, name, size, tip, tipText, danger)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth((size or 16) + 6); b:SetHeight((size or 16) + 6)
  b.icon = S.Icon(b, name, size or 16, COL.muted, "ARTWORK")
  b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.danger = danger
  function b:Paint(over)
    local c = self.color or (over and (self.danger and COL.danger or COL.text)) or (self.danger and { 0.72, 0.30, 0.30 }) or (self.active and COL.accent) or COL.muted
    self.icon:SetVertexColor(c[1], c[2], c[3], 1)
  end
  function b:SetGlyph(n) self.icon:SetTexture(ICONS .. n) end
  function b:SetActive(on) self.active = on; self:Paint() end
  function b:SetColor(c) self.color = c; self:Paint() end
  b:SetScript("OnEnter", function(self) self:Paint(true) end)
  b:SetScript("OnLeave", function(self) self:Paint() end)
  S.Tooltip(b, tip, tipText)
  b:Paint()
  return b
end

-- Pone (o quita) un icono a la izquierda del texto de un botón
function S.ButtonIcon(b, name, size)
  if not name then
    if b.glyph then b.glyph:Hide() end
    b.label:ClearAllPoints(); b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    return b
  end
  b.glyph = b.glyph or S.Icon(b, name, size or 14)
  b.glyph:SetTexture(ICONS .. name)
  b.glyph:ClearAllPoints()
  if (b.label:GetText() or "") == "" then b.glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
  else b.glyph:SetPoint("RIGHT", b.label, "LEFT", -5, 0); b.iconShift = 9 end
  b.label:ClearAllPoints(); b.label:SetPoint("CENTER", b, "CENTER", b.iconShift or 0, 0)
  b.glyph:Show()
  return b
end

---------------------------------------------------------------------------
-- Interruptor (casilla)
---------------------------------------------------------------------------
function S.Check(parent, label)
  local f = CreateFrame("Button", nil, parent)
  f:SetHeight(22)
  f:SetWidth(200)
  S.Ready()
  local box = f:CreateTexture(nil, "ARTWORK")
  box:SetTexture(S.TemaPath("casilla")); box:SetWidth(18); box:SetHeight(18)
  box:SetPoint("LEFT", f, "LEFT", 1, 0)
  -- la marca sobresale un poco de la casilla, como en el dibujo
  local grow = ({ hielo = { 1.137, 1.137 }, realeza = { 1.04, 1.0 }, arcano = { 1.077, 1.013 }, forja = { 1.11, 1.088 } })[S.theme]
  local mark = f:CreateTexture(nil, "OVERLAY")
  mark:SetTexture(S.TemaPath("casilla_si")); mark:SetWidth(18 * grow[1]); mark:SetHeight(18 * grow[2])
  mark:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0)
  mark:Hide()
  f.box, f.mark = box, mark
  f.label = S.Text(f, 12, COL.text)
  f.label:SetPoint("LEFT", box, "RIGHT", 8, 0)
  f.label:SetPoint("RIGHT", f, "RIGHT", 0, 0)
  f.label:SetText(label or "")
  f:SetScript("OnEnter", function(self) self.label:SetTextColor(COL.gold[1], COL.gold[2], COL.gold[3], 1) end)
  f:SetScript("OnLeave", function(self) self.label:SetTextColor(COL.text[1], COL.text[2], COL.text[3], 1) end)
  function f:SetChecked(v) self.checked = v and true or false; if self.checked then self.mark:Show() else self.mark:Hide() end end
  function f:GetChecked() return self.checked end
  f:SetScript("OnClick", function(self)
    self:SetChecked(not self.checked)
    if self.onChange then self.onChange(self.checked) end
  end)
  return f
end

---------------------------------------------------------------------------
-- Campo de texto
---------------------------------------------------------------------------
function S.Edit(parent, width, height)
  local box = S.Panel(parent, COL.input, COL.border)
  box:SetWidth(width or 160)
  box:SetHeight(height or 24)
  local lit = S.Piece(box, "boton_luz", "BORDER", { add = true }); lit:SetAlpha(0.55); lit:Hide()
  local e = CreateFrame("EditBox", uname("Edit"), box)
  e:SetPoint("TOPLEFT", box, "TOPLEFT", 9, 0)
  e:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -8, 0)
  e:SetFont(S.FONT, 12, "")
  e:SetTextColor(COL.text[1], COL.text[2], COL.text[3], 1)
  e:SetAutoFocus(false)
  e:SetMaxLetters(0)
  e:SetScript("OnEscapePressed", function(self)
    if box.getValue then self:SetText(tostring(box.getValue() or "")) end
    self:ClearFocus()
  end)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEditFocusGained", function()
    if not box.plain then lit:Show() end
  end)
  e:SetScript("OnEditFocusLost", function(self)
    lit:Hide()
    if box.onCommit and not box.silent then box.onCommit(self:GetText() or "") end
  end)
  e:SetScript("OnTextChanged", function(self, user)
    if box.onTextChanged then box.onTextChanged(self:GetText() or "", user) end
  end)
  box.edit = e
  function box:SetText(t)
    self.silent = true
    self.edit:SetText(t ~= nil and tostring(t) or "")
    if self.edit.SetCursorPosition then self.edit:SetCursorPosition(0) end
    self.silent = false
  end
  function box:GetText() return self.edit:GetText() end
  function box:ClearFocus() self.edit:ClearFocus() end
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() e:SetFocus() end)
  return box
end

-- Texto gris que se ve mientras el campo está vacío
function S.Placeholder(box, text)
  local t = S.Text(box, 12, COL.muted)
  t:SetPoint("LEFT", box, "LEFT", 7, 0)
  t:SetText(text)
  box.placeholder = t
  box.edit:HookScript("OnTextChanged", function(self) if (self:GetText() or "") == "" then t:Show() else t:Hide() end end)
  return t
end

---------------------------------------------------------------------------
-- Desplazamiento con barra delgada propia
---------------------------------------------------------------------------
function S.Scroll(parent)
  local holder = CreateFrame("Frame", nil, parent)
  local sf = CreateFrame("ScrollFrame", uname("Scroll"), holder)
  sf:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
  sf:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -10, 0)
  local content = CreateFrame("Frame", nil, sf)
  content:SetWidth(100); content:SetHeight(100)
  sf:SetScrollChild(content)
  local bar = CreateFrame("Slider", uname("Bar"), holder)
  bar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
  bar:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 0, 0)
  bar:SetWidth(6)
  bar:SetOrientation("VERTICAL")
  bar:SetMinMaxValues(0, 0)
  bar:SetValue(0)
  if bar.SetValueStep then bar:SetValueStep(1) end
  local track = S.Tex(bar, "BACKGROUND", { 1, 1, 1, 0.04 })
  track:SetAllPoints(bar)
  local thumb = bar:CreateTexture(nil, "OVERLAY")
  thumb:SetTexture(FLAT)
  thumb:SetVertexColor(COL.accent[1], COL.accent[2], COL.accent[3], 0.65)
  thumb:SetWidth(6); thumb:SetHeight(40)
  bar:SetThumbTexture(thumb)
  bar:SetScript("OnValueChanged", function(self, v)
    v = v or arg1
    sf:SetVerticalScroll(v)
  end)
  local function update()
    local max = math.max(0, content:GetHeight() - sf:GetHeight())
    bar:SetMinMaxValues(0, max)
    if max <= 0 then bar:Hide(); bar:SetValue(0) else bar:Show() end
    local h = sf:GetHeight()
    local ch = math.max(h, content:GetHeight())
    thumb:SetHeight(math.max(20, h * h / ch))
  end
  holder.Update = update
  holder:EnableMouseWheel(true)
  holder:SetScript("OnMouseWheel", function(self, delta)
    delta = delta or arg1
    local min, max = bar:GetMinMaxValues()
    local v = math.max(min, math.min(max, bar:GetValue() - delta * 40))
    bar:SetValue(v)
  end)
  sf:SetScript("OnSizeChanged", function(self, w)
    w = w or self:GetWidth()
    content:SetWidth(math.max(50, w))
    update()
  end)
  holder.scroll, holder.content, holder.bar = sf, content, bar
  function holder:SetContentHeight(h) content:SetHeight(math.max(1, h)); update() end
  function holder:ScrollToTop() bar:SetValue(0) end
  return holder
end

---------------------------------------------------------------------------
-- Lista desplegable con ventana emergente compartida
---------------------------------------------------------------------------
local popup
local POPUP_ROWS, ROWH = 14, 20
local function getPopup()
  if popup then return popup end
  local catcher = CreateFrame("Button", nil, UIParent)
  catcher:SetAllPoints(UIParent)
  catcher:SetFrameStrata("FULLSCREEN_DIALOG")
  catcher:Hide()
  local p = S.Panel(catcher, COL.panel, COL.borderHi)
  p:SetFrameStrata("FULLSCREEN_DIALOG")
  p:SetFrameLevel(catcher:GetFrameLevel() + 5)
  p:EnableMouse(true)
  p:EnableMouseWheel(true)
  -- buscador para las listas largas
  p.search = S.Edit(p, 100, 20)
  p.search:SetPoint("TOPLEFT", p, "TOPLEFT", 3, -3); p.search:SetPoint("RIGHT", p, "RIGHT", -3, 0)
  S.Placeholder(p.search, L["Buscar..."])
  p.search.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); catcher:Hide() end)
  p.search.onTextChanged = function(text) if p.all then p:Filter(text) end end
  p.track = S.Tex(p, "OVERLAY", { 1, 1, 1, 0.28 }); p.track:SetWidth(3)
  p.rows = {}
  for i = 1, POPUP_ROWS do
    local r = CreateFrame("Button", nil, p)
    r:SetHeight(ROWH)
    r:SetPoint("RIGHT", p, "RIGHT", -2, 0)
    r.bar = S.Tex(r, "BACKGROUND"); r.bar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -1); r.bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -4, 1)
    local hl = S.Tex(r, "HIGHLIGHT", COL.selected)
    hl:SetAllPoints(r)
    r.sel = S.Tex(r, "BACKGROUND", { 1, 1, 1, 0.07 })
    r.sel:SetAllPoints(r)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(16); r.icon:SetHeight(16)
    r.icon:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.text = S.Text(r, 12)
    r.text:SetPoint("LEFT", r, "LEFT", 6, 0)
    r.text:SetPoint("RIGHT", r, "RIGHT", -4, 0)
    r:SetScript("OnClick", function(self)
      local dd = p.owner
      catcher:Hide()
      if dd and self.value ~= nil then dd:Choose(self.value) end
    end)
    p.rows[i] = r
  end
  local function refresh()
    local list = p.options or {}
    for i = 1, POPUP_ROWS do
      local r = p.rows[i]
      local o = list[i + p.offset]
      if o then
        r.value = o.value
        if r.wFont ~= o.font then   -- las fuentes se enseñan con su propia letra
          r.wFont = o.font
          r.text:SetFont(S.FONT, 12, "")
          if o.font then pcall(r.text.SetFont, r.text, o.font, 13, "") end
        end
        r.text:SetText(WGA.T(o.label))
        if o.bar and o.bar ~= "" then r.bar:SetTexture(o.bar); r.bar:SetVertexColor(COL.accent[1], COL.accent[2], COL.accent[3], 0.55); r.bar:Show() else r.bar:Hide() end
        if o.icon then
          r.icon:SetTexture(o.icon); r.icon:Show()
          r.text:SetPoint("LEFT", r, "LEFT", 24, 0)
        else
          r.icon:Hide(); r.text:SetPoint("LEFT", r, "LEFT", 6, 0)
        end
        if p.owner and p.owner.value == o.value then r.sel:Show() else r.sel:Hide() end
        r:Show()
      else
        r.value = nil
        r:Hide()
      end
    end
    local n = #list
    if n > POPUP_ROWS then
      local h = POPUP_ROWS * ROWH
      p.track:SetHeight(math.max(12, h * POPUP_ROWS / n))
      p.track:ClearAllPoints()
      p.track:SetPoint("TOPRIGHT", p, "TOPRIGHT", -2, -p.top - (h - math.max(12, h * POPUP_ROWS / n)) * p.offset / (n - POPUP_ROWS))
      p.track:Show()
    else p.track:Hide() end
  end
  function p:Filter(text)
    text = string.lower(C.trim(text or ""))
    if text == "" then self.options = self.all
    else
      self.options = {}
      for _, o in ipairs(self.all) do
        if string.find(string.lower(tostring(WGA.T(o.label) or "")), text, 1, true) then self.options[#self.options + 1] = o end
      end
    end
    self.offset = 0
    refresh()
  end
  p.Refresh = refresh
  p:SetScript("OnMouseWheel", function(self, delta)
    delta = delta or arg1
    local max = math.max(0, #(p.options or {}) - POPUP_ROWS)
    p.offset = math.max(0, math.min(max, p.offset - delta * 3))
    refresh()
  end)
  catcher:SetScript("OnClick", function() catcher:Hide() end)
  p.catcher = catcher
  popup = p
  return p
end

function S.Dropdown(parent, width)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(width or 160)
  b:SetHeight(24)
  S.Piece(b, "campo", "BACKGROUND", { k = 0.36 })
  b.text = S.Text(b, 12)
  b.text:SetHeight(13)
  b.text:SetPoint("LEFT", b, "LEFT", 9, 0)
  b.text:SetPoint("RIGHT", b, "RIGHT", -18, 0)
  local arrow = S.Icon(b, "abajo", 12, COL.accent)
  arrow:SetPoint("RIGHT", b, "RIGHT", -8, 0)
  S.Piece(b, "boton_luz", "HIGHLIGHT", { add = true, color = { 1, 1, 1, 0.4 } })
  b.options = {}
  function b:SetOptions(list)
    self.options = {}
    for _, o in ipairs(list or {}) do
      if type(o) == "table" and o.value ~= nil then self.options[#self.options + 1] = o
      elseif type(o) == "table" then self.options[#self.options + 1] = { value = o[1], label = o[2], icon = o[3] } end
    end
    self:SetValue(self.value)
  end
  function b:SetValue(v)
    self.value = v
    local label = v ~= nil and tostring(v) or ""
    for _, o in ipairs(self.options) do if o.value == v then label = WGA.T(o.label) break end end
    self.text:SetText(label)
  end
  function b:GetValue() return self.value end
  function b:Choose(v)
    self:SetValue(v)
    if self.onChange then self.onChange(v) end
  end
  b:SetScript("OnClick", function(self)
    local p = getPopup()
    if p.catcher:IsShown() and p.owner == self then p.catcher:Hide() return end
    p.owner = self
    p.all = nil
    p.search:SetText("")
    p.options, p.all = self.options, self.options
    local long = #self.options > POPUP_ROWS
    p.top = long and 26 or 2
    if long then p.search:Show() else p.search:Hide() end
    for i, r in ipairs(p.rows) do r:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -p.top - (i - 1) * ROWH) end
    p.offset = 0
    for i, o in ipairs(self.options) do
      if o.value == self.value and i > POPUP_ROWS then p.offset = math.min(i - 1, #self.options - POPUP_ROWS) end
    end
    local n = math.min(POPUP_ROWS, #self.options)
    p:SetWidth(math.max(self:GetWidth(), 140))
    p:SetHeight(n * ROWH + p.top + 2)
    p:ClearAllPoints()
    local bottom = self:GetBottom() or 300
    if bottom * self:GetEffectiveScale() / UIParent:GetEffectiveScale() < n * ROWH + p.top + 40 then
      p:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 0, 2)
    else
      p:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
    end
    p:SetScale(self:GetEffectiveScale() / UIParent:GetEffectiveScale())
    p.catcher:Show()
    p.Refresh()
  end)
  return b
end

---------------------------------------------------------------------------
-- Deslizador: flechas a los lados, barra que se llena y el número en el centro.
-- Se arrastra, se afina con las flechas y con clic derecho se escribe el valor.
---------------------------------------------------------------------------
-- La rueda desplaza la página; con Ctrl cambia el valor (así no se toca nada sin querer)
local function wheelToPage(self, delta)
  local p = self:GetParent()
  while p do
    if p.scroll and p.bar and p.content then p:GetScript("OnMouseWheel")(p, delta) return end
    p = p.GetParent and p:GetParent()
  end
end
function S.Slider(parent, width)
  local f = CreateFrame("Frame", nil, parent)
  f:SetWidth(width or 200)
  f:SetHeight(20)
  f.min, f.max, f.step = 0, 100, 1
  local track = CreateFrame("Frame", nil, f)
  track:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -2)
  track:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 2)
  S.Piece(track, "carril", "BACKGROUND")
  local fill = S.Tex(track, "ARTWORK")
  fill:SetTexture(S.TemaPath("carga"))
  fill:SetPoint("TOPLEFT", track, "TOPLEFT", 9, -4); fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 9, 4)
  local s = CreateFrame("Slider", uname("Slider"), track)
  s:SetOrientation("HORIZONTAL")
  s:SetAllPoints(track)
  local thumb = s:CreateTexture(nil, "OVERLAY")
  thumb:SetTexture(S.TemaPath("tirador"))
  thumb:SetWidth(S.theme == "forja" and 21 or 14); thumb:SetHeight(S.theme == "forja" and 25 or 24)
  s:SetThumbTexture(thumb)
  s:EnableMouseWheel(true)
  -- el valor va encima, a la derecha: así el tirador nunca lo tapa
  local num = S.Text(s, 12, COL.accent)
  num:SetJustifyH("RIGHT")
  num:SetPoint("BOTTOMRIGHT", track, "TOPRIGHT", 0, 3)
  num:SetShadowColor(0, 0, 0, 1); num:SetShadowOffset(1, -1)
  local edit = S.Edit(f, 60, 20)
  edit:SetAllPoints(track)
  edit:SetFrameLevel(s:GetFrameLevel() + 5)
  edit.edit:SetJustifyH("CENTER")
  edit:Hide()
  f.slider, f.editBox = s, edit
  local function round(v)
    local st = f.step or 1
    if st <= 0 then return v end
    return math.floor(v / st + 0.5) * st
  end
  local function fmt(v)
    if f.percent then return string.format("%d%%", v * 100 + 0.5) end
    if (f.step or 1) >= 1 then return tostring(math.floor(v + 0.5)) end
    return string.format("%.2f", v)
  end
  local function paint()
    local v = f.value or 0
    num:SetText(fmt(v) .. (f.unit or ""))
    local span = f.max - f.min
    local k = span > 0 and math.max(0, math.min(1, (v - f.min) / span)) or 0
    k = math.max(0.02, k)
    fill:SetWidth(k * math.max(1, (track:GetWidth() or 100) - 18)); fill:SetTexCoord(0, k, 0, 1)
  end
  track:SetScript("OnSizeChanged", paint)
  function f:SetRange(min, max, step)
    self.min, self.max, self.step = min, max, step or 1
    self.updating = true
    s:SetMinMaxValues(min, max)
    if s.SetValueStep then s:SetValueStep(step or 1) end
    self.updating = false
  end
  function f:SetValue(v)
    v = tonumber(v) or 0
    self.value = v
    self.updating = true
    s:SetValue(math.max(self.min, math.min(self.max, v)))
    self.updating = false
    edit:Hide()
    paint()
  end
  function f:GetValue() return self.value end
  local function change(v)
    f:SetValue(v)
    if f.onChange then f.onChange(v) end
  end
  s:SetScript("OnValueChanged", function(self, v)
    v = v or arg1
    if f.updating then return end
    v = round(v)
    if v == f.value then return end
    f.value = v
    paint()
    if f.onChange then f.onChange(v) end
  end)
  local function nudge(dir)
    local st = (f.step or 1) * ((IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1)
    change(round(math.max(f.min, math.min(f.max, (f.value or 0) + dir * st))))
  end
  s:SetScript("OnMouseWheel", function(self, delta)
    delta = delta or arg1
    if IsControlKeyDown and IsControlKeyDown() then nudge(delta > 0 and 1 or -1) else wheelToPage(self, delta) end
  end)
  s:SetScript("OnMouseUp", function(self, button)
    if (button or arg1) ~= "RightButton" then return end
    edit:SetText(fmt(f.value or 0))
    edit:Show(); edit.edit:SetFocus(); edit.edit:HighlightText()
  end)
  S.Tooltip(s, L["Ajustar"], L["Arrastra la barra o usa las flechas (con Mayús, de diez en diez). Clic derecho para escribir el valor. Ctrl + rueda para afinar."])
  edit.onCommit = function(text)
    local raw = string.gsub(text or "", "[%%%s]", "")
    raw = string.gsub(raw, ",", ".")
    local v = tonumber(raw)
    edit:Hide()
    if v then if f.percent then v = v / 100 end change(v) end
  end
  for _, d in ipairs({ { "izquierda", -1, "LEFT" }, { "derecha", 1, "RIGHT" } }) do
    local b = S.Glyph(f, d[1], 10)
    b:SetWidth(16); b:SetHeight(20)
    b:SetPoint(d[3], f, d[3], 0, 0)
    -- mantener pulsado repite
    b:SetScript("OnMouseDown", function(self) nudge(d[2]); self.hold = 0.35
      self:SetScript("OnUpdate", function(me, el) me.hold = me.hold - (el or arg1 or 0); if me.hold <= 0 then me.hold = 0.05; nudge(d[2]) end end) end)
    b:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
  end
  return f
end

---------------------------------------------------------------------------
-- Color (con opacidad)
---------------------------------------------------------------------------
function S.Color(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(44); b:SetHeight(20)
  S.Backdrop(b, COL.input, COL.border)
  local checker = S.Tex(b, "BACKGROUND", { 0.3, 0.3, 0.3, 1 })
  checker:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
  checker:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  b.swatch = S.Tex(b, "ARTWORK", { 1, 1, 1, 1 })
  b.swatch:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
  b.swatch:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  function b:SetColor(c)
    self.color = { c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1 }
    C.SetColorTexture(self.swatch, self.color[1], self.color[2], self.color[3], self.color[4])
  end
  b:SetScript("OnClick", function(self)
    local c = self.color or { 1, 1, 1, 1 }
    local r0, g0, b0, a0 = c[1], c[2], c[3], c[4]
    local function apply(r, g, bb, a)
      self:SetColor({ r, g, bb, a })
      if self.onChange then self.onChange(self.color) end
    end
    ColorPickerFrame.func, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = nil, nil, nil
    ColorPickerFrame.hasOpacity = true
    ColorPickerFrame.opacity = 1 - (a0 or 1)
    ColorPickerFrame:SetColorRGB(r0, g0, b0)
    ColorPickerFrame.previousValues = { r0, g0, b0, a0 }
    local function current()
      local r, g, bb = ColorPickerFrame:GetColorRGB()
      local a = OpacitySliderFrame and (1 - (OpacitySliderFrame:GetValue() or 0)) or 1
      apply(r, g, bb, a)
    end
    ColorPickerFrame.func = current
    ColorPickerFrame.opacityFunc = current
    ColorPickerFrame.cancelFunc = function() apply(r0, g0, b0, a0) end
    ColorPickerFrame:Hide()
    ColorPickerFrame:Show()
  end)
  return b
end

---------------------------------------------------------------------------
-- Editor de varias líneas (para código y textos largos)
---------------------------------------------------------------------------
function S.MultiEdit(parent, height)
  local box = S.Panel(parent, COL.input, COL.border)
  box:SetHeight(height or 120)
  local scroll = S.Scroll(box)
  scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 6, -6)
  scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -4, 6)
  local e = CreateFrame("EditBox", uname("Multi"), scroll.content)
  e:SetMultiLine(true)
  e:SetAutoFocus(false)
  e:SetMaxLetters(0)
  e:SetFont(S.FONT, 12, "")
  e:SetTextColor(0.85, 0.92, 1, 1)
  e:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", 0, 0)
  e:SetWidth(300)
  e:SetHeight(height or 120)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  e:SetScript("OnTabPressed", function(self) self:Insert("  ") end)
  e:SetScript("OnEditFocusLost", function(self)
    if box.onCommit and not box.silent then box.onCommit(self:GetText() or "") end
  end)
  e:SetScript("OnTextChanged", function(self, user)
    local lines = 1
    for _ in string.gmatch(self:GetText() or "", "\n") do lines = lines + 1 end
    local h = math.max(scroll:GetHeight(), lines * 14 + 10)
    self:SetHeight(h)
    scroll:SetContentHeight(h)
    if box.gutter and box.gutterLines ~= lines then
      box.gutterLines = lines
      local t = {}
      for i = 1, lines do t[i] = tostring(i) end
      box.gutter:SetText(table.concat(t, "\n"))
      box.gutter:SetHeight(h)
    end
    if box.onTextChanged then box.onTextChanged(self:GetText() or "", user) end
  end)
  e:SetScript("OnCursorChanged", function(self, x, y, w, h)
    y = y or arg2
    if not y then return end
    local sf = scroll.scroll
    local top = -y
    local cur = sf:GetVerticalScroll()
    local view = sf:GetHeight()
    if top < cur then scroll.bar:SetValue(top)
    elseif top + (h or 14) > cur + view then scroll.bar:SetValue(top + (h or 14) - view) end
  end)
  scroll.content:SetScript("OnSizeChanged", function(self, w) e:SetWidth(math.max(50, (w or self:GetWidth()) - 4)) end)
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() e:SetFocus() end)
  scroll:SetScript("OnMouseDown", function() e:SetFocus() end)
  box.edit, box.scroll = e, scroll
  -- números de línea para el editor de código
  function box:EnableLineNumbers()
    if self.gutter then return end
    local g = scroll.content:CreateFontString(nil, "OVERLAY")
    g:SetFont(S.FONT, 12, "")
    g:SetTextColor(0.45, 0.5, 0.6, 1)
    g:SetJustifyH("RIGHT")
    g:SetJustifyV("TOP")
    g:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", 0, 0)
    g:SetWidth(26)
    self.gutter = g
    e:ClearAllPoints()
    e:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", 32, 0)
    self.gutterLines = nil
  end
  function box:SetText(t)
    self.silent = true
    self.edit:SetText(t or "")
    self.silent = false
  end
  function box:GetText() return self.edit:GetText() end
  return box
end

---------------------------------------------------------------------------
-- Pestañas
---------------------------------------------------------------------------
function S.Tabs(parent, onSelect)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetHeight(36)
  bar.buttons = {}
  local line = S.Tex(bar, "BACKGROUND", { 1, 1, 1, 0.10 })
  line:SetHeight(1)
  line:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
  line:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
  function bar:SetTabs(list)
    for _, b in ipairs(self.buttons) do b:Hide() end
    for i, t in ipairs(list) do
      local b = self.buttons[i]
      if not b then
        b = CreateFrame("Button", nil, self)
        b:SetHeight(36)
        b.plate = S.Piece(b, "pestana", "BACKGROUND", { k = 0.42, l = -2, r = -2, t = -1 })
        b.icon = S.Icon(b, "info", 20, COL.muted, "ARTWORK")
        b.icon:SetPoint("LEFT", b, "LEFT", 13, -1)
        b.text = S.Text(b, 13, COL.text)
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)
        b.count = S.Text(b, 9, COL.accent)
        b.count:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", -4, 4)
        local hl = S.Tex(b, "HIGHLIGHT", { 1, 1, 1, 0.05 })
        hl:SetAllPoints(b)
        b:SetScript("OnClick", function(self) bar:Select(self.key) end)
        S.Tooltip(b)
        self.buttons[i] = b
      end
      b.key, b.name, b.tipTitle, b.tipText = t[1], t[2], t[2], t[4]
      b.icon:SetTexture(S.IconPath(t[3] or "info"))
      b.text:SetText(t[2])
      b:Show()
    end
    self.count = #list
    self:Arrange()
  end
  -- si caben todos los nombres se enseñan; si no, solo el de la elegida
  function bar:Arrange()
    local full = 0
    for i = 1, self.count or 0 do full = full + 56 + (self.buttons[i].text:GetStringWidth() or 60) end
    local all = full <= (self:GetWidth() or 0)
    local x = 0
    for i = 1, self.count or 0 do
      local b = self.buttons[i]
      local named = all or b.key == self.selected
      local w = 46
      if named then b.text:Show(); w = 56 + (b.text:GetStringWidth() or 60) else b.text:Hide() end
      b:SetWidth(w)
      b:ClearAllPoints()
      b:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", x, 0)
      x = x + w
    end
  end
  function bar:SetCount(key, n)
    for i = 1, self.count or 0 do if self.buttons[i].key == key then self.buttons[i].count:SetText((n or 0) > 0 and tostring(n) or "") end end
  end
  bar:SetScript("OnSizeChanged", function(self) self:Arrange() end)
  function bar:Select(key, silent)
    self.selected = key
    for i = 1, self.count or 0 do
      local b = self.buttons[i]
      if b.key == key then
        b.plate:Set("pestana_sel"); b.text:SetTextColor(1, 1, 1, 1); b.icon:SetVertexColor(COL.accent[1], COL.accent[2], COL.accent[3], 1)
      else
        b.plate:Set("pestana"); b.text:SetTextColor(COL.muted[1], COL.muted[2], COL.muted[3], 1); b.icon:SetVertexColor(COL.muted[1], COL.muted[2], COL.muted[3], 1)
      end
    end
    self:Arrange()
    if not silent and onSelect then onSelect(key) end
  end
  return bar
end

---------------------------------------------------------------------------
-- Menú contextual (clic derecho)
---------------------------------------------------------------------------
-- Un elemento con «sub» abre otra lista en el mismo sitio; las listas largas van por páginas (clic o rueda).
local menu
local MENU_ROWS = 14
local function menuPage(items, page)
  local head, rest = {}, {}
  for _, it in ipairs(items) do local to = (it.isTitle or it.back) and head or rest; to[#to + 1] = it end
  if #rest <= MENU_ROWS + 1 then return items end
  local pages = math.ceil(#rest / MENU_ROWS)
  page = (page - 1) % pages + 1
  local out = {}
  for _, it in ipairs(head) do out[#out + 1] = it end
  for i = (page - 1) * MENU_ROWS + 1, math.min(#rest, page * MENU_ROWS) do out[#out + 1] = rest[i] end
  out[#out + 1] = { label = string.format(L["Página %d de %d"], page, pages), turn = page + 1 }
  return out, page
end
function S.ShowMenu(items, stay, page)
  S.Ready()
  local source, current = items, nil
  items, current = menuPage(items, page or 1)
  if not menu then
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    catcher:SetScript("OnClick", function(self) self:Hide() end)
    local p = S.Panel(catcher, COL.panel, COL.borderHi)
    p:SetFrameStrata("FULLSCREEN_DIALOG")
    p:SetFrameLevel(catcher:GetFrameLevel() + 5)
    p:EnableMouse(true)
    p.rows = {}
    p.catcher = catcher
    p:SetClampedToScreen(true)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(self, delta) if self.page then S.ShowMenu(self.source, true, self.page - (delta or arg1 or 0)) end end)
    menu = p
  end
  local p = menu
  p.source, p.page = source, current
  local width = 180
  for i, it in ipairs(items) do
    local r = p.rows[i]
    if not r then
      r = CreateFrame("Button", nil, p)
      r:SetHeight(20)
      r.hl = S.Tex(r, "HIGHLIGHT", COL.selected)
      r.hl:SetAllPoints(r)
      r.text = S.Text(r, 12)
      r.text:SetPoint("LEFT", r, "LEFT", 10, 0)
      r.go = S.Icon(r, "derecha", 10, COL.accent)
      r.go:SetPoint("RIGHT", r, "RIGHT", -8, 0)
      p.rows[i] = r
    end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", p, "TOPLEFT", 6, -7 - (i - 1) * 20)
    r:SetPoint("RIGHT", p, "RIGHT", -6, 0)
    if it.sub or it.turn then r.go:Show() else r.go:Hide() end
    r.text:SetText(it.label or "")
    if it.isTitle then
      r.text:SetTextColor(COL.accent2[1], COL.accent2[2], COL.accent2[3], 1)
      r:EnableMouse(false)
    elseif it.disabled then
      r.text:SetTextColor(COL.muted[1], COL.muted[2], COL.muted[3], 1)
      r:EnableMouse(false)
    else
      local c = it.danger and COL.danger or (it.back or it.turn) and COL.muted or COL.text
      r.text:SetTextColor(c[1], c[2], c[3], 1)
      r:EnableMouse(true)
    end
    r:SetScript("OnClick", function()
      if it.turn then S.ShowMenu(source, true, it.turn) return end
      if it.back then S.ShowMenu(it.back, true) return end
      if it.sub then
        local list = { { label = it.label, isTitle = true }, { label = L["Volver"], back = source } }
        for _, s in ipairs(it.sub) do list[#list + 1] = s end
        S.ShowMenu(list, true)
        return
      end
      p.catcher:Hide()
      if it.func then it.func() end
    end)
    width = math.max(width, (r.text:GetStringWidth() or 100) + 54)
    r:Show()
  end
  for i = #items + 1, #p.rows do p.rows[i]:Hide() end
  p:SetWidth(width)
  p:SetHeight(#items * 20 + 14)
  local scale = UIParent:GetEffectiveScale()
  if not (stay and p.catcher:IsShown()) then
    local x, y = GetCursorPosition()
    p.px, p.py = x / scale, y / scale
  end
  -- entero dentro de la pantalla
  local x = math.max(0, math.min(p.px, UIParent:GetWidth() - width))
  local y = math.min(UIParent:GetHeight(), math.max(p.py, #items * 20 + 14))
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
  p.catcher:Show()
end
