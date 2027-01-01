# Cuts the devlog films: python make.py <work folder> <episode> [first line] [last line]
# The work folder holds voice/ (say.py), pic/, clips.json (name -> film) and the films. Gives out/bola27-devlog-N.mp4 (1920x1080, 30 a second), .srt and .txt
import sys,os,re,json,subprocess as sp,concurrent.futures as cf
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
H0=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H0);from scripts import E
W=sys.argv[1];N=int(sys.argv[2]);e=E[N-1];lo,hi=(int(sys.argv[3]),int(sys.argv[4])) if len(sys.argv)>4 else (0,len(e['lines']));T=f'{W}/tmp{N}';os.makedirs(T,exist_ok=True);os.makedirs(W+'/out',exist_ok=True)
C=json.load(open(W+'/clips.json'));SR=48000;FPS=30;FT=H0+'/../../training/assets/ui/';YEL=(255,190,30);NAVY=(10,18,48)
font=lambda s,w='Bold':ImageFont.truetype(f'{FT}{w}.ttf',s)
def run(a):
    r=sp.run(a,capture_output=True)
    if r.returncode:print(' '.join(a)[:600]);print(r.stderr.decode()[-800:]);sys.exit(1)
    return r.stdout
def long(f):return float(sp.run(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f],capture_output=True).stdout)
info={}
def probe(f):
    if f not in info:
        o=json.loads(sp.run(['ffprobe','-v','error','-show_streams','-show_format','-of','json',f],capture_output=True).stdout);v=[s for s in o['streams'] if s['codec_type']=='video'][0];info[f]=(float(o['format']['duration']),v['width']/v['height'],any(s['codec_type']=='audio' for s in o['streams']))
    return info[f]
def sign(t,n): # the yellow sign of a shot
    f=font(54);w=int(f.getlength(t))+84;im=Image.new('RGBA',(w+40,100),(0,0,0,0));d=ImageDraw.Draw(im);d.polygon([(30,0),(w+30,0),(w,92),(0,92)],fill=NAVY+(235,));d.polygon([(30,0),(44,0),(14,92),(0,92)],fill=YEL+(255,));d.text((52,46),t,font=f,fill=(255,255,255,255),anchor='lm');im.save(n);return im.width
def mark(n):
    f=font(38);g=font(26,'SemiBold');im=Image.new('RGBA',(330,60),(0,0,0,0));d=ImageDraw.Draw(im);d.polygon([(18,0),(330,0),(330,56),(0,56)],fill=NAVY+(205,));d.text((36,28),'BOLA27',font=f,fill=YEL,anchor='lm');d.text((154,29),f'DEVLOG  {N}/7',font=g,fill=(255,255,255),anchor='lm');im.save(n)
def card(n,top,big,small,back): # the title, and the end
    im=Image.open(back).convert('RGB').resize((1920,1080)).filter(ImageFilter.GaussianBlur(18)).point(lambda v:int(v*.34));d=ImageDraw.Draw(im);f=font(150);big=big.upper()
    while f.getlength(big)>1680:f=font(f.size-6)
    d.polygon([(120,360),(150,360),(110,700),(80,700)],fill=YEL);d.text((190,390),top,font=font(56,'SemiBold'),fill=YEL,anchor='lm');d.text((186,520),big,font=f,fill='white',anchor='lm');d.text((190,660),small,font=font(60,'Medium'),fill=(205,212,230),anchor='lm');im.save(n,quality=95)
def piece(job): # one shot, exactly so many pictures long
    k,src,frames,sg=job;o=f'{T}/{k}.mp4';dur=frames/FPS;a=['ffmpeg','-v','error','-y'];vf=''
    if src.startswith('pic:') or src.startswith('card:'):
        kind,name=src.split(':',1);f=name if kind=='card' else f'{W}/pic/{name}.jpg';a+=['-loop','1','-framerate','30','-t',f'{dur+.2:.3f}','-i',f]
        h=sum(map(ord,name))%4;u=f'(0.5-0.5*cos(PI*min(t/{dur:.3f},1)))' if kind=='pic' else '0';x=u if h%2 else f'(1-{u})';y=u if h//2 else f'(1-{u})'
        vf='scale=3840:2160:flags=lanczos' if kind=='card' else f"scale=4200:2362:flags=lanczos,crop=3840:2160:x='(iw-3840)*{x}':y='(ih-2160)*{y}'";vf+=',scale=1920:1080:flags=area'
    else:
        m=re.match(r'(\w+)@([\d.]+)(?:\*([\d.]+))?',src);f=C[m[1]];f=f if f[0]=='/' else W+'/'+f;sp_=float(m[3] or 1);L,ar,_=probe(f);need=dur*sp_;st=float(m[2])
        if st+need>L-.05:st=max(0,L-.05-need) if need<L else 0
        loop=['-stream_loop','3'] if need>L-.05 else [];a+=[*loop,'-ss',f'{st:.3f}','-t',f'{need+.2:.3f}','-i',f]
        if 1.5<ar<2.45:vf='scale=1920:1080:force_original_aspect_ratio=increase:flags=lanczos,crop=1920:1080'
        else:vf='split[a][b];[a]scale=480:270:force_original_aspect_ratio=increase,crop=480:270,gblur=12,eq=brightness=-0.18,scale=1920:1080[c];[b]scale=1920:1080:force_original_aspect_ratio=decrease:flags=lanczos[d];[c][d]overlay=(W-w)/2:(H-h)/2'
        if sp_!=1:vf+=f',setpts=PTS/{sp_}'
    vf+=',fps=30,format=yuv420p,setsar=1';ins=[];fc=f'[0:v]{vf}[v0]';last='v0'
    if src[:5]!='card:':ins+=['-i',T+'/mark.png'];fc+=f";[{last}][1:v]overlay=W-w-40:36[v1]";last='v1'
    if sg:
        p=f'{T}/{k}.png';w=sign(sg,p);ins+=['-i',p];end=min(dur-.1,5.);fc+=f";[{last}][{len(ins)//2}:v]overlay=x='-{w}+({w}+70)*(1-pow(1-clip((t-0.35)/0.4,0,1),3))-({w}+80)*pow(clip((t-{end-.35:.2f})/0.35,0,1),2)':y=890[v2]";last='v2'
    run(a+ins+['-filter_complex',fc,'-map',f'[{last}]','-frames:v',str(frames),'-an','-c:v','libx264','-preset','veryfast','-crf','23','-maxrate','4200k','-bufsize','8400k','-threads','2','-video_track_timescale','15360',o]);return o
def music(n,seed): # our own: a slow beat, a bass and soft chords
    r=np.random.default_rng(seed);bpm=[84,88,82,90,92,86,88][seed-1];b=60/bpm;root=[45,43,48,41,45,50,43][seed-1];out=np.zeros(int((n+8)*SR),np.float32);hz=lambda m:440*2**((m-69)/12)
    prog=[[0,3,7,10],[-4,0,3,7],[3,7,10,14],[-2,2,5,9]]
    def put(x,at,g):
        i=int(at*SR);j=min(i+len(x),len(out))
        if i<len(out):out[i:j]+=x[:j-i]*g
    t=np.arange(int(4*b*SR*1.15))/SR;env=np.minimum(t/.5,1)*np.minimum((t[-1]-t)/.5,1)
    pads=[sum(np.sin(2*np.pi*hz(root+12+c)*t*(1+d))+.25*np.sin(4*np.pi*hz(root+12+c)*t*(1+d)) for c in ch for d in(-.0012,.0013))*env*(.85+.15*np.sin(2*np.pi*.25*t)) for ch in prog]
    tk=np.arange(int(.32*SR))/SR;kick=np.sin(2*np.pi*(48*tk+22*(1-np.exp(-tk*28))/28*3))*np.exp(-tk*13);nz=r.standard_normal(int(.2*SR));tn=np.arange(len(nz))/SR;hp=np.diff(nz,prepend=0);hat=hp*np.exp(-tn*75);sn=(np.convolve(nz,np.ones(4)/4,'same')*.7+.5*np.sin(2*np.pi*185*tn))*np.exp(-tn*24)
    bars=int(n/(4*b))+2
    for q in range(bars):
        s=q*4*b;ch=prog[q%4];put(pads[q%4],s,.03)
        for st,l in((0,1.4),(2.5,.9)):
            tb=np.arange(int(l*b*SR))/SR;put(np.tanh(1.6*np.sin(2*np.pi*hz(root-12+ch[0])*tb))*np.exp(-tb*1.8)*np.minimum(tb/.01,1),s+st*b,.16)
        pl=[0,2,1,3,2,1,3,2]
        if q%8>=4:
            for i in range(8):tp=np.arange(int(.6*SR))/SR;put(np.sin(2*np.pi*hz(root+24+ch[pl[(i+q)%8]])*tp)*np.exp(-tp*7),s+i*b/2+(.02 if i%2 else 0),.045)
        if q>=2:
            for st in(0,1.75,2.5):put(kick,s+st*b,.34)
            for st in(1,3):put(sn,s+st*b,.10)
            for i in range(8):put(hat,s+i*b/2+(.025*b if i%2 else 0),.035 if i%2 else .022)
    return out[:int(n*SR)]
def pcm(f,st,d,sp_=1.):
    x=np.frombuffer(run(['ffmpeg','-v','error','-ss',f'{st:.3f}','-t',f'{d:.3f}','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-']),np.float32);return x.copy()
mark(T+'/mark.png')
jobs=[];say=[];amb=[];subs=[];t=0;k=0;acc=0. # t in pictures
def add(src,frames,sg=''):
    global t,k
    jobs.append((f'{k:03d}',src,frames,sg));
    if src[:4]!='pic:' and src[:5]!='card:':amb.append((src,t/FPS,frames/FPS))
    t+=frames;k+=1
for i in range(lo,hi):
    txt,pics,sg=e['lines'][i];j=json.load(open(f"{W}/voice/{N}_{i:02d}.json"));assert j['text']==txt,i;lead=.25;tail=.5 if i<len(e['lines'])-1 else 1.0;n=round((lead+j['long']+tail)*FPS);say.append((f"{W}/voice/{N}_{i:02d}.wav",t/FPS+lead));subs+=[(t/FPS+lead+a,t/FPS+lead+b,s) for a,b,s in j['at']]
    q=[round(n*z/len(pics)) for z in range(len(pics)+1)]
    for z,p in enumerate(pics):add(p,q[z+1]-q[z],sg if z==0 else '')
    if i==0:
        m=re.match(r'(\w+)@([\d.]+)',next(p for l in e['lines'] for p in l[1] if p[:4]!='pic:'));f=C[m[1]];f=f if f[0]=='/' else W+'/'+f;run(['ffmpeg','-v','error','-y','-ss',m[2],'-i',f,'-frames:v','1',T+'/back.jpg']);card(T+'/title.jpg',f'DEVLOG {N} OF 7',e['title'],e['sub'],T+'/back.jpg');add('card:'+T+'/title.jpg',int(3.2*FPS));say.append(('whoosh',t/FPS-3.25))
if hi==len(e['lines']):
    nx=E[N]['title'] if N<7 else 'Thank you for watching';card(T+'/end.jpg','NEXT FILM' if N<7 else 'BOLA27',nx,'Subscribe, and write what we should fix first',T+'/back.jpg');add('card:'+T+'/end.jpg',10*FPS)
with cf.ThreadPoolExecutor(2) as x:fs=list(x.map(piece,jobs))
open(T+'/list','w').write(''.join(f"file '{f}'\n" for f in fs));n=t/FPS
v=np.zeros(int((n+1)*SR),np.float32)
for f,at in say:
    if f=='whoosh':
        L=int(.9*SR);z=np.random.default_rng(1).standard_normal(L);u=np.arange(L)/L;x=np.convolve(z,np.ones(9)/9,'same')*np.sin(np.pi*u)**2*.35
    else:x=pcm(f,0,999)
    i=int(at*SR);v[i:i+len(x)]+=x[:len(v)-i]
talk=np.abs(v);h=int(.05*SR);en=np.sqrt(np.convolve(v[:len(v)//h*h].reshape(-1,h).__pow__(2).mean(1),np.ones(9)/9,'same'));duck=np.interp(np.arange(len(v)),np.arange(len(en))*h,1-.55*np.clip(en/.05,0,1))
bed=np.zeros_like(v)
for src,at,d in amb:
    m=re.match(r'(\w+)@([\d.]+)(?:\*([\d.]+))?',src);f=C[m[1]];f=f if f[0]=='/' else W+'/'+f;L,_,has=probe(f)
    if not has or m[3]:continue
    st=float(m[2]);st=max(0,L-.05-d) if st+d>L-.05 else st;x=pcm(f,st,d)
    if not len(x):continue
    g=.05/max(np.sqrt((x**2).mean()),.012);q=min(int(.12*SR),len(x)//3);x[:q]*=np.linspace(0,1,q);x[-q:]*=np.linspace(1,0,q);i=int(at*SR);bed[i:i+len(x)]+=x[:len(bed)-i]*min(g,3)
mu=music(n+1,N)[:len(v)];mu/=np.sqrt((mu**2).mean());fade=np.ones(len(v));q=int(3*SR);fade[int(n*SR)-q:int(n*SR)]=np.linspace(1,0,q);fade[int(n*SR):]=0
mix=v*.9+(bed*1.5+mu*.040)*duck*fade;mix=np.tanh(mix*1.05)/1.05;mix[:int(n*SR)].astype(np.float32).tofile(T+'/mix.f32')
o=f"{W}/out/bola27-devlog-{N}{'' if (lo,hi)==(0,len(e['lines'])) else '-try'}";run(['ffmpeg','-v','error','-y','-f','concat','-safe','0','-i',T+'/list','-f','f32le','-ar',str(SR),'-ac','1','-i',T+'/mix.f32','-c:v','copy','-af','highpass=f=45,loudnorm=I=-15:TP=-1.5:LRA=9','-ar','48000','-ac','2','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest',o+'.mp4'])
ts=lambda s:f'{int(s//3600):02d}:{int(s//60%60):02d}:{int(s%60):02d},{int(s*1000%1000):03d}'
open(o+'.srt','w').write(''.join(f'{i+1}\n{ts(a)} --> {ts(b)}\n{s}\n\n' for i,(a,b,s) in enumerate(subs)))
for f in fs:os.remove(f)
print(o,round(n),'s',os.path.getsize(o+'.mp4')//1000000,'MB')
