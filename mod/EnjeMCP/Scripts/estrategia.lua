-- La mejor jugada de un turno, comparando todas las posibles. Solo usa lo que el jugador ve.
-- Supuestos: Femme bebe al azar uno de los vasos que quedan; las monedas son al 50 %.
local E = {}
-- justa y sigue: buscando pasarla de sobra, lo que vale ganar por poco y lo que se confía en seguir.
-- limite: lo que se descuenta por cada punto de límite que quita Enfriamiento para el resto de la partida.
E.P = { justa = 0.5, sigue = 0.8, limite = 0.02 }
local CARTA_DE = { Lucifabsinthe = 'Paraíso e Infierno', Belphemead = 'Campana del delirio', Asmoretto = 'Beso vomitivo', Satavodka = 'Rompevasos',
  Mamontreau = 'Bendición del diablo', Leviavit = 'Shot de reinicio', Beelzebourbon = 'Dopaje', Astatequila = 'Astatequila' }
local EXITO_CAMPANA, MULTIPLICA = { 0.5, 0.7, 0.9, 1 }, { 2, 3, 4, 5 }
E.MULTIPLICA = MULTIPLICA
-- Por nivel: que el Chequeo enseñe otro vaso, que Dos manos quede en la mitad y los Chequeos que da el Rompevasos.
local OTRO_VASO, MITAD, REGALA = { 0, 0.3, 0.6, 0.9 }, { 0, 0.1, 0.25, 0.5 }, { 0, 0.5, 1, 2 }

--- Lo aprendido jugando miles de rondas simuladas (pruebas/aprende.py): logit de la probabilidad de ganar al empezar un turno.
E.W = { base = -1.43762, lm = 1.34238, lf = -0.92447, m = 0.053, f = -0.02191, monedas = 0.00035, q1 = 0.53137, q2 = 0.46716, q3 = 0.21475, d1 = 0.26013, d2 = 0, Rompevasos = 0.37039, ['Paraíso e Infierno'] = 0.50114, ['Campana del delirio'] = 0.1271, ['Bendición del diablo'] = 0.12346, roba = 0.29681, ['Beso vomitivo'] = 0.37039, Dopaje = 0.45, higado = 0.25 }
--- Lo que valen las cartas que se guardan, en la misma escala.
function E.mano(l)
  local W, q, d, h, beso = E.W, 0, 0, 0, false
  for _, x in ipairs(l) do
    if x.nombre == 'Chequeo' then q = q + 1; h = h + (q == 1 and W.q1 or q == 2 and W.q2 or W.q3)
    elseif x.nombre == 'Dos manos' then d = d + 1; h = h + (d == 1 and W.d1 or W.d2)
    elseif x.nombre == 'Beso vomitivo' then if not beso then beso = true; h = h + (W[x.nombre] or 0) end -- más de uno no sirve
    else h = h + (W[x.nombre] or 0) end
  end
  return h
end

--- c.rebasar: cuánto hay que pasarla de su límite para que cuente del todo (10 abre su cuarto).
--- c.juicio: con el truco Juicio final, pasarse sin llegar a 10 la devuelve a su límite menos 6.
--- c.perder: se busca perder pasándose de sobra (los finales y las almas malditas piden derrotas).
function E.valor(yo, femme, c, h)
  if c.perder then
    if yo >= c.limite then return yo >= c.limite + c.perder and 1 or 0.3 end
    if femme >= c.tope then return 0 end
    return 0.05 + 0.6 * math.max(0, yo) / c.limite
  end
  if yo >= c.limite then return 0 end
  local r = c.rebasar or 0
  if femme >= c.tope then
    if c.juicio and femme < c.tope + 10 then femme = c.tope - 6 else return femme >= c.tope + r and 1 or E.P.justa end
  end
  local margen = c.limite - yo
  local W, falta = E.W, c.tope - femme
  local z = W.base + W.lm * math.log(margen / 12) + W.lf * math.log(falta / 77) + W.m * (margen - 12) + W.f * (falta - 77) + W.monedas * ((c.monedas or 300) - 300) + (h or 0)
  return (r > 0 and E.P.sigue or 1) / (1 + math.exp(-z))
end

--- El camino del Beso vomitivo: hay que llegar a 4 o menos del límite con la carta en la mano, usarla y ganar después.
--- Tablas [yo][femme] con un turno simplificado: se elige beber 1 o 5 y se acierta tres de cada cuatro veces.
--- antes = con la carta sin usar; tras = ya usada en esta ronda.
local tablas = {}
function E.tablas_beso(L, T)
  local k = L .. '/' .. T; if tablas[k] then return tablas[k] end
  local tras, antes = {}, {}
  -- Repartos: { lo que bebo, lo que bebe ella } con el vaso elegido y con uno cualquiera.
  local function turno(f, y, x)
    local quiero = math.max(0.5 * (f(y + 1, x + 5)) + 0.5 * f(y + 1, x + 3), 0.5 * (0.5 * f(y + 5, x + 5) + 0.5 * f(y + 5, x + 1)) + 0.5 * f(y + 5, x + 1), 0.5 * f(y + 5, x + 5) + 0.5 * f(y + 5, x + 1))
    local cae = 0.5 * f(y + 5, x + 3) + 0.5 * f(y + 1, x + 4)
    return 0.75 * quiero + 0.25 * cae
  end
  local function t(y, x) if y >= L then return 0 elseif x >= T then return 1 end; return tras[math.max(0, y)][math.max(0, x)] end
  local function a(y, x) if y >= L then return 0 elseif x >= T then return 0.25 end; return antes[math.max(0, y)][math.max(0, x)] end
  for y = L - 1, 0, -1 do tras[y], antes[y] = {}, {}
    for x = T - 1, 0, -1 do
      tras[y][x] = turno(t, y, x)
      local v = turno(a, y, x)
      if L - y <= 4 then v = math.max(v, 0.5 * t(y, x + 10) + 0.5 * t(y, x + 6)) end
      antes[y][x] = v
    end
  end
  tablas[k] = { antes = antes, tras = tras }
  return tablas[k]
end
--- fase: 'antes' (Beso en la mano) o 'tras' (ya usado). La mano cuenta algo menos que de costumbre.
function E.valor_beso(yo, femme, c, h, fase)
  if yo >= c.limite then return 0 end
  if femme >= c.tope then
    if c.juicio and femme < c.tope + 10 then femme = c.tope - 6 else return fase == 'tras' and 1 or 0.25 end
  end
  local v = E.tablas_beso(c.limite, c.tope)[fase][math.floor(yo)][math.floor(femme)]
  v = math.min(0.995, math.max(0.005, v))
  return 1 / (1 + math.exp(-(math.log(v / (1 - v)) + 0.4 * ((h or 0) - 1.5))))
end

local function permutaciones(l)
  if #l == 0 then return { {} } end
  local r = {}
  for i = 1, #l do
    local resto = {}; for j = 1, #l do if j ~= i then resto[#resto + 1] = l[j] end end
    for _, p in ipairs(permutaciones(resto)) do table.insert(p, 1, l[i]); r[#r + 1] = p end
  end
  return r
end
local function clave(v) return table.concat(v, ',') end
--- Junta mundos iguales; lista de { p = probabilidad, v = graduación de cada vaso }, en orden fijo.
local function junta(l)
  local m, orden = {}, {}
  for _, x in ipairs(l) do local k = clave(x.v); if m[k] then m[k].p = m[k].p + x.p else m[k] = { p = x.p, v = x.v }; orden[#orden + 1] = k end end
  table.sort(orden)
  local r = {}; for i, k in ipairs(orden) do r[i] = m[k] end
  return r
end

--- por[i]: por cuánto multiplicó la Bendición el vaso i, para no tomar un 1 que pasó a 5 por el 5 del reparto.
function E.mundos(licores, vasos, cambiados, por)
  por = por or {}
  local function sube(x, i) return por[i] and x > 0 and math.min(99, x * por[i]) or x end
  local hay = {}; if not cambiados then for _, g in ipairs(licores) do hay[g] = true end end
  local l = {}
  for _, p in ipairs(permutaciones(licores)) do
    local va = true
    -- Un vaso cambiado por una carta pudo ser cualquiera del reparto: no descarta nada, pero ahora vale lo que se ve.
    for i, x in pairs(vasos) do if por[i] and not cambiados then if sube(p[i], i) ~= x then va = false end elseif hay[x] and p[i] ~= x then va = false end end
    if va then local v = {}; for i = 1, #p do v[i] = vasos[i] or sube(p[i], i) end; l[#l + 1] = { p = 1, v = v } end
  end
  -- Lo que se ve no cabe en el reparto: una carta cambió algún vaso por otro igual a los que ya había.
  if #l == 0 then return not cambiados and E.mundos(licores, vasos, true, por) or nil end
  for _, m in ipairs(l) do m.p = 1 / #l end
  return junta(l)
end

--- c: yo, limite, femme, tope, licores (graduaciones), nombres, vasos ({[i]=graduación a la vista}), mano ({nombre,nivel,se_puede}),
--- edicto (Femme baja lo que se bebe), cartas_max (cuántas se pueden pagar).
-- Con qué seguridad se para la moneda en el lado buscado, según el nivel de la carta (gira más despacio al subir).
-- Visto en el juego: cinco de cinco buscadas salieron; se cuenta algo menos por prudencia.
E.MONEDA = { 0, 0.8, 0.8, 0.8 }
--- Devuelve las jugadas ordenadas: { valor, que, tipo, nombre, vaso, vasos }.
function E.jugadas(c)
  local N = #c.licores
  local inicial = E.mundos(c.licores, c.vasos or {}, nil, c.por)
  if not inicial then return {} end
  local W = E.W
  local mano = {}; for _, x in ipairs(c.mano or {}) do if x.se_puede then mano[#mano + 1] = x end end
  local lleno = #(c.mano or {}) >= (c.cabe or 7) - 1 and 0.25 or 1 -- con la mano llena, guardar cartas casi no vale nada
  local signo = c.edicto and -1 or 1
  local extra = c.extra or 0 -- Hígado del diablo (resta) y Mala borrachera (suma), por cada vaso que se bebe
  --- st: lo que cambia dentro del turno. dy, dl = ebriedad y límite que quita Enfriamiento; dop = nivel del Dopaje usado.
  local function V(y, f, h, fase, st)
    fase = fase or c.fase
    local k = c
    if st.dl ~= 0 then k = setmetatable({ limite = c.limite + st.dl }, { __index = c }) end
    y, f = math.max(0, y), math.max(0, f)
    local v = fase and E.valor_beso(y, f, k, h, fase) or E.valor(y, f, k, h)
    if st.dl ~= 0 then v = v * (1 + E.P.limite * st.dl) end -- el límite perdido no vuelve en toda la partida
    return v
  end
  local fuera = {}; for _, x in ipairs(c.mano or {}) do if not x.se_puede then fuera[#fuera + 1] = x end end
  local da = {}
  for i, g in ipairs(c.licores) do
    local carta = CARTA_DE[(c.nombres or {})[i] or '']; local d = da[g] or { 0, 0 }; da[g] = d
    d[1] = d[1] + (carta and W[carta] or 0) * lleno; d[2] = d[2] + 1
  end
  --- La carta que da el licor, la que se roba al beber y, tras el Dopaje, el hígado de cada vaso.
  local function premio(g, st) return (da[g] and da[g][1] / da[g][2] + W.roba or 0) + (st.dop or 0) * (W.higado or 0) end
  --- Lo que sube de verdad un vaso.
  local function mio(g) if extra == 0 or g <= 0 then return g end; return math.max(0, g + extra) end
  local function media(ms, f) local s = 0; for _, m in ipairs(ms) do s = s + m.p * f(m.v) end; return s end
  --- Con «Bendición de Femme», no beber algo más fuerte que ella quita 10 de límite.
  local function duelo(st, mio_, suyo) if not c.duelo or mio_ > suyo then return st end; return { dy = st.dy, dl = st.dl - 10, dop = st.dop } end
  --- Femme bebe al azar uno de los vasos que no están en `mios`. `rompe`: el vaso de `mios` no se bebe.
  local function uno(v, mios, y, mas, h, fase, st, rompe)
    local s, n, fuerte = 0, 0, -99
    if not rompe then for i in pairs(mios) do fuerte = math.max(fuerte, v[i]) end end
    for i = 1, N do if not mios[i] then s = s + V(y, c.femme + signo * (v[i] + (mas or 0)), h, fase, duelo(st, fuerte, v[i])); n = n + 1 end end
    return s / n
  end
  local function otros(v, i) local s = 0; for j = 1, N do if j ~= i then s = s + v[j] end end; return s end
  local memo = {}
  local busca
  local function todas(ms, ab, m, usadas, st)
    local op, M = {}, 0
    local yo = math.max(0, c.yo + st.dy)
    -- Lo que valdrá la mano que queda, contando también lo que ahora no se puede usar.
    local function queda(l) local t = { table.unpack(l) }; for _, x in ipairs(fuera) do t[#t + 1] = x end; return E.mano(t) * lleno end
    M = queda(m)
    for i = 1, N do
      op[#op + 1] = { tipo = 'beber', vaso = i, que = 'beber vaso ' .. i, valor = media(ms, function(v) return uno(v, { [i] = true }, yo + mio(v[i]), 0, M + premio(v[i], st), nil, st) end) }
    end
    if usadas >= (c.cartas_max or 99) then return op end
    -- Dopaje y Enfriamiento no dependen del orden: por dentro solo se prueban antes que las demás cartas.
    local st2 = st.tarde and st or { dy = st.dy, dl = st.dl, dop = st.dop, tarde = true }
    local vistos = {}
    for k, x in ipairs(m) do if not vistos[x.nombre] then
      vistos[x.nombre] = true
      local n, quedan = math.min(4, x.nivel or 1), {}
      for j, z in ipairs(m) do if j ~= k then quedan[#quedan + 1] = z end end
      local Q = queda(quedan)
      local function pon(vaso, val, vasos, que) op[#op + 1] = { tipo = 'carta', nombre = x.nombre, vaso = vaso, vasos = vasos, que = x.nombre .. que, valor = val } end
      if x.nombre == 'Chequeo' then
        --- Separa los mundos según lo que se vea en los vasos `l` y sigue buscando en cada uno.
        local function mira(l)
          local por, orden, s = {}, {}, 0
          for _, w in ipairs(ms) do local z = ''; for _, i in ipairs(l) do z = z .. w.v[i] .. ',' end; if not por[z] then por[z] = {}; orden[#orden + 1] = z end; table.insert(por[z], w) end
          local a2 = {}; for j in pairs(ab) do a2[j] = true end; for _, i in ipairs(l) do a2[i] = true end
          for _, z in ipairs(orden) do local t, r = 0, {}; for _, w in ipairs(por[z]) do t = t + w.p end; for _, w in ipairs(por[z]) do r[#r + 1] = { p = w.p / t, v = w.v } end; s = s + t * busca(r, a2, quedan, usadas + 1, st2) end
          return s
        end
        local q = usadas == 0 and OTRO_VASO[n] or 0 -- más adentro apenas cambia el resultado y tarda mucho más
        for i = 1, N do if not ab[i] then
          local mas, cuantos = 0, 0
          if q > 0 then for j = 1, N do if j ~= i and not ab[j] then mas = mas + mira({ i, j }); cuantos = cuantos + 1 end end end
          pon(i, cuantos > 0 and (1 - q) * mira({ i }) + q * mas / cuantos or mira({ i }), nil, ' en vaso ' .. i)
        end end
      elseif x.nombre == 'Paraíso e Infierno' or x.nombre == 'Bendición del diablo' then
        for i = 1, N do
          local function cambia(f) local l = {}; for _, w in ipairs(ms) do local v = { table.unpack(w.v) }; v[i] = f(v[i]); l[#l + 1] = { p = w.p, v = v } end; return junta(l) end
          if x.nombre == 'Paraíso e Infierno' then
            local a2 = {}; for j in pairs(ab) do a2[j] = true end; a2[i] = true
            local agua, fuerte = busca(cambia(function() return -3 end), a2, quedan, usadas + 1, st2), busca(cambia(function() return 9 end), a2, quedan, usadas + 1, st2)
            local q = E.MONEDA[n]
            pon(i, q * math.max(agua, fuerte) + (1 - q) * (agua + fuerte) / 2, nil, ' en vaso ' .. i)
            op[#op].cara = agua > fuerte and 'agua' or 'fuerte'
          else pon(i, busca(cambia(function(z) return math.min(99, z * MULTIPLICA[n]) end), ab, quedan, usadas + 1, st2), nil, ' en vaso ' .. i) end
        end
      elseif x.nombre == 'Dopaje' and not st.dop and not st.tarde then
        pon(nil, busca(ms, ab, quedan, usadas + 1, { dy = st.dy, dl = st.dl, dop = n }), nil, '')
      elseif x.nombre == 'Enfriamiento' and (n >= 3 and yo >= 8 or c.apuro) and not st.tarde then
        pon(nil, busca(ms, ab, quedan, usadas + 1, { dy = math.max(-yo, st.dy - (n == 4 and 10 or 8)), dl = st.dl - math.max(1, 4 - n), dop = st.dop }), nil, '')
      elseif x.nombre == 'Dos manos' and N > 2 then
        local q = MITAD[n]
        for a = 1, N - 1 do for b = a + 1, N do
          pon(nil, media(ms, function(v) local s = mio(v[a]) + mio(v[b]); local h = Q + premio(v[a], st) + premio(v[b], st); local los = { [a] = true, [b] = true }
            local r = uno(v, los, yo + s, 0, h, nil, st)
            if q > 0 and s > 0 then r = (1 - q) * r + q * uno(v, los, yo + math.floor(s / 2), 0, h, nil, st) end
            return r end), { a, b }, ' con vasos ' .. a .. ' y ' .. b)
        end end
      elseif x.nombre == 'Campana del delirio' then
        for i = 1, N do local q = EXITO_CAMPANA[n]
          pon(nil, media(ms, function(v) local y = yo + mio(v[i]); local h = Q + premio(v[i], st)
            -- Con más de tres vasos no bebe todos los que quedan, sino dos.
            local st = st; if c.duelo then local x = -99; for j = 1, N do if j ~= i then x = math.max(x, v[j]) end end; st = duelo(st, v[i], x) end
            local dos = N <= 3 and V(y, c.femme + signo * otros(v, i), h, nil, st) or V(y, c.femme + signo * 2 * otros(v, i) / (N - 1), h, nil, st)
            return q * dos + (1 - q) * uno(v, { [i] = true }, y, 0, h, nil, st) end), { i }, ' y beber vaso ' .. i)
        end
      elseif x.nombre == 'Rompevasos' then
        for i = 1, N do pon(i, media(ms, function(v) return uno(v, { [i] = true }, yo, 0, Q + REGALA[n] * (W.q2 or 0), nil, st, true) end), nil, ' en vaso ' .. i) end
      elseif x.nombre == 'Beso vomitivo' then
        for i = 1, N do pon(nil, media(ms, function(v) return uno(v, { [i] = true }, yo, v[i], c.fase and 1.2 or (n - 1) * (W.q2 or 0), c.fase and 'tras', st) end), { i }, ' y beber vaso ' .. i) end
      end
    end end
    return op
  end
  busca = function(ms, ab, m, usadas, st)
    local t = { st.dy, st.dl, st.dop or 0, st.tarde and 1 or 0 }
    for _, w in ipairs(ms) do t[#t + 1] = string.format('%.6f:%s', w.p, clave(w.v)) end
    for i = 1, N do t[#t + 1] = ab[i] and '1' or '0' end
    for _, x in ipairs(m) do t[#t + 1] = x.nombre end
    local k = table.concat(t, '|')
    if not memo[k] then local b = -1; for _, o in ipairs(todas(ms, ab, m, usadas, st)) do if o.valor > b then b = o.valor end end; memo[k] = b end
    return memo[k]
  end
  local ab = {}; for i in pairs(c.vasos or {}) do ab[i] = true end
  local l = todas(inicial, ab, mano, 0, { dy = 0, dl = 0, dop = c.dop })
  for i, o in ipairs(l) do o.orden = i end
  table.sort(l, function(a, b) if math.abs(a.valor - b.valor) > 1e-9 then return a.valor > b.valor end; return a.orden < b.orden end)
  return l
end

--- Lo que se espera de un reparto cualquiera, para saber si compensa cambiar de botellas o de truco.
function E.media(c, alta, baja)
  alta, baja = alta or 5, baja or 1
  local p, s = 0.55, 0
  for bajas, w in pairs({ [0] = 0.091125, [1] = 0.334125, [2] = 0.408375, [3] = 0.166375 }) do
    local g = {}; for i = 1, 3 do g[i] = i <= bajas and baja or alta end
    local z = {}; for k, v in pairs(c) do z[k] = v end
    z.licores, z.nombres, z.vasos = g, nil, nil
    s = s + w * E.jugadas(z)[1].valor
  end
  return s, p
end
return E
