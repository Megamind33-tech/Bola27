# The voice of the films: python say.py <folder with m.onnx and vo/> <out> [voice] [speed]   One wav for every paragraph, and when every sentence begins.
import sys,os,re,json,wave
import numpy as np,onnxruntime as ort
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));from scripts import E
from kokoro_onnx.tokenizer import Tokenizer
D,O=sys.argv[1:3];V=sys.argv[3] if len(sys.argv)>3 else 'am_michael';SP=float(sys.argv[4]) if len(sys.argv)>4 else 1.
R=24000;tk=Tokenizer();net=ort.InferenceSession(D+'/m.onnx');os.makedirs(O,exist_ok=True);V0=np.fromfile(f'{D}/vo/{V}.bin',np.float32).reshape(-1,1,256);tot={}
def one(t):
    ids=tk.tokenize(tk.phonemize(t,'en-gb' if V[0]=='b' else 'en-us'))[:508];x=net.run(None,{'input_ids':np.array([[0,*ids,0]],np.int64),'style':V0[len(ids)],'speed':np.array([SP],np.float32)})[0].ravel()
    f=np.nonzero(np.abs(x)>.012)[0];return x[max(f[0]-300,0):f[-1]+1200]
def groups(t): # short sentences together, so that they are said in one breath and not like a list
    out=[]
    for s in re.split(r'(?<=[.!?]) ',t):
        if out and len(out[-1])+len(s)<170:out[-1]+=' '+s
        else:out.append(s)
    return out
for e in E:
    for i,(t,_,_) in enumerate(e['lines']):
        n=f"{O}/{e['n']}_{i:02d}"
        if os.path.exists(n+'.json') and json.load(open(n+'.json'))['text']==t:continue
        xs=[];at=[];k=0
        for g in groups(t):
            x=one(g);at.append([round(k/R,3),round((k+len(x))/R,3),g]);xs+=[x,np.zeros(int(R*.28),np.float32)];k+=len(x)+int(R*.28)
        x=np.concatenate(xs[:-1]);x=x/np.abs(x).max()*.9
        w=wave.open(n+'.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32000).astype('<i2').tobytes());w.close();json.dump({'text':t,'at':at,'long':len(x)/R},open(n+'.json','w'))
    tot[e['n']]=sum(json.load(open(f"{O}/{e['n']}_{i:02d}.json"))['long'] for i in range(len(e['lines'])));print(e['n'],round(tot[e['n']]),'s',flush=True)
