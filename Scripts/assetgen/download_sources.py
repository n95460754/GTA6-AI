import json,urllib.request as u,concurrent.futures as c,os
def raw(url):
    r=u.Request(url,headers={"User-Agent":"asset-fetch/1.0"});return u.urlopen(r,timeout=60).read()
def save(p,url):
    if os.path.exists(p):return
    os.makedirs(os.path.dirname(p),exist_ok=True);b=raw(url);open(p,"wb").write(b)
M="street_lamp_01 fire_hydrant metal_trash_can painted_wooden_bench planter_box_01 outdoor_table_chair_set_01 shrub_02 shrub_03 shrub_04 fern_02 pachira_aquatica_01 utility_box_01 exterior_aircon_unit lifebuoy covered_car CoffeeCart_01 wooden_picnic_table boombox plastic_monobloc_chair_01 Camera_01 cardboard_box_01 potted_plant_02".split()
T={"asphalt_02":"2k","asphalt_04":"2k","concrete_pavement":"1k","concrete_pavement_02":"1k","pavement_02":"1k","coast_sand_01":"2k","coast_sand_02":"1k","coast_sand_rocks_02":"1k","aerial_beach_01":"2k","white_stucco":"1k","white_plaster_02":"1k","palm_tree_bark":"1k","leafy_grass":"1k","aerial_grass_rock":"1k","sparse_grass":"1k","concrete_wall_008":"1k","roof_09":"1k","brick_wall_006":"1k","concrete_floor_worn_001":"1k","large_grey_tiles":"1k","marble_tiles":"1k","wood_planks_grey":"1k","clean_asphalt":"2k","asphalt_track":"1k"}
def model(i):
    try:
        d=json.loads(raw("https://api.polyhaven.com/files/"+i))["gltf"]["1k"]["gltf"]
        save(f"models/{i}/{i}.gltf",d["url"])
        for k,v in d["include"].items():save(f"models/{i}/{k}",v["url"])
        return i,"ok"
    except Exception as e:return i,repr(e)
def tex(i):
    try:
        d=json.loads(raw("https://api.polyhaven.com/files/"+i));r=T[i]
        for k,o in(("Diffuse","diff"),("nor_gl","nor"),("arm","arm")):save(f"tex/{i}_{o}.jpg",d[k][r]["jpg"]["url"])
        return i,"ok"
    except Exception as e:return i,repr(e)
def fac(i):
    try:
        save(f"fac/{i}.zip",f"https://ambientcg.com/get?file={i}_1K-JPG.zip");return i,"ok"
    except Exception as e:return i,repr(e)
F=["Facade%03d"%n for n in(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17)]+[f"Facade{n}A" for n in("018","019","020","021","022","023","024","025")]
with c.ThreadPoolExecutor(16) as x:
    R=[*x.map(model,M)]+[*x.map(tex,T)]+[*x.map(fac,F)]
print([r for r in R if r[1]!="ok"])
