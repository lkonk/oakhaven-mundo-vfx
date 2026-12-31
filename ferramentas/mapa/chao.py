"""Cores do chão, cartas, plantas, fitas de rio, caixas e luzes. Lê b.pkl, escreve c.pkl e os binários."""
import time; t0=time.time()
from monta0 import *
from scipy.spatial import cKDTree
D=pickle.load(open(S+'b.pkl','rb')); F=D['F']; H=D['H']; PW,PQ,PD,NOM,VIA,MAPA,CAL,SE=[D[k] for k in('PW','PQ','PD','NOM','VIA','MAPA','CAL','SE')]; lug=[F[i] for i in D['lug']]; rec=[F[i] for i in D['rec']]
rg=np.random.default_rng(4242); DONO=flip(T['DONO']).astype(int)
VEL=W['nomes']; NOMES=VEL+['costa','portagem','paul','lancas','cinza','lagoa','serra','ermo','marca']; PRE={'neve','brasa','lumes','reis','roxo','papoila','azul','lua','outono'}
jn=lambda k:'m_'+k if k in PRE else k
passo=lambda q,s=1.:(lambda l:np.c_[np.interp(np.arange(0,l[-1]+s/2,s),l,q[:,0]),np.interp(np.arange(0,l[-1]+s/2,s),l,q[:,1])])(np.r_[0,np.cumsum(np.hypot(*np.diff(np.asarray(q,float),axis=0).T))])
alt=lambda x,z,A=H:map_coordinates(A,[(np.asarray(z)-Z0)/P,(np.asarray(x)-X0)/P],order=1,mode='nearest')
# fronteiras tremidas
wx_,wz_=carta(14,1)*46,carta(14,2)*46; DN=DONO[np.clip(np.round((GZ+wz_-Z0)/4).astype(int),0,N-1),np.clip(np.round((GX+wx_-X0)/4).astype(int),0,N-1)]
BIO=np.array([NOMES.index(jn(k)) for k in IDS],'u1')[DN]; h=np.hypot
AJ={'cidade':'miolo','miolo':'miolo'}
# ---------- cores
b=np.fromfile('/tmp/old_bio.bin','u1').reshape(ON,ON)[:-1:2,:-1:2]; vb=OVIA[:-1:2,:-1:2]>60; velha={n:np.asarray(Image.open(f'/tmp/old_{n}.png')).astype(float) for n in('chao','relva','rocha','flor')}
COR={}
for k in IDS:
    if jn(k) in VEL: s=(b==VEL.index(jn(k)))&vb; s=s if s.sum()>4 else b==VEL.index(jn(k)); COR[k]={n:velha[n][s].mean(0) for n in velha}
NV=dict(costa=([150,145,105,0],[160,190,112,150],[165,160,145,0],[250,238,205,60]),portagem=([116,108,78,0],[136,162,86,170],[135,130,122,0],[235,200,110,80]),paul=([72,84,58,0],[104,138,72,215],[95,108,92,0],[190,200,120,50]),
 lancas=([140,104,60,0],[198,166,70,190],[150,125,95,0],[240,120,70,90]),cinza=([108,102,104,0],[150,148,124,70],[120,118,124,0],[230,225,220,40]),lagoa=([70,84,84,0],[95,130,110,150],[84,98,108,0],[180,200,220,40]),
 serra=([108,114,100,0],[122,150,112,120],[122,126,132,0],[225,225,240,40]),ermo=([124,110,78,0],[164,168,86,180],[140,134,120,0],[236,214,120,90]),marca=([134,120,74,0],[178,180,82,180],[152,142,120,0],[240,190,90,90]))
for k,v in NV.items(): COR[k]={n:np.array(c,float) for n,c in zip(('chao','relva','rocha','flor'),v)}
def baixa(a): return a[:-1:2,:-1:2] # 1025 -> 512
um=[gaussian_filter((DN==i).astype('f4'),5) for i in range(len(IDS))]; so=sum(um); TX={}
r1,r2,r3=carta(60,11),carta(200,12,o=3),carta(24,13)
for n in('chao','relva','rocha','flor'):
    a=sum(u[...,None]*COR[k][n] for u,k in zip(um,IDS))/so[...,None]; m=1+(r1*.10+r2*.07)[...,None]*[1,1,1,0]; a=a*m
    if n=='relva': a[...,3]=a[...,3]*(1+r3*.45+r1*.3)
    if n=='flor': a[...,3]=a[...,3]*(1+r3*.9+r2*.5)
    if n=='chao': a[...,3]=np.where(a[...,3]>40,a[...,3]*(1+r1*.35),0); a[...,3]=np.maximum(a[...,3],250*ss(250,300,H+r1*26))
    TX[n]=baixa(a)
IP=ss(.45,.95,PD) # dentro dos lugares ficam as cores e as lajes antigas
FR=[F[i] for i in NOM]
def dos_velhos(x,z,q,img,m): # amostra a carta antiga (m metros por ponto) nos sítios transplantados
    r=np.zeros(x.shape+img.shape[2:]); 
    for i in np.unique(q[q>=0]):
        f=FR[i]; s=q==i; a,c=f.volta(x[s],z[s]); u=(a-OX)/m-.5; v=(c-OZ)/m-.5
        r[s]=np.stack([map_coordinates(img[...,k],[v,u],order=1,mode='nearest') for k in range(img.shape[2])],-1) if img.ndim==3 else map_coordinates(img,[v,u],order=1,mode='nearest')
    return r
x5,z5=np.meshgrid(X0+(np.arange(512)+.5)*8,Z0+(np.arange(512)+.5)*8); n5=lambda a:a[np.clip(((z5-Z0)/4).round().astype(int),0,N-1),np.clip(((x5-X0)/4).round().astype(int),0,N-1)]
TI=np.array([.75 if f.tipo in'LK' and f.id!='calcada' else 0. for f in FR]+[0.]); w5=n5(IP)*TI[n5(PQ)]; q5=np.where(w5>.02,n5(PQ),-1)
for n in TX: TX[n]=TX[n]*(1-w5[...,None])+dos_velhos(x5,z5,q5,velha[n],8.)*w5[...,None]; Image.fromarray(TX[n].clip(0,255).round().astype('u1'),'RGBA').save(S+n+'.png')
print('cores',round(time.time()-t0))
# ---------- estradas e lajes, 2 m por ponto
def risco(ls,tam=2048,s=2.):
    a=np.ones((tam,tam),bool); q=np.vstack([passo(l,1.) for l in ls]); i=((q[:,0]-X0)/s).astype(int); j=((q[:,1]-Z0)/s).astype(int); o=(i>=0)&(j>=0)&(i<tam)&(j<tam); a[j[o],i[o]]=False; return edt(a)*s
EL=[q for n,q,y,p in D['TR'] if not n.startswith('calcada') and n!='terreiro']; CA=[q for n,q,y,p in D['TR'] if n.startswith('calcada')]
x2,z2=np.meshgrid(X0+(np.arange(2048)+.5)*2,Z0+(np.arange(2048)+.5)*2); tr=zoom(r2,2,order=1)[:2048,:2048]
de=risco(EL)+tr*.9; ms=.47*(1-ss(1.5,3.4,de)); ms=np.maximum(ms,.33*(1-ss(.6,2.2,risco(D['TRI'])+tr*.6))); ms=np.maximum(ms,.88*(1-ss(4.2,6.,risco(CA)+tr*1.2)))
def disco(x,z,r,v): 
    global ms
    ms=np.maximum(ms,v*(1-ss(r-6,r+3,h(x2-x,z2-z)+tr*7)))
disco(*(MAPA['portagem']['x'],MAPA['portagem']['z']),30,.80); disco(SE[0],SE[1],74,.86)
for i in CID[1:]: disco(MAPA[i]['x'],MAPA[i]['z'],20,.74)
n2=lambda a:a[np.clip(((z2-Z0)/4).round().astype(int),0,N-1),np.clip(((x2-X0)/4).round().astype(int),0,N-1)]
w2_=n2(IP); q2=np.where(w2_>.02,n2(PQ),-1); vm=np.asarray(Image.open('/tmp/old_masc.png').convert('RGBA'))[...,0].astype(float)/255
ms=np.maximum(ms*(1-w2_*.35),dos_velhos(x2,z2,q2,vm,2.)*w2_); Image.fromarray((ms*255).clip(0,255).round().astype('u1')).save(S+'masc.png')
# ---------- inclinação e cova
e=np.pad(H,3,mode='edge'); c_=slice(3,-3); qx=e[c_,2:-4]-e[c_,4:-2]; qz=e[2:-4,c_]-e[4:-2,c_]; n_=np.sqrt(qx**2+64+qz**2); vo=(e[c_,:-6]+e[c_,6:]+e[:-6,c_]+e[6:,c_])/4-H
Image.fromarray((np.stack([qx/n_*.5+.5,qz/n_*.5+.5,np.clip(.4+vo*.05,.1,.85),np.ones_like(H)],-1)*255).round().astype('u1'),'RGBA').save(S+'nor.png'); print('cartas',round(time.time()-t0))
# ---------- rios: fitas de nove pontos
RI=[]; RB=[]; COR_=dict(c=(.29,.65,.78),b=(.78,.40,.20)); dz_,dx_=np.gradient(gaussian_filter(H,1),4)
for nome,q,nv,lg in D['RIOS']:
    l=np.r_[0,np.cumsum(h(*np.diff(q,axis=0).T))]; t=np.arange(0,l[-1],5.7); x=np.interp(t,l,q[:,0]); z=np.interp(t,l,q[:,1]); y=np.interp(t,l,nv); y=np.minimum.accumulate(gaussian_filter(y,2)); 
    x=gaussian_filter(x,1.5); z=gaussian_filter(z,1.5); tx=np.gradient(x); tz=np.gradient(z); m=h(tx,tz); tx/=m; tz/=m; fim=np.argmax(y<-.9) if (y<-.9).any() else len(y); fim=min(fim+3,len(y)); y=np.maximum(y,-.80); dec=np.clip(-np.gradient(y,5.7),0,1)
    lava=nome=='Rio de Brasa'; o=np.linspace(-1,1,9)
    # alarga até à margem, sem passar da cota
    lar=np.zeros((len(t),2))
    for s,sg in enumerate((-1,1)):
        for d in np.arange(2,lg+11,1.): lar[:,s]=np.where((lar[:,s]>=d-1.01)|(d==2),np.where(alt(x+sg*d*-tz,z+sg*d*tx)<y+.12,d,lar[:,s]),lar[:,s])
    for s in(0,1): lar[:,s]=gaussian_filter(np.maximum(lar[:,s],3)+1.3,1.)
    i=0; n=0
    while i<fim-1:
        j=min(i+32,fim-1); k=np.arange(i,j+1); lx=np.where(o[None]<0,o[None]*lar[k,0:1],o[None]*lar[k,1:2]); vx=x[k,None]+lx*-tz[k,None]; vz=z[k,None]+lx*tx[k,None]; ce=(round(float(vx.mean())),0,round(float(vz.mean())))
        V=np.stack([vx-ce[0],np.repeat(y[k,None],9,1),vz-ce[2],lx,np.repeat(t[k,None],9,1),np.repeat(tx[k,None],9,1),np.repeat(tz[k,None],9,1),*[np.full(vx.shape,c) for c in COR_['c']],np.repeat(dec[k,None],9,1)],-1).astype('f4')
        RI.append(dict(nome='r%03d'%len(RI),o=ce,raio=float(h(vx-ce[0],vz-ce[2]).max()),tipo='agua',n=len(k))); RB.append(V.reshape(-1,11)); i=j
for f in lug: # as lagoas altas
    if not f.lago: continue
    nv=f.dy-.75; i0,j0=int((f.c1[0]-X0)/4),int((f.c1[1]-Z0)/4); r=int(f.R*1.3/4)+3; from scipy.ndimage import label
    sub=H[j0-r:j0+r+1,i0-r:i0+r+1]<nv+.05; lb,_=label(sub); yy,xx=np.where(sub); 
    if not len(yy): print('lagoa seca',f.id); continue
    q=lb==np.bincount(lb[sub]).argmax(); ls=[(a,np.where(q[a])[0]) for a in range(2*r+1) if q[a].any()]; ls=[(ls[0][0]-1,ls[0][1])]+ls+[(ls[-1][0]+1,ls[-1][1])]; V=[]
    for a,c in ls:
        x=np.linspace((c.min()-1-r)*4.,(c.max()+1-r)*4.,9); V.append(np.stack([x,np.full(9,nv),np.full(9,(a-r)*4.),x,np.full(9,(a-r)*4.),np.full(9,.05),np.full(9,.05),*[np.full(9,c) for c in COR_['c']],np.zeros(9)],-1))
    RI.append(dict(nome='r%03d'%len(RI),o=(X0+i0*4,0,Z0+j0*4),raio=f.R*1.3,tipo='agua',n=len(ls))); RB.append(np.concatenate(V).astype('f4')); print('lagoa',f.id,nv,len(ls))
np.concatenate(RB).tofile(S+'rios.bin'); json.dump(RI,open(S+'rios.json','w')); print('rios',len(RI),round(time.time()-t0))
# ---------- plantas
TP=W['tipos']; IT={k:i for i,k in enumerate(TP)}; vf=np.fromfile('/tmp/old_flora.bin','u1').reshape(-1,12); vu=vf.copy().view('<u2').reshape(-1,6); ve=np.fromfile('/tmp/old_flora_em.bin','<i4')
cc=np.repeat(np.arange(96*96),np.diff(ve)); vx=OX+(cc%96)*64+(vu[:,0]-8192.)/512; vz=OZ+(cc//96)*64+(vu[:,1]-8192.)/512; vy=vu[:,2]/160-40; va=vf[:,6]/256*2*np.pi; vt=vf[:,7]; vE=vu[:,4]/4096; vH=vu[:,5]/4096
OB=np.fromfile('/tmp/old_bio.bin','u1').reshape(ON,ON); vb=OB[ok_(vz),oi(vx)]; DE={}
for k in IDS:
    if jn(k) in VEL: i=VEL.index(jn(k)); ha=(OB==i).sum()*16/1e4; q=np.bincount(vt[vb==i],minlength=len(TP))/ha; DE[k]={TP[a]:v for a,v in enumerate(q) if v>.3 and TP[a] not in('falesia','canico','tabuado')}
DE.update(costa=dict(manso=7,silva=18,lapias=4,pedregulho=5,dragoeiro=2),portagem=dict(verde=9,outono=6,silva=20,pedregulho=5,laje=6,cipreste=4),paul=dict(chorao=18,silva=18,seca=7,matacao=5,verde=6),lancas=dict(acacia=5,silva=14,menir=1.6,pedregulho=10,espinheiro=6),
 cinza=dict(ardida=12,seca=9,laje=14,tombadas=7,cipreste=5,silva=6),lagoa=dict(chorao=9,laje=6,seca=5),serra=dict(pinheiro=30,nevado=8,pedregulho=24,matacao=6,esporao=1.2,silva=9),ermo=dict(betula=8,outono=5,silva=18,pedregulho=9,seca=3,menir=.4),marca=dict(acacia=5,manso=6,silva=18,laje=9,pedregulho=8))
DE['breu']['pinheiro']=100; ARV={'palma','acacia','manso','betula','chorao','gigante','dragoeiro','espinheiro','nevado','ardida','cipreste','cogumelo','pinheiro','seca','outono','bordo','verde','azulada','agulha','lilas'}; MIU={'laje','pedregulho','tombadas','lousas','matacao','lapias','escoria','mesa'}
ES={'esporao':(.58,1.16),'colunas':(.75,1.47),'laminas':(.46,1.43),'serac':(.4,1.16),'drusa':(.4,1.25),'agulhao':(.43,1.39),'chamine':(.39,1.18),'menir':(.41,1.08),'cogumelo':(.45,1.7),'arco':(1,1)}
RP=np.vstack([passo(r[1],4.) for r in D['RIOS']]); RN=np.concatenate([np.interp(np.arange(0,l[-1]+2,4.),l,r[2]) for r in D['RIOS'] for l in[np.r_[0,np.cumsum(h(*np.diff(r[1],axis=0).T))]]]); RL_=np.concatenate([np.full(len(passo(r[1],4.)),float(r[3])) for r in D['RIOS']]); RT=cKDTree(RP)
dr,ir=RT.query(np.c_[GX.ravel(),GZ.ravel()]); dr=dr.reshape(N,N); nr=RN[np.minimum(ir,len(RN)-1)].reshape(N,N); lr=RL_[ir].reshape(N,N)
agua=np.where(dr<lr+11,np.maximum(nr,-.75),-.75); alto=H-agua; decl=h(*np.gradient(H,4)); viv=(PD<.35)&(alto>.7); bos=np.clip(.5+carta(26,31)*1.5+carta(80,32)*.7,0,2); mat=np.clip(.6+carta(50,33)*1.6,0,2.2)
for p in D['CALC']:
    pass
liv=viv.copy(); liv&=h(GX-SE[0],GZ-SE[1])>100
for i,m in MAPA.items(): liv&=h(GX-m['x'],GZ-m['z'])>(76 if i=='portagem' else 60)
X,Z,TT,EE,HH,AA,DY=[[] for _ in range(7)]
def poe(taxa,t,e0,e1,sep=0,dy=None,ang=None):
    q=rg.poisson(np.maximum(taxa,0)*16/1e4); a,b_=np.where(q>0); n=q[a,b_]; a=np.repeat(a,n); b_=np.repeat(b_,n); x=X0+(b_+rg.random(len(a))-.5)*4; z=Z0+(a+rg.random(len(a))-.5)*4
    if sep: 
        p=rg.permutation(len(x)); k=np.floor(x[p]/sep).astype(int)*100003+np.floor(z[p]/sep).astype(int); _,u=np.unique(k,return_index=True); x,z=x[p][u],z[p][u]
    m=len(x); e=e0+(e1-e0)*rg.random(m)**(1.6 if t in MIU else 1); g=h(alt(x+3,z)-alt(x-3,z),alt(x,z+3)-alt(x,z-3))/6
    X.append(x);Z.append(z);TT.append(np.full(m,IT[t]));EE.append(e);HH.append(e*rg.uniform(.86,1.2,m)); AA.append(rg.random(m)*2*np.pi if ang is None else ang(x,z)+rg.normal(0,.22,m)); DY.append(dy(g,e) if dy else -(.09+.42*g))
desce=lambda x,z:np.arctan2(alt(x-3,z)-alt(x+3,z),alt(x,z-3)-alt(x,z+3)); fa=np.array([2.7 if k in('ermo','marca','costa','portagem','paul','miolo','lancas') else 2.1 for k in IDS])[DN]
for t in TP:
    d=np.array([DE[k].get(t,0) for k in IDS])[DN]
    if not d.any(): continue
    if t in ARV: poe(d*fa*bos*liv*(VIA>38)*(decl<.95),t,.82,1.46,3.1)
    elif t in('silva','urze'): poe(d*fa*mat*liv*(VIA>24)*(decl<.9),t,.74,1.46,1.6)
    elif t in MIU: poe(d*fa*mat*liv*(VIA>22),t,.14,.72,0,dy=lambda g,e:-(.02+.1*g))
    else: poe(d*fa*liv*(VIA>50)*(decl<.8),t,*ES[t],7,dy=lambda g,e:-(.3+1.1*g)*e,ang=desce if t in('colunas','laminas','esporao','agulhao') else None)
fri=np.isin(DN,[IDS.index(k) for k in('neve','geada','brasa','olhos','ossario')]); mg=(alto>-.35)&(alto<.8)&(PD<.35)&((dr<lr+9)|(H>-1.2)&(H<.2))&(VIA>34)&~fri&(h(GX-SE[0],GZ-SE[1])>104)
poe(mg*np.where(np.isin(DN,[IDS.index(k) for k in('paul','lagoa','cinza','portagem')]),420,130)*np.clip(mat,.2,2),'canico',.78,1.31,1.2); poe(mg*70*mat,'tabuado',1,1,1.6,dy=lambda g,e:-(.1+.9*g),ang=desce)
esc=(decl>.72)&(PD<.3)&(H>-3)&(VIA>70)&(h(GX-SE[0],GZ-SE[1])>104); poe(esc*95.*np.clip(decl-.35,0,1),'falesia',.83,1.46,11.,dy=lambda g,e:-1.5-.7*g,ang=desce)
nov=sum(map(len,X))
for i,f in enumerate(FR): # as plantas dos lugares vêm com eles
    if f.c1 is None or f.tipo=='C' or f.id=='calcada': continue
    R=max(f.R,f.ext)+80; s=np.where((np.abs(vx-f.c0[0])<R)&(np.abs(vz-f.c0[1])<R))[0]; x,z=f.vai(vx[s],vz[s]); a=((z-Z0)/4).round().astype(int); b_=((x-X0)/4).round().astype(int); o=(a>=0)&(b_>=0)&(a<N)&(b_<N); s,x,z,a,b_=s[o],x[o],z[o],a[o],b_[o]
    o=(PQ[a,b_]==i)&(PD[a,b_]>=.35)&(VIA[a,b_]>np.where(np.isin(vt[s],[IT[k] for k in ARV]),30,20)); s,x,z,a,b_=s[o],x[o],z[o],a[o],b_[o]
    y=vy[s]+f.dy; g=alt(x,z); dy=np.where(vy[s]-OA[ok_(vz[s]),oi(vx[s])]>20,y-g,-.1-.3*decl[a,b_]); dy=np.where((vt[s]==IT['falesia'])&(dy<1),-1.8,dy)
    X.append(x);Z.append(z);TT.append(vt[s]);EE.append(vE[s]);HH.append(vH[s]);AA.append(va[s]+f.k*np.pi/2);DY.append(dy)
x,z,t,e,hh,a,dy=[np.concatenate(v) for v in(X,Z,TT,EE,HH,AA,DY)]; y=alt(x,z)+dy
print('plantas',len(x),'novas',nov,'por ha de terra',round(len(x)/((H>0).sum()*16/1e4)),{k:int((t==IT[k]).sum()) for k in('falesia','canico','tabuado','pinheiro','silva')},round(time.time()-t0))
# ---------- caixas e luzes
def caixas(f):
    b=f.bx; a=np.array(f.vai(b[:,0],b[:,4])); c=np.array(f.vai(b[:,1],b[:,5])); return np.c_[np.minimum(a[0],c[0]),np.maximum(a[0],c[0]),b[:,2]+f.dy,b[:,3]+f.dy,np.minimum(a[1],c[1]),np.maximum(a[1],c[1]),b[:,6]]
CX1=np.vstack([caixas(f) for f in lug+rec if len(f.bx) and f.tipo!='C' and f.id!='calcada']); 
TO=[f for f in lug+rec if f.tipo!='C' and f.id!='calcada']; c0=np.array([f.c0 for f in TO]); rr=np.array([max(f.R,f.ext) for f in TO])
def quem(x,z,fol=14):
    d=h(c0[:,0]-x,c0[:,1]-z)-rr; i=int(d.argmin()); return TO[i] if d[i]<fol else None
LZ=dict(tochas=[],brasas=[]); fora=0
for k in LZ:
    for l in W['luzes'][k]:
        f=quem(l['x'],l['z'])
        if not f: fora+=1; continue
        u,v=f.vai(l['x'],l['z']); LZ[k].append({**l,'x':round(u,2),'z':round(v,2),'y':round(l['y']+f.dy,2)})
print('caixas',len(CX1),'luzes',{k:len(v) for k,v in LZ.items()},'sem dono',fora)
pickle.dump(dict(fl=(x,y,z,t,e,hh,a),CX=CX1,LZ=LZ,BIO=BIO,NOMES=NOMES,RI=RI),open(S+'c.pkl','wb')); H.astype('<f4').tofile(S+'alt.bin'); print('feito',round(time.time()-t0))
