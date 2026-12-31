"""Junta tudo o que o jogo lê: caixas por casa, plantas por casa, construções e textos com as novas coordenadas."""
import os,copy,time; t0=time.time()
from monta0 import *
from scipy.spatial import cKDTree
D=pickle.load(open(S+'b.pkl','rb')); C2=pickle.load(open(S+'c.pkl','rb')); F=D['F']; H=D['H']; MAPA=D['MAPA']; SE=D['SE']; CAL=D['CAL']; lug=[F[i] for i in D['lug']]; rec=[F[i] for i in D['rec']]
RJ=json.load(open('/tmp/w4/velho_regras.json')) if os.path.exists('/tmp/w4/velho_regras.json') else RJ
alt=lambda x,z:float(map_coordinates(H,[[(z-Z0)/P],[(x-X0)/P]],order=1,mode='nearest')[0]); r2=lambda v:round(float(v),2)
h=np.hypot; faltou=[]; POR=F['portagem']; POR.c0=(0.,0.); POR.c1=(-260.,230.); POR.k=2; POR.dy=9.; F['calcada'].dy=0.
TO=[f for f in lug+rec if f.id not in('portagem','calcada')]; c0=np.array([f.c0 for f in TO]); rr=np.array([max(f.R,f.ext) for f in TO])
def quem(x,z,id=None,fol=45):
    if id in F and (id=='portagem' or h(F[id].c0[0]-x,F[id].c0[1]-z)<max(F[id].R,F[id].ext)+90): return F[id]
    if abs(x)<46 and -130<z<104: return POR
    d=h(c0[:,0]-x,c0[:,1]-z)-rr; i=int(d.argmin())
    if d[i]>fol: faltou.append((id,round(x),round(z),TO[i].id,round(d[i])))
    return TO[i]
def mp(x,z,id=None): f=quem(x,z,id); a,b=f.vai(x,z); return r2(a),r2(b),f
# caminhos pelas estradas novas
no=np.vstack([q for _,q,_,_ in D['TR']]); ar=[]; o=0
for _,q,_,_ in D['TR']: ar+=[(o+i,o+i+1,h(*(q[i+1]-q[i]))+.01) for i in range(len(q)-1)]; o+=len(q)
kt=cKDTree(no); ar+=[(a,b,h(*(no[a]-no[b]))+.02) for a,b in kt.query_pairs(9.)]; ar=np.array(ar); G=csr_matrix((ar[:,2],(ar[:,0].astype(int),ar[:,1].astype(int))),(len(no),)*2)
def caminho(a,b):
    i,j=kt.query(a)[1],kt.query(b)[1]; d,p=dijkstra(G,directed=False,indices=j,return_predecessors=True); q=[i]
    while q[-1]!=j and p[q[-1]]>=0: q.append(p[q[-1]])
    return no[q],float(d[i])
def ao_longo(q,n,ult=None): # n pontos iguais, sem o primeiro
    l=np.r_[0,np.cumsum(h(*np.diff(q,axis=0).T))]; t=np.linspace(0,l[-1],n+1)[1:]; return [[r2(np.interp(v,l,q[:,0])),r2(np.interp(v,l,q[:,1]))] for v in t]
def corta(q,m): # só os últimos m metros
    l=np.r_[0,np.cumsum(h(*np.diff(q,axis=0).T))]; return q[l>=l[-1]-m]
PORTA=(-260.,222.)
L=copy.deepcopy(LJ)
for l in L['lugares']:
    i=l['id']
    if i in('desembarque','travessia'): continue
    f=F[i]; c=(l['x'],l['z'])
    if i=='portagem': l['x'],l['z']=-260,288
    else: l['x'],l['z']=[r2(v) for v in f.vai(*c)]
    g=lambda x,z:tuple(r2(v) for v in f.vai(x,z))
    if 'fogueira' in l: l['fogueira']=list(g(*l['fogueira']))
    for b in l['bando']: b[1],b[2]=g(b[1],b[2])
    for a in l['arcas']: a[0],a[1]=g(a[0],a[1]); a[3]=None if a[3] is None else r2(a[3]+f.dy)
    for q in l.get('senhores',[]): q['x'],q['z']=g(q['x'],q['z'])
    for p in [l['perdidos']] if 'perdidos' in l else []: p['x'],p['z']=mp(p['x'],p['z'],i)[:2]
for a in L['arcas']: x,z,f=mp(a[0],a[1]); a[0],a[1]=x,z; a[3]=None if a[3] is None else r2(a[3]+f.dy)
for a in L['folhas']: a[0],a[1],_=mp(a[0],a[1])
RN={f.id:f for f in rec}; L['recantos']=[[r['k'],r2(RN['r%d'%n].c1[0]),r2(RN['r%d'%n].c1[1])] for n,r in enumerate(RC) if 'r%d'%n in RN]
NOVO={'portagem':('Ruínas da Portagem','Já não se defende nada aqui. Acende-se o lume e chega.'),'calcada':('A Calçada','Cinco marcos. A lagoa respeita-os.'),'penhalta':('Ruínas de Penhalta','Pedra sobre pedra, e a neve por telhado.'),'rubral':('Ruínas de Rubral','Os fornos arrefeceram. As papoilas não.'),'vidral':('Ruínas de Vidral','Vidro partido, e a luz ainda lá mora.'),'altalua':('Ruínas de Altalua','A lua de pedra caiu um pouco. Só um pouco.'),'carvalhosa':('Ruínas de Carvalhosa','Outubro o ano inteiro, e o salão sem ninguém.')}
for l in L['lugares']:
    if l['id'] in NOVO: l['nome'],l['frase']=NOVO[l['id']]
    if l['id']=='calcada': l.update(x=-260.,z=1190.,raio=150); l['arcas']=[[-256.,1236.,l['arcas'][0][2],None]] if l['arcas'] else []
    elif l['id'] in NOVO: l['raio']=62
L['lugares'].append(dict(id='se',nome='Sé dos Afogados',frase='O sino perdeu os três badalos. Ela não perdeu a conta.',x=-260.,z=1528.,raio=94,fogueira=[-188.,1528.],perigo=4,bioma='',bando=[['afogado',-325.,1490.],['afogado',-322.,1572.],['casco',-352.,1534.],['afogado',-200.,1582.],['carpideira',-196.,1474.]],arcas=[[-362.,1528.,{'ferro':3,'ervas':3,'poder':1},None]]))
L['ronda'].update(portagem=['afogado','rastejo'],paul=['afogado','rastejo','carpideira'],cinza=['afogado','carpideira','enforcado'],lagoa=['afogado','casco','carpideira'],ermo=['enforcado','rastejo','carpideira'],marca=L['ronda']['neve'])
R=copy.deepcopy(RJ)
def anda(v,id=None):
    if isinstance(v,dict):
        id=v.get('id',id) if isinstance(v.get('id',id),str) else id
        if isinstance(v.get('x'),(int,float)) and isinstance(v.get('z'),(int,float)): v['x'],v['z'],_=mp(v['x'],v['z'],id)
        for k,x in v.items():
            if k!='via': anda(x,id)
    elif isinstance(v,list): [anda(x,id) for x in v]
for g in R['gente'].values():
    if 'p' in g: anda(g['p'])
for c in R['cronicas'].values(): anda(c['passos'])
cru=F['cruz'].c1; are=F['areal'].c1; cr=R['cronicas']
q,d1=caminho(cru,PORTA); print('cruz-porta',round(d1)); q=corta(q,170); p=cr['tome']['passos'][2]; p['de'].update(x=r2(q[0][0]),z=r2(q[0][1])); p['via']=ao_longo(q,len(p['via']))
q,d1=caminho(are,cru); print('areal-cruz',round(d1)); qq=corta(q,230)
p=cr['doze']['passos'][2]; p['de'].update(x=r2(qq[0][0]),z=r2(qq[0][1])); p['via']=ao_longo(qq,len(p['via'])); p=cr['doze']['passos'][1]; m=qq[::-1][int(len(qq)*.35):]; p['via']=[[r2(m[0][0]),r2(m[0][1])]]+ao_longo(m,len(p['via'])-1); a=cr['doze']['passos'][0]['pontos'][0]; a['x'],a['z']=p['via'][0]
q,d1=caminho(F['estalagem'].c1,cru); print('estalagem-cruz',round(d1)); qq=corta(q,260); p=cr['sal']['passos'][1]; p['de'].update(x=r2(qq[0][0]),z=r2(qq[0][1])); p['de'].pop('id',None); p['via']=ao_longo(qq,len(p['via'])); fim=p['via'][-1]
p=cr['sal']['passos'][2]; p['p'].update(x=fim[0],z=fim[1]); q,d1=caminho(cru,PORTA); q=corta(q,240); p=cr['sal']['passos'][3]; p['de'].update(x=r2(q[0][0]),z=r2(q[0][1])); p['de'].pop('id',None); p['via']=ao_longo(q,len(p['via']))
ang=lambda v:round((v+np.pi)%(2*np.pi)-np.pi,3)
def rod(o,f): o['x'],o['z']=[r2(v) for v in f.vai(o['x'],o['z'])]; o['ry']=ang(o.get('ry',0)+f.k*np.pi/2); o['y']=r2(o.get('y',0)+f.dy) if 'y' in o else o.get('y')
for c in R['colegios']: rod(c,F[c['id']])
for k,b in R['bocas'].items(): rod(b,F['boca_'+k])
SP=json.load(open(REPO+'data/suspensos.json')) if not os.path.exists(S+'velho_suspensos.json') else json.load(open(S+'velho_suspensos.json'))
for s in SP:
    if 'x' in s: s['x'],s['z'],_=mp(s['x'],s['z'])
M={k:copy.deepcopy(v) for k,v in W.items() if k not in('cidades','ruas','sitios','trilhos','estradas','pontes','luzes','colunas','fogos')}
M['nomes']=C2['NOMES']; M['luzes']=C2['LZ']; M['estradas']=[np.c_[q,y].round(2).tolist() for _,q,y,_ in D['TR']]; M['pontes']=[{k:p[k] for k in p if k!='fundo'} for p in D['PON']]; M['trilhos']=[q.round(2).tolist() for q in D['TRI']]
for l in M['lugares']:
    f=F[l['id']]; l['x'],l['z']=(-260.,288.) if l['id']=='portagem' else [r2(v) for v in f.vai(l['x'],l['z'])]; l['y']=r2(alt(l['x'],l['z']))
    if 'fogo' in l and l['fogo']: a,b=rot(f.k,*l['fogo']); l['fogo']=[r2(a),r2(b)]
M['recantos']=[]
for n,r in enumerate(RC):
    f=RN.get('r%d'%n)
    if not f: continue
    r=copy.deepcopy(r); r['x'],r['z']=[r2(v) for v in f.vai(r['x'],r['z'])]; r['y']=r2(alt(r['x'],r['z'])); r['ry']=ang(r['ry']+f.k*np.pi/2)
    if r.get('arca'): r['arca']=[r2(v) for v in f.vai(*r['arca'])]
    M['recantos'].append(r)
for c in M['colegios']: rod(c,F[c['id']])
R=json.loads(json.dumps(R,ensure_ascii=False).replace('fogueiras de vigia','fogueiras').replace('fogueira de vigia','fogueira'))
for k,v in(('lugares',L),('regras',R),('suspensos',SP),('mundo',M)): json.dump(v,open(S+k+'.json','w'),ensure_ascii=False,separators=(',',':'))
json.dump(MAPA,open(S+'mapa.json','w')); print('longe de tudo',faltou)
# construções
PCN=[]
for f in lug+rec:
    if f.tipo=='C' or f.id=='calcada': continue
    for p in f.pc:
        x,z=f.vai(p['o'][0],p['o'][2]); c=p['c']; a=rot(f.k,c[0],c[2]); b=rot(f.k,c[0]+c[3],c[2]+c[5])
        PCN.append({**{k:v for k,v in p.items() if k not in('o','c')},'o':[r2(x),r2(p['o'][1]+f.dy),r2(z)],'c':[min(a[0],b[0]),c[1],min(a[1],b[1]),abs(a[0]-b[0]),c[4],abs(a[1]-b[1])],'g':f.k})
nv=S+'novas.json'; NV=json.load(open(nv)) if os.path.exists(nv) else dict(pecas=[],luzes=[]); PCN+=NV['pecas']; json.dump(dict(pecas=PCN,rios=C2['RI'],luzes=NV['luzes']),open(S+'pecas.json','w'))
# caixas por casa de 32 m
CX=C2['CX']; e=S+'novas_cx.bin'; CX=np.vstack([CX,np.fromfile(e,'<f4').reshape(-1,7)]) if os.path.exists(e) else CX
def parte(b): # corta as compridas por casas
    r=[]
    for q in b:
        i0,i1=int((q[0]-X0)//32),int((q[1]-1e-3-X0)//32); k0,k1=int((q[4]-Z0)//32),int((q[5]-1e-3-Z0)//32)
        for i in range(max(i0,0),min(i1,127)+1):
            for k in range(max(k0,0),min(k1,127)+1):
                a=max(q[0],X0+i*32-(.5 if i>i0 else 0)); c=min(q[1],X0+i*32+32+(.5 if i<i1 else 0)); d=max(q[4],Z0+k*32-(.5 if k>k0 else 0)); g=min(q[5],Z0+k*32+32+(.5 if k<k1 else 0)); r.append((k*128+i,a,c,q[2],q[3],d,g,q[6]))
    return np.array(r)
B=parte(CX); B=B[np.argsort(B[:,0],kind='stable')]; B[:,1:].astype('<f4').tofile(S+'caixas.bin'); np.r_[0,np.cumsum(np.bincount(B[:,0].astype(int),minlength=128*128))].astype('<i4').tofile(S+'caixas_em.bin')
# plantas: fora das paredes
x,y,z,t,e,hh,a=C2['fl']; mu=np.zeros((4096,4096),bool); g=np.array([H[int(np.clip((v-Z0)/4,0,1024)),int(np.clip((u-X0)/4,0,1024))] for u,v in zip((CX[:,0]+CX[:,1])/2,(CX[:,4]+CX[:,5])/2)]); c=CX[(CX[:,3]>g+.3)&(CX[:,2]<g+4)]
q=np.clip(np.floor(np.c_[c[:,0]-X0,c[:,1]-X0,c[:,4]-Z0,c[:,5]-Z0]).astype(int),0,4095)
for u in q: mu[u[2]:u[3]+1,u[0]:u[1]+1]=True
dm=edt(~mu).astype('f4'); d=dm[np.clip((z-Z0).astype(int),0,4095),np.clip((x-X0).astype(int),0,4095)]; TP=W['tipos']; ARV=np.isin(t,[TP.index(k) for k in('palma','acacia','manso','betula','chorao','gigante','dragoeiro','espinheiro','nevado','ardida','cipreste','cogumelo','pinheiro','seca','outono','bordo','verde','azulada','agulha','lilas')])
ok=(d>=np.where(ARV,2.6,.9))&(x>X0+2)&(z>Z0+2)&(x<X0+4094)&(z<Z0+4094); x,y,z,t,e,hh,a=[v[ok] for v in(x,y,z,t,e,hh,a)]
i=((x-X0)//64).astype(int); k=((z-Z0)//64).astype(int); ca=k*64+i; o=np.argsort(ca,kind='stable'); u=np.zeros((len(x),6),'<u2'); u[:,0]=((x-X0-i*64)*512+8192).round(); u[:,1]=((z-Z0-k*64)*512+8192).round(); u[:,2]=((y+40)*160).round().clip(0,65535); u[:,4]=(e*4096).round(); u[:,5]=(hh*4096).round(); b=u.view('u1').reshape(-1,12); b[:,6]=np.round(a/(2*np.pi)*256).astype(int)%256; b[:,7]=t; b[o].tofile(S+'flora.bin'); np.r_[0,np.cumsum(np.bincount(ca,minlength=4096))].astype('<i4').tofile(S+'flora_em.bin')
D['VIA'].tofile(S+'via.bin'); C2['BIO'].tofile(S+'bio.bin'); print('peças',len(PCN),'caixas',len(B),'plantas',len(x),'estradas',len(M['estradas']),'pontes',len(M['pontes']),round(time.time()-t0))
