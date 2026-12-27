import bpy,bmesh,sys,math,random,os
from mathutils import Vector,Matrix
import os; R=os.path.dirname(os.path.abspath(__file__))+'/';OF=R+'of/Exports/glTF (Godot-Unreal)/Outfits/';MP=R+'of/Exports/glTF (Godot-Unreal)/Modular Parts/';BC=R+'bc/Base Characters/Godot - UE/';HA=R+'bc/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/'
OUT=sys.argv[-1]
MAT={'MI_Ranger':'ranger','MI_Peasant':'campones','MI_Regular_Male':'pele','MI_Regular_Female':'pele','MI_Superhero_Male':'pele','MI_Superhero_Female':'pele','MI_Eyes':'olhos','MI_Hair_1':'cabelo','MI_Hair_2':'cabelo'}
def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)
class Boneco:
    def __init__(s):
        bpy.ops.wm.read_factory_settings(use_empty=True);s.arm=None;s.pecas=[]
    def traz(s,p,so=None,sem=(),razao=1.0,corta=None,sufixo=''):
        antes=set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=p,bone_heuristic='BLENDER',import_shading='NORMALS')
        novos=[o for o in bpy.data.objects if o not in antes]
        arm=next((o for o in novos if o.type=='ARMATURE'),None)
        if s.arm is None: s.arm=arm
        r=[]
        for o in novos:
            if o.type!='MESH':continue
            if not o.vertex_groups or (so and not any(k in o.name for k in so)) or any(k in o.name for k in sem):
                bpy.data.objects.remove(o);continue
            for i,m in enumerate(o.data.materials):
                b=m.name.split('.')[0];o.data.materials[i]=mat(MAT.get(b,b)+(sufixo if MAT.get(b,b) in('cabelo','ranger') else ''))
            o.data.uv_layers[0].name='UVMap'
            while len(o.data.uv_layers)>1:o.data.uv_layers.remove(o.data.uv_layers[-1])
            while o.data.color_attributes:o.data.color_attributes.remove(o.data.color_attributes[0])
            mw=o.matrix_world.copy();o.parent=None;o.matrix_world=mw
            bpy.context.view_layer.objects.active=o
            for x in bpy.context.selected_objects:x.select_set(False)
            o.select_set(True);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
            o.modifiers.clear()
            if corta:s.filtra(o,corta)
            if razao<1:s.decima(o,razao)
            r.append(o)
        if arm and arm is not s.arm:bpy.data.objects.remove(arm)
        s.pecas+=r;return r
    def dom(s,o,v):
        g=max(v.groups,key=lambda g:g.weight,default=None);return o.vertex_groups[g.group].name if g else ''
    def filtra(s,o,f):
        d=[f(s.dom(o,v),v.co) for v in o.data.vertices]
        bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm,geom=[q for q in bm.faces if not all(d[v.index] for v in q.verts)],context='FACES')
        bm.to_mesh(o.data);bm.free()
    def decima(s,o,r):
        m=o.modifiers.new('d','DECIMATE');m.ratio=r;s.aplica(o)
    def aplica(s,o):
        bpy.context.view_layer.objects.active=o
        for m in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=m.name)
    def rigido(s,o,osso,m):
        o.data.materials.clear();o.data.materials.append(mat(m))
        g=o.vertex_groups.new(name=osso);g.add(range(len(o.data.vertices)),1,'REPLACE');s.pecas.append(o);return o
    def osso(s,n,ponta=False):
        b=s.arm.data.bones[n];return s.arm.matrix_world@(b.tail_local if ponta else b.head_local)
    def casca(s,corpo,f,sobe,grosso,m,suaviza=8,razao=.5,incha=None):
        o=corpo.copy();o.data=corpo.data.copy();bpy.context.collection.objects.link(o);s.filtra(o,f)
        bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0008)
        for i in range(suaviza):bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        for i in range(4):bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if v.is_boundary],factor=.4,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        bm.normal_update()
        for v in bm.verts:v.co+=v.normal*(sobe+(incha(v.co) if incha else 0))
        bm.to_mesh(o.data);bm.free();s.decima(o,razao)
        x=o.modifiers.new('s','SOLIDIFY');x.thickness=grosso;x.offset=1
        x=o.modifiers.new('b','BEVEL');x.width=.004;x.segments=1;x.limit_method='ANGLE';x.angle_limit=1.0;s.aplica(o)
        o.data.materials.clear();o.data.materials.append(mat(m))
        for p in o.data.polygons:p.material_index=0
        s.uvcubo(o,2.2);s.pecas.append(o);return o
    def uvcubo(s,o,k):
        if not o.data.uv_layers:o.data.uv_layers.new(name='UVMap')
        u=o.data.uv_layers[0].data
        for p in o.data.polygons:
            n=p.normal;a=max(range(3),key=lambda i:abs(n[i]))
            for l in p.loop_indices:
                c=o.data.vertices[o.data.loops[l].vertex_index].co;q=[c[i] for i in range(3) if i!=a];u[l].uv=(q[0]*k,q[1]*k)
    def malha(s,verts,faces,nome='m'):
        me=bpy.data.meshes.new(nome);me.from_pydata([tuple(v) for v in verts],[],faces);me.update();o=bpy.data.objects.new(nome,me);bpy.context.collection.objects.link(o)
        s.uvcubo(o,2.2);return o
    def cone(s,base,ponta,r,osso,m,lados=6,curva=Vector()):
        d=(ponta-base);z=d.normalized();x=z.orthogonal().normalized();y=z.cross(x);V=[];F=[]
        n=4
        for i in range(n):
            t=i/n;c=base+d*t+curva*(t*t);rr=r*(1-t)**.8
            for k in range(lados):a=math.tau*k/lados;V.append(c+(x*math.cos(a)+y*math.sin(a))*rr)
        V.append(ponta+curva)
        for i in range(n-1):
            for k in range(lados):F.append((i*lados+k,i*lados+(k+1)%lados,(i+1)*lados+(k+1)%lados,(i+1)*lados+k))
        for k in range(lados):F.append(((n-1)*lados+k,(n-1)*lados+(k+1)%lados,n*lados))
        return s.rigido(s.malha(V,F),osso,m)
    def espelha(s,o):
        c=o.copy();c.data=o.data.copy();bpy.context.collection.objects.link(c)
        for v in c.data.vertices:v.co.x*=-1
        c.data.flip_normals()
        for g in c.vertex_groups:
            n=g.name
            if n.endswith('_l'):g.name=n[:-2]+'_X'
        for g in c.vertex_groups:
            if g.name.endswith('_r'):g.name=g.name[:-2]+'_l'
        for g in c.vertex_groups:
            if g.name.endswith('_X'):g.name=g.name[:-2]+'_r'
        s.pecas.append(c);return c
    def elmo(s,m,fechado=True):
        c=s.osso('Head')+Vector((0,-.012,.105));V=[];F=[];n=20
        perfil=[(-.135,.098),(-.12,.108),(-.03,.112),(.0,.114),(.012,.120),(.03,.120),(.042,.113),(.10,.098),(.135,.062),(.15,.0)]
        for z,r in perfil:
            for k in range(n):
                a=math.tau*k/n;f=1.0+.16*max(0,-math.sin(a))**6*(1 if z<.05 else .5) # quilha na frente (-Y)
                V.append(c+Vector((math.cos(a)*r*.92,math.sin(a)*r*1.12*f,z)))
        for i in range(len(perfil)-1):
            for k in range(n):F.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
        o=s.malha(V,F,'elmo');x=o.modifiers.new('s','SOLIDIFY');x.thickness=.008;s.aplica(o);s.uvcubo(o,2.2);s.rigido(o,'Head',m)
        # fenda dos olhos e respiros: fitas escuras coladas a superficie
        V=[];F=[]
        for z0,z1,a0,a1 in[(.012,.027,-2.45,-.69)]+[(-.05-i*.022,-.043-i*.022,-1.25,-.9) for i in range(3)]+[(-.05-i*.022,-.043-i*.022,-2.24,-1.89) for i in range(3)]:
            q=10;b=len(V)
            for i in range(q+1):
                a=a0+(a1-a0)*i/q;f=1.0+.16*max(0,-math.sin(a))**6;rr=.122 if z0>0 else .1165
                for z in(z0,z1):V.append(c+Vector((math.cos(a)*rr*.94,math.sin(a)*rr*1.135*f,z)))
            for i in range(q):F.append((b+i*2,b+i*2+2,b+i*2+3,b+i*2+1))
        s.rigido(s.malha(V,F,'fenda'),'Head','brasa')
    def sai(s,nome,mexe=None):
        for o in s.pecas:
            for p in o.data.polygons:p.use_smooth=True
        bpy.ops.object.select_all(action='DESELECT')
        for o in s.pecas:o.select_set(True)
        bpy.context.view_layer.objects.active=s.pecas[0];bpy.ops.object.join();o=bpy.context.object;o.name='Corpo'
        bpy.ops.object.material_slot_remove_unused()
        if mexe:mexe(o)
        o.parent=s.arm;o.matrix_parent_inverse=s.arm.matrix_world.inverted();m=o.modifiers.new('a','ARMATURE');m.object=s.arm
        s.arm.animation_data_clear()
        bpy.ops.object.select_all(action='DESELECT')
        for x in list(bpy.data.objects):
            if x not in(o,s.arm):bpy.data.objects.remove(x)
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{nome}.glb',export_format='GLB',export_animations=False,export_image_format='NONE',export_yup=True,export_def_bones=False)
        o.data.calc_loop_triangles();print('>>',nome,len(o.data.loop_triangles),[x.name for x in o.data.materials],os.path.getsize(f'{OUT}/{nome}.glb')//1000,'kB')
def cabeca(g,c):return g in('Head','neck_01') or (g.startswith(('spine_03','clavicle')) and c.z>1.44)
def cab_m(b,cabelos=(),r=.5,suf=''):
    b.traz(BC+'Superhero_Male_FullBody.gltf',corta=lambda g,c:cabeca(g,c),razao=1)
    for h in cabelos:b.traz(HA+h+'.gltf',razao=r,sufixo=suf)
def cab_f(b,cabelos=(),r=.5,suf=''):
    b.traz(BC+'Superhero_Female_FullBody.gltf',corta=lambda g,c:cabeca(g,c),razao=1)
    for h in cabelos:b.traz(HA+h+'.gltf',razao=r,sufixo=suf)
def ranger(b,g,capuz=True,r=.62,sem=()):
    p=OF+f'{g}_Ranger.gltf';s=() if capuz else ('Hood',)
    b.traz(p,sem=('Feet','Bracer','Belt')+s+tuple(sem),razao=r);b.traz(p,so=('Feet',),razao=.3);b.traz(p,so=('Bracer',),sem=tuple(sem),razao=.4);return b.traz(p,so=('Belt',),razao=.5)
def campones(b,g,r=.6,sem=()):
    p=OF+f'{g}_Peasant.gltf';return b.traz(p,sem=tuple(sem),razao=r)
quais=sys.argv[sys.argv.index('--')+1:-1]
def vigia():
    b=Boneco();ranger(b,'Male');cab_m(b,['Hair_Beard']);b.sai('vigia')
def cinzeira():
    b=Boneco();ranger(b,'Female',False);cab_f(b,['Hair_Long'],.6);b.sai('cinzeira')
def ferreiro():
    b=Boneco();campones(b,'Male');cab_m(b,['Hair_Beard','Hair_Buzzed']);b.sai('ferreiro')
def anciao():
    b=Boneco();campones(b,'Male');cab_m(b,['Hair_Beard','Hair_SimpleParted']);b.sai('anciao')
def taberneira():
    b=Boneco();campones(b,'Female');cab_f(b,['Hair_Buns'],.4);b.sai('taberneira')
def moca():
    b=Boneco();campones(b,'Female');cab_f(b,['Hair_Long'],.5);b.sai('moca')
def guarda():
    b=Boneco();ranger(b,'Male',False);corpo=b.traz(BC+'Superhero_Male_FullBody.gltf',so=('SuperHero',))[0]
    b.casca(corpo,tronco,.03,.007,'metal',10,.35);b.pecas.remove(corpo);bpy.data.objects.remove(corpo)
    cab_m(b,['Hair_SimpleParted']);chapeu(b);b.sai('guarda')
def tronco(g,c):return (g.startswith('spine') or g=='pelvis' or g.startswith('clavicle')) and 1.06<c.z<1.47 and abs(c.x)<.175
def chapeu(b): # chapeu de ferro de aba larga
    c=b.osso('Head')+Vector((0,-.012,.155));V=[];F=[];n=20
    for r,z in[(.205,-.035),(.20,-.022),(.125,.006),(.122,.02),(.112,.07),(.075,.108),(.02,.122),(0,.124)]:
        for k in range(n):a=math.tau*k/n;V.append(c+Vector((math.cos(a)*r*.93,math.sin(a)*r*1.08,z)))
    for i in range(7):
        for k in range(n):F.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    o=b.malha(V,F);x=o.modifiers.new('s','SOLIDIFY');x.thickness=.006;b.aplica(o);b.uvcubo(o,2.2);b.rigido(o,'Head','metal')
def garras(b,m,l=.055):
    for d in'lr':
        for f in('index','middle','ring','pinky','thumb'):
            a=b.osso(f'{f}_03_{d}');p=b.osso(f'{f}_04_leaf_{d}');v=(p-a).normalized();b.cone(p-v*.012,p+v*l,.0085,f'{f}_03_{d}',m,5,Vector((0,0,-.012)))
def carnical():
    random.seed(4);b=Boneco();corpo=b.traz(BC+'Superhero_Male_FullBody.gltf',so=('SuperHero',),razao=.55)[0]
    fino={'thigh':.02,'calf':.016,'upperarm':.017,'lowerarm':.012,'spine_01':.045,'spine_02':.03,'spine_03':.012,'pelvis':.03,'neck':.014,'Head':.004,'clavicle':.012}
    corpo.data.update();N=[v.normal.copy() for v in corpo.data.vertices]
    for v,n in zip(corpo.data.vertices,N):
        g=b.dom(corpo,v);k=next((x for a,x in fino.items() if g.startswith(a)),0)
        if g.startswith('spine') and 1.12<v.co.z<1.36: k+=.010*max(0,math.sin((v.co.z-.10*abs(v.co.x))*math.tau/.045)) # costelas
        v.co-=n*k
    corpo.data.update();b.filtra(corpo,lambda g,c:not(c.z<.955 and c.z>.72 and abs(c.x)<.26 and not g.startswith(('hand','lowerarm'))));b.traz(BC+'Superhero_Male_FullBody.gltf',so=('Eyes',))
    garras(b,'osso')
    for i,(s,z) in enumerate([('spine_01',.0),('spine_02',.0),('spine_02',.07),('spine_03',.02),('spine_03',.10)]):
        p=b.osso(s)+Vector((0,.085+.03*(i>1)-.012*(i==4),z));b.cone(p-Vector((0,.03,0)),p+Vector((0,.075,.02)),.017,s,'osso',6,Vector((0,0,-.03)))
    p=b.traz(OF+'Male_Peasant.gltf',so=('Legs',),razao=.7)[0]
    b.filtra(p,lambda g,c:c.z>.50+.11*math.sin(c.x*41)+.07*math.sin(c.y*57+c.x*20));b.sai('carnical')
def bruto():
    b=Boneco();corpo=b.traz(BC+'Superhero_Male_FullBody.gltf',so=('SuperHero',),razao=.7)[0]
    corpo.data.update();N=[v.normal.copy() for v in corpo.data.vertices]
    for v,n in zip(corpo.data.vertices,N):
        g=b.dom(corpo,v);k=.03 if g.startswith(('upperarm','spine_03','clavicle')) else .045 if g.startswith(('spine_01','spine_02','pelvis')) and n.y<0 else .022 if g.startswith(('lowerarm','thigh','calf')) else 0
        v.co+=n*k
    corpo.data.update()
    perna=lambda g,c:not(g.startswith(('thigh','calf','foot','ball')) and c.z<.86)
    pr=b.traz(OF+'Male_Ranger.gltf',so=('Pauldron',),razao=.8)[0]
    for v in pr.data.vertices:v.co+=Vector((math.copysign(.03,v.co.x),0,.03))
    b.espelha(pr);L=b.traz(OF+'Male_Peasant.gltf',so=('Legs','Feet'),razao=.6)
    for o in L:
        o.data.update()
        for v,n in zip(o.data.vertices,[v.normal.copy() for v in o.data.vertices]):v.co+=n*.032
    B=b.traz(OF+'Male_Ranger.gltf',so=('Belt','Bracer'),razao=.45)
    for o in B:
        o.data.update()
        for v,n in zip(o.data.vertices,[v.normal.copy() for v in o.data.vertices]):
            v.co+=n*.02
            if abs(v.co.x)<.3:v.co.x*=1.18;v.co.y=v.co.y*1.25
    b.elmo('ferro')
    for x in(-1,1):b.cone(b.osso('Head')+Vector((x*.09,-.0,.15)),b.osso('Head')+Vector((x*.24,-.03,.20)),.028,'Head','osso',7,Vector((x*.02,0,.13)))
    b.casca(corpo,lambda g,c:g.startswith('lowerarm') ,.012,.008,'ferro',6,.3)
    b.filtra(corpo,lambda g,c:g!='Head' and not(c.z<.97 and abs(c.x)<.3 and not g.startswith(('hand','lowerarm','index','middle','ring','pinky','thumb'))));b.sai('bruto')
def espectro():
    random.seed(8);b=Boneco();ranger(b,'Female',True,sem=('Legs','Pauldron'));b.pecas=[o for o in b.pecas if 'Feet' not in o.name]
    for o in list(bpy.data.objects):
        if o.type=='MESH' and o not in b.pecas:bpy.data.objects.remove(o)
    h=b.traz(BC+'Superhero_Female_FullBody.gltf',so=('Superhero',),corta=lambda g,c:cabeca(g,c),razao=.4)[0];h.data.materials[0]=mat('vazio')
    b.traz(BC+'Superhero_Female_FullBody.gltf',so=('Eyes',));garras(b,'osso',.07)
    # saia rasgada em duas camadas, presa as coxas e canelas
    for cam in range(2):
        n=44;m=12;V=[];F=[];W=[]
        for j in range(m+1):
            t=j/m;z=1.04-t*(.98-cam*.12)
            for k in range(n):
                a=math.tau*k/n+cam*.07;r=.135+.05*cam*.4+t*(.20-.03*cam)+.022*t*math.sin(a*9+cam*2)
                rasga=t>.62 and .0 or 0;zz=z+(.16*t*t*max(0,math.sin(a*7+1.3*cam))**2+.12*t*t*random.random())
                V.append(Vector((math.cos(a)*r,math.sin(a)*r*.86+.02+.05*t*t,zz)))
        for j in range(m):
            for k in range(n):
                if j>=7 and random.random()<(j-6)*.07:continue
                F.append((j*n+k,(j+1)*n+k,(j+1)*n+(k+1)%n,j*n+(k+1)%n))
        o=b.malha(V,F);o.data.materials.append(mat('trapo'))
        G={x:o.vertex_groups.new(name=x) for x in('pelvis','thigh_l','thigh_r','calf_l','calf_r')}
        for v in o.data.vertices:
            t=min(1,max(0,(1.04-v.co.z)/.9));e=.5+.5*max(-1,min(1,v.co.x/.09))
            co=max(0,min(1,t*1.6)) *.55;ca=max(0,(t-.5))*.7;pe=max(0,1-co-ca)
            for x,w in(('pelvis',pe),('thigh_l',co*e),('thigh_r',co*(1-e)),('calf_l',ca*e),('calf_r',ca*(1-e))):
                if w>0:G[x].add([v.index],w,'REPLACE')
        for u in o.data.uv_layers[0].data:pass
        b.pecas.append(o)
    b.sai('espectro')
def cavaleiro():
    b=Boneco();ranger(b,'Male',False);corpo=b.traz(BC+'Superhero_Male_FullBody.gltf',so=('SuperHero',))[0]
    b.casca(corpo,tronco,.032,.009,'metal',10,.35,lambda c:.02*max(0,-c.y*6)*max(0,1-abs(c.z-1.33)*5))
    b.casca(corpo,lambda g,c:g.startswith('pelvis') or (g.startswith('thigh') and .80<c.z<1.06),.045,.007,'metal',8,.3,lambda c:.05*max(0,1.06-c.z))
    b.casca(corpo,lambda g,c:g.startswith('thigh') and .56<c.z<.80,.03,.007,'metal',8,.3)
    b.casca(corpo,lambda g,c:g.startswith('calf') and .16<c.z<.50,.034,.007,'metal',8,.3)
    b.casca(corpo,lambda g,c:g.startswith('lowerarm'),.028,.007,'metal',6,.3);b.casca(corpo,lambda g,c:g.startswith('upperarm') and abs(c.x)>.27,.03,.007,'metal',6,.3)
    b.pecas.remove(corpo);bpy.data.objects.remove(corpo)
    p=next(o for o in b.pecas if 'Pauldron' in o.name)
    for v in p.data.vertices:v.co+=Vector((math.copysign(.02,v.co.x),0,.025))
    b.espelha(p)
    b.elmo('metal');b.sai('cavaleiro')
for q in quais:globals()[q]()
