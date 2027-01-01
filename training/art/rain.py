import numpy as np,sys,wave
r=np.random.default_rng(4);sr=44100;n=sr*9
def band(lo,hi,tilt=0.):
    f=np.fft.rfftfreq(n,1/sr);a=np.where((f>lo)&(f<hi),1.,0.)*np.maximum(f,20.)**tilt;return np.fft.irfft(a*np.exp(1j*r.uniform(0,2*np.pi,len(f))),n)
def u(x):return x/np.abs(x).std()
out=[]
for c in 2*[0]:
    x=u(band(350,9000,-.35))*.16+u(band(60,500,-.5))*.05
    for _ in range(700): # single drops on the floor and the roofs
        at=r.integers(0,n);l=int(sr*r.uniform(.004,.018));f=r.uniform(900,4200);t=np.arange(l)/sr;d=np.sin(2*np.pi*f*t*(1+6*t))*np.exp(-t*r.uniform(250,600))*r.uniform(.03,.22);x[(at+np.arange(l))%n]+=d
    out.append(x)
x=np.stack(out,1);x=x/np.abs(x).max()*.8
w=wave.open(sys.argv[1],'wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32767).astype('<i2').tobytes())
