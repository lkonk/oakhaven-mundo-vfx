"""O mapa de pergaminho do jogo (ui/mapa_mundo.webp), pintado a partir do relevo final. Norte em cima."""
from monta0 import *
from PIL import ImageDraw,ImageFilter
import pinta
D=pickle.load(open(S+'b.pkl','rb')); H=D['H']; n=2048
C=flip(T['C']).astype(float); tr=lambda a,o=1:np.stack([zoom(a[:-1,:-1][...,k],2,order=o) for k in range(3)],-1) if a.ndim==3 else zoom(a[:-1,:-1],2,order=o)
h=tr(H); x,z=np.meshgrid(X0+(np.arange(n)+.5)*2,Z0+(np.arange(n)+.5)*2); q=np.hypot((x+320)/106,(z+192)/118); h=np.maximum(h,9*(1-ss(.8,1.05,q))-1.5*(q<1.1)-7*(q>=1.1))
im=pinta.cor(h[::-1,::-1],tr(C)[::-1,::-1],h[::-1,::-1]<-.75,h[::-1,::-1]<-.75,2,1.3)
im=Image.fromarray(im.clip(0,255).astype('u1')); d=ImageDraw.Draw(im); t=lambda q:[(n-1-(a-X0)/2,n-1-(b-Z0)/2) for a,b in np.asarray(q)[:,:2]]
for nome,l,nv,lg in D['RIOS']: k=int(np.argmax(nv<-.7)) if (nv<-.7).any() else len(l); d.line(t(l[:k+1]),fill=(64,122,140),width=max(4,int(lg/2.6)),joint='curve')
for w,c in((9,(60,40,26)),(5,(238,208,150))):
    for i,l,y,p in D['TR']: d.line(t(l),fill=c,width=w+(6 if i.startswith('calcada') else 0),joint='curve')
    d.line(t([(-320,-88),(-320,64),(-324,120)]),fill=c,width=w)
for p in D['PON']: d.line(t(p['v']),fill=(120,84,60) if 'calcada' not in p else (226,214,190),width=12 if 'calcada' in p else 9)
im=im.resize((1024,1024),Image.LANCZOS); im.save(REPO+'ui/mapa_mundo.webp',quality=88); im.resize((900,900)).save('/tmp/w4/carta.jpg')
