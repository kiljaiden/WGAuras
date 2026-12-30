-- WarGames Auras - letra de la ventana (pieza común Letra.lua)
local _, ns = ...
local WGA = WGAuras
if type(ns) ~= "table" or not ns.Letra then return end
local Letra = ns.Letra

Letra:Init(function()
  local db = WGA.db
  if not db then return nil end
  if type(db.letra) ~= "table" then db.letra = {} end
  return db.letra
end)
Letra:Add("WGAurasConfig", { escala = true })
Letra:Add(function() return WGA.UI.listWindow end)

local create = WGA.UI.Create
function WGA.UI.Create(...)
  local first = not _G["WGAurasConfig"]
  local r = create(...)
  local w = _G["WGAurasConfig"]
  if first and w and w.lock then
    local b = Letra:Button(w.lock:GetParent(), { acento = { 0.25, 0.63, 1 } }, true)
    b:SetPoint("RIGHT", w.lock, "LEFT", -6, 0)
  end
  return r
end
