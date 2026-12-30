-- Lo que la extensión puede pedir.
local J, M = require('juego'), require('manos')
local A = require('jugador')
local O = {}

--- Una acción contesta cuando termina, con el estado que queda.
local function accion(f) return function(con) return { pasos = M.sinMenu(f(con)) } end end
O.estado = function(c)
  local e = J.estado(); if M.enPausa() then e.menu_de_pausa = 'abierto: el juego está parado hasta cerrarlo; cualquier acción lo cierra' end
  -- El consejo no puede estropear la mirada: si falla, va sin él.
  local bien, que = pcall(A.consejo, e, { rebasar = c and c.rebasar }); if bien then e.consejo = que end
  return e
end
O.catalogo = function() return J.catalogo() end
O.partida_nueva = accion(function() return M.titulo(true) end)
O.continuar = accion(function() if J.espera() == 'logo' then return M.logo() end if J.espera() == 'titulo' then return M.titulo() end if J.espera() == 'resultado' then return M.sigue() end return M.continua() end)
O.botellas = accion(function(c) return M.seguir(c.cambiar) end)
O.truco = O.botellas
O.alma = accion(function(c) return M.alma(c.beber) end)
O.elegir = accion(function(c) return M.elige(c.texto) end)
O.descartar = accion(function(c) return M.descarta(c.nombres or { c.nombre }) end)
O.carta = accion(function(c) return M.usa(c.nombre, c.vaso) end)
O.vaso = accion(function(c) return M.elige_vaso(c.vaso) end)
O.beber = accion(function(c) return M.bebe(c.vaso) end)
--- Varias acciones seguidas en una sola petición. Cada una se comprueba al llegarle el turno; si una no se puede, para ahí.
O.seguidas = accion(function(c)
  local l = {}
  for _, a in ipairs(c.acciones or {}) do
    l[#l + 1] = function() local f = O[a.orden]; if not f then error({ no = 'No conozco la orden ' .. tostring(a.orden) .. '.' }) end
      local r = f(a.con or {}); if r.pasos then M.primero(r.pasos) end end
  end
  return l
end)
--- Juega turnos enteros. Con turnos altos sigue hasta que la ronda acabe; `parar` lo detiene al terminar lo que esté haciendo.
O.jugar = function(c) return { pasos = M.sinMenu(A.juega({ turnos = c.turnos, rebasar = c.rebasar, perder = (tonumber(c.perder) or 0) > 0 and c.perder or nil, beso = c.beso, vaso99 = c.vaso99, cero = c.cero, logros = c.logros, alSeguir = c.alSeguir })) } end
--- La partida entera: rondas, compras en el bar y vuelta a empezar.
O.partida = function(c) return { pasos = M.sinMenu(A.partida(c)) } end
O.logros = function() return J.logros() end
O.parar = function() A.para = true; return { parado = true } end
O.recargar = accion(function() return M.recarga() end)
O.bar = accion(function(c) return M.ve(c.id) end)
O.ajustes = function(c) if c.cuidar_velas ~= nil then M.cuidar_velas = c.cuidar_velas and true or false end; 
  if tonumber(c.velocidad) then M.velocidad = math.max(1, math.min(4, c.velocidad)); M.ritmo() end
  if c.adelanta ~= nil then M.adelanta = c.adelanta end
  if c.traza ~= nil then M.trazar = c.traza end
  if c.imagen_ligera ~= nil then M.imagen(c.imagen_ligera); M.aligerado = nil end
  if c.graficos_maximos then M.maximos(); M.aligerado = nil elseif c.graficos_maximos == false then M.imagen(false) end
  if c.graficos_automaticos ~= nil then M.auto = c.graficos_automaticos and true or false end
  return { cuidar_velas = M.cuidar_velas, velocidad = M.velocidad, imagen_ligera = M.ligera or false, adelanta = M.adelanta } end
return O
