"""Original boats, lofted hulls with a self-draining cockpit. Usage: make_boats.py OUT [name...]   (PREVIEW=1 renders /tmp/veh_<name>.png)
Same node and material names as make_vehicles.py, so the game treats both kinds alike. y runs bow(-) to stern(+), z=0 is the keel."""
import sys, os, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy, bmesh
from mathutils import Vector, Matrix
from scipy.interpolate import PchipInterpolator as P
import make_vehicles as mv
from make_vehicles import box, new
mv.MATS.update(gel=((.84,.85,.83,1),.20,0),teak=((.36,.20,.09,1),.50,0),cushion=((.82,.77,.68,1),.75,0),anti=((.05,.13,.17,1),.5,0))
mv.IDX[:]=list(mv.MATS); IDX=mv.IDX
B={
# half beam, sheer height, keel rise, all along t = 0 (bow) .. 1 (stern)
"skimmer":dict(L=6.9,W=2.42,draft=.46,beam=[(0,.03),(.06,.34),(.18,.70),(.36,.94),(.60,1.0),(1,.93)],sheer=[(0,1.30),(.3,1.12),(.7,1.02),(1,1.00)],keel=[(0,.98),(.05,.62),(.14,.25),(.30,.05),(.5,0),(1,0)],chine=.34,floor=.64,cock=(.40,.965)),
"barnacle":dict(L=8.6,W=3.0,draft=.74,beam=[(0,.04),(.05,.36),(.15,.74),(.32,.96),(.60,1.0),(1,.88)],sheer=[(0,2.05),(.25,1.70),(.6,1.42),(1,1.46)],keel=[(0,1.35),(.05,.80),(.12,.32),(.26,.06),(.5,0),(1,.04)],chine=.55,floor=1.0,cock=(.30,.975)),
}
def hull(c,M):
    L,W=c["L"],c["W"]; be,sh,ke=(P(*zip(*c[k])) for k in("beam","sheer","keel")); a,b=c["cock"]
    ts=np.unique(np.concatenate([np.linspace(0,1,90),np.linspace(0,.08,16),[a-.004,a+.004,b-.004,b+.004]]))
    bm=bmesh.new(); rows=[]
    for t in ts:
        w=W/2*float(be(t)); s=float(sh(t)); k=float(ke(t)); ch=k+(c["chine"]+.30*(1-min(1,t/.4))**2)*(1-.35*max(0,1-t/.12)); ch=min(ch,s-.22); y=-L/2+L*t
        inside=a<t<b; d=c["floor"] if inside else s+.015; cr=0 if inside else .06*float(be(t))
        inner=max(w-.17,w*.55) if inside else w*.80
        prof=[(0,k,"anti"),(w*.45,k+(ch-k)*.52,"anti"),(w*.84,ch-.02,"anti"),(w*.90,ch,"gel"),(w*.905,ch+.045,"gel"),(w*.95,ch+(s-ch)*.42,"paint"),(w*.985,s-.16,"chrome"),(w*1.0,s-.12,"chrome"),(w*1.0,s-.06,"paint"),(w*.985,s,"gel"),(inner+.02,s+.012,"gel"),(inner,d+cr*.3,"teak" if inside else "gel"),(0,d+cr,"")]
        rows.append([(bm.verts.new((x,y,z)),m) for x,z,m in prof])
    for p,q in zip(rows,rows[1:]):
        for j in range(len(p)-1):
            f=bm.faces.new((p[j][0],p[j+1][0],q[j+1][0],q[j][0])); f.material_index=IDX.index(p[j][1])
    # transom and stem close the hull
    for r in(rows[-1],rows[0]): f=bm.faces.new([v for v,_ in r]); f.material_index=IDX.index("gel")
    bmesh.ops.mirror(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],axis='X',merge_dist=1e-3); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=5e-4); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return bm,be,sh
def seat(bm,x,y,z,w=.52,back=True):
    box(bm,(x,y,z+.16),(w*.8,.42,.32),"gel",.04); box(bm,(x,y,z+.38),(w,.52,.14),"cushion",.05)
    if back: box(bm,(x,y+.27,z+.70),(w,.13,.56),"cushion",.05,Matrix.Rotation(-.16,3,'X'))
def tube(bm,p,q,r,m):
    p,q=Vector(p),Vector(q); d=q-p; box(bm,(p+q)/2,(r,r,d.length),m,r*.4,d.to_track_quat('Z','Y').to_matrix())
def build(n):
    c=B[n]; bpy.ops.wm.read_factory_settings(use_empty=True); M=mv.mats(); L,W=c["L"],c["W"]; F,R=-L/2,L/2; fl=c["floor"]
    bm,be,sh=hull(c,M); new("Body",bm,M,34); at=lambda y:float(sh((y+L/2)/L)); hw=lambda y:W/2*float(be((y+L/2)/L))
    bm=bmesh.new()
    if n=="skimmer":
        dx,sy=.52,.62; ds=F+L*c["cock"][0]
        # raked wrap screen
        for s in(-1,1): box(bm,(s*.44,ds+.03,at(ds)+.27),(.92,.03,.56),"glass",.01,Matrix.Rotation(-.55,3,'X')@Matrix.Rotation(s*.0,3,'Z')); box(bm,(s*.98,ds+.36,at(ds)+.19),(.03,.66,.38),"glass",.01); tube(bm,(s*.90,ds+.17,at(ds)+.51),(s*.98,ds+.68,at(ds)+.37),.03,"chrome")
        tube(bm,(-.90,ds+.18,at(ds)+.51),(.90,ds+.18,at(ds)+.51),.034,"chrome")
        for s in(-1,1): box(bm,(s*.52,ds+.24,fl+.44),(.86,.36,.30),"gel",.07); box(bm,(s*.52,ds+.10,fl+.2),(.86,.12,.5),"gel",.03); seat(bm,s*.52,sy,fl)
        box(bm,(0,R-.98,fl+.20),(1.80,.52,.40),"gel",.05); box(bm,(0,R-.98,fl+.45),(1.80,.52,.14),"cushion",.06); box(bm,(0,R-.70,fl+.72),(1.80,.13,.46),"cushion",.05)
        box(bm,(0,R-.40,.98),(1.5,.48,.10),"cushion",.04)
        # outboard engine
        box(bm,(0,R+.20,1.18),(.50,.62,.56),"paint",.14); box(bm,(0,R+.20,.90),(.36,.46,.10),"trim",.03); box(bm,(0,R+.24,.42),(.12,.30,.96),"trim",.04); box(bm,(0,R+.28,-.02),(.10,.55,.12),"trim",.04); box(bm,(0,R+.24,.16),(.34,.42,.03),"trim",.01)
        for i in range(3): box(bm,(0,R+.58,-.02),(.05,.02,.40),"chrome",.008,Matrix.Rotation(i*2*math.pi/3,3,'Y')@Matrix.Rotation(.5,3,'Z'))
        for s in(-1,1): # bow rail and cleats
            pts=[(s*(hw(y)-.09),y,at(y)+(.30 if i else .04)) for i,y in enumerate((F+2.55,F+1.9,F+1.1,F+.42))]
            for p,q in zip(pts,pts[1:]): tube(bm,p,q,.026,"chrome")
            for p in pts[1:]: tube(bm,(p[0],p[1],p[2]-.28),p,.022,"chrome")
            box(bm,(s*(hw(R-.5)-.07),R-.3,at(R-.3)+.04),(.04,.20,.04),"chrome",.015)
            box(bm,(s*(hw(F+.55)-.02),F+.58,at(F+.58)-.20),(.05,.20,.07),"headlight",.02); box(bm,(s*.74,R+.006,.80),(.22,.02,.07),"taillight",.006)
        tube(bm,(-hw(F+.42)+.09,F+.42,at(F+.42)+.30),(hw(F+.42)-.09,F+.42,at(F+.42)+.30),.026,"chrome")
        wheel=(dx,ds+.46,fl+.60); hip=fl+.36
    else:
        dx,sy=.42,-.42; x0,x1=.92,-1.55; h=3.02; zb=1.55
        # wheelhouse: walls with window band, posts and roof
        for s in(-1,1):
            box(bm,(s*x0,(x1+.25)/2,(fl+zb+.45)/2+.12),(.07,.25-x1,zb+.45-fl+.1),"gel",.02); box(bm,(s*x0,(x1+.15)/2,2.48),(.025,.1-x1,.72),"glass",.004)
            for y in(x1+.03,-.68,.21): box(bm,(s*x0,y,2.46),(.09,.09,.80),"gel",.015)
        box(bm,(0,x1,(fl+zb+.45)/2+.12),(1.84,.07,zb+.45-fl+.1),"gel",.02); box(bm,(0,x1,2.48),(1.76,.025,.72),"glass",.004); box(bm,(0,x1,2.46),(.07,.09,.8),"gel",.015)
        box(bm,(0,-.62,2.93),(2.16,2.20,.13),"paint",.05); box(bm,(0,-.62,3.02),(1.7,1.7,.08),"gel",.03)
        box(bm,(0,x1+.27,fl+.50),(1.72,.42,.92),"teak",.04); seat(bm,dx,sy,fl+.12); seat(bm,-dx,sy,fl+.12)
        tube(bm,(0,.05,3.0),(0,.05,4.05),.055,"gel"); tube(bm,(-.42,.05,3.7),(.42,.05,3.7),.04,"gel"); box(bm,(0,.05,4.08),(.11,.11,.13),"headlight",.03); box(bm,(-.55,-1.2,3.10),(.18,.22,.14),"headlight",.04); box(bm,(.55,-1.2,3.10),(.18,.22,.14),"headlight",.04)
        # working deck: hatch, crates, rail, net drum
        box(bm,(0,1.35,fl+.13),(1.15,1.2,.26),"teak",.03); box(bm,(-.82,2.75,fl+.22),(.62,.80,.44),"paint",.04); box(bm,(.80,2.80,fl+.18),(.66,.66,.36),"teak",.03)
        t=bmesh.new(); bmesh.ops.create_cone(t,segments=22,radius1=.30,radius2=.30,depth=1.2,cap_ends=True); bmesh.ops.rotate(t,matrix=Matrix.Rotation(math.pi/2,3,'Y'),verts=t.verts); bmesh.ops.translate(t,vec=(0,R-.72,fl+.62),verts=t.verts)
        for f in t.faces: f.material_index=IDX.index("anti")
        me=bpy.data.meshes.new("t"); t.to_mesh(me); t.free(); bm.from_mesh(me)
        for s in(-1,1): box(bm,(s*.68,R-.72,fl+.46),(.08,.40,.90),"trim",.02)
        for s in(-1,1):
            ys=[F+.5,F+1.4,F+2.3]; pts=[(s*max(.05,hw(y)-.10),y,at(y)+.52) for y in ys]
            for p,q in zip(pts,pts[1:]): tube(bm,p,q,.035,"chrome")
            for p in pts: tube(bm,(p[0],p[1],p[2]-.52),p,.03,"chrome")
            for y in(-.8,1.0,2.6): # old tyres as fenders
                lo=(s*(hw(y)+.05)); t=bmesh.new(); bmesh.ops.create_cone(t,segments=20,radius1=.27,radius2=.27,depth=.15,cap_ends=True); bmesh.ops.rotate(t,matrix=Matrix.Rotation(math.pi/2,3,'Y'),verts=t.verts); bmesh.ops.translate(t,vec=(lo,y,at(y)-.42),verts=t.verts)
                for f in t.faces: f.material_index=IDX.index("tyre")
                me=bpy.data.meshes.new("t"); t.to_mesh(me); t.free(); bm.from_mesh(me)
            box(bm,(s*1.0,R+.006,1.15),(.20,.02,.10),"taillight",.006); box(bm,(s*.98,-1.5,2.62),(.06,.12,.10),"taillight",.01)
        box(bm,(0,R+.05,.30),(.06,.36,.62),"trim",.02)
        wheel=(dx,sy-.56,fl+.98); hip=fl+.48
    new("Details",bm,M,40)
    bm=bmesh.new(); r=.19 if n=="skimmer" else .27; N=32; m=8
    vs=[[bm.verts.new(((r+.016*math.cos(b))*math.cos(a),.016*math.sin(b),(r+.016*math.cos(b))*math.sin(a))) for b in np.linspace(0,2*math.pi,m,endpoint=False)] for a in np.linspace(0,2*math.pi,N,endpoint=False)]
    for i in range(N):
        for j in range(m): bm.faces.new((vs[i][j],vs[(i+1)%N][j],vs[(i+1)%N][(j+1)%m],vs[i][(j+1)%m])).material_index=IDX.index("trim")
    for i in range(3): box(bm,(0,0,0),(r*1.95,.018,.026),"chrome",.006,Matrix.Rotation(i*math.pi/3,3,'Y'))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); sw=new("Steering",bm,M); sw.location=wheel; sw.rotation_euler=(-.42,0,0)
    e=bpy.data.objects.new("DriverSeat",None); bpy.context.scene.collection.objects.link(e); e.location=(dx,sy-.02,hip+.10)
    if os.environ.get("PREVIEW"): mv.prev(n,L)
    bpy.ops.object.select_all(action='SELECT')
    print("BOAT",n,"tris",sum(len(p.vertices)-2 for o in bpy.data.objects if o.type=='MESH' for p in o.data.polygons))
    bpy.ops.export_scene.gltf(filepath=f"{mv.OUT}/{n}.glb",export_format='GLB',export_yup=True,export_apply=True)
if __name__=="__main__":
    for n in sys.argv[2:] or B: build(n)
