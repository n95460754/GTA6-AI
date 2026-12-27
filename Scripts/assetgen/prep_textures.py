"""Packs CC0 textures: facades -> diff/nor/orm/emi, ground sets copied. prep_textures.py SRC OUT"""
import sys,os,glob,shutil,cv2,numpy as np
S,O=sys.argv[1:3]; os.makedirs(O,exist_ok=True); Q=[cv2.IMWRITE_JPEG_QUALITY,88]
def rd(f,k):
    p=f"{S}/fac/{f}/{f}_1K-JPG_{k}.jpg"; return cv2.imread(p) if os.path.exists(p) else None
for n,f,em in(("a","Facade001","Facade003"),("b","Facade005",None),("c","Facade006",None),("d","Facade018A","Facade018A"),("e","Facade019A","Facade019A"),("f","Facade020A","Facade020A"),("g","Facade022A","Facade022A"),("h","Facade024A","Facade024A"),("i","Facade021A","Facade021A"),("j","Facade025A","Facade025A")):
    c,nn,r,m,a=(rd(f,k) for k in("Color","NormalGL","Roughness","Metalness","AmbientOcclusion")); h,w=c.shape[:2]
    e=rd(em,"Emission") if em else None
    if e is None:   # synthesise lit windows for glass facades that ship without emission
        rng=np.random.default_rng(3); g=10 if f=="Facade006" else 26; rows=8 if f=="Facade006" else 26
        lit=(rng.random((rows,g))<.34)[...,None]*np.array([[[.55,.80,1.0]]])*rng.uniform(.35,1,(rows,g,1)); e=cv2.resize((lit*255).astype(np.uint8),(w,h),interpolation=cv2.INTER_NEAREST); e[c.mean(2)>150]=0; e=(e*(.35+.65*np.linspace(1,0,h*1)[None].repeat(w,0).T[:, :,None]*0+.6)).clip(0,255).astype(np.uint8)
    z=np.zeros((h,w),np.uint8); orm=np.dstack([m[...,0] if m is not None else z,r[...,0],a[...,0] if a is not None else z+255])
    for k,i in(("diff",c),("nor",nn),("orm",orm),("emi",e)): cv2.imwrite(f"{O}/fac_{n}_{k}.jpg",i,Q)
for p in glob.glob(S+"/tex/*.jpg"):
    i=cv2.imread(p); lim=2048 if any(k in p for k in("asphalt_02","coast_sand_01")) else 1024
    if max(i.shape[:2])>lim: i=cv2.resize(i,(lim,lim),interpolation=cv2.INTER_AREA)
    cv2.imwrite(f"{O}/{os.path.basename(p)}",i,Q)
