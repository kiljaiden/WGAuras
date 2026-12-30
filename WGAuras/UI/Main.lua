-- WarGames Auras - ventana principal de opciones
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local S = WGA.Skin
local COL = S.colors

local UI = {}
WGA.UI = UI

local win, tree, header, tabs, scroll, form, gallery, emptyView
local selected, currentTab = nil, "display"
local multi = {}      -- selección múltiple
local optionFilter = "" -- texto para buscar dentro de las opciones
local lastState       -- copia del aura antes del último cambio (para deshacer)
UI.multi = multi
local searchText = ""
local ROW_H = 44

local TYPE_NAMES = { icon = L["Icono"], bar = L["Barra"], text = L["Texto"], texture = L["Textura"], group = L["Grupo"], dynamicgroup = L["Grupo dinámico"],
  progresstexture = L["Textura de progreso"], model = L["Modelo 3D"], stopmotion = L["Animación por cuadros"] }

---------------------------------------------------------------------------
-- Icono para mostrar en la lista
---------------------------------------------------------------------------
local function iconFor(id, data)
  local states = WGA.displayStates[id]
  if states then for _, s in pairs(states) do if s.icon and not s.preview then return s.icon end end end
  if data.regionType == "group" then return "Interface\\Icons\\INV_Misc_Bag_08" end
  if data.regionType == "dynamicgroup" then return "Interface\\Icons\\Ability_Hunter_Pathfinding" end
  if data.regionType == "text" then return "Interface\\Icons\\INV_Misc_Note_01" end
  if data.regionType == "texture" or data.regionType == "stopmotion" then return data.texture end
  if data.regionType == "model" then return "Interface\\Icons\\INV_Misc_Head_Dragon_01" end
  if data.icon and data.icon ~= "" then
    local n = tonumber(data.icon)
    return n and C.SpellIcon(n) or data.icon
  end
  local t = data.triggers and data.triggers[1]
  if t then
    if t.type == "aura" then
      local l = WGA.ParseList(t.names)
      if l[1] then return C.SpellIcon(l[1].id or l[1].name) or WGA.QUESTION_ICON end
    elseif t.type == "cooldown" and t.spell ~= "" then
      local key = tonumber(t.spell) or t.spell
      if t.isItem then local _, icon = C.ItemInfo(key); return icon or WGA.QUESTION_ICON end
      return C.SpellIcon(key) or WGA.QUESTION_ICON
    end
  end
  return WGA.QUESTION_ICON
end
UI.IconFor = iconFor

---------------------------------------------------------------------------
-- Árbol de auras con buscador
---------------------------------------------------------------------------
local rows, flat = {}, {}
local refreshTree

-- busca por nombre y también por los hechizos que usa el aura
local function matches(id)
  if searchText == "" then return true end
  return string.find(WGA.SearchText(id), searchText, 1, true) ~= nil
end

local function anyLoaded(id, depth)
  local data = WGA.db.auras[id]
  if not data then return false end
  if not WGA.IsGroup(data) then return WGA.IsLoaded(id) and true or false end
  if (depth or 0) > 20 then return false end
  for _, cid in ipairs(data.controlledChildren) do if anyLoaded(cid, (depth or 0) + 1) then return true end end
  return false
end

local function subtreeMatches(id, depth)
  if matches(id) then return true end
  local data = WGA.db.auras[id]
  if data and WGA.IsGroup(data) and depth < 20 then
    for _, cid in ipairs(data.controlledChildren) do if subtreeMatches(cid, depth + 1) then return true end end
  end
  return false
end

local function buildFlat()
  C.wipe(flat)
  local db = WGA.db
  local collapsed = db.window.collapsed or {}
  db.window.collapsed = collapsed
  local function walk(list, depth, parent)
    if depth > 20 then return end
    for _, id in ipairs(list) do
      local data = db.auras[id]
      if data and subtreeMatches(id, 0) then
        local isGroup = WGA.IsGroup(data)
        flat[#flat + 1] = { id = id, depth = depth, group = isGroup, parent = parent,
          count = isGroup and #data.controlledChildren or nil }
        if isGroup and (not collapsed[id] or searchText ~= "") then walk(data.controlledChildren, depth + 1, id) end
      end
    end
  end
  -- dos secciones, como en WeakAuras: lo que está funcionando ahora y lo que no
  local on, off = {}, {}
  for _, id in ipairs(db.order) do
    if db.auras[id] and subtreeMatches(id, 0) then local t = anyLoaded(id) and on or off; t[#t + 1] = id end
  end
  for _, s in ipairs({ { "on", L["Cargadas"], on }, { "off", L["No cargadas"], off } }) do
    if #s[3] > 0 or s[1] == "on" then
      local key = "\1" .. s[1]
      flat[#flat + 1] = { section = key, title = s[2], ids = s[3] }
      if not collapsed[key] or searchText ~= "" then walk(s[3], 0, nil) end
    end
  end
end

-- Segunda línea de cada fila: qué es y qué vigila
local function describe(id, data)
  local kind = TYPE_NAMES[data.regionType] or (data.regionType == "empty" and L["Vacía"]) or data.regionType
  if WGA.IsGroup(data) then return kind .. " · " .. string.format(L["%d auras"], #data.controlledChildren) end
  local t = data.triggers and data.triggers[1]
  local what = t and (t.names or t.spell or t.spells or t.item) or nil
  if type(what) ~= "string" or what == "" then
    what = nil
    for _, o in ipairs(WGA.AvailableTriggerTypes()) do if t and (o.value or o[1]) == t.type then what = o.label or o[2] end end
  end
  return kind .. (what and (" · " .. what) or "")
end

refreshTree = function()
  if not win or not win:IsShown() then return end
  buildFlat()
  local visible = math.floor((tree.list:GetHeight() or 300) / ROW_H)
  local maxOffset = math.max(0, #flat - visible)
  tree.offset = math.max(0, math.min(tree.offset or 0, maxOffset))
  tree.bar:SetMinMaxValues(0, maxOffset)
  if maxOffset == 0 then tree.bar:Hide() else tree.bar:Show() end
  if tree.total then
    local n, on = 0, 0
    for id, d in pairs(WGA.db.auras) do if not WGA.IsGroup(d) then n = n + 1; if WGA.IsLoaded(id) then on = on + 1 end end end
    tree.total:SetText(string.format(L["%d auras, %d cargadas"], n, on))
  end
  for i = 1, #rows do
    local r = rows[i]
    local item = flat[i + tree.offset]
    if item and item.section and i <= visible then
      r.item = item
      r.name:SetText(""); r.sub:SetText(""); r.icon:Hide(); r.frame:Hide(); r.dot:Hide(); r.sel:Hide(); r.power:Hide(); r.guide:Hide(); r.child:Hide()
      r.head:SetText(item.title .. "  " .. S.Hex(COL.muted) .. #item.ids .. "|r"); r.head:Show(); r.headBg:Show(); r.base:Hide()
      r.arrow:Show(); r.arrow.icon:SetTexture(S.IconPath((WGA.db.window.collapsed[item.section] and searchText == "") and "derecha" or "abajo"))
      r.arrow:ClearAllPoints(); r.arrow:SetPoint("RIGHT", r.head, "LEFT", -2, 0)
      local all = #item.ids > 0
      for _, id in ipairs(item.ids) do if not WGA.shown[id] then all = false end end
      r.eye.active = all; r.eye:SetGlyph(all and "ojo" or "ojo_no"); r.eye:Paint(); r.eye:Show()
    elseif item and i <= visible then
      local data = WGA.db.auras[item.id]
      r.item = item
      r.head:Hide(); r.headBg:Hide(); r.base:Show(); r.icon:Show(); r.frame:Show(); r.dot:Show(); r.power:Show()
      r.name:SetText(item.id)
      r.sub:SetText(describe(item.id, data))
      r.icon:SetTexture(iconFor(item.id, data))
      local x = 8 + item.depth * 16
      r.icon:SetPoint("LEFT", r, "LEFT", x + 18, 1)
      if item.depth > 0 then r.guide:SetPoint("LEFT", r, "LEFT", x - 2, 0); r.guide:Show() else r.guide:Hide() end
      if item.group then
        r.arrow:Show(); r.child:Show()
        r.arrow:ClearAllPoints(); r.arrow:SetPoint("LEFT", r, "LEFT", x - 4, 1)
        r.arrow.icon:SetTexture(S.IconPath((WGA.db.window.collapsed[item.id] and searchText == "") and "derecha" or "abajo"))
      else r.arrow:Hide(); r.child:Hide() end
      local loaded = anyLoaded(item.id)
      local c = data.enabled and (loaded and COL.ok or COL.muted) or COL.danger
      r.dot:SetVertexColor(c[1], c[2], c[3], 1)
      local tc = data.enabled and COL.text or COL.muted
      r.name:SetTextColor(tc[1], tc[2], tc[3], 1)
      if r.icon.SetDesaturated then r.icon:SetDesaturated((not data.enabled) and 1 or nil) end
      r.power:SetColor(data.enabled and COL.ok or COL.danger)
      local seen = WGA.shown[item.id] or item.id == selected
      r.eye.active = seen; r.eye:SetGlyph(seen and "ojo" or "ojo_no"); r.eye:Paint(); r.eye:Show()
      local on = item.id == selected or multi[item.id]
      if on then r.sel:Show() else r.sel:Hide() end
      local sc = on and COL.text or COL.muted
      r.sub:SetTextColor(sc[1], sc[2], sc[3], 1)
      if on then r.name:SetTextColor(1, 1, 1, 1) end
      r:Show()
    else
      r.item = nil
      r:Hide()
    end
  end
end
UI.RefreshTree = refreshTree

local function makeRow(parent, i)
  local r = CreateFrame("Button", nil, parent)
  r:SetHeight(ROW_H)
  r:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(i - 1) * ROW_H)
  r:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local a = COL.accent
  r.base = S.Piece(r, "fila", "BACKGROUND", { k = 0.36, b = -3 })
  r.sel = S.Piece(r, "fila_sel", "BORDER", { k = 0.36, b = -3 }); r.sel:Hide()
  local hl = S.Art(r, "fila", "HIGHLIGHT", { a[1], a[2], a[3], 0.30 }, true)
  hl:SetPoint("TOPLEFT", r, "TOPLEFT", 3, -3); hl:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -3, 6)
  r.headBg = S.Piece(r, "boton", "BACKGROUND", { t = -7, b = -7 })
  r.head = S.Text(r, 13, COL.gold, S.FONT_EPIC); r.head:SetPoint("CENTER", r, "CENTER", 4, 0)
  r.head:SetShadowColor(0, 0, 0, 1); r.head:SetShadowOffset(1, -1)
  r.guide = S.Tex(r, "ARTWORK", { 1, 1, 1, 0.12 }); r.guide:SetWidth(1); r.guide:SetHeight(ROW_H)
  local function toggle()
    local key = r.item and (r.item.section or r.item.id)
    if key then WGA.db.window.collapsed[key] = not WGA.db.window.collapsed[key] or nil; refreshTree() end
  end
  r.Toggle = toggle
  r.arrow = S.Glyph(r, "abajo", 11)
  r.arrow:SetScript("OnClick", toggle)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetWidth(26); r.icon:SetHeight(26)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.frame = S.IconFrame(r, r.icon, 26)
  r.dot = S.Art(r, "pavesa", "OVERLAY", COL.ok)
  r.dot:SetWidth(18); r.dot:SetHeight(18)
  r.dot:SetPoint("CENTER", r.icon, "BOTTOMRIGHT", 0, 1)
  r.power = S.Glyph(r, "encendido", 14, L["Activar / desactivar"])
  r.power:SetPoint("RIGHT", r, "RIGHT", -8, 1)
  r.power:SetScript("OnClick", function()
    local id = r.item and r.item.id
    local data = id and WGA.GetData(id)
    if data then data.enabled = not data.enabled; WGA.Reload(id); refreshTree(); if id == selected then UI.RefreshHeader() end end
  end)
  r.eye = S.Glyph(r, "ojo", 16, L["Ver en pantalla"], L["Enseña el aura mientras esta ventana está abierta, aunque ahora no toque."])
  r.eye:SetPoint("RIGHT", r.power, "LEFT", -2, 0)
  r.eye:SetScript("OnClick", function()
    local it = r.item
    if not it then return end
    local ids = it.ids or { it.id }
    local on = false
    for _, id in ipairs(ids) do if not WGA.shown[id] then on = true end end
    for _, id in ipairs(ids) do WGA.shown[id] = on or nil end
    WGA.ReloadAll(); refreshTree()
  end)
  -- añadir dentro de este grupo
  r.child = S.Glyph(r, "mas", 13, L["Añadir un aura dentro"])
  r.child:SetPoint("RIGHT", r.eye, "LEFT", -2, 0)
  r.child:SetScript("OnClick", function() if r.item then UI.Select(r.item.id); UI.ShowGallery() end end)
  r.name = S.Text(r, 12)
  r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 11, 1)
  r.name:SetPoint("RIGHT", r.child, "LEFT", -4, 0)
  r.sub = S.Text(r, 10, COL.muted)
  r.sub:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 11, 0)
  r.sub:SetPoint("RIGHT", r.child, "LEFT", -4, 0)
  for _, fs in ipairs({ r.name, r.sub }) do fs:SetHeight(12); if fs.SetWordWrap then fs:SetWordWrap(false) end end
  r:RegisterForDrag("LeftButton")
  r:SetScript("OnDragStart", function(self) if self.item and self.item.id then UI.StartDrag(self.item.id) end end)
  r:SetScript("OnDragStop", function() UI.EndDrag() end)
  r:SetScript("OnClick", function(self, button)
    button = button or arg1
    if not self.item then return end
    if self.item.section then self.Toggle() return end
    local id = self.item.id
    if button == "RightButton" then UI.ShowRowMenu(id) return end
    if IsControlKeyDown and IsControlKeyDown() then
      if selected and not next(multi) then multi[selected] = true end
      multi[id] = not multi[id] or nil
      refreshTree()
      return
    elseif IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() and WGA.LinkToChat then
      WGA.LinkToChat(id)
      return
    elseif IsShiftKeyDown and IsShiftKeyDown() and selected then
      local a, b
      for i, it in ipairs(flat) do if it.id and it.id == selected then a = i end if it.id == id then b = i end end
      if a and b then
        C.wipe(multi)
        for i = math.min(a, b), math.max(a, b) do if flat[i].id then multi[flat[i].id] = true end end
        refreshTree()
        return
      end
    end
    C.wipe(multi)
    UI.Select(id)
  end)
  r:SetScript("OnDoubleClick", function(self)
    if self.item and self.item.group then self.Toggle() end
  end)
  return r
end

---------------------------------------------------------------------------
-- Cabecera del aura seleccionada
---------------------------------------------------------------------------
function UI.RefreshHeader()
  local data = selected and WGA.GetData(selected)
  if not data then header:Hide() return end
  header:Show()
  header.icon:SetTexture(iconFor(selected, data))
  header.name:SetText(selected)
  header.kind:Set(TYPE_NAMES[data.regionType] or L["Vacía"], COL.accent)
  local on = anyLoaded(selected)
  header.state:Set(not data.enabled and L["Apagada"] or on and L["Cargada"] or L["No cargada"], not data.enabled and COL.danger or on and COL.ok or COL.muted)
  header.enabled:SetChecked(data.enabled)
  header.sim:SetActive(WGA.sim and WGA.sim.id == selected)
  if WGA.IsGroup(data) then header.sim:Hide() else header.sim:Show() end
  tabs:SetCount("triggers", WGA.IsGroup(data) and 0 or #data.triggers)
  tabs:SetCount("conditions", #data.conditions)
  header.groupDD:Show()
  local list = { { value = "", label = L["Sin grupo"] } }
  for _, gid in ipairs(WGA.GroupTargets(selected)) do
    local g = WGA.db.auras[gid]
    list[#list + 1] = { value = gid, label = (g.regionType == "dynamicgroup" and "[D] " or "[G] ") .. gid }
  end
  header.groupDD:SetOptions(list)
  header.groupDD:SetValue(data.parent or "")
end

---------------------------------------------------------------------------
-- Pestañas y formulario
---------------------------------------------------------------------------
local function tabsFor(data)
  local all = { { "display", L["Aspecto"], "aspecto" }, { "triggers", L["Activadores"], "activadores", L["Cuándo aparece."] },
    { "conditions", L["Condiciones"], "condiciones", L["Cómo cambia según su estado."] }, { "animations", L["Animaciones"], "animaciones" },
    { "actions", L["Acciones"], "acciones", L["Sonidos, mensajes y código al aparecer o desaparecer."] }, { "load", L["Carga"], "carga", L["Para qué personaje, clase o zona funciona."] },
    { "custom", L["Opciones"], "opciones", L["Ajustes que dejó el autor del aura."] }, { "info", L["Info"], "info" } }
  if WGA.IsGroup(data) then return { all[1], all[3], all[4], all[8] } end
  return all
end

local renderForm
-- Guarda un cambio del aura elegida: deshacer, volver a cargarla y refrescar la ventana
function UI.Commit(rebuild)
  local data = selected and WGA.GetData(selected)
  if not data then return end
  if lastState then WGA.Snapshot(selected, lastState) end
  WGA.ClearRedo(selected)
  lastState = WGA.CopyTable(data)
  WGA.Normalize(data)
  WGA.Reload(selected)
  if data.parent then WGA.Reload(data.parent) end
  if rebuild then renderForm(true) end
  refreshTree()
  UI.RefreshHeader()
end
function UI.Selected() return selected end

renderForm = function(keepScroll)
  local data = selected and WGA.GetData(selected)
  if not data then return end
  local offset = keepScroll and scroll.bar:GetValue() or 0
  local ctx = { id = selected, data = data, changed = UI.Commit }
  form.tab, form.owner = currentTab, selected
  WGA.db.window.sections = WGA.db.window.sections or {}
  form.sections = WGA.db.window.sections
  local specs = WGA.Options.Build(currentTab, selected, data, ctx)
  if optionFilter and optionFilter ~= "" then specs = UI.FilterSpecs(specs, optionFilter) end
  form:Render(specs)
  if keepScroll then scroll.bar:SetValue(math.min(offset, select(2, scroll.bar:GetMinMaxValues()))) else scroll:ScrollToTop() end
end
UI.RenderForm = renderForm

-- Deja solo las opciones cuyo nombre contiene el texto buscado
function UI.FilterSpecs(specs, query)
  query = string.lower(query)
  local out = {}
  local function hit(sp) return type(sp.label) == "string" and string.find(string.lower(sp.label), query, 1, true) end
  for _, sp in ipairs(specs) do
    if sp.type == "group" then
      if hit(sp) then out[#out + 1] = sp
      else
        local kids = {}
        for _, c in ipairs(sp.children or {}) do if hit(c) then kids[#kids + 1] = c end end
        if #kids > 0 then
          local copy = {}
          for k, v in pairs(sp) do copy[k] = v end
          copy.children = kids
          out[#out + 1] = copy
        end
      end
    elseif sp.type ~= "header" and sp.type ~= "desc" and sp.type ~= "buttons" and hit(sp) then
      out[#out + 1] = sp
    end
  end
  if #out == 0 then out[1] = { type = "desc", label = L["Ninguna opción coincide con la búsqueda."] } end
  return out
end
function UI.SetOptionFilter(text) optionFilter = text or ""; renderForm(false) end

local function showView(view)
  gallery:Hide(); emptyView:Hide()
  if view ~= "options" and UI.simPanel then UI.simPanel:Hide(); if WGA.sim then WGA.StopSim() end end
  if view == "gallery" then
    header:Hide(); tabs:Hide(); scroll:Hide(); gallery:Show()
  elseif view == "empty" then
    header:Hide(); tabs:Hide(); scroll:Hide(); emptyView:Show()
  else
    tabs:Show(); scroll:Show()
  end
end

function UI.Select(id)
  local data = id and WGA.GetData(id)
  if not win then selected = data and id or nil; return end
  if not data then
    selected = nil
    WGA.previewId = nil
    showView((#WGA.db.order == 0) and "empty" or "empty")
    refreshTree()
    return
  end
  if selected ~= id then
    lastState = WGA.CopyTable(data)
    if WGA.sim and WGA.sim.id ~= id then
      local keep = not WGA.IsGroup(data)
      WGA.StopSim()
      if keep then WGA.StartSim(id) end   -- el simulador sigue al aura que miras
    end
  end
  selected = id
  WGA.db.window.selected = id
  WGA.previewId = id
  WGA.ReloadAll()
  showView("options")
  local list = tabsFor(data)
  tabs:SetTabs(list)
  local ok = false
  for _, t in ipairs(list) do if t[1] == currentTab then ok = true end end
  if not ok then currentTab = "display" end
  tabs:Select(currentTab, true)
  UI.RefreshHeader()
  if UI.RefreshSim then UI.RefreshSim() end
  renderForm(false)
  refreshTree()
end

local function targetGroup()
  local data = selected and WGA.GetData(selected)
  if not data then return nil end
  if WGA.IsGroup(data) then return selected end
  return data.parent
end
UI.TargetGroup = targetGroup

-- El centro de plantillas y herramientas (UI/Galeria.lua)
function UI.ShowGallery(category)
  showView("gallery")
  gallery:Open(category)
end
function UI.OpenTab(tab) currentTab = tab end

---------------------------------------------------------------------------
-- Diálogos de importar y exportar
---------------------------------------------------------------------------
local dialog
local function getDialog()
  if dialog then return dialog end
  local d = S.Panel(win, COL.bg, COL.borderHi)
  d:SetFrameStrata("DIALOG")
  d:SetPoint("TOPLEFT", win, "TOPLEFT", 40, -50)
  d:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -40, 30)
  d:EnableMouse(true)
  d.title = S.Text(d, 16, COL.text, S.FONT_TITLE)
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -14)
  d.hint = S.Text(d, 11, COL.muted)
  d.hint:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
  d.hint:SetPoint("RIGHT", d, "RIGHT", -16, 0)
  d.box = S.MultiEdit(d, 200)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -58)
  d.box:SetPoint("RIGHT", d, "RIGHT", -16, 0)
  d.box:SetHeight(180)
  d.info = S.Panel(d, COL.panel, COL.border)
  d.info:SetPoint("TOPLEFT", d.box, "BOTTOMLEFT", 0, -10)
  d.info:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -16, 50)
  d.infoScroll = S.Scroll(d.info)
  d.infoScroll:SetPoint("TOPLEFT", d.info, "TOPLEFT", 10, -8)
  d.infoScroll:SetPoint("BOTTOMRIGHT", d.info, "BOTTOMRIGHT", -6, 8)
  d.infoText = S.Text(d.infoScroll.content, 12, COL.text)
  d.infoText:SetPoint("TOPLEFT", d.infoScroll.content, "TOPLEFT", 0, 0)
  d.infoText:SetPoint("RIGHT", d.infoScroll.content, "RIGHT", -4, 0)
  if d.infoText.SetWordWrap then d.infoText:SetWordWrap(true) end
  d.ok = S.Button(d, L["Importar"], 130, 28, "accent")
  d.ok:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -16, 12)
  d.cancel = S.Button(d, L["Cerrar"], 110, 28)
  d.cancel:SetPoint("RIGHT", d.ok, "LEFT", -8, 0)
  d.cancel:SetScript("OnClick", function() d:Hide() end)
  d:Hide()
  dialog = d
  return d
end

local function setInfo(d, text)
  d.infoText:SetText(text)
  d.infoScroll:SetContentHeight((d.infoText:GetStringHeight() or 20) + 10)
end

local function describePackage(pkg)
  local lines = {}
  local src = pkg.source == "wa" and L["WeakAuras (convertido a WG Auras)"] or L["WG Auras"]
  lines[#lines + 1] = "|cffffd100" .. L["Nombre:"] .. "|r " .. tostring(pkg.name or "?")
  lines[#lines + 1] = "|cffffd100" .. L["Origen:"] .. "|r " .. src
  lines[#lines + 1] = "|cffffd100" .. L["Tipo:"] .. "|r " .. (TYPE_NAMES[pkg.data.regionType] or pkg.data.regionType)
  if #pkg.children > 0 then lines[#lines + 1] = "|cffffd100" .. L["Auras dentro:"] .. "|r " .. #pkg.children end
  if pkg.hasCode then
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cffff5555" .. L["Atención: contiene código de Lua. Impórtala solo si confías en quien te la dio."] .. "|r"
  end
  if pkg.notes and #pkg.notes > 0 then
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cffffd100" .. L["Notas de la conversión:"] .. "|r"
    for _, n in ipairs(pkg.notes) do lines[#lines + 1] = "• " .. n end
  end
  return table.concat(lines, "\n")
end

function UI.ShowImport(text, from)
  local d = getDialog()
  d.title:SetText(from and string.format(L["Aura recibida de %s"], from) or L["Importar aura"])
  d.hint:SetText(L["Pega un texto de WG Auras (!WGA2!) o de WeakAuras (!WA:2! o !). Se revisa antes de importar."])
  d.box:SetText(text or "")
  if not d.update then
    d.update = S.Button(d, L["Actualizar la existente"], 170, 28)
    d.update:SetPoint("RIGHT", d.cancel, "LEFT", -8, 0)
  end
  d.update:Hide()
  if d.fmt then d.fmt:Hide() end
  setInfo(d, L["Esperando texto..."])
  d.ok:Show()
  d.pkg = nil
  local pending, elapsedSince = nil, 0
  d.box.onTextChanged = function(text) pending = text; elapsedSince = 0 end
  d:SetScript("OnUpdate", function(self, el)
    if not pending then return end
    elapsedSince = elapsedSince + (el or arg1 or 0)
    if elapsedSince < 0.3 then return end
    local text = pending
    pending = nil
    if C.trim(text) == "" then setInfo(d, L["Esperando texto..."]); d.pkg = nil return end
    local pkg, err = WGA.ParseImport(text)
    if pkg then
      d.pkg = pkg
      local target = WGA.FindUpdateTarget(pkg)
      d.target = target
      local info = describePackage(pkg)
      if target then
        info = info .. "\n\n|cff3fa0ff" .. string.format(L["Ya tienes esta aura como '%s'. Puedes actualizarla y conservar su posición, su grupo y tus opciones."], target) .. "|r"
        local oldV, newV = (WGA.GetData(target) or {}).version or "", pkg.data.version or ""
        if newV ~= "" or oldV ~= "" then
          local cmp = WGA.CompareVersions(newV, oldV)
          info = info .. "\n" .. string.format(L["Versión que tienes: %s. Versión del texto: %s. %s"], oldV ~= "" and oldV or "?", newV ~= "" and newV or "?",
            (cmp > 0 and L["Es más nueva."]) or (cmp < 0 and L["Es más vieja que la tuya."]) or L["Es la misma."])
        end
        d.update:Show()
      else
        d.update:Hide()
      end
      setInfo(d, info)
    else d.pkg = nil; d.target = nil; d.update:Hide(); setInfo(d, "|cffff5555" .. tostring(err) .. "|r") end
  end)
  d.update:SetScript("OnClick", function()
    if not d.pkg or not d.target then return end
    local id = WGA.UpdateFromPackage(d.pkg, d.target)
    WGA.Print(string.format(L["Actualizada: %s"], id))
    d:Hide()
    UI.Select(id)
  end)
  if text and text ~= "" then d.box.onTextChanged(text) end
  d.ok:SetScript("OnClick", function()
    if not d.pkg then
      local pkg, err = WGA.ParseImport(d.box:GetText())
      if not pkg then setInfo(d, "|cffff5555" .. tostring(err) .. "|r") return end
      d.pkg = pkg
    end
    local id = WGA.ImportPackage(d.pkg)
    WGA.Print(string.format(L["Importada: %s"], id))
    d:Hide()
    UI.Select(id)
  end)
  d:Show()
  d.box.edit:SetFocus()
end

function WGA.ShowExport(id, asWA)
  if not win then UI.Create() end
  if not win:IsShown() then win:Show() end
  local text, notes
  if asWA and WGA.ExportWeakAuras then text, notes = WGA.ExportWeakAuras(id) else text = WGA.ExportString(id) end
  if not text then return end
  local d = getDialog()
  d.title:SetText(string.format(asWA and L["Exportar para WeakAuras: %s"] or L["Exportar: %s"], id))
  d.hint:SetText(asWA and L["Copia este texto con Ctrl+C y pégalo en Importar de WeakAuras."] or L["Copia este texto con Ctrl+C y compártelo. Se importa con WG Auras."])
  d.box.onTextChanged = nil
  d:SetScript("OnUpdate", nil)
  d.box:SetText(text)
  local info = string.format(L["%d caracteres."], string.len(text))
  if notes and #notes > 0 then info = info .. "\n\n" .. L["Avisos:"] .. "\n- " .. table.concat(notes, "\n- ") end
  setInfo(d, info)
  d.ok:Hide()
  if d.update then d.update:Hide() end
  if not d.fmt then
    d.fmt = S.Button(d, "", 190, 28)
    d.fmt:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", 16, 12)
  end
  d.fmt:SetText(asWA and L["Ver formato WG Auras"] or L["Ver formato WeakAuras"])
  d.fmt:SetScript("OnClick", function() WGA.ShowExport(id, not asWA) end)
  d.fmt:Show()
  d:Show()
  d.box.edit:SetFocus()
  d.box.edit:HighlightText()
end

---------------------------------------------------------------------------
-- Borrar con confirmación
---------------------------------------------------------------------------
local pendingDelete
StaticPopupDialogs["WGAURAS_DELETE"] = {
  text = L["¿Borrar %s? Si es un grupo, también se borran sus auras. Podrás recuperarla desde la Papelera."],
  button1 = L["Borrar"], button2 = L["Cancelar"],
  OnAccept = function()
    if pendingDelete then
      local data = WGA.GetData(pendingDelete)
      local parent = data and data.parent
      WGA.Delete(pendingDelete)
      pendingDelete = nil
      UI.Select(parent or WGA.db.order[1])
    end
  end,
  OnCancel = function() pendingDelete = nil end,
  timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function deleteSelected()
  if not selected then return end
  pendingDelete = selected
  StaticPopup_Show("WGAURAS_DELETE", selected)
end

local function duplicateSelected()
  local data = selected and WGA.GetData(selected)
  if not data then return end
  -- se copia como un texto exportado, así se duplican también los grupos anidados
  local pkg = WGA.ParseImport(WGA.ExportString(selected))
  if not pkg then return end
  local list = data.parent and WGA.GetData(data.parent).controlledChildren or WGA.db.order
  local index
  for i, v in ipairs(list) do if v == selected then index = i + 1 break end end
  local id = WGA.ImportPackage(pkg)
  WGA.MoveTo(id, data.parent, index)
  UI.Select(id)
end

---------------------------------------------------------------------------
-- Arrastrar y soltar en la lista
---------------------------------------------------------------------------
local drag
local function cursorIn(frame)
  local x, y = GetCursorPosition()
  local s = frame:GetEffectiveScale()
  x, y = x / s, y / s
  local l, b, w, h = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
  if not l then return false end
  return x >= l and x <= l + w and y >= b and y <= b + h, (y - b) / math.max(1, h)
end

-- dónde caería el aura arrastrada: { mode = "into"|"before"|"after"|"root", item }
local function dropTarget()
  for _, r in ipairs(rows) do
    if r:IsShown() and r.item and r.item.id then
      local inside, fy = cursorIn(r)
      if inside then
        local item = r.item
        if item.group and fy > 0.25 and fy < 0.75 then return { mode = "into", item = item, row = r } end
        return { mode = (fy >= 0.5) and "before" or "after", item = item, row = r }
      end
    end
  end
  if cursorIn(tree.list) then return { mode = "root" } end
  return nil
end

local function validDrop(id, t)
  if not t then return false end
  if t.mode == "root" then return true end
  local target = t.item.id
  if target == id then return false end
  if WGA.IsDescendant(target, id) then return false end
  if t.mode == "into" then return true end
  local parent = WGA.GetData(target).parent
  if parent and (parent == id or WGA.IsDescendant(parent, id)) then return false end
  return true
end

function UI.StartDrag(id)
  if not tree then return end
  if not drag then
    local g = S.Panel(UIParent, COL.panel2, COL.borderHi)
    g:SetFrameStrata("TOOLTIP")
    g:SetHeight(24)
    g.icon = g:CreateTexture(nil, "ARTWORK")
    g.icon:SetWidth(18); g.icon:SetHeight(18)
    g.icon:SetPoint("LEFT", g, "LEFT", 4, 0)
    g.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    g.text = S.Text(g, 12)
    g.text:SetPoint("LEFT", g.icon, "RIGHT", 6, 0)
    g.line = S.Tex(tree.list, "OVERLAY", COL.accent)
    g.line:SetHeight(2)
    g.box = S.Panel(tree.list, { 0, 0, 0, 0 }, COL.accent)
    g.box:SetFrameLevel(tree.list:GetFrameLevel() + 10)
    drag = g
  end
  local data = WGA.GetData(id)
  if not data then return end
  drag.id = id
  drag.icon:SetTexture(iconFor(id, data))
  drag.text:SetText(id)
  drag:SetWidth((drag.text:GetStringWidth() or 80) + 40)
  drag:Show()
  drag:SetScript("OnUpdate", function(self)
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    self:ClearAllPoints()
    self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / s + 14, y / s)
    local t = dropTarget()
    self.line:Hide(); self.box:Hide()
    if t and validDrop(self.id, t) and t.row then
      if t.mode == "into" then
        self.box:ClearAllPoints(); self.box:SetAllPoints(t.row); self.box:Show()
      else
        self.line:ClearAllPoints()
        local edge = (t.mode == "before") and "TOP" or "BOTTOM"
        self.line:SetPoint(edge .. "LEFT", t.row, edge .. "LEFT", 0, 0)
        self.line:SetPoint(edge .. "RIGHT", t.row, edge .. "RIGHT", 0, 0)
        self.line:Show()
      end
    end
  end)
end

function UI.EndDrag()
  if not drag or not drag:IsShown() then return end
  drag:SetScript("OnUpdate", nil)
  drag:Hide(); drag.line:Hide(); drag.box:Hide()
  local id = drag.id
  local t = dropTarget()
  if not validDrop(id, t) then return end
  local ok
  if t.mode == "root" then
    ok = WGA.MoveTo(id, nil, nil)
  elseif t.mode == "into" then
    ok = WGA.MoveTo(id, t.item.id, nil)
    WGA.db.window.collapsed[t.item.id] = nil
  else
    local target = WGA.GetData(t.item.id)
    local parent = target.parent
    local list = parent and WGA.GetData(parent).controlledChildren or WGA.db.order
    local index
    for i, v in ipairs(list) do if v == t.item.id then index = i break end end
    if index and t.mode == "after" then index = index + 1 end
    ok = WGA.MoveTo(id, parent, index)
  end
  if ok then UI.Select(id) end
end

---------------------------------------------------------------------------
-- Menú de clic derecho en la lista
---------------------------------------------------------------------------
local function multiList()
  local out = {}
  for _, it in ipairs(flat) do if it.id and multi[it.id] and WGA.GetData(it.id) then out[#out + 1] = it.id end end
  return out
end
UI.MultiList = multiList

function UI.ShowBulkMenu()
  local ids = multiList()
  if #ids < 2 then return end
  local items = { { label = string.format(L["%d auras elegidas"], #ids), isTitle = true } }
  local function each(fn) for _, i in ipairs(ids) do fn(i) end refreshTree() end
  items[#items + 1] = { label = L["Activar todas"], func = function() each(function(i) WGA.GetData(i).enabled = true; WGA.Reload(i) end) end }
  items[#items + 1] = { label = L["Desactivar todas"], func = function() each(function(i) WGA.GetData(i).enabled = false; WGA.Reload(i) end) end }
  items[#items + 1] = { label = L["Meter todas en un grupo nuevo"], func = function()
    local g = WGA.WrapInGroup(ids[1], "group")
    for k = 2, #ids do WGA.MoveTo(ids[k], g, nil) end
    C.wipe(multi); UI.Select(g)
  end }
  items[#items + 1] = { label = L["Meter todas en un grupo dinámico nuevo"], func = function()
    local g = WGA.WrapInGroup(ids[1], "dynamicgroup")
    for k = 2, #ids do WGA.MoveTo(ids[k], g, nil) end
    C.wipe(multi); UI.Select(g)
  end }
  local align = {}
  for _, a in ipairs({ { "left", L["Alinear a la izquierda"] }, { "center", L["Alinear en columna, centradas"] }, { "right", L["Alinear a la derecha"] }, { "top", L["Alinear por arriba"] },
    { "middle", L["Alinear en fila, centradas"] }, { "bottom", L["Alinear por abajo"] }, { "row", L["Repartir a lo ancho"] }, { "column", L["Repartir a lo alto"] }, { "size", L["Mismo tamaño que la primera"] } }) do
    align[#align + 1] = { label = a[2], func = function()
      if WGA.AlignAuras(ids, a[1]) == 0 then WGA.Print(L["Elige al menos dos auras sueltas o del mismo grupo (los grupos dinámicos ya se ordenan solos)."]) end
      refreshTree()
    end }
  end
  items[#items + 1] = { label = L["Alinear y repartir"], sub = align }
  if WGA.HasClipboard() then
    items[#items + 1] = { label = L["Pegar activadores en todas"], func = function() each(function(i) WGA.PasteSettings(i, "triggers") end) end }
    items[#items + 1] = { label = L["Pegar carga en todas"], func = function() each(function(i) WGA.PasteSettings(i, "load") end) end }
    items[#items + 1] = { label = L["Pegar aspecto en todas"], func = function() each(function(i) WGA.PasteSettings(i, "display") end) end }
  end
  items[#items + 1] = { label = L["Borrar todas (van a la papelera)"], danger = true, func = function()
    for _, i in ipairs(ids) do WGA.Delete(i) end
    C.wipe(multi); UI.Select(WGA.db.order[1])
  end }
  items[#items + 1] = { label = L["Quitar la selección"], func = function() C.wipe(multi); refreshTree() end }
  S.ShowMenu(items)
end

function UI.ShowTrash()
  local items = { { label = L["Papelera"], isTitle = true } }
  local trash = WGA.db.trash or {}
  if #trash == 0 then items[#items + 1] = { label = L["Vacía"], func = function() end } end
  for i, e in ipairs(trash) do
    if i > 15 then break end
    items[#items + 1] = { label = string.format(L["Recuperar: %s"], e.id), func = function()
      local nid = WGA.RestoreTrash(i)
      if nid then UI.Select(nid) end
    end }
  end
  if #trash > 0 then items[#items + 1] = { label = L["Vaciar papelera"], danger = true, func = function() WGA.db.trash = {} end } end
  S.ShowMenu(items)
end

function UI.UndoSelected()
  if selected and WGA.Undo(selected) then
    lastState = WGA.CopyTable(WGA.GetData(selected))
    UI.Select(selected)
    return true
  end
  return false
end

function UI.RedoSelected()
  if selected and WGA.Redo(selected) then
    lastState = WGA.CopyTable(WGA.GetData(selected))
    UI.Select(selected)
    return true
  end
  return false
end

function UI.ShowRowMenu(id)
  local data = WGA.GetData(id)
  if not data or not win then return end
  if multi[id] and #multiList() > 1 then UI.ShowBulkMenu() return end
  C.wipe(multi)
  UI.Select(id)
  local items = { { label = id, isTitle = true } }
  local function add(list, label, func, danger) list[#list + 1] = { label = label, func = func, danger = danger } end
  local function sub(label, list) if #list > 0 then items[#items + 1] = { label = label, sub = list } end end
  add(items, L["Duplicar"], duplicateSelected)
  if WGA.CanUndo(id) then add(items, L["Deshacer último cambio"], UI.UndoSelected) end
  if WGA.CanRedo(id) then add(items, L["Rehacer"], UI.RedoSelected) end
  local move = {}
  if data.parent then
    add(move, L["Sacar del grupo"], function()
      local parent = WGA.GetData(data.parent)
      if WGA.MoveTo(id, parent and parent.parent or nil, nil) then UI.Select(id) end
    end)
  end
  add(move, L["Meter en un grupo nuevo"], function() UI.Select(WGA.WrapInGroup(id, "group")) end)
  add(move, L["Meter en un grupo dinámico nuevo"], function() UI.Select(WGA.WrapInGroup(id, "dynamicgroup")) end)
  for _, gid in ipairs(WGA.GroupTargets(id)) do
    if gid ~= data.parent then add(move, gid, function() if WGA.MoveTo(id, gid, nil) then UI.Select(id) end end) end
  end
  sub(L["Mover a un grupo"], move)
  local convert = {}
  if not WGA.IsGroup(data) then
    for _, info in ipairs(WGA.regionTypesInfo) do
      local rt = info[1]
      if rt ~= data.regionType and rt ~= "group" and rt ~= "dynamicgroup" then
        add(convert, info[2], function() if WGA.ConvertRegion(id, rt) then UI.Select(id) end end)
      end
    end
  end
  sub(L["Convertir en"], convert)
  local copy = {}
  add(copy, L["Copiar ajustes"], function() WGA.CopySettings(id) end)
  if WGA.HasClipboard() then
    local parts = WGA.IsGroup(data) and { { "display", L["Pegar aspecto"] }, { "conditions", L["Pegar condiciones"] }, { "animation", L["Pegar animaciones"] } }
      or { { "display", L["Pegar aspecto"] }, { "triggers", L["Pegar activadores"] }, { "conditions", L["Pegar condiciones"] },
           { "load", L["Pegar carga"] }, { "animation", L["Pegar animaciones"] }, { "actions", L["Pegar acciones"] } }
    for _, p in ipairs(parts) do add(copy, p[2], function() WGA.PasteSettings(id, p[1]); UI.Select(id) end) end
  end
  add(copy, L["Guardar en Mis plantillas"], function() if WGA.SaveTemplate(id) then WGA.Print(string.format(L["'%s' guardada en Mis plantillas."], id)) end end)
  sub(L["Copiar y pegar"], copy)
  local share = {}
  add(share, L["Exportar"], function() WGA.ShowExport(id) end)
  add(share, L["Enlazar en el chat"], function() if WGA.LinkToChat then WGA.LinkToChat(id) end end)
  -- lo que añaden otras partes del addon: lo de compartir, a su apartado
  local extra = UI.ExtraRowItems and UI.ExtraRowItems(id) or {}
  for _, it in ipairs(extra) do if it.share then share[#share + 1] = it end end
  sub(L["Compartir"], share)
  for _, it in ipairs(extra) do if not it.share then items[#items + 1] = it end end
  add(items, L["Borrar"], deleteSelected, true)
  S.ShowMenu(items)
end

---------------------------------------------------------------------------
-- Construcción de la ventana
---------------------------------------------------------------------------
function UI.Create()
  if win then return end
  local w = CreateFrame("Frame", "WGAurasConfig", UIParent)
  win = w
  w:SetFrameStrata("HIGH")
  w:SetToplevel(true)
  w:EnableMouse(true)
  w:SetMovable(true)
  w:SetResizable(true)
  w:SetClampedToScreen(true)
  C.SetMinResize(w, 1000, 640)
  local pos = WGA.db.window
  S.Ready()
  local Z = 1.2                       -- tamaño del arte en pantalla
  local M = S.metrics[S.theme]
  local FOLD = math.ceil((M.title[4] + 12) * Z)
  w:SetWidth(math.max(1000, pos.width or 1200))
  w:SetHeight(math.max(640, pos.height or 760))
  if pos.x and pos.y then w:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y) else w:SetPoint("CENTER", UIParent, "CENTER", 0, 20) end
  table.insert(UISpecialFrames, "WGAurasConfig")

  -- barra de título
  local title = CreateFrame("Frame", nil, w)
  title:SetPoint("TOPLEFT", w, "TOPLEFT", M.title[1] * Z, -M.title[2] * Z)
  title:SetPoint("TOPRIGHT", w, "TOPRIGHT", -M.title[3] * Z, -M.title[2] * Z)
  title:SetHeight((M.title[4] - M.title[2]) * Z)
  local art = S.Window(w, Z)
  w.art = art
  -- pavesas y latido del medallón; se apagan con el botón del pie
  local fx = CreateFrame("Frame", nil, w); fx:SetPoint("TOPLEFT", w, "TOPLEFT", 30, -30); fx:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -30, 30)
  fx:SetFrameLevel(w:GetFrameLevel())
  local beat = S.Art(w, "halo", "ARTWORK", COL.accent, true)
  beat:SetWidth(M.medal[3] * Z * 3); beat:SetHeight(M.medal[3] * Z * 3)
  beat:SetPoint("CENTER", w, "TOPLEFT", M.medal[1] * Z, -M.medal[2] * Z)
  local embers, clock = S.Embers(fx, 18), 0
  fx:SetScript("OnUpdate", function(self, el)
    el = math.min(0.1, el or arg1 or 0)
    clock = clock + el
    embers(el)
    beat:SetAlpha(0.28 + 0.20 * math.sin(clock * 1.7))
  end)
  local function effects() if pos.noFx then fx:Hide(); beat:Hide() else fx:Show(); beat:Show() end end
  effects()
  title:EnableMouse(true)
  title:RegisterForDrag("LeftButton")
  title:SetScript("OnDragStart", function() w:StartMoving() end)
  local function savePlace()
    w:StopMovingOrSizing()
    pos.x, pos.y = w:GetLeft(), w:GetBottom()
    w:ClearAllPoints()
    w:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y)
  end
  title:SetScript("OnDragStop", savePlace)
  local tt = S.Text(title, 20, COL.gold, S.FONT_EPIC)
  tt:SetPoint("LEFT", title, "LEFT", 10, 0)
  tt:SetShadowColor(0, 0, 0, 1); tt:SetShadowOffset(2, -2)
  tt:SetText("WG Auras")
  local tv = S.Text(title, 10, COL.muted)
  tv:SetPoint("BOTTOMLEFT", tt, "BOTTOMRIGHT", 6, 2)
  tv:SetText(WGA.version)
  local function glyph(name, size, anchor, x, tip, text, fn, danger)
    local b = S.Glyph(title, name, size, tip, text, danger)
    b:SetPoint("RIGHT", anchor, anchor == title and "RIGHT" or "LEFT", x, 0)
    b:SetScript("OnClick", fn)
    return b
  end
  local close = glyph("cerrar", 14, title, -4, L["Cerrar"], nil, function() w:Hide() end)
  -- minimizar: queda solo la barra de título, para ver la pantalla mientras ajustas
  local mini
  mini = glyph("minimizar", 14, close, -2, L["Plegar la ventana"], L["Deja solo la barra para ver tus auras. Otro clic la abre."], function()
    w.folded = not w.folded
    if w.folded then
      w.full = w:GetHeight(); w.body:Hide(); C.SetMinResize(w, 1000, FOLD)
      local top = w:GetTop(); w:SetHeight(FOLD); w:ClearAllPoints(); w:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", w:GetLeft() or 0, (top or FOLD) - FOLD)
    else
      local top, left = w:GetTop(), w:GetLeft()
      w:SetHeight(w.full); C.SetMinResize(w, 1000, 640); w.body:Show()
      w:ClearAllPoints(); w:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left or 0, math.max(0, (top or w.full) - w.full))
      refreshTree()
    end
    mini:SetGlyph(w.folded and "abajo" or "minimizar")
  end)
  local lock = glyph("mover", 16, mini, -8, L["Mover auras"], L["Enseña todas las auras para colocarlas con el ratón."], function() WGA.SetUnlocked(not WGA.unlocked) end)
  w.lock = lock
  local function updateLock()
    lock:SetGlyph(WGA.unlocked and "candado" or "mover")
    lock.tipTitle = WGA.unlocked and L["Bloquear auras"] or L["Mover auras"]
    lock:SetActive(WGA.unlocked)
  end
  WGA.On("LOCK", updateLock)
  updateLock()
  -- el botón de letra «Aa» se pone a la izquierda del de mover (UI/Letra_WGA.lua)
  local spacer = CreateFrame("Frame", nil, title); spacer:SetWidth(30); spacer:SetHeight(20); spacer:SetPoint("RIGHT", lock, "LEFT", -2, 0)
  local trashBtn = glyph("papelera", 16, spacer, -2, L["Papelera"], L["Recupera auras borradas (guarda las últimas 30)."], function() UI.ShowTrash() end)
  local redoBtn = glyph("rehacer", 16, trashBtn, 0, L["Rehacer"], nil, function() UI.RedoSelected() end)
  local undoBtn = glyph("deshacer", 16, redoBtn, 0, L["Deshacer"], L["Vuelve atrás el último cambio de esta aura (en esta sesión)."], function() UI.UndoSelected() end)
  local function action(text, icon, width, anchor, x, style, fn)
    local b = S.ButtonIcon(S.Button(title, text, width, 30, style), icon)
    b:SetPoint("RIGHT", anchor, "LEFT", x, 0)
    b:SetScript("OnClick", fn)
    return b
  end
  local toolBtn = action(L["Herramientas"], "herramientas", 134, undoBtn, -8, nil, function() UI.ShowGallery("tools") end)
  local impBtn = action(L["Importar"], "importar", 106, toolBtn, -6, nil, function() UI.ShowImport() end)
  local tplBtn = action(L["Plantillas"], "plantillas", 112, impBtn, -6, nil, function() UI.ShowGallery("all") end)
  action(L["Nueva aura"], "mas", 124, tplBtn, -8, "accent", function() UI.ShowGallery("new") end)

  -- todo lo que se esconde al plegar
  local body = CreateFrame("Frame", nil, w)
  body:SetPoint("TOPLEFT", w, "TOPLEFT", M.body[1] * Z, -M.body[2] * Z)
  body:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -M.body[3] * Z, M.body[4] * Z)
  w.body = body

  -- pie: firma y color de la ventana
  local foot = CreateFrame("Frame", nil, body)
  foot:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 12, 3); foot:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -30, 3)
  foot:SetHeight(18)
  local prev
  for _, t in ipairs(S.themes) do
    local b = CreateFrame("Button", nil, foot)
    b:SetWidth(20); b:SetHeight(20)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 5, 0) else b:SetPoint("LEFT", foot, "LEFT", 0, 0) end
    prev = b
    -- el medallón de cada tema, recortado de su ventana
    local face = b:CreateTexture(nil, "ARTWORK"); face:SetAllPoints(b)
    S.Medal(face, t[1])
    if t[1] ~= S.theme then face:SetAlpha(0.55) end
    local hl = S.Art(b, "halo", "HIGHLIGHT", { 1, 1, 1, 0.6 }, true); hl:SetPoint("CENTER", b, "CENTER", 0, 0); hl:SetWidth(30); hl:SetHeight(30)
    S.Tooltip(b, t[2], L["Tema de la ventana. Se aplica al recargar la interfaz."])
    b:SetScript("OnClick", function()
      if t[1] == S.theme then pos.theme = t[1] return end
      UI.ShowConfirm(string.format(L["¿Recargar la interfaz ahora para poner el tema «%s»?"], t[2]), function() pos.theme = t[1]; ReloadUI() end)
    end)
  end
  local fxBtn = S.Glyph(foot, "estilos", 13, L["Efectos de la ventana"], L["Enciende o apaga las pavesas y los destellos."])
  fxBtn:SetPoint("LEFT", prev, "RIGHT", 8, 0); fxBtn:SetActive(not pos.noFx)
  fxBtn:SetScript("OnClick", function() pos.noFx = not pos.noFx or nil; fxBtn:SetActive(not pos.noFx); effects() end)
  local sign = S.Text(foot, 10, COL.muted)
  sign:SetPoint("RIGHT", foot, "RIGHT", 0, 0)
  sign:SetText(L["Creado por Don Arequipa - Líder de la Comunidad Wargames"])
  local mark = S.Emblem(foot, 26)
  mark:SetPoint("RIGHT", sign, "LEFT", -8, 0)

  -- panel izquierdo
  local left = S.Panel(body, COL.glass, COL.border)
  left:SetPoint("TOPLEFT", body, "TOPLEFT", 8, (S.theme == "arcano" or S.theme == "forja") and -8 or -24)
  left:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 8, 26)
  left:SetWidth(340)
  local search = S.Edit(left, 100, 26)
  search:SetPoint("TOPLEFT", left, "TOPLEFT", 8, -8)
  search:SetPoint("RIGHT", left, "RIGHT", -8, 0)
  search.edit:SetPoint("TOPLEFT", search, "TOPLEFT", 26, 0)
  local glass = S.Icon(search, "lupa", 13, COL.muted)
  glass:SetPoint("LEFT", search, "LEFT", 7, 0)
  S.Placeholder(search, L["Buscar por nombre o hechizo"]):SetPoint("LEFT", search, "LEFT", 27, 0)
  search.onTextChanged = function(text)
    searchText = string.lower(C.trim(text))
    tree.offset = 0
    refreshTree()
  end
  -- botones inferiores
  local bottom = CreateFrame("Frame", nil, left)
  bottom:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 6, 5)
  bottom:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 5)
  bottom:SetHeight(24)
  local at
  for _, b in ipairs({
    { "arriba", L["Subir"], nil, function() if selected then WGA.Move(selected, -1); refreshTree() end end },
    { "abajo", L["Bajar"], nil, function() if selected then WGA.Move(selected, 1); refreshTree() end end },
    { "duplicar", L["Duplicar"], nil, duplicateSelected },
    { "carpeta", L["Agrupar"], L["Crea un grupo nuevo y mete dentro el aura elegida. También puedes arrastrar auras a un grupo en la lista, o usar clic derecho."],
      function() if selected then UI.Select(WGA.WrapInGroup(selected, "group")) end end },
    { "exportar", L["Exportar"], nil, function() if selected then WGA.ShowExport(selected) end end },
    { "papelera", L["Borrar"], nil, deleteSelected, true },
  }) do
    local g = S.Glyph(bottom, b[1], 16, b[2], b[3], b[5])
    g:SetPoint("LEFT", at or bottom, at and "RIGHT" or "LEFT", at and 4 or 0, 0)
    g:SetScript("OnClick", b[4])
    at = g
  end
  local total = S.Text(bottom, 10, COL.muted)
  total:SetPoint("RIGHT", bottom, "RIGHT", 0, 0)
  -- lista
  local list = CreateFrame("Frame", nil, left)
  list:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -8)
  list:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", -4, 6)
  list:EnableMouseWheel(true)
  tree = { list = list, offset = 0, total = total }
  local bar = CreateFrame("Slider", S.uname("TreeBar"), left)
  bar:SetOrientation("VERTICAL")
  bar:SetWidth(5)
  bar:SetPoint("TOPLEFT", list, "TOPRIGHT", 3, 0)
  bar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 3, 0)
  local thumb = bar:CreateTexture(nil, "OVERLAY")
  thumb:SetTexture(S.FLAT); thumb:SetVertexColor(COL.accent[1], COL.accent[2], COL.accent[3], 0.6); thumb:SetWidth(5); thumb:SetHeight(40)
  bar:SetThumbTexture(thumb)
  bar:SetMinMaxValues(0, 0)
  if bar.SetValueStep then bar:SetValueStep(1) end
  bar:SetScript("OnValueChanged", function(self, v)
    v = math.floor((v or arg1 or 0) + 0.5)
    if v ~= tree.offset then tree.offset = v; refreshTree() end
  end)
  tree.bar = bar
  list:SetScript("OnMouseWheel", function(self, delta)
    delta = delta or arg1
    local _, max = bar:GetMinMaxValues()
    tree.offset = math.max(0, math.min(max, (tree.offset or 0) - delta * 2))
    bar:SetValue(tree.offset)
    refreshTree()
  end)
  for i = 1, 40 do rows[i] = makeRow(list, i) end

  -- panel derecho
  local right = S.Panel(body, COL.glass, COL.border)
  right:SetPoint("TOP", body, "TOP", 0, -8)
  right:SetPoint("LEFT", left, "RIGHT", 8, 0)
  right:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -8, 26)
  w.right = right

  header = CreateFrame("Frame", nil, right)
  header:SetPoint("TOPLEFT", right, "TOPLEFT", 12, -10)
  header:SetPoint("TOPRIGHT", right, "TOPRIGHT", -12, -10)
  header:SetHeight(72)
  local hiBorder = CreateFrame("Button", nil, header)
  hiBorder:SetWidth(68); hiBorder:SetHeight(68)
  local lamp = S.Art(header, "halo", "BACKGROUND", { COL.accent[1], COL.accent[2], COL.accent[3], 0.5 }, true)
  lamp:SetWidth(120); lamp:SetHeight(120); lamp:SetPoint("CENTER", hiBorder, "CENTER", 0, 0)
  hiBorder:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
  header.icon = hiBorder:CreateTexture(nil, "ARTWORK")
  header.icon:SetPoint("TOPLEFT", hiBorder, "TOPLEFT", 10, -10)
  header.icon:SetPoint("BOTTOMRIGHT", hiBorder, "BOTTOMRIGHT", -10, 10)
  S.IconFrame(hiBorder, header.icon, 48)
  header.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  S.Tooltip(hiBorder, L["Elegir icono de un hechizo"])
  hiBorder:SetScript("OnClick", function()
    local data = selected and WGA.GetData(selected)
    if data and data.icon ~= nil then UI.ShowSpellPicker(function(_, id) data.icon, data.autoIcon = tostring(id), false; UI.Commit(true) end) end
  end)
  header.groupDD = S.Dropdown(header, 170)
  header.groupDD:SetHeight(28)
  header.groupDD:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, 0)
  header.groupDD.onChange = function(v)
    if selected then WGA.SetParent(selected, v ~= "" and v or nil); UI.Select(selected) end
  end
  S.Tooltip(header.groupDD, L["Grupo"], L["Mueve el aura a un grupo o la saca de él."])
  header.name = S.Edit(header, 260, 42)
  header.name.piece:Hide(); header.name.plain = true
  S.Piece(header.name, "placa", "BACKGROUND", { t = 3, b = 3 })
  header.name.edit:SetJustifyH("CENTER")
  header.name:SetPoint("TOPLEFT", hiBorder, "TOPRIGHT", 14, 0)
  header.name:SetPoint("RIGHT", header.groupDD, "LEFT", -8, 0)
  header.name.edit:SetFont(S.FONT_EPIC, 15, "")
  header.name.edit:SetTextColor(COL.gold[1], COL.gold[2], COL.gold[3], 1)
  header.name.onCommit = function(text)
    if selected and text ~= selected and C.trim(text) ~= "" then
      local newId = WGA.Rename(selected, text)
      UI.Select(newId)
    end
  end
  header.name.getValue = function() return selected end
  -- fila de abajo: etiquetas, acciones y buscador de opciones
  local function chip(anchor, x)
    local c = S.Panel(header, { 0, 0, 0, 0.45 }, COL.border)
    c:SetHeight(20)
    c.text = S.Text(c, 11); c.text:SetPoint("CENTER", c, "CENTER", 0, 0)
    c:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", x, anchor == hiBorder and 1 or 0)
    function c:Set(text, col)
      self.text:SetText(text); self.text:SetTextColor(col[1] * 0.6 + 0.4, col[2] * 0.6 + 0.4, col[3] * 0.6 + 0.4, 1)
      self:SetWidth((self.text:GetStringWidth() or 40) + 14)
      self:SetBackdropBorderColor(col[1], col[2], col[3], 0.45)
    end
    return c
  end
  header.kind = chip(hiBorder, 14)
  header.state = chip(header.kind, 5)
  header:HookScript("OnSizeChanged", function(self)
    local narrow = (self:GetWidth() or 600) < 520
    if narrow then self.kind:Hide() else self.kind:Show() end
    self.state:ClearAllPoints()
    self.state:SetPoint("BOTTOMLEFT", narrow and hiBorder or self.kind, "BOTTOMRIGHT", narrow and 14 or 5, narrow and 1 or 0)
    -- sin sitio para la palabra: queda la casilla y su ayuda
    if narrow then self.enabled.label:Hide(); self.enabled:SetWidth(22) else self.enabled.label:Show(); self.enabled:SetWidth(96) end
  end)
  header.enabled = S.Check(header, L["Activada"])
  header.enabled:SetWidth(96)
  S.Tooltip(header.enabled, L["Activada"])
  header.enabled:SetPoint("LEFT", header.state, "RIGHT", 10, 0)
  header.enabled.onChange = function(v)
    local data = selected and WGA.GetData(selected)
    if data then data.enabled = v; WGA.Reload(selected); refreshTree(); UI.RefreshHeader() end
  end
  local optSearch = S.Edit(header, 170, 24)
  optSearch:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 1)
  S.Placeholder(optSearch, L["Buscar opción"])
  optSearch.onTextChanged = function(t) UI.SetOptionFilter(t) end
  header.menu = S.Glyph(header, "puntos", 16, L["Más acciones"])
  header.menu:SetPoint("RIGHT", optSearch, "LEFT", -6, 0)
  header.menu:SetScript("OnClick", function() if selected then UI.ShowRowMenu(selected) end end)
  header.why = S.Glyph(header, "info", 16, L["¿Por qué no se ve?"], L["Dice qué condición falla ahora mismo."])
  header.why:SetPoint("RIGHT", header.menu, "LEFT", 0, 0)
  header.why:SetScript("OnClick", function() if selected then UI.ShowExplain(selected) end end)
  header.anim = S.Glyph(header, "probar", 15, L["Probar animación"])
  header.anim:SetPoint("RIGHT", header.why, "LEFT", 0, 0)
  header.anim:SetScript("OnClick", function() if selected then WGA.TestAnimation(selected) end end)
  header.sim = S.Glyph(header, "reloj", 16, L["Simulador"], L["Mueve el tiempo, las cargas y el estado del aura para ver cómo queda y qué hacen sus condiciones, sin entrar en combate."])
  header.sim:SetPoint("RIGHT", header.anim, "LEFT", 0, 0)
  header.sim:SetScript("OnClick", function() UI.ToggleSim() end)

  tabs = S.Tabs(right, function(key) currentTab = key; renderForm(false) end)
  tabs:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
  tabs:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -6)

  local simPanel = UI.BuildSim(right)
  simPanel:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 8, 8)
  simPanel:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -8, 8)
  scroll = S.Scroll(right)
  scroll:SetPoint("TOPLEFT", tabs, "BOTTOMLEFT", -4, -6)
  function UI.PlaceScroll()
    scroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -6, simPanel:IsShown() and simPanel:GetHeight() + 14 or 8)
  end
  UI.PlaceScroll()
  form = WGA.Form.New(scroll)
  form.onRebuild = function() renderForm(true) end

  gallery = UI.BuildGallery(right)
  gallery:SetPoint("TOPLEFT", right, "TOPLEFT", 8, -8)
  gallery:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -6, 8)
  gallery:Hide()

  emptyView = CreateFrame("Frame", nil, right)
  emptyView:SetAllPoints(right)
  local big = emptyView:CreateTexture(nil, "ARTWORK")
  big:SetTexture(WGA.LOGO)
  big:SetWidth(180); big:SetHeight(180)
  big:SetPoint("BOTTOM", emptyView, "CENTER", 0, 60)
  local ew = S.Text(emptyView, 18, COL.text, S.FONT_TITLE)
  ew:SetPoint("CENTER", emptyView, "CENTER", 0, 40)
  ew:SetText(L["Bienvenido a WarGames Auras"])
  ew:SetJustifyH("CENTER")
  local ed = S.Text(emptyView, 12, COL.muted)
  ed:SetPoint("TOP", ew, "BOTTOM", 0, -10)
  ed:SetJustifyH("CENTER")
  ed:SetText(L["Crea tu primera aura o importa una de WG Auras o WeakAuras."])
  local eb1 = S.ButtonIcon(S.Button(emptyView, L["Nueva aura"], 170, 32, "accent"), "mas")
  eb1:SetPoint("TOPRIGHT", ed, "BOTTOM", -6, -16)
  eb1:SetScript("OnClick", function() UI.ShowGallery() end)
  local eb2 = S.ButtonIcon(S.Button(emptyView, L["Importar"], 170, 32), "importar")
  eb2:SetPoint("TOPLEFT", ed, "BOTTOM", 6, -16)
  eb2:SetScript("OnClick", function() UI.ShowImport() end)
  emptyView:Hide()

  -- redimensionar
  local grip = S.Glyph(body, "tamano", 12, L["Cambiar el tamaño de la ventana"])
  grip:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -2, 2)
  grip:SetScript("OnMouseDown", function() w:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    w:StopMovingOrSizing()
    pos.width, pos.height = w:GetWidth(), w:GetHeight()
    pos.x, pos.y = w:GetLeft(), w:GetBottom()
    w:ClearAllPoints()
    w:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y)
    refreshTree()
    if gallery:IsShown() then gallery:Render() elseif selected then renderForm(true) end
  end)

  w:SetScript("OnShow", function()
    -- si la posición guardada quedó fuera de la pantalla (otra resolución), vuelve al centro
    local top, left, sw, sh = w:GetTop(), w:GetLeft(), UIParent:GetWidth(), UIParent:GetHeight()
    local k = w:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if top and (top * k > sh + 4 or top * k < 60 or left * k > sw - 80 or (left + w:GetWidth()) * k < 80) then
      w:SetHeight(math.max(640, math.min(w:GetHeight(), sh / k - 20)))
      w:ClearAllPoints(); w:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    WGA.previewId = selected
    WGA.ReloadAll()
  end)
  w:SetScript("OnHide", function()
    WGA.previewId = nil
    WGA.sim = nil
    WGA.ReloadAll()
    if dialog then dialog:Hide() end
  end)

  WGA.On("STRUCTURE", function() refreshTree() end)
  WGA.On("PICK", function(id) if w:IsShown() and id ~= selected then UI.Select(id) end end)
  -- mover o cambiar el tamaño en pantalla también se puede deshacer
  WGA.On("MOVED", function(id) if w:IsShown() and id == selected then UI.Commit(currentTab == "display" and scroll:IsShown()) end end)
  WGA.On("RESIZED", function(id) if w:IsShown() and id == selected then UI.Commit(currentTab == "display" and scroll:IsShown()) end end)
  -- la lista pasa sola las auras de «No cargadas» a «Cargadas»
  local wait = 0
  w:SetScript("OnUpdate", function(self, el)
    wait = wait + (el or arg1 or 0)
    if wait < 1 then return end
    wait = 0
    if drag and drag:IsShown() then return end
    refreshTree()
    if header:IsShown() then UI.RefreshHeader() end
  end)
  WGA.On("ERROR", function(id) if w:IsShown() and id == selected then renderForm(true) end end)
  w:Hide()
end

function WGA.IsOptionsOpen() return win and win:IsShown() or false end

function WGA.ToggleOptions()
  if not WGA.db then return end
  if not win then UI.Create() end
  if win:IsShown() then win:Hide() return end
  win:Show()
  local sel = selected or WGA.db.window.selected
  if not (sel and WGA.GetData(sel)) then sel = WGA.db.order[1] end
  UI.Select(sel)
end
