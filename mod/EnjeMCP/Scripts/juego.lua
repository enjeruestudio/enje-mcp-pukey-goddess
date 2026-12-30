-- Leer el juego: solo cuenta lo que el jugador tiene a la vista.
local J = {}

-- Un objeto vacío hace caer el juego al pedirle el nombre, y pcall no lo evita: hay que mirarlo antes.
local function vale(o) return o ~= nil and o:IsValid() end
local function nombre(o) return vale(o) and o:GetFName():ToString() or '?' end
J.vale, J.nombre = vale, nombre

--- Lista de los objetos vivos de una clase.
function J.todos(clase)
  local r = {}
  for _, o in ipairs(FindAllOf(clase) or {}) do if vale(o) then r[#r + 1] = o end end
  return r
end
local todos = J.todos
function J.uno(clase) local o = FindFirstOf(clase); return vale(o) and o or nil end
local uno = J.uno

local function lista(a, f) local r = {}; for i = 1, #a do local x = a[i]; if vale(x) then r[#r + 1] = f and f(x) or x end end; return r end
J.lista = lista

function J.puesto(clase)
  for _, w in ipairs(todos(clase)) do if w:IsInViewport() and w:IsVisible() then return w end end
end

--- Textos a la vista cuyo dueño o nombre contenga `que`.
function J.textos(que)
  local r = {}
  for _, c in ipairs({ 'TextBlock', 'RichTextBlock' }) do for _, w in ipairs(todos(c)) do if w:IsVisible() then
    local a = w
    for _ = 1, 2 do if vale(a) then a = a:GetOuter() end end
    local de = nombre(a) .. '/' .. nombre(w)
    if not que or de:find(que) then local ok, s = pcall(function() return w:GetText():ToString() end); if ok and s and s ~= '' then r[#r + 1] = { de = de, texto = s } end end
  end end end
  return r
end

function J.partida() return uno('BCS_MainGameSubsystem') end
function J.progreso() return uno('BCS_PlayerProgressSubsystem') end

--- Nivel de la carta (0 a 3): sube con la ebriedad, según los umbrales de la propia carta.
local function rango(c, ebriedad)
  local r = 0
  for i = 1, #c.RankRequiredAlcohol do if ebriedad >= c.RankRequiredAlcohol[i] then r = i - 1 end end
  return r
end

--- Qué hace la carta en cada nivel, leído del juego: sirve también para cartas que lleguen con una actualización.
function J.efectos(c)
  local r = {}
  c.SkillDataMap:ForEach(function(_, s) s:get().RankDataMap:ForEach(function(k, d) r[#r + 1] = { nivel = k:get(), hace = d:get().SkillDescriptionMain:ToString() } end) end)
  table.sort(r, function(a, b) return a.nivel < b.nivel end)
  return r
end

local function carta(c, ebriedad)
  local s, fuera = J.partida(), {}
  local e = J.efectos(c)
  local nv = rango(c, ebriedad)
  local r = { nombre = c.ItemName:ToString(), nivel = nv + 1, hace = (e[nv + 1] or e[1] or {}).hace, se_puede = s:CanUseTrick(c, fuera) and true or false, pide = c.RankRequiredAlcohol[1] or c.RequiredAlcohol }
  if c.bIsFaceDown then return { nombre = 'boca abajo', se_puede = r.se_puede } end
  if c.bIsSealed then r.sellada = true end
  return r
end

local function describe(c) if not vale(c) then return nil end; local e = J.efectos(c)[1]; return { nombre = c.ItemName:ToString(), hace = e and e.hace } end

function J.vaso(pos)
  local g = J.partida().GlassPlacementHandler
  if vale(g) then for _, x in ipairs(lista(g.GlassesOnBoard)) do if g:GetDisplayIndex(x) == pos then return x end end end
end

function J.activa(que)
  for _, h in ipairs(todos('BCS_MainGameStateAbility')) do if h.bIsActive and nombre(h:GetClass()):find(que) then return true end end
end

function J.dialogo()
  local d = uno('BCS_DialogueSubsystem')
  if not d then return '', false end
  return d.CurrentDialogueText:ToString(), d:IsWaitingForNext()
end

local VENTANAS = { 'BCS_TutorialDialogWidget', 'BCS_ItemGetWidget', 'BCS_SoulResultWidget', 'BCS_SoulTrickResultWidget', 'BCS_FamTrickHelpDialogWidget', 'BCS_TipsListWidget' }

--- Al acabar el nivel 4 se responde bebiendo uno de los vasos de la mesa, cada uno con su rótulo.
function J.rotulos()
  local toca = false
  for _, i in ipairs(todos('CBS_ScriptInstance')) do if vale(i.CurrentCommand) and nombre(i.CurrentCommand:GetClass()):find('WaitSelectGlass') then toca = true end end
  if not toca then return nil end
  local r = {}
  for pos = -1, 3 do local x = J.vaso(pos); if x and x:CanSelect() and x.GlassLabel:ToString() ~= '' then r[#r + 1] = { texto = x.GlassLabel:ToString():gsub('%s+', ' '), vaso = pos + 2 } end end
  return r[1] and r or nil
end

--- Qué espera el juego del jugador ahora; nil si va a lo suyo.
function J.espera()
  if J.puesto('WB_Setting_Confirm_C') then return 'opciones' end -- una pregunta de sí o no, por encima de todo
  if J.puesto('WB_Boot_C') then return 'logo' end
  for _, c in ipairs(VENTANAS) do if J.puesto(c) then return 'ventana', c end end
  if J.puesto('BCS_ChoiceListWidget') then return 'opciones' end
  if J.puesto('WB_Title_C') then return 'titulo' end
  if J.activa('DrawCard') and J.puesto('BCS_HandCardsWidget') then
    for _, t in ipairs(J.textos('TextBox_Right')) do if t.texto:find('%d+/%d+') then return 'descartar' end end
  end
  if J.puesto('WB_GameOver_C') then return J.puesto('WB_Choise_C') and 'resultado' or nil end -- tras un final: seguir la partida o ir al título
  if J.puesto('WB_Choise_C') and J.puesto('WB_CommonDialogue_ForSearch_C') then return 'alma' end -- beber o no un alma del bar
  if J.puesto('WB_Choise_C') then return J.activa('SuggestChangeRules') and 'truco' or 'botellas' end
  local sel = uno('BCS_ActorSelectionSubsystem')
  local eligiendo = sel and sel:IsSelectionEnabled()
  if J.activa('SelectTrickCard') then
    if J.puesto('BCS_HandCardsWidget') then return 'carta' end
    if J.puesto('WB_CoinFlip_C') then return 'moneda' end
    if eligiendo then return 'vaso_de_carta' end
  end
  if J.activa('SelectGlassPlayer') and eligiendo then return 'vaso' end
  if J.puesto('WB_SearchMode_C') then
    if eligiendo then for i = -1, 3 do if J.vaso(i) then return 'vaso' end end end -- un trago con Femme fuera de la ronda
    local b = uno('BCS_SearchModeSubsystem')
    if b and not vale(b.CurrentInteractingObject) and not select(2, J.dialogo()) then return 'bar' end
  end
  if eligiendo and J.rotulos() then return 'opciones' end
end

local function precio(lado)
  for _, t in ipairs(J.textos('TextBox_UseCoin_' .. lado .. '_01')) do local x = tonumber(t.texto); if x then return x end end
end

J.precio = precio

--- Los botones con texto que se pueden pulsar.
function J.botones()
  local r = {}
  for _, w in ipairs(todos('BCS_TipsEntryButton')) do -- los títulos del tablón de notas
    if w:IsVisible() and vale(w.EntryText) then local t = w.EntryText:GetText():ToString(); if t ~= '' and not t:find('？') then r[#r + 1] = { texto = t, w = w } end end
  end
  for _, w in ipairs(todos('UINavComponent')) do
    if w:IsVisible() and vale(w.NavText) then local t = w.NavText:GetText():ToString(); if t ~= '' and t ~= 'Bloque de texto' then r[#r + 1] = { texto = t, w = w } end end
  end
  return r
end

function J.objetos()
  local s, r = uno('BCS_SearchModeSubsystem'), {}
  local yo = uno('BP_Player_Search_C'); yo = yo and yo:K2_GetActorLocation()
  for _, o in ipairs(lista(s.InteractObjects)) do
    local conejo = o:GetClass():GetFName():ToString():find('Rabbit') ~= nil
    local l = o:K2_GetActorLocation()
    local aqui = not yo or (l.X - yo.X) ^ 2 + (l.Y - yo.Y) ^ 2 < 640000 and (l.Z > 0) == (yo.Z > 0) -- lo del baño no cuenta desde la barra, ni al revés
    -- Desde el cuarto de Femme (al otro lado de la pared) solo se llega a lo suyo y a su puerta; desde el bar, al revés.
    if aqui and yo and yo.Z > 0 and (yo.X < -450) ~= (l.X < -450) and not o.bInteractOnlyFromFront then aqui = false end
    if aqui and yo and o.bInteractOnlyFromFront and #o.InteractPointData.RewardEffects > 0 then -- una puerta se abre por su lado
      local g = math.rad((o:K2_GetActorRotation().Yaw or 0) + (o.InteractFrontYawOffset or 0))
      aqui = math.cos(g) * (yo.X - l.X) + math.sin(g) * (yo.Y - l.Y) > 0
    end
    if aqui and not o.bHidden and (conejo or #o.InteractPointData.RewardEffects > 0) then
      local d = o.InteractPointData
      local e = { id = o.InteractPointID, accion = o:GetInteractActionText():ToString() }
      if o.bIsInteracted then e.usado = true end
      if conejo then e.conejo = true end
      if d.RewardChoiceTitle:ToString() ~= '' then e.alma = d.RewardChoiceTitle:ToString(); e.dice = d.RewardChoiceDescriptionMain:ToString(); e.cuesta = d.RequiredCoin end
      r[#r + 1] = e
    end
  end
  return r
end

function J.estado()
  local r = {}
  r.espera, r.ventana = J.espera()
  if r.espera == 'logo' then return r end
  if r.espera == 'titulo' then r.botones = {}; for _, b in ipairs(J.botones()) do r.botones[#r.botones + 1] = b.texto end; return r end
  if r.espera == 'descartar' then for _, t in ipairs(J.textos('TextBox_Right')) do r.sobran = r.sobran or tonumber(t.texto:match('%d+/(%d+)')) end end
  local s, p = J.partida(), J.progreso()
  r.dialogo = J.dialogo()
  if r.dialogo == '' then r.dialogo = nil end
  if p then r.monedas, r.nivel, r.velas, r.rondas_ganadas = p.CurrentCoins, p.CurrentGameLevel, p.CurrentLP, p.CurrentLevelWinCount end
  if s and vale(s.Player) and vale(s.Bartender) then
    local yo, ella = s.Player.DrinkerStatus, s.Bartender.DrinkerStatus
    r.yo = { ebriedad = yo.AlcoholCurrent, limite = yo.AlcoholMax }
    r.femme = { ebriedad = ella.AlcoholCurrent, limite = ella.AlcoholMax }
    if r.espera ~= 'bar' then
      r.turno = s.CurrentTurn
      r.truco_de_femme = { progreso = s.FamRuleGauge, de = s:GetFamRuleGaugeMax(), activos = lista(s.CurrentFamSkills, describe) }
      r.mano = lista(p.CurrentSkillItems, function(c) return carta(c, yo.AlcoholCurrent) end)
      r.licores = lista(s.DrinkDeck, function(d) local t = d.Description:ToString(); return { nombre = d.DrinkName:ToString(), graduacion = d.Alcohol, especial = d.bIsSpecial or nil, hace = t ~= '' and t or nil } end)
      local g = s.GlassPlacementHandler
      if vale(g) then
        -- Solo se cuenta el contenido si el vaso está abierto a la vista. bIsKnownToPlayer no vale: también lo tienen los tapados.
        r.vasos = lista(g.GlassesOnBoard, function(x) local pos = g:GetDisplayIndex(x); return { vaso = pos + 2, licor = x.bIsOpenedToPlayer and vale(x.DrinkData) and x.DrinkData.DrinkName:ToString() or nil, graduacion = x.bIsOpenedToPlayer and vale(x.DrinkData) and x.DrinkData.Alcohol or nil } end)
        table.sort(r.vasos, function(a, b) return a.vaso < b.vaso end)
        if #r.vasos == 0 then r.vasos = nil end
      end
    end
  end
  if r.espera == 'botellas' then
    r.cambiar_cuesta = precio('Left')
    for _, t in ipairs(J.textos('CoinBonus')) do r.premio = tonumber((t.texto:gsub('[^%d]', ''))) end
  elseif r.espera == 'alma' then
    r.alma = { cuesta = precio('Right') }
    for _, t in ipairs(J.textos('WB_CommonDialogue_ForSearch_C')) do
      if t.de:find('Text_Heading$') then r.alma.nombre = t.texto elseif t.de:find('Text_Sub$') then r.alma.hace = t.texto end
    end
  elseif r.espera == 'truco' then
    r.cambiar_cuesta = precio('Left')
    r.propone = { describe(s.LastSuggestedFamSkill), describe(s.LastSuggestedFamSkillPartner) }
  elseif r.espera == 'bar' then
    local b = uno('BCS_SearchModeSubsystem')
    r.busquedas, r.gano, r.objetos = b.CurrentCanSearchCount, b.bIsWon, J.objetos()
  end
  if r.espera == 'opciones' or r.espera == 'ventana' then
    r.botones = {}; for _, b in ipairs(r.espera == 'opciones' and not J.puesto('BCS_ChoiceListWidget') and J.rotulos() or J.botones()) do r.botones[#r.botones + 1] = b.texto end
    r.textos = {}; for _, t in ipairs(J.textos()) do if not t.de:find('Score') and not t.de:find('Operate') and not t.de:find('KeyGlyph') and not t.de:find('Board') and not t.de:find('Coin') and not t.de:find('Round') and not t.de:find('Rule') then r.textos[#r.textos + 1] = t.texto end end
  end
  return r
end

--- Todo lo que el juego trae cargado, con el texto que enseña al jugador.
function J.catalogo()
  local r = { cartas = {}, trucos_de_femme = {}, licores = {}, almas = {}, llaves = {} }
  local vistos = {}
  local function nuevo(o) local k = nombre(o); if k:find('^Default') or not k:find('^DA_') or vistos[k] then return false end; vistos[k] = true; return true end
  for _, c in ipairs(todos('BCS_FamSkillItemDataAsset')) do if c.bIsEnabled and nuevo(c) then
    r.trucos_de_femme[#r.trucos_de_femme + 1] = { id = c.SkillItemID, nombre = c.ItemName:ToString(), hace = (J.efectos(c)[1] or {}).hace, desde_ebriedad_de_femme = c.RequiredFamAlcoholPercent } end end
  for _, c in ipairs(todos('BCS_SkillItemDataAsset')) do if c.bIsEnabled and nuevo(c) then
    local pide = {}; for i = 1, #c.RankRequiredAlcohol do pide[i] = c.RankRequiredAlcohol[i] end
    r.cartas[#r.cartas + 1] = { id = c.SkillItemID, nombre = c.ItemName:ToString(), pide = pide, niveles = J.efectos(c) } end end
  for _, d in ipairs(todos('BCS_DrinkDataAsset')) do if d.bIsEnabled and nuevo(d) then
    r.licores[#r.licores + 1] = { id = d.DrinkID, nombre = d.DrinkName:ToString(), graduacion = d.DefaultAlcohol ~= 0 and d.DefaultAlcohol or d.Alcohol, especial = d.bIsSpecial, hace = d.Description:ToString() } end end
  local a = uno('BCS_SoulSubsystem')
  if a then
    local function saca(t, f) for i = 1, #t do local x = t[i]; if x.get then x = x:get() end; if vale(x) then f(x) end end end
    saca(a:GetAllSouls(), function(x)
      local p, q, c = x.PassiveEffect, x.NextRoundEffect, x.AppearCondition
      r.almas[#r.almas + 1] = { id = x.SoulID:ToString(), nombre = x.SoulName:ToString(), dice = x.DescriptionMain:ToString(), hace = x.DescriptionSub:ToString(), al_aceptar = x.AcceptDescription:ToString(), cuesta = x.RequiredCoin, tienes = a:GetSoulAcquiredCount(x.SoulID), aguante = p.AlcoholMaxBonus, cambios_gratis = p.FreeChangeCountBonus, mano = p.HandLimitBonus,
        ronda_siguiente = { aguante = q.AlcoholMaxBonus, cambios_gratis = q.FreeChangeCountBonus, cartas = q.DrawSkillItemCount, monedas_por = q.CoinGainedMultiplier }, desde_nivel = c.MinGameLevel }
    end)
    saca(a:GetAllKeyItems(), function(x) r.llaves[#r.llaves + 1] = { id = x.KeyItemID:ToString(), nombre = x.KeyItemName:ToString(), hace = x.Description:ToString(), la_tienes = a:HasKeyItem(x.KeyItemID) } end)
  end
  return r
end

--- Los logros, tal como los lleva el juego. Solo se leen: conseguirlos es cosa de jugar.
function J.logros()
  local a = uno('BCS_AchievementSubsystem'); if not a then return nil end
  local function de(x) return x.get and x:get() or x end
  local r = { logros = {}, cuentas = {}, desactivados = a:IsAchievementDisabled() }
  local d = a:GetDefinitions()
  for i = 1, #d do local id = de(d[i]).ID; r.logros[i] = { nombre = a:GetDisplayName(id):ToString(), pista = a:GetDescription(id):ToString(), conseguido = a:IsUnlocked(id) } end
  local c = a:GetStatDefinitions()
  for i = 1, #c do local id = de(c[i]).ID; r.cuentas[id:ToString()] = a:GetStatValue(id) end
  return r
end

return J
