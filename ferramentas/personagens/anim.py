# junta os clipes escolhidos das duas bibliotecas num .glb so com esqueleto
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
U1={'Idle_Loop':'parado','Walk_Loop':'andar','Jog_Fwd_Loop':'correr','Sprint_Loop':'disparar','Jump_Start':'salto','Jump_Loop':'no_ar','Jump_Land':'pousa','Roll':'rola','Sword_Idle':'guarda','Hit_Chest':'ferido','Hit_Head':'ferido_b','Death01':'morte','Spell_Simple_Enter':'magia_abre','Spell_Simple_Idle_Loop':'magia_segura','Spell_Simple_Shoot':'magia_solta','Spell_Simple_Exit':'magia_fecha','Interact':'mexer','Idle_Talking_Loop':'falar','Idle_Torch_Loop':'tocha','Sitting_Idle_Loop':'sentado','Sitting_Talking_Loop':'sentado_fala','Fixing_Kneeling':'ajoelhado','Walk_Formal_Loop':'andar_b','PickUp_Table':'apanhar','Crouch_Idle_Loop':'agachado','Push_Loop':'empurrar','Swim_Fwd_Loop':'nadar','Swim_Idle_Loop':'boiar','Punch_Cross':'soco'}
U2={'Sword_Regular_A':'golpe_1','Sword_Regular_B':'golpe_2','Sword_Regular_C':'golpe_3','Sword_Regular_A_Rec':'golpe_1_volta','Sword_Regular_B_Rec':'golpe_2_volta','Sword_Heavy_Combo':'golpe_forte','Sword_Dash':'investida','Sword_Block':'aparar','Idle_Shield_Loop':'aparar_segura','Hit_Knockback':'derrubado','LayToIdle':'levantar','Idle_FoldArms_Loop':'bracos_cruzados','Idle_Lantern_Loop':'lanterna','Farm_Harvest':'colher','Farm_Watering':'regar','TreeChopping_Loop':'lenha','Walk_Carry_Loop':'carregar','Yes':'sim','Idle_No_Loop':'nao','Zombie_Idle_Loop':'z_parado','Zombie_Scratch':'z_garra','Zombie_Walk_Fwd_Loop':'z_andar','OverhandThrow':'arremesso','Slide_Start':'desliza','Melee_Hook':'gancho','Consume':'beber','Idle_Rail_Call':'chamar'}
A,ab=ler('UAL1_Standard.glb');B,bb=ler('a2/Unreal-Godot/UAL2_Standard.glb')
nome={n['name']:i for i,n in enumerate(A['nodes'])}
sai=bytearray();ac=[];bv=[]
def poe(x,tipo):
    x=np.ascontiguousarray(x,np.float32);o=len(sai);sai.extend(x.tobytes());bv.append({'buffer':0,'byteOffset':o,'byteLength':x.nbytes})
    a={'bufferView':len(bv)-1,'componentType':5126,'count':len(x),'type':tipo}
    if tipo=='SCALAR':a['min']=[float(x.min())];a['max']=[float(x.max())]
    ac.append(a);return len(ac)-1
def corta(t,v,tol):
    # tira chaves que a interpolacao linear ja da
    k=[0];i=0;n=len(t)
    while i<n-1:
        f=i+1
        for g in range(i+2,min(n,i+14)):
            w=((t[i+1:g]-t[i])/(t[g]-t[i]))[:,None];e=np.abs(v[i]*(1-w)+v[g]*w-v[i+1:g]).max()
            if e>tol:break
            f=g
        k.append(f);i=f
    return k
an=[]
for j,b,M in((A,ab,U1),(B,bb,U2)):
    for a in j['animations']:
        if a['name'] not in M:continue
        ch=[];sm=[]
        for c in a['channels']:
            n=j['nodes'][c['target']['node']]['name'];p=c['target']['path']
            if p=='scale' or n not in nome or 'leaf' in n or n=='Armature':continue
            if p=='translation' and n!='pelvis':continue
            s=a['samplers'][c['sampler']];t=acc(j,b,s['input'])[:,0].astype(np.float64);v=acc(j,b,s['output']).astype(np.float64)
            assert s.get('interpolation','LINEAR')=='LINEAR'
            t=t-0
            if p=='rotation':
                for q in range(1,len(v)):
                    if np.dot(v[q],v[q-1])<0:v[q]=-v[q]
            k=corta(t,v,0.0012 if p=='rotation' else 0.0015) if len(t)>1 else [0]
            sm.append({'input':poe(t[k],'SCALAR'),'output':poe(v[k],'VEC4' if p=='rotation' else 'VEC3'),'interpolation':'LINEAR'})
            ch.append({'sampler':len(sm)-1,'target':{'node':nome[n],'path':p}})
        an.append({'name':M[a['name']],'channels':ch,'samplers':sm})
print(len(an),set(U1.values())|set(U2.values())-{x['name'] for x in an} if len(an)!=len(U1)+len(U2) else 'todos')
# esqueleto precisa de uma pele: triangulo minimo invisivel
sk=A['skins'][0];ibm=acc(A,ab,sk['inverseBindMatrices'])
o=len(sai);sai.extend(ibm.tobytes());bv.append({'buffer':0,'byteOffset':o,'byteLength':ibm.nbytes});ac.append({'bufferView':len(bv)-1,'componentType':5126,'count':len(ibm),'type':'MAT4'});im=len(ac)-1
pos=poe(np.array([[0,0,0],[.001,0,0],[0,.001,0]]),'VEC3');ac[pos]['min']=[0,0,0];ac[pos]['max']=[.001,.001,0]
o=len(sai);x=np.zeros((3,4),np.uint8);sai.extend(x.tobytes());bv.append({'buffer':0,'byteOffset':o,'byteLength':12});ac.append({'bufferView':len(bv)-1,'componentType':5121,'count':3,'type':'VEC4'});jo=len(ac)-1
we=poe(np.array([[1,0,0,0]]*3),'VEC4')
nodes=[]
for n in A['nodes']:
    m={k:v for k,v in n.items() if k in('name','translation','rotation','scale','children')}
    if 'mesh' in n:m.update(mesh=0,skin=0)
    nodes.append(m)
J={'asset':{'version':'2.0'},'scene':0,'scenes':A['scenes'],'nodes':nodes,'meshes':[{'name':'vazio','primitives':[{'attributes':{'POSITION':pos,'JOINTS_0':jo,'WEIGHTS_0':we}}]}],'skins':[{**{k:v for k,v in sk.items() if k!='inverseBindMatrices'},'inverseBindMatrices':im}],'animations':an,'accessors':ac,'bufferViews':bv,'buffers':[{'byteLength':len(sai)}]}
d=json.dumps(J,separators=(',',':')).encode();d+=b' '*(-len(d)%4);sai+=b'\0'*(-len(sai)%4)
out=sys.argv[1];open(out,'wb').write(struct.pack('<III',0x46546C67,2,28+len(d)+len(sai))+struct.pack('<II',len(d),0x4E4F534A)+d+struct.pack('<II',len(sai),0x004E4942)+bytes(sai))
print(os.path.getsize(out)/1e6,'MB')
for a in an: print(a['name'],round(max(ac[s['input']]['max'][0] for s in a['samplers']),2),end='; ')
