# Cuenta en el diario del mod qué reparte el juego de verdad: licores, trucos y cartas que llegan. Uso: calibra.py diario.jsonl
import json,sys
from collections import Counter,defaultdict
lic=Counter(); esp=Counter(); tru=Counter(); n=0; robo=Counter(); ant=None; mons=[]
for l in open(sys.argv[1],encoding='utf8'):
    try:d=json.loads(l)
    except Exception:continue
    if 'botellas' in d:
        n+=1; act=tuple(sorted(t['nombre'] for t in d.get('trucos',[])))
        for b in d['botellas']: lic[b['graduacion'],b['nombre']]+=1
    if 'truco' in d:
        for t in d['truco']: tru[t['nombre']]+=1
        mons.append(d.get('cuesta'))
    e=d.get('turno')
    if e and e.get('mano') is not None:
        m=Counter(c['nombre'] for c in e['mano'])
        if ant and e.get('turno',1)>1:
            for c,k in (m-ant).items(): robo[c]+=k
        ant=m
tot=sum(lic.values())
print('repartos',n)
for (g,b),k in sorted(lic.items(),key=lambda x:(x[0][0],-x[1])): print('  %3s %-16s %4d %.2f'%(g,b,k,k/tot))
print('trucos',tru.most_common()); print('cartas nuevas entre turnos',robo.most_common())
