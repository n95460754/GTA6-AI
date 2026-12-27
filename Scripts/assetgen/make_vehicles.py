"""Original vehicles, modelled procedurally (loft + plane cuts) and exported as GLB. Usage: make_vehicles.py OUT [name...]"""
import sys, os, math
import numpy as np, bpy, bmesh
from mathutils import Vector, Matrix
from scipy.interpolate import PchipInterpolator as P
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
# y runs front(-) to rear(+), z up, metres. Each profile is a list of (y, value).
V={
"vireo":dict(L=4.42,W=1.94,wb=(-1.33,1.30),r=.345,tw=.27,top=[(-2.21,.50),(-2.16,.60),(-2.0,.67),(-1.5,.77),(-.92,.86),(-.75,.90),(.12,1.205),(.42,1.225),(.8,1.17),(1.62,.93),(2.0,.90),(2.15,.84),(2.21,.70)],
  belt=[(-2.21,.48),(-2.0,.62),(-1.35,.755),(-.7,.80),(.5,.835),(1.3,.885),(2.0,.86),(2.21,.66)],roofw=[(-2.21,.82),(-.9,.74),(-.75,.72),(.1,.58),(.8,.57),(1.6,.68),(2.21,.80)],bot=[(-2.21,.24),(-1.9,.15),(1.8,.16),(2.21,.32)],
  ws=(-.80,.10),rw=(.80,1.58),pil=[(.60,.95)],dr=[(-.62,.62)],seats=1,spokes=5,spoiler=True),
"solano":dict(L=4.78,W=1.86,wb=(-1.42,1.42),r=.335,tw=.225,top=[(-2.39,.55),(-2.33,.68),(-2.15,.78),(-1.6,.88),(-1.0,.955),(-.86,.985),(-.02,1.40),(.35,1.445),(.95,1.40),(1.72,1.09),(2.1,1.06),(2.32,1.0),(2.39,.80)],
  belt=[(-2.39,.52),(-2.15,.73),(-1.5,.85),(-.8,.90),(.5,.935),(1.6,.99),(2.2,.97),(2.39,.76)],roofw=[(-2.39,.80),(-1.0,.76),(-.86,.74),(0,.60),(1.0,.58),(1.7,.68),(2.39,.78)],bot=[(-2.39,.26),(-2.1,.18),(2.0,.19),(2.39,.34)],
  ws=(-.90,-.05),rw=(1.0,1.66),pil=[(.22,.30),(1.02,1.22)],dr=[(-.78,.26),(.26,1.16)],seats=2,spokes=10),
"mesa":dict(L=4.82,W=1.98,wb=(-1.45,1.42),r=.40,tw=.265,top=[(-2.41,.78),(-2.36,.95),(-2.2,1.04),(-1.6,1.10),(-1.1,1.15),(-.96,1.18),(-.28,1.70),(.2,1.785),(1.6,1.76),(1.95,1.70),(2.28,1.22),(2.37,1.1),(2.41,.8)],
  belt=[(-2.41,.72),(-2.2,.98),(-1.5,1.05),(-.8,1.09),(.6,1.12),(1.9,1.15),(2.3,1.10),(2.41,.8)],roofw=[(-2.41,.84),(-1.1,.80),(-.96,.78),(-.2,.68),(1.8,.67),(2.28,.76),(2.41,.82)],bot=[(-2.41,.42),(-2.1,.30),(2.0,.32),(2.41,.46)],
  ws=(-1.0,-.31),rw=(1.96,2.25),pil=[(.10,.18),(1.02,1.12)],dr=[(-.86,.14),(.14,1.07)],seats=2,spokes=6,rails=True),
"porter":dict(L=5.35,W=2.02,wb=(-1.72,1.62),r=.36,tw=.235,top=[(-2.67,.74),(-2.62,.98),(-2.45,1.08),(-2.1,1.2),(-1.95,1.26),(-1.22,2.05),(-.8,2.28),(0,2.33),(2.5,2.31),(2.62,2.22),(2.67,1.9)],
  belt=[(-2.67,.7),(-2.45,1.0),(-1.9,1.14),(-1,1.17),(2.5,1.18),(2.67,1.1)],roofw=[(-2.67,.86),(-2.0,.84),(-1.2,.80),(0,.80),(2.55,.80),(2.67,.78)],bot=[(-2.67,.36),(-2.4,.26),(2.4,.28),(2.67,.42)],
  ws=(-2.0,-1.25),rw=None,pil=[(-.42,9)],dr=[(-1.62,-.48),(-.42,.75)],seats=1,spokes=8),
"coastliner":dict(L=10.8,W=2.5,wb=(-3.0,2.9),r=.48,tw=.29,top=[(-5.4,1.0),(-5.36,1.25),(-5.3,1.45),(-5.08,2.75),(-4.8,2.98),(-4.2,3.02),(5.0,3.02),(5.3,2.92),(5.4,2.6)],
  belt=[(-5.4,.95),(-5.3,1.2),(-5.0,1.24),(5.2,1.24),(5.4,1.2)],roofw=[(-5.4,1.10),(-5.0,1.10),(5.2,1.10),(5.4,1.04)],bot=[(-5.4,.36),(-5.2,.30),(5.2,.30),(5.4,.42)],
  ws=(-5.31,-5.04),rw=None,pil=[(a,a+.09) for a in(-3.55,-2.1,-.65,.8,2.25,3.7)],dr=[(-4.75,-3.6),(.85,2.2)],seats=5,spokes=8),
}
MATS=dict(paint=((.55,.03,.03,1),.28,.35),glass=((.03,.045,.05,.42),.04,0),trim=((.012,.012,.014,1),.55,0),chrome=((.75,.75,.78,1),.16,1),headlight=((.92,.95,1,1),.08,.2),taillight=((.55,.01,.01,1),.12,0),indicator=((.9,.35,.02,1),.15,0),
  tyre=((.018,.018,.019,1),.88,0),rim=((.55,.56,.58,1),.25,.95),disc=((.35,.35,.36,1),.35,1),interior=((.06,.052,.048,1),.8,0),seat=((.16,.11,.08,1),.62,0),plate=((.85,.86,.82,1),.5,0),under=((.01,.01,.01,1),.95,0))
def mats():
    r={}
    for n,(c,ro,me) in MATS.items():
        m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=c[:3]+(1,); b.inputs["Roughness"].default_value=ro; b.inputs["Metallic"].default_value=me
        if c[3]<1: b.inputs["Alpha"].default_value=c[3]
        r[n]=m
    return r
IDX=list(MATS)
def new(name,bm,M,smooth=38,bevel=0):
    me=bpy.data.meshes.new(name); bm.normal_update(); bm.to_mesh(me); bm.free()
    for n in IDX: me.materials.append(M[n])
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    me.polygons.foreach_set("use_smooth",[True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(smooth))
    return o
def box(bm,c,s,mat,bev=.03,rot=None):
    t=bmesh.new(); bmesh.ops.create_cube(t,size=1); bmesh.ops.scale(t,vec=s,verts=t.verts)
    if bev: bmesh.ops.bevel(t,geom=t.edges[:],offset=min(bev,min(s)*.45),segments=3,profile=.6,affect='EDGES')
    if rot: bmesh.ops.rotate(t,matrix=rot,verts=t.verts)
    bmesh.ops.translate(t,vec=c,verts=t.verts)
    for f in t.faces: f.material_index=IDX.index(mat)
    me=bpy.data.meshes.new("t"); t.to_mesh(me); t.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)
def lathe(bm,prof,mats_,n=40,x0=0):
    """revolve (x,r) profile about the X axis"""
    rings=[[bm.verts.new((x0+x,r*math.cos(a),r*math.sin(a))) for a in np.linspace(0,2*math.pi,n,endpoint=False)] for x,r in prof]
    for i in range(len(prof)-1):
        for j in range(n):
            f=bm.faces.new((rings[i][j],rings[i][(j+1)%n],rings[i+1][(j+1)%n],rings[i+1][j])); f.material_index=IDX.index(mats_[i])
def body(c):
    L,W=c["L"],c["W"]; top,belt,rw,bot=(P(*zip(*c[k])) for k in("top","belt","roofw","bot"))
    ys=np.unique(np.concatenate([np.linspace(-L/2,L/2,int(L/.055)),-L/2+np.array([.012,.03,.055,.09,.14]),L/2-np.array([.012,.03,.055,.09,.14])]))
    bm=bmesh.new(); rows=[]
    for y in ys:
        e=min(1,max(0,(L/2-abs(y))/.55)); plan=(1-(1-e)**2.6)*.19+.81   # rounded nose/tail in plan
        w=W/2*plan; zt,zb,zs=float(top(y)),float(bot(y)),float(belt(y)); zt=max(zt,zs+.004); r=min(float(rw(y))*plan,w*.95)
        cab=max(0,min(1,(zt-zs)/.25))
        half=[(0,zb),(w*.55,zb),(w*.86,zb+.005),(w*.955,zb+.05),(w*.985,zb+.14)]
        for k in(.3,.5,.68,.82): half.append((w*(.985+.015*math.sin(k*math.pi)-(.012 if .45<k<.7 else 0)),zb+.14+(zs-zb-.14)*k))
        half+=[(w*.972,zs-.03),(w*.945,zs-.006),(w*.915,zs+.004)]          # shoulder line
        r2=r+(w*.90-r)*(1-cab); z2=zs+(zt-zs)*(.86 if cab>.5 else .7)
        for k in(.12,.4,.7): half.append((w*.905+(r2-w*.905)*k+.018*math.sin(k*math.pi)*cab,zs+.006+(z2-zs)*k))
        half+=[(r2,z2),(r2*.965,zs+(zt-zs)*.945),(r2*.88,zs+(zt-zs)*.985),(r2*.6,zt+.0),(r2*.3,zt+.008),(0,zt+.011)]
        rows.append([bm.verts.new((x,y,z)) for x,z in half])
    for a,b in zip(rows,rows[1:]):
        for i in range(len(a)-1): bm.faces.new((a[i],a[i+1],b[i+1],b[i]))
    for r_,rev in((rows[0],0),(rows[-1],1)): bm.faces.new(r_ if rev else r_[::-1])
    cuts=[]  # slanted planes so windows, doors and lamps get clean edges
    def cut(y,z,slope=0,horizontal=False):
        n=Vector((0,0,1)) if horizontal else Vector((0,1,-slope)).normalized()
        bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,y,z),plane_no=n,dist=1e-4)
    zb_=lambda y:float(belt(y))
    a0,a1=c["ws"]; sA=(a1-a0)/(float(top(a1))-float(top(a0))); cut(a0,float(top(a0)),0); cut(a1,float(top(a1)),0)
    cut(a0+.16,zb_(a0),sA); cut(a0+.10,zb_(a0),sA)
    if c["rw"]: cut(c["rw"][0],0); cut(c["rw"][1],0)
    for p,q in c["pil"]:
        cut(p,zb_(p),0); 
        if q<9: cut(q,zb_(q),0)
    rear=c["rw"][0]+.42 if c["rw"] else L/2-.3
    if c["rw"]: sR=-(c["rw"][1]-c["rw"][0])/(float(top(c["rw"][1]))-float(top(c["rw"][0]))+1e-6)*-1; cut(rear,zb_(rear),sR)
    for p,q in c["dr"]: cut(p-.004,0); cut(p+.004,0); cut(q-.004,0); cut(q+.004,0)
    F,R=-L/2,L/2; zf=zb_(F+.2); zr=zb_(R-.2); H=dict(hl=(zf-.15,zf-.035),gr=(float(bot(F))+.07,zf-.22),tl=(zr-.17,zr-.055))
    for lo,hi in H.values(): cut(0,lo,0,True); cut(0,hi,0,True)
    for x in(.42,.62,.93): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(W/2*x*.9,0,0),plane_no=(1,0,0),dist=1e-4)
    cut(F+.42,0); cut(R-.36,0)
    for f in bm.faces:
        q=f.calc_center_median(); x,y,z=q; zs=zb_(max(F,min(R,y))); zt=float(top(max(F,min(R,y)))); n=f.normal; m="paint"
        hi=(z-zs)/max(.05,zt-zs)
        if z<float(bot(max(F,min(R,y))))+.045: m="trim"
        if a0<y<a1 and hi>.93 and x<float(rw(y))*.95: m="glass"
        if c["rw"] and c["rw"][0]<y<c["rw"][1] and hi>.93 and x<float(rw(y))*.9: m="glass"
        if zt-zs>.22 and .045<hi<.86 and z>zs+.02 and x>float(rw(y))*.8:
            fr=y-(a0+.16+sA*(z-zb_(a0))); bk=(rear+(sR*(z-zb_(rear)) if c["rw"] else 0))-y
            if fr>0 and bk>0:
                m="glass"
                for p,q2 in c["pil"]:
                    if p<y<q2: m="trim" if q2<9 else "paint"
        if y<F+.42 and x>W/2*.42*.9 and H["hl"][0]<z<H["hl"][1] and x>W/2*.558: m="headlight"
        if y<F+.30 and x<W/2*.558 and H["gr"][0]<z<H["gr"][1]: m="trim"
        if y>R-.36 and H["tl"][0]<z<H["tl"][1]: m="taillight" if (x>W/2*.378) else "trim"
        if z<zs-.01:
            for p,q2 in c["dr"]:
                if (abs(y-p)<.0042 or abs(y-q2)<.0042) and z>float(bot(y))+.12: m="under"
        f.material_index=IDX.index(m)
    g=bmesh.ops.mirror(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],axis='X',merge_dist=1e-4)
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-4); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return bm,belt,top,bot,H
def wheel(c,M,side):
    r,t=c["r"],c["tw"]; s=side; bm=bmesh.new(); ri=r*.70; h=t/2
    prof=[(-h*.75,ri),(-h*.98,ri+.012),(-h,ri+(r-ri)*.45),(-h*.9,r-.018),(-h*.72,r-.003)]
    for g in(-.36,0,.36): prof+=[(h*(g-.06),r),(h*(g-.05),r-.009),(h*(g+.05),r-.009),(h*(g+.06),r)]
    prof+=[(h*.72,r-.003),(h*.9,r-.018),(h,ri+(r-ri)*.45),(h*.98,ri+.012),(h*.75,ri)]
    lathe(bm,prof,["tyre"]*(len(prof)-1))
    lathe(bm,[(h*.78,ri+.002),(h*.86,ri-.004),(h*.8,ri-.022),(-h*.7,ri-.03),(-h*.78,ri)],["rim","rim","rim","trim"])
    lathe(bm,[(h*.1,.001),(h*.1,ri*.80),(h*.02,ri*.80),(h*.02,.001)],["disc"]*3)
    lathe(bm,[(h*.66,.001),(h*.66,.03),(h*.6,.075),(h*.1,.08)],["trim","rim","rim"],24)
    n=c["spokes"]
    for i in range(n):
        for k in((-.10,.10) if n<=6 else (0,)):
            w=.034 if n<=6 else .03; t2=bmesh.new(); bmesh.ops.create_cube(t2,size=1)
            for v in t2.verts:
                o_=v.co.z+.5; v.co=Vector((h*(.56+.20*o_)+v.co.x*.030,v.co.y*w*(1.25-.35*o_)+k*o_*ri*.9,.05+o_*(ri-.062)))
            bmesh.ops.bevel(t2,geom=t2.edges[:],offset=.006,segments=2,affect='EDGES'); bmesh.ops.rotate(t2,matrix=Matrix.Rotation(2*math.pi*i/n,3,'X'),verts=t2.verts)
            for f in t2.faces: f.material_index=IDX.index("rim")
            me=bpy.data.meshes.new("t"); t2.to_mesh(me); t2.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)
    if s<0: bmesh.ops.rotate(bm,matrix=Matrix.Rotation(math.pi,3,'Z'),verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return new("wheel",bm,M,35)
def build(name):
    c=V[name]; bpy.ops.wm.read_factory_settings(use_empty=True); M=mats(); L,W=c["L"],c["W"]; F,R=-L/2,L/2
    bm,belt,top,bot,H=body(c); o=new("Body",bm,M)
    for y in c["wb"]:
        for s in(-1,1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=56,radius=c["r"]*1.13,depth=c["tw"]*2.0,location=(s*(W/2-.02),y,c["r"]+.02),rotation=(0,math.pi/2,0)); k=bpy.context.object
            for n in IDX: k.data.materials.append(M[n])
            for p in k.data.polygons: p.material_index=IDX.index("under")
            m=o.modifiers.new("b","BOOLEAN"); m.operation='DIFFERENCE'; m.object=k; m.solver='EXACT'; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier="b"); bpy.data.objects.remove(k)
    bm=bmesh.new(); by=lambda y:float(belt(y))
    # interior: tub, dashboard, seats
    a0,a1=c["ws"]; fl=float(bot(0))+.08; end=(c["rw"][0]+.35 if c["rw"] else R-.25); fy=a0-.02
    big=name in("coastliner",)
    box(bm,(0,(fy+end)/2,fl),(W*.84,end-fy,.05),"interior",.01)
    box(bm,(0,a0+.24 if not big else F+.35,by(a0)-.13),(W*.82,.42 if not big else .3,.24),"interior",.07); box(bm,(0,fy+.02,fl+.25),(W*.82,.06,by(a0)-fl-.2),"interior",.01)
    zc=float(top(a0))-.035; box(bm,(0,a0+.03,(fl+zc)/2),(W*.70,.05,zc-fl),"interior",.01)   # bulkhead closes the engine bay
    for s in(-1,1): box(bm,(s*W*.435,(a0+.3+end)/2,(fl+by(0)-.03)/2),(.05,end-a0-.35,by(0)-fl-.05),"interior",.02)
    sy=a0+1.12 if not big else F+1.05; dx=W*.205 if not big else W*.27
    hip=fl+(.0 if name in("vireo",) else .06 if name in("solano",) else .27 if name in("mesa",) else .36); rows=c["seats"]; 
    for r_ in range(rows):
        yy=sy+r_*(.92 if not big else 1.45)
        for x in((-1,1) if not big else ((-1,-.35,.35,1) if r_ else (1,))):
            xx=x*abs(dx); box(bm,(xx,yy,hip),(.48,.50,.15),"seat",.05); box(bm,(xx,yy+.30,hip+.33),(.46,.13,.60),"seat",.05,Matrix.Rotation(-.24,3,'X')); box(bm,(xx,yy+.41,hip+.70),(.24,.09,.16),"seat",.04,Matrix.Rotation(-.2,3,'X'))
    # exterior details
    for s in(-1,1):
        my=a0+.42 if not big else F+.12; mz=by(my)+.09 if not big else 2.3; box(bm,(s*(W/2+.055),my,mz),(.19,.10,.13) if not big else (.14,.1,.42),"paint" if not big else "trim",.035); box(bm,(s*(W/2+.055),my+.053,mz),(.155,.006,.10) if not big else (.11,.006,.36),"chrome",0); box(bm,(s*(W/2-.03),my,mz-.05),(.12,.04,.03),"trim",.01)
        for p,q in c["dr"]:
            if not big: box(bm,(s*(W/2*.988),q-.16,by(q-.16)-.115),(.022,.17,.026),"chrome" if name!="porter" else "trim",.009)
        box(bm,(s*W*.30,R-.02,float(bot(R))-.02),(.09,.12,.055),"chrome",.02)
        box(bm,(s*W*.36,F+.10,H["gr"][0]+.05),(.13,.08,.05),"headlight",.02)
        if c.get("rails"): box(bm,(s*.62,.75,1.80),(.035,2.0,.035),"chrome",.012)
    box(bm,(0,F-.006,H["gr"][0]+.07),(.52,.012,.115),"plate",.003); box(bm,(0,R+.004,H["tl"][0]-.12),(.52,.012,.115),"plate",.003)
    for i in range(4): box(bm,(0,F+.012,H["gr"][0]+.02+i*(H["gr"][1]-H["gr"][0])/4),(W*.50,.02,.012),"chrome" if name in("solano","mesa") else "trim",.003)
    if c.get("spoiler"): box(bm,(0,R-.16,1.03),(W*.80,.24,.022),"paint",.01,Matrix.Rotation(.10,3,'X')); [box(bm,(s*.52,R-.17,.955),(.03,.12,.14),"trim",.008) for s in(-1,1)]; box(bm,(0,F+.06,float(bot(F))-.035),(W*.80,.22,.02),"trim",.006)
    if big:
        box(bm,(0,F+.06,2.86),(1.5,.1,.24),"under",.02)
    d=new("Details",bm,M,40)
    bm=bmesh.new(); R1=.18 if not big else .23
    n=36; m=10; vs=[[bm.verts.new(((R1+.016*math.cos(b))*math.cos(a),.016*math.sin(b),(R1+.016*math.cos(b))*math.sin(a))) for b in np.linspace(0,2*math.pi,m,endpoint=False)] for a in np.linspace(0,2*math.pi,n,endpoint=False)]
    for i in range(n):
        for j in range(m): bm.faces.new((vs[i][j],vs[(i+1)%n][j],vs[(i+1)%n][(j+1)%m],vs[i][(j+1)%m])).material_index=IDX.index("trim")
    box(bm,(0,.01,0),(.13,.05,.10),"trim",.02); box(bm,(0,.0,0),(R1*1.9,.02,.035),"trim",.006); box(bm,(0,0,-R1*.5),(.035,.02,R1),"trim",.006); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    sw=new("Steering",bm,M); swp=(dx,sy-.50,hip+.44 if not big else hip+.40); sw.location=swp; sw.rotation_euler=(-.42,0,0)
    for i,y in enumerate(c["wb"]):
        for s in(-1,1): w=wheel(c,M,s); w.name=("F" if i==0 else "R")+("L" if s<0 else "R"); w.location=(s*(W/2-c["tw"]/2-.028),y,c["r"])
    e=bpy.data.objects.new("DriverSeat",None); bpy.context.scene.collection.objects.link(e); e.location=(dx,sy-.02,hip+.10)
    if os.environ.get("PREVIEW"): prev(name,L)
    bpy.ops.object.select_all(action='SELECT')
    print("VEH",name,"tris",sum(len(p.vertices)-2 for ob in bpy.data.objects if ob.type=='MESH' for p in ob.data.polygons))
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb",export_format='GLB',export_yup=True,export_apply=True)
def prev(name,L):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=20; s.render.resolution_x=640; s.render.resolution_y=360; s.cycles.use_denoising=False
    s.world=bpy.data.worlds.new("w"); s.world.use_nodes=True; nt=s.world.node_tree; k=nt.nodes.new("ShaderNodeTexSky"); nt.links.new(k.outputs[0],nt.nodes["Background"].inputs[0]); nt.nodes["Background"].inputs[1].default_value=.12
    bpy.ops.mesh.primitive_plane_add(size=80); g=bpy.context.object; X=[]
    import cv2
    for i,(a,h) in enumerate(((-35,.9),(148,1.5))):
        cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera=cam; cam.data.lens=48; q=math.radians(a); d=L*1.55
        cam.location=(math.sin(q)*d,-math.cos(q)*d,h*L/4.4); cam.rotation_euler=(Vector((0,0,.62*L/4.6))-cam.location).to_track_quat('-Z','Y').to_euler(); s.render.filepath=f"/tmp/v_{name}{i}.png"; bpy.ops.render.render(write_still=True); X.append(cv2.imread(s.render.filepath)); bpy.data.objects.remove(cam)
    cv2.imwrite(f"/tmp/veh_{name}.png",np.hstack(X)); bpy.data.objects.remove(g)
if __name__=="__main__":
    for n in sys.argv[2:] or V: build(n)
