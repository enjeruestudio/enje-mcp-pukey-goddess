-- El buzón: la extensión deja una orden en un archivo y el mod contesta en otro.
-- UE4SS no da conexiones de red a los mods de Lua, y así no se abre ningún puerto.
local json = require('json')

local Buzon = {}
Buzon.__index = Buzon

local function leerArchivo(ruta)
  local f = io.open(ruta, 'rb')
  if not f then return nil end
  local todo = f:read('a')
  f:close()
  return todo
end

function Buzon.abrir(carpeta)
  local b = setmetatable({ orden = carpeta .. '/orden.json', respuesta = carpeta .. '/respuesta.json', ultimo = nil }, Buzon)
  -- Una orden que quedó de antes de abrir el juego no se cumple: podría ser de otra partida.
  local vieja = b:mirar()
  b.ultimo = vieja and vieja.n
  return b
end

--- La orden que haya en el archivo; nil si no hay o está a medio escribir.
function Buzon:mirar()
  local texto = leerArchivo(self.orden)
  if not texto or texto == self.visto then return nil end
  local bien, orden = pcall(json.leer, texto)
  if not bien or type(orden) ~= 'table' or orden.n == nil then return nil end
  self.visto = texto
  return orden
end

function Buzon:recibir()
  local orden = self:mirar()
  if not orden or orden.n == self.ultimo then return nil end
  self.ultimo = orden.n
  return orden
end

function Buzon:contestar(n, cuerpo)
  cuerpo.n = n
  local texto = json.escribir(cuerpo)
  local f = io.open(self.respuesta .. '.nueva', 'wb')
  if not f then return false end
  f:write(texto)
  f:close()
  os.remove(self.respuesta)
  return os.rename(self.respuesta .. '.nueva', self.respuesta) ~= nil
end

return Buzon
