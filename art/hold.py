# The goal shouts of the commentator: the recording starts as high as a real one and falls at once; real ones hold it (docs/voice/PLAN.md). Here the fall is made smaller. Needs pyworld.
# Usage: hold.py <folder with 4-mark-goals.mp3> <output folder>
import sys,subprocess,wave,numpy as np,pyworld as pw
D,O=sys.argv[1:3]
def rd(f,sr=44100): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{f}','-ac','1','-ar',str(sr),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float),sr
x,sr=rd('4-mark-goals.mp3')
L=[('GOOOOOOAL',.1,1.75),('GOOOAL Oh YES',2.25,5.1),('Its IN',5.42,6.75),('SCORED',6.9,8.5),('done it',8.62,10.6),('YES THERE',10.75,12.9),('what a GOAL',13.02,15.4),('IN superb',15.56,18.48)]
A=[];B=[];gap=np.zeros(int(.9*sr))
for n,a,b in L:
    s=x[int(a*sr):int(b*sr)].copy();k=int(.008*sr);s[:k]*=np.linspace(0,1,k);s[-k*4:]*=np.linspace(1,0,k*4)
    f,t=pw.harvest(s,sr,f0_floor=80,f0_ceil=560,frame_period=5);f=pw.stonemask(s,f,t,sr);sp=pw.cheaptrick(s,f,t,sr);ap=pw.d4c(s,f,t,sr)
    v=f>0;top=min(np.percentile(f[v],92),415);g=f.copy();g[v]=top*(f[v]/top)**.32 # the fall becomes a third of what it was, his own small movements stay
    g[v]=np.minimum(g[v],430);last=np.flatnonzero(v)[-1];
    y=pw.synthesize(g,sp,ap,sr,5.0)[:len(s)];y=np.r_[y,np.zeros(len(s)-len(y))]
    # the loudness holds a little longer too
    e=np.sqrt(np.convolve(y**2,np.ones(2205)/2205,'same'))+1e-5;m=np.percentile(e,90);y=y*np.clip((m/e)**.3,.9,1.7)*(e>m*.02)
    q=pw.stonemask(y,*pw.harvest(y,sr,f0_floor=80,f0_ceil=560,frame_period=5),sr);u=q[q>0];w=f[v];print('%-14s was mean %d sd %d | now mean %d sd %d'%(n,w.mean(),w.std(),u.mean(),u.std()))
    A+=[s,gap];B+=[y,gap]
for nm,P in(('goals-A-as-recorded',A),('goals-B-held',B)):
    z=np.concatenate(P);z=z/abs(z).max()*.9
    with wave.open(f'{O}/{nm}.wav','wb') as w_: w_.setnchannels(1);w_.setsampwidth(2);w_.setframerate(sr);w_.writeframes((z*32767).astype('<i2').tobytes())
