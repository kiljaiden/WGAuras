-- WarGames Auras - colección de medios propia
-- Formas, barras y sonidos hechos desde cero para este addon (herramientas/crear_medios.py).
-- Si hay otros addons de medios activos (Jaiden+, Pathwatch Media, SharedMedia...), sus
-- medios se suman a las listas por LibSharedMedia, sin copiar nada de ellos.
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L
local media = WGA.media
local ROOT = "Interface\\AddOns\\WGAuras\\Media\\"

local FORMS = {
  "anillo_fino", L["Anillo fino"], "anillo_medio", L["Anillo medio"], "anillo_grueso", L["Anillo grueso"], "anillo_brillo", L["Anillo con brillo"],
  "anillo_doble", L["Anillo doble"], "anillo_puntos", L["Anillo a trazos"], "anillo_partido", L["Anillo en cuatro"], "onda", L["Ondas"],
  "disco", L["Disco"], "disco_suave", L["Disco suave"], "medio_disco", L["Medio disco"], "media_luna", L["Media luna"],
  "marco_fino", L["Marco fino"], "marco_medio", L["Marco medio"], "marco_brillo", L["Marco con brillo"], "marco_redondo", L["Marco redondeado"],
  "cuadro_redondo", L["Cuadro redondeado"], "esquinas", L["Esquinas"], "degradado", L["Degradado al centro"], "degradado_vertical", L["Degradado vertical"],
  "degradado_lateral", L["Degradado lateral"], "arco_izquierdo", L["Arco izquierdo"], "arco_derecho", L["Arco derecho"], "arco_superior", L["Arco superior"],
  "arco_inferior", L["Arco inferior"], "arco_brillo", L["Arco con brillo"], "flecha", L["Flecha"], "galon", L["Galón"], "galon_doble", L["Galón doble"],
  "triangulo", L["Triángulo"], "rombo", L["Rombo"], "hexagono", L["Hexágono"], "hexagono_marco", L["Marco hexagonal"], "estrella", L["Estrella de cinco"],
  "estrella_cuatro", L["Destello"], "estallido", L["Estallido"], "rayos", L["Rayos"], "mira", L["Mira"], "diana", L["Diana"], "cruz", L["Aspa"],
  "mas", L["Más"], "visto", L["Visto"], "exclamacion", L["Exclamación"], "prohibido", L["Prohibido"], "corazon", L["Corazón"], "escudo", L["Escudo"],
  "gota", L["Gota"], "llama", L["Llama"], "rayo", L["Rayo"], "copo", L["Copo de nieve"], "remolino", L["Remolino"], "ojo", L["Ojo"],
  "chispa", L["Chispa"], "linea", L["Línea"],
}
local BARS = { "lisa", L["Lisa"], "suave", L["Suave"], "cristal", L["Cristal"], "tubo", L["Tubo"], "bisel", L["Bisel"], "filo", L["Filo"], "metal", L["Metal"],
  "cepillada", L["Cepillada"], "niebla", L["Niebla"], "rayas", L["Rayas"], "segmentos", L["Segmentos"], "puntos", L["Puntos"] }
local SOUNDS = { "aviso", L["Aviso"], "ping", L["Ping"], "doble", L["Doble pitido"], "campana", L["Campana clara"], "cristal", L["Cristal"], "gong", L["Gong"],
  "alarma", L["Alarma"], "peligro", L["Peligro"], "sirena", L["Sirena"], "subida", L["Subida"], "bajada", L["Bajada"], "logro", L["Logro"], "fallo", L["Fallo"],
  "tambor", L["Tambor"], "latido", L["Latido"], "laser", L["Láser"], "gota", L["Gota"], "soplo", L["Soplo"], "segundero", L["Segundero"], "clic", L["Clic"] }

-- La colección propia va primero en cada lista
local function put(kind, list, folder, ext, at)
  for i = 1, #list, 2 do table.insert(media[kind], at + (i - 1) / 2, { ROOT .. folder .. "\\" .. list[i] .. ext, "WG: " .. list[i + 1] }) end
end
put("texture", FORMS, "Formas", "", 1)
put("statusbar", BARS, "Barras", "", 1)
put("sound", SOUNDS, "Sonidos", ".wav", 2)   -- el 1 es "Ninguno"

-- Los fondos y bordes de LibSharedMedia también sirven como textura
local collect = media.Collect
function media.Collect(...)
  collect(...)
  local ok, LSM = pcall(function() return LibStub and LibStub("LibSharedMedia-3.0", true) end)
  if not ok or not LSM then return end
  local known = {}
  for _, e in ipairs(media.texture) do known[e[1]] = true end
  for _, kind in ipairs({ "background", "border" }) do
    local ok2, list = pcall(LSM.HashTable, LSM, kind)
    if ok2 and type(list) == "table" then
      local names = {}
      for name, path in pairs(list) do if type(path) == "string" and not known[path] and not string.find(path, "^Interface\\None") then names[#names + 1] = name end end
      table.sort(names)
      for _, n in ipairs(names) do known[list[n]] = true; media.texture[#media.texture + 1] = { list[n], n } end
    end
  end
end
-- y los medios propios quedan disponibles para los demás addons
function media.Register()
  local ok, LSM = pcall(function() return LibStub and LibStub("LibSharedMedia-3.0", true) end)
  if not ok or not LSM then return end
  for i = 1, #BARS, 2 do pcall(LSM.Register, LSM, "statusbar", "WG " .. BARS[i + 1], ROOT .. "Barras\\" .. BARS[i]) end
  for i = 1, #SOUNDS, 2 do pcall(LSM.Register, LSM, "sound", "WG " .. SOUNDS[i + 1], ROOT .. "Sonidos\\" .. SOUNDS[i] .. ".wav") end
end
WGA.RegisterEvent("PLAYER_LOGIN", function() media.Register() end)

---------------------------------------------------------------------------
-- Sustitutos: un aura importada puede pedir archivos de un addon que no está.
-- Se elige el medio propio que más se parece por el nombre del archivo.
---------------------------------------------------------------------------
local LIKE = {
  texture = { { "40px", "anillo_grueso" }, { "30px", "anillo_grueso" }, { "20px", "anillo_medio" }, { "10px", "anillo_fino" }, { "ring", "anillo_medio" }, { "circle_alpha", "disco_suave" },
    { "circle_smooth", "disco_suave" }, { "circle", "disco" }, { "targeting", "mira" }, { "target", "mira" }, { "cross", "mira" }, { "squirrel", "cuadro_redondo" },
    { "alphagradient", "degradado" }, { "gradient", "degradado" }, { "border", "marco_medio" }, { "square", "cuadro_redondo" }, { "arrow", "flecha" }, { "chevron", "galon" },
    { "triangle", "triangulo" }, { "hexagon", "hexagono" }, { "diamond", "rombo" }, { "star", "estrella" }, { "heart", "corazon" }, { "shield", "escudo" }, { "fire", "llama" },
    { "flame", "llama" }, { "light", "rayo" }, { "blood", "gota" }, { "drop", "gota" }, { "snow", "copo" }, { "frost", "copo" }, { "eye", "ojo" }, { "slice", "arco_derecho" },
    { "half", "medio_disco" }, { "swirl", "remolino" }, { "spiral", "remolino" }, { "spark", "chispa" }, { "burst", "estallido" }, { "sun", "rayos" }, { "check", "visto" }, { "skull", "prohibido" },
    { "aura", "anillo_brillo" }, { "glow", "disco_suave" } },
  statusbar = { { "flat", "lisa" }, { "smooth", "suave" }, { "gloss", "cristal" }, { "glass", "cristal" }, { "strip", "rayas" }, { "steel", "metal" }, { "metal", "metal" }, { "cloud", "niebla" },
    { "minimalist", "bisel" }, { "dots", "puntos" }, { "tube", "tubo" }, { "", "suave" } },
  sound = { { "bell", "campana" }, { "gong", "gong" }, { "glass", "cristal" }, { "ping", "ping" }, { "beep", "doble" }, { "alarm", "alarma" }, { "warning", "peligro" }, { "airhorn", "sirena" }, { "siren", "sirena" },
    { "horn", "sirena" }, { "error", "fallo" }, { "fail", "fallo" }, { "wrong", "fallo" }, { "drum", "tambor" }, { "heart", "latido" }, { "laser", "laser" }, { "blast", "laser" }, { "drop", "gota" }, { "whoosh", "soplo" },
    { "swish", "soplo" }, { "click", "clic" }, { "tick", "segundero" }, { "tada", "logro" }, { "victory", "logro" }, { "run", "peligro" }, { "", "aviso" } },
}
local FOLDER = { texture = { "Formas\\", "" }, statusbar = { "Barras\\", "" }, sound = { "Sonidos\\", ".wav" } }
local function installed(addon)
  if string.lower(addon) == "wgauras" then return true end
  if not GetAddOnInfo then return true end
  local ok, name, _, _, _, _, reason = pcall(GetAddOnInfo, addon)
  local _, _, _, _, r5 = GetAddOnInfo(addon)
  return ok and name ~= nil and reason ~= "MISSING" and r5 ~= "MISSING"
end
-- ¿El archivo es de un addon que no está en este cliente?
function WGA.MissingMedia(path)
  if type(path) ~= "string" then return nil end
  local addon = string.match(string.gsub(path, "/", "\\"), "^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\+[Aa][Dd][Dd][Oo][Nn][Ss]\\+([^\\]+)\\")
  if addon and not installed(addon) then return addon end
  return nil
end
function WGA.MediaFor(path, kind)
  if not WGA.MissingMedia(path) then return path end
  local file = string.lower(string.match(path, "([^\\/]+)$") or "")
  for _, e in ipairs(LIKE[kind] or {}) do
    if string.find(file, e[1], 1, true) then return ROOT .. FOLDER[kind][1] .. e[2] .. FOLDER[kind][2] end
  end
  return kind == "texture" and ROOT .. "Formas\\disco_suave" or path
end

-- Repasa las auras guardadas y cambia los medios que faltan. Con dry solo cuenta.
function WGA.ReplaceMissingMedia(dry)
  local n, touched = 0, {}
  local function visit(id, t, depth)
    if depth > 8 then return end
    for k, v in pairs(t) do
      if type(v) == "table" then visit(id, v, depth + 1)
      elseif type(v) == "string" and WGA.MissingMedia(v) then
        local low = string.lower(v)
        local kind = (string.find(low, "%.ogg$") or string.find(low, "%.mp3$") or string.find(low, "%.wav$")) and "sound"
          or (k == "texture" and t.regionType == "bar" and "statusbar") or (k == "texture" or k == "bgTexture" or k == "sparkTexture") and "texture"
        if kind then
          n = n + 1
          touched[id] = true
          if not dry then t[k] = WGA.MediaFor(v, kind) end
        end
      end
    end
  end
  for id, d in pairs(WGA.db.auras) do visit(id, d, 0) end
  if not dry then for id in pairs(touched) do WGA.Reload(id) end end
  return n
end
