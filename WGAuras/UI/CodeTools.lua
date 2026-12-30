-- WarGames Auras - herramientas para el código propio: sangría, revisión y fragmentos
WGAuras = WGAuras or {}
local WGA = WGAuras
local C = WGA.Compat
local L = WGA.L
local S = WGA.Skin

-- Ordena la sangría según las palabras que abren y cierran bloques
function WGA.IndentLua(code, unit)
  unit = unit or "  "
  local out, level = {}, 0
  local inLong = false
  for line in string.gmatch((code or "") .. "\n", "([^\n]*)\n") do
    local trimmed = C.trim(line)
    if inLong then
      out[#out + 1] = line
      if string.find(trimmed, "%]%]") then inLong = false end
    else
      -- se quitan textos y comentarios para contar palabras
      local plain = string.gsub(trimmed, "%-%-.*$", "")
      plain = string.gsub(plain, '"[^"]*"', '""')
      plain = string.gsub(plain, "'[^']*'", "''")
      local opens, closes = 0, 0
      for w in string.gmatch(" " .. plain .. " ", "[%s%(%){}%[%],;=]?([%a_]+)") do
        if w == "function" or w == "then" or w == "do" or w == "repeat" then opens = opens + 1
        elseif w == "end" or w == "until" then closes = closes + 1
        elseif w == "elseif" then closes = closes + 1 end
      end
      local _, ob = string.gsub(plain, "{", "")
      local _, cb = string.gsub(plain, "}", "")
      opens, closes = opens + ob, closes + cb
      local startsClosing = string.find(plain, "^end") or string.find(plain, "^until") or string.find(plain, "^}")
        or string.find(plain, "^else") or string.find(plain, "^elseif")
      local thisLevel = level
      if startsClosing then thisLevel = math.max(0, level - 1) end
      out[#out + 1] = (trimmed == "") and "" or (string.rep(unit, thisLevel) .. trimmed)
      level = math.max(0, level + opens - closes)
      if string.find(plain, "%[%[") and not string.find(plain, "%]%]") then inLong = true end
    end
  end
  if out[#out] == "" then out[#out] = nil end
  return table.concat(out, "\n")
end

-- Revisa la escritura del código sin ejecutarlo
function WGA.CheckLua(code)
  if not string.find(code or "", "%S") then return true end
  local fn, err = loadstring("return " .. code)
  if fn then return true end
  fn, err = loadstring(code)
  if fn then return true end
  err = string.gsub(tostring(err), '^%[string ".-"%]:', L["línea "])
  return false, err
end

-- Fragmentos de código guardados y de ejemplo
WGA.builtinSnippets = {
  { L["Activador: estado simple"], "function()\n  return UnitHealth(\"player\") / UnitHealthMax(\"player\") < 0.3\nend" },
  { L["Activador por eventos"], "function(event, ...)\n  if event == \"PLAYER_TARGET_CHANGED\" then\n    return UnitExists(\"target\")\n  end\nend" },
  { L["Estados múltiples (clones)"], "function(allstates, event, ...)\n  allstates[\"a\"] = {\n    show = true, changed = true,\n    name = \"Ejemplo\", progressType = \"timed\",\n    duration = 10, expirationTime = GetTime() + 10, autoHide = true,\n  }\n  return true\nend" },
  { L["Texto personalizado (%c)"], "function()\n  return string.format(\"%.1f\", (aura_env.state and aura_env.state.value) or 0)\nend" },
  { L["Usar opciones de autor"], "function()\n  return aura_env.config.activo\nend" },
  { L["Registro de depuración"], "aura_env.log(\"valor:\", GetTime())" },
  { L["Temporizador (repetir cada segundo)"], "aura_env.timer = WeakAuras.timer:ScheduleRepeatingTimer(function()\n  WeakAuras.ScanEvents(\"MI_EVENTO\")\nend, 1)" },
}

function WGA.ShowSnippets(box)
  WGA.db.snippets = WGA.db.snippets or {}
  local items = { { label = L["Fragmentos"], isTitle = true } }
  local function insert(code) box.edit:Insert(code); if box.onCommit then box.onCommit(box:GetText()) end end
  for _, sn in ipairs(WGA.builtinSnippets) do items[#items + 1] = { label = sn[1], func = function() insert(sn[2]) end } end
  for i, sn in ipairs(WGA.db.snippets) do
    items[#items + 1] = { label = string.format(L["Mío: %s"], sn.name), func = function() insert(sn.code) end }
    if i >= 12 then break end
  end
  items[#items + 1] = { label = L["Guardar este código como fragmento"], func = function()
    local code = box:GetText() or ""
    if not string.find(code, "%S") then return end
    local first = string.match(code, "^[^\n]*") or "?"
    table.insert(WGA.db.snippets, 1, { name = string.sub(first, 1, 30), code = code })
    while #WGA.db.snippets > 30 do table.remove(WGA.db.snippets) end
    WGA.Print(L["Fragmento guardado."])
  end }
  if #WGA.db.snippets > 0 then items[#items + 1] = { label = L["Borrar mis fragmentos"], danger = true, func = function() WGA.db.snippets = {} end } end
  S.ShowMenu(items)
end
