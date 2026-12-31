"""The sea at the beach: noise that swells and draws back, made here, not recorded. python3 art/sea.py OUT.wav"""
import sys,wave,numpy as np
R=32000;T=16;n=R*T;g=np.random.default_rng(7)
def band(lo,hi,tilt):
    f=np.fft.rfftfreq(n,1/R);a=np.where((f>lo)&(f<hi),1/np.maximum(f,40)**tilt,0);x=np.fft.irfft(a*np.exp(2j*np.pi*g.random(len(f))),n);return x/np.abs(x).max()
t=np.arange(n)/n;o=band(60,900,.9)*.35 # all of it closes on itself: made from whole turns of the loop
for at,long,loud in((.04,.20,1.),(.33,.22,.75),(.66,.19,.9)):
    u=((t-at)%1)/long;e=np.where(u<1,np.where(u<.35,(u/.35)**2,np.cos((np.clip(u,.35,1)-.35)/.65*np.pi/2)**2),0);k=np.clip(u/.35,0,1);o=o+loud*e*(band(150,2200,.7)*(1-.5*k)+band(1500,7000,.35)*.45*k)
o=o/np.abs(o).max()*.7
w=wave.open(sys.argv[1],'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((o*32767).astype('<i2').tobytes());w.close()
