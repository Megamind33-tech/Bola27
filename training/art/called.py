# The names of everybody the game came with, spoken: by the two in the studio (A, B), and by the man at the microphone of a big ground (D). Who has been given another name by his owner is not among them. Open voices of Kokoro-82M (Apache-2.0).
# python called.py <folder with m.onnx and vo/> <work> <part> <of>     python called.py pack <work> <assets/call>   (a letter or two at the end: only those voices)
import sys,os,re,json
HERE=os.path.dirname(os.path.abspath(__file__));rd=lambda n:open(f'{HERE}/../scripts/{n}.gd').read()
def names():
    o=[];c=rd('clubs');c=c[c.index('const ALL'):];c=c[:c.index('\nconst ',9) if '\nconst ' in c[9:] else c.index('\nstatic')]
    for m in re.findall(r'": \["[^"]*", \[([^\]]*)\]',c):o+=re.findall(r'"([^"]+)"',m)
    r=rd('career')
    for k in('CALLED','MATES'):o+=re.findall(r'"([^"]+)"',re.search(r'const '+k+r' := \[([^\]]*)\]',r)[1])
    m=rd('club');m=m[m.index('const MEN'):m.index('const KITS')];o+=re.findall(r'\d+: \["([^"]+)", \d',m)
    n=rd('nations');n=n[n.index('const ALL'):]
    for q in re.findall(r'"[a-z]", \[([^\]]*)\]\]',n):o+=re.findall(r'"([^"]+)"',q)
    return sorted(set(o))
SAY={"JIHO":"Jeeho","HYUN":"Hyuhn","SEOJUN":"Sojoon","MINJUN":"Minjoon","CHEIKH":"Shake","YVES":"Eve","JOAO":"João","GONCALO":"Gonsahlo","NICOLO":"Nicolo","HOSSEIN":"Hossayn","KRIT":"Krit","SEM":"Semm","REN":"Renn","SHO":"Show","JHON":"John","CHUY":"Chewy","YAW":"Yow","JELLE":"Yelluh","JONAS":"Yonas","LUKAS":"Lookas","BRAM":"Brahm","DAAN":"Dahn","TIAGO":"Tee-ah-go","THEO":"Tayo","NZUMBA":"Enzoomba","NGWARI":"Engwari","MBELUZI":"Embeloozi","TSHIMBE":"Chimbay","TSOMBE":"Tsombay","NDOSSE":"Endossay","MWENTA":"Mwenta","MWAPE":"Mwapay"}
WHO=dict(A=('am_onyx',1.0),B=('bm_george',1.0),D=('am_michael',.92))
PA=["Goal! Scored by","The goal, scored by","And the scorer is","It is there! Scored by","Goal for the home side!","Goal for the visitors!","Ladies and gentlemen, here come the teams!","Thank you for coming, and get home safely!","Yellow card, for","The yellow card, goes to","Red card! Sent off,","Yellow card, for the home side.","Yellow card, for the visitors.","Red card, for the home side!","Red card, for the visitors!"]
def every():return [(w,n,SAY.get(n,' '.join(x.capitalize() for x in n.split(' ')))+('!' if w=='D' else '.')) for w in WHO for n in names()]+[('D','_%d'%i,t) for i,t in enumerate(PA)]
if __name__=='__main__':
    sys.path.insert(0,HERE)
    if sys.argv[1]=='list':print(len(names()),' '.join(names()));sys.exit()
    f=lambda W,w,n:f"{W}/{w}_{n.replace(' ','-')}.f32"
    if sys.argv[1]=='pack':
        from pack import pack
        W,OUT=sys.argv[2:4];o=json.load(open(OUT+'/names.json')) if len(sys.argv)>4 else {}
        for w in(sys.argv[4] if len(sys.argv)>4 else WHO):l=[n for v,n,t in every() if v==w];o[w]=dict(zip(l,pack([f(W,w,n) for n in l],f'{OUT}/names_{w.lower()}.ogg',0,12000 if w=='D' else 24000)))
        json.dump(o,open(OUT+'/names.json','w'),separators=(',',':'));sys.exit()
    from shout import *
    V=Voice(sys.argv[1]);W=sys.argv[2];os.makedirs(W,exist_ok=True);part,of=int(sys.argv[3]),int(sys.argv[4])
    for i,(w,n,t) in enumerate(every()):
        if len(sys.argv)>5 and w not in sys.argv[5] or i%of!=part or os.path.exists(f(W,w,n)):continue
        x=V.say(t,*WHO[w],lang='pt-br' if n=='JOAO' else None);x=x/np.abs(x).max()*.89
        if w=='D': # through the loudspeakers of the ground
            x=band(x,330,3600);x=np.tanh(x/np.sqrt((x**2).mean())*.35);y=np.zeros(len(x)+int(.55*R));y[:len(x)]=x
            for d,v in((.061,.30),(.118,.30),(.187,.22),(.262,.16),(.371,.10),(.49,.06)):k=int(d*R);y[k:k+len(x)]+=band(x,300,2600)*v
            x=y/np.abs(y).max()*.8
        x.astype('<f4').tofile(f(W,w,n))
    print('done',part)
