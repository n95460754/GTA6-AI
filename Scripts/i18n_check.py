"""Lists every user-facing English string that has no Bulgarian translation."""
import re,glob,json,os
root=os.path.join(os.path.dirname(__file__),"..","game"); os.chdir(root); S=set()
for f in glob.glob("src/**/*.gd",recursive=True):
    t=open(f,encoding="utf8").read()
    S|=set(re.findall(r'(?:\btr|translate|toast\.emit|\bfail)\("((?:[^"\\]|\\.)+)"',t))
    S|=set(re.findall(r'add_interact\([^"\n]*?"([^"]+)"',t))
    if f.endswith("world.gd"): S|=set(re.findall(r'add_interact\([^"]*?"([^"]+)"',t))|set(re.findall(r'progress\.emit\([^"]*"([^"]+)"',t))
    if f.endswith("interiors.gd"): S|={x for m in re.findall(r"o\.acts = (\[\[.*\]\])",t) for x in re.findall(r'"([^"]+)"',m)}|set(re.findall(r'add_interact\([^"]*?"([^"]+)"',t))|set(re.findall(r'_lift\(.*?"([^"]+)"\)',t))
    if f.endswith("fishing.gd"): S|=set(re.findall(r'\["([^"]+)", [\d.]',re.search(r"const FISH := (\[\[.*\]\])",t)[1]))|set(re.findall(r'_lost\("([^"]+)"\)',t))|set(re.findall(r'add_interact\([^"]*?"([^"]+)"',t))
    if f.endswith("aftermath.gd"): S|=set(re.findall(r'_text\(k, "([^"]+)"',t))|set(re.findall(r'add_interact\([^"]*?"([^"]+)"',t))
    if f.endswith("vehicle.gd"): S|={x for m in re.findall(r"const (?:RIMS|TINTS) := (\[\[.*\]\])",t) for x in re.findall(r'"([^"]+)"',m)}
    if f.endswith("settings_panel.gd"):
        a=t[t.index("const TABS"):t.index("var body")]
        S|={x for x in re.findall(r'"([^"]*)"',a) if re.search(r"[A-Z][a-z]|Off|On",x) and not re.fullmatch(r"[a-z_]+",x)}
        S|=set(re.findall(r'\["\w+", "([^"]+)"\]',re.search(r"const ACTIONS := (\[\[.*?\]\])",t,re.S)[1]))
    for m in re.findall(r'(?:for (?:o|c|q) in |const TIPS := |const APPS := |toast\.emit\()(\[.*\])',t): S|={x for x in re.findall(r'"([^"]*)"',m) if len(x)>3 and re.search(r"[a-z] ?[a-z]",x) and not re.fullmatch(r"[a-z_0-9]+",x)}
    if f.endswith("touch.gd"): S|=set(re.findall(r'\["(\w+)", \d',t))
    if f.endswith("phone.gd"): S|=set(re.findall(r'"(?:Nadia|Rex|Marisol|Tomas|Iris)": "([^"]+)"',t))
    if f.endswith("peds.gd"): S|=set(re.findall(r'"([^"]+)"',t[t.index("const LINES"):t.index("class Ped")]))
    if f.endswith("city.gd"):
        for c in("AV_NAMES","ST_NAMES","DISTRICTS"): S|=set(re.findall(r'"([^"]+)"',re.search(c+r" := (\[.*?\])",t)[1]))
    if f.endswith("key.gd"):
        S|=set(re.findall(r'"([^"]+)"',re.search(r"ROADS := (\[.*?\])",t)[1]))|{"Lantern Beach"}|set(re.findall(r'^const (?:NAME|BRIDGE|BAY) := "([^"]+)"',t,re.M))
    if f.endswith("game.gd"): S|=set(re.findall(r'^\t"([^"]+)": +\[[\d.]',t,re.M))|set(re.findall(r'"(\w+day)"',t))
for d in json.load(open("data/missions.json",encoding="utf8")).values():
    S|={d["title"],d["desc"]}|{o["text"] for o in d["optional"]}|{m[1] for m in d.get("messages",[])}
    S|={m[1] for e in d.get("outcomes",{}).values() for m in e.get("messages",[])}
    for o in d["objectives"]:
        S|={o[k] for k in("drive","title","question") if k in o}|{x["text"] for x in o.get("options",[])}
        S|={o[k] for k in("text","wait") if k in o}|set(o.get("replies",[]))|set(o.get("junk",[]))|({o["found"]} if "found" in o else set())|{l[1] for l in o.get("lines",[])}
S|={"Port Halcyon","Halcyon Quay","Marisol","Tomas","Harbour office","Lighthouse","Fish Market","Very Low","Low","Medium","High","Very High","Ultra","Custom","Gold","Silver","Bronze","start mission"}
S-={x for x in S if x in("%s: %s","Button","CheckButton","OptionButton","Label","RichTextLabel","pos","Sol & Salt","Threadline","06:30 – 23:30   Sol & Salt","09:00 – 22:00   Threadline","calm","grumpy","cheerful","busy","W A S D","SDFGI","FXAA","TAA","SSAO","SSAO + SSIL","English","Български")}
S={x for x in S if re.search(r"[A-Za-z]{2}",re.sub(r"%[.\d]*[a-z]","",x)) and x!="%.1f kg" and not x.startswith("%s   %")}
p="assets/i18n/bg.json"; T=json.load(open(p,encoding="utf8")) if os.path.exists(p) else {}
miss=sorted(x for x in S if x not in T); print(len(S),"strings,",len(miss),"missing"); print("\n".join(miss))
