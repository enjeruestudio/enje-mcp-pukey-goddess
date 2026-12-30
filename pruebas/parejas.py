# Mide cuánto suma cada pareja de cartas en rondas simuladas. Uso: parejas.py segundos [limite femme tope]
import sys,os,time,json,itertools
from concurrent.futures import ProcessPoolExecutor as P
from lupa.lua54 import LuaRuntime
aqui=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
C=['Chequeo','Dos manos','Rompevasos','Paraíso e Infierno','Campana del delirio','Bendición del diablo','Dopaje','Enfriamiento','Shot de reinicio','Beso vomitivo']
LIM=int(sys.argv[2]) if len(sys.argv)>2 else 26; FEM=int(sys.argv[3]) if len(sys.argv)>3 else 45; TOPE=int(sys.argv[4]) if len(sys.argv)>4 else 78
def mide(a):
    mano,tanda=a
    L=LuaRuntime(unpack_returned_tuples=True); L.execute(f"package.path='{aqui}/mod/EnjeMCP/Scripts/?.lua;{aqui}/pruebas/?.lua;'..package.path; FindAllOf=function() end FindFirstOf=function() end print=function() end; simula=require('simula')")
    f=L.eval("function(m,i) local op={limite=%d,gratis=1,yo=%d,femme=%d,tope=%d,monedas=300,mano={}}; for n in m:gmatch('[^,]+') do op.mano[#op.mano+1]=n end; math.randomseed(i); local g=simula(op); return g and 1 or 0 end"%(LIM,min(15,LIM//3),FEM,TOPE))
    return mano,sum(f(','.join(mano),tanda*100+i) for i in range(5)),5 # las mismas semillas para todas las manos
if __name__=='__main__':
    # Por tandas de 5 rondas por mano, hasta agotar el tiempo: el resultado sale siempre, con lo que haya dado tiempo a medir.
    fin=time.time()+float(sys.argv[1]); M=[()]+[(c,) for c in C]+([] if os.environ.get('SOLAS') else list(itertools.combinations_with_replacement(C,2))); S={m:[0,0] for m in M}; t=0
    # ACUMULA=archivo.json suma lo medido en otras pasadas y sigue con semillas nuevas.
    guarda=os.environ.get('ACUMULA')
    if guarda and os.path.exists(guarda):
        d=json.load(open(guarda)); t=d['t']
        for k,v in d['S'].items(): S[tuple(x for x in k.split(',') if x)]=v
    with P(int(os.environ.get('N','4'))) as p:
        while time.time()<fin:
            for m,g,n in p.map(mide,[(m,t) for m in M]): S[m][0]+=g; S[m][1]+=n
            t+=1; print('tanda',t,int(fin-time.time()),file=sys.stderr,flush=True)
    if guarda: json.dump({'t':t,'S':{','.join(m):v for m,v in S.items()}},open(guarda,'w'))
    R={m:(g/n,n) for m,(g,n) in S.items()}
    b=R[()][0]; print('sin nada %.3f (n=%d)'%R[()])
    for c in C: print('%-22s %+.3f'%(c,R[(c,)][0]-b))
    out=[(R[m][0]-b,R[m][0]-R[(m[0],)][0]-R[(m[1],)][0]+b,m) for m in M if len(m)==2]
    for t,s,m in sorted(out,reverse=True): print('%+.3f  sinergia %+.3f  %s + %s'%(t,s,*m))
