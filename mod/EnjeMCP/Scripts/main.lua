-- ENJE MCP para Pukey Goddess. Autor: ENJERUNIEH.
local Buzon = require('buzon')
local ordenes = require('ordenes')
local J, M = require('juego'), require('manos')

local VERSION = '1.0.3'
local carpeta = os.getenv('LOCALAPPDATA') .. '/PUKEY_GODDESS_SHOT_TRICK/EnjeMcp'
local buzon = Buzon.abrir(carpeta)

--- Diario de lo jugado: una línea por suceso, para estudiar qué sale y con qué frecuencia. Solo se escribe en esta carpeta.
local json = require('json')
M.diario = function(x)
  x.t = os.time()
  local bien, texto = pcall(json.escribir, x); if not bien then return end
  local f = io.open(carpeta .. '/diario.jsonl', 'ab'); if f then f:write(texto, '\n'); f:close() end
end

ordenes.version = function() return { version = VERSION, juego = 'PUKEY GODDESS SHOT TRICK', jugando = M.ocupado() } end

-- Solo en el PC de pruebas: este archivo no va en lo que se publica.
local hayPruebas, pruebas = pcall(require, 'desarrollo')
if hayPruebas and type(pruebas) == 'table' then for nombre, f in pairs(pruebas) do ordenes[nombre] = f end end

--- Una acción larga contesta al acabar; mientras, no se atiende otra.
local function lanza(n, pasos)
  M.empieza(pasos, function(dicho, no)
    local bien, estado = pcall(J.estado)
    buzon:contestar(n, { no = no, da = { dicho = dicho, estado = bien and estado or nil } })
  end)
end

LoopInGameThreadWithDelay(16, function() M.avanza() end)

LoopInGameThreadWithDelay(100, function()
  if M.ocupado() then
    -- Mientras juega solo se atienden la petición de parar, los ajustes y mirar cómo va.
    local otra = buzon:mirar()
    if otra and (otra.orden == 'parar' or otra.orden == 'ajustes' or otra.orden == 'estado' or otra.orden == 'logros' or otra.orden == 'version') then
      buzon.ultimo = otra.n
      local bien, da = pcall(ordenes[otra.orden], otra.con or {})
      buzon:contestar(otra.n, bien and { da = da } or { no = 'Ahora mismo no se puede mirar. Prueba en un momento.' })
    elseif otra then buzon.visto = nil end
    return
  end
  local orden = buzon:recibir()
  if not orden then return end
  if orden.orden == 'jugar' or orden.orden == 'partida' then
    orden.con = orden.con or {}
    orden.con.alSeguir = function(e) buzon:contestar(orden.n, { sigue = true, da = { dicho = M.dicho(), estado = e } }) end
  end
  local f = ordenes[orden.orden]
  if not f then return buzon:contestar(orden.n, { no = 'No conozco la orden ' .. tostring(orden.orden) .. '.' }) end
  local bien, da = xpcall(f, function(e) return type(e) == 'table' and e or { fallo = debug.traceback(tostring(e), 2) } end, orden.con or {})
  if bien and type(da) == 'table' and da.pasos then lanza(orden.n, da.pasos)
  elseif bien then buzon:contestar(orden.n, { da = da == nil and true or da })
  elseif type(da) == 'table' and da.no then buzon:contestar(orden.n, { no = da.no })
  else
    print('[EnjeMCP] ' .. tostring(da.fallo) .. '\n')
    buzon:contestar(orden.n, { no = 'El mod ha fallado con esta orden: ' .. tostring(da.fallo), dudoso = true })
  end
end)

print('[EnjeMCP] ' .. VERSION .. ' listo. Buzón: ' .. carpeta .. '\n')
