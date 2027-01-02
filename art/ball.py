# What is heard of the ball and the men in a match, cut from recordings of BigSoundBank by Joseph Sardin (all CC0): 1044 Kicked ball, 1045 Bouncing ball, 1825 and 1826 Ball against a wall,
# 2360 Metal gate, 3417 Creaking rope net, 1104 Rubbing a synthetic coat, 0806, 0444 and 2463 Punch. The ring of the posts is computed. Usage: ball.py <folder with NNNN.mp3> <output folder>
import sys,subprocess,wave,numpy as np
S,O=sys.argv[1:3];n=44100;rng=np.random.default_rng(7);_c={}
def rd(f):
    if f not in _c: _c[f]=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{S}/{f}.mp3','-ac','1','-ar',str(n),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float)
    return _c[f]
def band(x,lo,hi): F=np.fft.rfft(np.r_[x,np.zeros(4096)]);f=np.fft.rfftfreq(len(x)+4096,1/n);return np.fft.irfft(F/(1+(lo/np.maximum(f,1))**6)/(1+(f/hi)**6))[:len(x)]
def faster(x,k): return np.interp(np.arange(0,len(x)-1,k),np.arange(len(x)),x)
def hit(f,t,T,lo,hi,fall,k=1.0): # from where the blow begins, dying away
    x=rd(f);i=max(int(t*n)-2200,0);y=np.r_[x[i:i+int(n*(T*k+.4))],np.zeros(n//2)];j=int(np.argmax(abs(y[:9000])>.25*abs(y[:9000]).max()));y=faster(y[max(j-90,0):],k)[:int(T*n)];y=band(y,lo,hi);s=np.arange(len(y))/n
    y=y*np.minimum(s/.0015,1)*np.exp(-np.maximum(s-.02,0)/fall)*np.minimum((T-s)/.02,1);return y/abs(y).max()
def add(*p): L=max(len(x) for x,_ in p);o=np.zeros(L); [o.__setitem__(slice(0,len(x)),o[:len(x)]+x*g) for x,g in p];return o
def wr(name,x,pk):
    x=x/abs(x).max()*pk
    with wave.open(f'{O}/{name}.wav','wb') as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(n);w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes())
    F=abs(np.fft.rfft(x))**2;fr=np.fft.rfftfreq(len(x),1/n);print('%-8s %.2f s  peak %.2f rms %.3f  middle of its sound %4d Hz'%(name,len(x)/n,pk,x.std(),(F*fr).sum()/F.sum()))
# the boot on the ball: a leather tap in the dribble, a thump with a slap on it when he strikes
for i,(t,k) in enumerate([(3.95,1.25),(1.09,1.12),(6.79,1.2),(3.11,1.35)]): wr(f'touch{i}',add((hit('1045',t,.13,110,2600,.03,k),1),(hit('0806',[.10,1.14,2.20,3.24][i],.05,900,5200,.009),.28)),.55)
for i,t in enumerate([.31,2.41,7.96,10.70]): wr(f'boot{i}',add((hit('1044',t,.34,55,5200,.075,[1.0,1.06,.95,1.0][i]),1),(hit('0806',[4.43,1.14,5.60,3.24][i],.07,700,7500,.014),.42)),.92)
for i,t in enumerate([.17,3.11,5.94]): wr(f'bounce{i}',hit('1045',t,.22,80,3600,.05),.7)
# boards: the ball, and the panel that answers and rattles
for i in range(3): wr(f'board{i}',add((hit('1825',.06,.30,60,4200,.07,[1.0,.92,1.08][i]),1),(hit('1826',.01,.16,120,6000,.03,[1,1.1,.9][i]),.5),(hit('2360',.28,.42,300,4200,.11,[1.2,1.35,1.1][i]),.20)),.9)
# the iron: a hollow post rings on its own tones, high ones die first
for i,b in enumerate([176.,158.]):
    s=np.arange(int(1.1*n))/n;r=sum(a*np.exp(-s/d)*np.sin(2*np.pi*b*m*s+rng.uniform(0,6.28)) for m,a,d in [(1,.5,.30),(2.76,1,.34),(5.40,.75,.26),(8.93,.5,.17),(13.34,.3,.10),(18.6,.16,.06)])
    wr(f'iron{i}',add((r*np.minimum(s/.001,1),.42),(hit('1826',.01,.16,150,7000,.03),.9)),.9)
# the net: cords running over each other, a rush that comes quickly and dies slowly
def rush(src,t,T,lo,hi,up,down,k=1.0): x=rd(src);i=int(t*n);y=band(faster(x[i:i+int(n*T*k)+9],k)[:int(T*n)],lo,hi);e=np.sqrt(np.convolve(y**2,np.ones(900)/900,'same'));y=y/np.maximum(e,e.max()*.12);s=np.arange(len(y))/n;y*=np.minimum(s/up,1)*np.exp(-np.maximum(s-up,0)/down)*np.minimum((T-s)/.05,1);return y/abs(y).max()
for i,(a,b,c) in enumerate([(1.4,.36,3.9),(4.0,3.52,8.6),(3.4,5.88,1.9)]): wr(f'cords{i}',add((rush('1104',b,.55,500,6500,.012,.13,.8),1),(rush('3417',a,.55,300,5200,.02,.17,1.2),.8),(hit('1045',5.94,.16,70,900,.045),.55)),.8)
# sliding over the ground; into the gloves; a body in the way
for i,t in enumerate([3.50,5.84]): wr(f'slide{i}',rush('1104',t,.62,250,4200,.05,.24,.55),.55)
for i,(f,t) in enumerate([('0444',3.24),('0444',5.31),('2463',.10)]): wr(f'glove{i}',add((hit(f,t,.12,180,4200,.022),1),(hit('1045',3.11,.14,80,1500,.035),.6)),.8)
for i,t in enumerate([1.14,3.24]): wr(f'body{i}',hit('0806',t,.16,70,1500,.04,.8),.7)
