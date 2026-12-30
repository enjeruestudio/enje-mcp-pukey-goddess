-- JSON pequeño para hablar con la extensión.
local json = {}

local escapes = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
local function cadena(s)
  return '"' .. s:gsub('[%c"\\]', function(c) return escapes[c] or string.format('\\u%04x', c:byte()) end) .. '"'
end

--- Marca una tabla como lista, para que vacía salga [] y no {}.
local Lista = {}
function json.lista(t) return setmetatable(t or {}, Lista) end

function json.escribir(v)
  local t = type(v)
  if t == 'nil' then return 'null' end
  if t == 'boolean' then return tostring(v) end
  if t == 'string' then return cadena(v) end
  if t == 'number' then
    if v ~= v or v == math.huge or v == -math.huge then return 'null' end
    if math.type(v) == 'integer' then return tostring(v) end
    if v == math.floor(v) and math.abs(v) < 1e15 then return string.format('%d', math.floor(v)) end
    return string.format('%.6g', v)
  end
  if t ~= 'table' then return cadena(tostring(v)) end
  local partes = {}
  if getmetatable(v) == Lista or #v > 0 then
    for i = 1, #v do partes[i] = json.escribir(v[i]) end
    return '[' .. table.concat(partes, ',') .. ']'
  end
  local claves = {}
  for k in pairs(v) do claves[#claves + 1] = tostring(k) end
  table.sort(claves)
  for _, k in ipairs(claves) do
    local valor = v[k]
    if valor == nil then valor = v[tonumber(k)] end
    partes[#partes + 1] = cadena(k) .. ':' .. json.escribir(valor)
  end
  return '{' .. table.concat(partes, ',') .. '}'
end

local vuelta = { b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }

function json.leer(s)
  local i = 1
  local valor
  local function falla(que) error('JSON: ' .. que .. ' en ' .. i, 0) end
  local function hueco() i = s:find('[^ \t\r\n]', i) or #s + 1 end
  local function texto()
    i = i + 1
    local partes = {}
    while true do
      local j = s:find('["\\]', i) or falla('texto sin cerrar')
      partes[#partes + 1] = s:sub(i, j - 1)
      if s:sub(j, j) == '"' then i = j + 1; return table.concat(partes) end
      local c = s:sub(j + 1, j + 1)
      i = j + 2
      if c == 'u' then
        local alto = tonumber(s:sub(i, i + 3), 16) or falla('\\u')
        i = i + 4
        if alto >= 0xD800 and alto < 0xDC00 and s:sub(i, i + 1) == '\\u' then
          local bajo = tonumber(s:sub(i + 2, i + 5), 16) or falla('\\u')
          alto = 0x10000 + (alto - 0xD800) * 0x400 + (bajo - 0xDC00)
          i = i + 6
        end
        partes[#partes + 1] = utf8.char(alto)
      else partes[#partes + 1] = vuelta[c] or c end
    end
  end
  function valor()
    hueco()
    local c = s:sub(i, i)
    if c == '"' then return texto() end
    if c == '{' then
      local t = {}
      i = i + 1; hueco()
      if s:sub(i, i) == '}' then i = i + 1; return t end
      while true do
        hueco()
        if s:sub(i, i) ~= '"' then falla('clave') end
        local k = texto()
        hueco()
        if s:sub(i, i) ~= ':' then falla('dos puntos') end
        i = i + 1
        t[k] = valor()
        hueco()
        local sig = s:sub(i, i)
        i = i + 1
        if sig == '}' then return t end
        if sig ~= ',' then falla('objeto') end
      end
    end
    if c == '[' then
      local t = json.lista()
      i = i + 1; hueco()
      if s:sub(i, i) == ']' then i = i + 1; return t end
      while true do
        t[#t + 1] = valor()
        hueco()
        local sig = s:sub(i, i)
        i = i + 1
        if sig == ']' then return t end
        if sig ~= ',' then falla('lista') end
      end
    end
    for palabra, v in pairs({ ['true'] = true, ['false'] = false }) do
      if s:sub(i, i + #palabra - 1) == palabra then i = i + #palabra; return v end
    end
    if s:sub(i, i + 3) == 'null' then i = i + 4; return nil end
    local a, b = s:find('^-?%d+%.?%d*[eE]?[+-]?%d*', i)
    if not a then falla('valor') end
    i = b + 1
    return tonumber(s:sub(a, b))
  end
  local v = valor()
  hueco()
  if i <= #s then falla('sobra texto') end
  return v
end

return json
