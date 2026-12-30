import sys,itertools,time
from lupa.lua54 import LuaRuntime
L=LuaRuntime(unpack_returned_tuples=True); L.execute('Q='+sys.argv[2]); L.execute("package.path='/home/user/pukey/mod/EnjeMCP/Scripts/?.lua;'..package.path")
f=L.eval('''(function() local E=require('estrategia')
E.MONEDA={0,Q,Q,Q} return function(yo,lim,fe,tope,a,b,c,cartas,niv) local m={}; for n in cartas:gmatch('[^|]+') do m[#m+1]={nombre=n,nivel=niv[n] or 1,se_puede=true} end
 local r=E.jugadas({yo=yo,limite=lim,femme=fe,tope=tope,licores={a,b,c},nombres={},mano=m,vasos={},extra=0}); return r[1].valor,r[1].que end end)()''')
C=['Chequeo','Dos manos','Bendición del diablo','Campana del delirio','Paraíso e Infierno','Dopaje','Rompevasos']
def niv(yo):
  A=lambda t:sum(yo>=x for x in t) or 1
  return L.table_from({'Chequeo':A((1,13,25,37)),'Dopaje':A((1,13,25,37)),'Bendición del diablo':A((10,22,34,46)),'Campana del delirio':A((10,22,34,46)),'Dos manos':A((2,14,26,38)),'Paraíso e Infierno':A((2,14,26,38)),'Rompevasos':A((2,14,26,38))})
esc=[(12,32,45,78),(28,60,90,168),(48,80,110,168)]
rep=[((5,1,1),.408),((5,5,1),.334),((1,1,1),.166),((5,5,5),.091)]
i=int(sys.argv[1]); yo,lim,fe,tope=esc[i]; t0=time.time(); R=[]
def v(cs): return sum(p*f(yo,lim,fe,tope,*r,'|'.join(cs),niv(yo))[0] for r,p in rep)
base=v([]); solo={c:v([c]) for c in C}
print('escena',esc[i],'sin cartas %.3f'%base,{k:round(x-base,3) for k,x in solo.items()})
for n in ():
  for cs in itertools.combinations_with_replacement(C,n):
    if max(cs.count(c) for c in cs)>2: continue
    if time.time()-t0>50: break
    x=v(cs); R.append((x-base,x-max(solo[c] for c in cs),cs))
R.sort(reverse=True); print(len(R))
for r in R[:9]: print('%.3f (+%.3f sobre la mejor sola)'%r[:2],' + '.join(r[2]))

X=['Paraíso e Infierno','Bendición del diablo','Bendición del diablo','Campana del delirio']
print('cuatro',round(v(X)-base,3),'agua',round(v(X[:3])-base,3),'con chequeo',round(v(X[:2]+['Chequeo','Dos manos'])-base,3))
