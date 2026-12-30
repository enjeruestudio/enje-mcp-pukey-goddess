-- Rondas simuladas para comparar estrategias. Las probabilidades salen de lo visto jugando: son aproximadas.
local A, E = require('jugador'), require('estrategia')
local azar = math.random
local function elige(t) local s = 0; for _, x in ipairs(t) do s = s + x[2] end; local r = azar() * s; for _, x in ipairs(t) do r = r - x[2]; if r <= 0 then return x[1] end end; return t[#t][1] end
local ROBA = { { 'Chequeo', 48 }, { 'Dos manos', 22 }, { 'Enfriamiento', 20 }, { 'Paraíso e Infierno', 5 }, { 'Campana del delirio', 5 } }
local PRIMERO = { ['Chequeo'] = 1, ['Dos manos'] = 2, ['Enfriamiento'] = 2, ['Paraíso e Infierno'] = 2, ['Campana del delirio'] = 10, ['Rompevasos'] = 2, ['Bendición del diablo'] = 10, ['Shot de reinicio'] = 2, ['Dopaje'] = 1 }
local QUITA = { 3, 2, 1, 1 }
local PIDE = { ['Chequeo'] = 1, ['Dos manos'] = 2, ['Enfriamiento'] = 2, ['Paraíso e Infierno'] = 2, ['Campana del delirio'] = 10, ['Rompevasos'] = 2, ['Bendición del diablo'] = 10, ['Shot de reinicio'] = 99, ['Dopaje'] = 1, ['Beso vomitivo'] = 99 }
local BAJAS = { { 'Hellmouth', 58 }, { 'Lucifabsinthe', 32 }, { 'Belphemead', 10 } }
local ALTAS = { { 'Helltequila', 44 }, { 'Satavodka', 19 }, { 'Mamontreau', 21 }, { 'Leviavit', 5 }, { 'Beelzebourbon', 11 } }
local DA = { Lucifabsinthe = 'Paraíso e Infierno', Belphemead = 'Campana del delirio', Satavodka = 'Rompevasos', Mamontreau = 'Bendición del diablo', Leviavit = 'Shot de reinicio', Beelzebourbon = 'Dopaje', Asmoretto = 'Beso vomitivo' }
-- Lo que ha propuesto Femme en 150 trucos leídos del juego: solos o en parejas fijas, y lo que cuesta cambiarlos.
local VALE = { ['Doble'] = 100, ['Triple'] = 100, ['Muerte súbita'] = 100, ['Truco caótico'] = 100, ['Juicio final'] = 300, ['Bendición de Femme'] = 300 }
local function precio(p) local s = 0; for _, t in ipairs(p) do s = s + (VALE[t.nombre] or 200) end; return #p > 1 and math.floor(s * 0.7 + 0.5) or s end
local TRUCOS = { { 'Impuesto al truco', 11 }, { 'Restricción', 11 }, { 'Muerte súbita', 7 }, { 'Juicio final', 7 }, { 'Armagedón', 7 }, { 'Edicto del diablo', 7 }, { 'Juicio final+Impuesto al truco', 7 }, { 'Triple', 7 }, { 'Edicto del diablo+Armagedón', 6 }, { 'Truco caótico', 5 }, { 'Triple+Restricción', 5 }, { 'Juicio final+Niebla mental', 5 }, { 'Edicto del diablo+Triple', 4 }, { 'Juicio final+Restricción', 4 }, { 'Impuesto al truco+Armagedón', 3 }, { 'Niebla mental', 3 }, { 'Restricción+Armagedón', 1 } }
local TRUCOS4 = { { 'Impuesto al truco', 2.5 }, { 'Bendición de Femme+Astatequila', 3 }, { 'Impuesto al truco+Armagedón', 3 }, { 'Edicto del diablo+Armagedón', 3 }, { 'Muerte súbita', 2.5 }, { 'Triple', 2.5 }, { 'Juicio final', 2.5 }, { 'Edicto del diablo+Triple', 2 }, { 'Resaca', 2.5 }, { 'Edicto del diablo', 2.5 }, { 'Juicio final+Niebla mental', 2 }, { 'Truco caótico', 2.5 }, { 'Niebla mental', 2.5 }, { 'Armagedón', 2.5 }, { 'Restricción', 2.5 }, { 'Bendición de Femme', 2.5 }, { 'Bendición de Femme+Triple', 2 }, { 'Juicio final+Impuesto al truco', 2 }, { 'Bendición de Femme+Armagedón', 2 }, { 'Juicio final+Restricción', 2 }, { 'Resaca+Impuesto al truco', 1.5 }, { 'Juicio final+Resaca', 1.5 }, { 'Resaca+Triple', 1.5 } }
local function propone(t) local p = {}; for n in (elige(t) .. '+'):gmatch('([^+]+)%+') do p[#p + 1] = { nombre = n } end; return p end
return function(op)
  local TRUCOS = (op.tope or 78) > 100 and TRUCOS4 or TRUCOS
  local mala = 0
  local BAJAS = op.beso and { { 'Hellmouth', 45 }, { 'Lucifabsinthe', 30 }, { 'Belphemead', 10 }, { 'Asmoretto', 15 } } or BAJAS
  op.besoHecho = nil
  local yo, ella, monedas, mano, gauge, turno = op.yo or 1, op.femme or 1, op.monedas or 526, { 'Chequeo' }, 1, 0
  for _, x in ipairs(op.mano or {}) do mano[#mano + 1] = x end
  local L, T = op.limite or 14, op.tope or 78
  local activos, higado, CABE = {}, {}, op.cabe or 7
  A.cabe = CABE; op.dopado = nil
  --- Nivel de una carta según la ebriedad: sube cada 12.
  local function nivel(n) if not PRIMERO[n] then return 1 end; return math.max(1, math.min(4, (yo - PRIMERO[n]) // 12 + 1)) end
  local function tiene(n) for _, t in ipairs(activos) do if t.nombre == n then return true end end end
  local permitida
  local function estado(q, x)
    local e = { nivel = T > 100 and 4 or 3, espera = q, turno = turno, yo = { ebriedad = yo, limite = L }, femme = { ebriedad = ella, limite = T }, monedas = monedas, truco_de_femme = { activos = activos }, mano = {} }
    for i, n in ipairs(mano) do e.mano[i] = { nombre = n, nivel = nivel(n), pide = PIDE[n], se_puede = (yo >= (PIDE[n] + (tiene('Niebla mental') and 20 or 0)) or n == 'Beso vomitivo' and L - yo <= 4) and not (tiene('Restricción') and q ~= 'truco' and permitida ~= n) and not (tiene('Impuesto al truco') and monedas < 100) } end
    for _, h in ipairs(higado) do e.mano[#e.mano + 1] = { nombre = 'Hígado del diablo Nv. ' .. (h.k == 4 and 'MÁX' or h.k), nivel = 1, se_puede = false } end
    if mala > 0 then e.mano[#e.mano + 1] = { nombre = 'Mala borrachera Nv. 1', nivel = 1, se_puede = false } end
    for k, v in pairs(x or {}) do e[k] = v end
    return e
  end
  while turno < 150 do
    if op.apunta then
      local h = {}; for _, n in ipairs(mano) do h[n] = (h[n] or 0) + 1 end
      op.apunta[#op.apunta + 1] = table.concat({ L - yo, T - ella, monedas, h['Chequeo'] or 0, h['Dos manos'] or 0, h['Rompevasos'] or 0, h['Paraíso e Infierno'] or 0, h['Campana del delirio'] or 0, h['Bendición del diablo'] or 0, h['Dopaje'] or 0, h['Enfriamiento'] or 0, (function() local z = 0; for _, x in ipairs(higado) do z = z + x.k * x.t / 2 end; return z end)() }, ' ')
    end
    if gauge >= 3 then
      gauge = 0; local veces = 0
      while true do
        local p = propone(TRUCOS)
        local cuesta = precio(p)
        activos = {}
        local cambia = A.truco(estado('truco', { propone = p, cambiar_cuesta = cuesta }), op)
        if cambia and cuesta <= monedas then monedas = monedas - cuesta; veces = veces + 1 else activos = p; break end
      end
    else activos = {} end
    if tiene('Astatequila') then ella = ella // 2 end
    if tiene('Resaca') and mano[1] then table.remove(mano, azar(#mano)); mala = 2 end
    permitida = mano[1] and mano[azar(#mano)]
    local arm, ms, por = tiene('Armagedón'), tiene('Muerte súbita'), (tiene('Doble') and 2 or 1) * (tiene('Triple') and 3 or 1)
    local function reparto() local r = {}; for i = 1, 3 do local b = azar() < 0.55
      if tiene('Astatequila') and azar() < 0.15 then r[i] = { nombre = 'Astatequila', graduacion = ella, especial = true } goto sigue end
      if arm then r[i] = b and { nombre = 'Agua', graduacion = -3 } or { nombre = 'HellSpirytus', graduacion = 9 }
      elseif ms or not b then local n = elige(ALTAS); r[i] = { nombre = n, graduacion = 5, especial = DA[n] and true } else local n = elige(BAJAS); r[i] = { nombre = n, graduacion = 1, especial = DA[n] and true } end ::sigue:: end; return r end
    local licores, veces = reparto(), (#activos > 0 and -1 or 0) - (op.gratis or 0)
    while true do
      local cuesta = math.max(0, veces) * 30
      if A.botellas(estado('botellas', { licores = licores, cambiar_cuesta = cuesta }), op) and cuesta <= monedas then monedas = monedas - cuesta; veces = veces + 1; licores = reparto() else break end
    end
    local s, esp, g = 0, 0, {}
    for _, d in ipairs(licores) do s = s + d.graduacion; if d.especial then esp = esp + 1 end; g[d.graduacion] = (g[d.graduacion] or 0) + 1 end
    local rep = 1; for _, n in pairs(g) do rep = math.max(rep, n) end
    monedas = math.min(999, monedas + math.max(0, math.floor((s + 5 * esp) * (rep == 3 and 2 or rep == 2 and 1.5 or 1) * por)))
    local v = { table.unpack(licores) }; for i = 3, 2, -1 do local j = azar(i); v[i], v[j] = v[j], v[i] end
    for i = 1, 3 do v[i] = { nombre = v[i].nombre, g = v[i].graduacion * por } end
    local visto, bebo, bebe, listo, dop, mitad = {}, {}, {}, false, nil, false
    local viejo = {} -- op.tarde: tras una Bendición el vaso sigue enseñando la graduación de antes, como en el juego
    op.bend = nil
    local function quita(n) for i, x in ipairs(mano) do if x == n then table.remove(mano, i); break end end; if tiene('Impuesto al truco') then monedas = monedas - 100 end end
    local function femme(mios, dos) local l = {}; for i = 1, 3 do if not mios[i] then l[#l + 1] = i end end; if dos then bebe = l else bebe = { l[azar(#l)] } end end
    while not listo do
      local vs = {}; for i = 1, 3 do vs[i] = { vaso = i, graduacion = visto[i] and (viejo[i] or v[i].g) or nil } end; viejo = {}
      local j = A.jugada(estado('carta', { licores = licores, vasos = vs }), op)
      if j.tipo == 'beber' then bebo = { j.vaso }; femme({ [j.vaso] = true }); listo = true
      else
        local nv = nivel(j.nombre)
        quita(j.nombre); if op.usos then op.usos[j.nombre] = (op.usos[j.nombre] or 0) + 1 end
        if j.nombre == 'Chequeo' then visto[j.vaso] = true
          if azar() < ({ 0, 0.3, 0.6, 0.9 })[nv] then local l = {}; for i = 1, 3 do if not visto[i] then l[#l + 1] = i end end; if l[1] then visto[l[azar(#l)]] = true end end
        elseif j.nombre == 'Dopaje' then dop = nv; op.dopado = { turno = turno, nivel = nv }
        elseif j.nombre == 'Enfriamiento' then yo = math.max(0, yo - (nv == 4 and 10 or 8)); L = L - QUITA[nv]
        elseif j.nombre == 'Paraíso e Infierno' then if op.bend then op.bend[j.vaso] = nil end; v[j.vaso] = { g = azar() < 0.5 and -3 or 9 }; visto[j.vaso] = true
        elseif j.nombre == 'Bendición del diablo' then if op.tarde then viejo[j.vaso] = v[j.vaso].g end; if A.bendice then A.bendice(estado('carta', { licores = licores, vasos = vs }), op, j.vaso, nv + 1) end; v[j.vaso].g = math.min(99, v[j.vaso].g * (nv + 1)); if not visto[j.vaso] then op.ciega = (op.ciega or 0) + 1 end
        elseif j.nombre == 'Rompevasos' then femme({ [j.vaso] = true }); listo = true; if nv == 4 then mano[#mano + 1] = 'Chequeo' end; if nv > 2 or nv == 2 and azar() < 0.5 then mano[#mano + 1] = 'Chequeo' end
        elseif j.nombre == 'Beso vomitivo' then op.besoHecho = true; bebo = {}; femme({ [j.vasos[1]] = true }); bebe[#bebe + 1] = j.vasos[1]; mano = { 'Chequeo', 'Chequeo' }; listo = true
        elseif j.nombre == 'Dos manos' then bebo = j.vasos; mitad = azar() < ({ 0, 0.1, 0.25, 0.5 })[nv]; femme({ [bebo[1]] = true, [bebo[2]] = true }); listo = true
        elseif j.nombre == 'Campana del delirio' then bebo = j.vasos; femme({ [bebo[1]] = true }, azar() < ({ 0.5, 0.7, 0.9, 1 })[nv]); listo = true end
      end
    end
    turno = turno + 1
    if tiene('Bendición de Femme') then local a, b = -99, -99; for _, i in ipairs(bebo) do a = math.max(a, v[i].g) end; for _, i in ipairs(bebe) do b = math.max(b, v[i].g) end; if a <= b then L = L - 10 end end
    local ex, sube = mala > 0 and 1 or 0, 0; mala = mala - 1 for _, h in ipairs(higado) do ex = ex - h.k end
    for _, i in ipairs(bebo) do sube = sube + (v[i].g > 0 and math.max(0, v[i].g + ex) or v[i].g) end
    if mitad and sube > 0 then sube = sube // 2 end
    yo = math.max(0, yo + sube)
    -- El hígado dura los dos turnos siguientes.
    local h2 = {}; for _, h in ipairs(higado) do if h.t > 1 then h2[#h2 + 1] = { k = h.k, t = h.t - 1 } end end; higado = h2
    if dop then for _ = 1, #bebo do higado[#higado + 1] = { k = dop, t = 2 } end end
    if yo >= L then return false, ella, turno end
    for _, i in ipairs(bebe) do ella = math.max(0, ella + (tiene('Edicto del diablo') and -1 or 1) * v[i].g); gauge = gauge + 1 end
    if ella >= T then if tiene('Juicio final') and ella < T + 10 then ella = T - 6 else return true, ella, turno end end
    for _, i in ipairs(bebo) do mano[#mano + 1] = elige(ROBA); if DA[v[i].nombre or ''] then mano[#mano + 1] = DA[v[i].nombre] end end
    if #bebo == 0 then mano[#mano + 1] = elige(ROBA) end
    if #mano + #higado > CABE then for _, n in ipairs(A.sobran((function() local t = {}; for i, x in ipairs(mano) do t[i] = { nombre = x } end; return t end)(), #mano + #higado - CABE)) do for i, x in ipairs(mano) do if x == n then table.remove(mano, i); break end end; monedas = math.min(999, monedas + 20) end end
  end
  return false, ella, turno
end
