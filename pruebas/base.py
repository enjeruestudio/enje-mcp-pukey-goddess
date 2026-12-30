import sys, json, os, tempfile
from lupa.lua54 import LuaRuntime
aqui=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L=LuaRuntime(); S=aqui+'/mod/EnjeMCP/Scripts'
L.execute('local n=0; function StaticFindObject() return { GetFrameCount=function() n=n+5; return n end } end')
L.execute(f"package.path='{S}/?.lua;'..package.path")
t=tempfile.mkdtemp(); base=t+'/PUKEY_GODDESS_SHOT_TRICK/EnjeMcp'; os.makedirs(base)
L.execute(f"os.getenv=function() return '{t}' end; LoopInGameThreadWithDelay=function(_,f) pasos=pasos or {{}}; pasos[#pasos+1]=f; paso=function() for _,g in ipairs(pasos) do g() end end end; print=function() end")
def orden(o): json.dump(o,open(base+'/orden.json','w'))
def resp(): return json.load(open(base+'/respuesta.json')) if os.path.exists(base+'/respuesta.json') else None
orden({'n':1,'orden':'version'}); L.execute(open(S+'/main.lua').read())
L.execute('paso()'); assert resp() is None, 'una orden vieja no se cumple'
orden({'n':2,'orden':'version'}); L.execute('paso()'); assert resp()['da']['version'], resp()
orden({'n':3,'orden':'nada'}); L.execute('paso()'); assert 'No conozco' in resp()['no']
orden({'n':4,'orden':'probar','con':{'lua':'return {a="ñ\\n\\"x", b={1,2.5}, c=true, d={}}'}}); L.execute('paso()'); assert resp()=={'n':4,'da':{'a':'ñ\n"x','b':[1,2.5],'c':True,'d':{}}}, resp()
orden({'n':5,'orden':'probar','con':{'lua':'error("uy")'}}); L.execute('paso()'); assert resp()['dudoso'], resp()
open(base+'/orden.json','w').write('{"n":6,"ord'); L.execute('paso()'); assert resp()['n']==5
J=L.require('json')[0] if isinstance(L.require('json'),tuple) else L.require('json')
assert J.escribir(J.leer('{"a":[],"b":[1,{"c":"\\ud83c\\udf77"}],"e":null,"f":-1.5e3}'))=='{"a":[],"b":[1,{"c":"🍷"}],"f":-1500}', J.escribir(J.leer('{"a":[]}'))
# cola de acciones: contesta una sola vez, al acabar, y avisa de lo que no se puede
L.execute('''FindAllOf=function() return nil end; FindFirstOf=function() return {IsValid=function() return false end} end
local O,M=require('ordenes'),require('manos'); vueltas=0
O.larga=function() return {pasos={function() vueltas=vueltas+1; if vueltas<5 then return M.REPITE end end, function() M.mete(function() M.nota('fin') end) end}} end''')
orden({'n':7,'orden':'larga'}); L.execute('paso()'); assert resp()['n']==5, 'no contesta antes de acabar'
for _ in range(9): L.execute('paso()')
assert resp()['n']==7 and resp()['da']['dicho']==['fin'], resp()
orden({'n':8,'orden':'beber','con':{'vaso':1}}); L.execute('paso()'); assert 'no toca' in resp()['no'], resp()
orden({'n':9,'orden':'estado'}); L.execute('paso()'); assert resp()['n']==9 and 'da' in resp(), resp()
print('base: bien')
