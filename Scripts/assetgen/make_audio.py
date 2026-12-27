"""All sound in the game is synthesised here (no samples). make_audio.py OUT"""
import sys,os,wave,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
O=sys.argv[1]; os.makedirs(O,exist_ok=True); SR=32000; rng=np.random.default_rng(7)
def f(x,lo=None,hi=None,o=2):
    if lo and hi: s=butter(o,[lo,hi],'band',fs=SR,output='sos')
    elif lo: s=butter(o,lo,'high',fs=SR,output='sos')
    else: s=butter(o,hi,'low',fs=SR,output='sos')
    return sosfilt(s,x,axis=0)
def t(d): return np.arange(int(d*SR))/SR
def N(d,ch=1): return rng.standard_normal((int(d*SR),ch)) if ch>1 else rng.standard_normal(int(d*SR))
def loop(x,x0=1.0):
    n=int(x0*SR); w=np.linspace(0,1,n); w=w[:,None] if x.ndim>1 else w; y=x[:-n].copy(); y[:n]=x[:n]*np.sqrt(w)+x[-n:]*np.sqrt(1-w); return y
def save(n,x,p=.8):
    x=x/np.max(np.abs(x))*p; x=(x*32767).astype('<i2'); w=wave.open(f"{O}/{n}.wav","wb"); w.setnchannels(1 if x.ndim==1 else x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes(x.tobytes())
def lfo(d,r,a,b,ph=0): return a+(b-a)*(.5+.5*np.sin(2*np.pi*r*t(d)+ph))
# engine: exact integer cycles so the loop is seamless at any pitch
def engine(n,cyl,rough,hi):
    d=1.0; f0=30; x=np.zeros(SR); 
    for k in range(1,70):
        fr=f0*k/2; a=(1.0 if k%cyl==0 else rough)/k**.72*np.exp(-fr/hi); x+=a*np.sin(2*np.pi*round(fr)*t(d)+rng.uniform(0,6.28))
    x=np.tanh(x/np.std(x)*.9); save(n,x,.75)
engine("engine_v8",4,.42,900); engine("engine_i4",2,.20,700); engine("engine_diesel",3,.55,420)
x=N(13,2); save("ocean",loop(f(x,60,900)*(.35+.65*(lfo(13,1/6,0,1)[:,None]**2))+f(N(13,2),1500,6000)*.35*(lfo(13,1/6,0,1,-1.0)[:,None]**3)),.7)
save("wind",loop(f(N(11,2),90,420)*lfo(11,.2,.4,1)[:,None]+f(N(11,2),500,900)*.12*lfo(11,.3,0,1,2)[:,None]),.6)
drops=np.zeros((9*SR,2)); 
for _ in range(2600):
    i=rng.integers(0,9*SR-900); q=t(.02); s=np.sin(2*np.pi*rng.uniform(1800,6500)*q)*np.exp(-q*rng.uniform(250,600))*rng.uniform(.1,1); pan=rng.uniform(.2,.8); drops[i:i+len(s),0]+=s*pan; drops[i:i+len(s),1]+=s*(1-pan)
save("rain",loop(f(N(9,2),900,9000)*.5+drops*1.1),.6)
d=6; e=np.exp(-t(d)*.75)*(1-np.exp(-t(d)*18)); x=f(N(d,2),None,130)*3*e[:,None]*(.6+.4*lfo(d,2.3,0,1)[:,None])+f(N(d,2),200,1800)*.25*np.exp(-t(d)*5)[:,None]; save("thunder",x,.9)
save("city",loop(f(N(12,2),40,260)*1.2*lfo(12,.17,.6,1)[:,None]+f(N(12,2),300,1400)*.10*lfo(12,.11,.3,1)[:,None]),.5)
x=np.zeros((10*SR,2))  # crowd murmur from formant-filtered noise syllables
for _ in range(170):
    i=rng.integers(0,8*SR); dd=rng.uniform(.12,.35); q=t(dd); p0=rng.choice([110,130,190,220])*rng.uniform(.9,1.1); s=sum(np.sin(2*np.pi*p0*k*q)/k for k in range(1,16)); s=f(s,rng.uniform(300,700),rng.uniform(900,1900))*np.sin(np.pi*q/dd)**.7; g=rng.uniform(.2,1); pan=rng.uniform(.1,.9); x[i:i+len(s),0]+=s*g*pan; x[i:i+len(s),1]+=s*g*(1-pan)
save("crowd",loop(x),.5)
for i in range(4):
    q=t(.16); save(f"step_{i}",f(N(.16),150+i*20,1400)*np.exp(-q*42)+.6*np.sin(2*np.pi*(85+i*6)*q)*np.exp(-q*55),.5)
    save(f"sand_{i}",f(N(.22),500,3800)*np.sin(np.pi*t(.22)/.22)**1.5,.35)
x=N(2.2); save("skid",loop(f(x,700,1500)*(.7+.3*np.sin(2*np.pi*31*t(2.2)))+f(x,2100,2900)*.4,.4),.6)
q=t(.7); save("crash",f(N(.7),80,2600)*np.exp(-q*9)+sum(np.sin(2*np.pi*k*q)*np.exp(-q*14) for k in(310,523,871,1290))*.35,.9)
q=t(.35); save("door",f(N(.35),70,900)*np.exp(-q*26)+.8*np.sin(2*np.pi*92*q)*np.exp(-q*24),.7)
q=t(1.0); save("horn",np.tanh(2*(np.sin(2*np.pi*415*q)+np.sin(2*np.pi*523*q)))*np.minimum(1,np.minimum(q*40,(1-q)*25)),.6)
q=t(1.3); save("splash",f(N(1.3),300,5000)*np.exp(-q*4)*(1-np.exp(-q*60)),.7)
q=t(.09); save("ui_move",np.sin(2*np.pi*880*q)*np.exp(-q*60),.25)
q=t(.22); save("ui_ok",(np.sin(2*np.pi*660*q)+np.sin(2*np.pi*990*q)*(q>.06))*np.exp(-q*18),.35)
q=t(.2); save("ui_back",np.sin(2*np.pi*(520-900*q)*q)*np.exp(-q*22),.3)
q=t(.55); save("notify",sum(np.sin(2*np.pi*fr*(q-a))*np.exp(-(q-a).clip(0)*11)*(q>a) for fr,a in((1046,0),(1318,.09),(1568,.18))),.35)
q=t(.18); save("shutter",f(N(.18),1200,8000)*(np.exp(-q*120)+(q>.07)*np.exp(-(q-.07).clip(0)*110)),.6)
q=t(1.6); save("cash",sum(np.sin(2*np.pi*fr*q)*np.exp(-q*5) for fr in(1760,2217,2637,3520))*.3+f(N(1.6),3000,9000)*np.exp(-q*40),.4)
q=t(5); save("logo",f(N(5,2),40,300)*np.exp(-((q-1.7)/.9)**2)[:,None]*1.5+(sum(np.sin(2*np.pi*fr*q+i) for i,fr in enumerate((55,110,164.8,220,277.2,329.6)))*np.exp(-(q-1.9).clip(0)*1.1)*(1/(1+np.exp(-(q-1.85)*14))))[:,None]*.5,.8)
# music: chords, bass, drums, lead. note = midi number
hz=lambda m:440*2**((m-69)/12)
def verb(x): 
    ir=rng.standard_normal((int(1.6*SR),2))*np.exp(-t(1.6)*3.6)[:,None]; ir=f(ir,250,5000); return np.stack([fftconvolve(x[:,c],ir[:,c])[:len(x)] for c in(0,1)],1)/28
def saw(fr,d,cut,det=.004):
    q=t(d); o=np.zeros((len(q),2))
    for i,k in enumerate((-1,-.4,.4,1)):
        p=(fr*(1+det*k)*q+i*.27)%1; s=2*p-1; o[:,i%2]+=s; o[:,1-i%2]+=s*.4
    return f(o,None,cut)
def track(n,bpm,chords,bars,lead,style):
    b=60/bpm; T=bars*4*b; L=int(T*SR); mix=np.zeros((L+SR*3,2)); wet=mix.copy()
    def put(dst,x,at,g=1.):
        i=int(at*SR); x=x if x.ndim>1 else np.stack([x,x],1); dst[i:i+len(x)]+=x[:len(dst)-i]*g
    q=t(.32); kick=np.sin(2*np.pi*(46*q+14*(1-np.exp(-q*28))))*np.exp(-q*11); q=t(.22); sn=f(N(.22),900,7000)*np.exp(-q*19)*.55+np.sin(2*np.pi*185*q)*np.exp(-q*26)*.5; q=t(.05); hat=f(N(.05),7000,None)*np.exp(-q*85)*.35
    for bar in range(bars):
        ch=chords[bar%len(chords)]; at=bar*4*b
        q=t(4*b); env=np.minimum(1,np.minimum(q*3,(4*b-q)*3)).clip(0)[:,None]
        for m in ch: x=saw(hz(m),4*b,1100 if style!="chill" else 700)*env; put(mix,x,at,.045); put(wet,x,at,.10)
        if bar>=2 or style=="drive":
            for s in range(8 if style!="chill" else 4):
                dd=b*.5 if style!="chill" else b; q=t(dd*.92); r=ch[0]-24+(12 if s%4==3 else 0); x=np.tanh(1.6*(np.sin(2*np.pi*hz(r)*q)+.35*np.sin(4*np.pi*hz(r)*q)))*np.exp(-q*3.2)*np.minimum(1,q*200)*np.minimum(1,(dd*.92-q)*150); put(mix,x,at+s*dd,.30)
        if bar>=(4 if style!="drive" else 2):
            for k in range(4):
                if style=="drive" or k in(0,2): put(mix,kick,at+k*b,.75)
                if k in(1,3): put(mix,sn,at+k*b,.42); put(wet,sn,at+k*b,.25)
                for h in(0,.5): put(mix,hat,at+(k+h+(.06 if style=="chill" and h else 0))*b,.5 if h else .28)
        if bar>=(4 if style!="chill" else 2):
            for s,m in enumerate(lead[bar%len(lead)]):
                if m is None: continue
                q=t(b*.95); vib=1+.0025*np.sin(2*np.pi*5.2*q); x=(np.sin(2*np.pi*hz(m)*vib*q)+.4*np.sin(4*np.pi*hz(m)*q)+.12*np.sin(6*np.pi*hz(m)*q))*np.exp(-q*(3.2 if style!="drive" else 2))*np.minimum(1,q*150); put(mix,x,at+s*b*.5,.11); put(wet,x,at+s*b*.5,.16); put(wet,x,at+(s*.5+.75)*b,.07)
    m=mix+verb(wet)*1.4; m[:SR*3]+=m[L:L+SR*3]; m=np.tanh(m[:L]*1.15); save(n,m,.8)
_=None
track("music_neon_tide",104,[(57,60,64,67),(53,57,60,64),(48,55,60,64),(55,59,62,67)],16,[[76,_,79,_,81,_,79,76],[74,_,76,_,72,_,_,_],[79,_,76,_,74,72,_,74],[71,_,74,_,79,_,_,_]],"drive")
track("music_salt_air",82,[(52,59,63,66),(57,61,64,68),(50,57,61,66),(55,59,62,66)],12,[[75,_,_,78,_,_,73,_],[_,_,76,_,73,_,_,_],[78,_,_,76,_,73,_,_],[74,_,_,_,71,_,_,_]],"chill")
track("music_causeway",118,[(50,57,62,65),(58,62,65,69),(53,57,60,65),(48,55,60,64)],16,[[74,77,_,81,_,79,77,_],[74,_,_,77,_,74,_,_],[72,_,77,_,81,_,84,_],[79,_,76,_,72,_,_,_]],"drive")
print(sorted((n,os.path.getsize(f"{O}/{n}")//1024) for n in os.listdir(O)))
