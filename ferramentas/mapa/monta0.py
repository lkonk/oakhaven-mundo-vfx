"""Do desenho aprovado (t.pkl, rios.pkl) para os dados do jogo: relevo, lugares transplantados, estradas, rios, flora, cartas de cor.
Mundo do jogo: x = 1800 - xx, z = 3658 - zz (o norte do desenho fica em +Z). Sai tudo para /tmp/w4."""
import json,pickle,sys,numpy as np
from scipy.ndimage import gaussian_filter,zoom,distance_transform_edt as edt,map_coordinates,binary_dilation
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
rng=np.random.default_rng(20261231)
REPO='/home/user/oakhaven-mundo-vfx/'; S='/tmp/w4/'
X0,Z0,L,N,P=-2296.,-438.,4096.,1025,4.
OX,OZ,ON=-3072.,-662.,1537
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def carta(f,s,n=N,o=4,g=.5): # ruído suave, -1..1
    r=np.random.default_rng(7000+s); t=np.zeros((n,n)); a=1; q=0
    for _ in range(o):
        m=int(f)+4; t+=a*zoom(r.random((m,m)),n/(m-3),order=3)[:n,:n]; q+=a; a*=g; f*=2
    return t/q*2-1
T=pickle.load(open('t.pkl','rb')); RL=pickle.load(open('rios.pkl','rb')); REG=T['REG']; IDS=list(REG)
flip=lambda a:np.pad(a,((0,1),(0,1))+((0,0),)*(a.ndim-2),mode='edge')[::-1,::-1]
H=flip(T['H']).astype(float); DONO=flip(T['DONO']).astype(int); C=flip(T['C']).astype(float)
gx=X0+np.arange(N)*P; gz=Z0+np.arange(N)*P; GX,GZ=np.meshgrid(gx,gz)
w2=lambda xx,zz:(1800.-xx,3658.-zz)
H=np.where(H>250,250+(H-250)*.58,H); H=np.maximum(H,-7.5)
H=np.where(np.hypot(GX+320,(GZ+192)*.92)<205,np.minimum(H,-7.2),H) # a ilha da chegada faz-se no jogo (ZonaInicial)
H=np.where((np.abs(GX+320)<26)&(GZ>-100)&(GZ<56),np.minimum(H,-6.6),H)
# ---------- mundo antigo
W=json.load(open('/tmp/mundo.json')); PC=json.load(open('/tmp/pecas.json')); LJ=json.load(open('/tmp/w4/velho_lugares.json')); RJ=json.load(open('/tmp/w4/velho_regras.json'))
OA=np.fromfile('/tmp/old_alt.bin','f4').reshape(ON,ON); OVIA=np.fromfile('/tmp/old_via.bin','u1').reshape(ON,ON)
CX=np.fromfile('/tmp/old_caixas.bin','f4').reshape(-1,7)
oi=lambda x:np.clip(np.round((np.asarray(x)-OX)/P).astype(int),0,ON-1); ok_=lambda z:np.clip(np.round((np.asarray(z)-OZ)/P).astype(int),0,ON-1)
CID=['portagem','penhalta','rubral','vidral','altalua','carvalhosa']
LUG={l['id']:l for l in LJ['lugares']}; SIT=T['SIT']
sx=lambda v:round((v-0)/4)*4.; sz=lambda v:round((v-2)/4)*4.+2 # nós das duas grelhas
def rot(k,x,z): return ((x,z),(z,-x),(-x,-z),(-z,x))[k%4]
class Q:
    def __init__(s,id,x,z,R,tipo,re=None): s.id,s.c0,s.R,s.tipo,s.re=id,(sx(x),sz(z)),float(R),tipo,re; s.pc=[]; s.k=0; s.dy=0.; s.c1=None; s.bx=np.zeros((0,7)); s.lago=False
    def vai(s,x,z): a,b=rot(s.k,x-s.c0[0],z-s.c0[1]); return a+s.c1[0],b+s.c1[1]
    def volta(s,x,z): a,b=rot(4-s.k,x-s.c1[0],z-s.c1[1]); return a+s.c0[0],b+s.c0[1]
F={}
for l in LJ['lugares']:
    if l['id'] in('desembarque','travessia'): continue
    F[l['id']]=Q(l['id'],l['x'],l['z'],l['raio'],'C' if l['id'] in CID else 'L',SIT[l['id']][4])
for c in RJ['colegios']: F[c['id']]=Q(c['id'],c['x'],c['z'],c['r'],'K',SIT[c['id']][4])
for k,b in RJ['bocas'].items(): F['boca_'+k]=Q('boca_'+k,b['x'],b['z'],12,'M',k)
RC=W['recantos']
for n,r in enumerate(RC): F['r%d'%n]=Q('r%d'%n,r['x'],r['z'],r['r'],'R',r['re'])
lug=[f for f in F.values() if f.tipo!='R']; rec=[f for f in F.values() if f.tipo=='R']
for p in PC:
    if p['nome'][0]=='f' or p['nome'][:2]=='o9' and len(p['nome'])==4 and int(p['nome'][1:])>=900: continue
    c=p['c']; x=p['o'][0]+c[0]+c[3]/2; z=p['o'][2]+c[2]+c[5]/2
    b=min(lug,key=lambda f:np.hypot(f.c0[0]-x,f.c0[1]-z)-f.R); d=np.hypot(b.c0[0]-x,b.c0[1]-z)
    if d<b.R*1.1+4:
        if b.tipo!='C' and b.id!='calcada': b.pc.append(p)
        continue
    r=min(rec,key=lambda f:np.hypot(f.c0[0]-x,f.c0[1]-z)); 
    if np.hypot(r.c0[0]-x,r.c0[1]-z)<r.R+4: r.pc.append(p)
rec=[r for r in rec if r.pc]; 
cx_=(CX[:,0]+CX[:,1])/2; cz_=(CX[:,4]+CX[:,5])/2; livre=np.ones(len(CX),bool)
for f in lug+rec:
    f.ext=0.; s=np.zeros(len(CX),bool); near=livre&(np.hypot(cx_-f.c0[0],cz_-f.c0[1])<f.R*2.2+30)
    for p in f.pc:
        c=p['c']; x=p['o'][0]+c[0]; z=p['o'][2]+c[2]; s|=near&(cx_>x-1)&(cx_<x+c[3]+1)&(cz_>z-1)&(cz_<z+c[5]+1)
        for a in(x,x+c[3]):
            for b in(z,z+c[5]): f.ext=max(f.ext,np.hypot(a-f.c0[0],b-f.c0[1]))
    f.bx=CX[s]; livre&=~s
# pegada de cada um, em nós de 4 m à volta do centro
def pegada(f):
    m=int(np.ceil((max(f.ext,f.R)+90)/4)); f.m=m; g=np.arange(-m,m+1)*4.; f.g=g; ux,uz=np.meshgrid(g,g)
    ho=OA[ok_(f.c0[1]+uz),oi(f.c0[0]+ux)].astype(float); pe=np.zeros(ho.shape,bool); r=np.hypot(ux,uz)
    a=((f.bx[:,0]-f.c0[0])/4+m).astype(int).clip(0,2*m); b=np.ceil((f.bx[:,1]-f.c0[0])/4+m).astype(int).clip(0,2*m); c=((f.bx[:,4]-f.c0[1])/4+m).astype(int).clip(0,2*m); d=np.ceil((f.bx[:,5]-f.c0[1])/4+m).astype(int).clip(0,2*m)
    for q in range(len(a)): pe[c[q]:d[q]+1,a[q]:b[q]+1]=True
    for p in f.pc:
        e=p['c']
        if e[3]<40 and e[5]<40: pe|=(ux>p['o'][0]+e[0]-f.c0[0]-2)&(ux<p['o'][0]+e[0]+e[3]-f.c0[0]+2)&(uz>p['o'][2]+e[2]-f.c0[1]-2)&(uz<p['o'][2]+e[2]+e[5]-f.c0[1]+2)
    via=OVIA[ok_(f.c0[1]+uz),oi(f.c0[0]+ux)]
    pe|=(r<(9 if f.tipo=='M' else f.R*.45))
    if f.tipo in'LK': pe|=(via<22)&(r<f.R*.95)
    if f.id in('espelho','anjo','lago'): f.lago=True; pe|=(ho<-.75)&(r<f.R*1.25)
    f.ho,f.pe,f.d=ho,pe,edt(~pe)*4.; f.mar=not f.lago and f.id in('nau','ermida','aldeia')
rk=lambda a,k:np.rot90(a,k) # confirmado em baixo
_t=np.zeros((3,3)); _t[1,2]=1 # x=+1,z=0 -> k=1 dá (0,-1): linha 0
assert rk(_t,1)[0,1]==1
