-- WarGames Auras - centro de plantillas y herramientas: todo lo que crea un aura, en un solo sitio
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local S = WGA.Skin
local COL = S.colors
local UI = WGA.UI
local ICON = "Interface\\Icons\\"

---------------------------------------------------------------------------
-- Contenido: cada categoría devuelve una lista de secciones { title, {icon, name, desc, create, menu} }
---------------------------------------------------------------------------
local function fromTypes()
  local s = { title = L["Crear desde cero"] }
  for _, info in ipairs(WGA.regionTypesInfo) do
    s[#s + 1] = { icon = info[4], name = info[2], desc = info[3], tab = "display", create = function(parent) return WGA.CreateFromType(info[1], parent) end }
  end
  return { s }
end
local function basics()
  local s = { title = L["Básicas"] }
  for i, tpl in ipairs(WGA.templates) do
    if not tpl[5] or tpl[5]() then
      s[#s + 1] = { icon = tpl[3], name = tpl[1], desc = tpl[2], tab = "triggers", create = function(parent) return WGA.CreateFromTemplate(i, parent) end }
    end
  end
  return { s }
end
local function byClass(cls)
  local out = {}
  local mine = cls == select(2, UnitClass("player"))
  local cname = WGA.Options.CLASSNAMES[cls] or cls
  for si, spec in ipairs(WGA.classTemplates and WGA.classTemplates[cls] or {}) do
    local s = { title = cname .. " · " .. spec[1] }
    s[1] = { icon = ICON .. "INV_Misc_Book_09", name = L["Paquete completo"], desc = L["Crea un grupo dinámico con todas las auras de esta lista."], pack = true,
      create = function(parent) return WGA.CreateSpecPack(cls, si, parent) end }
    for _, item in ipairs(spec[2]) do
      if WGA.TemplateItemAvailable(item) then
        local _, _, icon = GetSpellInfo(item[2])
        local desc = WGA.templateKindNames[item[1]] or ""
        if mine then desc = desc .. "  " .. (WGA.TemplateItemKnown(item) and S.Hex(COL.ok) .. L["(lo conoces)"] or S.Hex(COL.muted) .. L["(no lo conoces)"]) .. "|r" end
        s[#s + 1] = { icon = icon or WGA.QUESTION_ICON, name = WGA.TemplateItemName(item), desc = desc, create = function(parent) return WGA.CreateTemplateItem(item, parent) end }
      end
    end
    out[#out + 1] = s
  end
  return out
end
local function mine()
  local s = { title = L["Mis plantillas"], empty = L["Aún no has guardado ninguna. Clic derecho en cualquier aura o grupo de la lista y «Guardar en Mis plantillas»."] }
  for i, e in ipairs(WGA.MyTemplates()) do
    s[#s + 1] = { icon = e.icon or (e.count and ICON .. "INV_Misc_Bag_08") or WGA.QUESTION_ICON, name = e.name,
      desc = (e.count and string.format(L["%d auras"], e.count) .. " · " or "") .. L["Clic derecho para quitarla."],
      create = function(parent) return WGA.CreateFromMine(i, parent) end,
      menu = function()
        S.ShowMenu({ { label = e.name, isTitle = true }, { label = L["Quitar de Mis plantillas"], danger = true, func = function() table.remove(WGA.MyTemplates(), i); UI.ShowGallery("mine") end } })
      end }
  end
  return { s }
end
local function live()
  local out = WGA.LiveTemplates()
  if #out == 0 then out[1] = { title = L["Ahora mismo"], empty = L["Ahora no llevas beneficios ni tienes nada recargando. Lanza algo o elige un objetivo y pulsa otra vez."] } end
  return out
end
local function packs()
  local s = { title = L["Paquetes y auras de otros"] }
  local function add(icon, name, desc, fn) s[#s + 1] = { icon = icon, name = name, desc = desc, run = fn } end
  add(ICON .. "INV_Misc_EngGizmos_30", L["Traer de WeakAuras y Pathwatch"], L["Convierte con un clic las auras que ya tienes allí."], UI.ShowForeign)
  add(ICON .. "INV_Misc_Note_01", L["Pegar un texto"], L["Importa un texto de WG Auras o de WeakAuras."], function() UI.ShowImport() end)
  add(ICON .. "INV_Box_02", L["Paquetes del launcher"], L["Instala o actualiza auras que trae el launcher."], UI.ShowLauncher)
  add(WGA.EMBLEM, L["Biblioteca Wargames"], L["Auras publicadas por tu hermandad."], UI.ShowLibrary)
  return { s }
end
local MOVED = { [L["Traer de WeakAuras y Pathwatch"]] = true, [L["Paquetes del launcher"]] = true, [L["Biblioteca Wargames"]] = true }
local function tools()
  local s = { title = L["Herramientas Wargames"] }
  for _, t in ipairs(UI.GalleryTools()) do
    if not MOVED[t[2]] then s[#s + 1] = { icon = t[1], name = t[2], desc = t[3], run = t[4] } end
  end
  return { s }
end

---------------------------------------------------------------------------
-- Categorías de la izquierda
---------------------------------------------------------------------------
local function categories()
  local list = {
    { "new", L["Desde cero"], "mas", fromTypes },
    { "all", L["Todas las plantillas"], "plantillas" },
    { "live", L["Ahora mismo"], "encendido", live },
    { "basic", L["Básicas"], "estilos", basics },
    { "mine", L["Mis plantillas"], "carpeta", mine },
    { "packs", L["Traer e importar"], "importar", packs },
    { "tools", L["Herramientas"], "herramientas", tools },
    { nil, L["Plantillas por clase"] },
  }
  local me = select(2, UnitClass("player"))
  local classes = WGA.TemplateClasses and WGA.TemplateClasses() or {}
  table.sort(classes, function(a, b) if (a == me) ~= (b == me) then return a == me end return (WGA.Options.CLASSNAMES[a] or a) < (WGA.Options.CLASSNAMES[b] or b) end)
  for _, cls in ipairs(classes) do
    list[#list + 1] = { "class:" .. cls, WGA.Options.CLASSNAMES[cls] or cls, class = cls, build = function() return byClass(cls) end }
  end
  -- «Todas»: las tuyas, las básicas y todas las clases, empezando por la del personaje
  list[2].build = function()
    local out = {}
    local function add(l) for _, s in ipairs(l) do if #s > 0 then out[#out + 1] = s end end end
    add(mine()); add(basics())
    for _, cls in ipairs(classes) do add(byClass(cls)) end
    return out
  end
  return list
end

local CLASS_ICON = { WARRIOR = "INV_Sword_27", PALADIN = "INV_Hammer_01", HUNTER = "INV_Weapon_Bow_07", ROGUE = "INV_ThrowingKnife_04", PRIEST = "INV_Staff_30",
  DEATHKNIGHT = "Spell_Deathknight_ClassIcon", SHAMAN = "Spell_Nature_BloodLust", MAGE = "INV_Staff_13", WARLOCK = "Spell_Nature_FaerieFire", DRUID = "INV_Misc_MonsterClaw_04" }

---------------------------------------------------------------------------
-- Vista
---------------------------------------------------------------------------
local function makeTile(parent)
  local t = CreateFrame("Button", nil, parent)
  t:SetHeight(64)
  S.Piece(t, "fila", "BACKGROUND", { k = 0.42 })
  S.Piece(t, "fila_sel", "HIGHLIGHT", { k = 0.42, add = true, color = { 1, 1, 1, 0.45 } })
  t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  t.icon = t:CreateTexture(nil, "ARTWORK")
  t.icon:SetWidth(36); t.icon:SetHeight(36)
  t.icon:SetPoint("LEFT", t, "LEFT", 16, 0)
  S.IconFrame(t, t.icon, 36)
  t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  t.title = S.Text(t, 13, COL.gold, S.FONT_TITLE)
  t.title:SetPoint("TOPLEFT", t.icon, "TOPRIGHT", 12, 2)
  t.title:SetPoint("RIGHT", t, "RIGHT", -8, 0)
  t.title:SetHeight(14)
  t.desc = S.Text(t, 11, COL.muted)
  t.desc:SetPoint("TOPLEFT", t.title, "BOTTOMLEFT", 0, -2)
  t.desc:SetPoint("RIGHT", t, "RIGHT", -8, 0)
  t.desc:SetHeight(24); t.desc:SetJustifyV("TOP")
  if t.desc.SetWordWrap then t.desc:SetWordWrap(true) end
  t.mark = S.Tex(t, "OVERLAY", COL.accent); t.mark:SetWidth(3)
  t.mark:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 0); t.mark:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 0, 0)
  t:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(self.item.name, 1, 0.82, 0); GameTooltip:AddLine(self.item.desc or "", 1, 1, 1, true)
    if self.item.create then GameTooltip:AddLine(L["Clic: crear y abrir. Ctrl + clic: crear y seguir aquí."], 0.6, 0.6, 0.66, true) end
    GameTooltip:Show()
  end)
  t:SetScript("OnLeave", function(self) GameTooltip:Hide() end)
  return t
end

function UI.BuildGallery(parent)
  local g = CreateFrame("Frame", nil, parent)
  g.category = "new"
  -- columna de categorías
  local nav = S.Scroll(g)
  nav:SetPoint("TOPLEFT", g, "TOPLEFT", 0, 0); nav:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", 0, 0)
  nav:SetWidth(190)
  local split = S.Tex(g, "ARTWORK", COL.line); split:SetWidth(1)
  split:SetPoint("TOPLEFT", nav, "TOPRIGHT", 4, 0); split:SetPoint("BOTTOMLEFT", nav, "BOTTOMRIGHT", 4, 0)
  g.nav, g.navRows = nav, {}
  -- buscador y aviso del grupo de destino
  local search = S.Edit(g, 200, 26)
  search:SetPoint("TOPLEFT", nav, "TOPRIGHT", 14, 0); search:SetPoint("RIGHT", g, "RIGHT", -8, 0)
  search.edit:SetPoint("TOPLEFT", search, "TOPLEFT", 26, 0)
  S.Icon(search, "lupa", 13, COL.muted):SetPoint("LEFT", search, "LEFT", 7, 0)
  S.Placeholder(search, L["Buscar en todas las plantillas y herramientas"]):SetPoint("LEFT", search, "LEFT", 27, 0)
  search.onTextChanged = function(text) g.query = string.lower(C.trim(text or "")); if g:IsShown() then g:Render() end end
  g.search = search
  g.where = S.Text(g, 11, COL.muted)
  g.where:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 2, -6)
  local sc = S.Scroll(g)
  sc:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -24); sc:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", 0, 0)
  g.scroll, g.tiles, g.titles = sc, {}, {}

  function g:RenderNav()
    local y = 0
    for i, c in ipairs(self.cats) do
      local r = self.navRows[i]
      if not r then
        r = CreateFrame("Button", nil, nav.content)
        r:SetHeight(31)
        r.sel = S.Piece(r, "fila_sel", "BACKGROUND", { k = 0.30 })
        local hl = S.Art(r, "fila", "HIGHLIGHT", { COL.accent[1], COL.accent[2], COL.accent[3], 0.4 }, true); hl:SetAllPoints(r)
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetWidth(20); r.icon:SetHeight(20); r.icon:SetPoint("LEFT", r, "LEFT", 8, 0)
        r.text = S.Text(r, 13); r.text:SetPoint("LEFT", r.icon, "RIGHT", 8, 0); r.text:SetPoint("RIGHT", r, "RIGHT", -2, 0)
        self.navRows[i] = r
      end
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", nav.content, "TOPLEFT", 0, -y); r:SetPoint("RIGHT", nav.content, "RIGHT", 0, 0)
      y = y + 32
      r.text:SetText(c[2])
      local on = c[1] and c[1] == self.category and (self.query or "") == ""
      if on then r.sel:Show() else r.sel:Hide() end
      if not c[1] then
        r.icon:Hide(); r.text:SetTextColor(COL.muted[1], COL.muted[2], COL.muted[3], 1); r:EnableMouse(false)
      else
        r:EnableMouse(true); r.icon:Show()
        local cc = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
        if c.class then
          r.icon:SetTexture(ICON .. (CLASS_ICON[c.class] or "INV_Misc_Book_09")); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); r.icon:SetVertexColor(1, 1, 1, 1)
        else
          r.icon:SetTexture(S.IconPath(c[3])); r.icon:SetTexCoord(0, 1, 0, 1)
          local k = on and COL.accent or COL.muted; r.icon:SetVertexColor(k[1], k[2], k[3], 1)
        end
        if cc then r.text:SetTextColor(cc.r, cc.g, cc.b, 1) else r.text:SetTextColor(COL.text[1], COL.text[2], COL.text[3], 1) end
        r:SetScript("OnClick", function() search:SetText(""); g.query = ""; g.category = c[1]; g:Render(); sc:ScrollToTop() end)
      end
      r:Show()
    end
    for i = #self.cats + 1, #self.navRows do self.navRows[i]:Hide() end
    nav:SetContentHeight(y)
  end

  function g:Sections()
    local q = self.query or ""
    if q == "" then
      for _, c in ipairs(self.cats) do if c[1] == self.category then return (c.build or c[4])() end end
      return {}
    end
    local out = {}
    for _, i in ipairs({ 1, 3, 2, 6, 7 }) do
      local c = self.cats[i]
      for _, s in ipairs((c.build or c[4])()) do
        local hit = { title = s.title }
        local whole = string.find(string.lower(s.title), q, 1, true)
        for _, it in ipairs(s) do
          if whole or string.find(string.lower(it.name .. " " .. (it.desc or "")), q, 1, true) then hit[#hit + 1] = it end
        end
        if #hit > 0 then out[#out + 1] = hit end
      end
    end
    if #out == 0 then out[1] = { title = L["Sin resultados"], empty = L["Prueba con otra palabra: un hechizo, una clase o un tipo de aura."] } end
    return out
  end

  local function pick(item, button)
    if button == "RightButton" then if item.menu then item.menu() end return end
    if item.run then item.run() return end
    local ok, id, err = pcall(item.create, UI.TargetGroup())
    if not ok or not id then WGA.Print(tostring((not ok and id) or err or L["No se pudo crear."])) return end
    if IsControlKeyDown and IsControlKeyDown() then
      WGA.Print(string.format(L["Creada: %s"], id))
      UI.RefreshTree()
    else
      UI.OpenTab(item.tab or "display")
      UI.Select(id)
    end
  end

  function g:Render()
    self.cats = categories()
    self:RenderNav()
    local target = UI.TargetGroup()
    self.where:SetText(target and string.format(L["Se crearán dentro del grupo «%s»."], target) or L["Se crearán sueltas. Elige antes un grupo en la lista para meterlas dentro."])
    local content = sc.content
    local width = math.max(260, (sc.scroll:GetWidth() or 500) - 6)
    local cols = math.max(1, math.floor(width / 215))
    local tw = math.floor((width - (cols - 1) * 8) / cols)
    local y, n = 4, 0
    local sections = self:Sections()
    for si, s in ipairs(sections) do
      local fs = self.titles[si]
      if not fs then
        fs = S.Text(content, 17, COL.gold, S.FONT_EPIC)
        fs.rule = S.Art(content, "fila", "ARTWORK", COL.gold); fs.rule:SetHeight(1)
        fs.rule:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -2); fs.rule:SetWidth(320)
        fs.note = S.Text(content, 12, COL.muted)
        if fs.note.SetWordWrap then fs.note:SetWordWrap(true) end
        self.titles[si] = fs
      end
      fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", content, "TOPLEFT", 2, -y)
      fs:SetText(s.title); fs:Show(); fs.rule:Show()
      y = y + 32
      if #s == 0 and s.empty then
        fs.note:ClearAllPoints(); fs.note:SetPoint("TOPLEFT", content, "TOPLEFT", 2, -y); fs.note:SetWidth(width)
        fs.note:SetText(s.empty); fs.note:Show()
        y = y + 40
      else fs.note:Hide() end
      for i, item in ipairs(s) do
        n = n + 1
        local t = self.tiles[n]
        if not t then t = makeTile(content); self.tiles[n] = t end
        t.item = item
        t:SetWidth(tw)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", content, "TOPLEFT", ((i - 1) % cols) * (tw + 8), -y - math.floor((i - 1) / cols) * 72)
        t.icon:SetTexture(item.icon)
        t.title:SetText(item.name); t.title:SetFont(S.FONT_TITLE, 13, "")
        if (t.title:GetStringWidth() or 0) > tw - 76 then t.title:SetFont(S.FONT_TITLE, 11, "") end
        t.desc:SetText(item.desc or "")
        if item.pack then t.mark:Show() else t.mark:Hide() end
        t:SetScript("OnClick", function(self, button) pick(self.item, button or arg1) end)
        t:Show()
      end
      if #s > 0 then y = y + math.ceil(#s / cols) * 72 + 12 end
    end
    for i = n + 1, #self.tiles do self.tiles[i]:Hide() end
    for i = #sections + 1, #self.titles do self.titles[i]:Hide(); self.titles[i].rule:Hide(); self.titles[i].note:Hide() end
    sc:SetContentHeight(y)
  end

  function g:Open(category)
    if category and category ~= self.category then self.category = category; sc:ScrollToTop() end
    if category then search:SetText(""); self.query = "" end
    self:Render()
  end
  return g
end
