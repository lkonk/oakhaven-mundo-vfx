import pickle,numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import gaussian_filter as gf,zoom,distance_transform_edt as edt
t=pickle.load(open('t.pkl','rb')); H,C,AG,MAR,SIT,EST,CALC,REG=[t[k] for k in('H','C','AGUA','MAR','SIT','EST','CALC','REG')]
F='/usr/share/fonts/truetype/liberation/LiberationSerif-'
def cor(H,C,AG,MAR,p,ex=1.5):
    gz,gx=np.gradient(H*ex,p); n=np.sqrt(gx*gx+gz*gz+1); l=(gx*.6+gz*.45+.72)/n
    l=np.clip(l,0,1); l=.55*l+.45*np.floor(l*5)/4.4
    dec=np.hypot(gx,gz)/ex; ro=np.clip((dec-.55)*2.2,0,1)[...,None]
    c=C*(1-ro)+(C*.35+np.array([70,66,72]))*ro*.8+C*ro*.0
    s=np.array([.50,.58,.86]); q=np.array([1.12,1.04,.88]); k=np.clip(l*1.25,0,1)[...,None]; c=c*(s*(1-k)*.75+q*k)
    pr=np.clip(-H/26,0,1)[...,None]; m=np.array([62,112,122])*(1-pr)+np.array([22,46,66])*pr
    a=(MAR|AG)[...,None]; return np.where(a,m*(.92+.08*l[...,None]),c)
def topo():
    S=2; Z=lambda a:zoom(a,S,order=1); H2=Z(H); im=cor(H2,np.stack([Z(C[...,i]) for i in range(3)],-1),Z(AG*1.)>.5,Z(gf(H,.6))<-.75,2)
    ag=(Z(gf(H,.6))<-.75); d=edt(ag); im[(d>0)&(d<2.2)]=[24,28,32]
    for r in(9,18): im[(d>r)&(d<r+1.2)]=im[(d>r)&(d<r+1.2)]*.75+np.array([190,205,200])*.25
    im=Image.fromarray(np.clip(im,0,255).astype('u1')); g=ImageDraw.Draw(im); e=lambda x,z:(x/2,z/2)
    for p in EST:
        q=[e(*v) for v in p]; g.line(q,fill=(40,30,24),width=6,joint='curve')
    for p in EST:
        q=[e(*v) for v in p]; g.line(q,fill=(224,200,150),width=3,joint='curve')
    q=[e(*v) for v in CALC]; g.line(q,fill=(24,20,20),width=13); g.line(q,fill=(236,216,170),width=7)
    for x,z in q[1:-1]: pass
    f=lambda b,s:ImageFont.truetype(F+b+'.ttf',s)
    cx=[]
    def esc(x,z,s,fo,fill,ob=False):
        b=g.textbbox((x,z),s,font=fo,anchor='mm',stroke_width=4)
        for dy in(0,-26,26,-50,50,-76,76):
            c=(b[0],b[1]+dy,b[2],b[3]+dy)
            if all(c[2]<o[0] or c[0]>o[2] or c[3]<o[1] or c[1]>o[3] for o in cx) and c[0]>4 and c[2]<2044: break
        else:
            if not ob: return
            dy=0; c=b
        cx.append(c); g.text((x,z+dy),s,font=fo,fill=fill,anchor='mm',stroke_width=4,stroke_fill=(20,18,20))
    for k,(n,x,z,ti,r) in SIT.items():
        a,b=e(x,z)
        if ti=='F': g.ellipse((a-6,b-6,a+6,b+6),fill=(240,150,60),outline=(25,18,16),width=2)
        if ti=='K': g.polygon([(a,b-10),(a+9,b),(a,b+10),(a-9,b)],fill=(110,190,220),outline=(18,22,30))
        if ti=='M': g.pieslice((a-12,b-12,a+12,b+12),180,360,fill=(15,12,16),outline=(235,90,60),width=3)
        if ti=='C': g.rectangle((a-13,b-10,a+13,b+12),fill=(205,195,175),outline=(20,18,18),width=3); g.rectangle((a-4,b,a+4,b+12),fill=(20,18,18))
        if ti!='F': cx.append((a-14,b-14,a+14,b+14))
    a,b=e(2060,2130); g.polygon([(a-26,b+26),(a-26,b-10),(a-17,b-40),(a-8,b-10),(a+8,b-10),(a+17,b-40),(a+26,b-10),(a+26,b+26)],fill=(238,226,196),outline=(20,16,18),width=4); g.ellipse((a-8,b-6,a+8,b+10),fill=(220,90,50),outline=(20,16,18),width=2); cx.append((a-28,b-42,a+28,b+28))
    esc(a,b+52,'Sé dos Afogados',f('Bold',34),(255,226,170),True)
    esc(1060,1990,'Chegada',f('Bold',28),(255,226,170),True)
    for k in REG: n,x,z=REG[k][:3]; a,b=e(x,z); esc(a,b,n,f('BoldItalic',27),(246,238,220),True)
    for k,(n,x,z,ti,r) in SIT.items():
        if ti=='C' and k not in('portagem','penhalta'): a,b=e(x,z); esc(a,b+28,n,f('Regular',21),(230,222,205))
    im.save('mapa.png'); im.convert('RGB').save('mapa.jpg',quality=90)
def vista(nome,cam,alvo,alt,fov=60,w=1600,h=800):
    # raios sobre o relevo, coluna a coluna
    Hh=H.copy(); cc=cor(H,C,AG,MAR,4,1.2)
    for p in EST+[CALC]:
        i=(np.vstack([p[:-1]+(p[1:]-p[:-1])*u for u in np.linspace(0,1,8)])/4).astype(int).clip(0,1023); cc[i[:,1],i[:,0]]=[214,190,140]
    i=(np.vstack([CALC[:-1]+(CALC[1:]-CALC[:-1])*u for u in np.linspace(0,1,120)])/4).astype(int)
    for o in(-1,0,1): Hh[i[:,1],i[:,0]+o]=np.maximum(Hh[i[:,1],i[:,0]+o],14); cc[i[:,1],i[:,0]+o]=[206,190,158]
    def cx_(x,z,lx,lz,y,c):
        a,b=int(x/4),int(z/4); Hh[b-lz:b+lz+1,a-lx:a+lx+1]=y; cc[b-lz:b+lz+1,a-lx:a+lx+1]=c
    cx_(2060,2120,5,11,95,[168,160,152]); cx_(2060,2120,2,11,120,[120,112,120])
    for s in(-1,1): cx_(2060+s*17,2160,2,2,190,[186,176,160]); cx_(2060+s*17,2160,1,1,225,[96,92,112])
    cx_(2060,2085,3,3,150,[150,142,140])
    Hh=np.maximum(Hh,-.75); cam=np.array(cam,float); f=np.array(alvo,float)-cam; f/=np.hypot(*f); r=np.array([-f[1],f[0]])
    fl=w/2/np.tan(np.radians(fov/2)); u=(np.arange(w)-w/2)/fl; hz=int(h*.34)
    v=np.linspace(0,1,h)[:,None,None]; ceu=np.array([70,104,140])*(1-np.clip(v/.36,0,1))+np.array([226,196,160])*np.clip(v/.36,0,1); im=np.broadcast_to(ceu,(h,w,3)).copy()
    topo_=np.full(w,h); d=30.; ys=np.arange(h)[:,None]; nev=np.array([176,186,196.])
    while d<5200:
        x=(cam[0]+(f[0]+r[0]*u)*d)/4; z=(cam[1]+(f[1]+r[1]*u)*d)/4; a=x.astype(int); b=z.astype(int); de=(a>=0)&(b>=0)&(a<1023)&(b<1023)
        a=a.clip(0,1022); b=b.clip(0,1022); fx=np.clip(x-a,0,1); fz=np.clip(z-b,0,1)
        y=np.where(de,(Hh[b,a]*(1-fx)+Hh[b,a+1]*fx)*(1-fz)+(Hh[b+1,a]*(1-fx)+Hh[b+1,a+1]*fx)*fz,-.75)
        c=np.where(de[:,None],cc[b,a],np.array([24,50,70.])); k=1-np.exp(-(d/3600)**1.6); c=c*(1-k)+nev*k
        sy=np.clip(hz+(alt-y)*fl/d,0,h).astype(int); m=(ys>=sy)&(ys<topo_); im=np.where(m[...,None],c[None],im); topo_=np.minimum(topo_,sy); d*=1.0035
    Image.fromarray(im.clip(0,255).astype('u1')).save(nome,quality=90)
if __name__=='__main__':
    import sys
    topo() if sys.argv[1]=='t' else vista('vista.jpg',(2350,4250),(2030,2130),520)if sys.argv[1]=='v' else vista('vista2.jpg',(2330,2900),(2030,2100),150,65)
