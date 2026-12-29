# Match sounds cut from real recordings. Crowd: "Free Crowd Cheering Sounds" by Gregor Quendel (CC BY 4.0).
# Ball and whistle: BigSoundBank by Joseph Sardin, no. 1044, 1045, 1017 (CC0). Usage: snd.py <folder with q/ and b/> <output folder>
import sys,glob,subprocess,numpy as np
S,O=sys.argv[1:3];n=44100
def rd(f,ch=2): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac',str(ch),'-ar',str(n),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').reshape(-1,ch).astype(float)
def wr(name,x,q=4): subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac',str(x.shape[1]),'-ar',str(n),'-i','-','-c:a','libvorbis','-q:a',str(q),f'{O}/{name}.ogg'],input=np.clip(x,-.97,.97).astype('<f4').tobytes(),check=True);print(name,round(len(x)/n,2),'s rms %.3f peak %.2f'%(x.std(),abs(x).max()))
def band(x,lo,hi):
    F=np.fft.rfft(x,axis=0);f=np.fft.rfftfreq(len(x),1/n);return np.fft.irfft(F*(1/(1+(lo/np.maximum(f,1))**6)/(1+(f/hi)**6))[:,None],len(x),axis=0)
def env(x,a,b): t=np.arange(len(x))/n;T=len(x)/n;return x*(np.clip(t/max(a,1e-3),0,1)*np.clip((T-t)/b,0,1)**1.5)[:,None]
def level(x,r): return x*r/x.std()
C=lambda k:rd(glob.glob(f'{S}/q/*/* - {k} - *.mp3')[0])
def even(x,w=2.0): # keeps the murmur steady, so no single shout repeats in the loop
    k=int(w*n);e=np.sqrt(np.convolve((x**2).mean(1),np.ones(k)/k,'same')[::200]);return x/np.interp(np.arange(len(x)),np.arange(len(e))*200,np.maximum(e,e.max()*.05))[:,None]
bed=even(C('10')[3*n:32*n])*.07+even(C('09')[4*n:33*n])*.025;bed=bed[n:28*n];f=3*n;w=np.linspace(0,1,f)[:,None];loop=bed[f:].copy();loop[-f:]=loop[-f:]*np.sqrt(1-w)+bed[:f]*np.sqrt(w);wr('crowd',band(loop,90,6500))
def burst(k,r,T,lo=100,hi=7000,a=.05,b=3): x=C(k);e=abs(x).max(1);i=max(int(np.argmax(e>.12*e.max()))-n//20,0);wr(NAME,env(level(band(x[i:i+int(T*n)],lo,hi),r),a,b))
NAME='roar';burst('03',.20,10,b=5)
NAME='ooh';burst('06',.13,4,hi=3000,a=.1,b=2.5)
NAME='clap';burst('05',.09,4,a=.4,b=2.5)
def hit(name,f,t,T,hi,b,pk): x=rd(f'{S}/b/{f}.ogg',1);i=int(t*n);y=x[i-n//5:i+n//2];j=i-n//5+int(np.argmax(abs(y)>.2*abs(y).max()));y=env(band(x[j-150:j+int(T*n)],60,hi),.002,b);wr(name,y*pk/abs(y).max(),5)
hit('kick','1044',5.21,.40,6000,.34,.85);hit('pass','1045',3.11,.26,5000,.22,.8);hit('touch','1045',5.94,.16,2500,.14,.7);hit('whistle','1017',2.27,.75,7500,.12,.6)
