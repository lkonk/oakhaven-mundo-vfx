"""Recantos, traçado fino, pontes, chão das estradas. Lê b0.pkl, escreve b.pkl."""
import time; t0=time.time()
from monta0 import *
from scipy.spatial import cKDTree
B=pickle.load(open(S+'b0.pkl','rb')); D=B['D']; F=B['F']; globals().update({k:D[k] for k in('H','PW','PQ','PD','MAPA','CAL','SE','SEY','RIOS','NOM')}); EST=B['EST']
MUR=np.unpackbits(B['MUR']).astype(bool).reshape(4096,4096); lug=[F[i] for i in D['lug']]; rec=[F[i] for i in D['rec']]; ORD={k:i for i,k in enumerate(NOM)}
RP=np.vstack([r[1] for r in RIOS]); RNV=np.concatenate([r[2] for r in RIOS]); RLG=np.concatenate([np.full(len(r[1]),float(r[3])) for r in RIOS]); RT=cKDTree(RP)
def rio_em(x,z): d,i=RT.query(np.c_[np.ravel(x),np.ravel(z)]); return d,RNV[i],RLG[i]
def alt(x,z,A=None): return map_coordinates(H if A is None else A,[(np.asarray(z)-Z0)/P,(np.asarray(x)-X0)/P],order=1,mode='nearest')
def passo(q,s=4.):
    q=np.asarray(q,float); l=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; n=max(int(round(l[-1]/s)),1); t=np.linspace(0,l[-1],n+1); return np.c_[np.interp(t,l,q[:,0]),np.interp(t,l,q[:,1])]
def d_mur():
    d=edt(~MUR).astype('f4'); gz_,gx_=np.gradient(gaussian_filter(d,1.2)); return d,gx_,gz_
def ler(A,p): return A[np.clip((p[:,1]-Z0).astype(int),0,4095),np.clip((p[:,0]-X0).astype(int),0,4095)]
dm,ax,az=d_mur(); feitas=[]; tr=None; LAG=[(f.c1,f.R*1.2) for f in lug if f.lago]
def suave(q,n):
    for _ in range(n): q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
    return q
R=[]
for nome,q in EST:
    q=suave(np.array(q,float),4); 
    if nome not in('entrada',): 
        for k in(0,-1):
            if tr is not None:
                d,i=tr.query(q[k]); 
                if d<14: q[k]=tr.data[i]
    q=passo(q,4.); q=suave(q,3)
    if nome not in('entrada','tronco'):
        for _ in range(40):
            d=ler(dm,q); m=d<2.6; m[0]=m[-1]=False
            if not m.any(): break
            q[m]+=np.c_[ler(ax,q),ler(az,q)][m]*((2.8-d[m])*.6)[:,None]; q=suave(q,1)
    q=passo(q,4.); R.append([nome,q]); feitas.append(q); tr=cKDTree(np.vstack(feitas))
print('traçado',round(time.time()-t0),'raspam',sum((ler(dm,q)<1.2).sum() for _,q in R))
# ---------- recantos
regs=[k for k in IDS if k!='lagoa']; RP2=np.vstack(feitas); tr=cKDTree(RP2); neutras=['ermo','marca','costa','portagem','lancas','paul','serra','lumes','reis','cinza','breu','papoila']
dr,nv,lg=[a.reshape(N,N) for a in rio_em(GX,GZ)]; molhado=(H<.8)|((dr<lg+5)&(H<nv+1)); grd=np.hypot(*np.gradient(gaussian_filter(H,1.5),P)); via=tr.query(np.c_[GX.ravel(),GZ.ravel()])[0].reshape(N,N)
postos=[(x,z,r) for x,z,r in D['postos']]+[(p[0],p[1],10.) for p in CAL]
livre_=np.ones((N,N),bool)&~molhado&(grd<.95)
for x,z,r in postos: livre_&=np.hypot(GX-x,GZ-z)>r+8
area={k:(livre_&(DONO==IDS.index(k))).sum() for k in regs}; tot=sum(area.values()); quota={k:area[k]/tot*len(rec) for k in regs}
vai={k:[] for k in regs}; sobra=[]
for r in sorted(rec,key=lambda r:0 if 'arca' in RC[int(r.id[1:])] else 1):
    k={'cripta':'cinza'}.get(r.re,r.re)
    if k=='ermo': sobra.append(r); continue
    (vai[k] if k in vai and len(vai[k])<quota[k]*1.15 else sobra).append(r)
for r in sobra:
    nev=RC[int(r.id[1:])]['neve']; ks=['neve','geada'] if nev else [k for k in regs if k not in('neve','geada')]; k=max(ks,key=lambda k:(quota[k]-len(vai[k]))/max(quota[k],1)); vai[k].append(r)
for r in rec: pegada(r)
po=[list(p) for p in postos]; g4=np.gradient(H,P); nao=[]
def tenta(r,cand):
    m=r.m; best=None; vk=[]; q=r.d<1
    for k in range(4):
        pe=rk(q,k); ho=rk(r.ho,k); a,b=np.where(pe); s=np.random.default_rng(1).permutation(len(a))[:90]; vk.append((a[s]-m,b[s]-m,ho[a[s],b[s]]))
    pa=np.array(po)
    for x,z in cand:
        x,z=sx(x),sz(z); i=int((x-X0)/4); j=int((z-Z0)/4); RR=max(r.R,min(r.ext,30))
        if not(8<i<N-9 and 8<j<N-9): continue
        dd=np.hypot(pa[:,0]-x,pa[:,1]-z)-pa[:,2]-RR
        if dd.min()<12: continue
        pen=max(0,70-dd.min())*.05
        for k in range(4):
            a,b,ho=vk[k]; jj=np.clip(j+a,0,N-1); ii=np.clip(i+b,0,N-1)
            if molhado[jj,ii].any() or via[jj,ii].min()<5: continue
            hn=H[jj,ii]; dy=float(np.median(hn-ho)); e=np.abs(hn-ho-dy).mean()+.4*np.abs(hn-ho-dy).max()+pen
            if best is None or e<best[0]: best=(e,x,z,k,dy)
    return best
exec(open('monta.py').read().split('def aplica')[1].join(['def aplica','']).split('PW=np.zeros')[0])
rr=np.random.default_rng(77); vales={k:np.where(livre_&(DONO==IDS.index(k))) for k in regs}
for k in regs:
    a,b=vales[k]; vv=via[a,b]; perto=np.where((vv>12)&(vv<46))[0]; longe=np.where(vv>=46)[0]
    for n,r in enumerate(vai[k]):
        pool=longe if n%4==3 and len(longe) else perto; b_=None
        for vez in range(4):
            if not len(pool): break
            s=pool[rr.integers(0,len(pool),40)]; b_=tenta(r,[(gx[b[i]],gz[a[i]]) for i in s])
            if b_ and b_[0]<3+vez*2: break
        if not b_: nao.append(r.id); continue
        r.e,x,z,r.k,r.dy=b_; r.c1=(x,z); po.append([x,z,max(r.R,min(r.ext,30))]); r.nr=k
        aplica(r,3.,10.,44.)
rec=[r for r in rec if r.c1]; print('recantos',len(rec),'sem sítio',len(nao),'arcas perdidas',[i for i in nao if 'arca' in RC[int(i[1:])]],round(time.time()-t0)); print({k:len(v) for k,v in vai.items()})
def caixas(f):
    b=f.bx
    if not len(b): return b
    a=np.array(f.vai(b[:,0],b[:,4])); c=np.array(f.vai(b[:,1],b[:,5])); return np.c_[np.minimum(a[0],c[0]),np.maximum(a[0],c[0]),b[:,2]+f.dy,b[:,3]+f.dy,np.minimum(a[1],c[1]),np.maximum(a[1],c[1]),b[:,6]]
for f in rec:
    f.cx=c=caixas(f)
    if not len(c): continue
    y=alt((c[:,0]+c[:,1])/2,(c[:,4]+c[:,5])/2); c=c[(c[:,3]>y+.45)&(c[:,2]<y+2.2)]
    for q in np.clip(np.floor(np.c_[c[:,0]-X0,c[:,1]-X0,c[:,4]-Z0,c[:,5]-Z0]).astype(int),0,4095): MUR[q[2]:q[3]+1,q[0]:q[1]+1]=True
# ---------- pontes: onde a estrada passa água
from scipy.ndimage import median_filter
ds_=np.hypot(GX-SE[0],GZ-SE[1]); H=np.where((ds_>78)&(ds_<145),np.minimum(H,median_filter(H,5)+.7),H) # sem bicos na orla do terreiro da Sé
# voltas mais largas onde a ladeira ou o cruzamento não davam para um cavalo (um ponto com três números começa a estrada ali)
VOLTAS=[('castelo',(1234,1616),(1284,1630),[(1240,1619),(1244,1628),(1246,1638),(1254,1645),(1268,1647),(1282,1646),(1288,1640)]),('atalho',(-33,1005),(-40,989),[(-26,1001),(-32,993)]),('escada',(1446,2168),(1459,2152),[(1456,2175),(1466,2175),(1469,2166)]),('lancas',(-1118,720),(-1096,758),[(-1136,735,0)]),('mina',(-1373,775),(-1380,744),[(-1351,776,0),(-1352,768)]),
    ('atalho',(1045,2309),(1056,2279),[(1021,2307,0),(1032,2290)]),
    ('suspensas',(-1972,3058),(-1962,3011),[(-1969,3065),(-1962,3066),(-1958,3058),(-1957,3040),(-1960,3022)]),
    ('muralhas',(-251,2796),(-252,2918),[(-280,2788,0),(-298,2816),(-308,2842),(-292,2856),(-270,2872),(-262,2888),(-258,2902)]),('atalho',(-245,2895),(-237,2897),[(-261,2891,0),(-252,2893)])]
AP=('estrela','brasal','crista','legiao'); PON=[]; TR=[]; ys=[]; pp=[]
tree=None
for nome,q in R:
    for nm,p0,p1,meio_ in VOLTAS:
        if nm!=nome: continue
        da=np.hypot(q[:,0]-p0[0],q[:,1]-p0[1]); db_=np.hypot(q[:,0]-p1[0],q[:,1]-p1[1]); i0,i1=int(da.argmin()),int(db_.argmin())
        if da[i0]>12 or db_[i1]>12: continue
        ini=[] if len(meio_[0])==3 else [q[:i0+1]]; q=np.vstack(ini+[passo(np.array(([] if len(ini)==0 else [q[i0]])+[list(m[:2]) for m in meio_]+[q[i1]],float),4.),q[i1+1:]])
    if len(q)>40: # uma parede à frente no fim da estrada: acaba antes dela
        t=np.arange(0,len(q)-1+.01,.25); fq=np.c_[np.interp(t,np.arange(len(q)),q[:,0]),np.interp(t,np.arange(len(q)),q[:,1])]; ix=np.clip((fq-[X0,Z0]).astype(int),1,4094)
        b=np.zeros(len(t),bool)
        for a_ in(-1,0,1):
            for c_ in(-1,0,1): b|=MUR[ix[:,1]+a_,ix[:,0]+c_]
        k=np.where(b)[0]; ini=k[t[k]<14]; fim=k[t[k]>len(q)-15]; i0=int(np.ceil(t[ini.max()]))+1 if len(ini) else 0; i1=int(t[fim.min()])-1 if len(fim) else len(q)-1
        meio=k[(t[k]>=14)&(t[k]<=len(q)-15)]
        if i0 or i1<len(q)-1 or len(meio): print('parede',nome,'começa',i0,'acaba',i1-len(q)+1,'a meio',[tuple(fq[m].round().tolist()) for m in meio[::4]][:3])
        if nome in AP: q=q[i0:i1+1]
    d,n_,l_=rio_em(q[:,0],q[:,1]); h=alt(q[:,0],q[:,1]); lago=np.zeros(len(q),bool)
    for c,r in LAG: lago|=np.hypot(q[:,0]-c[0],q[:,1]-c[1])<r
    a=((d<l_+2)&(h<n_+.9)|(h<.3))&~lago; nivel=np.where(d<l_+30,np.maximum(n_,-.75),-.75)
    i=0; seg=[]
    while i<len(q):
        if a[i]:
            j=i
            while j+1<len(q) and a[j+1:j+5].any(): j+=1
            i0,j0=i,j; nv_=nivel[i:j+1].max()
            while i0>0 and i-i0<7 and h[i0]<nv_+2.0: i0-=1
            while j0<len(q)-1 and j0-j<7 and h[j0]<nv_+2.0: j0+=1
            for _ in range(24): # sobe até ao cimo da falésia
                if j0<len(q)-3 and max(h[j0+1:j0+4])-h[j0]>4.2: j0+=1
            for _ in range(24):
                if i0>3 and max(h[i0-3:i0])-h[i0]>4.2: i0-=1
            i0=min(max(i0,2),max(i-1,0)) if i>2 else i0; j0=max(min(j0,len(q)-3),min(j+1,len(q)-1)) if j<len(q)-3 else j0 # o tabuleiro não começa em cima da outra estrada
            if seg and seg[-1][1]>=i0-2: seg[-1]=(seg[-1][0],j0,max(nv_,seg[-1][2]))
            else: seg.append((i0,j0,nv_))
            i=j0+1
        else: i+=1
    y=gaussian_filter(np.pad(h,12,mode='edge'),3.0)[12:-12] if len(h)>3 else h.copy()
    agarra=[]
    for k in(0,-1): # agarra-se à estrada onde nasce
        if tree is not None:
            dd,ii=tree.query(q[k]); 
            if dd<5: agarra.append(k); y0=YY[ii]; w=np.clip(1-np.arange(len(y))/12,0,1); w=w if k==0 else w[::-1]; y=y+(y0-y[k])*w
    pin=np.zeros(len(q),bool)
    for i0,j0,nv_ in seg:
        ya=max(y[i0],nv_+1.8); yb=max(y[j0],nv_+1.8); m=j0-i0
        if m<2: continue
        t=np.linspace(0,1,m+1); q[i0:j0+1]=q[i0]+(q[j0]-q[i0])*t[:,None]; y[i0:j0+1]=ya+(yb-ya)*t+np.sin(np.pi*t)*min(m*.05,1.4); pin[i0:j0+1]=True
        PON.append(dict(v=np.c_[q[i0:j0+1],y[i0:j0+1]].round(2).tolist(),l=2.7,fundo=float(h[i0:j0+1].min())))
        for s,k in((-1,i0),(1,j0)): # rampa até ao tabuleiro
            for n in range(1,8):
                if 0<=k+s*n<len(y) and not pin[k+s*n]: y[k+s*n]=max(y[k+s*n],y[k]-n*1.0)
    if nome=='norte': fixo=np.hypot(q[:,0]-CAL[-1][0],q[:,1]-CAL[-1][1])<9; y[fixo]=13.2 # onde a rampa norte da Calçada acaba
    else: fixo=np.zeros(len(q),bool)
    for k in agarra: fixo[k]=True
    fx=np.where(pin|fixo)[0]; pas=np.r_[0,np.cumsum(np.maximum(np.hypot(*np.diff(q,axis=0).T),.5))] # nada mais íngreme do que 0,34, a não ser que não haja outro caminho
    for a_,b_ in zip(np.r_[-1,fx],np.r_[fx,len(q)]):
        k=np.arange(a_+1,b_)
        if not len(k): continue
        s_=.34; lo=np.full(len(k),-1e9); up=-lo
        if a_>=0 and b_<len(q): s_=max(s_,abs(y[b_]-y[a_])/max(pas[b_]-pas[a_],1)*1.04)
        for f_ in(a_,b_):
            if 0<=f_<len(q): l_=np.abs(pas[k]-pas[f_])*s_; lo=np.maximum(lo,y[f_]-l_); up=np.minimum(up,y[f_]+l_)
        z_=np.clip(y[k],lo,up); m_=z_.copy()
        for n in range(1,len(k)): m_[n]=np.clip(m_[n],m_[n-1]-s_*(pas[k[n]]-pas[k[n-1]]),m_[n-1]+s_*(pas[k[n]]-pas[k[n-1]]))
        w_=z_.copy()
        for n in range(len(k)-2,-1,-1): w_[n]=np.clip(w_[n],w_[n+1]-s_*(pas[k[n+1]]-pas[k[n]]),w_[n+1]+s_*(pas[k[n+1]]-pas[k[n]]))
        y[k]=np.clip((m_+w_)/2,lo,up)
        if s_>.5: print('ingreme',nome,round(s_,2),q[max(a_,0)].round(),q[min(b_,len(q)-1)].round())
    TR.append([nome,q,y,pin]); pp.append(q[~pin]); ys.append(y[~pin]); 
    if len(np.vstack(pp)): tree=cKDTree(np.vstack(pp)); YY=np.concatenate(ys)
print('pontes',len(PON),[round(np.hypot(p['v'][0][0]-p['v'][-1][0],p['v'][0][1]-p['v'][-1][1])) for p in PON])
# a Calçada: laje larga, tabuleiro sobre a lagoa, subida ao terreiro da Sé
CALC=[]
def calca(pts,nome):
    q=passo(np.array(pts,float),4.); h=alt(q[:,0],q[:,1]); ds=np.hypot(q[:,0]-SE[0],q[:,1]-SE[1]); ag=(h<2.2)&(ds>96); i0=np.where(ag)[0].min(); j0=np.where(ag)[0].max()
    while ds[j0]>101 and nome=='sul' and j0<len(q)-1: j0+=1
    while ds[i0]>101 and nome=='norte' and i0>0: i0-=1
    y=gaussian_filter(np.pad(h,12,mode='edge'),2.5)[12:-12]; pin=np.zeros(len(q),bool); pin[i0:j0+1]=True; m=np.arange(len(q)); terra,se=(i0,j0) if nome=='sul' else (j0,i0)
    yt=max(h[terra],3.6); y[pin]=np.maximum(yt+(4.2-yt)*ss(0,14,np.abs(m-terra)),SEY-np.abs(m-se)*4*.2)[pin]; y[ds<=101]=SEY
    for n in range(1,12):
        k=terra-n if nome=='sul' else terra+n
        if 0<=k<len(y): y[k]=max(y[k],yt-n*.9) if y[k]<yt else min(y[k],yt+n*1.2)
    PON.append(dict(v=np.c_[q[pin],y[pin]].round(2).tolist(),l=4.6,fundo=-7.0,calcada=nome)); TR.append(['calcada_'+nome,q,y,pin]); CALC.append((q,y,pin))
calca([CAL[0],w2(2060,2690),w2(2060,2560),w2(2058,2400),(SE[0],SE[1]-62)],'sul')
calca([(SE[0],SE[1]+62),w2(2056,1960),w2(2040,1840),w2(2012,1690),CAL[-1]],'norte')
an=np.linspace(-np.pi/2,np.pi/2,15); vol=np.c_[SE[0]+np.cos(an)*56,SE[1]+np.sin(an)*66]; vol[0]=(SE[0],SE[1]-62); vol[-1]=(SE[0],SE[1]+62); q=passo(vol,4.); TR.append(['terreiro',q,np.full(len(q),SEY),np.zeros(len(q),bool)])
fin=[passo(np.c_[q[:,0],q[:,1]],1.) for _,q,_,p in TR]; 
Pt=[];Yt=[]
for _,q,y,p in TR:
    l=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; t=np.arange(0,l[-1]+.5,1.); o=np.interp(t,l,p.astype(float))<.5; Pt.append(np.c_[np.interp(t,l,q[:,0]),np.interp(t,l,q[:,1])][o]); Yt.append(np.interp(t,l,y)[o])
Pt=np.vstack(Pt); Yt=np.concatenate(Yt); d,i=cKDTree(Pt).query(np.c_[GX.ravel(),GZ.ravel()],distance_upper_bound=40); d=d.reshape(N,N); i=np.minimum(i,len(Yt)-1).reshape(N,N); dh=Yt[i]-H
nucleo=np.clip((PD-.86)/.12,0,1); w=(1-ss(0,1,(d-3.4)/np.clip(4+np.abs(dh)*1.7,5,26)))*(1-nucleo); w=w+nucleo*(1-ss(4.5,9,np.where(np.isfinite(d),d,99))); w[~np.isfinite(d)]=0; w=np.where(d<30,w,0); antes=H.copy(); H=H+dh*w
# por baixo do tabuleiro das pontes não pode haver terra a furar o piso
pv=[]
for p in PON:
    v=np.array(p['v']); 
    if 'calcada' in p: v=v[v[:,2]>-9]
    l=np.r_[0,np.cumsum(np.hypot(*np.diff(v[:,:2],axis=0).T))]; t=np.arange(3.,l[-1]-3.,1.); pv.append(np.c_[np.interp(t,l,v[:,0]),np.interp(t,l,v[:,1]),np.interp(t,l,v[:,2]),np.full(len(t),p['l'])])
pv=np.vstack(pv); db,ib=cKDTree(pv[:,:2]).query(np.c_[GX.ravel(),GZ.ravel()],distance_upper_bound=16); db=db.reshape(N,N); ib=np.minimum(ib,len(pv)-1).reshape(N,N)
teto=pv[ib,2]-1.1+np.clip(np.where(np.isfinite(db),db,99)-pv[ib,3]-3.8,0,None)*2.2; H=np.where((db<16)&~(d<4.2),np.minimum(H,teto),H)
print('terra mexida pelas estradas',np.percentile(np.abs(H-antes)[d<4],[50,90,99,100]).round(1),round(time.time()-t0))
tudo=np.vstack([passo(q,1.) for _,q,_,_ in TR]); dv=cKDTree(tudo).query(np.c_[GX.ravel(),GZ.ravel()],distance_upper_bound=26)[0].reshape(N,N); VIA=np.where(np.isfinite(dv),np.clip(dv*10,0,250),250).astype('u1')
# trilhos dos recantos à estrada
TRI=[]; tt=cKDTree(tudo)
for f in rec:
    d,i=tt.query(f.c1)
    if d<75:
        a=np.array(f.c1); b=tudo[i]; u=(b-a)/max(d,1); a=a+u*min(f.R*.6,d*.5); n=max(int(d/7),2); t=np.linspace(0,1,n+1); q=a+(b-a)*t[:,None]; q[1:-1]+=np.c_[-u[1],u[0]].reshape(1,2)*(rr.normal(0,1.6,n-1)[:,None]); TRI.append(q)
B2=dict(CALC=CALC,F=F,H=H,VIA=VIA,TR=TR,PON=PON,TRI=TRI,rec=[r.id for r in rec],lug=D['lug'],MUR=np.packbits(MUR),PD=PD,PQ=PQ,PW=PW,MAPA=MAPA,CAL=CAL,SE=SE,SEY=SEY,RIOS=RIOS,NOM=NOM); pickle.dump(B2,open(S+'b.pkl','wb')); print('feito',round(time.time()-t0))
