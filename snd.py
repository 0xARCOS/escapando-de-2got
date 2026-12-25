# Genera los sonidos sintéticos del juego (sin grabaciones).
import numpy as np, wave, os
from scipy.signal import butter, sosfilt
S=32000; rng=np.random.default_rng(5); os.makedirs('assets/snd',exist_ok=True)
def noise(d): return rng.uniform(-1,1,int(S*d))
def env(n,a=.004): t=np.arange(n)/S; d=n/S; return np.minimum(1,t/a)*np.exp(-6.5*np.maximum(0,t-a)/max(.01,d-a))
def bp(x,f,q=2,kind='bandpass'):
    if kind=='bandpass': w=[f*(1-.5/q)if q>.55 else f*.3,min(S*.49,f*(1+.5/q))]
    else: w=f
    return sosfilt(butter(2,w,kind,fs=S,output='sos'),x)
def hiss(d,v,kind,f,q=2,a=.004): x=bp(noise(d),f,q,kind); x=x/(abs(x).max()+1e-9); return x*env(len(x),a)*v
def tone(d,v,f0,f1,shape='sin',a=.004):
    n=int(S*d); f=f0*(f1/f0)**(np.arange(n)/n); p=2*np.pi*np.cumsum(f)/S
    w={'sin':np.sin(p),'saw':2*((p/2/np.pi)%1)-1,'sq':np.sign(np.sin(p)),'tri':2*abs(2*((p/2/np.pi)%1)-1)-1}[shape]; return w*env(n,a)*v
def mix(*parts):
    n=max(int(S*t)+len(x) for t,x in parts); o=np.zeros(n)
    for t,x in parts: i=int(S*t); o[i:i+len(x)]+=x
    return o
def save(name,x,peak=.9,loop=False):
    if loop: # fundido circular
        k=int(S*.5); f=np.linspace(0,1,k); x=np.concatenate([x[-k:]*np.sqrt(1-f)+x[:k]*np.sqrt(f),x[k:-k]])
    x=x/abs(x).max()*peak; w=wave.open(f'assets/snd/{name}.wav','wb'); w.setparams((1,2,S,0,'NONE','')); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
save('on',mix((0,hiss(.03,.7,'highpass',2500)),(.05,hiss(.04,.5,'bandpass',1100))),.5)
save('off',hiss(.05,1,'bandpass',1100),.4)
save('empty',mix(*[(i*.09,hiss(.03,1,'highpass',2400)) for i in range(4)]),.4)
for i in range(3): save(f'step{i}',mix((0,tone(.13,1,85+i*9,42)),(0,hiss(.1,.4,'bandpass',500+i*140,1))),.32)
save('bump',mix((0,tone(.2,1,110,48)),(0,hiss(.08,.4,'lowpass',800))),.55)
save('fuse',mix((0,hiss(.06,.9,'highpass',2000)),(.05,tone(.6,.4,330,325,'tri')),(.17,tone(1,.35,494,488,'tri'))),.6)
save('note',mix((0,hiss(.18,.7,'bandpass',3200,1,.05)),(.2,hiss(.22,.5,'bandpass',2600,1,.08))),.4)
save('wake',mix(*[(0,tone(3,.16,f*2,f*1.84,'saw',.02)) for f in(92,98,131,139,185,196)],(0,hiss(2.2,.5,'bandpass',900,.8,.6)),(0,tone(1.8,1,70,27))),.95)
save('warn',mix(*[(i*.17+rng.random()*.05,hiss(.06,.25+i*.09,'bandpass',2800,3)) for i in range(9)]),.6)
save('surge',mix((0,hiss(.14,.9,'highpass',1200)),(.05,hiss(1.6,.7,'lowpass',500)),(0,tone(1.3,.6,60,32))),.8)
save('sensor',mix((0,hiss(.03,.9,'highpass',2600)),(.02,tone(1.2,.4,120,118,'sq')),(.04,hiss(.5,.3,'bandpass',1500))),.55)
save('door',mix((0,hiss(1.3,.6,'bandpass',320,1,.25)),(1.1,tone(.6,1,80,33))),.8)
save('ding',mix((0,tone(2,.7,880,878)),(0,tone(1.4,.3,2217,2210))),.5)
save('slam',mix((0,tone(.8,1,95,28)),(0,hiss(.6,.8,'lowpass',1500))),.97)
save('heart',mix((0,tone(.18,1,62,38)),(.2,tone(.2,.7,54,34))),.8)
t=np.arange(S*12)/S; d=bp(noise(12),110,2,'lowpass'); d/=abs(d).max()
save('drone',d*.8+sum(v*bp(2*((t*f)%1)-1,160,1,'lowpass') for f,v in((41.25,.4),(43.5,.3),(61.75,.15))),.55,True)
save('hum',bp(np.sign(np.sin(2*np.pi*100*t[:S*3])),900,2)*(.7+.3*np.sin(2*np.pi*5*t[:S*3])),.5,True)
# Huesos: chasquidos de la grabación generada + arrastre sintético
def rd(n):
    w=wave.open(f'assets/snd/{n}.wav'); return np.frombuffer(w.readframes(1<<30),'<i2')/32768
import sys
if '--hf' in sys.argv:
    b=rd('bones'); cl=[b[int(S*a):int(S*(a+.13))] for a in(0,2.58,3.86)]; cl=[c/abs(c).max() for c in cl]
    save('bones',mix((0,cl[0]*.9),(.07,cl[1]*.6),(.16,cl[2]*.8),(.3,cl[1]*.35),(.05,hiss(.45,.35,'bandpass',420,2,.1)),(.12,tone(.2,.5,75,38)),*[(rng.random()*.3,hiss(.03,.4,'bandpass',1500+rng.random()*1800,6)) for _ in range(5)]),.9)
    save('breath',rd('breath')[int(S*1.5):],.85,True)
