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
