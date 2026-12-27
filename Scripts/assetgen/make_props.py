"""Optimises Poly Haven CC0 props (join + decimate) and models palms/boat/furniture. make_props.py SRC OUT [names]"""
import sys,os,math,random,glob,re
import numpy as np,bpy,bmesh
from mathutils import Vector,Matrix
SRC,OUT=sys.argv[1:3]; os.makedirs(OUT,exist_ok=True)
T=dict(street_lamp_01=6000,fire_hydrant=5000,metal_trash_can=3500,painted_wooden_bench=0,planter_box_01=4000,outdoor_table_chair_set_01=0,shrub_02=14000,shrub_03=9000,shrub_04=9000,fern_02=0,pachira_aquatica_01=15000,utility_box_01=0,exterior_aircon_unit=3500,lifebuoy=4000,covered_car=0,CoffeeCart_01=9000,wooden_picnic_table=5000,boombox=4000,plastic_monobloc_chair_01=0,Camera_01=5000,cardboard_box_01=0,potted_plant_02=9000)
def out(n):
    print("PROP",n,sum(len(p.vertices)-2 for o in bpy.data.objects if o.type=='MESH' for p in o.data.polygons))
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{n}.glb",export_format='GLB',export_yup=True,export_apply=True,export_image_format='AUTO',export_jpeg_quality=85)
def prop(n):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{n}/{n}.gltf")
    ms=[o for o in bpy.data.objects if o.type=='MESH']
    if n=="outdoor_table_chair_set_01": pass
    bpy.ops.object.select_all(action='DESELECT')
    for o in ms:
        if o.data.users>1: o.data=o.data.copy()
        o.select_set(True)
    bpy.context.view_layer.objects.active=ms[0]; bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    if len(ms)>1: bpy.ops.object.join()
    bpy.ops.object.transform_apply(); o=bpy.context.object
    for e in [e for e in bpy.data.objects if e!=o]: bpy.data.objects.remove(e)
    # PH ships several variants side by side: recentre on ground
    c=[Vector(b) for b in o.bound_box]; lo=Vector(map(min,*c)); hi=Vector(map(max,*c))
    o.data.transform(Matrix.Translation(-Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))))
    t=sum(len(p.vertices)-2 for p in o.data.polygons)
    if T[n] and t>T[n]: m=o.modifiers.new("d","DECIMATE"); m.ratio=T[n]/t; bpy.ops.object.modifier_apply(modifier="d")
    for im in bpy.data.images:
        if im.size[0]>512: im.scale(512,512)
    o.name=n; out(n)
def mat(n,col,rough=.8,metal=0,img=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(*col,1); b.inputs["Roughness"].default_value=rough; b.inputs["Metallic"].default_value=metal; return m
def palm(n,seed,h,kind):
    bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(seed); bm=bmesh.new(); uv=bm.loops.layers.uv.new("UV")
    M=[mat("bark",(.33,.27,.21),.95),mat("leaf",(.10,.19,.035),.55),mat("leaf_dry",(.33,.24,.11),.8)]
    lean=Vector((R.uniform(-1,1),R.uniform(-1,1),0))*h*.07; N=40; S=12; rings=[]
    def P(t): return Vector((0,0,h*t))+lean*(t*t*1.7-t*.4)
    for i in range(N+1):
        t=i/N; r=(.155 if kind==0 else .21)*(1-.30*t)+.10*math.exp(-t*h*1.7)+(.012 if i%2 else 0)
        rings.append([bm.verts.new(P(t)+Vector((math.cos(a)*r,math.sin(a)*r,0))) for a in np.linspace(0,2*math.pi,S,endpoint=False)])
    for i in range(N):
        for j in range(S):
            f=bm.faces.new((rings[i][j],rings[i][(j+1)%S],rings[i+1][(j+1)%S],rings[i+1][j])); f.smooth=True
            for l,(u,v) in zip(f.loops,((j,i),(j+1,i),(j+1,i+1),(j,i+1))): l[uv].uv=(u/S*2,v/N*h/1.2)
    top=P(1); nf=30 if kind==0 else 38
    for k in range(nf):
        q=k/nf; az=k*2.39996+R.uniform(-.15,.15); el=math.radians((78-118*q) if kind==0 else (72-100*q))+R.uniform(-.08,.08); Lf=(R.uniform(2.7,3.3) if kind==0 else R.uniform(1.5,1.9))*(.75+.25*math.sin(q*math.pi))
        dry=q>.90; mi=2 if dry else 1; d=Vector((math.cos(az),math.sin(az),0)); side=Vector((-d.y,d.x,0)); pts=[]; p=top.copy()+d*.08; a=el; seg=14
        for i in range(seg+1): pts.append((p.copy(),a)); p+= (d*math.cos(a)+Vector((0,0,math.sin(a))))*(Lf/seg); a-=(1.35 if kind==0 else .75)/seg*(1+i/seg)
        def at(t):
            x=t*seg; i=min(seg-1,int(x)); f_=x-i; return pts[i][0].lerp(pts[i+1][0],f_),pts[i][1]*(1-f_)+pts[i+1][1]*f_
        for i in range(seg):  # rachis
            w0,w1=.022*(1-i/seg)+.004,.022*(1-(i+1)/seg)+.004
            f=bm.faces.new([bm.verts.new(v) for v in(pts[i][0]-side*w0,pts[i][0]+side*w0,pts[i+1][0]+side*w1,pts[i+1][0]-side*w1)]); f.material_index=mi
        nl=34 if kind==0 else 20
        for i in range(nl):
            t=(.12 if kind==0 else .5)+(i/nl)*(.88 if kind==0 else .48); c,a=at(min(.999,t)); fw=d*math.cos(a)+Vector((0,0,math.sin(a))); up=side.cross(fw)*-1
            if up.z<0: up=-up
            ll=(.62*math.sin(min(1,(t-.05)*1.12)*math.pi*.93)+.13) if kind==0 else .62*(1-.4*abs(i/nl-.4))
            for s in(-1,1):
                sp=.62 if kind==0 else (1.5-1.35*i/nl); dr=(side*s*math.sin(sp+.45)+fw*math.cos(sp+.45)+up*.28).normalized(); mid=c+dr*ll*.55; tip=c+dr*ll-Vector((0,0,ll*R.uniform(.28,.5))); w=.024 if kind==0 else .034
                wv=dr.cross(up).normalized()*w
                vs=[bm.verts.new(v) for v in(c-wv*.5,c+wv*.5,mid+wv,tip,mid-wv)]
                f=bm.faces.new(vs); f.material_index=mi
                for l,(u,v) in zip(f.loops,((0,0),(1,0),(1,.5),(.5,1),(0,.5))): l[uv].uv=(u,v)
    me=bpy.data.meshes.new(n); bm.to_mesh(me); [me.materials.append(m) for m in M]; o=bpy.data.objects.new(n,me); bpy.context.scene.collection.objects.link(o); out(n)
def boat():
    bpy.ops.wm.read_factory_settings(use_empty=True); M=[mat("hull",(.86,.87,.88),.18),mat("deck",(.42,.27,.15),.6),mat("glass",(.02,.03,.04),.05),mat("stripe",(.02,.10,.22),.2),mat("chrome",(.8,.8,.82),.15,1),mat("cushion",(.75,.70,.62),.8)]
    bm=bmesh.new(); L=9.5; n=44; rows=[]
    for i in range(n+1):
        t=i/n; y=-L/2+L*t; w=1.45*(1-(1-min(1,t/.62))**2.2)*(1-.08*max(0,t-.7)/.3); sh=1.15+.55*(1-t)**2; k=-.55+.95*(1-min(1,t/.42))**2.4
        half=[(0,k),(w*.5,k+.22+.12*(1-t)),(w*.86,.16+.30*(1-t)**2),(w*.90,.22+.30*(1-t)**2),(w*.97,sh*.62),(w*.975,sh*.70),(w,sh-.05),(w*.985,sh),(w*.86,sh+.01),(w*.84,sh-.06 if t<.38 else .42),(0,sh-.02 if t<.38 else .42)]
        rows.append([[bm.verts.new((s*x,y,z)) for x,z in half] for s in(1,-1)])
    for a,b in zip(rows,rows[1:]):
        for s in(0,1):
            for j in range(10):
                try: f=bm.faces.new((a[s][j],a[s][j+1],b[s][j+1],b[s][j]) if s==0 else (a[s][j+1],a[s][j],b[s][j],b[s][j+1]))
                except ValueError: continue
                f.smooth=True; f.material_index={4:3,9:1}.get(j,0)
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary])
    def bx(c,s,m,bev=.05,rx=0):
        t=bmesh.new(); bmesh.ops.create_cube(t,size=1); bmesh.ops.scale(t,vec=s,verts=t.verts); bmesh.ops.bevel(t,geom=t.edges[:],offset=min(bev,min(s)*.4),segments=3,affect='EDGES'); bmesh.ops.rotate(t,matrix=Matrix.Rotation(rx,3,'X'),verts=t.verts); bmesh.ops.translate(t,vec=c,verts=t.verts)
        for f in t.faces: f.material_index=m
        me=bpy.data.meshes.new("t"); t.to_mesh(me); t.free(); bm.from_mesh(me)
    bx((0,-.9,1.42),(2.0,1.6,.75),0,.2); bx((0,-1.15,1.95),(1.9,.9,.62),2,.12,.5); bx((0,.25,2.62),(2.1,2.1,.08),0,.04)
    for s in(-1,1): bx((s*.95,1.1,1.75),(.05,.05,1.75),4,.01); bx((s*.95,-.5,2.2),(.05,.05,.85),4,.01); bx((s*.45,.5,.95),(.55,.55,.18),5,.05); bx((s*.45,.8,1.3),(.55,.14,.6),5,.05); bx((s*.45,4.75,.55),(.42,.55,1.0),3,.1)
    bx((0,3.7,.72),(2.2,.7,.5),5,.1); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new("boat"); bm.to_mesh(me); [me.materials.append(m) for m in M]; me.set_sharp_from_angle(angle=.7); o=bpy.data.objects.new("boat",me); bpy.context.scene.collection.objects.link(o); out("boat")
J={**{n:(lambda n=n:prop(n)) for n in T},"palm_a":lambda:palm("palm_a",3,8.5,0),"palm_b":lambda:palm("palm_b",8,11,0),"palm_c":lambda:palm("palm_c",21,6.2,0),"palm_fan":lambda:palm("palm_fan",5,9.5,1),"boat":boat}
for n in sys.argv[3:] or J: J[n]()
