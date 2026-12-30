-- WarGames Auras - plantillas por clase y especialización
-- Los hechizos se guardan por ID y al crear el aura se cambian por su nombre en
-- tu cliente, así sirven para cualquier rango y cualquier idioma.
-- Tipos: buff = beneficio propio, debuff = perjuicio tuyo en el objetivo,
-- cd = reutilización, proc = beneficio que brilla al activarse, pdebuff = perjuicio en ti.
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local MAJOR = C.major

-- Una lista propia por expansión: cada cliente tiene sus clases, sus
-- especializaciones y los hechizos de su época. Código de cada hechizo:
-- b = beneficio, d = perjuicio en el objetivo, c = reutilización, p = alerta (proc), x = perjuicio en ti.
local RAW = {}
RAW[2] = {
  WARRIOR = { { "Armas", "d772 c12294 c7384 c12328" }, { "Furia", "c23881 c1680 b29801 c12292 c1719" },
    { "Protección", "c23922 c6572 c2565 d7386 d1160 d6343 c871 c12975" }, { "General", "b6673 b469 c6552 c100" } },
  PALADIN = { { "Sagrado", "c20473 c20216 c31842 p31834" }, { "Protección", "b25780 c20925 c31935 c26573 c498" },
    { "Reprensión", "c35395 c20271 b20375 c31884 c879" }, { "General", "b19740 c642 c853" } },
  HUNTER = { { "Bestias", "c19574 c34026 c19577" }, { "Puntería", "c19434 b19506 d1130 c3045 c2643 c3044" },
    { "Supervivencia", "c19386 c13813 c23989 p34501" }, { "General", "b13165 c34477 c781 c5384 d1978" } },
  ROGUE = { { "Asesinato", "d1943 c14177 d703 b32645 c1329" }, { "Combate", "b5171 c13750 c13877" },
    { "Sutileza", "c36554 c14183 c14185 d16511" }, { "General", "c1766 c1856 c2983 c5277" } },
  PRIEST = { { "Disciplina", "c10060 c33206 c14751 x6788" }, { "Sagrado", "c34861 c33076 c724" },
    { "Sombra", "d34914 d589 c8092 b15473 c34433 d15258 d15286" }, { "General", "b588 b1243 c17" } },
  SHAMAN = { { "Elemental", "d8050 c16166 p16246 b324 c30706" }, { "Mejora", "c17364 c30823 p16257" },
    { "Restauración", "b974 c16188 c16190" }, { "General", "b2825 b32182 c8042" } },
  MAGE = { { "Arcano", "x36032 p12536 c12042 c12043 c12051" }, { "Fuego", "c11129 d22959 c11113 c31661" },
    { "Escarcha", "c12472 c11958 c11426 c31687" }, { "General", "b1459 c2139 c45438 c1953" } },
  WARLOCK = { { "Aflicción", "d172 d30108 d980 p17941 d18265" }, { "Demonología", "d348 c18708 b19028 c18788" },
    { "Destrucción", "d348 c17962 c17877 p34935 c30283" }, { "General", "b28176 c29858 c6789" } },
  DRUID = { { "Equilibrio", "d8921 d5570 d770 b24858 c29166" }, { "Feral", "d1079 d33876 c5217 p16870 d1822 d33745" },
    { "Restauración", "b774 b33763 c18562 c17116 c33891" }, { "General", "b1126 c22812" } },
}
RAW[3] = {
  WARRIOR = { { "Armas", "d772 c12294 c7384 p52437 p60503 c46924" }, { "Furia", "c23881 c1680 p46916 c12292 c1719" },
    { "Protección", "c23922 c6572 c2565 d6343 d1160 d7386 c46968 c871 c12975" }, { "General", "b6673 b469 c6552 c100" } },
  PALADIN = { { "Sagrado", "c20473 p53672 b53563 c31842 c54428" }, { "Protección", "b25780 c20925 c31935 c53595 c26573 c498" },
    { "Reprensión", "c35395 c53385 c20271 p59578 c31884 c879" }, { "General", "b19740 c642 c853" } },
  HUNTER = { { "Bestias", "c19574 c34026 c53351" }, { "Puntería", "c53209 c19434 d1978 d1130 c3045" },
    { "Supervivencia", "c53301 c3674 p56453 d1978" }, { "General", "b61846 c34477 c781 c5384" } },
  ROGUE = { { "Asesinato", "b51662 d1943 b32645 c14177" }, { "Combate", "b5171 c13750 c13877 c51690" },
    { "Sutileza", "c51713 c14183 c36554 d16511" }, { "General", "c1766 c1856 c2983 c5277" } },
  PRIEST = { { "Disciplina", "c47540 c33206 c10060 x6788" }, { "Sagrado", "c34861 c47788 c33076 p63735" },
    { "Sombra", "d34914 d589 d2944 c8092 c34433 c47585 b15258" }, { "General", "b588 b1243 c17" } },
  DEATHKNIGHT = { { "Sangre", "c55233 c48982 c49028" }, { "Escarcha", "p51124 p59052 c51271 c49184 d55095" },
    { "Profano", "d55078 c49206 c43265 b66803" }, { "General", "b57330 c48792 c48707 c47528" } },
  SHAMAN = { { "Elemental", "d8050 c51505 c16166 c51490 p16246 b324" }, { "Mejora", "p53817 c17364 c60103 c30823 c51533" },
    { "Restauración", "b974 c61295 b53390 c55198 c16188" }, { "General", "c57994 b2825 b32182" } },
  MAGE = { { "Arcano", "x36032 p44401 c12042 c12043 c12051" }, { "Fuego", "p48108 d44457 c11129 d22959" },
    { "Escarcha", "p44544 p57761 c12472 c44572 c11426" }, { "General", "b1459 c2139 c45438 c1953" } },
  WARLOCK = { { "Aflicción", "d172 d30108 c48181 d980 p17941" }, { "Demonología", "c47241 p47383 p63165 d348" },
    { "Destrucción", "d348 c17962 c50796 p54274 c30283" }, { "General", "b28176 c29858 c6789" } },
  DRUID = { { "Equilibrio", "d8921 d5570 p48517 p48518 c48505 c33831" }, { "Feral", "b52610 d1079 d33876 c5217 c50334 p16870" },
    { "Restauración", "b774 b33763 c18562 c17116 c48438" }, { "General", "b1126 c29166 c22812" } },
}
RAW[4] = {
  WARRIOR = { { "Armas", "d86346 c12294 c7384 d772 p60503 c46924 c85730" }, { "Furia", "c23881 c85288 p46916 c12292 c1719 d86346" },
    { "Protección", "c23922 c6572 c2565 d6343 d7386 c46968 c871 c12975" }, { "General", "b6673 b469 c6552 c100" } },
  PALADIN = { { "Sagrado", "c20473 p53672 b53563 c54428 c31821" }, { "Protección", "c53600 c31935 b20925 c53595 c26573 c31850 c86150" },
    { "Reprensión", "c85256 c35395 p59578 b84963 c85696 c20271 c879" }, { "General", "c642 c96231 c853 c31884" } },
  HUNTER = { { "Bestias", "c19574 c34026 c82692 c53351" }, { "Puntería", "c53209 c19434 p82926 d1978 c3045" },
    { "Supervivencia", "c53301 c3674 p56453 d1978" }, { "General", "b13165 c34477 c781 c5384 d1130" } },
  ROGUE = { { "Asesinato", "d1943 b32645 c79140 c14177 b5171" }, { "Combate", "b5171 c13750 c51690 d84617" },
    { "Sutileza", "c51713 c14183 d91021 b73651 d16511" }, { "General", "c1766 c1856 c2983 c5277 c73981" } },
  PRIEST = { { "Disciplina", "c47540 c33206 c10060 c87151 p81661 x6788" }, { "Sagrado", "c34861 c47788 c14751 c33076 p63735" },
    { "Sombra", "d34914 d589 d2944 c8092 b77487 c47585 c34433 p95799" }, { "General", "b588 b21562 c17" } },
  DEATHKNIGHT = { { "Sangre", "c55233 c48982 c49028 b49222 b77535" }, { "Escarcha", "p51124 p59052 c51271 c49184 d55095" },
    { "Profano", "d55078 c49206 p81340 c63560 b91342" }, { "General", "b57330 c48792 c48707 c47528" } },
  SHAMAN = { { "Elemental", "d8050 c51505 c16166 c51490 b324 p77762" }, { "Mejora", "p53817 c17364 c60103 c30823 c51533 c73680" },
    { "Restauración", "b974 c61295 b53390 c98008 c16190 c73920" }, { "General", "c57994 b2825 b32182 c79206" } },
  MAGE = { { "Arcano", "x36032 p79683 c12042 c12043 c12051" }, { "Fuego", "p48108 d44457 c11129 d22959" },
    { "Escarcha", "p44544 p57761 c12472 c44572 c11426 c82731" }, { "General", "b1459 c2139 c45438 c1953 b6117" } },
  WARLOCK = { { "Aflicción", "d172 d30108 c48181 d980 p17941 c86121" }, { "Demonología", "c47241 p47383 p63165 c71521 c77801" },
    { "Destrucción", "d348 c17962 c50796 p54274 c30283 p47283" }, { "General", "b28176 c29858 c6789 c74434" } },
  DRUID = { { "Equilibrio", "d8921 d5570 p48518 p48517 c78674 c48505 p93400" }, { "Feral", "b52610 d1079 d33876 c5217 c50334 p16870 b80313" },
    { "Restauración", "b774 b33763 c18562 c17116 c48438 c81262" }, { "General", "b1126 c22812 c29166" } },
}
RAW[5] = {
  WARRIOR = { { "Armas", "d86346 c12294 c7384 p60503 p52437 c1719" }, { "Furia", "c23881 c85288 p46916 d86346 b12880 c1719" },
    { "Protección", "c23922 c6572 b2565 b112048 p122510 d115798 c12975 c871" }, { "General", "b6673 b469 c6552 c100 c6544" } },
  PALADIN = { { "Sagrado", "c20473 p54149 p88819 c54428 b53563 b114163" }, { "Protección", "c53600 c31935 p85416 c53595 c26573 c31850 c498" },
    { "Reprensión", "c85256 c35395 b84963 p90174 c20271 c879 c86698" }, { "General", "c642 c96231 c853 c31884" } },
  HUNTER = { { "Bestias", "c19574 c34026 c82692 b19615 c53351" }, { "Puntería", "c53209 c19434 p82926 c3045 b53220" },
    { "Supervivencia", "c53301 c3674 p56453 d118253" }, { "General", "c34477 c781 c5384 d1130 c131894 c121818" } },
  ROGUE = { { "Asesinato", "d1943 b32645 c79140 p121153 b5171" }, { "Combate", "b5171 c13750 c51690 d84617" },
    { "Sutileza", "c51713 c14183 d91021 d16511 b73651" }, { "General", "c1766 c1856 c2983 c5277 c121471 c137619" } },
  PRIEST = { { "Disciplina", "c47540 c33206 c10060 c81700 p81661 c109964" }, { "Sagrado", "c34861 c47788 c33076 p63735 c64843" },
    { "Sombra", "d34914 d589 d2944 c8092 c47585 c34433 p87160 c123040" }, { "General", "b588 b21562 c17 c586" } },
  DEATHKNIGHT = { { "Sangre", "c55233 c48982 c49028 b49222 b77535 p81141" }, { "Escarcha", "p51124 p59052 c51271 c49184 d55095 c47568" },
    { "Profano", "d55078 c49206 p81340 c63560 b91342" }, { "General", "b57330 c48792 c48707 c47528" } },
  SHAMAN = { { "Elemental", "d8050 c51505 c16166 c51490 b324 p77762 c114050" }, { "Mejora", "p53817 c17364 c60103 c30823 c51533 c73680" },
    { "Restauración", "b974 c61295 b53390 c98008 c16190 c73920 c108280" }, { "General", "c57994 b2825 b32182 c79206" } },
  MAGE = { { "Arcano", "x36032 p79683 c12042 c12043 c12051 c108978" }, { "Fuego", "p48107 p48108 d44457 c11129 c108853" },
    { "Escarcha", "p44544 p57761 c12472 c44572 c84714 c11426" }, { "General", "b1459 c2139 c45438 c1953" } },
  WARLOCK = { { "Aflicción", "d146739 d30108 c48181 d980 c86121 c113860" }, { "Demonología", "c103958 p122355 c105174 d603 c113861" },
    { "Destrucción", "d348 c17962 c116858 p117828 c80240 c113858" }, { "General", "c104773 c29858 b109773 c74434" } },
  DRUID = { { "Equilibrio", "d8921 d93402 p48518 p48517 c78674 c48505 p93400 c112071" }, { "Feral", "b52610 d1079 d1822 c5217 c106951 p16870 p69369" },
    { "Guardián", "b62606 c33917 d33745 d77758 c22842 c61336 p135286" }, { "Restauración", "b774 b33763 c18562 c132158 c48438 c81262 c102342" },
    { "General", "b1126 c22812 c29166" } },
  MONK = { { "Maestro cervecero", "b115308 b115295 b115307 c121253 c115181 c115203" }, { "Viajero del viento", "c107428 b125359 c113656 b116740 p116768 c115288" },
    { "Tejedor de niebla", "b115151 c116680 c115867 c116849 p118674" }, { "General", "c115072 c115080 c116705 b115921" } },
}
RAW[7] = {
  WARRIOR = { { "Armas", "c167105 c12294 c7384 c1719 c227847 d772" }, { "Furia", "c23881 c85288 c184367 b184362 c1719 c205545" },
    { "Protección", "c23922 c6572 b2565 b190456 c6343 c12975 c871 c1160 c203524" }, { "General", "c6552 c100 c6544" } },
  PALADIN = { { "Sagrado", "c20473 p54149 b53563 c31821 c85222 c200652" }, { "Protección", "b53600 c31935 p85416 c26573 c31850 c86659 c184092 c209202" },
    { "Reprensión", "c85256 c35395 c184575 d197277 p223819 c205273 c53385" }, { "General", "c642 c96231 c853 c31884" } },
  HUNTER = { { "Bestias", "c19574 c34026 c120679 c193530 c207068" }, { "Puntería", "c19434 c185901 d185365 c193526 p194594 d187131" },
    { "Supervivencia", "c190928 d185855 c202800 c186289 c203415 b190931" }, { "General", "c34477 c781 c5384 c186265 c147362 c109304" } },
  ROGUE = { { "Asesinato", "d1943 d703 b32645 c79140 c192759" }, { "Forajido", "b193316 c13750 c199804 p195627 c202665 b13877" },
    { "Sutileza", "c212283 c185313 c121471 d195452 c209782" }, { "General", "c1766 c1856 c2983 c5277 c31224" } },
  PRIEST = { { "Disciplina", "c47540 c33206 c10060 b194384 c194509 c47536 c207946" }, { "Sagrado", "c2050 c47788 c64843 c33076 c34861 c208065" },
    { "Sombra", "d34914 d589 c228260 b194249 c8092 c47585 c34433 c205065" }, { "General", "b21562 c17 c586" } },
  DEATHKNIGHT = { { "Sangre", "c55233 b195181 c49028 c50842 c205223 p81141" }, { "Escarcha", "p51124 p59052 c51271 c207256 d55095 c196770 c190778" },
    { "Profano", "d191587 d194310 c220143 c63560 p81340 c49206 c42650" }, { "General", "c48792 c48707 c47528" } },
  SHAMAN = { { "Elemental", "d188389 c51505 p77762 c117014 c205495 c198067" }, { "Mejora", "p201846 c17364 b194084 b196834 c187874 c51533 c204945" },
    { "Restauración", "c61295 b53390 c98008 c108280 c73920 c5394 c207778" }, { "General", "c57994 b2825 b32182 c108271" } },
  MAGE = { { "Arcano", "p79683 c12042 c205025 c12051 c224968" }, { "Fuego", "p48107 p48108 c190319 c108853 c194466" },
    { "Escarcha", "p44544 p190446 c12472 c84714 c214634 c11426" }, { "General", "b1459 c2139 c45438 c1953" } },
  WARLOCK = { { "Aflicción", "d146739 d233490 d980 c216698 b216695 c205179" }, { "Demonología", "c193396 c105174 c104316 d603 c211714 c205180" },
    { "Destrucción", "d157736 c17962 c116858 p117828 c80240 c196586 c1122" }, { "General", "c104773 c20707" } },
  DRUID = { { "Equilibrio", "d164812 d164815 c78674 p164547 p164545 c194223 c202767" }, { "Feral", "d1079 d155722 d106830 b52610 c5217 c106951 p69369 c210722" },
    { "Guardián", "b192081 c33917 c77758 c22842 c61336 c200851 p213708" }, { "Restauración", "b774 b33763 c18562 c48438 c145205 c102342 c740 c208253" },
    { "General", "c22812" } },
  MONK = { { "Maestro cervecero", "c115308 c119582 c121253 c115181 c115203 c214326" }, { "Viajero del viento", "c107428 c113656 c137639 c115080 c205320 p116768 c122470" },
    { "Tejedor de niebla", "b115151 c116680 c116849 c205406 c191837 p202090" }, { "General", "c116705" } },
  DEMONHUNTER = { { "Devastación", "c198013 c191427 c188499 c201467 b208628 c198793" }, { "Venganza", "c203720 c204021 c187827 c204596 c207407" },
    { "General", "c183752 c198589" } },
}
local KIND = { b = "buff", d = "debuff", c = "cd", p = "proc", x = "pdebuff" }
-- Elige la lista del cliente (7.3.5 usa la de Legion, etc.)
local raw = RAW[MAJOR] or RAW[MAJOR >= 7 and 7 or (MAJOR >= 5 and 5 or 3)]
local T = {}
for cls, specs in pairs(raw) do
  T[cls] = {}
  for _, sp in ipairs(specs) do
    local items = {}
    for k, id in string.gmatch(sp[2], "(%a)(%d+)") do items[#items + 1] = { KIND[k], tonumber(id) } end
    T[cls][#T[cls] + 1] = { L[sp[1]], items }
  end
end
WGA.classTemplates = T

-- Solo las clases que existen en este cliente
local ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID", "DEMONHUNTER" }
function WGA.TemplateClasses()
  local out = {}
  for _, cls in ipairs(ORDER) do if T[cls] then out[#out + 1] = cls end end
  return out
end

-- Crea una sola aura de una plantilla
local KIND_NAMES = { buff = L["Beneficio"], debuff = L["Perjuicio en el objetivo"], cd = L["Reutilización"], proc = L["Alerta (proc)"], pdebuff = L["Perjuicio en ti"] }
WGA.templateKindNames = KIND_NAMES
function WGA.TemplateItemName(item)
  return C.SpellName(item[2]) or ("#" .. item[2])
end
-- El hechizo tiene que existir en este cliente (se comprueba con GetSpellInfo)
function WGA.TemplateItemAvailable(item)
  return GetSpellInfo(item[2]) ~= nil
end
-- Si lo conoces (solo para tu clase): IsSpellKnown en 3.x+, el libro de hechizos en 2.4.3
function WGA.TemplateItemKnown(item)
  if IsSpellKnown then
    local ok, r = pcall(IsSpellKnown, item[2])
    if ok and r then return true end
    if IsPlayerSpell then local ok2, r2 = pcall(IsPlayerSpell, item[2]); if ok2 and r2 then return true end end
  end
  local name = GetSpellInfo(item[2])
  return name ~= nil and GetSpellInfo(name) ~= nil and (not IsSpellKnown)
end

local function makeAura(item)
  local kind, id = item[1], item[2]
  local name = C.SpellName(id) or tostring(id)
  local d = WGA.NewData("icon")
  local t
  if kind == "cd" then
    t = WGA.CopyTable(WGA.triggerDefaults.cooldown)
    t.spell, t.show = name, "always"
    d.conditions = { { trigger = 1, var = "oncd", op = "=", value = false, changes = { { prop = "glow", value = true } } },
      { trigger = 1, var = "oncd", op = "=", value = true, changes = { { prop = "desaturate", value = true } } } }
  else
    t = WGA.CopyTable(WGA.triggerDefaults.aura)
    t.names = name
    if kind == "debuff" then t.unit, t.harmful, t.caster = "target", true, "mine"; t.show = "always"
      d.conditions = { { trigger = 1, var = "inactive", op = "=", value = true, changes = { { prop = "desaturate", value = true }, { prop = "alpha", value = 0.6 } } },
        { trigger = 1, var = "remaining", op = "<", value = 3, changes = { { prop = "glow", value = true } } } }
    elseif kind == "pdebuff" then t.unit, t.harmful = "player", true
    elseif kind == "proc" then t.unit = "player"; d.glow.enabled = true
    else t.unit = "player"; t.show = "always"
      d.conditions = { { trigger = 1, var = "inactive", op = "=", value = true, changes = { { prop = "desaturate", value = true }, { prop = "glow", value = true } } } }
    end
  end
  d.triggers[1] = t
  d.width, d.height = 40, 40
  return d, name
end

function WGA.CreateTemplateItem(item, parentId)
  local d, name = makeAura(item)
  return WGA.Add(d, name, parentId)
end

-- Crea un grupo dinámico con todas las auras de una especialización
function WGA.CreateSpecPack(cls, specIndex, parentId)
  local spec = T[cls] and T[cls][specIndex]
  if not spec then return nil end
  local g = WGA.NewData("dynamicgroup")
  g.grow, g.spacing = "RIGHT", 4
  g.load.classes = { [cls] = true }
  local className = WGA.Options and WGA.Options.CLASSNAMES and WGA.Options.CLASSNAMES[cls] or cls
  local gid = WGA.Add(g, string.format("%s - %s", className, spec[1]), parentId)
  for _, item in ipairs(spec[2]) do
    if WGA.TemplateItemAvailable(item) then WGA.CreateTemplateItem(item, gid) end
  end
  return gid
end
