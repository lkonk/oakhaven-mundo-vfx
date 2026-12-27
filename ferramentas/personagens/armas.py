import bpy,math,sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n):return bpy.data.materials.get(n) or bpy.data.materials.new(n)
def junta(nome,ps):
    bpy.ops.object.select_all(action='DESELECT')
    for p in ps:p.select_set(True)
    bpy.context.view_layer.objects.active=ps[0];bpy.ops.object.join();o=bpy.context.object;o.name=nome
    m=o.modifiers.new('b','BEVEL');m.width=.0022;m.segments=1;m.limit_method='ANGLE';m.angle_limit=.6;bpy.ops.object.modifier_apply(modifier='b')
    m=o.modifiers.new('e','EDGE_SPLIT');m.split_angle=.7;bpy.ops.object.modifier_apply(modifier='e')
    for p in o.data.polygons:p.use_smooth=True
    return o
def aneis(S,m,forma,tampa=True):
    # S = [(y, escala_x, escala_z)], arma ao longo de +Y (Blender Z -> usamos Z para cima e exportamos yup)
    n=len(forma);V=[];F=[]
    for h,sx,sz,*d in S:
        dx=d[0] if d else 0
        for x,z in forma:V.append((x*sx+dx,z*sz,h))
    for i in range(len(S)-1):
        for k in range(n):F.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    if tampa:F.append(tuple(reversed(range(n))));F.append(tuple((len(S)-1)*n+k for k in range(n)))
    me=bpy.data.meshes.new('m');me.from_pydata(V,[],F);me.update();o=bpy.data.objects.new('m',me);bpy.context.collection.objects.link(o);me.materials.append(mat(m))
    u=me.uv_layers.new(name='UVMap').data
    for p in me.polygons:
        a=max(range(3),key=lambda i:abs(p.normal[i]))
        for l in p.loop_indices:
            c=me.vertices[me.loops[l].vertex_index].co;q=[c[i] for i in range(3) if i!=a];u[l].uv=(q[0]*4,q[1]*4)
    return o
circ=lambda n:[(math.cos(math.tau*k/n),math.sin(math.tau*k/n)) for k in range(n)]
lam=[(1,0),(.45,.62),(.3,.36),(-.3,.36),(-.45,.62),(-1,0),(-.45,-.62),(-.3,-.36),(.3,-.36),(.45,-.62)] # com sangradouro
def cabo(z0,z1,r,m='couro',voltas=9):
    S=[]
    for i in range(voltas*2+1):
        t=i/(voltas*2);S.append((z0+(z1-z0)*t,r*(1.0+.12*(i%2)),r*.82*(1.0+.12*(i%2))))
    return aneis(S,m,circ(10))
def deita(o,z,ang=math.pi/2):
    from mathutils import Matrix
    o.data.transform(Matrix.Translation((0,0,z))@Matrix.Rotation(ang,4,'Y'));return o
def espada(nome,L,w,g,cab,m='metal'):
    b=aneis([(.06,w*.9,.0085),(.14,w,.0085),(L*.55,w*.86,.0075),(L*.82,w*.72,.006),(L*.93,w*.45,.0045),(L,w*.03,.001)],m,lam)
    G=deita(aneis([(-g,.010,.012),(-g*.92,.020,.017),(-g*.8,.012,.012),(-.03,.014,.014),(0,.024,.019),(.03,.014,.014),(g*.8,.012,.012),(g*.92,.020,.017),(g,.010,.012)],'latao',circ(8)),.045)
    p=aneis([(-cab-.045,.008,.006),(-cab-.036,.026,.016),(-cab-.018,.031,.019),(-cab,.022,.015),(-cab+.008,.014,.012)],'latao',circ(10))
    return junta(nome,[b,G,cabo(-cab,.035,.0145),p])
espada('espada',.98,.027,.13,.15);espada('montante',1.42,.036,.19,.27)
# martelo do bruto
c=aneis([(-.55,.026,.026),(1.0,.024,.024)],'madeira',circ(9));h=deita(aneis([(-.25,.115,.115),(-.21,.135,.135),(-.12,.10,.10),(.12,.10,.10),(.21,.135,.135),(.25,.115,.115)],'ferro',[(1,.42),(.42,1),(-.42,1),(-1,.42),(-1,-.42),(-.42,-1),(.42,-1),(1,-.42)]),.98)
an=[deita(aneis([(x-.02,.112,.112),(x+.02,.112,.112)],'latao',circ(8)),.98) for x in(-.07,.07)]
t=aneis([(1.06,.05,.05),(1.14,.03,.03),(1.27,.002,.002)],'ferro',circ(4));junta('martelo',[c,h,t,cabo(-.45,-.05,.03,'couro',10)]+an)
# lanca do guarda
junta('lanca',[aneis([(-1.05,.013,.013),(-1.0,.016,.016),(1.0,.0145,.0145)],'madeira',circ(8)),aneis([(.93,.02,.02),(1.05,.018,.018)],'latao',circ(8)),aneis([(1.03,.014,.010),(1.10,.036,.009),(1.18,.030,.008),(1.36,.001,.001)],'metal',lam)])
# cajado da cinzeira: braseiro no topo
P=[aneis([(-1.0,.012,.012),(.55,.017,.017,.0),(.72,.014,.014,.02)],'madeira',circ(8)),cabo(-.1,.18,.02)]
for k in range(4):
    a=math.tau*k/4+.4;S=[];o=aneis([(.68,.009,.009,.02),(.74,.010,.010,.075),(.84,.010,.010,.085),(.93,.006,.006,.045),(.98,.002,.002,.02)],'ferro',circ(6))
    from mathutils import Matrix
    o.data.transform(Matrix.Rotation(a,4,'Z'));P.append(o)
P.append(aneis([(.76,.01,.01),(.80,.042,.042),(.84,.05,.05),(.88,.038,.038),(.91,.008,.008)],'brasa',circ(8)));junta('cajado',P)
# martelo de ferreiro e caneca
junta('malho',[aneis([(-.12,.012,.012),(.24,.012,.012)],'madeira',circ(8)),deita(aneis([(-.07,.026,.026),(.07,.026,.026)],'ferro',circ(6)),.24)])
junta('lanterna',[aneis([(-.26,.055,.055),(-.245,.06,.06),(-.24,.05,.05)],'ferro',circ(6)),aneis([(-.24,.042,.042),(-.12,.042,.042)],'brasa',circ(6)),aneis([(-.12,.06,.06),(-.07,.02,.02),(-.05,.01,.01),(-.0,.004,.004)],'ferro',circ(6))])
bpy.ops.export_scene.gltf(filepath=sys.argv[-1],export_format='GLB',export_image_format='NONE',export_yup=True)
print([(o.name,len(o.data.polygons)) for o in bpy.data.objects])
