-- WarGames Auras - tipos básicos y plantillas para crear auras rápido
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L

local function trig(kind, fields)
  local t = WGA.CopyTable(WGA.triggerDefaults[kind])
  for k, v in pairs(fields or {}) do t[k] = v end
  return t
end

local function base(rt, name, fields)
  local d = WGA.NewData(rt)
  for k, v in pairs(fields or {}) do d[k] = v end
  return d, name
end

WGA.regionTypesInfo = {
  { "icon", L["Icono"], L["Un icono con barrido de reutilización, cargas y tiempo."], "Interface\\Icons\\Spell_Holy_PowerWordShield" },
  { "bar", L["Barra"], L["Una barra de progreso con icono y textos."], "Interface\\Icons\\INV_Misc_PocketWatch_01" },
  { "text", L["Texto"], L["Solo texto, con códigos dinámicos."], "Interface\\Icons\\INV_Misc_Note_01" },
  { "texture", L["Textura"], L["Una imagen o efecto en pantalla."], "Interface\\Icons\\Spell_Arcane_Blink" },
  { "progresstexture", L["Textura de progreso"], L["Un anillo o una textura que se llena con el tiempo."], "Interface\\Icons\\Spell_Nature_TimeStop" },
  { "model", L["Modelo 3D"], L["Un modelo animado o el de una unidad."], "Interface\\Icons\\INV_Misc_Head_Dragon_01" },
  { "stopmotion", L["Animación por cuadros"], L["Una hoja de cuadros que se reproduce en bucle o según el progreso."], "Interface\\Icons\\Spell_Fire_Fire" },
  { "group", L["Grupo"], L["Mueve varias auras juntas."], "Interface\\Icons\\INV_Misc_Bag_08" },
  { "empty", L["Vacía"], L["Sin imagen propia: solo textos y elementos extra."], "Interface\\Icons\\INV_Misc_Bag_10" },
  { "dynamicgroup", L["Grupo dinámico"], L["Ordena las auras visibles sin dejar huecos."], "Interface\\Icons\\Ability_Hunter_Pathfinding" },
}

WGA.templates = {
  { L["Beneficio en mí"], L["Icono cuando tienes un beneficio."], "Interface\\Icons\\Spell_Holy_WordFortitude", function()
    local d = base("icon")
    d.triggers[1] = trig("aura", { names = L["Nombre del beneficio"], unit = "player" })
    return d, L["Beneficio en mí"]
  end },
  { L["Beneficio que falta"], L["Avisa con brillo cuando te falta un beneficio."], "Interface\\Icons\\Spell_Holy_MagicalSentry", function()
    local d = base("icon", nil, { desaturate = true })
    d.triggers[1] = trig("aura", { names = L["Nombre del beneficio"], show = "missing" })
    d.glow.enabled = true
    d.animation.main.type = "pulse"
    return d, L["Beneficio que falta"]
  end },
  { L["Mi perjuicio en el objetivo"], L["Barra con el tiempo de tu perjuicio; se pone roja al final."], "Interface\\Icons\\Spell_Shadow_ShadowWordPain", function()
    local d = base("bar")
    d.triggers[1] = trig("aura", { names = L["Nombre del perjuicio"], unit = "target", harmful = true, own = true })
    d.conditions = { { trigger = 1, var = "remaining", op = "<", value = 3, changes = { { prop = "barColor", value = { 0.9, 0.15, 0.15, 1 } } } } }
    return d, L["Mi perjuicio en el objetivo"]
  end },
  { L["Reutilización de hechizo"], L["Icono gris en reutilización y brillante cuando está listo."], "Interface\\Icons\\Spell_Nature_Lightning", function()
    local d = base("icon")
    d.triggers[1] = trig("cooldown", { spell = L["Nombre del hechizo"], show = "always", checkUsable = true })
    d.conditions = {
      { trigger = 1, var = "oncd", op = "=", value = true, changes = { { prop = "desaturate", value = true } } },
      { trigger = 1, var = "inactive", op = "=", value = false, changes = { { prop = "glow", value = true } } },
      { trigger = 1, var = "nousable", op = "=", value = true, changes = { { prop = "color", value = { 0.5, 0.5, 1, 1 } } } },
    }
    return d, L["Reutilización de hechizo"]
  end },
  { L["Salud baja"], L["Texto rojo que parpadea con tu salud baja."], "Interface\\Icons\\Spell_Holy_SealOfSacrifice", function()
    local d = base("text", nil, { text = L["¡SALUD BAJA! %p%"], size = 26, color = { 1, 0.2, 0.2, 1 }, y = 120 })
    d.triggers[1] = trig("health", { op = "<=", value = 35 })
    d.animation.main.type = "flash"
    d.actions.onShow.sound = "Sound\\Interface\\RaidWarning.wav"
    return d, L["Salud baja"]
  end },
  { L["Barra de poder"], L["Tu maná, ira o energía con números."], "Interface\\Icons\\INV_Potion_76", function()
    local d = base("bar", nil, { barColor = { 0.2, 0.45, 1, 1 }, y = -180 })
    d.triggers[1] = trig("power", { op = ">=", value = 0 })
    d.texts[1].text = "%v / %m"
    d.texts[2].text = "%p%"
    return d, L["Barra de poder"]
  end },
  { L["Lanzamiento del objetivo"], L["Barra de lanzamiento; gris si no se puede interrumpir."], "Interface\\Icons\\Spell_Frost_IceShock", function()
    local d = base("bar", nil, { barColor = { 1, 0.7, 0, 1 }, y = 140 })
    d.triggers[1] = trig("cast", { unit = "target" })
    d.conditions = { { trigger = 1, var = "interruptible", op = "=", value = false, changes = { { prop = "barColor", value = { 0.55, 0.55, 0.55, 1 } } } } }
    return d, L["Lanzamiento del objetivo"]
  end },
  { L["Puntos de combo"], L["Muestra tus puntos de combo."], "Interface\\Icons\\Ability_Rogue_Eviscerate", function()
    local d = base("text", nil, { text = "%s", size = 32, color = { 1, 0.85, 0.2, 1 } })
    d.triggers[1] = trig("combo", { op = ">=", value = 1 })
    d.conditions = { { trigger = 1, var = "stacks", op = ">=", value = 5, changes = { { prop = "textColor", value = { 1, 0.2, 0.2, 1 } } } } }
    return d, L["Puntos de combo"]
  end },
  { L["Alerta de combate"], L["Texto con sonido al entrar en combate."], "Interface\\Icons\\Ability_Warrior_BattleShout", function()
    local d = base("text", nil, { text = L["¡EN COMBATE!"], size = 24, color = { 1, 0.4, 0.1, 1 }, y = 200 })
    d.triggers[1] = trig("status", { state = "combat" })
    d.animation.start.type = "zoom"
    d.animation.finish.type = "fade"
    return d, L["Alerta de combate"]
  end },
  { L["Interrupciones del grupo"], L["Aviso de quién interrumpió qué, durante 4 segundos."], "Interface\\Icons\\Ability_Kick", function()
    local d = base("text", nil, { text = L["%src interrumpió %n"], size = 16, y = 240 })
    d.triggers[1] = trig("combatlog", { subevents = "SPELL_INTERRUPT", source = "group", duration = 4 })
    return d, L["Interrupciones del grupo"]
  end },
  { L["Proc con brillo"], L["Icono que aparece con zoom y brillo cuando salta un efecto."], "Interface\\Icons\\Spell_Fire_SelfDestruct", function()
    local d = base("icon", nil, { width = 56, height = 56 })
    d.triggers[1] = trig("aura", { names = L["Nombre del efecto"] })
    d.glow.enabled = true
    d.animation.start.type = "zoom"
    return d, L["Proc con brillo"]
  end },
  { L["Amenaza alta"], L["Aviso cuando tu amenaza supera el 80%."], "Interface\\Icons\\Ability_Warrior_Defensivestance", function()
    local d = base("text", nil, { text = L["Amenaza: %p%"], size = 20, color = { 1, 0.3, 0.3, 1 }, y = 160 })
    d.triggers[1] = trig("threat", { op = ">=", value = 80 })
    return d, L["Amenaza alta"]
  end, function() return C.hasThreat end },
}

-- Crea un aura desde un tipo o una plantilla. Devuelve el id.
function WGA.CreateFromType(rt, parentId)
  local d = WGA.NewData(rt)
  local names = { icon = L["Icono"], bar = L["Barra"], text = L["Texto"], texture = L["Textura"], group = L["Grupo"], dynamicgroup = L["Grupo dinámico"] }
  if rt == "text" then d.triggers[1] = WGA.CopyTable(WGA.triggerDefaults.status); d.triggers[1].state = "always" end
  if rt == "texture" then d.triggers[1] = WGA.CopyTable(WGA.triggerDefaults.status); d.triggers[1].state = "combat" end
  if WGA.IsGroup(d) then parentId = nil end
  return WGA.Add(d, names[rt] or L["Aura nueva"], parentId)
end

function WGA.CreateFromTemplate(index, parentId)
  local t = WGA.templates[index]
  if not t then return nil end
  local d, name = t[4]()
  return WGA.Add(d, name, parentId)
end
