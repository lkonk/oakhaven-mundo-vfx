from monta0 import *
for f in lug+rec:
    if f.tipo!='C' and f.id!='calcada': pegada(f)
# ---------- sítios próprios: Portagem, cidades, Sé, Calçada
wx=lambda i:w2(SIT[i][1],SIT[i][2])
def plano(x,z,r,h,fora):
    global H
    d=np.hypot(GX-x,GZ-z)+carta(40,int(abs(x)+abs(z))%97)*5; H=H+(h-H)*(1-ss(r,r+fora,d))
PORT=(-260.,288.); 
MAPA=dict(portagem=dict(x=PORT[0],z=PORT[1],y=9.0))
plano(PORT[0],PORT[1]+6,74,9.0,70)
SE=w2(2060,2130); SEY=15.0
d=np.hypot(GX-SE[0],GZ-SE[1])+carta(26,3)*22; alvo=np.where(d<104,SEY+carta(30,5)*.6,np.minimum(H,SEY+3)); H=np.where(d<190,H+(alvo-H)*(1-ss(96,112,d))*1.,H)
H=np.where((d>=104)&(d<190),np.minimum(H,SEY+1+carta(30,6)*5),H)
MAPA['se']=dict(x=SE[0],z=SE[1],y=SEY)
CAL=np.array([w2(*p) for p in T['CALC']])
RIO=np.zeros((N,N)); RNIV=np.full((N,N),-99.); RIOS=[]
pts=[];niv=[];lar=[]
for nome,(l,h,lg) in RL.items():
    l=np.array([w2(*p) for p in l]); h=np.where(h>250,250+(h-250)*.58,h); lv=h-3+1.0; RIOS.append((nome,l,lv,lg)); pts.append(l); niv.append(lv); lar.append(np.full(len(l),float(lg)))
from scipy.spatial import cKDTree
RP=np.vstack(pts); RNV=np.concatenate(niv); RLG=np.concatenate(lar); RT=cKDTree(RP)
drio,ir=RT.query(np.c_[GX.ravel(),GZ.ravel()]); drio=drio.reshape(N,N); ir=ir.reshape(N,N); RNIV=RNV[ir]; RLAR=RLG[ir]
leito=(drio<RLAR+3)&(H<RNIV+.3)
molhado=(H<.4)|leito
# ---------- onde fica cada lugar: perto do desenho, na volta que melhor assenta
postos=[(PORT[0],PORT[1],85.),(SE[0],SE[1],150.)]
grd=np.hypot(*np.gradient(gaussian_filter(H,1),P)); terra_d=edt(~molhado)*4
def assenta(f,cand,folga=14,dist=.10,estr=None):
    m=f.m; q=f.d<1; best=None; po=np.array(postos)
    vk=[]
    for k in range(4):
        pe=rk(q,k); ho=rk(f.ho,k); a,b=np.where(pe); s=np.random.default_rng(1).permutation(len(a))[:260]; vk.append((a[s]-m,b[s]-m,ho[a[s],b[s]]))
    for (x,z,c0) in cand:
        x=sx(x); z=sz(z); i=int((x-X0)/4); j=int((z-Z0)/4); R=max(f.R,min(f.ext,f.R*1.5))
        if not(m*0+16<i<N-17 and 16<j<N-17): continue
        dd=np.hypot(po[:,0]-x,po[:,1]-z)-po[:,2]-R-folga
        if dd.min()<0: continue
        for k in range(4):
            a,b,ho=vk[k]; jj=np.clip(j+a,0,N-1); ii=np.clip(i+b,0,N-1); hn=H[jj,ii]
            if f.mar: dy=0.; e=np.abs(hn-ho).mean()*2+(((hn<-.75)!=(ho<-.75)).mean())*30
            else:
                if molhado[jj,ii].mean()>.02: continue
                dy=float(np.median(hn-ho)); 
                if f.lago: dy=max(dy,2.5)
                dy=max(dy,1.6-ho.min()) if not f.lago else dy
                e=np.abs(hn-ho-dy).mean()+.5*np.percentile(np.abs(hn-ho-dy),90)
            e+=c0*dist
            if best is None or e<best[0]: best=(e,x,z,k,dy)
    return best
def fixa(f,b):
    f.e,x,z,f.k,f.dy=b; f.c1=(x,z); postos.append((x,z,max(f.R,min(f.ext,f.R*1.5))))
def aplica(f,cor=6.,mn=20.,mx=84.):
    global H
    m=f.m; i=int((f.c1[0]-X0)/4); j=int((f.c1[1]-Z0)/4); d=rk(f.d,f.k); ho=rk(f.ho,f.k)+f.dy
    a0,a1=max(0,m-j),min(2*m+1,N-j+m); b0,b1=max(0,m-i),min(2*m+1,N-i+m); sl=(slice(j-m+a0,j-m+a1),slice(i-m+b0,i-m+b1)); d=d[a0:a1,b0:b1]; ho=ho[a0:a1,b0:b1]
    dh=gaussian_filter(np.abs(ho-H[sl]),2); s=np.clip(mn*.6+dh*2.6,mn,mx); w=1-ss(0,1,(d-cor)/s); w*=1-ss(4*m-24,4*m-4,np.hypot(*np.meshgrid((np.arange(b0,b1)-m)*4.,(np.arange(a0,a1)-m)*4.)))
    H[sl]=H[sl]*(1-w)+ho*w
    if f.lago: seco=(d>4)&(d<26)&(ho>f.dy-.75)|(d>=1)&(d<20); H[sl]=np.where(seco,np.maximum(H[sl],f.dy-.15),H[sl])
    PW[sl]=np.maximum(PW[sl],w); novo=w>PD[sl]; PD[sl]=np.where(novo,w,PD[sl]); PQ[sl]=np.where(novo,ORD[f.id],PQ[sl])
PW=np.zeros((N,N)); PD=np.zeros((N,N)); PQ=np.full((N,N),-1); ORD={k:i for i,k in enumerate(F)}; NOM=list(F)
lagoa=np.hypot(GX-SE[0],GZ-SE[1])
for i in CID[1:]: # a clareira das cidades em ruína
    x,z=wx(i); b=None
    for a in np.linspace(0,2*np.pi,24,False):
        for r in(0,30,60,90):
            u,v=sx(x+r*np.cos(a)),sz(z+r*np.sin(a)); q=np.hypot(GX-u,GZ-v)<66
            if molhado[q].any(): continue
            e=H[q].std()+r*.03
            if b is None or e<b[0]: b=(e,u,v,float(np.median(H[q])))
    f=F[i]; f.c1=(b[1],b[2]); f.k=2; f.dy=0; f.y=round(max(b[3],3),1); plano(b[1],b[2],62,f.y,46+b[0]*3); postos.append((b[1],b[2],72.)); MAPA[i]=dict(x=b[1],z=b[2],y=f.y); print('cidade',i,b)
F['portagem'].c1=(-260.,sz(288)); F['portagem'].k=2
F['calcada'].c1=tuple(np.round(w2(2060,2560))); F['calcada'].k=2
grd=np.hypot(*np.gradient(gaussian_filter(H,1),P))
for f in sorted([f for f in lug if f.c1 is None],key=lambda f:-f.R):
    x,z=wx(f.id); r=320 if f.mar or f.lago else 170; st=20 if f.mar or f.lago else 14; g=np.arange(-r,r+1,st); c=[(x+a,z+b,np.hypot(a,b)) for a in g for b in g if np.hypot(a,b)<=r]
    b=assenta(f,c) or assenta(f,[(x+a*2,z+b*2,np.hypot(a,b)*2) for a in g for b in g],4,.04)
    fixa(f,b); aplica(f); f.y=H[int((f.c1[1]-Z0)/4),int((f.c1[0]-X0)/4)]
print('lugares',len(lug),'custo',np.percentile([f.e for f in lug if hasattr(f,'e')],[50,90,100]).round(1),[(f.id,round(f.e)) for f in lug if getattr(f,'e',0)>14])
pickle.dump(dict(F=F,H=H,PW=PW,PQ=PQ,PD=PD,MAPA=MAPA,postos=postos,rec=[r.id for r in rec],lug=[l.id for l in lug],CAL=CAL,SE=SE,SEY=SEY,DONO=DONO,C=C,RIOS=RIOS,NOM=NOM),open(S+'a.pkl','wb'))
im=Image.fromarray((np.clip(gaussian_filter(H,0)/330,0,1)*255).astype('u1')); sh=np.gradient(H,4); s=np.clip(.6+(sh[1]*.7+sh[0]*.7)*.5,0.1,1); c=np.where((H<-.75)[...,None],np.array([60,90,110.]),C)*s[...,None]
Image.fromarray(c.clip(0,255).astype('u1')[::-1,::-1]).save(S+'a.jpg')
