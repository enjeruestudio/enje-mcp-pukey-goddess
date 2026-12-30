-- Jugar: cada acción es una cola de pasos que se cumplen en el hilo del juego, uno tras otro.
-- Un paso es un número (milisegundos de espera) o una función. La función que devuelve REPITE se llama otra vez.
local J = require('juego')
local M = {}
local vale, nombre, uno, todos = J.vale, J.nombre, J.uno, J.todos
local REPITE = {}
M.REPITE = REPITE

local cola, hasta, alAcabar, notas
local hastaF = 0
local sistema
function M.fotograma() sistema = sistema or StaticFindObject('/Script/Engine.Default__KismetSystemLibrary'); return sistema:GetFrameCount() end
M.cuidar_velas = false

--- Fotogramas por segundo desde la última vez que se preguntó.
local f0, t0
function M.fps()
  local f, t, r = M.fotograma(), os.clock(), nil
  if f0 and t > t0 then r = math.floor((f - f0) / (t - t0) * 10) / 10 end
  f0, t0 = f, t; return r
end

function M.ocupado() return cola ~= nil end
--- Añade pasos justo detrás del que se está cumpliendo.
local nuevos
function M.mete(...) for _, p in ipairs({ ... }) do nuevos[#nuevos + 1] = p end end
--- Pone estos pasos por delante de los que queden.
function M.primero(pasos) for i = #pasos, 1, -1 do table.insert(cola, 1, pasos[i]) end end
--- Empieza una cola de pasos; `fin(da, no)` se llama una vez, al terminar.
function M.empieza(pasos, fin) M.rescate = nil; cola, hasta, alAcabar, notas = pasos, 0, fin, {}; hastaF = 0 end
local function acaba(no) local f, h = alAcabar, notas; cola, alAcabar = nil, nil; if M.aligerado then M.aligerado = nil; M.imagen(false) end; f(h, no) end
function M.dicho() return notas end
--- Las últimas; las partidas largas llenarían la respuesta. Todo queda además en el diario, si hay.
function M.nota(t) notas[#notas + 1] = t; if #notas > 70 then table.remove(notas, 1) end; if M.diario then M.diario({ dice = t }) end end

--- Velocidad del juego: 1 es la normal. Solo acorta las animaciones.
M.velocidad = 1
function M.ritmo(v) M.actual = v or M.velocidad; local pc = uno('PlayerController'); if pc then StaticFindObject('/Script/Engine.Default__GameplayStatics'):SetGlobalTimeDilation(pc, v or M.velocidad) end end
--- Con pocos fotogramas por segundo, acelerar hace enorme cada paso del juego.
--- La velocidad se ajusta a los fotogramas que haya: ningún paso pasa de 0,2 segundos de juego.
local lentos = 0
local visto = {} -- cuándo se miró y en qué fotograma
function M.acompasa()
  local t, f = os.clock(), M.fotograma()
  if not visto.t or t - visto.t > 5 then visto.t, visto.f = t, f; return end
  if t - visto.t < 1 then return end
  local fps = (f - visto.f) / (t - visto.t); visto.t, visto.f = t, f
  -- Tapado por otras ventanas, el juego puede quedarse en 1 o 2 fotogramas con los gráficos normales: se aligera solo y al acabar vuelve.
  lentos = fps < 10 and lentos + 1 or 0
  if lentos >= 3 and not M.ligera and M.auto ~= false then lentos = 0; M.imagen(true); M.aligerado = true; M.nota('El juego iba a ' .. math.floor(fps + 0.5) .. ' fotogramas por segundo: bajo los gráficos mientras juego.'); return end
  local v = M.despacio and 1 or math.max(1, math.min(M.velocidad, fps * 0.2))
  if math.abs(v - (M.actual or 0)) > 0.25 then M.ritmo(v) end
end

--- Imagen ligera mientras juega la IA: en segundo plano el juego puede bajar a 2 fotogramas por segundo, y todo espera por él.
--- Solo cambia lo que se ve ahora; al volver a la normal se aplican otra vez los ajustes guardados del jugador.
--- Al achicar la ventana, el juego apunta ese tamaño como si lo hubiera elegido el jugador: hay que recordar el suyo para devolverlo.
local ANCHO, ALTO = 640, 360
local pantalla
local function recuerda(u)
  local r = u:GetScreenResolution(); if r.X == ANCHO and r.Y == ALTO then return end
  pantalla = { X = r.X, Y = r.Y, modo = u:GetFullscreenMode() }
end
local function devuelve(u)
  local r, p = u:GetScreenResolution(), pantalla
  -- Si el mod se recargó por el camino, vale lo último que confirmó el jugador.
  if not p and r.X == ANCHO and r.Y == ALTO then
    local c = u:GetLastConfirmedScreenResolution()
    if c.X > ANCHO then p = { X = c.X, Y = c.Y, modo = u:GetLastConfirmedFullscreenMode() } end
  end
  if p then u:SetScreenResolution({ X = p.X, Y = p.Y }); u:SetFullscreenMode(p.modo) end
  pantalla = nil
end

function M.imagen(ligera)
  local pc = uno('PlayerController'); if not pc then return end
  local function c(t) StaticFindObject('/Script/Engine.Default__KismetSystemLibrary'):ExecuteConsoleCommand(pc, t, pc) end
  local u = uno('GameUserSettings')
  if ligera then
    if u and not M.ligera then pcall(recuerda, u) end
    for _, n in ipairs({ 'Shadow', 'GlobalIllumination', 'Reflection', 'PostProcess', 'Effects', 'Shading', 'AntiAliasing', 'ViewDistance', 'Foliage' }) do c('sg.' .. n .. 'Quality 0') end
    c('r.ScreenPercentage 25'); c('r.SetRes ' .. ANCHO .. 'x' .. ALTO .. 'w'); c('t.MaxFPS 20') -- deja sitio a lo demás que haga el jugador en su ordenador
  elseif ligera == false then c('t.MaxFPS 0'); if u then pcall(devuelve, u); u:ApplyNonResolutionSettings(); u:ApplyResolutionSettings(false) end end
  M.ligera = ligera and true or false
end

--- Todo al máximo, a la resolución del jugador. El juego dibuja al 60 % y lo reconstruye: de 25 a 42 fotogramas por segundo en el ordenador de ENJERUNIEH.
function M.maximos()
  local pc = uno('PlayerController'); if not pc then return end
  M.imagen(false)
  local function c(t) StaticFindObject('/Script/Engine.Default__KismetSystemLibrary'):ExecuteConsoleCommand(pc, t, pc) end
  for _, n in ipairs({ 'Shadow', 'GlobalIllumination', 'Reflection', 'PostProcess', 'Effects', 'Shading', 'AntiAliasing', 'ViewDistance', 'Foliage', 'Texture' }) do c('sg.' .. n .. 'Quality 3') end
  c('r.ScreenPercentage 60'); c('t.MaxFPS 60')
end

--- Truco de ENJERUNIEH: si el jugador llega a su límite, cerrar el juego antes de que se guarde la derrota.
local function limite()
  if not M.cuidar_velas then return false end
  local s = J.partida()
  if not s or not vale(s.Player) or J.puesto('WB_SearchMode_C') then return false end
  local e = s.Player.DrinkerStatus
  return e.AlcoholMax > 0 and e.AlcoholCurrent >= e.AlcoholMax
end

function M.avanza()
  if not cola then return end
  if limite() then
    acaba('Llegaste al límite de ebriedad y cerré el juego antes de que se guardara la derrota. Hay que abrirlo otra vez.')
    local pc = uno('BP_PlayerController_MainGame_C')
    StaticFindObject('/Script/Engine.Default__KismetSystemLibrary'):QuitGame(pc, pc, 0, false)
    return
  end
  -- El juego tiene que haber pintado algún fotograma desde la acción anterior: con pocos por segundo, el tiempo solo no basta.
  if os.clock() < hasta or M.fotograma() < hastaF then return end
  local p = table.remove(cola, 1)
  if p == nil then return acaba() end
  if type(p) == 'number' then hasta = os.clock() + p / 1000 / M.velocidad; hastaF = M.fotograma() + 4; return end
  nuevos = {}
  local bien, r = xpcall(p, function(e) return type(e) == 'table' and e or (debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)) end)
  if not bien and type(r) == 'table' and M.rescate then
    -- Jugando solo, una acción que llega a destiempo no para la partida: se mira otra vez qué toca. Si se repite, sí.
    local otra = M.rescate(r.no); if otra then cola = { 700, otra }; return end
  end
  if not bien then return acaba(type(r) == 'table' and r.no or ('El mod ha fallado: ' .. tostring(r))) end
  M.primero(nuevos)
  if r == REPITE then table.insert(cola, 1, p) end
end

-- ---- teclas y botones -------------------------------------------------------------------------
function M.tecla(accion, x, y)
  for _, a in ipairs(todos('InputAction')) do if nombre(a) == accion then
    return uno('EnhancedInputLocalPlayerSubsystem'):InjectInputVectorForAction(a, { X = x or 1, Y = y or 0, Z = 0 }, {}, {}) end end
  error({ no = 'No encuentro la tecla ' .. accion .. '.' })
end
function M.menu(que) for _, u in ipairs(todos('UINavPCComponent')) do if que == 'si' then u:SimulateSelect() else u:SimulateReturn() end end end

--- Pulsa un botón: lo enfoca y lo acepta, como con el mando.
--- Se marca el botón y se espera a que el juego lo dé por marcado: a velocidad alta, pulsar antes dejaba el toque a medias.
-- repetida: si el botón ya no está es que la pulsación anterior entró.
local function pulsa(buscar, quien, repetida)
  local ini, vez, busco
  return function() local b = buscar()
    if not b and repetida then return end
    busco = busco or os.clock(); if not b and os.clock() - busco < 2 then return REPITE end -- puede estar saliendo
    if not b then error({ no = 'No está a la vista: ' .. quien .. '.' }) end; b:SetFocus() end, 250,
    function()
      local b = buscar(); if not b then return end
      ini = ini or os.clock()
      if not b:IsBeingNavigated() and os.clock() - ini < 1.5 then
        if os.clock() - (vez or ini) > 0.3 then vez = os.clock(); b:SetFocus() end
        return REPITE
      end
      if b:IsBeingNavigated() then M.menu('si') else b:OnButtonPressed(); b:OnButtonClicked(); b:OnButtonReleased() end
    end
end
local function porNombre(t) return function() for _, w in ipairs(todos('UINavComponent')) do if nombre(w) == t and w:IsVisible() then return w end end end end
function M.boton(texto) return pulsa(function() for _, b in ipairs(J.botones()) do if b.texto == texto then return b.w end end end, texto) end

--- El mismo clic que hace el ratón sobre un vaso.
local function clicVaso(num)
  local ini
  return function()
      local x = J.vaso(num - 2); if not x then error({ no = 'No hay vaso ' .. tostring(num) .. '.' }) end
      uno('BCS_ActorSelectionSubsystem'):SetSelectedActor(x)
    end, 250,
    function()
      local x = J.vaso(num - 2)
      ini = ini or os.clock()
      if x and not x:CanSelect() and os.clock() - ini < 1.5 then return REPITE end -- recién puestos en la mesa aún no se dejan elegir
      if not x or not x:CanSelect() then error({ no = 'Ahora no se puede elegir el vaso ' .. tostring(num) .. '.' }) end
      x:ReceiveActorOnClicked({ KeyName = FName('LeftMouseButton') })
    end
end

--- Para estudiar en qué se va el tiempo: apunta en el diario cada paso de los guiones del juego cuando cambia.
local rastro = ''
local function traza()
  local t = {}
  for _, i in ipairs(J.todos('CBS_ScriptInstance')) do local c = i.CurrentCommand
    if vale(c) then t[#t + 1] = c:GetClass():GetFName():ToString():gsub('BCS_ChobiCommand_', ''):gsub('CBS_', '') .. (i:IsFastForward() and '+' or '') end end
  local s = table.concat(t, ' ') .. ' | ' .. (J.espera() or '-')
  if s ~= rastro then rastro = s; M.diario({ paso = s, seg = math.floor(os.clock() * 100) / 100 }) end
end

--- Deja correr el juego, pasando el diálogo, hasta que toque decidir algo.
--- Tras completar el nivel 3, Femme se duerme con dos llaves encima y el juego espera a que se pulsen.
local function recogeLlaves()
  for _, i in ipairs(J.todos('CBS_ScriptInstance')) do
    local c = i.CurrentCommand
    if vale(c) and c:GetClass():GetFName():ToString() == 'BCS_ChobiCommand_WaitPickKeyItems' then
      for _, n in ipairs({ 'BP_EVE110_Key_Gold_C', 'BP_EVE110_Key_Silver_C', 'BP_EVE_GoddessFragment_C' }) do
        local k = uno(n); if k and vale(c) then c:HandleActorClicked(k, { KeyName = FName('LeftMouseButton') }) end end
      M.nota('Recojo lo que lleva Femme: llaves o fragmento.')
      return true
    end
  end
end

--- A veces una fase acaba y la siguiente no arranca: el juego se queda sin ninguna en marcha y ya no pide nada.
--- Se mira cuál fue la última y, si pasan cinco segundos así al barajar, se arranca la que tocaba, sin perder la ronda.
local fase = {}
local TRAS = { GA_MainGameState_PlayDrinkToBoard = true, GA_MainGameState_ShuffleDrinksOnBoard = true, GA_MainGameState_SuggestChangeRules = true }
--- Confirma por dentro la ventana de esa clase, si sabe hacerlo.
function M.confirma(clase)
  for _, w in ipairs(todos(clase)) do if w:IsInViewport() then
    -- Confirm no hace nada hasta que la ventana acaba de aparecer; se quita y se da por hecha la orden del guion que la abrió.
    local bien, orden = false
    for _, i in ipairs(todos('CBS_ScriptInstance')) do local c = i.CurrentCommand
      if vale(c) and nombre(c:GetClass()):find('^BCS_ChobiCommand_Show') then orden = c end end
    if orden then w:RemoveFromParent(); orden:FinishExecute(); bien = true end
    if M.diario then M.diario({ empujon = 'ventana ' .. clase, bien = bien }) end
    return bien
  end end
end

-- La pantalla de subir de nivel tras ganar: a velocidad alta se salta el recuento y, si su animación no avanza en tres segundos, se cierra.
local subida = {}
local function vigilaSubida(t)
  for _, i in ipairs(J.todos('CBS_ScriptInstance')) do
    local c = i.CurrentCommand
    if vale(c) and nombre(c:GetClass()) == 'BCS_ChobiCommand_ShowLevelUp' and vale(c.ActiveWidget) then
      local w, suma = c.ActiveWidget, 0
      local clase = nombre(w:GetClass())
      for _, an in ipairs(J.todos('WidgetAnimation')) do if nombre(an:GetOuter()) == clase and w:IsAnimationPlaying(an) then suma = suma + 1 + w:GetAnimationCurrentTime(an) end end
      if subida.w ~= nombre(w) then subida = { w = nombre(w), suma = suma, t = t }
        if M.velocidad > 1 then pcall(function() w:SkipGrowth() end) end
      elseif subida.suma ~= suma then subida.suma, subida.t = suma, t
      elseif suma > 0 and t - subida.t > 3 then
        subida = {}; w:RemoveFromParent(); c:FinishExecute()
        if M.diario then M.diario({ empujon = 'subida de nivel congelada' }) end
      end
      return true
    end
    -- La imagen del final: si en treinta segundos no pide nada, se cierra.
    if vale(c) and nombre(c:GetClass()) == 'BCS_ChobiCommand_ShowEnding' then
      if subida.w ~= nombre(c) then subida = { w = nombre(c), t = t }
      elseif t - subida.t > 30 then
        subida = {}; for _, w in ipairs(J.todos('WB_Ending_C')) do if w:IsInViewport() then w:RemoveFromParent() end end
        c:FinishExecute()
        if M.diario then M.diario({ empujon = 'final congelado' }) end
      end
      return true
    end
  end
end

-- Los fundidos de las escenas tampoco avanzan con la ventana tapada o minimizada: a los cuatro segundos se dan por acabados.
local fundido = {}
local function vigilaFundido(t)
  for _, i in ipairs(J.todos('CBS_ScriptInstance')) do
    local bien, c = pcall(function() return i.CurrentCommand end)
    if bien and vale(c) then
      local clase = nombre(c:GetClass())
      if clase:find('White') or clase:find('Black') or clase:find('Fade') then
        if fundido.cual ~= nombre(c) then fundido = { cual = nombre(c), desde = t }
        elseif t - fundido.desde > 4 then fundido.desde = t
          local va, fallo = pcall(function() c:FinishExecute() end)
          if M.diario then M.diario({ empujon = 'fundido congelado', clase = clase, bien = va, fallo = not va and tostring(fallo) or nil }) end
          return true
        end
      end
    end
  end
end
function M.vigila()
  local t = os.clock()
  if fase.vez and t - fase.vez < 0.5 then return end
  fase.vez = t
  if vigilaFundido(t) then return end
  if vigilaSubida(t) then return end
  for _, h in ipairs(J.todos('BCS_MainGameStateAbility')) do
    if h.bIsActive then
      -- Minimizado, el juego no mueve las animaciones de los carteles y se queda en ellas: a los seis segundos se dan por acabadas.
      local cual = nombre(h:GetClass())
      if fase.va ~= cual then fase.va, fase.desde = cual, t end
      -- Cada tres segundos, un paso: dar la carta por robada, cerrar el cartel y cerrar la fase (visto en el juego: con los dos últimos sigue, pero sin la carta).
      local cartel, helada
      if cual:find('DrawCard') then
        for _, w in ipairs(J.todos('WB_MainGame_DrawCard_C')) do if w:IsInViewport() then cartel = w end end
        -- Congelado es que alguna animación está en marcha y su tiempo no avanza en segundo y medio.
        if cartel then
          local suma, clase = 0, nombre(cartel:GetClass())
          for _, an in ipairs(J.todos('WidgetAnimation')) do if nombre(an:GetOuter()) == clase and cartel:IsAnimationPlaying(an) then
            suma = suma + 1 + cartel:GetAnimationCurrentTime(an)
            if M.velocidad > 1 and fase.aprisa ~= nombre(cartel) .. nombre(an) then fase.aprisa = nombre(cartel) .. nombre(an); cartel:SetPlaybackSpeed(an, M.velocidad) end
          end end
          if suma ~= fase.suma then fase.suma, fase.quieta = suma, t end
          helada = suma > 0 and t - fase.quieta > 1.5
        end
      end
      if cual:find('DrawCard') and (helada or t - fase.desde > ((M.velocidad or 1) >= 3 and 6 or 20)) then
        fase.desde = t - ((M.velocidad or 1) >= 3 and 3 or 17); fase.quieta = t + 1.5
        local aviso, paso
        local cartas = h['Skill Item Datas']
        local bien, fallo = pcall(function()
          if cartel and fase.dadas ~= nombre(cartel) then fase.dadas, fase.van = nombre(cartel), 0 end
          if cartel and fase.van < #cartas then
            -- Todas de golpe si caben en la mano. Si no caben, solo la primera: con más, el juego pedía descartar dos veces.
            local caben = #(J.estado().mano or {}) + #cartas <= 3
            fase.van = #cartas; paso = caben and 'dar todas' or 'dar una'
            for i = 1, caben and #cartas or 1 do h['On Drawed'](h, cartas[i]) end
          elseif cartel then
            paso = 'cerrar cartel'
            cartel:GetClass():ForEachFunction(function(f) local n = f:GetFName():ToString(); if n:find('^Finished_8DBD') then aviso = n end end)
            cartel[aviso](cartel)
          else paso = 'cerrar fase'; h['Finish'](h) end
        end)
        if M.diario then M.diario({ empujon = 'carta congelada', paso = paso, bien = bien, fallo = not bien and tostring(fallo) or nil, cartas = #cartas }) end
        if not cartel then M.nota('La carta se había quedado congelada; hago seguir la ronda.') end
      end
      -- El cartel de una carta ya dada se quita, o quedaría a la vista al volver a abrir la ventana.
      if fase.dadas and not cual:find('DrawCard') then fase.dadas = nil
        for _, w in ipairs(J.todos('WB_MainGame_DrawCard_C')) do if w:IsInViewport() then w:RemoveFromParent() end end
      end
      -- Lo mismo con la escena de usar una carta.
      local escena; if cual:find('SelectTrickCard') then for _, w in ipairs(J.todos('WB_MainGame_RunSkill_C')) do if w:IsInViewport() then escena = w end end end
      if not escena then fase.escena = nil
      elseif fase.escena ~= nombre(escena) then fase.escena, fase.empieza, fase.pasos = nombre(escena), t, 0
        -- El juego deja saltarse esta escena: así cada carta tarda menos.
        if (M.velocidad or 1) > 1 and M.salta ~= false then local bien, fallo = pcall(function() escena['Skip Movie'](escena) end); if not bien and M.diario then M.diario({ salto = tostring(fallo) }) end end
      elseif t - fase.empieza > ((M.velocidad or 1) >= 3 and 8 or 25) and fase.pasos < 3 then
        fase.pasos = fase.pasos + 1; fase.empieza = t - ((M.velocidad or 1) >= 3 and 5 or 22)
        local bien, fallo = pcall(function() h['On End Skill Item Movie'](h) end)
        if M.diario then local l = {}; escena:GetClass():ForEachFunction(function(f) l[#l + 1] = f:GetFName():ToString() end)
          M.diario({ empujon = 'escena de carta congelada', bien = bien, fallo = not bien and tostring(fallo) or nil, cartel = l }) end
      end
      fase.ultima = h:GetClass():GetFName():ToString():gsub('_C$', ''); local n = h.NextStateAbilityClass; fase.sigue = vale(n) and n or nil; fase.sola = nil; return end
  end
  fase.va = nil; fase.sola = fase.sola or t
  if t - fase.sola < 5 or not TRAS[fase.ultima or ''] or not vale(fase.sigue) or J.espera() then return end
  local cual, sigue = fase.ultima, fase.sigue; fase = { vez = t }
  if M.diario then M.diario({ empujon = cual, a = nombre(sigue) }) end
  StaticFindObject('/Script/Bacchus.Default__BCS_AbilitySystemFunctionLibrary'):GiveAbilityAndActivateOnceOnDirector(uno('PlayerController'), sigue, {})
  M.nota('La ronda se había quedado parada; la hago seguir.')
end

-- Idea de ENJERUNIEH: al beber un alma, el juego deja «Omitir» la escena. Con prisa se pulsa ese mismo botón en cuanto está disponible.
-- La escena de usar una carta tiene su propio salto (M.vigila) y no se toca aquí.
local omitido = {}
local function omite()
  for _, b in ipairs(J.todos('WB_Common_SkipButton_C')) do
    local w, tope, dueno = b, nil, ''
    for _ = 1, 12 do if not vale(w) then break end
      local n = nombre(w:GetClass())
      if n:find('^GameInstance') or n:find('^BP_GameInstance') then break end
      if n:find('_C$') then tope = w; dueno = dueno .. ' < ' .. n end
      w = w:GetOuter()
    end
    local bien, puesto = pcall(function() return tope:IsInViewport() or b:IsInViewport() end)
    if bien and puesto and not (dueno:find('RunSkill') and J.activa('SelectTrickCard')) and b:IsSkipAvailable() and (omitido.b ~= nombre(b) or os.clock() - omitido.t > 2) then
      omitido = { b = nombre(b), t = os.clock() }; M.siguiendo = 0; b:HandleButtonClicked()
      if M.diario then M.diario({ omito = dueno }) end
    end
  end
end

--- «¿Omitir las escenas de evento?», la pregunta que sale tras pulsar Omitir.
function M.pideOmitir()
  if J.espera() ~= 'opciones' then return false end
  for _, w in ipairs(J.todos('WB_Setting_Confirm_C')) do if w:IsInViewport() then
    for _, x in ipairs(J.todos('TextBlock')) do if x:GetText():ToString():find('mitir las escenas') and x:IsVisible() then return true end end
    for _, x in ipairs(J.todos('RichTextBlock')) do if x:GetText():ToString():find('mitir las escenas') and x:IsVisible() then return true end end
  end end
  return false
end

function M.hasta(ms, quieto)
  local ini, desde, vez, ultimo, antes, llaves = nil, nil, 0, nil, false, os.clock()
  local frase
  return function()
    ini = ini or os.clock()
    if os.clock() - vez < (M.trazar and 0.1 or 0.25) then return REPITE end
    vez = os.clock()
    if M.trazar and M.diario then traza() end
    local s, sigue = J.dialogo()
    if s ~= '' and s ~= ultimo then ultimo = s; M.nota(s)
      -- Con prisa, el texto sale entero, como cuando el jugador pulsa mientras se escribe.
      -- Las frases sueltas mientras se baraja no se tocan: al completarlas el juego se ha quedado parado.
      if M.velocidad > 1 and not sigue and J.todos('CBS_ScriptInstance')[1] then local d = uno('BCS_DialogueSubsystem'); d:RequestCompleteDialogueTextReveal(d:GetDialogueRequestId()) end
    end
    -- Con el juego tapado, el texto de una escena puede no acabar de salir y el juego lo espera 30 segundos: se vuelve a pedir entero.
    if s ~= '' and not sigue and M.velocidad > 1 and not J.espera() then
      frase = frase or os.clock()
      if os.clock() - frase > 4 and J.todos('CBS_ScriptInstance')[1] then frase = os.clock(); local d = uno('BCS_DialogueSubsystem'); pcall(function() d:RequestCompleteDialogueTextReveal(d:GetDialogueRequestId()) end) end
    else frase = nil end
    -- Con prisa, los guiones de las cartas van adelantados, con la función que el juego trae para eso.
    -- Solo los de las cartas: adelantar el de barajar deja el juego parado.
    if M.velocidad > 1 and M.adelanta ~= false and J.activa('SelectTrickCard') then for _, i in ipairs(J.todos('CBS_ScriptInstance')) do if not i:IsFastForward() then i:SetFastForward(true) end end end
    if M.velocidad > 1 then M.acompasa() end
    if M.velocidad > 1 and M.salta ~= false and not J.espera() then omite() end
    if (M.siguiendo or 0) < 5 and M.pideOmitir() then
      M.siguiendo = (M.siguiendo or 0) + 1
      M.mete(300); M.mete(M.boton('SÍ')); M.mete(800, M.hasta(ms, quieto)); return -- cada uno aparte: un botón son varios pasos
    end
    if J.espera() then desde = desde or os.clock(); if os.clock() - desde > math.max(0.3, (quieto or 0.9) / M.velocidad) then return end
    else
      -- Pasar el diálogo solo si lleva dos miradas esperando: adelantarse a una escena podría trabarla.
      M.vigila()
      desde = nil; if sigue and antes then M.tecla('IA_Common_Next'); sigue = false end
    end
    antes = sigue
    if not desde and s == '' and os.clock() - llaves > 2 then llaves = os.clock(); recogeLlaves()
      -- Los créditos de un final: se pulsa «Omitir» y se vuelve a contar el tiempo, que no es una traba.
      if J.puesto('BCS_StaffRollWidget') then ini = os.clock(); local b = J.puesto('WB_Common_SkipButton_C'); if b and b:IsSkipAvailable() then b:HandleButtonClicked(); M.nota('Paso los créditos.') end end
    end
    if os.clock() - ini < ms / 1000 then return REPITE end
    M.nota('El juego lleva ' .. math.floor(ms / 1000) .. ' segundos sin pedir nada. Si sigue igual al volver a mirar, se ha quedado parado.')
  end
end

--- Espera a que el juego deje de pedir algo, señal de que la respuesta ha entrado. Como mucho `ms` de reloj.
local function deja(que, ms)
  local ini
  return function() ini = ini or os.clock(); if J.espera() == que and os.clock() - ini < (ms or 3000) / 1000 then return REPITE end end
end

--- Si el clic no ha entrado (pasa tras recargar la ronda), elige el vaso con la función que usa el propio clic.
local function insiste(que, num)
  return function()
    if J.espera() ~= que then return end
    local x = J.vaso(num - 2)
    if x and not x:IsSelectedByDrinker() and x:CanSelect() then x:Select(J.partida().Player); M.mete(300, deja(que, 4000)) end
  end
end

local function exige(...)
  local e = J.espera()
  for _, x in ipairs({ ... }) do if e == x then return e end end
  error({ no = 'Ahora no toca eso: el juego espera ' .. (e or 'a que termine una escena') .. '.' })
end

-- ---- acciones ---------------------------------------------------------------------------------
--- La pantalla del logotipo, al abrir el juego.
function M.logo() exige('logo'); return { function() J.puesto('WB_Boot_C'):RequestStart() end, 2500,
  function() local w = J.puesto('WB_Boot_C'); if w then w:OnLogoMovieFinished(true) end end, 1500, M.hasta(30000) } end

--- Seguir la partida guardada o empezar una nueva. La nueva pregunta antes de sobrescribir: esa respuesta la da quien juega.
function M.titulo(nueva) exige('titulo')
  local function pulsa_(que) return function()
    local t = J.puesto('WB_Title_C')
    t['BndEvt__WB_Title_Button_' .. que .. '_OnPressedEvent__DelegateSignature'](t)
  end end
  if nueva then return { pulsa_('NewGame_K2Node_ComponentBoundEvent_5'), 2000, M.hasta(15000) } end
  return { pulsa_('Continue_K2Node_ComponentBoundEvent_6'), 5000, function() if J.espera() == 'titulo' then return REPITE end end, M.hasta(30000) }
end

function M.seguir(cambiar)
  exige('botellas', 'truco')
  local que, cuesta, turno, veces = J.espera(), J.precio('Left'), J.partida().CurrentTurn, 0
  -- Lo que hay delante. El precio solo no basta: otro truco puede costar lo mismo, y pulsar otra vez sería pagar dos veces.
  local function delante()
    local s = J.partida(); local t = { (J.progreso() or {}).CurrentCoins or 0, nombre(s.LastSuggestedFamSkill), nombre(s.LastSuggestedFamSkillPartner) }
    for _, d in ipairs(J.lista(s.DrinkDeck)) do t[#t + 1] = nombre(d) end
    return table.concat(t, '/')
  end
  local habia = delante()
  local function igual() return J.espera() == que and J.precio('Left') == cuesta and J.partida().CurrentTurn == turno and delante() == habia end
  local toca
  -- Recién cambiadas las botellas, el juego no hace caso al botón durante un momento: se mira si algo cambió y, si no, se pulsa otra vez.
  toca = function()
    if not igual() then return end
    -- Jugar justo cuando acaba el cambio deja a veces la ronda parada al barajar (6 de los 7 parones vistos): se dan dos segundos.
    -- Y se baraja a velocidad normal: todos los parones vistos fueron barajando deprisa tras un cambio.
    if M.cambiado and not cambiar and M.velocidad > 1 and not M.despacio then M.despacio = true; M.ritmo(1) end
    if M.cambiado and os.clock() - M.cambiado < 2 then return REPITE end
    local boton = porNombre(cambiar and 'NavButtonLeft' or 'NavButtonRight')
    veces = veces + 1; if veces > 6 or veces > 1 and not boton() then return end -- si el botón ya no está, la pulsación entró
    local ini
    M.mete(pulsa(boton, cambiar and 'Cambio' or 'Jugar', veces > 1))
    M.mete(function() ini = ini or os.clock(); if igual() and os.clock() - ini < 1.1 then return REPITE end end, toca)
  end
  return { toca, cambiar and 2500 or 3000, M.hasta(30000), function() M.cambiado = cambiar and os.clock() or nil; if M.despacio then M.despacio = nil; M.ritmo() end end }
end

--- Beber el alma que se está mirando en el bar, o dejarla.
function M.alma(beber)
  exige('alma')
  local l = { pulsa(porNombre(beber and 'NavButtonRight' or 'NavButtonLeft'), beber and 'Beber' or 'No beber') }
  l[#l + 1] = 3000; l[#l + 1] = M.hasta(30000)
  return l
end

function M.elige(texto) exige('opciones', 'ventana', 'titulo')
  if texto == 'Borrar datos guardados' then error({ no = 'Eso borraría también el nivel y las monedas: no lo hago.' }) end
  local l
  local limpio = texto:gsub('%s+', ' ')
  for _, x in ipairs(J.espera() == 'opciones' and not J.puesto('BCS_ChoiceListWidget') and J.rotulos() or {}) do if x.texto:gsub('%s+', ' ') == limpio then l = { clicVaso(x.vaso) }; l[#l + 1] = 4000; l[#l + 1] = M.hasta(120000) end end
  if l then return l end
  l = { M.boton(texto) }; l[#l + 1] = 1500; l[#l + 1] = M.hasta(30000)
  -- Si abre una ventana con un texto, que quede contado aunque la siguiente acción la cierre.
  l[#l + 1] = function() if J.espera() ~= 'ventana' then return end
    for _, t in ipairs(J.textos('Text_Body')) do if t.de:find('^WB_TutorialDialog') then M.nota(t.texto) end end end
  return l end

--- El vaso que, con lo que hay a la vista, menos ebriedad promete.
local function masFlojo()
  local s = J.partida()
  local suma, n, abiertos, tapado = 0, 0, {}, nil
  for _, d in ipairs(J.lista(s.DrinkDeck)) do suma = suma + d.Alcohol; n = n + 1 end
  for i = 1, 5 do local x = J.vaso(i - 2); if x then
    if x.bIsOpenedToPlayer then abiertos[#abiertos + 1] = { i, x.DrinkData.Alcohol }; for _, d in ipairs(J.lista(s.DrinkDeck)) do if nombre(d) == nombre(x.DrinkData) or d.DrinkID == x.DrinkData.DrinkID then suma = suma - d.Alcohol; n = n - 1; break end end
    else tapado = tapado or i end end end
  local mejor, vale_ = tapado, n > 0 and suma / n or 99
  if not tapado then vale_ = math.huge end
  for _, a in ipairs(abiertos) do if a[2] <= vale_ then mejor, vale_ = a[1], a[2] end end
  M.nota(string.format('Bebo el vaso %d (graduación %s%.4g).', mejor, mejor == tapado and 'media ' or '', vale_))
  return mejor
end

function M.bebe(num)
  local e = exige('carta', 'vaso')
  local l = {}
  local function mete(...) for _, x in ipairs({ ... }) do l[#l + 1] = x end end
  if e == 'carta' then mete(pulsa(porNombre('WB_ChoiseHandItem_Right'), 'Jugar')); mete(1500, M.hasta(15000, 0.6)) end
  num = num or masFlojo()
  mete(clicVaso(num)); mete(300, deja('vaso', 2000), insiste('vaso', num), 2700, M.hasta(40000, 1.2))
  return l
end

--- Enfoca y acepta una carta de la mano. Cada cantidad de cartas tiene su propia fila de botones, llamada
--- HorizontalBox_<n> u Overlay_<n> (con más de diez, Overlay_Many); dentro de ella se mira el título que sale en pantalla.
--- `ya` recuerda los botones usados, para poder marcar dos cartas iguales.
local function marca(carta, total, ya, cual)
  ya = ya or {}
  local fila, n
  local function mira()
    if not fila then
      fila, n = {}, 0
      for _, w in ipairs(todos('UINavComponent')) do
        if (nombre(w):find('^Card') or nombre(w):find('^WB_MainGame_SkillCard')) and w:IsVisible() then
          local caja = nombre(w:GetParent())
          if caja == 'HorizontalBox_' .. total or caja == 'Overlay_' .. total or total > 10 and caja == 'Overlay_Many' then fila[#fila + 1] = w end
        end
      end
      -- De izquierda a derecha, como la mano; se empieza por la que debería ser, para no ir mirando una a una.
      local function num(w) return tonumber(nombre(w):match('(%d+)$')) or 0 end
      local vuelta = total > 10 and -1 or 1
      table.sort(fila, function(a, b) return num(a) * vuelta < num(b) * vuelta end)
      if cual and fila[cual] then table.insert(fila, 1, table.remove(fila, cual)) end
    end
    n = n + 1
    local b = fila[n]
    if not b then error({ no = 'No consigo enfocar la carta ' .. carta .. '.' }) end
    if not vale(b) or ya[nombre(b)] then return M.mete(mira) end
    b:SetFocus()
    M.mete(250, function()
      if vale(b) and b:IsBeingNavigated() then
        for _, t in ipairs(J.textos('Text_Heading')) do if t.texto:sub(1, #carta) == carta then ya[nombre(b)] = true; if M.trazar and M.diario then M.diario({ carta = carta, intentos = n }) end; M.menu('si'); return end end
      end
      M.mete(mira)
    end)
  end
  return mira
end

--- Mano llena: tira las cartas que se digan, tantas como pida el juego.
function M.descarta(cartas)
  exige('descartar')
  local mano, usadas, ya, l = J.lista(J.progreso().CurrentSkillItems), {}, {}, {}
  for _, carta in ipairs(cartas) do
    local cual
    for i, c in ipairs(mano) do if not cual and not usadas[i] and c.ItemName:ToString() == carta then cual = i end end
    if not cual then error({ no = 'No tienes la carta ' .. tostring(carta) .. '.' }) end
    usadas[cual] = true
    l[#l + 1] = marca(carta, #mano, ya, cual); l[#l + 1] = 600
  end
  for _, x in ipairs({ function()
    local a, b
    for _, t in ipairs(J.textos('TextBox_Right')) do if not a then a, b = t.texto:match('(%d+)/(%d+)') end end
    if not a or a ~= b then error({ no = 'El juego pide descartar ' .. (b or '?') .. ' y hay marcadas ' .. (a or '?') .. '.' }) end
  end, pulsa(porNombre('WB_ChoiseHandItem_Right'), 'Descartar') }) do l[#l + 1] = x end
  l[#l + 1] = 300; l[#l + 1] = deja('descartar', 6000); l[#l + 1] = 1200; l[#l + 1] = M.hasta(30000)
  return l
end

--- La moneda de Paraíso e Infierno se para cuando el jugador pulsa, y la carta la hace girar más despacio al subir de nivel.
--- Desde el nivel 2 se pulsa cuando se ve la cara buscada; en el 1 va demasiado rápida para nadie y se para sin mirar.
M.FRENTE = 'agua' -- la cara de delante da Agua y la de detrás HellSpirytus (comprobado en el juego)
local function lanzaMoneda(cara)
  local ini, visto
  return function()
    if J.espera() ~= 'moneda' then return end
    ini = ini or os.clock()
    local w, delante = J.puesto('WB_CoinFlip_C'), nil
    if w then local ok, v = pcall(function() return w['IsCurrentFront?'](w) end); if ok and type(v) == 'boolean' then delante = v end end
    if cara and delante ~= nil and os.clock() - ini < 6 then
      local quiero = (cara == M.FRENTE)
      -- Se espera a verla entrar: así queda media vuelta de margen para pulsar.
      local entra = delante == quiero and visto == not quiero
      visto = delante
      if not entra then return REPITE end
    end
    if M.diario then M.diario({ moneda = tostring(delante), busco = cara, seg = math.floor((os.clock() - ini) * 1000) }) end
    M.tecla('IA_Common_Next'); M.mete(1500, M.hasta(15000))
  end
end

function M.usa(carta, num, cara)
  exige('carta')
  local p, s = J.progreso(), J.partida()
  local cual, total, desde
  local mano = J.lista(p.CurrentSkillItems); total = #mano
  for i, c in ipairs(mano) do if not cual and c.ItemName:ToString() == carta then cual = i end end
  if not cual then error({ no = 'No tienes la carta ' .. tostring(carta) .. '.' }) end
  if not s:CanUseTrick(mano[cual], {}) then error({ no = 'La carta ' .. carta .. ' no se puede usar ahora: mira la ebriedad que pide.' }) end
  local l = {}
  local function mete(...) for _, x in ipairs({ ... }) do l[#l + 1] = x end end
  mete(marca(carta, total, nil, cual)); mete(2500, M.hasta(12000, 0.6),
    function()
      if J.espera() == 'vaso_de_carta' then
        -- Dos manos y Campana pasan un momento por aquí antes de pedir los vasos (visto en el juego): se espera a que avance.
        if not num then desde = desde or os.clock(); if os.clock() - desde < 8 then return REPITE end
          M.nota('La carta pide elegir un vaso.'); return end
        M.mete(clicVaso(num)); M.mete(300, deja('vaso_de_carta', 2000), insiste('vaso_de_carta', num), 2200, M.hasta(carta == 'Rompevasos' and 40000 or 12000, 0.8))
      end
    end,
    function() M.mete(lanzaMoneda(cara)) end)
  return l
end
function M.elige_vaso(num) exige('vaso_de_carta', 'vaso'); local que = J.espera(); local l = { clicVaso(num) }; l[#l + 1] = 300; l[#l + 1] = deja(que, 2000); l[#l + 1] = insiste(que, num); l[#l + 1] = 2200; l[#l + 1] = M.hasta(40000, 1.2); return l end

-- ---- el bar -----------------------------------------------------------------------------------
local function objeto(id)
  for _, o in ipairs(J.lista(uno('BCS_SearchModeSubsystem').InteractObjects)) do if o.InteractPointID == id and not o.bHidden then return o end end
end
local function gira(x, y, z) -- vuelve la vista hacia un punto
  local c = uno('PlayerCameraManager'):GetCameraLocation()
  x, y, z = x - c.X, y - c.Y, z and z - c.Z or 0
  -- El juego guarda este nombre a veces con minúscula, según el arranque: se dan los dos.
  local alto = math.deg(math.atan(z, math.sqrt(x * x + y * y)))
  uno('BP_PlayerController_MainGame_C'):SetControlRotation({ Pitch = alto, pitch = alto, Yaw = math.deg(math.atan(y, x)), Roll = 0 })
end
--- El menú de pausa (Esc) detiene el juego entero. Si quien juega lo dejó abierto y pide algo, se pulsa «Volver» antes de empezar.
function M.enPausa() return J.puesto('WB_GameMenu_C') ~= nil end
function M.sinMenu(l)
  if not M.enPausa() then return l end
  local r = { function() M.nota('Cierro el menú de pausa, que estaba abierto.') end, M.boton('Volver') }; r[#r + 1] = 1200
  for _, x in ipairs(l) do r[#r + 1] = x end
  return r
end
--- Anda hasta ponerse delante de algo del bar y lo usa. Si se atasca, rodea: pasos de lado cada vez más largos, a un lado y a otro.
--- Con `suave`, si no llega lo apunta y sigue con lo demás.
local DESDE = { { 110, 0 }, { 95, 40 }, { 95, -40 }, { 150, 0 }, { 60, 0 }, { 130, 65 }, { 130, -65 } } -- distancia y ángulo desde los que se prueba a mirarlo
local DEL_BAR = { [3] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [13] = true, [16] = true, [17] = true, [31] = true }
-- Un conejo no tiene delante ni detrás, y puede estar tras la barra: se busca alrededor un sitio libre desde el que se vea.
-- Detrás de la barra se llega andando (visto en el juego), pero el rodeo es largo y a veces no sale.
local function juntoAlConejo(o, l, yo, p, vez)
  local pc, n = uno('PlayerController'), 0
  if l.X < -450 or l.Y < -500 or l.Z < 0 then return false end -- los del cuarto y el baño, andando
  for _, d in ipairs({ 100, 130, 70 }) do for a = 0, 330, 30 do
    local x, y = l.X + math.cos(math.rad(a)) * d, l.Y + math.sin(math.rad(a)) * d
    if x > -240 and x < 420 and y > -420 and y < 120 and yo:K2_TeleportTo({ X = x, Y = y, Z = p.Z }, yo:K2_GetActorRotation()) then
      local q = yo:K2_GetActorLocation()
      if math.abs(q.X - x) + math.abs(q.Y - y) < 60 and pc:LineOfSightTo(o, { X = 0, Y = 0, Z = 0 }, false) then n = n + 1; if n == vez then return true end end
    end
  end end
  yo:K2_TeleportTo({ X = p.X, Y = p.Y, Z = p.Z }, yo:K2_GetActorRotation())
  return false
end
function M.ve(id, suave)
  exige('bar')
  local ini, ux, uy, cuando, hastaLado, mirando
  local lado, rodeos, prueba, mirado, via, saltos = 1, 0, 1, nil, nil, 0
  local k = math.min(M.velocidad, 1.5) -- andando deprisa y con pocos fotogramas se pasaría de largo
  local function para(p)
    mirando = os.clock() + 0.7 / k
    if M.diario then M.diario({ ve = id, prueba = prueba, x = math.floor(p.X), y = math.floor(p.Y) }) end
    return REPITE
  end
  M.usado, M.fallo = nil, nil
  return { function() M.ritmo(k) end, function()
    local o = objeto(id); if not o then M.ritmo(); error({ no = 'No está a la vista el objeto ' .. tostring(id) .. '.' }) end
    local t = os.clock()
    if M.enPausa() then ini = nil; return REPITE end -- quien juega abrió el menú de pausa a medio camino: se espera a que lo cierre
    ini = ini or t
    if o.bIsFocused then M.ritmo(); M.usado = id; M.mete(200, function() M.tecla('IA_Interact') end, 1200, M.hasta(12000)); return end
    if t - ini > (tonumber(suave) or suave and 25 or 40) or rodeos > 10 or prueba > #DESDE then
      M.ritmo()
      M.fallo = id; if suave then M.nota('No consigo llegar al objeto ' .. id .. '.'); return end
      error({ no = 'No consigo llegar a ese objeto.' })
    end
    local l = o:K2_GetActorLocation()
    -- Idea de ENJERUNIEH: en vez de andar, un salto hasta delante del objeto. Solo a lo que se alcanza andando desde la barra; nunca a través de una puerta.
    local conejo = o:GetClass():GetFName():ToString():find('Rabbit') ~= nil
    if conejo and not mirando and M.velocidad > 1 and M.saltos ~= false and saltos < 4 then
      saltos = saltos + 1
      local yo = uno('BP_Player_Search_C'); local p = yo:K2_GetActorLocation(); p = { X = p.X, Y = p.Y, Z = p.Z }
      if p.X > -450 and p.Z > 0 and juntoAlConejo(o, l, yo, p, saltos) then
        mirando = t + 0.7; prueba = 0
        if M.diario then M.diario({ salto = id, vez = saltos }) end
      else saltos = 4 end
      return REPITE
    end
    if not conejo and not mirando and M.velocidad > 1 and M.saltos ~= false and saltos < 4 and DEL_BAR[id] then
      saltos = saltos + 1
      local yo = uno('BP_Player_Search_C'); local p = yo:K2_GetActorLocation()
      local g = math.rad((o:K2_GetActorRotation().Yaw or 0) + (o.bInteractOnlyFromFront and o.InteractFrontYawOffset or 0))
      local d = DESDE[saltos]; g = g + math.rad(d[2])
      if math.abs(p.X - l.X) < 1000 and yo:K2_TeleportTo({ X = l.X + math.cos(g) * d[1], Y = l.Y + math.sin(g) * d[1], Z = p.Z }, yo:K2_GetActorRotation()) then
        mirando = t + 0.5; prueba = 0
        if M.diario then M.diario({ salto = id, vez = saltos }) end
      end
      return REPITE
    end
    if mirando then
      gira(l.X, l.Y, l.Z)
      if t < mirando then return REPITE end
      mirando, prueba, ux = nil, prueba + 1, nil; return REPITE
    end
    local g = math.rad((o:K2_GetActorRotation().Yaw or 0) + (o.bInteractOnlyFromFront and o.InteractFrontYawOffset or 0))
    local d = DESDE[prueba]; g = g + math.rad(d[2])
    local dx, dy = l.X + math.cos(g) * d[1], l.Y + math.sin(g) * d[1]
    local p = uno('BP_Player_Search_C'):K2_GetActorLocation()
    if (p.X - dx) ^ 2 + (p.Y - dy) ^ 2 < 1600 then return para(p) end
    if via then -- por el hueco de delante de la barra, donde empieza el jugador, se llega a todas partes
      if p.X ^ 2 + (p.Y - 30) ^ 2 < 3600 then via = nil else dx, dy = 0, 30 end
    end
    gira(dx, dy)
    if hastaLado then
      if t < hastaLado then M.tecla('IA_Move', lado, rodeos > 3 and -0.4 or 0.1); return REPITE end
      hastaLado, ux = nil, nil
    end
    if not ux or math.abs(p.X - ux) + math.abs(p.Y - uy) > 4 then ux, uy, cuando = p.X, p.Y, t end
    if t - cuando > 0.4 then
      -- Atascado cerca: puede que ya se alcance desde aquí. Si no, se rodea.
      if (p.X - l.X) ^ 2 + (p.Y - l.Y) ^ 2 < 40000 and mirado ~= prueba then mirado = prueba; return para(p) end
      rodeos = rodeos + 1; lado = -lado
      if rodeos == 2 or rodeos == 6 then via = true
        -- Tras saltar a un alma se puede quedar encajado: se vuelve de un salto al hueco donde empieza el jugador, y de ahí andando.
        local yo = uno('BP_Player_Search_C')
        if M.velocidad > 1 and M.saltos ~= false and math.abs(p.X) < 1000 and math.abs(p.Y) < 1000 and math.abs(l.X) < 1000 then
          local va = yo:K2_TeleportTo({ X = 0, Y = 30, Z = p.Z }, yo:K2_GetActorRotation()); ux = nil
          if M.diario then M.diario({ salto = 'centro', va = va, desde = { math.floor(p.X), math.floor(p.Y) } }) end
          if va then via = nil; return REPITE end
        end
      end
      hastaLado = t + 0.5 * rodeos / k
      return REPITE
    end
    M.tecla('IA_Move', 0, 1)
    return REPITE
  end }
end
--- Vuelve a cargar la escena, para cuando el juego se queda parado. La ronda a medias empieza de nuevo desde lo guardado.
function M.recarga()
  return { function()
    local pc, G = uno('PlayerController'), StaticFindObject('/Script/Engine.Default__GameplayStatics')
    G:OpenLevel(pc, FName(G:GetCurrentLevelName(pc, true):ToString()), true, '')
  end, 6000, function() M.ritmo() end, M.hasta(40000) }
end
function M.continua() return { M.hasta(20000) } end
--- Pantalla de resultado, tras un final o quedarse sin velas: seguir con la partida.
function M.sigue(adentro)
  exige('resultado')
  -- Con la ventana minimizada los botones no acaban de aparecer: se le dice a la pantalla que siga.
  if adentro then return { function()
    for _, w in ipairs(todos('WB_GameOver_C')) do if w:IsInViewport() then
      local bien = pcall(function() w['On Retry'](w) end)
      if M.diario then M.diario({ empujon = 'resultado', bien = bien }) end end end
  end, 1500, function()
    -- El fundido tampoco acaba solo; este aviso es el que vuelve a cargar la mesa (visto en el juego).
    for _, w in ipairs(todos('WB_GameOver_C')) do if w:IsInViewport() then pcall(function() w['Finished_831C0AB5426E5F91AFD42098EAB7C41C'](w) end) end end
  end, deja('resultado', 8000), 4000, M.hasta(30000) } end
  -- Tras «Seguir brindando» la partida se acaba y solo queda el botón de la izquierda, «Pantalla de Título».
  local der, izq = porNombre('NavButtonRight'), porNombre('NavButtonLeft')
  local function boton()
    local d, i = der(), izq()
    if i and (not d or i:IsBeingNavigated() and not d:IsBeingNavigated()) then return i end -- el derecho está, pero oculto: no recibe el foco
    return d
  end
  -- Aquí la tecla de aceptar no hace nada: el botón se pulsa directamente.
  return { function() local b = der(); if b then b:SetFocus() end end, 1000,
    function() local b = boton(); if b then b:OnButtonPressed(); b:OnButtonClicked(); b:OnButtonReleased() end end, deja('resultado', 8000), 4000, M.hasta(30000) }
end

return M
