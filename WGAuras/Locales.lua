-- WarGames Auras - textos. Las claves son el texto en español; otros idiomas
-- se cargan en tablas aparte (WGA.Locales.en). El idioma se elige con
-- /wga idioma es|en y se guarda; por defecto es español.
WGAuras = WGAuras or {}
local WGA = WGAuras
WGA.Locales = WGA.Locales or {}
WGA.lang = "es"
local function tr(k)
  local t = WGA.lang ~= "es" and WGA.Locales[WGA.lang]
  return (t and t[k]) or k
end
WGA.T = function(s) if type(s) ~= "string" then return s end return tr(s) end
WGA.L = setmetatable({}, { __index = function(_, k) return tr(k) end })
