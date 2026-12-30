-- WarGames Auras - constructor de formularios de opciones a partir de listas
WGAuras = WGAuras or {}
local WGA = WGAuras
local S = WGA.Skin
local C = WGA.Compat
local COL = S.colors
local L = WGA.L

local Form = {}
WGA.Form = Form
Form.__index = Form

local GAP_X, GAP_Y, LABEL_H = 14, 8, 15

function Form.New(scroll)
  local f = setmetatable({ scroll = scroll, content = scroll.content, pools = {}, used = {} }, Form)
  return f
end

---------------------------------------------------------------------------
-- Creación de celdas (reutilizables)
---------------------------------------------------------------------------
local makers = {}

local function labelled(parent)
  local cell = CreateFrame("Frame", nil, parent)
  cell.label = S.Text(cell, 11, COL.muted)
  cell.label:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
  cell.label:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  return cell
end

-- Título de sección: un clic la pliega o la abre
makers.header = function(parent)
  local cell = CreateFrame("Button", nil, parent)
  S.Ready()
  S.Piece(cell, "seccion", "BACKGROUND", { l = 6, r = 6 })
  local hl = S.Art(cell, "halo", "HIGHLIGHT", { COL.accent[1], COL.accent[2], COL.accent[3], 0.35 }, true)
  hl:SetPoint("TOPLEFT", cell, "TOPLEFT", 60, 4); hl:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -60, -4)
  cell.text = S.Text(cell, 14, COL.gold, S.FONT_EPIC)
  cell.text:SetJustifyH("CENTER")
  cell.text:SetShadowColor(0, 0, 0, 1); cell.text:SetShadowOffset(1, -1)
  cell.text:SetPoint("CENTER", cell, "CENTER", 8, 0)
  cell.arrow = S.Icon(cell, "abajo", 12, COL.accent)
  cell.arrow:SetPoint("RIGHT", cell.text, "LEFT", -7, 0)
  return cell
end
makers.desc = function(parent)
  local cell = CreateFrame("Frame", nil, parent)
  cell.text = S.Text(cell, 11, COL.muted)
  cell.text:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
  cell.text:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  if cell.text.SetWordWrap then cell.text:SetWordWrap(true) end
  return cell
end
makers.toggle = function(parent)
  local cell = CreateFrame("Frame", nil, parent)
  cell.check = S.Check(cell, "")
  cell.check:SetPoint("LEFT", cell, "LEFT", 0, 0)
  cell.check:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  return cell
end
makers.input = function(parent)
  local cell = labelled(parent)
  cell.edit = S.Edit(cell, 100)
  cell.edit:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -LABEL_H)
  cell.edit:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  return cell
end
makers.icon = function(parent)
  local cell = labelled(parent)
  cell.preview = S.Panel(cell, COL.input, COL.border)
  cell.preview:SetWidth(22); cell.preview:SetHeight(22)
  cell.preview:SetPoint("TOPRIGHT", cell, "TOPRIGHT", 0, -LABEL_H)
  cell.tex = cell.preview:CreateTexture(nil, "ARTWORK")
  cell.tex:SetPoint("TOPLEFT", cell.preview, "TOPLEFT", 1, -1)
  cell.tex:SetPoint("BOTTOMRIGHT", cell.preview, "BOTTOMRIGHT", -1, 1)
  cell.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  cell.edit = S.Edit(cell, 100)
  cell.edit:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -LABEL_H)
  cell.edit:SetPoint("RIGHT", cell.preview, "LEFT", -4, 0)
  return cell
end
makers.range = function(parent)
  local cell = labelled(parent)
  cell.slider = S.Slider(cell, 100)
  cell.slider:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -LABEL_H)
  cell.slider:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  return cell
end
makers.select = function(parent)
  local cell = labelled(parent)
  cell.dropdown = S.Dropdown(cell, 100)
  cell.dropdown:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -LABEL_H)
  cell.dropdown:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  return cell
end
makers.color = function(parent)
  local cell = CreateFrame("Frame", nil, parent)
  cell.color = S.Color(cell)
  cell.color:SetPoint("LEFT", cell, "LEFT", 0, 0)
  cell.label = S.Text(cell, 12, COL.text)
  cell.label:SetPoint("LEFT", cell.color, "RIGHT", 8, 0)
  cell.label:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
  return cell
end
makers.code = function(parent)
  local cell = labelled(parent)
  cell.multi = S.MultiEdit(cell, 120)
  cell.multi:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, -LABEL_H)
  cell.multi:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 0, 0)
  cell.multi:EnableLineNumbers()
  cell.err = S.Text(cell, 11, COL.danger)
  cell.err:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -170, 0)
  cell.err:SetJustifyH("RIGHT")
  -- herramientas del editor: ordenar sangría, comprobar y fragmentos
  local function tool(label, x, fn, tip)
    local b = S.Button(cell, label, 52, 16)
    b:SetPoint("TOPRIGHT", cell, "TOPRIGHT", x, 1)
    b:SetScript("OnClick", fn)
    if tip then S.Tooltip(b, label, tip) end
    return b
  end
  tool(L["Orden"], 0, function()
    local t = WGA.IndentLua(cell.multi:GetText() or "")
    cell.multi.edit:SetText(t)
    if cell.multi.onCommit then cell.multi.onCommit(t) end
  end, L["Ordena la sangría del código."])
  tool(L["Revisar"], -56, function()
    local ok, err = WGA.CheckLua(cell.multi:GetText() or "")
    cell.err:SetText(ok and L["Sin errores de escritura"] or tostring(err))
    cell.err:SetTextColor(ok and COL.ok[1] or COL.danger[1], ok and COL.ok[2] or COL.danger[2], ok and COL.ok[3] or COL.danger[3], 1)
  end, L["Busca errores de escritura sin ejecutar el código."])
  tool(L["Fragm."], -112, function() WGA.ShowSnippets(cell.multi) end, L["Inserta o guarda fragmentos de código."])
  return cell
end
makers.buttons = function(parent)
  local cell = CreateFrame("Frame", nil, parent)
  cell.btns = {}
  return cell
end
-- Elemento plegable (texto, brillo, activador, condición...) con sus botones a la derecha
makers.group = function(parent)
  local cell = S.Panel(parent, { 0, 0, 0, 0.22 }, { 0.30, 0.32, 0.38, 0.8 })
  cell.head = CreateFrame("Button", nil, cell)
  cell.head:SetPoint("TOPLEFT", cell, "TOPLEFT", 1, -1); cell.head:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -1, -1)
  cell.head:SetHeight(28)
  S.Piece(cell.head, "fila", "BACKGROUND", { k = 0.30 })
  local hl = S.Tex(cell.head, "HIGHLIGHT", { 1, 1, 1, 0.05 })
  hl:SetAllPoints(cell.head)
  cell.arrow = S.Icon(cell.head, "abajo", 11, COL.accent)
  cell.arrow:SetPoint("LEFT", cell.head, "LEFT", 9, 0)
  cell.title = S.Text(cell.head, 13, COL.text, S.FONT_TITLE)
  cell.title:SetPoint("LEFT", cell.arrow, "RIGHT", 8, 0)
  cell.sub = S.Text(cell.head, 11, COL.muted)
  cell.sub:SetPoint("LEFT", cell.title, "RIGHT", 8, 0)
  cell.btns = {}
  cell.glyphs = {}
  return cell
end

---------------------------------------------------------------------------
-- Pool
---------------------------------------------------------------------------
function Form:Acquire(kind, parent)
  self.pools[kind] = self.pools[kind] or {}
  local cell = table.remove(self.pools[kind])
  if not cell then cell = makers[kind](parent) end
  cell:SetParent(parent)
  cell.kind = kind
  cell:ClearAllPoints()
  cell:Show()
  self.used[#self.used + 1] = cell
  return cell
end

function Form:ReleaseAll()
  for _, cell in ipairs(self.used) do
    if cell.edit then cell.edit:ClearFocus(); cell.edit.onCommit = nil; cell.edit.onTextChanged = nil end
    if cell.multi then cell.multi.edit:ClearFocus(); cell.multi.onCommit = nil end
    if cell.check then cell.check.onChange = nil end
    if cell.slider then cell.slider.onChange = nil end
    if cell.dropdown then cell.dropdown.onChange = nil end
    if cell.color then cell.color.onChange = nil end
    if cell.glyphs then for _, b in ipairs(cell.glyphs) do b:Hide(); b:SetScript("OnClick", nil) end end
    if cell.head then cell.head:SetScript("OnClick", nil) end
    if cell.btns then for _, b in ipairs(cell.btns) do b:Hide(); b:SetScript("OnClick", nil) end end
    cell:Hide()
    table.insert(self.pools[cell.kind], cell)
  end
  C.wipe(self.used)
end

---------------------------------------------------------------------------
-- Dibujar
---------------------------------------------------------------------------
local HEIGHTS = { header = 30, toggle = 24, input = 40, icon = 40, range = 40, select = 40, color = 24, buttons = 30 }

local function value(spec)
  if spec.get then return spec.get() end
  return nil
end

local function makeBtn(form, cell, i, def)
  local b = cell.btns[i]
  if not b then b = S.Button(cell, "", 80, 26); cell.btns[i] = b end
  b.label:SetText(def.label or "")
  b:SetStyle(def.style)
  b:SetWidth(def.width or math.max(60, (b.label:GetStringWidth() or 40) + 30))
  b.iconShift = nil
  S.ButtonIcon(b, def.icon)
  if def.icon and def.label and def.label ~= "" then b:SetWidth(b:GetWidth() + 18) end
  b:SetScript("OnClick", function() if def.func then def.func() end end)
  if def.tip then S.Tooltip(b, def.label, def.tip) else b.tipTitle = nil end
  b:Show()
  return b
end

-- Las acciones de un elemento van como iconos
local function makeGlyph(cell, i, def)
  local b = cell.glyphs[i]
  if not b then b = S.Glyph(cell.head, "info", 14, " "); cell.glyphs[i] = b end
  b:SetGlyph(def.icon)
  b.danger = def.style == "danger"
  b.tipTitle, b.tipText = def.tip or def.label, nil
  b:Paint()
  b:SetScript("OnClick", function() GameTooltip:Hide(); def.func() end)
  b:Show()
  return b
end

-- Lo que está plegado o abierto. Las secciones se recuerdan entre sesiones; los elementos, solo en esta.
Form.opened = {}
local OPEN_FIRST = { [L["Tamaño y posición"]] = true, [L["Subelementos"]] = true, [L["Activadores"]] = true }
function Form:SectionOpen(label, first)
  local saved = self.sections and self.sections[(self.tab or "") .. ":" .. label]
  if saved ~= nil then return saved end
  if self.tab ~= "display" then return true end
  return first or OPEN_FIRST[label] or false
end
function Form:GroupOpen(spec)
  local v = Form.opened[(self.owner or "") .. "\0" .. (spec.key or spec.label)]
  if v ~= nil then return v end
  return not spec.closed
end
function Form.Open(owner, key) Form.opened[owner .. "\0" .. key] = true end

function Form:Fill(cell, spec, width)
  local kind = cell.kind
  local h = HEIGHTS[kind] or 24
  local form = self
  local function changed(v)
    if spec.set then spec.set(v) end
    if spec.rebuild and form.onRebuild then form.onRebuild() end
  end
  if kind == "header" then
    cell.text:SetText(WGA.T(spec.label) or "")
    cell.arrow:SetTexture(S.IconPath(spec.isOpen and "abajo" or "derecha"))
    h = S.metrics[S.theme].head
    cell:SetScript("OnClick", function()
      if form.sections then form.sections[(form.tab or "") .. ":" .. spec.label] = not spec.isOpen end
      if form.onRebuild then form.onRebuild() end
    end)
  elseif kind == "desc" then
    cell.text:SetWidth(width)
    cell.text:SetText(WGA.T(spec.label) or "")
    h = math.max(14, (cell.text:GetStringHeight() or 14) + 4)
  elseif kind == "toggle" then
    cell.check.label:SetText(WGA.T(spec.label) or "")
    cell.check:SetChecked(value(spec))
    cell.check.onChange = changed
    if spec.desc then S.Tooltip(cell.check, spec.label, spec.desc) else cell.check.tipTitle = nil end
  elseif kind == "input" or kind == "icon" then
    cell.label:SetText(WGA.T(spec.label) or "")
    local v = value(spec)
    cell.edit:SetText(v ~= nil and tostring(v) or "")
    cell.edit.getValue = spec.get
    cell.edit.onCommit = function(text)
      if spec.numeric then
        local n = tonumber(text)
        if not n then cell.edit:SetText(tostring(value(spec) or "")) return end
        if n ~= value(spec) then changed(n) end
      elseif text ~= value(spec) then
        changed(text)
      end
    end
    if kind == "icon" then
      local function preview(t) cell.tex:SetTexture((spec.preview and spec.preview(t)) or t ~= "" and t or WGA.QUESTION_ICON) end
      preview(v or "")
      cell.edit.onTextChanged = function(t) preview(t) end
    end
    if spec.desc then S.Tooltip(cell.edit, spec.label, spec.desc) end
  elseif kind == "range" then
    cell.label:SetText(WGA.T(spec.label) or "")
    cell.slider.percent, cell.slider.unit = spec.percent, spec.unit
    cell.slider:SetRange(spec.min or 0, spec.max or 100, spec.step or 1)
    cell.slider:SetValue(value(spec) or 0)
    cell.slider.onChange = changed
  elseif kind == "select" then
    cell.label:SetText(WGA.T(spec.label) or "")
    local opts = spec.options
    if type(opts) == "function" then opts = opts() end
    cell.dropdown:SetOptions(opts)
    cell.dropdown:SetValue(value(spec))
    cell.dropdown.onChange = changed
    if spec.desc then S.Tooltip(cell.dropdown, spec.label, spec.desc) end
  elseif kind == "color" then
    cell.label:SetText(WGA.T(spec.label) or "")
    cell.color:SetColor(value(spec) or { 1, 1, 1, 1 })
    cell.color.onChange = function(c) changed({ c[1], c[2], c[3], c[4] }) end
  elseif kind == "code" then
    h = (spec.height or 120) + LABEL_H
    cell.label:SetText(WGA.T(spec.label) or "")
    cell.multi:SetText(value(spec) or "")
    cell.multi.onCommit = function(text) if text ~= value(spec) then changed(text) end end
    cell.err:SetText(spec.error and spec.error() or "")
  elseif kind == "buttons" then
    local x, y = 0, 0
    local cols = spec.grid and math.max(1, spec.grid) or nil
    for i, def in ipairs(spec.list or {}) do
      local b = makeBtn(self, cell, i, def)
      b:ClearAllPoints()
      if cols then
        local w = math.floor((width - (cols - 1) * 4) / cols)
        b:SetWidth(w)
        b:SetPoint("TOPLEFT", cell, "TOPLEFT", ((i - 1) % cols) * (w + 4), -math.floor((i - 1) / cols) * 30)
        h = (math.floor((i - 1) / cols) + 1) * 30
      elseif x > 0 and x + b:GetWidth() > width then
        x, y = 0, y + 30
        h = y + 30
      end
      if not cols then
      b:SetPoint("TOPLEFT", cell, "TOPLEFT", x, -y - 2)
      x = x + b:GetWidth() + 6
      end
    end
  end
  cell:SetHeight(h)
  return h
end

-- specs: lista; ancho completo o "half" (por defecto los controles cortos)
function Form:Layout(parent, specs, x0, y0, width)
  local y = y0
  local col = 0
  local rowH = 0
  local half = math.floor((width - GAP_X) / 2)
  local skip, headers = false, 0
  for _, spec in ipairs(specs) do
    if spec.type == "header" and parent == self.content then
      headers = headers + 1
      spec.isOpen = self:SectionOpen(spec.label, headers == 1)
      skip = false
    end
    if spec.hidden or skip then
      -- nada
    elseif spec.type == "group" then
      if col == 1 then y = y + rowH + GAP_Y; col = 0; rowH = 0 end
      local cell = self:Acquire("group", parent)
      cell.title:SetText(WGA.T(spec.label) or "")
      cell.sub:SetText(spec.sub or "")
      local open = self:GroupOpen(spec)
      cell.arrow:SetTexture(S.IconPath(open and "abajo" or "derecha"))
      local owner = self.owner or ""
      cell.head:SetScript("OnClick", function()
        Form.opened[owner .. "\0" .. (spec.key or spec.label)] = not open
        if self.onRebuild then self.onRebuild() end
      end)
      local right = -6
      for i = #(spec.actions or {}), 1, -1 do
        local def = spec.actions[i]
        local b
        if def.icon then b = makeGlyph(cell, i, def) else b = makeBtn(self, cell, i, def); b:SetHeight(20) end
        b:SetFrameLevel(cell.head:GetFrameLevel() + 2)
        b:ClearAllPoints()
        b:SetPoint("RIGHT", cell.head, "RIGHT", right, 0)
        right = right - b:GetWidth() - 2
      end
      cell:SetPoint("TOPLEFT", parent, "TOPLEFT", x0, -y)
      cell:SetWidth(width)
      local innerH = open and self:Layout(cell, spec.children or {}, 10, 36, width - 20) or 22
      cell:SetHeight(innerH + 8)
      y = y + innerH + 8 + GAP_Y
    else
      local kind = spec.type
      local full = spec.width == "full" or kind == "header" or kind == "desc" or kind == "code" or kind == "buttons"
      if full or spec.width == "fullrow" then
        if col == 1 then y = y + rowH + GAP_Y; col = 0; rowH = 0 end
        local cell = self:Acquire(kind, parent)
        cell:SetPoint("TOPLEFT", parent, "TOPLEFT", x0, -y)
        cell:SetWidth(width)
        local h = self:Fill(cell, spec, width)
        y = y + h + GAP_Y
        if kind == "header" and spec.isOpen == false then skip = true; y = y - 3 end
      else
        local cell = self:Acquire(kind, parent)
        local cx = x0 + (col == 1 and (half + GAP_X) or 0)
        cell:SetPoint("TOPLEFT", parent, "TOPLEFT", cx, -y)
        cell:SetWidth(half)
        local h = self:Fill(cell, spec, half)
        rowH = math.max(rowH, h)
        if col == 0 then col = 1 else col = 0; y = y + rowH + GAP_Y; rowH = 0 end
      end
    end
  end
  if col == 1 then y = y + rowH + GAP_Y end
  return y
end

function Form:Render(specs)
  self:ReleaseAll()
  local width = math.max(300, (self.scroll.scroll:GetWidth() or 500) - 24)
  local h = self:Layout(self.content, specs, 12, 10, width)
  self.scroll:SetContentHeight(h + 20)
end
