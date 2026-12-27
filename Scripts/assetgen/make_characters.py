"""Generates rigged, animated, clothed characters as GLB (MakeHuman CC0 assets via MPFB + bpy).
Usage: python3 make_characters.py OUT_DIR [name ...]   (see Documentation/ASSETS.md)"""
import sys, os, math, glob
import numpy as np, cv2, bpy
from mathutils import Matrix, Vector
bpy.ops.preferences.addon_enable(module='bl_ext.user_default.mpfb')
from bl_ext.user_default.mpfb.services import HumanService, TargetService, LocationService
D = LocationService.get_user_data()
OUT = sys.argv[1]; TMP = os.path.join(OUT, ".tmp"); os.makedirs(TMP, exist_ok=True)

# name: gender age muscle weight height race(as,ca,af) skin hair clothes shoes hat shirt_hue
C = {
 "kai":   (1, .50, .62, .42, .58, (.1,.6,.3), "young_caucasian_male2", "short02", "male_casualsuit06", "shoes05", None, None),
 "kai_b": (1, .50, .62, .42, .58, (.1,.6,.3), "young_caucasian_male2", "short02", "male_casualsuit01", "shoes06", None, None),
 "kai_c": (1, .50, .62, .42, .58, (.1,.6,.3), "young_caucasian_male2", "short02", "male_elegantsuit01", "shoes04", None, None),
 "nadia": (0, .50, .55, .42, .50, (0,.1,.9), "young_african_female", "afro01", "female_casualsuit01", "shoes06", None, 172),
 "rex":   (1, .82, .50, .62, .52, (0,1,0), "old_caucasian_male", "short04", "male_worksuit01", "shoes01", "fedora01", None),
 "marisol": (0, .62, .62, .52, .53, (.35,.5,.15), "middleage_caucasian_female", "ponytail01", "male_worksuit01", "shoes01", None, None),
 "tomas": (1, .93, .42, .60, .48, (.1,.8,.1), "old_caucasian_male", "short04", "male_casualsuit05", "shoes01", "fedora_cocked", None),
 "ped01": (0, .50, .50, .40, .50, (0,1,0), "young_caucasian_female", "long01", "female_casualsuit01", "shoes05", None, 20),
 "ped02": (1, .50, .60, .50, .55, (0,0,1), "young_african_male", "short01", "male_casualsuit04", "shoes05", None, 15),
 "ped03": (1, .55, .50, .55, .45, (1,0,0), "young_asian_male", "short04", "male_casualsuit02", "shoes06", None, 75),
 "ped04": (0, .50, .60, .40, .52, (1,0,0), "young_asian_female", "ponytail01", "female_sportsuit01", "shoes06", None, 150),
 "ped05": (1, .65, .50, .62, .55, (0,1,0), "middleage_caucasian_male", "short03", "male_elegantsuit01", "shoes04", None, None),
 "ped06": (0, .65, .45, .55, .48, (0,0,1), "middleage_african_female", "braid01", "female_elegantsuit01", "shoes04", None, None),
 "ped07": (1, .80, .40, .60, .48, (1,0,0), "old_asian_male", "short03", "male_casualsuit05", "shoes01", "fedora_cocked", None),
 "ped08": (0, .78, .40, .58, .45, (0,1,0), "old_caucasian_female", "bob02", "female_elegantsuit01", "shoes03", None, None),
 "ped09": (1, .50, .70, .48, .62, (.3,.7,0), "young_caucasian_male", "short01", "male_casualsuit01", "shoes02", None, None),
}
ax = np.array
def Rx(a): a=math.radians(a); return Matrix.Rotation(a,3,'X')
def Ry(a): a=math.radians(a); return Matrix.Rotation(a,3,'Y')
def Rz(a): a=math.radians(a); return Matrix.Rotation(a,3,'Z')

# Sagittal joint angles over one gait cycle (percent, degrees) - standard clinical gait curves.
WALK = dict(hip=[(0,28),(10,24),(20,14),(30,4),(40,-5),(50,-11),(60,-4),(70,12),(80,25),(90,30)],
  knee=[(0,5),(12,17),(20,15),(30,8),(40,5),(50,11),(60,36),(72,60),(82,42),(93,8)],
  ankle=[(0,0),(7,-6),(20,4),(30,7),(45,10),(55,-2),(62,-17),(72,-6),(82,1)])
RUN = dict(hip=[(0,38),(10,32),(20,14),(35,-14),(45,-8),(60,16),(75,46),(87,50)],
  knee=[(0,18),(12,40),(25,27),(35,16),(45,42),(58,92),(68,106),(80,78),(92,30)],
  ankle=[(0,6),(12,20),(25,4),(35,-22),(50,-8),(70,0),(90,6)])
def curve(k, t):
    p=ax([x for x,_ in k],float); v=ax([y for _,y in k],float); n=len(p); t=(t%1)*100
    P=np.concatenate([p[-2:]-100,p,p[:3]+100]); V=np.concatenate([v[-2:],v,v[:3]])
    i=np.searchsorted(P,t,side='right')-1; h=P[i+1]-P[i]; u=(t-P[i])/h
    m0=(V[i+1]-V[i-1])/(P[i+1]-P[i-1])*h; m1=(V[i+2]-V[i])/(P[i+2]-P[i])*h
    return float((2*u**3-3*u*u+1)*V[i]+(u**3-2*u*u+u)*m0+(-2*u**3+3*u*u)*V[i+1]+(u**3-u*u)*m1)

def base():
    return dict(hipL=0,hipR=0,kneeL=2,kneeR=2,ankL=0,ankR=0,abL=2,abR=2, swL=0,swR=0,elL=12,elR=12,outL=7,outR=7,inL=0,inR=0,
      lean=0,yawP=0,yawS=0,roll=0,headP=0,headY=0,body=0,curl=22,dz=0.,ground=True)
def gait(K,arm,elb,lean,yaw,roll,flight):
    def f(t):
        p=base(); s=math.sin(2*math.pi*t); c=math.cos(2*math.pi*t)
        for side,o in(("L",0),("R",.5)):
            p["hip"+side]=curve(K["hip"],t+o)+lean*.5; p["knee"+side]=curve(K["knee"],t+o); p["ank"+side]=curve(K["ankle"],t+o)
        p["swL"]=-c*arm+arm*.15; p["swR"]=c*arm+arm*.15
        p["elL"]=elb+(-c)*elb*.3; p["elR"]=elb+c*elb*.3
        p.update(lean=lean,yawP=-c*yaw,yawS=c*yaw*1.3,roll=s*roll,headP=-lean*.7)
        p["dz"]=flight*max(0,math.cos(4*math.pi*(t-.42)))**2; 
        if flight: p["curl"]=48
        return p
    return f
def idle(t):
    p=base(); b=math.sin(2*math.pi*t); s=math.sin(2*math.pi*t+1)
    p.update(lean=.8*b,roll=1.2*s,headY=4*math.sin(2*math.pi*t+.5),headP=-1*b,swL=2+b,swR=2+b,abL=4.5,abR=4.5,outL=5,outR=5,elL=14,elR=16); return p
def talk(t):
    p=idle(t); a=2*math.pi*t
    p.update(swR=22+8*math.sin(2*a),elR=72+22*math.sin(3*a),inR=14+10*math.sin(2*a+1),swL=8+6*math.sin(a),elL=42+16*math.sin(2*a+2),headP=3*math.sin(4*a),headY=7*math.sin(a)); return p
def phone(t):
    p=idle(t); p.update(swR=32,elR=88,inR=26,headP=20,headY=-6,swL=4); return p
def photo(t):
    p=idle(t); p.update(swR=62,elR=78,inR=30,swL=62,elL=78,inL=30,headP=2,headY=0); return p
def wave(t):
    p=idle(t); p.update(swR=150,elR=35,outR=22+14*math.sin(4*math.pi*t)); return p
def drive(t):
    p=base(); p.update(hipL=88,hipR=86,kneeL=68,kneeR=62,abL=9,abR=7,ankL=6,ankR=0,lean=-10,headP=8,swL=52,swR=52,elL=34,elR=34,inL=4,inR=4,curl=60,ground=False); return p
def sit(t):
    p=idle(t); p.update(hipL=90,hipR=90,kneeL=88,kneeR=88,abL=8,abR=8,swL=24,swR=24,elL=48,elR=48,lean=-3,ground=False); return p
def jump(t):
    p=base(); p.update(hipL=48,kneeL=72,hipR=14,kneeR=42,ankL=-18,ankR=-24,swL=-22,swR=38,elL=48,elR=55,outL=26,outR=26,lean=8,ground=False); return p
def fall(t):
    p=base(); a=math.sin(2*math.pi*t); p.update(hipL=24,kneeL=36,hipR=8,kneeR=26,ankL=-15,ankR=-20,swL=10+6*a,swR=10-6*a,elL=36,elR=36,outL=48+6*a,outR=48-6*a,lean=6,ground=False); return p
def swim(t):
    p=base(); a=2*math.pi*t; k=math.sin(3*a)
    p.update(body=74,hipL=9+14*k,hipR=9-14*k,kneeL=14-10*k,kneeR=14+10*k,ankL=-32,ankR=-32,headP=-48,yawS=14*math.sin(a),curl=8,ground=False)
    p["swL"]=360*t-0; p["swR"]=360*t+180; p["elL"]=22+18*math.sin(a+2); p["elR"]=22-18*math.sin(a+2); return p
def tread(t):
    p=base(); a=2*math.pi*t
    p.update(body=8,hipL=28+16*math.sin(a),hipR=28-16*math.sin(a),kneeL=52+20*math.cos(a),kneeR=52-20*math.cos(a),ankL=-20,ankR=-20,swL=36,swR=36,elL=38,elR=38,outL=38+18*math.sin(2*a),outR=38+18*math.sin(2*a),ground=False); return p
def crouch(t):
    p=idle(t); p.update(hipL=88,kneeL=112,ankL=24,hipR=62,kneeR=104,ankR=30,lean=26,headP=-20,swL=30,swR=26,elL=52,elR=56,abL=9,abR=9,roll=0); return p
def sneak(t):
    p=gait(WALK,14,55,24,4,1.0,0)(t)
    for side in "LR":   # deep knees, soles kept level through the stance
        h=p["hip"+side]; k=p["knee"+side]; lift=max(0,k-22)*.55
        p["hip"+side]=50+h*.62+lift*.35; p["knee"+side]=74+k*.35+lift*.5; p["ank"+side]=p["knee"+side]-p["hip"+side]-lift*.3
    p["headP"]=-18; p["curl"]=30; return p
ANIMS={"idle":(idle,3.2,1),"walk":(gait(WALK,20,20,2,5,1.6,0),1.04,1),"run":(gait(RUN,38,82,11,8,1.5,.055),.70,1),
 "talk":(talk,4,1),"phone":(phone,3.2,1),"photo":(photo,3.2,1),"wave":(wave,1.2,1),"drive":(drive,1,0),"sit":(sit,3.2,1),"jump":(jump,.5,0),"fall":(fall,1.2,1),"swim":(swim,1.7,1),"tread":(tread,1.6,1),"crouch":(crouch,3.2,1),"sneak":(sneak,1.15,1)}

def solve(p, rest, parent, armdown):
    """pose parameters -> global delta rotation per bone"""
    G={}; B=Rx(p["body"]); G["Root"]=Matrix.Identity(3)
    G["pelvis"]=B@Rz(p["yawP"])@Ry(p["roll"])
    ch=G["pelvis"]; 
    for i,b in enumerate(("spine_01","spine_02","spine_03")):
        ch=ch@Rx(p["lean"]/3)@Rz((p["yawS"]-p["yawP"])/3)@Ry(-p["roll"]/3); G[b]=ch
    G["neck_01"]=ch@Rx(p["headP"]*.4)@Rz(p["headY"]*.4); G["head"]=G["neck_01"]@Rx(p["headP"]*.6)@Rz(p["headY"]*.6)
    for s,S,g in(("l","L",1),("r","R",-1)):
        G["clavicle_"+s]=ch
        # the rest pose stands with legs apart: bring them under the hips and keep the soles level
        LEG=armdown["leg"+s]; t=G["pelvis"]@Ry(-g*p["ab"+S])@Rx(-p["hip"+S]); G["thigh_"+s]=t@LEG; c=t@Rx(p["knee"+S]); G["calf_"+s]=c@LEG
        f=c@Rx(-p["ank"+S])@Ry(g*p["ab"+S]*(1 if p["ground"] else 0)); G["foot_"+s]=f; G["ball_"+s]=f@Rx(-max(0,-p["ank"+S])*1.0)
        U,F,H=armdown[s]; A=ch@Rx(-p["sw"+S])@Ry(-g*p["out"+S]); G["upperarm_"+s]=A@U
        E=A@Rx(-p["el"+S])@Ry(g*p["in"+S]); G["lowerarm_"+s]=E@F; G["hand_"+s]=E@H
        for fi in("index","middle","ring","pinky"):
            h=G["hand_"+s]
            for j in(1,2,3): h=h@Ry(g*p["curl"]); G[f"{fi}_0{j}_{s}"]=h
        h=G["hand_"+s]
        for j in(1,2,3): h=h@Rx(-p["curl"]*.0)@Ry(g*p["curl"]*.35); G[f"thumb_0{j}_{s}"]=h
    return G

def bake(rig):
    bpy.context.view_layer.objects.active=rig
    bones=rig.data.bones; order=[b for b in bones]; M={b.name:b.matrix_local.to_3x3() for b in order}
    head={b.name:b.head_local.copy() for b in order}; tail={b.name:b.tail_local.copy() for b in order}; par={b.name:(b.parent.name if b.parent else None) for b in order}
    down={}
    for s in "lr":  # rotations that bring each arm segment from the A-pose to hanging straight down
        j=[head[b+s] for b in("upperarm_","lowerarm_","hand_","middle_01_")]
        down[s]=[(j[i+1]-j[i]).rotation_difference(Vector((0,0,-1))).to_matrix() for i in range(3)]
        a,b=head["thigh_"+s],head["foot_"+s]; down["leg"+s]=Vector((b.x-a.x,0,b.z-a.z)).rotation_difference(Vector((0,0,-1))).to_matrix()
    sole=min(tail["ball_l"].z,head["ball_l"].z)
    for pb in rig.pose.bones: pb.rotation_mode='QUATERNION'
    rig.animation_data_create(); fps=30; bpy.context.scene.render.fps=fps
    for name,(fn,dur,loop) in ANIMS.items():
        act=bpy.data.actions.new(name); rig.animation_data.action=act
        n=max(2,round(dur*fps)); step=2 if dur>2 else 1; prev={}
        for fr in list(range(0,n+1,step))+([n] if n%step else []):
            p=fn((fr/n) if loop or True else 0); G=solve(p,M,par,down)
            pos={}
            for b in order:
                q=par[b.name]; pos[b.name]=head[b.name] if q is None else pos[q]+G.get(q,Matrix.Identity(3))@(head[b.name]-head[q])
            off=0.
            if p["ground"]:
                lo=1e9
                for s in "lr":
                    lo=min(lo,(pos["ball_"+s]+G["ball_"+s]@(tail["ball_"+s]-head["ball_"+s])).z, pos["ball_"+s].z, (pos["foot_"+s]+G["foot_"+s]@(Vector((head["foot_"+s].x,head["foot_"+s].y+.05,sole))-head["foot_"+s])).z)
                off=sole-lo+p["dz"]
            for pb in rig.pose.bones:
                b=pb.name
                if b not in G: G[b]=G.get(par[b],Matrix.Identity(3))
                L=(G[par[b]].inverted()@G[b]) if par[b] else G[b]
                q=(M[b].inverted()@L@M[b]).to_quaternion()
                if b in prev and prev[b].dot(q)<0: q.negate()
                prev[b]=q; pb.rotation_quaternion=q; pb.keyframe_insert("rotation_quaternion",frame=fr)
                if b=="pelvis":
                    pb.location=M[b].inverted()@Vector((0,0,off)); pb.keyframe_insert("location",frame=fr)
        tr=rig.animation_data.nla_tracks.new(); tr.name=name; tr.strips.new(name,0,act); rig.animation_data.action=None
    for pb in rig.pose.bones: pb.rotation_quaternion=(1,0,0,0); pb.location=(0,0,0)

def shirt_zone(shape):  # texels of shirts and sleeves; the jeans occupy the lower left of the sheet
    y,x=np.mgrid[0:shape[0],0:shape[1]]; return (y<.425*shape[0])|(x>.755*shape[1])|((x>.725*shape[1])&(y>.63*shape[0]))

def sun_print(a, cx, cy, r):  # original Vice Coast sunset emblem
    y,x=np.mgrid[0:a.shape[0],0:a.shape[1]].astype(np.float32); dy=(y-cy)/r; d=np.hypot(x-cx,y-cy)/r
    m=np.clip((1-d)*r/1.5,0,1)*(1-((dy>.1)&(((dy-.1)/.18)%1<.32)).astype(np.float32)); m=cv2.GaussianBlur(m,(0,0),.8)[...,None]*.92
    t=np.clip((dy+1)/2,0,1)[...,None]; col=(1-t)*np.array([60,180,250.])+t*np.array([110,70,240.])
    return (a*(1-m)+col*m).astype(np.uint8)

def img(src, size, hue=None, tag="", alpha=False):
    dst=os.path.join(TMP,f"{tag}_{os.path.basename(src)}"); dst=os.path.splitext(dst)[0]+(".png" if alpha else ".jpg")
    a=cv2.imread(src,cv2.IMREAD_UNCHANGED)
    if a.dtype!=np.uint8: a=(a/257).astype(np.uint8)
    if a.ndim==2: a=cv2.cvtColor(a,cv2.COLOR_GRAY2BGR)
    if "casualsuit" in src and "diffuse" in src and ("female" in src or "04" in src or "suit02" in src):
        # remove the MakeHuman logo print from shirts
        h=cv2.cvtColor(a[...,:3],cv2.COLOR_BGR2HSV); shirt=((h[...,0]>98)&(h[...,0]<116)&(h[...,1]>150)).astype(np.uint8)
        hull=cv2.morphologyEx(shirt,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(61,61)))
        mask=((hull>0)&(shirt==0)&shirt_zone(shirt.shape)).astype(np.uint8)*255; mask=cv2.dilate(mask,np.ones((5,5),np.uint8))
        s=cv2.resize(a[...,:3],(1024,1024)); m=cv2.resize(mask,(1024,1024),interpolation=cv2.INTER_NEAREST)
        s=cv2.inpaint(s,m,5,cv2.INPAINT_TELEA); a=s
    if "male_casualsuit06" in src and "diffuse" in src:
        a=cv2.resize(a[...,:3],(1024,1024),interpolation=cv2.INTER_AREA); h=cv2.cvtColor(a,cv2.COLOR_BGR2HSV)
        m=((h[...,1]>22)|(h[...,2]<175)).astype(np.uint8); m[430:]=0; m=cv2.dilate(m,np.ones((7,7),np.uint8))
        a=cv2.inpaint(a,m,5,cv2.INPAINT_TELEA); a=sun_print(a,248,141,20); a=sun_print(a,545,170,58)
    if hue is not None:
        h=cv2.cvtColor(a[...,:3],cv2.COLOR_BGR2HSV); shirt=((h[...,0]>95)&(h[...,0]<120)&(h[...,1]>140))&shirt_zone(h.shape)
        nc,lab,st,_=cv2.connectedComponentsWithStats(shirt.astype(np.uint8))  # only big shirt panels, not jeans hems
        shirt=np.isin(lab,[i for i in range(1,nc) if st[i,4]>.012*shirt.size])
        soft=cv2.GaussianBlur(shirt.astype(np.float32),(0,0),1.2)[...,None]
        k=h.copy(); k[...,0]=hue; k[...,1]=(k[...,1]*.78).astype(np.uint8); k=cv2.cvtColor(k,cv2.COLOR_HSV2BGR)
        a=np.dstack([(a[...,:3]*(1-soft)+k*soft).astype(np.uint8)]+([a[...,3]] if a.shape[2]==4 else []))
    if max(a.shape[:2])>size: a=cv2.resize(a,(size,size),interpolation=cv2.INTER_AREA)
    if not alpha: a=a[...,:3]
    cv2.imwrite(dst,a,[cv2.IMWRITE_JPEG_QUALITY,90]); return dst

def material(name, folder, mhmat=None, size=1024, alpha=False, rough=.8, hue=None, tag=""):
    f=mhmat or glob.glob(folder+"/*.mhmat")[0]; d=n=None
    for l in open(f,encoding="utf8"):
        l=l.split()
        if len(l)>1 and l[0]=="diffuseTexture": d=os.path.join(os.path.dirname(f),l[1])
        if len(l)>1 and l[0]=="normalmapTexture": n=os.path.join(os.path.dirname(f),l[1])
    m=bpy.data.materials.new(name); m.use_fake_user=True; m.use_nodes=True; t=m.node_tree; b=t.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value=rough; b.inputs["Metallic"].default_value=0
    x=t.nodes.new("ShaderNodeTexImage"); x.image=bpy.data.images.load(img(d,size,hue,tag,alpha)); t.links.new(x.outputs[0],b.inputs["Base Color"])
    if alpha: t.links.new(x.outputs[1],b.inputs["Alpha"])
    if n and os.path.exists(n):
        y=t.nodes.new("ShaderNodeTexImage"); y.image=bpy.data.images.load(img(n,size//2,None,tag)); y.image.colorspace_settings.name="Non-Color"
        z=t.nodes.new("ShaderNodeNormalMap"); t.links.new(y.outputs[0],z.inputs[1]); t.links.new(z.outputs[0],b.inputs["Normal"])
    return m

def tuck(body, clothes, inset=.014):
    """pull skin that lies just under fabric inwards so it cannot poke through while the character moves"""
    from mathutils.bvhtree import BVHTree
    trees=[]
    for c in clothes:
        vs=[body.matrix_world.inverted()@c.matrix_world@v.co for v in c.data.vertices]
        trees.append(BVHTree.FromPolygons(vs,[tuple(q.vertices) for q in c.data.polygons]))
    move=[]
    for v in body.data.vertices:
        n=v.normal.copy()
        if any(t.ray_cast(v.co-n*.012,n,.05)[0] is not None for t in trees): move.append((v,n))
    for v,n in move: v.co=v.co-n*inset
    print("TUCK",len(move),"of",len(body.data.vertices))

def build(name):
    g,age,mus,wei,hei,race,skin,hair,cl,shoe,hat,hue=C[name]
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
    info=HumanService._create_default_human_info_dict()
    info["phenotype"].update(gender=float(g),age=age,muscle=mus,weight=wei,height=hei,proportions=.75,race=dict(asian=race[0],caucasian=race[1],african=race[2]))
    P=info["phenotype"]
    base_=HumanService.create_human(True,True,True,True,.1,P); TargetService.bake_targets(base_)
    rig=HumanService.add_builtin_rig(base_,"game_engine",import_weights=True)
    parts=[]
    def add(kind,n,atype,mat):
        f=f"{D}/{kind}/{n}"; o=HumanService.add_mhclo_asset(glob.glob(f+"/*.mhclo")[0],base_,asset_type=atype,subdiv_levels=0,material_type="NONE")
        o.data.materials.clear(); o.data.materials.append(mat); parts.append(o); return o
    eb="eyebrow%03d"%(1+sum(map(ord,name[:3]+name[-1:]*(name[0]=="p")))%8)
    add("eyes","low-poly","Eyes",material("eyes","",f"{D}/eyes/materials/{'brown' if race[1]<.8 else 'green'}.mhmat",256,True,.15,tag=name))
    add("eyebrows",eb,"Eyebrows",material("hair_brow",f"{D}/eyebrows/{eb}",size=256,alpha=True,tag=name))
    add("eyelashes","eyelashes01","Eyelashes",material("hair_lash",f"{D}/eyelashes/eyelashes01",size=256,alpha=True,tag=name))
    add("hair",hair,"Hair",material("hair",f"{D}/hair/{hair}",alpha=True,rough=.55,tag=name))
    add("clothes",cl,"Clothes",material("cloth",f"{D}/clothes/{cl}",rough=.88,hue=hue,tag=name))
    add("clothes",shoe,"Clothes",material("shoes",f"{D}/clothes/{shoe}",size=512,rough=.6,tag=name))
    if hat: add("clothes",hat,"Clothes",material("hat",f"{D}/clothes/{hat}",size=256,rough=.9,tag=name))
    base_.data.materials.clear(); base_.data.materials.append(material("skin",f"{D}/skins/{skin}",rough=.52,tag=name))
    for p_ in base_.data.polygons: p_.material_index=0
    objs=[base_]+parts
    for o in objs:
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        if o.data.shape_keys: bpy.ops.object.shape_key_remove(all=True,apply_mix=True)
        for m in list(o.modifiers):
            if m.type=='ARMATURE': continue
            try: bpy.ops.object.modifier_apply(modifier=m.name)
            except RuntimeError: o.modifiers.remove(m)
        for p_ in o.data.polygons: p_.use_smooth=True
    tuck(base_, [o for o in parts[4:]])   # clothes and shoes follow eyes, brows, lashes and hair
    uv=base_.data.uv_layers[0].name
    for o in objs: 
        if o.data.uv_layers: o.data.uv_layers[0].name=uv
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=base_; bpy.ops.object.join(); base_.name="Body"
    keep={b.name for b in rig.data.bones}
    for vg in list(base_.vertex_groups):
        if vg.name not in keep: base_.vertex_groups.remove(vg)
    rig.name="Rig"; bake(rig)
    print("CHAR",name,"tris",sum(len(p.vertices)-2 for p in base_.data.polygons),"h",round(base_.dimensions.z,2))
    bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); base_.select_set(True)
    if os.environ.get("PREVIEW"): preview(name,rig)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb",export_format='GLB',use_selection=True,export_animation_mode='NLA_TRACKS',export_force_sampling=False,export_image_format='AUTO',export_jpeg_quality=88,export_optimize_animation_size=True,export_yup=True,export_def_bones=False)

def preview(name,rig):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=8; s.render.resolution_x=230; s.render.resolution_y=420
    cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera=cam; cam.data.lens=60
    cam.location=(-3.2,-3.6,1.25); cam.rotation_euler=(math.radians(86.5),0,math.radians(-41.6))
    l=bpy.data.objects.new("l",bpy.data.lights.new("l",'SUN')); l.data.energy=3; l.rotation_euler=(.7,-.4,0); s.collection.objects.link(l)
    s.world=s.world or bpy.data.worlds.new("w"); s.world.use_nodes=True; s.world.node_tree.nodes["Background"].inputs[0].default_value=(.5,.6,.7,1)
    ims=[]
    for a,fr in[("idle",0),("walk",0),("walk",8),("walk",16),("run",3),("run",8),("talk",20),("drive",0),("sit",0),("swim",10),("jump",0),("phone",0)]+([("crouch",0),("sneak",0),("sneak",6),("sneak",12),("sneak",18),("sneak",26)] if name.startswith("kai") else []):
        for t in rig.animation_data.nla_tracks: t.mute=(t.name!=a)
        s.frame_set(fr); s.render.filepath=f"{TMP}/{name}_p.png"; bpy.ops.render.render(write_still=True); ims.append(cv2.imread(f"{TMP}/{name}_p.png"))
    for t in rig.animation_data.nla_tracks: t.mute=False
    cv2.imwrite(f"/tmp/prev_{name}.png",np.vstack([np.hstack(ims[i:i+6]) for i in range(0,len(ims),6)])); s.frame_set(0)
    for o in(cam,l): bpy.data.objects.remove(o)
for n in sys.argv[2:] or C: build(n)
