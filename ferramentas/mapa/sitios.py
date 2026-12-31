import json
from geo import *
B='/home/user/oakhaven-mundo-vfx/data/'
LJ=json.load(open(B+'lugares.json')); RJ=json.load(open(B+'regras.json'))
CASA={'paul':'calcada nau ermida aldeia','portagem':'portagem cruz areal','costa':'moinho farol valas','arcos':'arcosmar lago bandeiras abobada porta',
'breu':'breu carvao cabana','lancas':'lancas dentes cerco estalagem','cinza':'abadia torre','roxo':'urzes castelo','papoila':'rubral arco legiao','azul':'vidral espelho nome',
'lumes':'lumes mina','reis':'reis colosso','brasa':'brasal fornalha','ermo':'covil corrente','ossario':'ossada deitado','penedia':'vermelha crista boca','outono':'carvalhosa folhas carvalho escada',
'lua':'altalua velas estrela lobos','cascatas':'santo dragoes anjo','fontes':'vertedora ninfeu','olhos':'milolhos poco','sorvedouro':'sorvo pendentes','laminas':'espadas trespassada montante',
'pontes':'prometida guardioes','marca':'penhalta','serra':'corvos gigante','bruma':'barbas escarpa esporao','neve':'convento','geada':'muralhas agulha','prumo':'monolito saloes','ilhas':'suspensas cais'}
COL={'col0':'costa','col1':'ossario','col2':'olhos','col3':'penedia','col4':'sorvedouro','col5':'laminas','col6':'cascatas','col7':'fontes','col8':'pontes','col9':'prumo','col10':'geada','col11':'ilhas','col12':'bruma'}
FIXO={'desembarque':(2120,3850),'travessia':(2105,3660),'portagem':(2060,3370),'calcada':(2060,2560)}
decl=np.hypot(*np.gradient(gaussian_filter(H,2),P)); ok=(H>1.5)&~AGUA&(decl<.6)
livre=edt(ok)*P; mapa=np.zeros((N,N)); SIT={}
nomes={l['id']:l for l in LJ['lugares']}
def poe(i,nome,r,tipo):
    if i in FIXO: x,z=FIXO[i]
    else:
        g=(DONO==IDS.index(r))&(livre>10); d=np.full((N,N),1e9)
        for v in SIT.values(): d=np.minimum(d,np.hypot(xx-v[1],zz-v[2]))
        c=np.hypot(xx-REG[r][1],zz-REG[r][2]); n=np.minimum(d,330)-c*.22-decl*130+rng.random((N,N))*20; n[~g]=-1e9
        a,b=np.unravel_index(n.argmax(),n.shape); assert g[a,b],(i,r,g.sum()); x,z=b*P,a*P
    SIT[i]=(nome,float(x),float(z),tipo,r)
CID={'portagem','penhalta','rubral','vidral','altalua','carvalhosa'}
for i in FIXO: poe(i,nomes[i]['nome'],'portagem','C' if i in CID else 'F')
for r,s in CASA.items():
    for i in s.split():
        if i not in SIT: poe(i,nomes[i]['nome'],r,'C' if i in CID else 'F')
falta=set(nomes)-set(SIT); assert not falta,falta
for c in RJ['colegios']: poe(c['id'],c['nome'],COL[c['id']],'K')
for r in RJ['bocas']: poe('boca_'+r,'Masmorra: '+LJ['regioes'][r],r,'M')
SIT['se']=('Sé dos Afogados',2060.,2130.,'S','lagoa')
print(len(nomes),'lugares',len(RJ['colegios']),'casas',len(RJ['bocas']),'masmorras')
# estradas: caminho mais barato em grelha de 16 m
G=256; h=gaussian_filter(H,2)[::4,::4]; ag=(MAR|AGUA)[::4,::4]; usada=np.zeros((G,G),bool); EST=[]
def vai(a,b,ponte=9.):
    s=(int(a[1]//16),int(a[0]//16)); t=(int(b[1]//16),int(b[0]//16)); D={s:0}; V={}; q=[(0,s)]
    while q:
        d,u=heapq.heappop(q)
        if u==t: break
        if d>D[u]: continue
        for i,j in ((0,1),(1,0),(0,-1),(-1,0),(1,1),(1,-1),(-1,1),(-1,-1)):
            v=(u[0]+i,u[1]+j)
            if not(0<=v[0]<G and 0<=v[1]<G): continue
            l=16*(1.414 if i and j else 1); g=abs(h[v]-h[u])/l
            c=l*(1+(g*7)**2)*(ponte if ag[v] else 1)*(.45 if usada[v] else 1)
            if d+c<D.get(v,1e18): D[v]=d+c; V[v]=u; heapq.heappush(q,(d+c,v))
    o=[t]
    while o[-1]!=s: o.append(V[o[-1]])
    for v in o: usada[v]=True
    p=np.array([(v[1]*16+8,v[0]*16+8) for v in o[::-1]],float); p[0]=a[:2]; p[-1]=b[:2]
    for _ in range(3): p[1:-1]=(p[:-2]+2*p[1:-1]+p[2:])/4
    EST.append(p); return p
xz=lambda i:SIT[i][1:3]
TRONCO=['desembarque','travessia','portagem','abadia']
for a,b in zip(TRONCO,TRONCO[1:]): vai(xz(a),xz(b))
ligados=['portagem','abadia']; resto=[i for i in SIT if i not in TRONCO and i not in('se','calcada')]
while resto:
    d,i,j=min((np.hypot(SIT[i][1]-SIT[j][1],SIT[i][2]-SIT[j][2]),i,j) for i in resto for j in ligados); vai(xz(j),xz(i)); ligados.append(i); resto.remove(i)
km=sum(np.hypot(*np.diff(p,axis=0).T).sum() for p in EST)/1000; print('estradas km (com troços partilhados)',round(km,1))
CALC=np.array([(2062,2790),(2060,2560),(2056,2330),(2060,2210),(2060,2060),(2050,1900),(2020,1700),(1990,1590)],float)
np.savez_compressed('mundo4.npz',H=H.astype('f4'),dono=DONO.astype('u1')); json.dump({k:v for k,v in SIT.items()},open('sitios.json','w'),ensure_ascii=False)
import pickle
C=sum(W[i][...,None]*np.array(REG[k][5],float) for i,k in enumerate(IDS))
pickle.dump(dict(H=H,C=C,AGUA=AGUA,MAR=MAR,DONO=DONO,SIT=SIT,EST=EST,CALC=CALC,REG=REG),open('t.pkl','wb'))
