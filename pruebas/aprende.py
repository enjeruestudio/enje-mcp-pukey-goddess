# Juega rondas simuladas y ajusta con ellas lo que vale cada situación (E.W). Uso: aprende.py segundos [archivo de pesos]
import sys,os,json,time,random,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from concurrent.futures import ProcessPoolExecutor as P
from lupa.lua54 import LuaRuntime
aqui=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIM=int(os.environ.get('LIMITE','20')); TOPE=int(os.environ.get('TOPE','78')); YO=int(os.environ.get("YO","0")); FEM=int(os.environ.get("FEM","0"))
CARTAS=['Rompevasos','Paraíso e Infierno','Campana del delirio','Bendición del diablo','Dopaje','Enfriamiento','higado']
NOM=['base','lm','lf','m','f','monedas','q1','q2','q3','d1','d2']+CARTAS
def rasgos(a):
    m,f,c,q,d=a[:,0],a[:,1],a[:,2],a[:,3],a[:,4]
    return np.column_stack([np.ones(len(a)),np.log(m/12),np.log(f/77),m-12,f-77,c-300,q>=1,q>=2,np.maximum(q-2,0),d>=1,np.maximum(d-1,0)]+[a[:,5+i] for i in range(7)]).astype(float)
def tanda(a):
    pesos,seg,semilla,fijo=a
    L=LuaRuntime(unpack_returned_tuples=True); L.execute(f"package.path='{aqui}/mod/EnjeMCP/Scripts/?.lua;{aqui}/pruebas/?.lua;'..package.path; FindAllOf=function() end FindFirstOf=function() end print=function() end")
    if pesos: L.execute("local W=require('estrategia').W; "+' '.join(f"W['{k}']={v}" for k,v in pesos.items() if k[0]!='G')+" local G=require('jugador').G; "+' '.join(f'{k}={v}' for k,v in pesos.items() if k[0]=='G'))
    L.execute(f"math.randomseed({semilla}); simula=require('simula')")
    f=L.eval("function(yo,femme,mon,m,lim,tope) local op={limite=lim,tope=tope,cabe=lim>30 and 9 or 7,gratis=lim>14 and 1 or 0,apunta={},yo=yo,femme=femme,monedas=mon,mano={}}; for n in m:gmatch('[^,]+') do op.mano[#op.mano+1]=n end; local g,e,t=simula(op); return g and 1 or 0,e,t,table.concat(op.apunta,';') end")
    rnd=random.Random(semilla); fin=time.time()+seg; X=[];Y=[];g=[]
    while time.time()<fin:
        # Para aprender se empieza en cualquier punto; para medir, siempre desde el principio.
        if fijo: s=(YO,FEM,900,'',LIM,TOPE)
        else: lim=rnd.randint(14,60); tope=rnd.choice([48,66,72,78,78,108,138,168,168]); s=(rnd.randint(lim//3,lim-2),rnd.randint(0,tope-1),rnd.randint(0,900),','.join(rnd.choices(['Chequeo','Dos manos']+CARTAS[:6],[4,2,1,1,1,1,1,1],k=rnd.randint(0,6))),lim,tope)
        r=f(*s); g.append((r[0],r[2],r[1]))
        for l in r[3].split(';'): X.append([float(z) for z in l.split()]); Y.append(r[0])
    return X,Y,g
def juega(pesos,seg,fijo,sem=0):
    with P(4) as p: R=list(p.map(tanda,[(pesos,seg,sem*10+i+1,fijo) for i in range(4)]))
    return np.array(sum((r[0] for r in R),[])),np.array(sum((r[1] for r in R),[])),np.array(sum((r[2] for r in R),[]))
def ajusta(X,Y):
    F=rasgos(X); mu=np.zeros(F.shape[1]); esc=F.std(0)+1e-9; esc[0]=1; Z=F/esc; w=np.zeros(Z.shape[1]); reg=np.full(len(w),1.0); reg[0]=0
    for _ in range(40):
        p=1/(1+np.exp(-np.clip(Z@w,-30,30))); H=(Z*(p*(1-p))[:,None]).T@Z+np.diag(reg)+1e-6*np.eye(len(w)); w-= np.linalg.solve(H,Z.T@(p-Y)+reg*w)*0.9
    w=w/esc; r={k:round(float(v),5) for k,v in zip(NOM,w)}
    for k in ('q1','q2','q3','d1','d2')+tuple(CARTAS): r[k]=max(0,r[k])
    # Carta cualquiera que se roba al beber: casi la mitad son Chequeo y una quinta parte Dos manos.
    r['roba']=round(.45*(r['q1']+r['q2'])/2+.2*r['d1']+.04*r['Campana del delirio']+.03*r['Paraíso e Infierno'],5); r['Beso vomitivo']=r['Rompevasos']
    return r
if __name__=='__main__':
    seg=float(sys.argv[1]); arch=sys.argv[2]; w=json.load(open(arch)) if os.path.exists(arch) else None
    if len(sys.argv)>3: # medir
        _,_,g=juega(w,seg,True,int(sys.argv[3])); n=len(g); p=g[:,0].mean(); print('mide',n,'gana %.3f ±%.3f'%(p,(p*(1-p)/n)**.5),'turnos %.1f femme %.0f'%(g[:,1].mean(),g[:,2].mean())); sys.exit()
    X,Y,g=juega(w,seg,False,random.randint(1,9999)); w=ajusta(X,Y); json.dump(w,open(arch,'w')); print(len(g),'partidas, ganadas',g[:,0].mean(),w)
