import numpy as np,colorsys
from PIL import Image,ImageFilter
from concurrent.futures import ThreadPoolExecutor
O='/home/user/oakhaven-mundo-vfx/mundo_vfx/figuras/texturas/'
def ab(p,t=1024):return Image.open(p).convert('RGB').resize((t,t),Image.LANCZOS)
def hsv(a):
    mx=a.max(-1);mn=a.min(-1);d=mx-mn+1e-6;r,g,b=a[...,0],a[...,1],a[...,2]
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))/6;return h,d/(mx+1e-6),mx
def salva(a,n,q=90):Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(O+n+'.jpg',quality=q)
rng=np.random.default_rng(3)
def nuvem(t,f):
    s=np.zeros((t,t));w=1
    for k in range(5):
        n=f*2**k;im=Image.fromarray((rng.random((n,n))*255).astype(np.uint8));im=Image.fromarray(np.tile(np.asarray(im),(3,3))).resize((3*t,3*t),Image.BICUBIC).crop((t,t,2*t,2*t));s+=w*np.asarray(im)/255.;w*=.55
    return (s-s.min())/np.ptp(s)
suj=nuvem(1024,6);fino=nuvem(1024,40)
def ranger():
    a=np.asarray(ab('of/Textures/Ranger/T_Ranger_BaseColor.png')).astype(np.float32)/255
    h,s,v=hsv(a);verde=np.clip((np.abs(h-.36)<.14).astype(float)*np.clip((s-.25)*5,0,1),0,1)
    L=a@np.array([.3,.59,.11]);esc=verde*np.clip((.22-L)*14,0,1);cla=verde-esc
    couro=1-verde
    for n,c1,c2,cc,sat in[('vigia',(.20,.22,.26),(.13,.135,.15),(.62,.55,.50),.55),('cinzeira',(.235,.055,.06),(.115,.10,.105),(.60,.47,.42),.7),('guarda',(.17,.23,.34),(.20,.19,.175),(.72,.62,.54),.75),('morto',(.12,.155,.16),(.10,.12,.12),(.42,.44,.42),.35)]:
        g=L[...,None];o=np.zeros_like(a)
        cw=(g+(a-g)*sat)*np.array(cc)/.8
        o=cw*couro[...,None]+np.array(c1)*(L/.30)[...,None]*cla[...,None]+np.array(c2)*(.55+L/.11*.45)[...,None]*esc[...,None]
        o*=(.72+.42*suj)[...,None]*(.9+.2*fino)[...,None];salva(o,'ranger_'+n)
def campones():
    for n,p,sat,cor in[('a','T_Peasant_BaseColor',.7,(.86,.84,.80)),('b','T_Peasant_2_BaseColor',.85,(1.1,1.08,1.05))]:
        a=np.asarray(ab(f'of/Textures/Peasant/{p}.png')).astype(np.float32)/255;g=(a@np.array([.3,.59,.11]))[...,None]
        salva((g+(a-g)*sat)*np.array(cor)*(.66+.45*suj)[...,None]*(.88+.24*fino)[...,None],'campones_'+n)
def pele():
    T='bc/Base Characters/Textures/'
    ml=np.asarray(ab(T+'T_Superhero_Male_Ligh.png')).astype(np.float32)/255;md=np.asarray(ab(T+'T_Superhero_Male_Dark.png')).astype(np.float32)/255
    fl=np.asarray(ab(T+'T_Superhero_Female_Light_BaseColor.png')).astype(np.float32)/255;fd=np.asarray(ab(T+'T_Superhero_Female_Dark_BaseColor.png')).astype(np.float32)/255
    f=(.9+.16*fino)[...,None]
    def dess(a,s,c):g=(a@np.array([.3,.59,.11]))[...,None];return (g+(a-g)*s)*np.array(c)
    salva(dess(ml,.72,(.93,.88,.86))*f,'pele_m');salva(dess(md,.85,(1,.97,.95))*f,'pele_m_escura');salva(dess(fl,.70,(.95,.90,.88))*f,'pele_f');salva(dess(fd,.85,(1,.97,.95))*f,'pele_f_escura')
    m=np.clip((nuvem(1024,9)-.52)*6,0,1)[...,None];v=np.clip(1-np.abs(nuvem(1024,14)-.5)*26,0,1)[...,None]
    z=dess(ml,.12,(.60,.66,.58));z=z*(1-.45*m)+np.array([.17,.10,.09])*.45*m;z=z*(1-.38*v)+np.array([.10,.07,.13])*.38*v;salva(z*f*(.62+.5*suj)[...,None],'pele_morta')
    b=dess(ml,.30,(.62,.52,.47));b=b*(1-.35*m)+np.array([.26,.11,.08])*.35*m;salva(b*f*(.7+.4*suj)[...,None],'pele_bruto')
def resto():
    ab('of/Textures/Ranger/T_Ranger_Normal.png').save(O+'ranger_n.png');ab('of/Textures/Peasant/T_Peasant_Normal.png').save(O+'campones_n.png')
    ab('of/Textures/Ranger/T_Ranger_ORM.png').save(O+'ranger_orm.jpg',quality=90);ab('of/Textures/Peasant/T_Peasant_ORM.png').save(O+'campones_orm.jpg',quality=90)
    T='bc/Base Characters/Textures/';ab(T+'T_Superhero_Male_Normal.png').save(O+'pele_m_n.png');ab(T+'T_Superhero_Female_Normal.png').save(O+'pele_f_n.png')
    h=np.asarray(ab(T+'T_Hair_1_BaseColor.png',512).convert('L')).astype(np.float32)/255;salva(np.repeat((h/h.mean()*.6)[...,None],3,-1),'cabelo');ab(T+'T_Hair_1_Normal.png',512).save(O+'cabelo_n.png')
    h2=np.asarray(ab(T+'T_Hair_2_BaseColor.png',512).convert('L')).astype(np.float32)/255;salva(np.repeat((h2/h2.mean()*.6)[...,None],3,-1),'cabelo_b');ab(T+'T_Hair_2_Normal.png',512).save(O+'cabelo_b_n.png')
    Image.open(T+'T_Eye_Brown.png').convert('RGB').save(O+'olho.png')
    # aco gasto: r=claro, g=rugosidade, b=ferrugem ; normal martelada
    t=512;n1=nuvem(t,5);n2=nuvem(t,30);r=np.zeros((t,t))
    from PIL import ImageDraw
    im=Image.new('L',(t,t));d=ImageDraw.Draw(im)
    for i in range(260):
        x,y=rng.random(2)*t;a=rng.normal(.4,.6);l=rng.random()*60+8;d.line((x,y,x+np.cos(a)*l,y+np.sin(a)*l),fill=int(80+rng.random()*170))
    r=np.asarray(im.filter(ImageFilter.GaussianBlur(.6)))/255.
    salva(np.stack([.55+.16*n2+.25*r-.12*n1,.30+.32*n1+.08*n2-.14*r,np.clip((n1*.75+n2*.25-.66)*3.5,0,.8)],-1),'aco')
    H=nuvem(t,10)*2.2+n2*.35-r*.35;gx=np.roll(H,-1,1)-np.roll(H,1,1);gy=np.roll(H,-1,0)-np.roll(H,1,0);N=np.stack([-gx*2,gy*2,np.ones_like(H)],-1);N/=np.linalg.norm(N,axis=-1,keepdims=True);Image.fromarray(((N*.5+.5)*255).astype(np.uint8)).save(O+'aco_n.png')
with ThreadPoolExecutor(4) as e:[x.result() for x in[e.submit(f) for f in(ranger,campones,pele,resto)]]
