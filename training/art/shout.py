# From a spoken word to a shouted one. The open voices of Kokoro-82M only speak; somebody who shouts has a higher voice that arches, longer vowels, more of the upper sounds and hardly any difference between loud and quiet. WORLD takes the voice apart, and it is put together that way again.
import numpy as np,pyworld as pw,onnxruntime as ort
from kokoro_onnx.tokenizer import Tokenizer
R=24000
class Voice:
    def __init__(s,d,threads=1):q=ort.SessionOptions();q.intra_op_num_threads=threads;s.d=d;s.tk=Tokenizer();s.net=ort.InferenceSession(d+'/m.onnx',q);s.st={}
    def say(s,t,v,speed=1.,lang=None):
        if v not in s.st:s.st[v]=np.fromfile(f'{s.d}/vo/{v}.bin',np.float32).reshape(-1,1,256)
        ids=s.tk.tokenize(s.tk.phonemize(t,lang or {'b':'en-gb','e':'es','p':'pt-br','i':'it','f':'fr-fr'}.get(v[0],'en-us')))[:500];x=s.net.run(None,{'input_ids':np.array([[0,*ids,0]],np.int64),'style':s.st[v][len(ids)],'speed':np.array([speed],np.float32)})[0].ravel()
        f=np.nonzero(np.abs(x)>.012)[0];return x[max(f[0]-400,0):f[-1]+1200].astype(float)
def band(x,lo,hi):n=1<<int(np.ceil(np.log2(len(x))));F=np.fft.rfft(x,n);f=np.fft.rfftfreq(n,1/R);return np.fft.irfft(F/(1+(lo/np.maximum(f,1))**4)/(1+(f/hi)**4),n)[:len(x)]
# high: how much higher the voice goes. hold: the vowels that much longer, the last one most. open_: how far the mouth is open.
def shout(x,high=1.45,hold=1.25,open_=1.05,tail=1.6,top=340.):
    f0,t=pw.harvest(x,R,f0_floor=60,f0_ceil=420);f0=pw.stonemask(x,f0,t,R);sp=pw.cheaptrick(x,f0,t,R);ap=pw.d4c(x,f0,t,R);n=len(f0);voiced=f0>0
    # longer where it sounds, and the last sound the longest
    e=sp.sum(1);loud=e>e.max()*.06;k=np.ones(n);k[voiced&loud]=hold;last=np.nonzero(voiced&loud)[0]
    if len(last):
        j=last[-1];i=j
        while i>0 and voiced[i-1] and loud[i-1] and j-i<50:i-=1
        k[i:j+1]=hold*(1+(tail-1)*np.sin(np.linspace(0,np.pi,j+1-i))**.6)
    k=np.convolve(np.pad(k,4,'edge'),np.ones(9)/9,'valid');at=np.cumsum(k);m=int(at[-1]);src=np.interp(np.arange(m),at,np.arange(n));a=src.astype(int).clip(0,n-1);b=(a+1).clip(0,n-1);w=(src-a)[:,None]
    sp=np.exp(np.log(sp[a])*(1-w)+np.log(sp[b])*w);ap=ap[a];f=np.where(voiced[a],f0[a],0)
    v=f>0
    if v.any():
        mid=np.exp(np.mean(np.log(f[v])));u=np.arange(m)/m;arch=.90+.20*np.sin(np.pi*np.clip(u*1.15,0,1))**.8;g=mid*high*(np.maximum(f,1)/mid)**1.25*arch;g=np.where(g>top,top+(g-top)*.25,g);f=np.where(v,g*(1+.006*np.sin(np.arange(m)*.18)),0)
    q=np.fft.rfftfreq((sp.shape[1]-1)*2,1/R);lift=(np.clip(q,250,3600)/700)**1.05;lift/=(1+(250/np.maximum(q,1))**4)**.5;sp=sp*lift[None]**2
    if open_!=1:sp=np.stack([np.interp(q/open_,q,r) for r in sp])
    y=pw.synthesize(f.astype(float),np.ascontiguousarray(sp),np.ascontiguousarray(ap*(1-.12)),R);y/=np.abs(y).max()+1e-9
    c=np.sqrt(np.convolve(y**2,np.ones(480)/480,'same'));y=y/np.maximum(c,.06)**.55;y=np.tanh(y/np.abs(y).max()*2.0);y=band(y,220,7500);f=np.nonzero(np.abs(y)>.03)[0];y=y[max(f[0]-240,0):f[-1]+600];z=np.minimum(np.arange(len(y))/120,1)*np.minimum(np.arange(len(y))[::-1]/900,1);return y*z/np.abs(y).max()*.9
# a yard, or a court with boards round it, gives some of it back
def yard(x,much=1.,g=np.random.default_rng(3)):
    y=np.zeros(len(x)+int(.35*R));y[:len(x)]+=x
    for d,v in((.019,.20),(.031,.16),(.047,.13),(.071,.10),(.103,.07),(.149,.05),(.21,.03)):z=int(d*R*g.uniform(.9,1.1));y[z:z+len(x)]+=band(x,300,3200)*v*much
    return y
