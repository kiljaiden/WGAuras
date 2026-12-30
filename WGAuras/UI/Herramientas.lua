-- WarGames Auras - ventanas de las herramientas Wargames (novedades)
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L
local S = WGA.Skin
local COL = S.colors
local UI = WGA.UI

---------------------------------------------------------------------------
-- Ventana de lista genérica: título, ayuda, cuadro de texto opcional y filas
-- con icono, texto y botones. Se arma una vez y se vuelve a llenar.
---------------------------------------------------------------------------
local win
local function getWin()
  if win then return win end
  local w = S.Panel(UIParent, COL.bg, COL.borderHi)
  w:SetFrameStrata("DIALOG")
  w:SetWidth(560); w:SetHeight(460)
  w:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  w:EnableMouse(true)
  w:SetMovable(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", function(self) self:StartMoving() end)
  w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  w.logo = w:CreateTexture(nil, "ARTWORK")
  S.Medal(w.logo)
  w.logo:SetWidth(28); w.logo:SetHeight(28)
  w.logo:SetPoint("TOPLEFT", w, "TOPLEFT", 12, -10)
  w.title = S.Text(w, 16, COL.gold, S.FONT_EPIC)
  w.title:SetPoint("LEFT", w.logo, "RIGHT", 8, 0)
  w.close = S.Button(w, "X", 24, 22)
  w.close:SetPoint("TOPRIGHT", w, "TOPRIGHT", -10, -10)
  w.close:SetScript("OnClick", function() w:Hide() end)
  w.hint = S.Text(w, 11, COL.muted)
  w.hint:SetPoint("TOPLEFT", w, "TOPLEFT", 14, -44)
  w.hint:SetPoint("RIGHT", w, "RIGHT", -14, 0)
  if w.hint.SetWordWrap then w.hint:SetWordWrap(true) end
  w.input = S.Edit(w, 380, 24)
  w.inputBtn = S.Button(w, "", 130, 24, "accent")
  w.scroll = S.Scroll(w)
  w.scroll:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -12, 12)
  w.rows = {}
  w:Hide()
  win = w
  UI.listWindow = w
  return w
end

local function row(w, i)
  local r = w.rows[i]
  if r then return r end
  r = CreateFrame("Frame", nil, w.scroll.content)
  S.Piece(r, "fila", "BACKGROUND", { k = 0.36 })
  r:SetHeight(44)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetWidth(30); r.icon:SetHeight(30)
  r.icon:SetPoint("LEFT", r, "LEFT", 9, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.text = S.Text(r, 12, COL.text)
  r.text:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, -1)
  r.sub = S.Text(r, 10, COL.muted)
  r.sub:SetPoint("TOPLEFT", r.text, "BOTTOMLEFT", 0, -3)
  r.btns = {}
  w.rows[i] = r
  return r
end

function UI.ShowList(opts)
  local w = getWin()
  w.opts = opts
  w.title:SetText(opts.title or "")
  w.hint:SetText(opts.hint or "")
  local top = 44 + math.max(14, (w.hint:GetStringHeight() or 14)) + 8
  if opts.input then
    w.input:ClearAllPoints()
    w.input:SetPoint("TOPLEFT", w, "TOPLEFT", 14, -top)
    w.input:SetWidth(opts.input.width or 380)
    w.input:SetText(opts.input.text or "")
    w.inputBtn:ClearAllPoints()
    w.inputBtn:SetPoint("LEFT", w.input, "RIGHT", 8, 0)
    w.inputBtn:SetLabel(opts.input.button or L["Aceptar"])
    local function go() opts.input.fn(w.input:GetText() or ""); UI.RefreshList() end
    w.inputBtn:SetScript("OnClick", go)
    w.input.edit:SetScript("OnEnterPressed", function(self) self:ClearFocus(); go() end)
    w.input:Show(); w.inputBtn:Show()
    top = top + 32
  else
    w.input:Hide(); w.inputBtn:Hide()
  end
  w.scroll:ClearAllPoints()
  w.scroll:SetPoint("TOPLEFT", w, "TOPLEFT", 12, -top)
  w.scroll:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -12, 12)
  w:Show()
  UI.RefreshList()
  return w
end

function UI.RefreshList()
  local w = win
  if not w or not w:IsShown() or not w.opts then return end
  local rows = w.opts.rows and w.opts.rows() or {}
  local width = math.max(300, (w:GetWidth() or 560) - 40)
  w.scroll.content:SetWidth(width)
  local y = 0
  for i, info in ipairs(rows) do
    local r = row(w, i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", w.scroll.content, "TOPLEFT", 0, -y)
    r:SetWidth(width)
    if info.icon then r.icon:SetTexture(info.icon); r.icon:Show() else r.icon:Hide() end
    r.text:SetText(info.text or "")
    r.sub:SetText(info.sub or "")
    local bx = -9
    for bi, b in ipairs(info.buttons or {}) do
      local btn = r.btns[bi]
      if not btn then btn = S.Button(r, "", 86, 22); r.btns[bi] = btn end
      btn:SetWidth(b.width or 86)
      btn:ClearAllPoints()
      btn:SetPoint("RIGHT", r, "RIGHT", bx, 0)
      bx = bx - (b.width or 86) - 4
      btn:SetLabel(b.label)
      btn:SetScript("OnClick", function() b.fn(); UI.RefreshList() end)
      btn:Show()
    end
    for bi = #(info.buttons or {}) + 1, #r.btns do r.btns[bi]:Hide() end
    r.text:SetPoint("RIGHT", r, "RIGHT", bx - 4, 0)
    r:Show()
    y = y + 48
  end
  for i = #rows + 1, #w.rows do w.rows[i]:Hide() end
  if #rows == 0 and w.opts.empty then
    local r = row(w, 1)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", w.scroll.content, "TOPLEFT", 0, 0); r:SetWidth(width)
    r.icon:Hide(); r.text:SetPoint("RIGHT", r, "RIGHT", -12, 0); r.text:SetText(w.opts.empty); r.sub:SetText("")
    for _, b in ipairs(r.btns) do b:Hide() end
    r:Show()
    y = 48
  end
  w.scroll:SetContentHeight(y + 4)
end

local function select(id) if id and UI.Select then SlashCmdList["WGAURAS"](""); UI.Select(id) end end
local function target() return UI.TargetGroup and UI.TargetGroup() or nil end
local function fmtTime(s) s = math.floor(s or 0); if s >= 3600 then return string.format("%dh %dm", s / 3600, (s % 3600) / 60) end return string.format("%dm %ds", s / 60, s % 60) end

---------------------------------------------------------------------------
-- 4. Asistente en español
---------------------------------------------------------------------------
local assistantLog = {}
function UI.ShowAssistant()
  UI.ShowList({
    title = L["Asistente en español"],
    hint = L["Escribe lo que quieres en una frase. Ejemplos: \"avísame cuando me falte Intelecto Arcano\", \"reutilización de Evocación con sonido\", \"Corrupción en el objetivo como barra\", \"cuando salte Racha caliente\", \"salud menor a 35\"."],
    input = { button = L["Crear aura"], fn = function(text)
      local id, msg = WGA.AssistantCreate(text, target())
      table.insert(assistantLog, 1, { text = text, id = id, msg = id and string.format(L["Creada: %s"], id) or msg })
    end },
    rows = function()
      local out = {}
      for _, e in ipairs(assistantLog) do
        out[#out + 1] = { icon = e.id and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady", text = e.text, sub = e.msg,
          buttons = e.id and WGA.GetData(e.id) and { { label = L["Abrir"], fn = function() select(e.id) end } } or nil }
      end
      return out
    end,
    empty = L["Todavía no creaste nada con el asistente."],
  })
end

---------------------------------------------------------------------------
-- 1. Avisos y barras de Centinela a aura en un clic
---------------------------------------------------------------------------
function UI.ShowBossEvents()
  UI.ShowList({
    title = L["Avisos de jefe a aura"],
    hint = L["Avisos y barras recientes de Centinela (y de DBM o BigWigs), y los de tus ensayos grabados. Un clic crea el aura que los muestra."],
    rows = function()
      local out = {}
      for _, e in ipairs(WGA.RecentBossEvents()) do
        out[#out + 1] = { icon = e.icon or "Interface\\Icons\\INV_Misc_QuestionMark", text = e.text,
          sub = (e.kind == "bar" and L["Barra"] or L["Aviso"]) .. (e.from and (" · " .. e.from) or ""),
          buttons = { { label = L["Crear aura"], width = 96, fn = function() select(WGA.CreateFromBossEvent(e, target())) end } } }
      end
      return out
    end,
    empty = L["Aún no hay avisos. Aparecen cuando Centinela avisa en una pelea, o cuando reproduces un ensayo."],
  })
end

---------------------------------------------------------------------------
-- 2. Ensayo de encuentro
---------------------------------------------------------------------------
function UI.ShowRehearsals()
  UI.ShowList({
    title = L["Ensayo de encuentro"],
    hint = L["WG Auras graba las barras y avisos de cada pelea contra un jefe. Reprodúcelos fuera de combate para ver cómo responden tus auras, sin entrar a la banda."],
    rows = function()
      local out = {}
      if WGA.IsRecording() then
        out[#out + 1] = { icon = "Interface\\Icons\\Ability_Rogue_Sprint", text = L["Grabando..."], buttons = { { label = L["Detener"], fn = function() WGA.StopRecording() end } } }
      else
        out[#out + 1] = { icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", text = L["Grabar a mano"], sub = L["Graba desde ahora hasta que pulses Detener o salgas de combate."],
          buttons = { { label = L["Grabar"], fn = function() WGA.StartRecording() end } } }
      end
      local list = { WGA.demoRehearsal }
      for _, r in ipairs(WGA.db.rehearsals or {}) do list[#list + 1] = r end
      for i, r in ipairs(list) do
        local btns = { { label = L["Reproducir"], fn = function() WGA.PlayRehearsal(r) end }, { label = L["x2"], width = 40, fn = function() WGA.PlayRehearsal(r, 2) end },
          { label = L["Parar"], width = 60, fn = function() WGA.StopRehearsal() end } }
        if i > 1 then btns[#btns + 1] = { label = L["Borrar"], width = 60, fn = function() table.remove(WGA.db.rehearsals, i - 1) end } end
        out[#out + 1] = { icon = "Interface\\Icons\\Achievement_Boss_Illidan", text = r.name or "?",
          sub = string.format(L["%d sucesos · %s %s"], #(r.events or {}), fmtTime(r.length), r.date or ""), buttons = btns }
      end
      return out
    end,
  })
end

---------------------------------------------------------------------------
-- 3. Grabador de pelea
---------------------------------------------------------------------------
function UI.ShowFight()
  local f = WGA.lastFight
  UI.ShowList({
    title = L["Grabador de pelea"],
    hint = f and string.format(L["Tu última pelea duró %s. Estas auras te ayudarían y todavía no las tienes:"], fmtTime(f.duration))
      or L["Pelea al menos 15 segundos y vuelve: WG Auras mira tus reutilizaciones, alertas, perjuicios y lo que recibes, y te propone auras."],
    rows = function()
      local out = {}
      for _, item in ipairs(WGA.FightSuggestions()) do
        local name, _, icon = GetSpellInfo(item[2])
        out[#out + 1] = { icon = icon, text = name, sub = string.format(L["%s · %d veces"], WGA.templateKindNames[item[1]] or "", item.count or 0),
          buttons = { { label = L["Crear aura"], width = 96, fn = function() select(WGA.CreateTemplateItem(item, target())) end } } }
      end
      return out
    end,
    empty = f and L["No hay nada nuevo que sugerir: ya tienes auras para todo lo importante."] or nil,
  })
end

---------------------------------------------------------------------------
-- 11. Doctor de auras
---------------------------------------------------------------------------
local LEVEL_ICON = { error = "Interface\\RaidFrame\\ReadyCheck-NotReady", warn = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew", info = "Interface\\FriendsFrame\\InformationIcon" }
function UI.ShowDoctor()
  UI.ShowList({
    title = L["Doctor de auras"],
    hint = L["Revisa todas tus auras: hechizos que no existen en este cliente, código con errores, anclajes rotos, clases que no hay, grupos vacíos y auras que nunca se muestran."],
    rows = function()
      local out = {}
      for _, p in ipairs(WGA.Diagnose()) do
        out[#out + 1] = { icon = LEVEL_ICON[p.level], text = p.id, sub = p.text, buttons = WGA.GetData(p.id) and { { label = L["Abrir"], fn = function() select(p.id) end } } or nil }
      end
      return out
    end,
    empty = L["Todo bien: no encontré problemas."],
  })
end

---------------------------------------------------------------------------
-- 5. Biblioteca Wargames (hermandad)
---------------------------------------------------------------------------
function UI.ShowLibrary()
  WGA.RefreshLibrary()
  UI.ShowList({
    title = L["Biblioteca Wargames"],
    hint = L["Auras que comparten los miembros de tu hermandad con WG Auras. Publica las tuyas desde el menú de cada aura (clic derecho). Si alguien publica una versión nueva de un aura que tienes, te aviso."],
    rows = function()
      local out = {}
      for _, e in ipairs(WGA.LibraryEntries()) do
        local sub = string.format(L["De %s · versión %s"], e.from, e.version ~= "" and e.version or "?")
        if e.mine then sub = sub .. " · " .. string.format(L["la tienes como '%s'"], e.mine) end
        out[#out + 1] = { icon = WGA.EMBLEM, text = e.name, sub = sub, buttons = { { label = e.mine and L["Actualizar"] or L["Pedir"], fn = function() WGA.RequestAura(e.from, e.name) end } } }
      end
      return out
    end,
    empty = L["Nadie de tu hermandad ha publicado auras todavía (o no está conectado)."],
  })
end
WGA.On("LIBRARY", function() if win and win:IsShown() and win.opts and win.opts.title == L["Biblioteca Wargames"] then UI.RefreshList() end end)

-- 6. Paquete de banda: cada jugador acepta o no
local confirm
function UI.ShowConfirm(text, yes, no)
  if not confirm then
    confirm = S.Panel(UIParent, COL.bg, COL.borderHi)
    confirm:SetFrameStrata("FULLSCREEN_DIALOG")
    confirm:SetWidth(380); confirm:SetHeight(120)
    confirm:SetPoint("TOP", UIParent, "TOP", 0, -160)
    confirm:EnableMouse(true)
    confirm.text = S.Text(confirm, 13, COL.text)
    confirm.text:SetPoint("TOPLEFT", confirm, "TOPLEFT", 16, -16)
    confirm.text:SetPoint("RIGHT", confirm, "RIGHT", -16, 0)
    if confirm.text.SetWordWrap then confirm.text:SetWordWrap(true) end
    confirm.yes = S.Button(confirm, L["Aceptar"], 110, 26, "accent")
    confirm.yes:SetPoint("BOTTOMRIGHT", confirm, "BOTTOM", -4, 12)
    confirm.no = S.Button(confirm, L["Rechazar"], 110, 26)
    confirm.no:SetPoint("BOTTOMLEFT", confirm, "BOTTOM", 4, 12)
  end
  confirm.text:SetText(text)
  confirm.yes:SetScript("OnClick", function() confirm:Hide(); if yes then yes() end end)
  confirm.no:SetScript("OnClick", function() confirm:Hide(); if no then no() end end)
  confirm:Show()
  return confirm
end
function UI.ShowOffer(sender, name, version)
  UI.ShowConfirm(string.format(L["%s te ofrece el paquete '%s'%s. Se revisa antes de importar. ¿Lo quieres?"], sender, name,
    (version and version ~= "") and (" v" .. version) or ""), function() WGA.AcceptOffer(sender, name) end)
end

---------------------------------------------------------------------------
-- 8. Disposiciones y 9. Perfiles
---------------------------------------------------------------------------
local function situationName(key) for _, s in ipairs(WGA.situations) do if s[1] == key then return s[2] end end return key end
function UI.ShowLayouts()
  UI.ShowList({
    title = L["Disposiciones por situación"],
    hint = L["Guarda la posición de todas tus auras con un nombre. Asigna una disposición a cada situación (solo, grupo, banda, arena, campo de batalla) y cambia sola al entrar."],
    input = { text = "", button = L["Guardar actual"], fn = function(text) text = WGA.Compat.trim(text or ""); if text ~= "" then WGA.SaveLayout(text) end end },
    rows = function()
      local out = {}
      local names = {}
      for name in pairs(WGA.db.layouts or {}) do names[#names + 1] = name end
      table.sort(names)
      local auto = WGA.db.layoutAuto or {}
      for _, name in ipairs(names) do
        local used = {}
        for k, v in pairs(auto) do if v == name then used[#used + 1] = situationName(k) end end
        out[#out + 1] = { icon = "Interface\\Icons\\INV_Misc_Map_01", text = name .. (WGA.db.activeLayout == name and ("  |cff55ff55" .. L["(activa)"] .. "|r") or ""),
          sub = #used > 0 and (L["Automática en: "] .. table.concat(used, ", ")) or L["Sin situación asignada"],
          buttons = {
            { label = L["Aplicar"], width = 64, fn = function() WGA.ApplyLayout(name) end },
            { label = L["Usar aquí"], width = 74, fn = function()
              WGA.db.layoutAuto = WGA.db.layoutAuto or {}
              WGA.db.layoutAuto[WGA.CurrentSituation()] = name
              WGA.Print(string.format(L["'%s' se aplicará sola en: %s"], name, situationName(WGA.CurrentSituation())))
            end },
            { label = L["Borrar"], width = 60, fn = function() WGA.DeleteLayout(name) end } } }
      end
      return out
    end,
    empty = L["Mueve tus auras como te gusten y guarda la disposición con un nombre."],
  })
end
function UI.ShowProfiles()
  UI.ShowList({
    title = L["Perfiles por personaje y especialización"],
    hint = string.format(L["Un perfil recuerda qué auras están activadas. Asígnalo a este personaje y especialización (%s) y se aplica solo al entrar o al cambiar de especialización."], WGA.ProfileKey()),
    input = { text = "", button = L["Guardar actual"], fn = function(text) text = WGA.Compat.trim(text or ""); if text ~= "" then WGA.SaveProfile(text) end end },
    rows = function()
      local out = {}
      local names = {}
      for name in pairs(WGA.db.profiles or {}) do names[#names + 1] = name end
      table.sort(names)
      local mine = WGA.db.profileFor and WGA.db.profileFor[WGA.ProfileKey()]
      for _, name in ipairs(names) do
        local off = 0
        for _ in pairs(WGA.db.profiles[name].off or {}) do off = off + 1 end
        out[#out + 1] = { icon = "Interface\\Icons\\INV_Misc_Book_11", text = name .. (mine == name and ("  |cff55ff55" .. L["(de este personaje)"] .. "|r") or ""),
          sub = string.format(L["%d auras desactivadas"], off),
          buttons = { { label = L["Aplicar"], width = 64, fn = function() WGA.ApplyProfile(name) end },
            { label = L["Asignar"], width = 64, fn = function() WGA.AssignProfile(name) end },
            { label = L["Borrar"], width = 60, fn = function() WGA.db.profiles[name] = nil end } } }
      end
      return out
    end,
    empty = L["Activa o desactiva auras y guarda el resultado como perfil."],
  })
end

---------------------------------------------------------------------------
-- 17. Paquetes del launcher
---------------------------------------------------------------------------
local STATE = { nuevo = "Nuevo", actualizar = "Hay actualización", instalado = "Instalado" }
function UI.ShowLauncher()
  UI.ShowList({
    title = L["Paquetes del launcher"],
    hint = L["El launcher de Wargames puede traer auras listas en el addon WGAuras_Paquetes. Aquí las instalas o las actualizas sin perder tu posición ni tus opciones."],
    rows = function()
      local out = {}
      for _, e in ipairs(WGA.LauncherPackages()) do
        local btn = e.state ~= "instalado" and { { label = e.state == "nuevo" and L["Instalar"] or L["Actualizar"], fn = function() select(WGA.InstallLauncherPackage(e)) end } } or nil
        out[#out + 1] = { icon = WGA.EMBLEM, text = string.format("%s %s", e.name or "?", e.version and ("v" .. e.version) or ""),
          sub = L[STATE[e.state]] .. (e.desc and (" · " .. e.desc) or ""), buttons = btn }
      end
      return out
    end,
    empty = L["No hay paquetes. Instala o actualiza WGAuras_Paquetes desde el launcher de Wargames."],
  })
end

---------------------------------------------------------------------------
-- 15. Historial de versiones de un aura (y 13. estadísticas)
---------------------------------------------------------------------------
function UI.ShowHistory(id)
  local shows, secs, last = WGA.UsageStats(id)
  UI.ShowList({
    title = string.format(L["Historial: %s"], id),
    hint = string.format(L["Se mostró %d veces, en total %s. Última vez: %s. Se guardan las últimas 10 versiones."], shows, fmtTime(secs), last and date and date("%d/%m %H:%M", last) or L["nunca"]),
    rows = function()
      local out = {}
      local h = WGA.HistoryList(id)
      for i = #h, 1, -1 do
        local e = h[i]
        out[#out + 1] = { icon = "Interface\\Icons\\INV_Misc_PocketWatch_02", text = (date and date("%d/%m/%Y %H:%M", e.time or 0) or tostring(e.time)),
          sub = (e.version and e.version ~= "") and ("v" .. e.version) or e.name,
          buttons = { { label = L["Volver a esta"], width = 100, fn = function() if WGA.RestoreHistory(id, i) then select(id) end end } } }
      end
      return out
    end,
    empty = L["Todavía no hay versiones guardadas. Se guardan solas cuando cambias el aura."],
  })
end

---------------------------------------------------------------------------
-- ¿Por qué no se ve?, copias de seguridad y traer auras de otros addons
---------------------------------------------------------------------------
function UI.ShowExplain(id)
  UI.ShowList({
    title = string.format(L["¿Por qué no se ve? %s"], id),
    hint = L["Lo que falla ahora mismo, revisado en vivo. Pulsa Revisar para mirarlo otra vez."],
    input = { text = id, button = L["Revisar"], fn = function(text) if WGA.GetData(text) then id = text end end },
    rows = function()
      local out = {}
      for _, e in ipairs(WGA.Explain(id)) do out[#out + 1] = { icon = LEVEL_ICON[e[1]], text = e[2] } end
      return out
    end,
    empty = L["No encontré ningún impedimento."],
  })
end

function UI.ShowBackups()
  UI.ShowList({
    title = L["Copias de seguridad"],
    hint = L["Se guarda una copia al día y se conservan las tres últimas. «Lo que falta» solo devuelve las auras borradas; «Todo» deja las auras como estaban ese día."],
    rows = function()
      local out = { { icon = "Interface\\Icons\\INV_Misc_Note_01", text = L["Hacer una copia ahora"], buttons = { { label = L["Copiar"], fn = function() WGA.MakeBackup(L["A mano"]); UI.RefreshList() end } } } }
      local b = WGA.db.backups or {}
      for i = #b, 1, -1 do
        local e = b[i]
        out[#out + 1] = { icon = "Interface\\Icons\\INV_Misc_Book_09", text = date and date("%d/%m/%Y %H:%M", e.time or 0) or tostring(e.time),
          sub = string.format(L["%d auras"], e.count or 0) .. (e.label and (" - " .. e.label) or ""),
          buttons = {
            { label = L["Lo que falta"], width = 100, fn = function() WGA.Print(string.format(L["Recuperadas %d auras."], WGA.RestoreBackup(i, true))); if UI.RefreshTree then UI.RefreshTree() end end },
            { label = L["Todo"], fn = function() UI.ShowConfirm(L["¿Dejar todas las auras como en esa copia? Antes se guarda una copia de lo que tienes ahora."], function() WGA.RestoreBackup(i); if UI.RefreshTree then UI.RefreshTree() end end) end },
          } }
      end
      return out
    end,
    empty = "",
  })
end

function UI.ShowForeign()
  UI.ShowList({
    title = L["Traer de WeakAuras y Pathwatch"],
    hint = L["Lista las auras de esos addons si están activados. Se convierte una copia: allí no cambia nada."],
    rows = function()
      local out, list = {}, WGA.ForeignAuras()
      local pending = 0
      for _, e in ipairs(list) do if not e.dup then pending = pending + 1 end end
      if pending > 1 then
        out[1] = { icon = "Interface\\Icons\\INV_Box_02", text = string.format(L["Traer las %d que aún no tienes"], pending), sub = L["Puede tardar unos segundos."],
          buttons = { { label = L["Traer todas"], width = 100, fn = function()
            local ok, bad = 0, 0
            for _, e in ipairs(list) do if not e.dup then
              local good, id = pcall(WGA.ImportForeign, e)
              if good and id then ok = ok + 1 else bad = bad + 1 end
            end end
            WGA.Print(string.format(L["Traídas %d; con error %d."], ok, bad))
            if UI.RefreshTree then UI.RefreshTree() end
            UI.RefreshList()
          end } } }
      end
      for _, e in ipairs(list) do
        out[#out + 1] = { icon = e.count > 0 and "Interface\\Icons\\INV_Misc_Bag_10" or "Interface\\Icons\\INV_Misc_Gem_01", text = e.name,
          sub = e.source .. (e.count > 0 and (" - " .. string.format(L["%d auras"], e.count)) or "") .. (e.dup and (" - " .. L["ya la tienes"]) or ""),
          buttons = { { label = e.dup and L["Actualizar"] or L["Traer"], fn = function()
            local good, id, notes = pcall(WGA.ImportForeign, e)
            if good and id then
              for _, n in ipairs(notes or {}) do WGA.Print(n) end
              select(id)
            else WGA.Print(tostring(notes or id)) end
            UI.RefreshList()
          end } } }
      end
      return out
    end,
    empty = L["No hay datos de WeakAuras ni de Pathwatch en esta sesión. Activa uno de esos addons y vuelve a entrar."],
  })
end

---------------------------------------------------------------------------
-- Galería y menú de cada aura
---------------------------------------------------------------------------
function UI.GalleryTools()
  return {
    { "Interface\\Icons\\INV_Misc_Note_02", L["Asistente en español"], L["Escribe una frase y se crea el aura."], UI.ShowAssistant },
    { "Interface\\Icons\\Spell_Holy_SealOfWrath", L["Avisos de jefe a aura"], L["Convierte un aviso de Centinela en aura con un clic."], UI.ShowBossEvents },
    { "Interface\\Icons\\Achievement_Boss_Illidan", L["Ensayo de encuentro"], L["Repite las barras y avisos de una pelea grabada."], UI.ShowRehearsals },
    { "Interface\\Icons\\Ability_Warrior_BattleShout", L["Grabador de pelea"], L["Propone auras con lo que pasó en tu última pelea."], UI.ShowFight },
    { "Interface\\Icons\\Spell_Holy_FlashHeal", L["Doctor de auras"], L["Busca problemas en todas tus auras."], UI.ShowDoctor },
    { "Interface\\Icons\\INV_Misc_EngGizmos_30", L["Traer de WeakAuras y Pathwatch"], L["Convierte con un clic las auras que ya tienes allí."], UI.ShowForeign },
    { "Interface\\Icons\\INV_Misc_Book_09", L["Copias de seguridad"], L["Recupera auras borradas o vuelve a un día anterior."], UI.ShowBackups },
    { "Interface\\Icons\\INV_Misc_Gem_Variety_01", L["Cambiar medios que faltan"], L["Pone medios de WG Auras donde un aura pide archivos de un addon que no tienes."],
      function() WGA.MakeBackup(L["Antes de cambiar medios"]); WGA.Print(string.format(L["Cambiados %d medios."], WGA.ReplaceMissingMedia())) end },
    { "Interface\\Icons\\Spell_Nature_TimeStop", L["Ahorro con pocos FPS"], WGA.db.saver == false and L["Apagado. Clic para encenderlo."] or L["Encendido: con menos de 22 FPS las auras se revisan más espaciadas. Clic para apagarlo."],
      function() WGA.db.saver = (WGA.db.saver == false) and true or false; if UI.ShowGallery then UI.ShowGallery() end end },
    { WGA.EMBLEM or "Interface\\Icons\\INV_Misc_Book_09", L["Biblioteca Wargames"], L["Auras publicadas por tu hermandad."], UI.ShowLibrary },
    { "Interface\\Icons\\INV_Misc_Map_01", L["Disposiciones"], L["Posiciones guardadas que cambian solas según la situación."], UI.ShowLayouts },
    { "Interface\\Icons\\INV_Misc_Book_11", L["Perfiles"], L["Qué auras usa cada personaje y especialización."], UI.ShowProfiles },
    { "Interface\\Icons\\INV_Box_02", L["Paquetes del launcher"], L["Instala o actualiza auras que trae el launcher."], UI.ShowLauncher },
    { "Interface\\Icons\\Spell_Shadow_Charm", L["Modo transmisión"], WGA.StreamerMode() and L["Activado: los nombres se ocultan. Clic para quitarlo."] or L["Oculta los nombres de jugadores en tus auras."],
      function() WGA.SetStreamerMode(not WGA.StreamerMode()); if UI.ShowGallery then UI.ShowGallery() end end },
    { "Interface\\Icons\\Spell_Nature_Polymorph", L["Imanes"], WGA.db.magnets == false and L["Apagados. Clic para encenderlos."] or L["Encendidos: al soltar un aura se alinea con las demás. Clic para apagarlos."],
      function() WGA.db.magnets = (WGA.db.magnets == false) and true or false; if UI.ShowGallery then UI.ShowGallery() end end },
  }
end

function UI.ExtraRowItems(id)
  local items = {}
  items[#items + 1] = { label = L["¿Por qué no se ve?"], func = function() UI.ShowExplain(id) end }
  items[#items + 1] = { label = L["Historial y estadísticas"], func = function() UI.ShowHistory(id) end }
  items[#items + 1] = { label = L["Preparar para otra versión del juego"], share = true, func = function()
    local n, notes = WGA.PrepareForVersion(id)
    WGA.Print(string.format(L["%d hechizos pasados de ID a nombre; así funcionan en cualquier versión e idioma."], n))
    for _, msg in ipairs(notes) do WGA.Print(msg) end
  end }
  items[#items + 1] = { label = WGA.IsPublished(id) and L["Quitar de la biblioteca"] or L["Publicar en la biblioteca"], share = true, func = function()
    local on = not WGA.IsPublished(id)
    WGA.Publish(id, on)
    WGA.Print(on and string.format(L["'%s' publicada en la biblioteca de tu hermandad."], id) or string.format(L["'%s' ya no está en la biblioteca."], id))
  end }
  items[#items + 1] = { label = L["Enviar a la banda o grupo"], share = true, func = function()
    if WGA.PushToRaid(id) then WGA.Print(string.format(L["Ofrecí '%s' a tu grupo. Cada jugador decide si la acepta."], id))
    else WGA.Print(L["No estás en un grupo ni en una banda."]) end
  end }
  return items
end
