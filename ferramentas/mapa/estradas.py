"""Estradas, pontes, recantos e trilhos. Lê a.pkl, escreve b.pkl."""
import time; t0=time.time()
from monta0 import *
D=pickle.load(open(S+'a.pkl','rb')); globals().update({k:D[k] for k in('H','PW','PQ','PD','MAPA','CAL','SE','SEY','RIOS','NOM')}); F=D['F']; 
lug=[F[i] for i in D['lug']]; rec=[F[i] for i in D['rec']]
from scipy.spatial import cKDTree
RP=np.vstack([r[1] for r in RIOS]); RNV=np.concatenate([r[2] for r in RIOS]); RLG=np.concatenate([np.full(len(r[1]),float(r[3])) for r in RIOS]); RT=cKDTree(RP)
def rio_em(x,z): d,i=RT.query(np.c_[np.ravel(x),np.ravel(z)]); return d,RNV[i],RLG[i]
def alt(x,z,A=None): return map_coordinates(H if A is None else A,[(np.asarray(z)-Z0)/P,(np.asarray(x)-X0)/P],order=1,mode='nearest')
# caixas novas de todos os lugares, e a carta fina de paredes (1 m)
def caixas(f):
    b=f.bx
    if not len(b): return b
    a=np.array(f.vai(b[:,0],b[:,4])); c=np.array(f.vai(b[:,1],b[:,5])); return np.c_[np.minimum(a[0],c[0]),np.maximum(a[0],c[0]),b[:,2]+f.dy,b[:,3]+f.dy,np.minimum(a[1],c[1]),np.maximum(a[1],c[1]),b[:,6]]
MUR=np.zeros((4096,4096),bool)
def muros(f):
    c=caixas(f); f.cx=c
    if not len(c): return
    y=alt((c[:,0]+c[:,1])/2,(c[:,4]+c[:,5])/2); c=c[(c[:,3]>y+.45)&(c[:,2]<y+2.2)]
    a=np.clip(np.floor(np.c_[c[:,0]-X0,c[:,1]-X0,c[:,4]-Z0,c[:,5]-Z0]).astype(int),0,4095)
    for q in a: MUR[q[2]:q[3]+1,q[0]:q[1]+1]=True
for f in lug: 
    if f.tipo!='C' and f.id!='calcada': muros(f)
# ---------- grelha de caminhos: 8 m
G=512; c8=np.arange(G)*8.+4; XX,ZZ=np.meshgrid(X0+c8,Z0+c8); Hs=gaussian_filter(H,1); h8=alt(XX,ZZ,Hs); dr,nv,lg=[a.reshape(G,G) for a in rio_em(XX,ZZ)]
mol=(h8<.9)|((dr<lg+5)&(h8<nv+1.2)); mu8=binary_dilation(MUR,iterations=1).reshape(G,8,G,8).mean((1,3))
nuc=np.zeros((G,G)); 
OV=np.zeros((G,G),bool) # estrada velha dentro dos lugares: por aí é que se entra
for f in lug:
    if f.tipo=='C' or f.id=='calcada' or f.c1 is None: continue
    q=np.hypot(XX-f.c1[0],ZZ-f.c1[1]); m=q<f.R*1.05; a,b=f.volta(XX[m],ZZ[m]); v=OVIA[ok_(b),oi(a)]; OV[m]|=v<30; nuc[m]=np.where(v<30,0,1)
no=c=np.full((G,G),1.); no[mol]=11; no+=mu8*60; no+=nuc*1.6; no[(h8<-5)&(dr>lg+30)]=40; no[:4]=no[-4:]=99; no[:,:4]=no[:,-4:]=99
no[np.hypot(XX-SE[0],ZZ-SE[1])<150]=60 # a ilha da Sé só pela Calçada
I=np.arange(G*G).reshape(G,G); ei=[];ej=[];el=[]
for a,b in((0,1),(1,0),(1,1),(1,-1),(1,2),(2,1),(1,-2),(2,-1)):
    u=I[:G-a,max(0,-b):G-max(0,b)]; v=I[a:,max(0,b):G-max(0,-b)]; ei.append(u.ravel());ej.append(v.ravel());el.append(np.full(u.size,8*np.hypot(a,b)))
ei,ej,el=map(np.concatenate,(ei,ej,el)); g=np.abs(h8.ravel()[ei]-h8.ravel()[ej])/el; g=np.where(mol.ravel()[ei]|mol.ravel()[ej],0,g)
base=el*(1+(g*6.5)**2)*(no.ravel()[ei]+no.ravel()[ej])/2
usada=np.zeros(G*G,bool)
def grafo():
    w=base*np.where(usada[ei]&usada[ej],.35,1); return csr_matrix((np.r_[w,w],(np.r_[ei,ej],np.r_[ej,ei])),shape=(G*G,)*2)
cel=lambda x,z:int(np.clip((z-Z0)/8,0,G-1))*G+int(np.clip((x-X0)/8,0,G-1))
pt=lambda i:(XX.ravel()[i],ZZ.ravel()[i])
EST=[]
def alvo(f): # nó da estrada velha mais perto do centro, livre de paredes
    m=np.hypot(XX-f.c1[0],ZZ-f.c1[1]); a=m+np.where(OV,0,25)+mu8*300+(mol*60 if not f.lago else 0); a[m>f.R+8]=1e9; return int(a.argmin())
# troncos à mão: da ponte à Portagem, e a Calçada
PX,PZ=-260.,288.
N0=[(-324.,120.),(-322.,146.),(-306.,172.),(-280.,194.),(-262.,214.),(-260.,232.),(-260.,262.),(-260.,290.),(-260.,322.),(-260.,352.),(-262.,372.)]
CS=[(CAL[0][0],CAL[0][1])]
rede=[cel(*p) for p in N0]; 
sul=CAL[0]; norte=CAL[-1]
def liga(alv,nome):
    global rede
    d,p,o=dijkstra(grafo(),directed=False,indices=rede,return_predecessors=True,min_only=True); 
    i=min(alv,key=lambda q:d[alv[q]]); u=alv[i]; c=[u]
    while p[u]>=0: u=p[u]; c.append(u)
    c=c[::-1]; usada[c]=True; rede=rede+c; q=np.array([pt(v) for v in c]); return i,q
usada[rede]=True
i,q=liga({'sul':cel(*sul)},'sul'); q=np.vstack([q,[sul]]); EST.append(['tronco',q])
alvos={'norte':cel(*norte),**{f.id:alvo(f) if f.tipo not in'C' else cel(*f.c1) for f in lug if f.id not in('portagem','calcada')}}
fim={}
while alvos:
    i,q=liga(alvos,''); fim[i]=alvos.pop(i); 
    if i=='norte': q=np.vstack([q,[norte]])
    if len(q)>1: EST.append([i,q])
    if len(EST)%40==0: print(len(EST),round(time.time()-t0),flush=True)
# atalhos: onde dois lugares vizinhos estão longe pela estrada
from itertools import combinations
ids=[f.id for f in lug if f.id in fim]; gr=grafo(); ar=np.where(usada)[0]
w=base*np.where(usada[ei]&usada[ej],1,1e4); so=csr_matrix((np.r_[w,w],(np.r_[ei,ej],np.r_[ej,ei])),shape=(G*G,)*2)
dd=dijkstra(so,directed=False,indices=[fim[i] for i in ids]); pr=[]
for a,b in combinations(range(len(ids)),2):
    e=np.hypot(*(np.array(F[ids[a]].c1)-F[ids[b]].c1)); 
    if e<620: pr.append((dd[a,fim[ids[b]]]/e,a,b,e))
pr.sort(reverse=True); usados=[]
for r,a,b,e in pr:
    if len(usados)>=16: break
    if any(x in(ids[a],ids[b]) for u in usados for x in u): continue
    d,p=dijkstra(grafo(),directed=False,indices=fim[ids[a]],return_predecessors=True); u=fim[ids[b]]
    if d[u]>e*6: continue
    c=[u]
    while p[u]>=0: u=p[u]; c.append(u)
    c=c[::-1]; s=[]; 
    for v in c: # só os troços novos
        if usada[v]:
            if len(s)>1: EST.append(['atalho',np.array([pt(q) for q in s+[v]])])
            s=[v]
        else: s.append(v)
    usada[c]=True; usados.append((ids[a],ids[b]))
print('atalhos',usados)
EST.insert(0,['entrada',np.array(N0)])
print('estradas',len(EST),'km',round(sum(np.hypot(*np.diff(q,axis=0).T).sum() for _,q in EST)/1000,1),round(time.time()-t0))
pickle.dump(dict(EST=EST,MUR=np.packbits(MUR),fim=fim,F=F,D=D),open(S+'b0.pkl','wb'))
