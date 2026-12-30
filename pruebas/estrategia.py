# Lo que la calculadora no puede fallar.
import os
from lupa.lua54 import LuaRuntime
aqui=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L=LuaRuntime(unpack_returned_tuples=True); L.execute(f"package.path='{aqui}/mod/EnjeMCP/Scripts/?.lua;'..package.path")
L.execute('''
local E=require('estrategia')
local function c(t) local r={yo=5,limite=14,femme=10,tope=78,licores={5,1,1},nombres={'Helltequila','Hellmouth','Hellmouth'},mano={},vasos={}}; for k,v in pairs(t) do r[k]=v end; return r end
local function carta(n,nivel) return {nombre=n,nivel=nivel or 1,se_puede=true} end
local function mejor(t) return E.jugadas(c(t))[1] end
-- con el fuerte a la vista, se bebe otro
assert(mejor({vasos={[2]=5}}).vaso~=2)
-- a un paso del límite, mirar antes de beber vale más que beber a ciegas
local m=mejor({yo=9,limite=14,licores={5,5,1},nombres={'Helltequila','Helltequila','Hellmouth'},mano={carta('Chequeo'),carta('Chequeo')}}); assert(m.nombre=='Chequeo',m.que)
-- nunca se cuenta como ganada una ronda en la que se llega al límite
assert(E.valor(14,90,c{})==0 and E.valor(3,80,c{})==1)
-- rebasar: ganar por poco vale menos que de sobra; Juicio final devuelve a Femme atrás
assert(E.valor(3,80,c{rebasar=10})==0.5 and E.valor(3,88,c{rebasar=10})==1 and E.valor(3,80,c{juicio=true})<1)
-- más límite, menos distancia y mejor mano valen más
assert(E.valor(5,10,c{limite=30})>E.valor(5,10,c{})); assert(E.valor(5,60,c{})>E.valor(5,10,c{})); assert(E.valor(5,10,c{},E.mano{carta('Rompevasos')})>E.valor(5,10,c{}))
-- los mundos suman uno y respetan lo que se ve
local s=0; for _,w in ipairs(E.mundos({5,1,1},{[1]=5})) do s=s+w.p; assert(w.v[1]==5) end; assert(math.abs(s-1)<1e-9)
-- Edicto: con agua en los vasos ajenos Femme sube
assert(mejor({edicto=true,licores={-3,-3,9},vasos={[3]=9},femme=77}).vaso~=3)
-- sin poder pagar cartas, solo se bebe
for _,j in ipairs(E.jugadas(c{mano={carta('Chequeo')},cartas_max=0})) do assert(j.tipo=='beber') end
''')
print('estrategia: bien')
L.execute('''
local E,A=require('estrategia'),require('jugador')
-- un 1 bendecido hasta 5 no es el 5 del reparto; uno tapado y bendecido sigue contando
for _,w in ipairs(E.mundos({5,1,1},{[1]=5},nil,{[1]=5})) do assert(w.v[1]==5 and w.v[2]+w.v[3]==6) end
local hay25; for _,w in ipairs(E.mundos({5,1,1},{},nil,{[1]=5})) do assert(w.v[1]==5 or w.v[1]==25); hay25=hay25 or w.v[1]==25 end; assert(hay25)
-- ronda 17: el juego aún enseña 5 tras la segunda Bendición; no se bebe ese vaso
local op={}; local function e(a,b) return {turno=21,espera='carta',yo={ebriedad=59,limite=65},femme={ebriedad=74,limite=78},monedas=466,truco_de_femme={activos={{nombre='Juicio final'},{nombre='Niebla mental'}}},
 licores={{graduacion=5,nombre='Satavodka'},{graduacion=1,nombre='Lucifabsinthe'},{graduacion=1,nombre='Asmoretto'}},vasos={{vaso=1,graduacion=a},{vaso=2,graduacion=b},{vaso=3}},mano={}} end
local x=e(1); A.bendice(x,op,1,5); x=e(1,5); A.bendice(x,op); assert(x.vasos[1].graduacion==5)
A.bendice(x,op,1,5); x=e(5,5); local c=A.cuenta(x,x.truco_de_femme.activos,op); assert(c.vasos[1]==25,c.vasos[1]); assert(E.jugadas(c)[1].vaso~=1)
x=e(25,5); c=A.cuenta(x,x.truco_de_femme.activos,op); assert(c.vasos[1]==25)
x=e(5,5); x.turno=22; c=A.cuenta(x,x.truco_de_femme.activos,op); assert(c.vasos[1]==5 and not op.bend)
''')
print('bendiciones: bien')
