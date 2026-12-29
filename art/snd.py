# Synthesised stadium sound: no recordings used.
import numpy as np,wave
from scipy.signal import butter,sosfilt
R=22050;r=np.random.default_rng(7);G='/home/user/Bola27/game/assets/sound/';import os;os.makedirs(G,exist_ok=True)
bp=lambda x,a,b,o=2:sosfilt(butter(o,[a,b],'band',fs=R,output='sos'),x)
def save(n,x,p=.8):x=x/np.abs(x).max()*p;w=wave.open(G+n+'.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32767).astype('<i2').tobytes())
def voices(T,n,lo,hi,exc=0.): # many glottal-ish voices through vowel resonances
    t=np.arange(int(T*R))/R;o=np.zeros(len(t))
    for _ in range(n):
        f=r.uniform(lo,hi);a=r.uniform(0,T);d=r.uniform(.5,1.8);env=np.exp(-((t-a)/d)**2)+np.exp(-((t-a-T)/d)**2)+np.exp(-((t-a+T)/d)**2);ph=2*np.pi*np.cumsum(f*(1+.03*np.sin(2*np.pi*r.uniform(3,6)*t+r.uniform(0,6))+exc*env))/R;s=sum(np.sin(k*ph)/k for k in range(1,7));o+=s*env*r.uniform(.3,1)
    return bp(o,500,1000)+.6*bp(o,1000,2600)+.3*bp(o,150,500)
T=12;n=int((T+1)*R);b=r.normal(size=n);b=bp(b,250,900)*1.+bp(b,900,2400)*.5;f=np.linspace(0,1,R);b[:R]=b[:R]*np.sqrt(f)+b[T*R:]*np.sqrt(1-f);b=b[:T*R];v=voices(T,170,130,330);t=np.arange(T*R)/R
clap=np.zeros(T*R)
for k in range(24):
    for _ in range(40):i=int((k*.5+r.normal(0,.03))*R)%(T*R-600);clap[i:i+600]+=r.normal(size=600)*np.exp(-np.arange(600)/90)*r.uniform(.2,1)
clap=bp(clap,900,3500);m=lambda x:x/x.std();save('crowd',m(b)*.8+m(v)*(.8+.35*np.sin(2*np.pi*t/T*2))+m(clap)*.22,.55)
# roar: shape and spectrum follow a real goal reaction (archive.org Flickr-4785467828): about -4 dB after 8 s, strongest 500 Hz to 2 kHz
T=14;t=np.arange(T*R)/R;db=-.5*t-.28*np.maximum(t-8,0)**1.5;e=np.minimum(t/.18,1)*10**(db/20)*np.clip((T-t)/2.5,0,1);x=r.normal(size=T*R);save('goal',(m(bp(x,450,1100))+.85*m(bp(x,1000,2300))+.22*m(bp(x,2300,4500))+1.2*m(voices(T,420,240,560,.05)))*e,.95)
t=np.arange(int(.22*R))/R;k=np.sin(2*np.pi*(95*t+22*(1-np.exp(-t*40))/1.))*np.exp(-t*26)+.5*bp(r.normal(size=len(t)),500,3000)*np.exp(-t*110);save('kick',k,.95)
t=np.arange(int(.12*R))/R;save('touch',np.sin(2*np.pi*150*t)*np.exp(-t*60)+.3*bp(r.normal(size=len(t)),700,2500)*np.exp(-t*140),.5)
