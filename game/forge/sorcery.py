"""Onset, discharge and impact stems triggered by authoritative spell events."""
import wave,numpy as np
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'audio'
sr=44100
rng=np.random.default_rng(814)
def sound(name,duration):
    n=int(duration*sr)
    t=np.arange(n)/sr
    u=t/duration
    def noise(b):
        return np.convolve(rng.normal(size=n),np.hanning(b)/np.sqrt(b*.37),'same')
    def glide(low,high,decay=18):
        return np.sin(2*np.pi*(t*high+(low-high)*(1-np.exp(-decay*t))/decay))
    def env(d):return np.exp(-t*d)
    def chord(a,b):
        return sum(glide(a*i,b*i,9)*env(2*i)/i for i in [1,1.496,2.01,2.99])
    def crack():
        return noise(7)*env(66)+noise(42)*env(19)+glide(196,49)*env(14)
    def boom():
        bg=noise(335)+noise(614)*.69
        for offset in [0,.16,.41,.76,1.08]:
            delay=np.maximum(t-offset,0.)
            bg+=noise(173)*np.sin(delay*37)*np.exp(-delay*4)
        return bg*env(1.7)+glide(129,43)*env(4)
    if name=='cast': y=glide(1180,121)*env(13)+.6*chord(514,264)+noise(22)*env(14)
    if name=='lance': y=crack()+.71*boom()+chord(1298,85)*env(3)+noise(14)*env(8)
    if name=='arc_hit': y=crack()*.75+chord(1547,1272)*env(8)
    if name=='blink': y=noise(41)*(np.sin(u*11)**2)*env(5)+chord(122,690)*env(2)+np.roll(glide(908,177)*env(9),4356)
    if name=='well': y=chord(327,73)*(.7+.24*np.sin(21*t))+noise(136)*env(2.4)
    if name=='collapse': y=crack()+.85*boom()+glide(951,56)*env(6)
    if name=='fork': y=noise(7)*env(29)+noise(16)*env(12)+.41*boom()+.2*noise(4)*np.sin(72*t)*env(15)
    if name=='thunder': y=crack()+boom()*1.25+noise(44)*env(5)
    if name.startswith('skill'):
        v=int(name[-1])
        y=(glide(180+27*v,760+100*v,4)*.36+noise(67)*.54+.34*glide(87,270))*np.sin(np.pi*u)**1.3
    if not name.startswith('skill'):
        for delay,gain in [(.047,.16),(.108,.11),(.171,.09)]:
            j=int(delay*sr)
            y[j:]+=y[:-j].copy()*gain
    y=np.tanh(y*.73)*np.minimum(1,t*900)*np.minimum(1,(duration-t)*19)
    with wave.open(str(out/(name+'.wav')),'wb') as w:
        w.setparams((1,2,sr,0,'NONE',''))
        w.writeframes((y*24500).astype('<i2').tobytes())
for tag,duration in {'skill30':.131,'skill31':.293,'skill32':.108,'skill33':.25,'skill34':.33,'cast':.46,'arc_hit':.32,'blink':.72,'well':1.51,'lance':.92,'fork':.66,'thunder':2.65,'collapse':1.42}.items():sound(tag,duration)
