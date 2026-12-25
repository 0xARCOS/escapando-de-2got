# Sonidos de las misiones y la persecución. Usa las herramientas de snd.py.
src=open('snd.py').read(); exec(src[:src.index("save('on'")])
save('locker',mix((0,tone(.35,.7,190,120,'sq')),(0,hiss(.2,.8,'bandpass',900,1)),(.22,tone(.4,.8,95,60)),(.22,hiss(.12,.7,'bandpass',1700,1))),.6)
save('valve',mix(*[(i*.27,tone(.3,.5,620+60*(i%3),900,'saw',.08)*.5) for i in range(7)],(0,hiss(2,.25,'bandpass',1900,3,.3))),.4)
save('steam',mix((0,hiss(1.4,1,'highpass',1800,2,.02)),(.9,tone(.4,.8,130,70)),(.9,hiss(.1,.6,'bandpass',800))),.6)
save('unlock',mix((0,hiss(.05,.9,'highpass',2200)),(.12,tone(.16,.8,240,160,'sq')),(.4,tone(.5,1,90,45)),(.4,hiss(.4,.5,'bandpass',500,1))),.7)
save('key',mix(*[(t,tone(.5,.4,f,f*.995,'tri')) for t,f in((0,2100),(.05,2650),(.12,2300),(.2,3100))],(0,hiss(.1,.3,'highpass',4000))),.5)
save('panel',mix((0,tone(.2,1,140,60)),(.02,hiss(.3,.9,'highpass',2500)),(.25,tone(2.2,.6,50,100,'saw',.6)),(.25,tone(2.2,.3,100,201,'saw',.6))),.8)
save('alarm',mix(*[(i*.42,tone(.4,.6,760,540,'sq',.01)+tone(.4,.4,1140,810,'saw',.01)) for i in range(6)]),.55)
beat=60/148; o=[]
for i in range(16):
    t=i*beat/2
    if i%4==0: o.append((t,tone(.3,1,95,38)))
    if i%4==3: o.append((t,tone(.22,.7,80,40)))
    if i%2: o.append((t,hiss(.06,.22,'highpass',3500)))
    o.append((t,tone(beat/2,.3,[61.7,61.7,65.4,61.7,58.3,61.7,73.4,65.4][i%8],60,'saw',.01)))
o.append((0,tone(16*beat/2,.12,370,392,'saw',1.2)*np.linspace(.3,1,int(S*16*beat/2))))
x=mix(*o); n=int(S*16*beat/2); y=x[:n].copy(); k=len(x)-n; y[:k]+=x[n:]; save('chase',y,.85)
