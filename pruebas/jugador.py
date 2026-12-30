# El jugador contra un juego de mentira que sigue el mismo orden de estados que el de verdad.
import os
from lupa.lua54 import LuaRuntime
aqui=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L=LuaRuntime(); L.execute(f"package.path='{aqui}/mod/EnjeMCP/Scripts/?.lua;'..package.path; FindAllOf=function() end FindFirstOf=function() return {{IsValid=function() return false end}} end")
L.execute('local n=0; function StaticFindObject() return { GetFrameCount=function() n=n+5; return n end } end')
r=L.execute('''
local J,M,A=require('juego'),require('manos'),require('jugador')
local function nuevo() return {espera='botellas',turno=0,yo={ebriedad=2,limite=14},femme={ebriedad=2,limite=78},monedas=551,cambiar_cuesta=0,truco_de_femme={activos={}},
  licores={{graduacion=5},{graduacion=1},{graduacion=1}},vasos={{vaso=1},{vaso=2},{vaso=3}},mano={{nombre='Campana del delirio',se_puede=false},{nombre='Chequeo',se_puede=true},{nombre='Enfriamiento',se_puede=true}}} end
local e, hechas = nuevo(), {}
J.estado=function() return e end; J.espera=function() return e.espera end
local function di(t) hechas[#hechas+1]=t end
local fin, recarga; recarga=function() end
local function turno() e.turno=e.turno+1; e.espera='botellas'; e.vasos={{vaso=1},{vaso=2},{vaso=3}}; e.cambiar_cuesta=0; if fin then fin() end end
M.hasta=function() return function() end end
M.seguir=function(c) return {function() di((c and 'cambia ' or 'sigue ')..e.espera); if e.espera=='truco' then e.espera='botellas' elseif c then e.cambiar_cuesta=e.cambiar_cuesta+30 else e.espera='carta' end end} end
M.bebe=function(n) return {function() di('bebe '..n); turno() end} end
M.elige_vaso=function(n) return {function() di('vaso '..n) end} end
M.usa=function(n,v) return {function() di('usa '..n); assert(n~='Enfriamiento'); for i,x in ipairs(e.mano) do if x.nombre==n then table.remove(e.mano,i) break end end; if n=='Chequeo' then e.vasos[v].graduacion=1 end end} end
M.recarga=function() return {function() di("recarga"); recarga() end} end
M.descarta=function(l) return {function() di('descarta '..table.concat(l,',')); for _,n in ipairs(l) do for i,x in ipairs(e.mano) do if x.nombre==n then table.remove(e.mano,i) break end end end; e.espera='botellas' end} end
local function corre(op) local res; hechas={}; M.empieza(A.juega(op),function(d,no) res={d,no} end); local t0=os.clock(); while not res and os.clock()-t0<8 do M.avanza() end; assert(res,'no acaba'); assert(not res[2],res[2]); return table.concat(res[1],' | ') end
do local function m(l,v) return {turno=3,mano=l,vasos=v} end; local function b(n) return {nombre='Bendición del diablo',se_puede=true,nivel=n} end
local PI={nombre='Paraíso e Infierno',se_puede=true,nivel=1}
assert(not A.hacia99(m({b(2),b(2)},{{vaso=1,graduacion=9}}))); assert(A.hacia99(m({b(2),b(2),b(2)},{{vaso=1},{vaso=2,graduacion=9}})).vaso==2)
assert(A.hacia99(m({b(2),b(2)},{{vaso=1},{vaso=2,graduacion=9}})).nombre=='Bendición del diablo'); A.memo99=nil
assert(A.hacia99(m({b(3),b(3),PI},{{vaso=1,graduacion=5},{vaso=2}})).nombre=='Paraíso e Infierno'); assert(not A.hacia99(m({PI},{{vaso=1}}))) end
do local function b(n) return {nombre='Bendición del diablo',se_puede=true,nivel=n} end; local ch={nombre='Chequeo',se_puede=true}
local T={activos={{nombre='Triple'}}}; local function v3() return {{vaso=1},{vaso=2},{vaso=3}} end
A.memo99=nil; assert(A.hacia99({turno=4,mano={b(2),b(2),ch},vasos=v3(),licores={{graduacion=5},{graduacion=1},{graduacion=1}},truco_de_femme=T}).nombre=='Chequeo')
assert(A.hacia99({turno=4,mano={b(2),b(2)},vasos=v3(),licores={{graduacion=5},{graduacion=5},{graduacion=5}},truco_de_femme=T}).nombre=='Bendición del diablo'); A.memo99=nil
assert(not A.hacia99({turno=4,mano={b(1),b(1),ch},vasos=v3(),licores={{graduacion=5},{graduacion=1},{graduacion=1}},truco_de_femme=T})) end
do local function b(n) return {nombre='Bendición del diablo',pide=10,se_puede=true,nivel=n} end; local ch={nombre='Chequeo',se_puede=true}
local function q(yo,mano,lic,hay,cu) return {espera='botellas',turno=9,nivel=3,yo={ebriedad=yo,limite=71},femme={ebriedad=30,limite=78},monedas=hay or 900,cambiar_cuesta=cu or 0,mano=mano,licores=lic,vasos={{vaso=1},{vaso=2},{vaso=3}},truco_de_femme={activos={}}} end
local M5,H5,H1={nombre='Mamontreau',graduacion=5},{nombre='Helltequila',graduacion=5},{nombre='Hellmouth',graduacion=1}
assert(A.botellas(q(48,{b(4),b(4)},{H5,H1,H1}),{vaso99=true})==false) -- el fallo del turno 33: tenía 5 x 5 x 5 y cambió las botellas
assert(A.botellas(q(48,{b(4),b(4)},{H1,H1,H1}),{vaso99=true})==true); assert(A.botellas(q(20,{b(1)},{H5,H1,H1}),{vaso99=true})==true)
assert(A.botellas(q(20,{b(1)},{M5,H1,H1}),{vaso99=true})==false); assert(A.botellas(q(20,{b(1)},{H5,H1,H1},100,30),{vaso99=true})==false)
local t=q(48,{b(4),b(4)},{H5,H1,H1}); t.espera='carta'; A.memo99=nil; local j=A.jugada(t,{vaso99=true}); assert(j.nombre=='Bendición del diablo'); t.mano={b(4)}; local k=A.jugada(t,{vaso99=true}); assert(k.nombre=='Bendición del diablo' and k.vaso==j.vaso); A.memo99=nil
local t=q(20,{b(1),ch},{M5,H1,H1}); t.espera='carta'; assert(A.jugada(t,{vaso99=true}).nombre=='Chequeo'); t.vasos[2]={vaso=2,graduacion=5,licor='Mamontreau'}; local j=A.jugada(t,{vaso99=true}); assert(j.tipo=='beber' and j.vaso==2)
t.espera='truco'; t.propone={{nombre='Niebla mental'}}; t.cambiar_cuesta=200; assert(A.truco(t,{vaso99=true})==true) end
do local ch={nombre='Chequeo',se_puede=true,nivel=1}; local L3={{graduacion=5},{graduacion=1},{graduacion=5}}
local function en(lim,yo,mano,act,vasos) return {espera='carta',turno=5,nivel=4,yo={ebriedad=yo,limite=lim},femme={ebriedad=3,limite=30},monedas=100,mano=mano,licores=L3,vasos=vasos or {{vaso=1},{vaso=2},{vaso=3}},truco_de_femme={activos=act or {}}} end
local BF={{nombre='Bendición de Femme'}}
local function enf(p) return {nombre='Enfriamiento',se_puede=true,nivel=1,pide=p} end
assert(A.jugada(en(1,0,{enf(-1)}),{limite0=true}).nombre=='Enfriamiento'); assert(A.jugada(en(4,2,{enf(2)}),{limite0=true}).nombre~='Enfriamiento')
assert(A.jugada(en(9,2,{ch},BF),{limite0=true}).nombre=='Chequeo'); local j=A.jugada(en(9,2,{},BF,{{vaso=1,graduacion=5},{vaso=2,graduacion=1},{vaso=3}}),{limite0=true}); assert(j.tipo=='beber' and j.vaso==2)
local z=en(4,2,{},nil,{{vaso=1},{vaso=2,graduacion=1},{vaso=3}}); z.nivel=2; z.velas=1; local B={tipo='beber',vaso=1}; assert(A.revienta(z,1)==1 and A.revienta(z,2)==0)
assert(A.salvaVela(z,{limite0=true},B)); assert(not A.salvaVela(z,{limite0=true,inicio=7},B)); z.velas=0; assert(A.salvaVela(z,{limite0=true,inicio=7},B)); assert(not A.salvaVela(z,{limite0=true},{tipo='beber',vaso=2})); assert(not A.salvaVela(z,{},B))
local y=en(3,0,{enf(2)}); y.nivel=2; y.espera='botellas'; y.cambiar_cuesta=60; y.vasos=nil; y.licores={{graduacion=5},{graduacion=1},{graduacion=1}}; assert(A.botellas(y,{limite0=true})==true); y.licores[1].graduacion=1; assert(A.botellas(y,{limite0=true})==false); y.licores[1].graduacion=5; y.yo.ebriedad=2; assert(A.botellas(y,{limite0=true})==false)
y.espera='carta'; y.yo.ebriedad=1; y.mano={enf(2),ch}; y.mano[1].se_puede=false; y.vasos={{vaso=1},{vaso=2},{vaso=3}}; assert(A.jugada(y,{limite0=true}).nombre=='Chequeo'); y.vasos[1].graduacion=5; assert(A.jugada(y,{limite0=true}).vaso==2)
y.vasos[1].graduacion=1; local q=A.jugada(y,{limite0=true}); assert(q.tipo=='beber' and q.vaso==1)
local h=en(28,4,{{nombre='Dos manos',se_puede=true,nivel=1,pide=2},ch}); h.nivel=2; assert(A.jugada(h,{limite0=true}).nombre=='Dos manos'); local t=en(9,2,{}); t.propone=BF; t.cambiar_cuesta=0; assert(not A.truco(t,{limite0=true}))
A.sinLimite=true; A.limite=4; assert(A.interes('Alma bendecida',100,50)==98 and A.interes('Alma de alguien Ⅰ',900,50)==0); A.limite=15; assert(A.interes('Alma bendecida',900,50)==0); A.limite=34; assert(A.interes('Alma compasiva',900,50)==0); A.historia=true; assert(A.interes('Alma compasiva',900,50)==95); A.limite=33; assert(A.interes('Alma compasiva',900,50)==0); A.historia=nil; A.sinLimite=nil; A.limite=nil end
assert(A.aCero(90,30)==true and A.aCero(90,0)==true and A.aCero(65,30,25)==false and A.aCero(20,30,25)==false and A.aCero(500,60,3)==true)
do local C,t,ok=870,0,false; math.randomseed(7); while t<200 and not ok do t=t+1; local c=0; while true do local P=({10,18,25,31,39,16,50})[math.random(7)]; if C==0 then ok=true break end; if A.aCero(C,c,P) then C=C-c; c=c+30 else C=C+P break end end end; assert(ok,'no llega a cero'); di('cero en '..t) ; turnosCero=t end
local seguidos=0
local a=corre({turnos=2,rebasar=10,alSeguir=function() seguidos=seguidos+1 end}); assert(e.turno==2 and seguidos==2,a)
-- descartar: lo primero, Enfriamiento
e.espera='descartar'; e.mano={}; for i=1,8 do e.mano[i]={nombre=i==4 and 'Enfriamiento' or 'Chequeo',se_puede=true} end
corre({turnos=1}); assert(hechas[1]=='descarta Enfriamiento',hechas[1])
-- la ronda acaba
fin=function() e.espera='ventana' end; local b=corre({turnos=9}); assert(b:find('espera ventana'),b); fin=nil
-- parar
e=nuevo(); fin=function() A.para=true end; local t=e.turno; corre({turnos=9}); assert(e.turno==t+1); fin=nil
-- juego parado
e=nuevo(); e.espera=nil; local c=corre({turnos=3}); assert(c:find('parado'),c); assert(hechas[1]=='recarga')
-- parado y recargado: sigue jugando
e=nuevo(); e.espera=nil; A.recargas=0; recarga=function() e=nuevo() end; corre({turnos=1}); assert(e.turno==1)
-- ganada y con una escena larga: no se recarga
e=nuevo(); e.femme.ebriedad=80; e.espera=nil; A.recargas=0; corre({turnos=1}); assert(#hechas==0)
-- una acción a destiempo no para la partida
e=nuevo(); local bebeBien,falla=M.bebe,true; M.bebe=function(n) if falla then falla=false; error({no='no toca'}) end; return bebeBien(n) end; local d=corre({turnos=1}); assert(e.turno==1 and d:find('Miro otra vez')); M.bebe=bebeBien
-- Dos manos a medias: el vaso ya elegido no se repite sin fin, y si nada sirve se para
do local antes=M.elige_vaso; local puesto={[1]=true}
e=nuevo(); e.espera='vaso'; M.elige_vaso=function(n) return {function() di('vaso '..n); if puesto[n]==nil then turno() end end} end; corre({turnos=1}); assert(hechas[1]=='vaso 1' and hechas[2]=='vaso 2' and #hechas<=5,table.concat(hechas,'|'))
e=nuevo(); e.espera='vaso'; M.elige_vaso=function(n) return {function() di('vaso '..n) end} end; local x=corre({turnos=1}); assert(x:find('No consigo elegir'),x); assert(#hechas<=9)
M.elige_vaso=antes end
-- consejo
e=nuevo(); assert(A.consejo(e).cambiar~=nil); e.espera='carta'; assert(#A.consejo(e).jugadas>1); e.espera='bar'; e.objetos={}; assert(A.consejo(e)==nil)
return a''')
print('jugador: bien\n'+str(r))
