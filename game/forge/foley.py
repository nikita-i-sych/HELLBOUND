"""Render deterministic layers for impacts, weapon movement and abilities."""
from pathlib import Path
import numpy as np, wave
out=Path(__file__).resolve().parents[1]/'audio'
out.mkdir(exist_ok=True)
rng=np.random.default_rng(42)
hz=32000
def make(key,voice,n):
    t=np.arange(int(hz*(.41+.09*voice+.048*n)))/hz
    def env(rate): return np.exp(-rate*t)
    def tone(base,drop=0):return np.sin(6.283*(base*t+drop*(1-env(32))))
    def band(width):
        return np.convolve(rng.normal(size=len(t)),np.ones(width)/np.sqrt(width),'same')
    air=band(38+n*11)-band(97)
    rumble=band(161)
    pitch=[204,575,323,424,113][voice]*(1+.17*n)
    strike=tone(59+n*9,3)*env(13)+.6*rumble*env(10)+band(4)*env(78)
    wind=air*(t*31)*env(11+n*2)
    steel=sum(tone(pitch*f)*env(6+f*3)/f for f in [1,1.43,2.77,4.14,6.73])
    if key.startswith("spark"): sig=strike+steel*.63+band(2)*env(27)
    elif key.startswith("gore"):
        sig=strike+band(23)*env(19)
        for _ in range(13):
            v=np.maximum(0,t-rng.random()*.15)
            sig+=.37*np.sin(v*rng.uniform(870,3750)*(1-2*v))*np.exp(-59*v)
    elif key.startswith("miss") or key=="slash":sig=wind+.22*band(6)*t*23*env(14)
    elif key in ("smash","quake","debris","burst"):sig=strike+rumble*env(5)+band(9)*env(8)*(.35+.25*tone(17))
    elif key in ("click","ring","critical","link"):sig=steel*env(9)+.6*band(6)*env(89)
    elif voice==0:sig=wind*.85+.28*steel+strike*(.28+n*.21)
    elif voice==1:sig=wind*.9+steel*(.76 if n==1 else .27)+band(3)*env(45)
    elif voice==2:sig=band(8)*env(39)+tone(155+n*24,9)*env(22)+wind*.39+strike*.5
    else:sig=(steel+tone(pitch/2,4+n)*env(5)+.6*tone(pitch*.75,2)*env(5))*(1-env(66))+wind*.22
    sig=np.tanh(sig*.69)*np.minimum(1,t*2600)*np.minimum(1,(t[-1]-t)*38)
    with wave.open(str(out/(key+'.wav')),'wb') as w:
        w.setparams((1,2,hz,0,'NONE',''))
        w.writeframes((sig*23500).astype('<i2').tobytes())
for v in range(4):
    for n in range(5):make('skill%d%d'%(v,n),v,n)
for name in ['gore','miss','spark']:
    for n in range(3):make(name+str(n),1,n)
for n,name in enumerate(['click','slash','ring','critical','burst','quake','smash','debris','link']):make(name,n%4,n%5)
