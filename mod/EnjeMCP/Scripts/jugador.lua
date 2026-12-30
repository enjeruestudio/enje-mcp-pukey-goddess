-- Juega turnos enteros sin preguntar cada paso. Decide con lo que hay a la vista y con las mismas acciones que las órdenes sueltas.
local J, M, E = require('juego'), require('manos'), require('estrategia')
-- G: cuánto tiene que mejorar un cambio de pago (piso) y cuánto pesa lo que cuesta sobre lo que queda (sube).
-- truco y trucosube: lo mismo para pagar por cambiar el truco de Femme.
local A = { para = false, G = { gratis = 0.01, piso = 0, sube = 2, truco = 0.03, trucosube = 0.1 } }
local MULTIPLICA = { ['Doble'] = 2, ['Triple'] = 3 }
local BASE = { [1] = true, [5] = true, [9] = true, [-3] = true }
-- Lo que menos falta hace, antes. Enfriamiento baja el límite para toda la partida: solo se usa cuando quita 1 (niveles III y IV) y compensa.
local APRECIO = { ['Enfriamiento'] = 0, ['Shot de reinicio'] = 1, ['Dopaje'] = 3.5, ['Campana del delirio'] = 2, ['Dos manos'] = 3, ['Bendición del diablo'] = 4,
  ['Chequeo'] = 5, ['Paraíso e Infierno'] = 6, ['Rompevasos'] = 7, ['Beso vomitivo'] = 9 } -- orden medido en pruebas/parejas.py

local function cuenta(e, trucos, op)
  local c = { yo = e.yo.ebriedad, limite = e.yo.limite, femme = e.femme.ebriedad, tope = e.femme.limite, rebasar = op.rebasar, perder = op.perder, monedas = e.monedas, mano = {}, licores = {}, nombres = {} }
  c.extra, c.cabe = 0, A.cabe
  for i, x in ipairs(e.mano or {}) do c.mano[i] = x
    -- Cartas que no se juegan pero cuentan en cada vaso: el hígado quita ebriedad y la mala borrachera la suma.
    local k = x.nombre:match('Nv%. (%S+)'); k = k == 'MÁX' and 4 or tonumber(k) or 1
    if x.nombre:find('^Hígado') then c.extra = c.extra - k elseif x.nombre:find('^Mala borrachera') then c.extra = c.extra + k end
  end
  if op.dopado and op.dopado.turno == e.turno then c.dop = op.dopado.nivel end
  if op.beso and not op.perder then
    if op.besoHecho then c.fase = 'tras' else for _, x in ipairs(c.mano) do if x.nombre == 'Beso vomitivo' then c.fase = 'antes' end end end
    if c.fase then c.rebasar = nil end
    E.W['Beso vomitivo'] = c.fase and 0.4 or 2.5 -- la primera es la que importa
  end
  local alta, baja, por = 5, 1, 1
  for _, t in ipairs(trucos or {}) do
    if t.nombre == 'Edicto del diablo' then c.edicto = true
    elseif t.nombre == 'Juicio final' then c.juicio = true
    elseif t.nombre == 'Bendición de Femme' then c.duelo = true
    elseif t.nombre == 'Astatequila' and e.espera == 'truco' then c.femme = c.femme // 2
    elseif t.nombre == 'Impuesto al truco' then c.cartas_max = (e.monedas or 0) // 100
    elseif t.nombre == 'Armagedón' then alta, baja = 9, -3
    elseif t.nombre == 'Muerte súbita' then alta, baja = 5, 5
    elseif t.nombre == 'HellSpirytus' then alta, baja = 9, 5 -- visto en los 99 duelos: de quince botellas, nueve de 9 y ninguna de 1
    elseif t.nombre == 'Niebla mental' then c.nada = true
    elseif t.nombre == 'Restricción' then c.una = true end
    por = por * (MULTIPLICA[t.nombre] or 1)
  end
  local function g(x) return BASE[x] and x * por or x end
  for i, d in ipairs(e.licores or {}) do c.licores[i] = g(d.graduacion); c.nombres[i] = d.nombre end
  A.bendice(e, op)
  if op.bend and op.bend.turno == e.turno and e.vasos then c.por = {}; for i, x in ipairs(e.vasos) do local b = op.bend[x.vaso]; if b then c.por[i] = b.por end end end
  if e.vasos then c.vasos = {}; for i, x in ipairs(e.vasos) do if x.graduacion then c.vasos[i] = g(x.graduacion) end end end
  return c, alta * por, baja * por
end
A.cuenta = cuenta

--- Bendición del diablo: el juego tarda en poner la graduación nueva, y en un vaso tapado no se ve. Se recuerda lo que se hizo.
--- Sin esto, tras la segunda Bendición se leía aún un 5 donde ya había un 25, y se bebió (ronda 17 de la partida real).
function A.bendice(e, op, vaso, por)
  if op.bend and op.bend.turno ~= e.turno then op.bend = nil end
  for _, v in ipairs(e.vasos or {}) do
    local b = op.bend and op.bend[v.vaso]
    if b and b.visto and v.graduacion == b.visto then v.graduacion = math.min(99, b.visto * b.ultimo) end
    if vaso and v.vaso == vaso then
      op.bend = op.bend or { turno = e.turno }
      op.bend[vaso] = { por = (b and b.por or 1) * por, ultimo = por, visto = v.graduacion and v.graduacion > 0 and v.graduacion or nil }
    end
  end
end
--- Las monedas que se perderían por pasar de 999 al jugar con estas botellas: gastarlas no cuesta nada.
local function sobra(e)
  local suma, veces, rep = 0, {}, 1
  for _, d in ipairs(e.licores or {}) do
    suma = suma + d.graduacion + (d.especial and 5 or 0); veces[d.graduacion] = (veces[d.graduacion] or 0) + 1; rep = math.max(rep, veces[d.graduacion])
  end
  return math.max(0, (e.monedas or 0) + suma * (rep == 3 and 2 or rep == 2 and 1.5 or 1) - 999)
end

--- Logro «Sin un centavo»: quedarse en 0 justo. Cambiar botellas cuesta 0, 30, 60, 90… en cada turno.
local function justo(monedas, cuesta) local s = 0; while s < monedas do s = s + cuesta; cuesta = cuesta + 30 end; return monedas > 0 and s == monedas end
function A.aCero(monedas, cuesta, premio)
  if justo(monedas, cuesta) then return true end
  if premio and justo(math.min(999, monedas + premio), 0) then return false end
  return cuesta <= monedas
end

--- El Astatequila tiene tanta graduación como la mitad de la ebriedad de Femme: ¿cabe bebérselo?
-- Con logros = 'astatequila' solo importa beberlo, aunque se pierda la ronda.
local function cabeAstatequila(e, g, op) return op.logros == 'astatequila' or e.yo.ebriedad + g + 5 < e.yo.limite end
--- Con el Astatequila en la mesa: el vaso que lo lleva; si no se sabe cuál es, Chequeo; si no hay, uno sin mirar.
function A.aPorAstatequila(e, l)
  local g; for _, d in ipairs(e.licores or {}) do if d.nombre == 'Astatequila' then g = tonumber(d.graduacion) end end
  if not g then return end
  local vaso, tapado
  for _, v in ipairs(e.vasos or {}) do if v.graduacion == g then vaso = vaso or v.vaso elseif not v.graduacion then tapado = tapado or v.vaso end end
  if not vaso and e.espera == 'carta' then for _, x in ipairs(e.mano or {}) do if x.nombre == 'Chequeo' and x.se_puede and tapado then
    return { tipo = 'carta', nombre = 'Chequeo', vaso = tapado, que = 'Chequeo en vaso ' .. tapado .. ', buscando el Astatequila', valor = 0 } end end end
  vaso = vaso or tapado
  if vaso then for _, j in ipairs(l) do if j.tipo == 'beber' and j.vaso == vaso then return j end end
    return { tipo = 'beber', vaso = vaso, que = 'beber vaso ' .. vaso .. ', el Astatequila', valor = 0 } end
end

--- Buscando el 99: por cuánto multiplicarían todas las bendiciones de la mano, y cuánto multiplican los trucos puestos.
function A.por99(e)
  local por, tr = 1, 1
  for _, x in ipairs(e.mano or {}) do if x.nombre == 'Bendición del diablo' and (not e.yo or e.yo.ebriedad >= (tonumber(x.pide) or 10)) then por = por * ((tonumber(x.nivel) or 1) + 1) end end
  for _, t in ipairs(e.truco_de_femme and e.truco_de_femme.activos or {}) do tr = tr * (MULTIPLICA[t.nombre] or 1); if t.nombre == 'Niebla mental' or t.nombre == 'Restricción' and #A.bendiciones(e.mano) < 2 then por = 1 end end
  return por, tr
end
--- Mamontreau da una Bendición a quien lo bebe: se cambia de botellas hasta verlo, y teniendo ya bendiciones de sobra, hasta ver una que llegue a 99.
function A.botellas99(e)
  local por, tr = A.por99(e)
  local alto, mamon = 0, false
  for _, d in ipairs(e.licores or {}) do local x = tonumber(d.graduacion) or 0; alto = math.max(alto, BASE[x] and x * tr or x); mamon = mamon or d.nombre == 'Mamontreau' end
  if por * alto >= 99 then return false, true end
  local cuesta, hay = e.cambiar_cuesta or 0, e.monedas or 0
  local falta = por * 5 * tr >= 99 or not mamon
  return falta and cuesta <= 90 and hay - cuesta >= 150, false
end
--- El vaso del Mamontreau: visto, se bebe si cabe; si no se sabe cuál es, Chequeo.
function A.aPorMamontreau(e, l)
  local g; for _, d in ipairs(e.licores or {}) do if d.nombre == 'Mamontreau' then g = tonumber(d.graduacion) end end
  if not g or e.yo.ebriedad + g >= e.yo.limite - 1 then return end
  local vaso, tapado
  for _, v in ipairs(e.vasos or {}) do if v.graduacion then if v.licor == 'Mamontreau' or not v.licor and v.graduacion >= 5 then vaso = vaso or v.vaso end else tapado = tapado or v.vaso end end
  if vaso then for _, j in ipairs(l) do if j.tipo == 'beber' and j.vaso == vaso then return j end end
    return { tipo = 'beber', vaso = vaso, que = 'beber vaso ' .. vaso .. ', el Mamontreau', valor = 0 } end
  if tapado and e.espera == 'carta' then for _, x in ipairs(e.mano or {}) do if x.nombre == 'Chequeo' and x.se_puede then
    return { tipo = 'carta', nombre = 'Chequeo', vaso = tapado, que = 'Chequeo en vaso ' .. tapado .. ', buscando el Mamontreau', valor = 0 } end end end
end

--- Con el límite por los suelos solo importa no pasarse: se bebe un vaso visto que quepa; si no, Chequeo; si no hay, uno que quepa seguro o el menos malo.
function A.conCuidado(e)
  local bueno, tapado, malo
  for _, v in ipairs(e.vasos or {}) do
    if not v.graduacion then tapado = tapado or v.vaso elseif A.revienta(e, v.vaso) == 0 then bueno = bueno or v.vaso else malo = malo or v.vaso end
  end
  if not bueno and tapado and e.espera == 'carta' and A.revienta(e, tapado) > 0 then
    for _, x in ipairs(e.mano or {}) do if x.nombre == 'Chequeo' and x.se_puede then return { tipo = 'carta', nombre = 'Chequeo', vaso = tapado, que = 'Chequeo en vaso ' .. tapado .. ', para no pasarme', valor = 0 } end end
    -- Rompevasos salta el turno sin beber: mejor que jugársela.
    for _, x in ipairs(e.mano or {}) do if x.nombre == 'Rompevasos' and x.se_puede then return { tipo = 'carta', nombre = 'Rompevasos', vaso = malo or tapado, que = 'Rompevasos en vaso ' .. (malo or tapado) .. ', para no beber', valor = 0 } end end
  end
  local cual = bueno or tapado or malo
  return cual and { tipo = 'beber', vaso = cual, que = 'beber vaso ' .. cual .. (bueno and ', que cabe' or ''), valor = 0 }
end

--- Botellas: ¿jugar con estas o cambiarlas? Devuelve si cambiar y lo que vale cada cosa.
function A.botellas(e, op)
  local c, alta, baja = cuenta(e, e.truco_de_femme.activos, op)
  c.vasos = nil
  local v, m, cuesta, hay = E.jugadas(c)[1].valor, E.media(c, alta, baja), e.cambiar_cuesta or 0, e.monedas or 0
  -- Lo que mejora en proporción. En las simulaciones, las monedas guardadas apenas ayudan a ganar: se gastan mientras compense.
  local gana, G = (m - v) / math.max(v, 1e-6), A.G
  local cambia
  if cuesta == 0 then cambia = gana > (op.beso and not c.fase and 0 or G.gratis)
  elseif cuesta > hay or m < 0.05 and not op.cero then cambia = false
  elseif cuesta <= sobra(e) then cambia = gana > 0
  else cambia = gana > G.piso + G.sube * cuesta / math.max(30, hay) end
  -- Buscando el Beso vomitivo sin tenerlo: se cambia hasta que salga Asmoretto, sin pasar de 60 monedas por cambio.
  if op.beso and not c.fase and not op.perder then
    local sale; for _, d in ipairs(e.licores or {}) do if d.nombre == 'Asmoretto' then sale = true end end
    cambia = not sale and cuesta <= math.min(hay, 60)
  end
  if op.logros then
    local toca, hay_ = false, false
    for _, t in ipairs(e.truco_de_femme.activos or {}) do if t.nombre == 'Astatequila' then toca = true end end
    for _, d in ipairs(e.licores or {}) do if d.nombre == 'Astatequila' then hay_ = true end end
    if toca and cabeAstatequila(e, e.femme.ebriedad, op) then cambia = not hay_ and cuesta <= hay end
  end
  -- Buscando límite 0, con la ronda encarrilada se prefieren botellas flojas: cada turno de más puede traer un Enfriamiento.
  if op.limite0 and v > 0.6 and cuesta <= hay * 0.1 then
    local suma = 0; for _, d in ipairs(e.licores or {}) do suma = suma + (tonumber(d.graduacion) or 0) end
    if suma > 7 then cambia = true end
  end
  if op.vaso99 and not op.perder and not op.beso then cambia = A.botellas99(e) end
  -- Al final de la historia, con el límite muy bajo, cada vaso puede acabar la ronda: se cambia hasta que ninguno se pase.
  if op.limite0 and (e.nivel or 5) < 5 and e.yo.limite > 0 and e.yo.limite <= 6 then
    local saca = false; for _, x in ipairs(e.mano or {}) do if x.nombre == 'Enfriamiento' and e.yo.ebriedad >= (tonumber(x.pide) or 2) then saca = true end end
    cambia = not saca and cuesta <= hay and A.revienta({ yo = e.yo, licores = e.licores, truco_de_femme = e.truco_de_femme }, 0) > 0
  end
  if op.cero then
    if hay == 0 then op.cero = false; M.nota('Sin una sola moneda: conseguido.') else cambia = A.aCero(hay, cuesta, e.premio) end
  end
  return cambia, v, m
end

--- Lo que vale el turno que viene con estos trucos puestos.
local function conTrucos(e, trucos, op)
  local c, alta, baja = cuenta(e, trucos, op)
  c.cartas_max = math.min(c.cartas_max or 2, 2) -- para comparar trucos bastan dos cartas; con la mano llena, más tardaría segundos
  -- Niebla mental pide 20 de ebriedad más para cada carta.
  if c.nada then local r = {}; for _, x in ipairs(c.mano) do if (tonumber(x.pide) or 0) > 0 and c.yo >= x.pide + 20 then r[#r + 1] = x end end; c.mano = r end
  if not c.una then return E.media(c, alta, baja) end
  -- Restricción deja usar un solo tipo de carta, al azar: la media entre los tipos que hay.
  local tipos, vistos, s = {}, {}, 0
  for _, x in ipairs(c.mano) do if not vistos[x.nombre] then vistos[x.nombre] = true; tipos[#tipos + 1] = x.nombre end end
  if #tipos == 0 then return E.media(c, alta, baja) end
  local toda = c.mano
  for _, t in ipairs(tipos) do
    c.mano = {}
    for i, x in ipairs(toda) do c.mano[i] = { nombre = x.nombre, nivel = x.nivel, se_puede = x.se_puede and x.nombre == t } end
    s = s + E.media(c, alta, baja)
  end
  return s / #tipos
end
-- Los que se han visto; uno nuevo cuenta como un turno normal hasta conocerlo.
local TRUCOS = { 'Doble', 'Triple', 'Muerte súbita', 'Impuesto al truco', 'Juicio final', 'Niebla mental', 'Armagedón', 'Edicto del diablo', 'Restricción', 'Truco caótico' }
-- Los que solo salen en el nivel 4.
local TRUCOS4 = { 'Bendición de Femme', 'Resaca', 'Astatequila' }

--- Truco de Femme: ¿aceptarlo o pagar por otro? Se compara con lo que suele salir, no con un turno sin truco.
local clave, otro
function A.truco(e, op)
  local v = conTrucos(e, e.propone, op)
  -- Buscando logros: la Resaca (trae la Mala borrachera) se acepta; el Astatequila, solo si luego se puede beber sin perder.
  if op.logros then for _, t in ipairs(e.propone) do
    if t.nombre == 'Resaca' and op.logros ~= 'astatequila' or t.nombre == 'Astatequila' and cabeAstatequila(e, e.femme.ebriedad // 2, op) then return false, v, v end end end
  -- Buscando límite 0: este truco baja 10 el límite a quien no beba más fuerte que Femme. Con más de 10, solo si después no se pierde.
  if op.limite0 and (e.yo.limite <= 10 or e.yo.ebriedad + 2 <= e.yo.limite - 10) then
    for _, t in ipairs(e.propone) do if t.nombre == 'Bendición de Femme' then return false, v, v end end end
  -- Buscando el 99: el Triple convierte las botellas de 5 en 15; con bendiciones de sobra se acepta.
  if op.vaso99 then
    local por = 1; for _, x in ipairs(A.bendiciones(e.mano)) do if e.yo.ebriedad >= (tonumber(x.pide) or 10) then por = por * ((tonumber(x.nivel) or 1) + 1) end end
    if por * 15 >= 99 then for _, t in ipairs(e.propone) do if t.nombre == 'Triple' then return false, v, v end end end
    -- Con bendiciones en la mano, estos trucos no dejan usarlas: se paga por otro.
    if por > 1 and (e.cambiar_cuesta or 0) + 150 <= (e.monedas or 0) then for _, t in ipairs(e.propone) do if t.nombre == 'Niebla mental' or t.nombre == 'Restricción' then return true, v, v end end end
  end
  local cuesta, hay = e.cambiar_cuesta or 0, e.monedas or 0
  -- Solo por el logro: mientras quepa beberlo, se paga por otro truco hasta que salga el Astatequila (nivel 4).
  if op.logros == 'astatequila' and (e.nivel or 1) >= 4 and cuesta + 30 <= hay and cabeAstatequila(e, e.femme.ebriedad // 2, op) then return true, v, v end
  local k = e.turno .. '/' .. e.yo.ebriedad .. '/' .. e.femme.ebriedad .. '/' .. #e.mano
  if clave ~= k then
    local s = 0; for _, t in ipairs(TRUCOS) do s = s + conTrucos(e, { { nombre = t } }, op) end
    local n = #TRUCOS
    if (e.nivel or 1) >= 4 then for _, t in ipairs(TRUCOS4) do s = s + conTrucos(e, { { nombre = t } }, op) end; n = n + #TRUCOS4 end
    clave, otro = k, s / n
  end
  -- Con la ronda casi perdida, esas monedas valen más después, en las almas.
  if cuesta > 0 and otro < 0.08 and not op.cero then return false, v, otro end
  -- El juego no deja pasar de 999 monedas: con la bolsa casi llena, gastar no cuesta nada. Se paga aunque la mejora sea pequeña.
  if hay - cuesta >= 600 and otro - v > 0.01 then return true, v, otro end
  return cuesta + 30 <= hay and (otro - v) / math.max(v, 1e-6) > A.G.truco + A.G.trucosube * cuesta / math.max(30, hay), v, otro
end

--- Las cartas que sobran cuando la mano pasa de siete.
function A.sobran(mano, cuantas, op)
  local veces, l = {}, {}
  for i, x in ipairs(mano) do veces[x.nombre] = (veces[x.nombre] or 0) + 1
    l[i] = { nombre = x.nombre, vale = (x.nombre == 'Enfriamiento' and op and op.limite0 and 30 or x.nombre == 'Enfriamiento' and (tonumber(x.nivel) or 1) >= 3 and 4.5 or APRECIO[x.nombre] or x.nombre:find('^Hígado') and 8 or 2) - (veces[x.nombre] > 2 and 2 or 0) - (veces[x.nombre] > 3 and 2 or 0) - (x.nombre == 'Beso vomitivo' and veces[x.nombre] > 1 and 9 or 0), i = i } end
  if op and op.vaso99 then local n = 0; for _, x in ipairs(l) do if x.nombre == 'Bendición del diablo' then x.vale = 20 elseif x.nombre == 'Paraíso e Infierno' then n = n + 1; if n <= 2 then x.vale = 19 end end end end
  if op and op.parejas then local n = {}; for _, x in ipairs(l) do n[x.nombre] = (n[x.nombre] or 0) + 1; for _, p in ipairs(op.parejas) do if n[x.nombre] <= 2 and (p[1] == x.nombre or p[2] == x.nombre) then x.vale = math.max(x.vale, 12) end end end end
  table.sort(l, function(a, b) if a.vale ~= b.vale then return a.vale < b.vale end; return a.i > b.i end)
  local r = {}; for i = 1, cuantas do r[i] = l[i].nombre end
  return r
end

--- Logro «99»: un vaso de graduación 99. Se juntan bendiciones (x2 a x5 según la ebriedad) y se gastan todas sobre un mismo vaso fuerte.
function A.bendiciones(mano) local r = {}; for _, x in ipairs(mano or {}) do if x.nombre == 'Bendición del diablo' then r[#r + 1] = x end end; return r end
function A.hacia99(e)
  local por, moneda = 1, false
  for _, x in ipairs(e.mano or {}) do
    if x.se_puede and x.nombre == 'Bendición del diablo' then por = por * ((tonumber(x.nivel) or 1) + 1) elseif x.se_puede and x.nombre == 'Paraíso e Infierno' then moneda = true end end
  local m = A.memo99; if m and m.turno ~= e.turno then m = nil; A.memo99 = nil end
  if por == 1 then return nil end
  local mejor, g = nil, 0
  local _, veces = A.por99(e)
  for _, v in ipairs(e.vasos or {}) do local x = v.graduacion or 0; x = BASE[x] and x * veces or x; if m and m.vaso == v.vaso then x = math.max(x, m.g) end; if x > g then mejor, g = v.vaso, x end end
  -- Si aún no se ve un vaso que baste, se busca entre las botellas de la mesa: a ciegas si valen todas, y con Chequeo si no.
  if g < 99 and g * por < 99 then
    local tr = 1
    for _, t in ipairs(e.truco_de_femme and e.truco_de_femme.activos or {}) do tr = tr * (MULTIPLICA[t.nombre] or 1) end
    local alto, bajo = 0, 999
    for _, d in ipairs(e.licores or {}) do local x = tonumber(d.graduacion) or 0; x = BASE[x] and x * tr or x; alto = math.max(alto, x); bajo = math.min(bajo, x) end
    local tapado; for _, v in ipairs(e.vasos or {}) do if not v.graduacion then tapado = tapado or v.vaso end end
    if tapado and bajo < 999 and bajo * por >= 99 then mejor, g = tapado, bajo
    elseif tapado and alto * por >= 99 then for _, x in ipairs(e.mano) do if x.se_puede and x.nombre == 'Chequeo' then
      return { tipo = 'carta', nombre = 'Chequeo', vaso = tapado, que = 'Chequeo en vaso ' .. tapado .. ', buscando el fuerte para el 99', valor = 0 } end end
      mejor, g = tapado, alto end -- sin Chequeo, a ciegas: mejor probar suerte que dejarlo pasar
  end
  if g < 99 and g * por >= 99 then
    local b; for _, x in ipairs(A.bendiciones(e.mano)) do if x.se_puede then b = x; break end end
    A.memo99 = { turno = e.turno, vaso = mejor, g = g * ((tonumber(b.nivel) or 1) + 1) }
    return { tipo = 'carta', nombre = b.nombre, vaso = mejor, que = string.format('Bendición en vaso %d, camino del 99 (van %d)', mejor, A.memo99.g), valor = 0 }
  end
  if moneda and g < 9 and 9 * por >= 99 then return { tipo = 'carta', nombre = 'Paraíso e Infierno', vaso = 1, que = 'Paraíso e Infierno en vaso 1, buscando un 9 para el 99', valor = 0 } end
end

--- Parejas de cartas que quedan por probar en un mismo turno (`parejas`: lista de dos nombres). Solo si no estropea la ronda.
local CIERRA = { ['Dos manos'] = true, ['Rompevasos'] = true, ['Campana del delirio'] = true, ['Beso vomitivo'] = true }
A.margen = 0.2
function A.pareja(e, op, l)
  if not op.parejas or not op.parejas[1] or not l[1] or l[1].valor >= 0.9995 and e.femme.limite - e.femme.ebriedad <= 1 then return end
  local hay, van = {}, op.hoy and op.hoy.turno == e.turno and op.hoy or {}
  for _, x in ipairs(e.mano) do if x.se_puede then hay[x.nombre] = (hay[x.nombre] or 0) + 1 end end
  local function de(n)
    if n == 'Shot de reinicio' then return { tipo = 'carta', nombre = n, que = n, valor = l[1].valor } end
    for _, j in ipairs(l) do if j.nombre == n then return j.valor >= l[1].valor - A.margen and j or nil end end
  end
  for _, p in ipairs(op.parejas) do
    local a, b = p[1], p[2]
    for _ = 1, 2 do
      if van[a] and hay[b] then local j = de(b); if j then return j end end
      a, b = b, a
    end
    if CIERRA[a] or a == 'Shot de reinicio' and not CIERRA[b] then a, b = b, a end
    if hay[a] and (a == b and hay[a] > 1 or a ~= b and hay[b]) and de(b) then local j = de(a); if j then return j end end
  end
end
--- Apunta la carta usada y tacha las parejas que se completan con ella.
function A.apunta(e, op, n)
  if not op.parejas then return end
  if not op.hoy or op.hoy.turno ~= e.turno then op.hoy = { turno = e.turno } end
  for i = #op.parejas, 1, -1 do local a, b = op.parejas[i][1], op.parejas[i][2]
    if a == n and op.hoy[b] or b == n and op.hoy[a] then M.nota('Pareja probada: ' .. a .. ' + ' .. b .. '.'); table.remove(op.parejas, i) end end
  op.hoy[n] = true
end

--- Beber el vaso más flojo de la mesa: el que se ve, el que encuentre Chequeo o, si no hay otra, uno a ciegas.
function A.bebeFlojo(e, l)
  local bajo = 999; for _, d in ipairs(e.licores or {}) do bajo = math.min(bajo, tonumber(d.graduacion) or 999) end
  local iguales = true; for _, d in ipairs(e.licores or {}) do if d.graduacion ~= bajo then iguales = false end end
  local vaso, tapado
  for _, v in ipairs(e.vasos or {}) do if v.graduacion == bajo then vaso = vaso or v.vaso elseif not v.graduacion then tapado = tapado or v.vaso end end
  if not vaso and tapado and not iguales then for _, x in ipairs(e.mano or {}) do if x.nombre == 'Chequeo' and x.se_puede then
    return { tipo = 'carta', nombre = 'Chequeo', vaso = tapado, que = 'Chequeo en vaso ' .. tapado .. ', buscando el más flojo', valor = 0 } end end end
  vaso = vaso or tapado
  for _, j in ipairs(l) do if j.tipo == 'beber' and j.vaso == vaso then return j end end
end

--- La jugada de cartas o vaso. Shot de reinicio, solo si la mano no sirve; Dopaje, si hay sitio.
A.ahorra = 0
function A.jugada(e, op)
  local malas, buenas, reinicio = 0, 0, nil
  for _, x in ipairs(e.mano or {}) do
    if (APRECIO[x.nombre] or 2) <= 1 or x.nombre == 'Beso vomitivo' and not x.se_puede then malas = malas + 1 else buenas = buenas + 1 end
    if x.se_puede and x.nombre == 'Shot de reinicio' then reinicio = x end
  end
  local c = cuenta(e, e.truco_de_femme.activos, op)
  if e.espera == 'vaso' then c.mano = {} end
  if e.espera == 'carta' and (c.cartas_max or 9) > 0 then
    if reinicio and malas >= 3 and buenas <= 1 then return { tipo = 'carta', nombre = 'Shot de reinicio', que = 'Shot de reinicio', valor = 0 } end
  end
  local l = E.jugadas(c)
  if op.logros == 'astatequila' then local j = A.aPorAstatequila(e, l); if j then return j end end
  -- Final de quedarse sin límite. Cada Enfriamiento quita 3 al límite y 8 a la ebriedad, y pide 2 de ebriedad: el último hay que usarlo con límite 3.
  -- Con límite 4 o 5 se quedaría en 1 o 2, donde ya no se puede llegar a 2 de ebriedad sin perder: se guarda y se espera a que el límite suba.
  if op.limite0 and e.espera == 'carta' then
    local n, puede, otras, shot, L = 0, false, 0, nil, c.limite
    for _, x in ipairs(e.mano) do
      if x.nombre == 'Enfriamiento' then n = n + 1; puede = puede or x.se_puede
      elseif x.nombre == 'Shot de reinicio' then shot = x.se_puede and x or shot else otras = otras + 1 end
    end
    local v = l[1] and l[1].valor or 0
    for _, t in ipairs(e.truco_de_femme.activos or {}) do if t.nombre == 'Bendición de Femme' then local j = A.bebeFlojo(e, l); if j then return j end end end
    for _, x in ipairs(e.mano) do if x.nombre == 'Enfriamiento' and x.se_puede and ((tonumber(x.pide) or 2) <= 0 or e.yo.ebriedad < 2) then return { tipo = 'carta', nombre = 'Enfriamiento', que = 'Enfriamiento', valor = l[1] and l[1].valor or 0 } end end
    -- En la historia, perder una ronda no devuelve el límite (visto en el nivel 4): se gasta siempre, menos con 4 o 5, que dejarían 1 o 2.
    local historia = (e.nivel or 5) < 5
    if puede and (historia and (L <= 3 or L > 5) or L <= 3 or L == 6 and (n >= 2 or v >= 0.85) or L > 6 and L <= 10 and (n >= 2 or v >= 0.6) or L > 10) then return { tipo = 'carta', nombre = 'Enfriamiento', que = 'Enfriamiento', valor = v } end
    if historia and L > 0 and L <= 6 then local j = A.conCuidado(e); if j then return j end end
    -- En la historia, Dos manos da una carta por vaso: más ocasiones de sacar un Enfriamiento. Perder solo cuesta una vela.
    if historia and L > 6 then for _, j in ipairs(l) do if j.nombre == 'Dos manos' and j.valor >= v - 0.12 then return j end end end
    if n > 0 then
      -- El Beso vomitivo deja la mano vacía y el Shot la cambia entera: con un Enfriamiento guardado, solo si sin ellos se pierde.
      local r = {}; for _, x in ipairs(l) do if not (x.nombre == 'Beso vomitivo' or x.nombre == 'Shot de reinicio') then r[#r + 1] = x end end
      if r[1] and r[1].valor >= v - 0.35 then l = r end
    elseif shot and otras >= 2 and v >= 0.5 then return { tipo = 'carta', nombre = 'Shot de reinicio', que = 'Shot de reinicio', valor = v } end -- cada carta cambiada puede salir Enfriamiento
  end
  -- Con la ronda casi perdida, también el Enfriamiento que baja mucho el límite.
  if l[1] and l[1].valor < 0.4 and not op.perder and not op.beso then c.apuro = true; local otra = E.jugadas(c); if otra[1].valor > l[1].valor + 0.05 then l = otra end end
  if op.vaso99 and not op.perder then
    local j = e.espera == 'carta' and A.hacia99(e); if j then return j end
    j = A.aPorMamontreau(e, l); if j then return j end
    -- Las bendiciones y la moneda se guardan para juntarlas, salvo que ganen ya.
    local monedas99 = 0; for _, x in ipairs(e.mano) do if x.nombre == 'Paraíso e Infierno' then monedas99 = monedas99 + 1 end end
    if #A.bendiciones(e.mano) > 0 then local r = {}
      for _, x in ipairs(l) do if x.nombre ~= 'Bendición del diablo' and (x.nombre ~= 'Paraíso e Infierno' or monedas99 > 2) then r[#r + 1] = x end end
      if r[1] then l = r end end
  end
  if op.parejas and e.espera == 'carta' and (c.cartas_max or 9) > 0 then c.apuro = true; local j = A.pareja(e, op, E.jugadas(c)); if j then return j end end
  -- Cada carta cuesta unos ocho segundos: si beber sin más vale casi lo mismo, se bebe.
  local ahorra = op.ahorra or op.limite0 and 0.12 or A.ahorra -- buscando límite 0 convienen duelos largos: salen más cartas
  if ahorra > 0 and l[1] and l[1].tipo == 'carta' and l[1].valor < 0.999 and not op.perder then
    for _, j in ipairs(l) do if j.tipo == 'beber' and j.valor >= l[1].valor - ahorra then l = { j, table.unpack(l) }; break end end
  end
  -- Buscando ganar con el Beso vomitivo: se usa en cuanto se puede, si no es un disparate.
  if op.beso and not op.besoHecho then for _, j in ipairs(l) do if j.nombre == 'Beso vomitivo' and j.valor > l[1].valor * 0.9 then return j end end end
  return l[1]
end

--- Probabilidad de pasarse del límite al beber ese vaso, con lo que se ve en la mesa.
function A.revienta(e, vaso)
  local _, tr = A.por99(e)
  local function g(x) x = tonumber(x) or 0; return BASE[x] and x * tr or x end
  local quedan = {}; for _, d in ipairs(e.licores or {}) do quedan[#quedan + 1] = g(d.graduacion) end
  local visto
  for _, v in ipairs(e.vasos or {}) do if v.graduacion then
    local x = g(v.graduacion); if v.vaso == vaso then visto = x end
    for i, q in ipairs(quedan) do if q == x then table.remove(quedan, i); break end end end end
  local function pasa(x) return e.yo.ebriedad + x >= e.yo.limite and 1 or 0 end
  if visto then return pasa(visto) end
  if #quedan == 0 then return 0 end
  local n = 0; for _, q in ipairs(quedan) do n = n + pasa(q) end
  return n / #quedan
end
--- Idea de ENJERUNIEH: antes de perder se vuelve a cargar la ronda, y no se gasta la vela. Buscando límite 0 en la historia, quedarse
--- sin velas devuelve el límite al principio. Si en esta ronda ya se bajó el límite y quedan velas, compensa perder: lo bajado se queda.
function A.salvaVela(e, op, j)
  if not op.limite0 or (e.nivel or 5) >= 5 or j.tipo ~= 'beber' or A.revienta(e, j.vaso) <= 0.34 then return false end
  -- Con límite 0 ya está: beber da el final de AUTOCONTAMINACIÓN; recargar lo cortaría.
  if e.yo.limite <= 0 then return false end
  return (e.velas or 3) <= 0 or (op.inicio or e.yo.limite) - e.yo.limite <= 0
end

--- El mejor vaso que no sea `menos`.
function A.otroVaso(e, op, menos)
  local c = cuenta(e, e.truco_de_femme.activos, op)
  for _, j in ipairs(E.jugadas(c)) do if j.tipo == 'beber' and j.vaso ~= menos then return j end end
  for _, v in ipairs(e.vasos or {}) do if v.vaso ~= menos then return { tipo = 'beber', vaso = v.vaso, que = 'beber vaso ' .. v.vaso, valor = 0 } end end
end

--- Deja `paso` como sitio al que volver si una acción falla, hasta cuatro veces seguidas sin que cambie el turno.
local function rescata(paso)
  local fallos, donde = 0, nil
  M.rescate = function(no)
    local e = J.estado(); local aqui = tostring(e.turno) .. '/' .. tostring(e.espera)
    if aqui ~= donde then fallos, donde = 0, aqui end
    fallos = fallos + 1
    if fallos > 4 or A.para then return nil end
    M.nota('Miro otra vez: ' .. no); return paso
  end
end
local function hace(f, ...) local l = f(...); M.mete(table.unpack(l)) end

--- op: turnos (cuántos), rebasar (10 para buscar la puerta), alSeguir(estado) se llama al empezar cada turno.
function A.juega(op)
  op.turnos = op.turnos or 1
  E.W['Beso vomitivo'] = op.beso and 2.5 or E.W['Rompevasos']
  E.W.Astatequila = op.logros and 3 or 0
  A.para = false
  local hechos, ultimoTurno, quieto, repetidas, finDe, elegido = 0, nil, 0, 0, false, nil
  local paso
  paso = function()
    if A.para then M.nota('Paro aquí, como pediste.'); return end
    local e = J.estado()
    local q = e.espera
    if not q then
      quieto = quieto + 1
      -- A veces el juego se queda parado al barajar. Volver a cargar la ronda lo arregla sin cerrarlo; como mucho tres veces.
      -- Con la ronda ya decidida no: la escena del final puede ser larga y recargar borraría la victoria.
      local decidida = e.femme and e.yo and (e.femme.ebriedad >= (e.femme.limite or 0) or e.yo.ebriedad >= (e.yo.limite or 0)) or finDe
      if decidida then finDe = true; if quieto > 12 then M.nota('La ronda ha terminado, pero la escena no avanza.'); return end; M.mete(M.hasta(20000), paso); return end
      if quieto == 2 and (A.recargas or 0) < 3 then A.recargas = (A.recargas or 0) + 1; ultimoTurno = nil
        if A.alAtasco then pcall(A.alAtasco) end
        M.nota('El juego se quedó parado: vuelvo a cargar la ronda desde el principio.'); hace(M.recarga); M.mete(paso); return end
      if quieto > 2 then M.nota('El juego no pide nada: puede haberse quedado parado.'); return end
      M.mete(M.hasta(20000), paso); return
    end
    quieto = 0
    if q == 'botellas' or q == 'truco' then
      if q == 'botellas' and e.turno ~= ultimoTurno then
        if ultimoTurno then hechos = hechos + 1 end
        if hechos >= op.turnos then return end
        ultimoTurno = e.turno; repetidas = 0; elegido = nil
        if e.turno == 0 then op.besoHecho = nil; op.inicio = e.yo.limite end
        M.nota(string.format('— Turno %d: yo %d/%d, Femme %d/%d, %d monedas.', e.turno + 1, e.yo.ebriedad, e.yo.limite, e.femme.ebriedad, e.femme.limite, e.monedas))
        if M.velocidad ~= 1 then M.ritmo() end
        if op.alSeguir then op.alSeguir(e) end
        if M.diario then M.diario({ turno = e, fps = M.fps() }) end
      end
      local cambia, v, m = A[q](e, op)
      if M.diario then M.diario({ [q] = q == 'truco' and e.propone or e.licores, cuesta = e.cambiar_cuesta, cambia = cambia }) end
      if q == 'truco' then
        local n = {}; for i, t in ipairs(e.propone) do n[i] = t.nombre end
        M.nota((cambia and 'Pago por otro truco en vez de ' or 'Acepto el truco ') .. table.concat(n, ' y ') .. string.format(' (%.2f; otro %.2f).', v, m))
      else
        local n = {}; for i, d in ipairs(e.licores) do n[i] = d.graduacion end
        M.nota((cambia and 'Cambio las botellas ' or 'Juego con ') .. table.concat(n, ', ') .. string.format(' (%.2f; media %.2f).', v, m))
      end
      hace(M.seguir, cambia); M.mete(paso)
    elseif q == 'carta' or q == 'vaso' then
      local j = A.jugada(e, op)
      if not j then M.nota('No sé qué jugar aquí.'); return end
      if A.salvaVela(e, op, j) then
        M.nota('Voy a pasarme del límite: vuelvo a cargar la ronda para no gastar la vela.'); ultimoTurno = nil; repetidas = 0
        hace(M.recarga); M.mete(paso); return end
      -- Con Dos manos a medias (el juego se reinició o la carta la usó quien juega), el primer vaso ya está elegido y repetirlo no hace nada:
      -- se toma el siguiente mejor. Si aun así no avanza, se para en vez de insistir sin fin.
      if q == 'vaso' and j.tipo == 'beber' then
        if repetidas > 7 then M.nota('No consigo elegir los vasos: paro aquí.'); return end
        if elegido == j.vaso then j = A.otroVaso(e, op, elegido) or j end
        elegido = j.vaso
      end
      M.nota(string.format('%s (%.2f).', j.que, j.valor))
      if j.tipo == 'beber' and M.diario then M.diario({ bebo = j.vaso, vasos = e.vasos }) end
      if j.tipo == 'beber' then if q == 'vaso' then hace(M.elige_vaso, j.vaso) else hace(M.bebe, j.vaso) end
        M.mete(function() local n = J.estado(); if n.espera == 'vaso' and n.turno == e.turno and n.yo.ebriedad == e.yo.ebriedad then repetidas = repetidas + 1; end end)
      else
        local cara; if j.nombre == 'Paraíso e Infierno' then
          for _, x in ipairs(e.mano) do if x.nombre == j.nombre and (tonumber(x.nivel) or 1) >= 2 then cara = j.cara or 'agua' end end end
        if j.nombre == 'Bendición del diablo' then
          local n = 1; for _, x in ipairs(e.mano) do if x.nombre == j.nombre then n = math.min(4, tonumber(x.nivel) or 1) end end
          A.bendice(e, op, j.vaso, E.MULTIPLICA[n])
        elseif j.nombre == 'Paraíso e Infierno' and op.bend then op.bend[j.vaso] = nil end
        if M.diario then M.diario({ carta = j.nombre, vaso = j.vaso, vasos = e.vasos }) end
        hace(M.usa, j.nombre, j.vaso, cara)
        A.apunta(e, op, j.nombre)
        if j.nombre == 'Beso vomitivo' then op.besoHecho = true end
        if j.nombre == 'Dopaje' then for _, x in ipairs(e.mano) do if x.nombre == 'Dopaje' then op.dopado = { turno = e.turno, nivel = tonumber(x.nivel) or 1 } end end end
        -- Una carta gastada tiene que cambiar algo; si no, se para antes de repetir sin fin.
        local antes = #e.mano
        for _, x in ipairs(j.vasos or {}) do M.mete(function() if J.espera() == 'vaso' then hace(M.elige_vaso, x) end end) end
        M.mete(function() if J.espera() == 'carta' and #J.estado().mano >= antes then repetidas = repetidas + 1 end; if repetidas > 2 then error({ no = 'La carta ' .. j.nombre .. ' no hace efecto.' }) end end)
      end
      M.mete(paso)
    elseif q == 'descartar' then
      if e.sobran then A.cabe = #e.mano - e.sobran end
      local l = A.sobran(e.mano, e.sobran or 1, op)
      M.nota('Descarto ' .. table.concat(l, ' y ') .. '.')
      hace(M.descarta, l); M.mete(paso)
    else M.nota('Dejo de jugar solo: el juego espera ' .. q .. '.'); return end -- ventana, opciones o bar: la ronda ha acabado y lo que sigue lo decide quien juega
  end
  return { function() if not M.rescate then rescata(paso) end; M.mete(paso) end }
end

-- ---- la partida entera, bar incluido ------------------------------------------------------------
-- Cuánto interesa cada alma: lo que sube el límite o abre la historia, antes; luego las que dan o mejoran cartas buenas.
local ALMAS = { { 'dorada', 100 }, { 'plateada', 100 }, { 'maldita', 99 }, { 'lujuria', 90 }, { 'avaricia', 80 }, { 'soberbia', 75 }, { 'ira', 70 }, { 'pereza', 65 },
  { 'alguien', 60 }, { 'ebria', 50 }, { 'bendecida', 30 }, { 'rechazo', 30 }, { 'gula', 20 }, { 'avaro', 15 }, { 'envidia', 10 } }
function A.interes(alma, monedas, cuesta)
  for _, x in ipairs({ 'compasiva', 'esperanzada', 'devota', 'justa', 'prudente', 'valiente', 'disciplinada' }) do if alma:find(x) then return A.sinLimite and not (A.limite == 4 or A.limite == 7 or A.historia and (A.limite or 0) % 3 == 1) and 0 or 95 end end -- +5: de 4 o 7 a un múltiplo de 3
  if A.sinLimite then
    -- La bendecida deja usar el Enfriamiento con 0 de ebriedad: saca del atasco de los límites 1, 2, 4 y 5. «Alguien» lo mejora, y entonces baja menos.
    if alma:find('bendecida') then return (A.limite or 15) <= 6 and 98 or 0 end
    if alma:find('maldita') or alma:find('ebria') or alma:find('alguien') then return 0 end
  end
  for _, x in ipairs(ALMAS) do if alma:find(x[1]) then
    -- Las de poco interés, solo si sobran monedas para cambiar botellas y trucos en la ronda.
    if x[2] < 60 and monedas - cuesta < 200 or x[2] <= 20 and monedas - cuesta < 500 then return 0 end
    return x[2]
  end end
  return 50
end
--- El alma que toca comprar de las que se ven; nil si ninguna.
function A.compra(e, vistas)
  local mejor, que = 0, nil
  for _, o in ipairs(e.objetos or {}) do if o.alma and not o.usado and not vistas[o.id .. o.alma] and (o.cuesta or 0) <= (e.monedas or 0) then
    local v = A.interes(o.alma, e.monedas, o.cuesta or 0); if v > mejor then mejor, que = v, o end end end
  -- El alma del fondo (objeto 9) se deja para el final si hay dinero para todas: desde allí cuesta volver a las otras.
  if que and que.id == 9 then
    local suma, otra = que.cuesta or 0, nil
    for _, o in ipairs(e.objetos) do if o.alma and o ~= que and not vistas[o.id .. o.alma] and A.interes(o.alma, e.monedas, o.cuesta or 0) > 0 then suma = suma + (o.cuesta or 0); otra = otra or o end end
    if otra and suma <= (e.monedas or 0) then return otra end
  end
  return que
end

--- op: rondas (cuántas), rebasar, elige (texto de la opción que hay que preferir). Se para si el juego pregunta algo que no conoce.
function A.partida(op)
  if (tonumber(op.perder) or 0) <= 0 then op.perder = nil end -- en Lua el 0 cuenta como un sí
  A.para = false
  local hechas, enRonda, vistas, quieto, conocidos = 0, false, A.vistas or {}, 0, A.conocidos or {}
  local ultima, repes, pide = nil, 0, nil
  A.conocidos, A.vistas = conocidos, vistas
  A.sinLimite = op.limite0 -- buscando quedarse con límite 0 no se compra nada que lo suba
  local paso
  paso = function()
    if A.para then M.nota('Paro aquí, como pediste.'); return end
    local e = J.estado(); local q = e.espera
    A.limite = e.yo and e.yo.limite; A.historia = (e.nivel or 5) < 5
    if not q then
      quieto = quieto + 1; if quieto > 4 then M.nota('El juego no pide nada: puede haberse quedado parado.'); return end
      M.mete(M.hasta(20000), paso); return
    end
    quieto = 0
    if q == 'botellas' or q == 'truco' or q == 'carta' or q == 'vaso' or q == 'descartar' then
      if q == 'vaso' and not e.turno then
        hace(M.bebe, 1); M.mete(paso); return
      end
      enRonda = true; vistas = {}; A.vistas = vistas
      local l = A.juega({ turnos = 999, rebasar = op.rebasar, perder = op.perder, beso = op.beso, vaso99 = op.vaso99, cero = op.cero, parejas = op.parejas, logros = op.logros, limite0 = op.limite0, alSeguir = op.alSeguir }); l[#l + 1] = paso; M.mete(table.unpack(l)); return
    end
    if q == 'ventana' then
      local b, cerrar
      for _, t in ipairs(e.botones) do if t == 'OK' then b = t elseif t == 'Volver' or t == 'Cerrar' then cerrar = t end end
      -- Tablón de notas: cada una se lee una vez y luego se cierra.
      if not b then for _, t in ipairs(e.botones) do if t ~= cerrar and t ~= '＜' and t ~= '＞' and not conocidos['nota ' .. t] then b = t; conocidos['nota ' .. t] = true; break end end end
      b = b or cerrar
      if not b then M.nota('Hay una ventana sin botones que sirvan.'); return end
      local firma = tostring(e.ventana) .. table.concat(e.textos or {}, '|')
      if firma == ultima then repes = repes + 1 else ultima, repes = firma, 0 end
      -- Con la ventana del juego minimizada, algunas ventanas no acaban de aparecer y no atienden al botón: se confirman por dentro.
      if repes == 2 and b == 'OK' and M.confirma(e.ventana) then ultima, repes = nil, 0; M.mete(M.hasta(8000), paso); return end
      if repes > 3 then M.nota('La misma ventana sale una y otra vez: me paro.'); return end
      if M.diario and repes == 0 then M.diario({ ventana = e.textos, cual = e.ventana }) end
      hace(M.elige, b); M.mete(paso); return
    end
    if q == 'opciones' and M.velocidad > 1 and M.pideOmitir and M.pideOmitir() then hace(M.elige, 'SÍ'); M.mete(paso); return end
    ultima, repes = nil, 0 -- otra alma igual abre una ventana idéntica: no es la misma repetida
    if q == 'opciones' then
      -- Primero lo que haya dicho quien juega; si no, lo que sigue la partida sin llevar a un final.
      local b, gana = nil, 0
      for _, t in ipairs(e.botones) do local v = 0
        for _, x in ipairs(type(op.elige) == 'table' and op.elige or { op.elige }) do if t == x then v = 2 end end
        if v == 0 and (t:find('^Quiero seguir') or t:find('^Quiero brindar') or t == 'Para abrirlo.' or t == 'Desafiar a Femme' or t == 'Desafiar la siguiente ronda' or t == 'Ya está todo listo' or t == 'Volver al bar') then v = 1 end
        if v > gana then b, gana = t, v end
      end
      if M.diario then M.diario({ opciones = e.botones }) end
      if not b then M.nota('El juego pregunta: ' .. table.concat(e.botones, ' / ')); return end
      hace(M.elige, b); M.mete(paso); return
    end
    if q == 'alma' then hace(M.alma, true); M.mete(paso); return end
    if q == 'resultado' then enRonda = false; repes = repes + 1; if repes > 4 then M.nota('No consigo salir de la pantalla de resultado.'); return end; M.nota('=== Pantalla de resultado: sigo la partida.'); hace(M.sigue, repes > 2); M.mete(paso); return end
    if q ~= 'bar' then M.nota('Dejo de jugar solo: el juego espera ' .. q .. '.'); return end
    if enRonda then
      enRonda = false; hechas = hechas + 1; A.recargas = 0
      M.nota(string.format('=== Fin de la ronda. Femme %d/%d, %d monedas, %d velas.', e.femme.ebriedad, e.femme.limite, e.monedas, e.velas))
      if M.diario then M.diario({ bar = e }) end
      if op.alSeguir then op.alSeguir(e) end
    end
    -- Si al ir a por un alma salió otra cosa (al subir de nivel hay una ventana) y no se pagó, no se da por vista: se vuelve a por ella, una vez.
    if pide and pide.monedas == e.monedas and M.fallo ~= pide.id and not vistas['otra' .. pide.clave] then vistas['otra' .. pide.clave] = true; vistas[pide.clave] = nil end
    pide = nil
    local o = A.compra(e, vistas)
    if o then vistas[o.id .. o.alma] = true; pide = { id = o.id, clave = o.id .. o.alma, monedas = e.monedas }; M.nota('Voy a por ' .. o.alma .. '.'); hace(M.ve, o.id, true)
      -- A veces la tecla no entra a la primera: si el alma sigue ahí sin haber preguntado nada, otra vez.
      M.mete(function() if M.usado and J.espera() == 'bar' and J.estado().monedas == e.monedas then hace(M.ve, o.id, true) end end, paso); return end
    -- Lo demás del bar (notas, cuadros), una vez cada cosa y sin insistir. La puerta de Femme (2) solo sirve cuando ella espera dentro.
    local habla, vuelve
    for _, x in ipairs(e.objetos) do
      if x.accion == 'Hablar' then habla = x.id elseif x.accion == '¿Dónde está Femme?' then habla = 2 -- espera en su cuarto: se llama a la puerta
      elseif x.accion == 'Volver a la barra' then vuelve = x.id
      elseif not x.alma and not x.usado and (x.conejo and not vistas[x.id] or not x.conejo and not conocidos[x.id]) and op.explora ~= false and x.id ~= 2 then conocidos[x.id] = true; vistas[x.id] = true; M.nota(x.conejo and 'Veo un conejo: me acerco.' or 'Miro el objeto ' .. x.id .. '.'); hace(M.ve, x.id, 12); M.mete(paso); return end
    end
    if hechas >= (op.rondas or 1) then return end
    if not (habla or vuelve) then M.nota('No veo cómo seguir desde aquí.'); return end
    hace(M.ve, habla or vuelve); M.mete(paso)
  end
  return { function() rescata(paso); M.mete(paso) end }
end
--- Lo que haría el mod ahora mismo, para quien decide cada paso. Los valores son probabilidades de ganar calculadas, no exactas.
function A.consejo(e, op)
  op = op or {}
  local function r(x) return math.floor(x * 1000 + 0.5) / 1000 end
  if e.espera == 'botellas' then local c, v, m = A.botellas(e, op); return { cambiar = c, estas = r(v), otras = r(m) }
  elseif e.espera == 'truco' then local c, v, m = A.truco(e, op); return { cambiar = c, este = r(v), otro = r(m) }
  elseif e.espera == 'carta' or e.espera == 'vaso' then
    local una = A.jugada(e, op); if not una then return nil end
    local c = cuenta(e, e.truco_de_femme.activos, op); if e.espera == 'vaso' then c.mano = {} end
    local l = {}; for i, j in ipairs(E.jugadas(c)) do if i <= 4 then l[i] = { que = j.que, gana = r(j.valor) } end end
    return { haria = una.que, jugadas = l }
  elseif e.espera == 'descartar' and e.sobran then return { descartar = A.sobran(e.mano, e.sobran) }
  elseif e.espera == 'bar' then local o = A.compra(e, A.vistas or {}); return o and { alma = o.alma, id = o.id } or nil end
end
return A
