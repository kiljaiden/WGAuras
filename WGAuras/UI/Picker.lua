-- WarGames Auras - buscador de hechizos e iconos (con lista propia de hechizos)
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local S = WGA.Skin
local COL = S.colors
local UI = WGA.UI

---------------------------------------------------------------------------
-- Lista de hechizos: se arma poco a poco para no congelar el juego
---------------------------------------------------------------------------
local MAX_ID = ({ [2] = 55000, [3] = 82000, [4] = 112000, [5] = 152000, [7] = 260000 })[C.major] or 82000
local cache = { list = {}, byName = {}, nextId = 1, done = false }
WGA.SpellCache = cache

local builder = CreateFrame("Frame")
builder:Hide()
builder:SetScript("OnUpdate", function(self)
  local last = math.min(MAX_ID, cache.nextId + 1500)
  for id = cache.nextId, last do
    local name, _, icon = GetSpellInfo(id)
    if name and icon and name ~= "" then
      local key = string.lower(name)
      local prev = cache.byName[key]
      if not prev then
        local e = { id = id, name = name, icon = icon, lname = key }
        cache.byName[key] = e
        cache.list[#cache.list + 1] = e
      elseif prev.icon ~= icon and not prev.alt then
        prev.alt = id
      end
    end
  end
  cache.nextId = last + 1
  if cache.nextId > MAX_ID then cache.done = true; self:Hide() end
  if self.onProgress then self.onProgress() end
end)
function WGA.BuildSpellCache()
  if not cache.done then builder:Show() end
end
-- Paso de prueba: arma la lista de una vez
function WGA.BuildSpellCacheNow(limit)
  local old = MAX_ID
  if limit then MAX_ID = limit end
  while not cache.done do builder:GetScript("OnUpdate")(builder) end
  MAX_ID = old
end

function WGA.SearchSpells(query, max)
  local out = {}
  query = string.lower(C.trim(query or ""))
  max = max or 40
  if query == "" then return out end
  local id = tonumber(query)
  if id then
    local name, _, icon = GetSpellInfo(id)
    if name then out[1] = { id = id, name = name, icon = icon } end
    return out
  end
  -- primero los que empiezan igual, luego los que lo contienen
  for _, e in ipairs(cache.list) do
    if string.sub(e.lname, 1, string.len(query)) == query then out[#out + 1] = e; if #out >= max then return out end end
  end
  for _, e in ipairs(cache.list) do
    if string.sub(e.lname, 1, string.len(query)) ~= query and string.find(e.lname, query, 1, true) then
      out[#out + 1] = e
      if #out >= max then return out end
    end
  end
  return out
end

---------------------------------------------------------------------------
-- Ventana del buscador
---------------------------------------------------------------------------
local picker
local COLS, ROWS, SIZE = 10, 4, 40
local function build()
  local parent = _G["WGAurasConfig"] or UIParent
  local p = S.Panel(parent, COL.bg, COL.borderHi)
  p:SetFrameStrata("DIALOG")
  p:SetWidth(COLS * (SIZE + 6) + 30); p:SetHeight(ROWS * (SIZE + 6) + 130)
  p:SetPoint("CENTER", parent, "CENTER", 0, 0)
  p:EnableMouse(true)
  p.title = S.Text(p, 15, COL.text, S.FONT_TITLE)
  p.title:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -12)
  p.status = S.Text(p, 11, COL.muted)
  p.status:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, -15)
  p.search = S.Edit(p, COLS * (SIZE + 6) - 6, 24)
  p.search:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -38)
  p.buttons = {}
  for i = 1, COLS * ROWS do
    local b = CreateFrame("Button", nil, p)
    b:SetWidth(SIZE); b:SetHeight(SIZE)
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", 14 + col * (SIZE + 6), -72 - row * (SIZE + 6))
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints(b)
    b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local hl = S.Tex(b, "HIGHLIGHT", COL.hover)
    hl:SetAllPoints(b)
    b:SetScript("OnClick", function(self)
      if self.entry and p.callback then p.callback(self.entry.name, self.entry.id, self.entry.icon) end
      p:Hide()
    end)
    b:SetScript("OnEnter", function(self)
      if self.entry then p.status:SetText(self.entry.name .. "  (" .. tostring(self.entry.id) .. ")") end
    end)
    p.buttons[i] = b
  end
  p.close = S.Button(p, L["Cerrar"], 110, 26)
  p.close:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -14, 12)
  p.close:SetScript("OnClick", function() p:Hide() end)
  p.hint = S.Text(p, 11, COL.muted)
  p.hint:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 14, 18)
  p.hint:SetText(L["Escribe parte del nombre o el ID del hechizo."])
  local function refresh()
    local list = WGA.SearchSpells(p.search.edit:GetText() or "", COLS * ROWS)
    for i, b in ipairs(p.buttons) do
      local e = list[i]
      b.entry = e
      if e then b.tex:SetTexture(e.icon); b:Show() else b:Hide() end
    end
    if not cache.done then
      p.status:SetText(string.format(L["Cargando hechizos... %d%%"], math.floor(cache.nextId / MAX_ID * 100)))
    elseif not list[1] then
      p.status:SetText(L["Sin resultados"])
    else
      p.status:SetText(string.format(L["%d resultados"], #list))
    end
  end
  p.refresh = refresh
  p.search.onTextChanged = function() refresh() end
  builder.onProgress = function() if p:IsShown() and (cache.nextId % 15000) < 1600 then refresh() end end
  p:Hide()
  return p
end

-- callback(nombre, id, icono)
function UI.ShowSpellPicker(callback, title)
  picker = picker or build()
  picker.callback = callback
  picker.title:SetText(title or L["Buscar hechizo"])
  WGA.BuildSpellCache()
  picker:Show()
  picker.refresh()
  return picker
end

---------------------------------------------------------------------------
-- Galería visual de texturas
---------------------------------------------------------------------------
local texPicker
function UI.ShowTexturePicker(callback)
  if not texPicker then
    local parent = _G["WGAurasConfig"] or UIParent
    local p = S.Panel(parent, COL.bg, COL.borderHi)
    p:SetFrameStrata("DIALOG")
    p:SetWidth(8 * 70 + 24); p:SetHeight(5 * 70 + 80)
    p:SetPoint("CENTER", parent, "CENTER", 0, 0)
    p:EnableMouse(true)
    p.title = S.Text(p, 15, COL.text, S.FONT_TITLE)
    p.title:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -12)
    p.title:SetText(L["Elegir textura"])
    p.status = S.Text(p, 11, COL.muted)
    p.status:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 12, 18)
    p.buttons = {}
    p.page = 1
    for i = 1, 40 do
      local b = CreateFrame("Button", nil, p)
      b:SetWidth(64); b:SetHeight(64)
      local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
      b:SetPoint("TOPLEFT", p, "TOPLEFT", 12 + col * 70, -36 - row * 70)
      local bg = S.Tex(b, "BACKGROUND", COL.panel)
      bg:SetAllPoints(b)
      b.tex = b:CreateTexture(nil, "ARTWORK")
      b.tex:SetAllPoints(b)
      local hl = S.Tex(b, "HIGHLIGHT", COL.hover)
      hl:SetAllPoints(b)
      b:SetScript("OnEnter", function(self) if self.entry then p.status:SetText(self.entry[2]) end end)
      b:SetScript("OnClick", function(self) if self.entry and p.callback then p.callback(self.entry[1]) end p:Hide() end)
      p.buttons[i] = b
    end
    p.close = S.Button(p, L["Cerrar"], 100, 26)
    p.close:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -12, 12)
    p.close:SetScript("OnClick", function() p:Hide() end)
    p.next = S.Button(p, ">", 30, 26)
    p.next:SetPoint("RIGHT", p.close, "LEFT", -6, 0)
    p.prev = S.Button(p, "<", 30, 26)
    p.prev:SetPoint("RIGHT", p.next, "LEFT", -4, 0)
    function p.refresh()
      local list = WGA.media.texture
      local pages = math.max(1, math.ceil(#list / 40))
      p.page = math.max(1, math.min(pages, p.page))
      for i, b in ipairs(p.buttons) do
        local e = list[(p.page - 1) * 40 + i]
        b.entry = e
        if e then b.tex:SetTexture(e[1]); b:Show() else b:Hide() end
      end
      p.status:SetText(string.format(L["Página %d de %d"], p.page, pages))
    end
    p.next:SetScript("OnClick", function() p.page = p.page + 1; p.refresh() end)
    p.prev:SetScript("OnClick", function() p.page = p.page - 1; p.refresh() end)
    texPicker = p
  end
  texPicker.callback = callback
  texPicker:Show()
  texPicker.refresh()
  return texPicker
end
