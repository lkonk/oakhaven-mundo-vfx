"""Tratamento de imagem do trailer: brilho das luzes, claridade, curva, cor e nitidez. Só no vídeo; o jogo não o tem."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, uniform_filter
L=np.array([.2126,.7152,.0722],np.float32)
def reduz(a,n): h,w=a.shape[:2]; h2,w2=h//n*n,w//n*n; b=a[:h2,:w2].reshape(h2//n,n,w2//n,n,*a.shape[2:]).mean((1,3)); return b
def sobe(a,w,h):
    if a.ndim==2: return np.asarray(Image.fromarray(a.astype(np.float32)).resize((w,h),Image.BICUBIC))
    return np.stack([sobe(a[...,c],w,h) for c in range(a.shape[2])],2)
def guiado(i,r,eps): # filtro guiado: separa a luz grande do pormenor sem halos
    m=uniform_filter(i,r); v=uniform_filter(i*i,r)-m*m; a=v/(v+eps); b=m*(1-a)
    return uniform_filter(a,r),uniform_filter(b,r)
def trata(x,E=1.0,forca=1.0):
    h,w=x.shape[:2]; n=4
    lin=np.clip(x,0,1)**2.2
    # brilho: só o que já é luz se espalha, em três raios
    p=reduz(lin,n); lp=p@L; mx=p.max(2)
    k=np.clip((mx-.55)/.45,0,1)**2; g=p*k[...,None]
    o=np.maximum(x[...,1],x[...,2]); r=reduz(np.clip((x[...,0]-o-.40)/.25,0,1)*np.clip((.20-o)/.10,0,1)*lin[...,0],n) # os olhos vermelhos também são luz
    g=g+r[...,None]*np.array([11.0,.75,.45],np.float32)
    b=sum(p2*c for p2,c in ((gaussian_filter(g,(2*E,2*E,0)),.45),(gaussian_filter(g,(8*E,8*E,0)),.35),(gaussian_filter(g,(26*E,26*E,0)),.30)))
    b=b+gaussian_filter(r,20*E)[...,None]*np.array([6.0,.30,.45],np.float32)
    # claridade: contraste local na luz
    y=x@L; ys=reduz(y,n); a,c=guiado(ys,int(41*E)|1,.012); base=sobe(a,w,h)*y+sobe(c,w,h)
    det=y-base; y2=base+det*(1+.62*forca)
    # tons: preto mais fundo, meio firme, brancos macios
    curva=np.interp(np.linspace(0,1.2,2048),(0,.05,.14,.30,.50,.70,.88,1.0,1.2),(0,.024,.090,.262,.505,.735,.905,.965,1.0)).astype(np.float32)
    y3=curva[np.clip(y2/1.2*2047,0,2047).astype(np.int32)]
    z=x*((y3+.004)/(y+.004))[...,None]
    # cor: viva onde é pálida, sem estourar a que já é forte
    s=(z.max(2)-z.min(2)); f=1+.22*forca*(1-np.clip(s/.55,0,1))
    q=(z@L)[...,None]; z=q+(z-q)*f[...,None]
    z=z+np.array([-.010,.000,.012],np.float32)*(1-q)**3+np.array([.020,.008,-.014],np.float32)*q**2
    z=1-(1-np.clip(z,0,1))*(1-np.clip(sobe(b,w,h)*.55,0,1)**(1/1.6)*.55)
    # nitidez fina, só na luz
    y=z@L; d=y-gaussian_filter(y,1.1*E); z=z+np.clip(d*.75,-.06,.06)[...,None]
    return np.clip(z,0,1).astype(np.float32)
