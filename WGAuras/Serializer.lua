-- WarGames Auras - textos de importación/exportación
--  * Formato propio:  "!WGA2!" .. codificado(serializado) .. "!" .. suma
--  * Lectura de textos de WeakAuras ("!WA:2!" y "!"): decodificador propio de
--    6 bits, descompresor DEFLATE propio y lectores propios de ambos formatos
--    de serialización. No se usa ninguna librería externa.
WGAuras = WGAuras or {}
local WGA = WGAuras
local L = WGA.L

local byte, char, sub, len, floor = string.byte, string.char, string.sub, string.len, math.floor
local MAX_DEPTH = 40

---------------------------------------------------------------------------
-- Serializador propio (texto con etiquetas de tipo)
--   T ... E tabla   S<len>:<bytes> texto   N<num>; número   Y/F booleanos
---------------------------------------------------------------------------
local function serializeValue(v, out, depth)
  local t = type(v)
  if t == "string" then
    out[#out + 1] = "S" .. len(v) .. ":" .. v
  elseif t == "number" then
    out[#out + 1] = "N" .. string.format("%.14g", v) .. ";"
  elseif t == "boolean" then
    out[#out + 1] = v and "Y" or "F"
  elseif t == "table" then
    if depth > MAX_DEPTH then error("demasiado profundo") end
    out[#out + 1] = "T"
    local keys = {}
    for k in pairs(v) do
      local kt = type(k)
      if kt == "string" or kt == "number" then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b)
      local ta, tb = type(a), type(b)
      if ta ~= tb then return ta < tb end
      return a < b
    end)
    for _, k in ipairs(keys) do
      local val = v[k]
      local vt = type(val)
      if vt == "string" or vt == "number" or vt == "boolean" or vt == "table" then
        serializeValue(k, out, depth + 1)
        serializeValue(val, out, depth + 1)
      end
    end
    out[#out + 1] = "E"
  end
end

function WGA.Serialize(v)
  local out = {}
  serializeValue(v, out, 0)
  return table.concat(out)
end

local function deserializeValue(s, pos, depth)
  if depth > MAX_DEPTH then return nil, pos, "profundidad" end
  local tag = sub(s, pos, pos)
  if tag == "S" then
    local n, after = string.match(s, "^(%d+):()", pos + 1)
    n = tonumber(n)
    if not n then return nil, pos, "texto" end
    local value = sub(s, after, after + n - 1)
    if len(value) ~= n then return nil, pos, "texto corto" end
    return value, after + n
  elseif tag == "N" then
    local num, after = string.match(s, "^([%-%d%.eE%+infa]+);()", pos + 1)
    num = tonumber(num)
    if not num then return nil, pos, "número" end
    return num, after
  elseif tag == "Y" then return true, pos + 1
  elseif tag == "F" then return false, pos + 1
  elseif tag == "T" then
    local t = {}
    pos = pos + 1
    while true do
      local c = sub(s, pos, pos)
      if c == "E" then return t, pos + 1 end
      if c == "" then return nil, pos, "tabla sin cerrar" end
      local k, v, err
      k, pos, err = deserializeValue(s, pos, depth + 1)
      if err then return nil, pos, err end
      if type(k) ~= "string" and type(k) ~= "number" then return nil, pos, "clave" end
      v, pos, err = deserializeValue(s, pos, depth + 1)
      if err then return nil, pos, err end
      t[k] = v
    end
  end
  return nil, pos, "etiqueta"
end

function WGA.Deserialize(s)
  if type(s) ~= "string" or s == "" then return nil, "vacío" end
  local v, pos, err = deserializeValue(s, 1, 0)
  if err then return nil, err end
  if pos ~= len(s) + 1 then return nil, "datos sobrantes" end
  return v
end

---------------------------------------------------------------------------
-- Codificación propia de 6 bits (big-endian, alfabeto propio)
---------------------------------------------------------------------------
local OWN_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local ownEnc, ownDec = {}, {}
for i = 1, 64 do
  local ch = sub(OWN_ALPHABET, i, i)
  ownEnc[i - 1] = ch
  ownDec[byte(ch)] = i - 1
end

function WGA.Encode(data)
  local out, n, i = {}, len(data), 1
  while i <= n do
    local b1, b2, b3 = byte(data, i, i + 2)
    local v = b1 * 65536 + (b2 or 0) * 256 + (b3 or 0)
    out[#out + 1] = ownEnc[floor(v / 262144) % 64] .. ownEnc[floor(v / 4096) % 64]
    if b2 then out[#out + 1] = ownEnc[floor(v / 64) % 64] end
    if b3 then out[#out + 1] = ownEnc[v % 64] end
    i = i + 3
  end
  return table.concat(out)
end

function WGA.Decode(text)
  local out, n, i = {}, len(text), 1
  while i <= n do
    local chunk = sub(text, i, i + 3)
    local cnt, v = len(chunk), 0
    if cnt < 2 then return nil end
    for j = 1, 4 do
      local d = 0
      if j <= cnt then
        d = ownDec[byte(chunk, j)]
        if not d then return nil end
      end
      v = v * 64 + d
    end
    out[#out + 1] = char(floor(v / 65536) % 256)
    if cnt >= 3 then out[#out + 1] = char(floor(v / 256) % 256) end
    if cnt >= 4 then out[#out + 1] = char(v % 256) end
    i = i + 4
  end
  return table.concat(out)
end

local function checksum(s)
  local a, b = 0, 0
  for i = 1, len(s) do
    a = (a + byte(s, i)) % 255
    b = (b + a) % 255
  end
  return string.format("%04x", b * 256 + a)
end

---------------------------------------------------------------------------
-- Lectura de textos de WeakAuras
---------------------------------------------------------------------------
-- 1) texto imprimible -> bytes. 4 caracteres = 3 bytes, bits de menor a mayor.
local WA_ALPHABET = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789()"
local waDec = {}
for i = 1, 64 do waDec[byte(WA_ALPHABET, i)] = i - 1 end

local function waDecodePrint(s)
  s = string.gsub(s, "[%c ]", "")
  local out, n, i = {}, len(s), 1
  local acc, bits = 0, 0
  while i <= n do
    local d = waDec[byte(s, i)]
    if not d then return nil end
    acc = acc + d * (2 ^ bits)
    bits = bits + 6
    while bits >= 8 do
      local b = acc % 256
      out[#out + 1] = char(b)
      acc = (acc - b) / 256
      bits = bits - 8
    end
    i = i + 1
  end
  return table.concat(out)
end

-- 2) descompresor DEFLATE (RFC 1951) escrito desde la especificación
local LEN_BASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LEN_EXTRA = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DIST_BASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DIST_EXTRA = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local CL_ORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }
local POW2 = {}
for i = 0, 32 do POW2[i] = 2 ^ i end

-- Tabla canónica: cuántos códigos hay de cada longitud y los símbolos en orden.
local function buildHuffman(lengths, n)
  local count, symbols, offs = {}, {}, {}
  for i = 0, 15 do count[i] = 0 end
  for s = 0, n - 1 do
    local l = lengths[s] or 0
    count[l] = count[l] + 1
  end
  count[0] = 0
  offs[1] = 0
  for i = 1, 14 do offs[i + 1] = offs[i] + count[i] end
  for s = 0, n - 1 do
    local l = lengths[s] or 0
    if l > 0 then
      symbols[offs[l]] = s
      offs[l] = offs[l] + 1
    end
  end
  return { count = count, symbols = symbols }
end

local function inflate(data)
  local pos, total = 1, len(data)
  local bitbuf, bitcnt = 0, 0
  local out, outn = {}, 0   -- out[i] = byte numérico

  local function need(n)
    while bitcnt < n do
      if pos > total then error("fin de datos") end
      bitbuf = bitbuf + byte(data, pos) * POW2[bitcnt]
      pos = pos + 1
      bitcnt = bitcnt + 8
    end
  end
  local function bits(n)
    if n == 0 then return 0 end
    need(n)
    local v = bitbuf % POW2[n]
    bitbuf = (bitbuf - v) / POW2[n]
    bitcnt = bitcnt - n
    return v
  end
  local function decodeSym(h)
    local code, first, index = 0, 0, 0
    local count, symbols = h.count, h.symbols
    for l = 1, 15 do
      code = code + bits(1)
      local c = count[l]
      if code - first < c then return symbols[index + code - first] end
      index = index + c
      first = (first + c) * 2
      code = code * 2
    end
    error("código inválido")
  end

  local fixedLit, fixedDist
  local function fixedTables()
    if not fixedLit then
      local l = {}
      for i = 0, 143 do l[i] = 8 end
      for i = 144, 255 do l[i] = 9 end
      for i = 256, 279 do l[i] = 7 end
      for i = 280, 287 do l[i] = 8 end
      fixedLit = buildHuffman(l, 288)
      local d = {}
      for i = 0, 29 do d[i] = 5 end
      fixedDist = buildHuffman(d, 30)
    end
    return fixedLit, fixedDist
  end

  local function codes(lit, dist)
    while true do
      local sym = decodeSym(lit)
      if sym < 256 then
        outn = outn + 1
        out[outn] = sym
      elseif sym == 256 then
        return
      else
        sym = sym - 257
        if sym >= 29 then error("longitud inválida") end
        local length = LEN_BASE[sym + 1] + bits(LEN_EXTRA[sym + 1])
        local dsym = decodeSym(dist)
        if dsym >= 30 then error("distancia inválida") end
        local distance = DIST_BASE[dsym + 1] + bits(DIST_EXTRA[dsym + 1])
        if distance > outn then error("distancia muy lejana") end
        local from = outn - distance
        for i = 1, length do
          outn = outn + 1
          out[outn] = out[from + i]
        end
      end
    end
  end

  local final
  repeat
    final = bits(1)
    local btype = bits(2)
    if btype == 0 then
      bitbuf, bitcnt = 0, 0  -- descarta bits hasta el siguiente byte
      if pos + 3 > total then error("bloque corto") end
      local b1, b2 = byte(data, pos, pos + 1)
      local n = b1 + b2 * 256
      pos = pos + 4
      if pos + n - 1 > total then error("bloque corto") end
      for i = 0, n - 1 do
        outn = outn + 1
        out[outn] = byte(data, pos + i)
      end
      pos = pos + n
    elseif btype == 1 then
      codes(fixedTables())
    elseif btype == 2 then
      local nlen = bits(5) + 257
      local ndist = bits(5) + 1
      local ncode = bits(4) + 4
      local cl = {}
      for i = 1, 19 do cl[CL_ORDER[i]] = 0 end
      for i = 1, ncode do cl[CL_ORDER[i]] = bits(3) end
      local clh = buildHuffman(cl, 19)
      local lengths, idx = {}, 0
      while idx < nlen + ndist do
        local sym = decodeSym(clh)
        if sym < 16 then
          lengths[idx] = sym
          idx = idx + 1
        else
          local rep, val = 0, 0
          if sym == 16 then
            if idx == 0 then error("repetición sin valor") end
            val = lengths[idx - 1]
            rep = 3 + bits(2)
          elseif sym == 17 then rep = 3 + bits(3)
          else rep = 11 + bits(7) end
          if idx + rep > nlen + ndist then error("demasiadas longitudes") end
          for _ = 1, rep do lengths[idx] = val; idx = idx + 1 end
        end
      end
      local litLen, distLen = {}, {}
      for i = 0, nlen - 1 do litLen[i] = lengths[i] end
      for i = 0, ndist - 1 do distLen[i] = lengths[nlen + i] end
      codes(buildHuffman(litLen, nlen), buildHuffman(distLen, ndist))
    else
      error("tipo de bloque inválido")
    end
  until final == 1

  -- bytes -> texto por trozos
  local parts, chunk = {}, 1024
  for i = 1, outn, chunk do
    local j = i + chunk - 1
    if j > outn then j = outn end
    parts[#parts + 1] = char(unpack(out, i, j))
  end
  return table.concat(parts)
end
WGA.Inflate = function(data)
  local ok, res = pcall(inflate, data)
  if ok then return res end
  return nil, res
end

-- 3a) lector del formato binario usado por "!WA:2!"
local function readBinary(s)
  local p = 1
  local n = len(s)
  local strRefs, tblRefs = {}, {}
  local function readBytes(k)
    if p + k - 1 > n then error("fin de datos") end
    local v = sub(s, p, p + k - 1)
    p = p + k
    return v
  end
  local function readInt(k)
    local v = 0
    local b = readBytes(k)
    for i = 1, k do v = v * 256 + byte(b, i) end
    return v
  end
  local function readFloat()
    local b1, b2, b3, b4, b5, b6, b7, b8 = byte(readBytes(8), 1, 8)
    local negative = b1 >= 128
    local expo = (b1 % 128) * 16 + floor(b2 / 16)
    local mant = ((((((b2 % 16) * 256 + b3) * 256 + b4) * 256 + b5) * 256 + b6) * 256 + b7) * 256 + b8
    local v
    if expo == 0 and mant == 0 then v = 0
    elseif expo == 2047 then v = (mant == 0) and math.huge or 0
    else v = (1 + mant / 4503599627370496) * 2 ^ (expo - 1023) end
    return negative and -v or v
  end
  local readObject
  local function readString(k)
    local v = readBytes(k)
    if k > 2 then strRefs[#strRefs + 1] = v end
    return v
  end
  local function readMap(k, t)
    if not t then t = {}; tblRefs[#tblRefs + 1] = t end
    for _ = 1, k do
      local key = readObject()
      local val = readObject()
      if key ~= nil then t[key] = val end
    end
    return t
  end
  local function readArray(k, t)
    if not t then t = {}; tblRefs[#tblRefs + 1] = t end
    for i = 1, k do t[i] = readObject() end
    return t
  end
  local function readMixed(a, m)
    local t = {}
    tblRefs[#tblRefs + 1] = t
    readArray(a, t)
    readMap(m, t)
    return t
  end
  local typed = {
    [0] = function() return nil end,
    [1] = function() return readInt(2) end, [2] = function() return -readInt(2) end,
    [3] = function() return readInt(3) end, [4] = function() return -readInt(3) end,
    [5] = function() return readInt(4) end, [6] = function() return -readInt(4) end,
    [7] = function() return readInt(7) end, [8] = function() return -readInt(7) end,
    [9] = readFloat,
    [10] = function() return tonumber(readBytes(readInt(1))) end,
    [11] = function() return -tonumber(readBytes(readInt(1))) end,
    [12] = function() return true end, [13] = function() return false end,
    [14] = function() return readString(readInt(1)) end, [15] = function() return readString(readInt(2)) end,
    [16] = function() return readString(readInt(3)) end,
    [17] = function() return readMap(readInt(1)) end, [18] = function() return readMap(readInt(2)) end,
    [19] = function() return readMap(readInt(3)) end,
    [20] = function() return readArray(readInt(1)) end, [21] = function() return readArray(readInt(2)) end,
    [22] = function() return readArray(readInt(3)) end,
    [23] = function() local a = readInt(1); return readMixed(a, readInt(1)) end,
    [24] = function() local a = readInt(2); return readMixed(a, readInt(2)) end,
    [25] = function() local a = readInt(3); return readMixed(a, readInt(3)) end,
    [26] = function() return strRefs[readInt(1)] end, [27] = function() return strRefs[readInt(2)] end,
    [28] = function() return strRefs[readInt(3)] end,
    [29] = function() return tblRefs[readInt(1)] end, [30] = function() return tblRefs[readInt(2)] end,
    [31] = function() return tblRefs[readInt(3)] end,
  }
  readObject = function()
    local v = readInt(1)
    if v % 2 == 1 then return (v - 1) / 2 end                 -- entero de 7 bits
    if v % 4 == 2 then                                         -- conteo embebido
      local t = (v - 2) / 4
      local count, kind = floor(t / 4), t % 4
      if kind == 0 then return readString(count)
      elseif kind == 1 then return readMap(count)
      elseif kind == 2 then return readArray(count)
      else return readMixed((count % 4) + 1, floor(count / 4) + 1) end
    end
    if v % 8 == 4 then                                         -- entero de 12 bits
      local packed = readInt(1) * 256 + v
      if v % 16 == 12 then return -(packed - 12) / 16 end
      return (packed - 4) / 16
    end
    local fn = typed[v / 8]
    if not fn then error("tipo desconocido") end
    return fn()
  end
  if readInt(1) ~= 1 then error("versión desconocida") end
  return readObject()
end

-- 3b) lector del formato de texto usado por "!" (versión 1)
local function readText(s)
  s = string.gsub(s, "[%c ]", "")
  local tokens = {}
  for ctl, data in string.gmatch(s, "(%^.)([^%^]*)") do tokens[#tokens + 1] = { ctl, data } end
  local i = 1
  if not tokens[1] or tokens[1][1] ~= "^1" then error("no es texto serializado") end
  i = 2
  local function unescape(str)
    return (string.gsub(str, "~(.)", function(c)
      local b = byte(c)
      if c == "z" then return "\030"
      elseif c == "{" then return "\127"
      elseif c == "|" then return "~"
      elseif c == "}" then return "^"
      elseif b >= 64 and b < 122 then return char(b - 64) end
      return c
    end))
  end
  local readValue
  readValue = function(depth)
    if depth > MAX_DEPTH then error("profundidad") end
    local tk = tokens[i]
    if not tk then error("fin de datos") end
    i = i + 1
    local ctl, data = tk[1], tk[2]
    if ctl == "^S" then return unescape(data)
    elseif ctl == "^N" then
      if data == "1.#INF" or data == "inf" then return math.huge end
      if data == "-1.#INF" or data == "-inf" then return -math.huge end
      return tonumber(data) or 0
    elseif ctl == "^F" then
      local t2 = tokens[i]; i = i + 1
      if not t2 or t2[1] ~= "^f" then error("flotante") end
      return (tonumber(data) or 0) * 2 ^ (tonumber(t2[2]) or 0)
    elseif ctl == "^B" then return true
    elseif ctl == "^b" then return false
    elseif ctl == "^Z" then return nil
    elseif ctl == "^T" then
      local t = {}
      while true do
        local nx = tokens[i]
        if not nx then error("tabla sin cerrar") end
        if nx[1] == "^t" then i = i + 1; return t end
        local k = readValue(depth + 1)
        local v = readValue(depth + 1)
        if k ~= nil then t[k] = v end
      end
    end
    error("código desconocido " .. tostring(ctl))
  end
  return readValue(0)
end

---------------------------------------------------------------------------
-- Textos antiguos de WeakAuras (sin "!"): base 64 propia de 6 bits, comprimidos
-- con Huffman o LZW (primer byte 3 o 2; 1 = sin comprimir). Lectura propia.
---------------------------------------------------------------------------
local OLD64 = {}
do
  local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789()"
  for i = 1, 64 do OLD64[string.sub(chars, i, i)] = i - 1 end
end
local function oldDecode64(str)
  local out, acc, len = {}, 0, 0
  local pow = { [0] = 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192 }
  for i = 1, string.len(str) do
    local v = OLD64[string.sub(str, i, i)]
    if not v then return nil end
    acc = acc + v * pow[len]
    len = len + 6
    while len >= 8 do
      out[#out + 1] = string.char(acc % 256)
      acc = math.floor(acc / 256)
      len = len - 8
    end
  end
  return table.concat(out)
end
local function lzwNumber(s, i)
  local a = string.byte(s, i)
  if not a then return nil, 1 end
  if a > 249 then
    local n = 256 - a
    local r = 0
    for k = i + n, i + 1, -1 do r = r * 255 + string.byte(s, k) - 1 end
    return r, n + 1
  end
  return a, 1
end
local function oldLZW(data)
  local dict, size = {}, 256
  for i = 0, 255 do dict[i] = string.char(i) end
  local pos = 2
  local k, d = lzwNumber(data, pos)
  if not k then return "" end
  pos = pos + d
  local out = { dict[k] }
  local w = dict[k]
  while pos <= string.len(data) do
    k, d = lzwNumber(data, pos)
    pos = pos + d
    local entry = dict[k] or (w .. string.sub(w, 1, 1))
    out[#out + 1] = entry
    dict[size] = w .. string.sub(entry, 1, 1)
    size = size + 1
    w = entry
  end
  return table.concat(out)
end
local function oldHuffman(data)
  local nsym = string.byte(data, 2) + 1
  local size = string.byte(data, 3) + string.byte(data, 4) * 256 + string.byte(data, 5) * 65536
  if size == 0 then return "" end
  -- flujo de bits, primero el bit más bajo de cada byte
  local bits = {}
  for i = 6, string.len(data) do
    local b = string.byte(data, i)
    for _ = 1, 8 do bits[#bits + 1] = b % 2; b = math.floor(b / 2) end
  end
  local pos, nb = 1, #bits
  local map, minLen, maxLen = {}, 99, 0
  for _ = 1, nsym do
    if pos + 8 > nb then return nil end
    local sym, p2 = 0, 1
    for k = 0, 7 do sym = sym + bits[pos + k] * p2; p2 = p2 * 2 end
    pos = pos + 8
    -- código escapado hasta dos unos seguidos
    local code, len, mult = 0, 0, 1
    while true do
      if pos + 1 > nb then return nil end
      if bits[pos] == 1 and bits[pos + 1] == 1 then pos = pos + 2 break end
      if bits[pos] == 1 then code = code + mult; pos = pos + 2 else pos = pos + 1 end
      mult = mult * 2
      len = len + 1
    end
    map[len] = map[len] or {}
    map[len][code] = string.char(sym)
    if len < minLen then minLen = len end
    if len > maxLen then maxLen = len end
  end
  local out, n = {}, 0
  while n < size do
    local code, len, mult = 0, 0, 1
    local sym
    repeat
      if pos > nb then return nil end
      code = code + bits[pos] * mult
      mult = mult * 2
      pos = pos + 1
      len = len + 1
      sym = len >= minLen and map[len] and map[len][code]
    until sym or len > maxLen
    if not sym then return nil end
    n = n + 1
    out[n] = sym
  end
  return table.concat(out)
end
function WGA.OldDecompress(data)
  if type(data) ~= "string" or data == "" then return nil end
  local head = string.byte(data, 1)
  if head == 1 then return string.sub(data, 2) end
  if head == 2 then return oldLZW(data) end
  if head == 3 then return oldHuffman(data) end
  return nil
end
WGA.OldDecode64 = oldDecode64

-- Devuelve la tabla exportada por WeakAuras, o nil y un mensaje
function WGA.DecodeWeakAuras(text)
  text = string.gsub(text or "", "^%s+", "")
  text = string.gsub(text, "%s+$", "")
  local ver, body = string.match(text, "^!WA:(%d+)!(.+)$")
  ver = tonumber(ver)
  if not ver then
    body = string.match(text, "^!(.+)$")
    if body then ver = 1 end
  end
  if not ver and string.find(text, "^[%w%(%)]+$") and string.len(text) > 16 then
    -- formato antiguo (WeakAuras 1 y 2 de las primeras versiones)
    local raw = oldDecode64(text)
    local plain = raw and WGA.OldDecompress(raw)
    if not plain then return nil, L["Texto de WeakAuras dañado (compresión)."] end
    local ok, result = pcall(readText, plain)
    if not ok or type(result) ~= "table" then return nil, L["Texto de WeakAuras dañado (datos)."] end
    return result
  end
  if not ver then return nil, L["No parece un texto de WeakAuras."] end
  local raw = waDecodePrint(body)
  if not raw then return nil, L["Texto de WeakAuras dañado (codificación)."] end
  local inflated, err = WGA.Inflate(raw)
  if not inflated then return nil, L["Texto de WeakAuras dañado (compresión)."] .. " " .. tostring(err) end
  local ok, result
  if ver >= 2 then ok, result = pcall(readBinary, inflated) else ok, result = pcall(readText, inflated) end
  if not ok or type(result) ~= "table" then return nil, L["Texto de WeakAuras dañado (datos)."] end
  return result
end

---------------------------------------------------------------------------
-- Exportar / importar (formato propio y de WeakAuras)
---------------------------------------------------------------------------
local PREFIX = "!WGA2!"

function WGA.ExportString(id)
  local data = WGA.GetData(id)
  if not data then return nil end
  local payload = { v = 2, id = id, d = WGA.CopyTable(data), c = {} }
  payload.d.parent = nil
  if WGA.IsGroup(data) then
    -- todo el contenido, también los grupos anidados (padres antes que hijos)
    local function walk(g, depth)
      if depth > 20 then return end
      for _, cid in ipairs(g.controlledChildren) do
        local c = WGA.GetData(cid)
        if c then
          local child = WGA.CopyTable(c)
          child.id = cid
          payload.c[#payload.c + 1] = child
          if WGA.IsGroup(c) then walk(c, depth + 1) end
        end
      end
    end
    walk(data, 0)
  end
  local body = WGA.Encode(WGA.Serialize(payload))
  return PREFIX .. body .. "!" .. checksum(body)
end

local function hasCode(data)
  local found = false
  local function scan(t, depth)
    if depth > 10 or found then return end
    for k, v in pairs(t) do
      if type(v) == "table" then scan(v, depth + 1)
      elseif type(v) == "string" and (k == "init" or (type(k) == "string" and (string.find(k, "[cC]ode$") or string.find(k, "^code") or k == "customText"))) and string.find(v, "%S") then
        local plain = (k == "code" and t.type == "custom" and v == WGA.triggerDefaults.custom.code)
          or (WGA.defaults.dynamicgroup[k] == v)
        if not plain then found = true end
      elseif type(v) == "string" and t.prop == "code" and k == "value" and string.find(v, "%S") then found = true
      end
    end
  end
  scan(data, 0)
  return found
end

-- Analiza un texto y devuelve un "paquete" listo para importar:
-- { name, data, children, source = "wga"|"wa", hasCode, notes = {...} }
function WGA.ParseImport(text)
  local clean = string.gsub(text or "", "%s", "")
  if string.sub(clean, 1, 6) == PREFIX or string.sub(clean, 1, 6) == "!WGA1!" then
    local isV1 = string.sub(clean, 1, 6) == "!WGA1!"
    local rest = string.sub(clean, 7)
    local body, sum = string.match(rest, "^([^!]+)!(%x%x%x%x)$")
    if not body then return nil, L["No es un texto de WG Auras."] end
    if checksum(body) ~= string.lower(sum) then return nil, L["Texto dañado (verificación)."] end
    local raw = WGA.Decode(body)
    local payload = raw and WGA.Deserialize(raw)
    if type(payload) ~= "table" then return nil, L["Texto dañado (datos)."] end
    if isV1 then
      if type(payload.aura) ~= "table" then return nil, L["Texto dañado (datos)."] end
      local data = WGA.MigrateV1(payload.aura)
      return { name = payload.id, data = data, children = {}, source = "wga", notes = {} }
    end
    if type(payload.d) ~= "table" then return nil, L["Texto dañado (datos)."] end
    local pkg = { name = payload.id, data = payload.d, children = payload.c or {}, source = "wga", notes = {} }
    pkg.hasCode = hasCode(pkg.data)
    for _, c in ipairs(pkg.children) do pkg.hasCode = pkg.hasCode or hasCode(c) end
    return pkg
  end
  if string.sub(clean, 1, 1) == "!" or (string.find(clean, "^[%w%(%)]+$") and string.len(clean) > 16) then
    local waTable, err = WGA.DecodeWeakAuras(clean)
    if not waTable then return nil, err end
    local pkg, err2 = WGA.ConvertWeakAuras(waTable)
    if not pkg then return nil, err2 end
    pkg.source = "wa"
    pkg.hasCode = hasCode(pkg.data)
    for _, c in ipairs(pkg.children) do pkg.hasCode = pkg.hasCode or hasCode(c) end
    return pkg
  end
  return nil, L["No es un texto de WG Auras ni de WeakAuras."]
end

-- Agrega el paquete a la base de datos y devuelve el id creado
-- Una copia nueva no puede repetir el uid de un aura que ya existe
local function freshUids(pkg)
  local all = { pkg.data }
  for _, c in ipairs(pkg.children or {}) do all[#all + 1] = c end
  for _, d in ipairs(all) do
    if type(d) == "table" and d.uid and WGA.FindByUid(d.uid) then d.uid = WGA.NewUid() end
  end
end

-- ¿Ya existe un aura importada antes con el mismo origen?
function WGA.FindUpdateTarget(pkg)
  return pkg and pkg.data and WGA.FindByUid(pkg.data.uid)
end

-- Reemplaza un aura existente por la versión nueva, conservando posición,
-- grupo, estado y las opciones que el usuario eligió
function WGA.UpdateFromPackage(pkg, targetId)
  local old = WGA.db.auras[targetId]
  if not old then return WGA.ImportPackage(pkg) end
  local keep = { x = old.x, y = old.y, point = old.point, anchorPoint = old.anchorPoint, anchorTo = old.anchorTo,
    anchorFrame = old.anchorFrame, anchorUnit = old.anchorUnit, enabled = old.enabled, config = WGA.CopyTable(old.config or {}) }
  local parent = old.parent
  local list = parent and WGA.db.auras[parent] and WGA.db.auras[parent].controlledChildren or WGA.db.order
  local index
  for i, v in ipairs(list) do if v == targetId then index = i break end end
  WGA.Trash(targetId)
  WGA.Delete(targetId, true)
  local id = WGA.ImportPackage(pkg, true)
  local d = WGA.db.auras[id]
  for k, v in pairs(keep) do if v ~= nil then d[k] = v end end
  if id ~= targetId and not WGA.db.auras[targetId] then id = WGA.Rename(id, targetId) end
  if parent and WGA.db.auras[parent] then WGA.MoveTo(id, parent, index) end
  WGA.Reload(id)
  return id
end

function WGA.ImportPackage(pkg, keepUids)
  if not keepUids then freshUids(pkg) end
  local data = pkg.data
  local originalId = data.id or pkg.name
  data.controlledChildren = nil
  local isGroup = data.regionType == "group" or data.regionType == "dynamicgroup"
  if isGroup then data.controlledChildren = {} end
  data.parent = nil
  local id = WGA.Add(data, pkg.name or data.id)
  if isGroup then
    local map = {}
    if originalId then map[originalId] = id end
    -- primero se crean los grupos y luego todo en orden, respetando el anidado
    for _, child in ipairs(pkg.children) do
      if type(child) == "table" then
        local oldId = child.id
        local oldParent = child.importParent or child.parent
        child.parent, child.importParent = nil, nil
        local childIsGroup = child.regionType == "group" or child.regionType == "dynamicgroup"
        if childIsGroup then child.controlledChildren = {} end
        local target = (oldParent and map[oldParent]) or id
        local newId = WGA.Add(child, oldId, target)
        if oldId then map[oldId] = newId end
      end
    end
  end
  return id
end

function WGA.ImportString(text)
  local pkg, err = WGA.ParseImport(text)
  if not pkg then return nil, err end
  return WGA.ImportPackage(pkg), pkg
end
