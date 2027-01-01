# The voices of the studio, the press room and the scenes: spoken by the open voices of Kokoro-82M (Apache-2.0), nobody's recording. python say.py <folder with m.onnx and vo/> <work> <assets/say> <part> <of>    python say.py pack <work> <assets/say>
# say.json: every line as it is written, and for every spoken one how wide the mouth is open, fifteen times a second.
import sys,os,re,json,hashlib,subprocess,wave
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));from lines import L,NUM
VOICE=dict(H=('bf_emma',1.04,1.),A=('am_onyx',1.08,1.),B=('bm_george',1.03,1.),R=('af_sarah',1.07,1.),Y=('am_puck',1.05,1.),C=('am_fenrir',1.05,.97),S=('bm_lewis',1.02,1.),D=('am_michael',1.02,.97),G=('af_bella',1.10,1.),M=('bm_daniel',1.05,1.),P=('am_eric',1.06,1.))
CLUBS="BACKSTAIRS,BLACK TARMAC,BRIDGE END,BUS STOP BOYS,CAGE MASTERS,CHALK LINE,COPPER LANE,CORNER SHOP,DUST ROAD,EMPTY LOT,FLOODLIGHT,GLASS WORKS,GOLDEN HOUR,HARBOUR LIGHTS,IRON CURB,LAST BUS HOME,LOW BRIDGE,MARKET LANE,NIGHT SHIFT,NORTH GATE,OLD QUARRY,PAPER MILL,RAILSIDE,RED CLAY,RIVER BEND,ROOFTOP KINGS,SALT YARD,SIDE STREET,SIXTH STREET,STONE STEPS,THE FOUNDRY,THE ORCHARD,TIN ROOF,TRAM STOP,WATER TOWER".split(',')
TIERS="BACKYARD LEAGUE,STREET LEAGUE,DISTRICT LEAGUE,CITY LEAGUE,NATIONAL LEAGUE,CROWN LEAGUE".split(',')
cap=lambda t:' '.join(w.capitalize() for w in t.split(' '))
name=lambda who,t:who.lower()+hashlib.md5(t.encode()).hexdigest()[:9]
def split(v):return [(p.strip()[0],p.strip()[3:]) for p in v.split(' | ')]
def every():
    o={}
    for k,vs in L.items():
        for v in vs:
            for who,t in split(v):
                all_=[t]
                for tok,words in(('{club}',map(cap,CLUBS)),('{tier}',map(cap,TIERS)),('{n}',NUM[1:5])):
                    if tok in t:all_=[x.replace(tok,w) for x in all_ for w in words]
                for x in all_:x=re.sub(r'(^|[.!?] )([a-z])',lambda m:m[1]+m[2].upper(),x).replace('ne matches','ne match');o[name(who,x)]=(who,x)
    return o
if sys.argv[1]=='pack':
    W,OUT=sys.argv[2:4];env={}
    for n in every():env[n]=open(f'{W}/{n}.env').read()
    json.dump({'lines':{k:[split(v) for v in vs] for k,vs in L.items()},'mouth':env},open(OUT+'/say.json','w'),separators=(',',':'),ensure_ascii=False);print(len(env),'spoken',sum(len(v) for v in env.values())/15/60,'minutes');sys.exit()
import onnxruntime as ort
from kokoro_onnx.tokenizer import Tokenizer
D,W,OUT=sys.argv[1:4];part,of=int(sys.argv[4]),int(sys.argv[5]);R=24000;tk=Tokenizer();q=ort.SessionOptions();q.intra_op_num_threads=1;net=ort.InferenceSession(D+'/m.onnx',q);os.makedirs(W,exist_ok=True);os.makedirs(OUT,exist_ok=True)
for i,(n,(who,t)) in enumerate(sorted(every().items())):
    if i%of!=part or os.path.exists(f'{OUT}/{n}.ogg') and os.path.exists(f'{W}/{n}.env'):continue
    v,speed,pitch=VOICE[who];ids=tk.tokenize(tk.phonemize(t,'en-gb' if v[0]=='b' else 'en-us'))[:500];st=np.fromfile(f'{D}/vo/{v}.bin',np.float32).reshape(-1,1,256)[len(ids)];x=net.run(None,{'input_ids':np.array([[0,*ids,0]],np.int64),'style':st,'speed':np.array([speed],np.float32)})[0].ravel()
    if pitch!=1:x=np.interp(np.arange(0,len(x)-1,pitch),np.arange(len(x)),x)
    a=np.abs(x)>.012;f=np.nonzero(a)[0];x=x[max(f[0]-600,0):f[-1]+2400];x=x/np.abs(x).max()*.89;h=R//15;e=np.array([np.sqrt((x[j:j+h]**2).mean()) for j in range(0,len(x),h)]);e=np.clip(e/np.percentile(e,92)*9,0,9).round().astype(int);open(f'{W}/{n}.env','w').write(''.join(map(str,e)))
    w=wave.open(f'{W}/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32000).astype('<i2').tobytes());w.close();subprocess.run(['ffmpeg','-loglevel','error','-y','-i',f'{W}/{n}.wav','-c:a','libvorbis','-q:a','1',f'{OUT}/{n}.ogg'],check=True);os.remove(f'{W}/{n}.wav')
print('done',part)
