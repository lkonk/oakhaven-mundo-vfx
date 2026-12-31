"""Geografia nova de 4 x 4 km. x para leste, z para sul, em metros (0..4096). Uma amostra por 4 m."""
import numpy as np, heapq
from scipy.ndimage import gaussian_filter, zoom, distance_transform_edt as edt
N=1024; M=4096; P=M/N
rng=np.random.default_rng(431231)
def ru(f,o=5,g=.5,s=0):
    r=np.random.default_rng(900+s); t=np.zeros((N,N)); a=1; q=0
    for _ in range(o):
        n=int(f)+4; h=zoom(r.random((n,n)),N/(n-3),order=3)[:N,:N]
        t+=a*h; q+=a; a*=g; f*=2
    return t/q*2-1
# id: nome, x, z, altura, rugosidade, cor, anel (ordem em que se abre)
REG={
'costa':('Costa do Farol',1150,3300,16,8,(134,150,96),1),'portagem':('Ruínas da Portagem',2050,3290,12,5,(146,150,104),1),
'arcos':('Costa dos Arcos',2960,3420,26,12,(170,158,104),1),'paul':('Paul dos Afogados',1420,2720,3,3,(78,104,82),1),
'breu':('Mata do Breu',640,2980,34,16,(44,74,58),2),'lancas':('Campo das Lanças',2660,2820,22,8,(160,140,82),2),
'cinza':('Santa Cinza',2060,2810,12,5,(150,146,132),2),'lagoa':('Lagoa Negra',2060,2130,-9,3,(60,86,92),4),
'roxo':('Vale Roxo',470,2350,48,16,(122,86,134),2),'papoila':('Campos de Papoila',1270,2200,22,8,(178,82,62),2),
'azul':('Floresta Azul',930,1800,46,16,(56,102,128),3),'fontes':('Jardins da Vertedora',1560,1700,44,10,(104,142,112),3),
'reis':('Campos dos Reis',2880,2240,38,10,(150,146,100),3),'lumes':('Baixa dos Lumes',3230,2900,12,8,(96,120,92),2),
'ossario':('Ossário das Dunas',3700,2780,26,14,(214,184,124),3),'brasa':('Terra Ardida',3420,2320,66,24,(112,60,46),3),
'ermo':('Terras de Cinza',2660,1690,58,14,(126,120,116),4),'penedia':('Penedia Vermelha',3640,1810,112,34,(186,92,56),4),
'outono':('Terras do Carvalho-Rei',480,1560,78,18,(196,126,52),3),'lua':('Colinas da Lua',1130,1330,98,22,(150,164,176),4),
'cascatas':('Vale das Cascatas',1860,1390,64,20,(84,132,104),4),'olhos':('Planície dos Olhos',3080,1330,92,8,(156,150,84),4),
'sorvedouro':('Terras do Sorvedouro',3680,1220,96,14,(116,104,96),5),'laminas':('Vale das Lâminas',2470,1180,82,20,(128,138,132),4),
'pontes':('Desfiladeiro das Pontes',1960,900,150,26,(120,128,112),5),'marca':('Ruínas de Penhalta',1480,960,146,20,(132,138,112),5),
'serra':('Serra Calva',900,850,214,60,(138,130,120),5),'bruma':('Esporões da Bruma',380,960,150,70,(110,130,132),5),
'neve':('Cumes Brancos',1420,460,300,80,(222,228,236),6),'geada':('Muralhas da Geada',2150,430,330,50,(186,212,232),6),
'prumo':('Planalto Suspenso',2860,740,226,12,(140,150,120),5),'ilhas':('Arquipélago do Céu',3560,560,150,20,(130,156,150),6)}
IDS=list(REG)
zz,xx=np.mgrid[0:N,0:N]*P
dx=ru(6,5,.5,1)*190; dz=ru(6,5,.5,2)*190
D=np.stack([np.hypot(xx+dx-REG[k][1],zz+dz-REG[k][2]) for k in IDS])
W=np.exp(-(D-D.min(0))/52); W/=W.sum(0); DONO=D.argmin(0)
H=sum(W[i]*REG[k][3] for i,k in enumerate(IDS))
R=sum(W[i]*REG[k][4] for i,k in enumerate(IDS))
cr=1-np.abs(ru(9,6,.52,3))*2
H=H+R*(cr*1.05+ru(26,4,.5,4)*.4)
def w(*k): return sum(W[IDS.index(a)] for a in k)
# mesas da penedia e do planalto: degraus
q=np.floor((H+ru(12,4,.5,5)*20)/30)*30+15; m=np.clip(w('penedia')*1.4,0,1); H=H*(1-m)+q*m
# lâminas: cristas paralelas
H+=w('laminas')*np.clip(np.sin((xx*.8+zz*.6+dx*.7)/34),0,1)**3*46
# dunas
H+=w('ossario')*np.abs(np.sin((xx*.5-zz*.9+dx)/40))*14
# sorvedouro: poço em espiral
r=np.hypot(xx-3680,zz-1220); a=np.arctan2(zz-1220,xx-3680)
H-=np.clip(1-r/300,0,1)**.8*150-np.clip(1-r/300,0,1)*8*np.sin(a*2+r/26)
# céu: abismo com ilhas de rocha
c=np.clip(w('ilhas')*1.5,0,1); pil=np.clip((ru(20,2,.4,8)-.12)*9,0,1); H=H*(1-c)+(pil*(196+ru(30,3,.5,9)*12)+(1-pil)*-22)*c
# costa: mar em volta, com recorte
X=np.abs(xx-2048)/1920; Z=np.where(zz<1930,(1930-zz)/1870,(zz-1930)/1680); v=(X**3.2+Z**3.2)**(1/3.2)
borda=(1-v)*1900+ru(5,3,.5,6)*430+ru(16,4,.55,7)*130+10
borda=np.minimum(borda,np.minimum(np.minimum(xx,M-xx),zz)*1.0-95+ru(9,4,.55,31)*70)
H=np.where(borda<0,np.maximum(-30,borda*.25),H*np.clip(borda/110,0,1)**.6+ (1-np.clip(borda/110,0,1))*1)
# ilha da chegada, ilhéus
for ix,iz,ir,ih in ((2120,3850,125,16),(1500,3800,60,20),(2700,3870,70,26),(3330,3800,55,30),(820,3790,50,24)):
    d=np.hypot(xx-ix+dx*.2,zz-iz+dz*.2)/ir; H=np.maximum(H,np.clip((1-d+ru(22,3,.5,21)*.45)*2.2,-1,1)*ih)
# lagoa e o rochedo da Sé
d=np.hypot((xx-2060)/1.18+dx*.6+ru(9,3,.5,22)*150,zz-2130+dz*.6+ru(9,3,.5,23)*170); L=np.clip((d-430)/170,0,1); H=np.where(d<600,H*L+(-11)*(1-L),H)
s=np.hypot(xx-2060,zz-2130)+ru(18,4,.55,24)*75; H=np.maximum(H,np.clip((175-s)/60,0,1)**.6*46-6)
def linha(p):
    p=np.array(p,float); o=[]
    for i in range(len(p)-1):
        a,b=p[max(i-1,0)],p[i]; c,d=p[i+1],p[min(i+2,len(p)-1)]; n=int(np.hypot(*(c-b))/4)+1
        t=np.linspace(0,1,n,False)[:,None]; o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.vstack(o+[p[-1:]])
RIOS={'Rio da Geada':([(2140,560),(2010,760),(1960,930),(1900,1130),(1850,1330),(1900,1500),(1950,1640),(1990,1740)],15),
'Rio Afogado':([(1980,2560),(1900,2680),(1840,2860),(1720,3010),(1640,3200),(1660,3400),(1640,3620),(1660,3900)],26),
'Rio do Paul':([(980,1010),(1040,1180),(980,1420),(1080,1620),(1060,1860),(1130,2060),(1080,2300),(1230,2520),(1390,2700),(1560,2840),(1720,3010)],13),
'Rio de Brasa':([(3330,1290),(3170,1400),(3080,1520),(3150,1720),(3080,1960),(3150,2200),(3080,2480),(3130,2760),(3260,3000),(3380,3240),(3360,3500),(3380,3800)],13)}
AGUA=np.zeros((N,N),bool); RL={}
for nome,(p,lg) in RIOS.items():
    l=linha(p); l[:,0]+=np.interp(l[:,1],np.arange(0,M,64),rng.normal(0,14,M//64)); i=np.clip((l/P).astype(int),0,N-1)
    h=np.minimum.accumulate(gaussian_filter(H,6)[i[:,1],i[:,0]]-4)
    if nome=='Rio Afogado': h[:]=np.minimum(h,-1.5)
    RL[nome]=(l.copy(),h.copy(),lg)
    mk=np.ones((N,N),bool); mk[i[:,1],i[:,0]]=False; dd,(iz,ix)=edt(mk,return_indices=True); dd*=P
    alt=np.full((N,N),1e9); alt[i[:,1],i[:,0]]=h; f=alt[iz,ix]
    k=np.clip((dd-lg)/(lg*3.2+np.maximum(H-f,0)*.55),0,1); k=k*k*(3-2*k); H=np.minimum(H,(f-3)*(1-k)+np.maximum(H,f-3)*k); AGUA|=dd<lg
H=gaussian_filter(H,.7); MAR=H<-.75
import pickle; pickle.dump(RL,open('rios.pkl','wb'))
# lugares: id -> (nome, x, z, tipo). C = cidade em ruína, F = marco, M = masmorra, B = chefe
def pt(r,a=0,b=0): return REG[r][1]+a,REG[r][2]+b
