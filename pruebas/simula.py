import os,sys,time
from lupa.lua54 import LuaRuntime
aqui=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def corre(n,rebasar,semilla=1,antes="",limite=14):
    L=LuaRuntime(unpack_returned_tuples=True); L.execute(f"package.path='{aqui}/mod/EnjeMCP/Scripts/?.lua;{aqui}/pruebas/?.lua;'..package.path; FindAllOf=function() end FindFirstOf=function() end print=function() end")
    L.execute(antes); 
    L.execute(f"math.randomseed({semilla})")
    return L.execute(f"""local s=require('simula'); local g,o,t,f=0,0,0,0
      for i=1,{n} do local bien,ella,turnos=s({{rebasar={rebasar},limite={limite}}}); t=t+turnos; f=f+ella; if bien then g=g+1; if ella>=88 then o=o+1 end end end return g/{n},o/{n},t/{n},f/{n}""")
if __name__=='__main__':
    t=time.time(); n=int(sys.argv[1]) if len(sys.argv)>1 else 40
    for r in (0,10): print('rebasar',r,'gana %.2f  de sobra %.2f  turnos %.1f  Femme media %.0f'%corre(n,r),'%.0fs'%(time.time()-t))
