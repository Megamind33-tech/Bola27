# Hair for close-ups: flat locks of painted strands, rooted in each head's own scalp and combed from the crown, on top of the photographed hair.
# python3 art/hair.py <athlete.glb before kit.py> <folder>      writes strands.png, and locks_<face>_<cut>.bin into the folder for art/locks.gd
import sys,os;import numpy as np;from PIL import Image,ImageDraw,ImageFilter
from glb import load,acc
OUT=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/athlete/';j,B=load(sys.argv[1]);nrm=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12);ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])};i=[k for k,n in enumerate(j['nodes']) if n['name']=='head'][0];HEAD=np.zeros(3)
while i is not None and i in j['skins'][0]['joints']:HEAD+=j['nodes'][i].get('translation',[0]*3);i=par.get(i)
rg=np.random.default_rng(3);SEG=4
# four locks of strands: tone in RGB, cover in alpha, roots at the top
S=4;im=Image.new('L',(512*S,512*S),0);tone=Image.new('L',(512*S,512*S),110);d=ImageDraw.Draw(im);t_=ImageDraw.Draw(tone)
for c in range(4):
    for k in range((26,20,16,12)[c]):
        x=c*128+64+rg.normal(0,(19,20,22,24)[c]);x=np.clip(x,c*128+10,c*128+118);end=rg.uniform(.55,.99)*512;drift=rg.normal(0,13);wave=rg.uniform(0,5);ph=rg.uniform(0,6);w0=rg.uniform(3.2,6.5);g=int(np.clip(rg.normal(150,42),50,250));y=np.linspace(0,end,40);xx=np.clip(x+drift*(y/512)**1.6+wave*np.sin(y/70+ph),c*128+5,c*128+123)
        for a in range(39):
            w=max(1,int(S*w0*(1-(y[a]/end)**2.2)*.62));q=[(xx[a]*S,y[a]*S),(xx[a+1]*S,y[a+1]*S+1)];d.line(q,255,w);t_.line(q,g,w)
im=im.resize((512,512),Image.LANCZOS);tone=tone.resize((512,512),Image.LANCZOS);Image.merge('RGBA',(tone,tone,tone,im)).save(OUT+'strands.png')
def near(p,Q):return np.concatenate([((p[a:a+400,None]-Q[None])**2).sum(-1).argmin(1) for a in range(0,len(p),400)])
for m in j['meshes']:
    if not m['name'].startswith('Head'):continue
    f=int(m['name'][4:])
    if f in(1,4,5):continue # tight curls are done with layers
    p=m['primitives'][0];g=lambda k:acc(j,B,p['attributes'][k]).astype(float);P0,U,F=g('POSITION'),g('TEXCOORD_0'),acc(j,B,p['indices']).reshape(-1,3).astype(int)
    for cut in(0,1):
        P=P0+(acc(j,B,p['targets'][5]['POSITION']) if cut else 0);H=np.array(Image.open(OUT+('fade_%d.png' if cut else 'hair_%d.png')%f).convert('RGB')).astype(float)/255;Sz=len(H)
        n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);ar=np.linalg.norm(n,axis=1);n=nrm(n);N=np.zeros_like(P)
        for k in range(3):np.add.at(N,F[:,k],n*ar[:,None])
        N=nrm(N);ok=(U[F][...,1].max(1)<.6)
        def scatter(count,wt):
            t=rg.choice(len(F),count,p=wt/wt.sum());a,b=rg.random(count),rg.random(count);s=a+b>1;a[s],b[s]=1-a[s],1-b[s];w=np.stack([1-a-b,a,b],1)[...,None];return (P[F[t]]*w).sum(1),nrm((N[F[t]]*w).sum(1)),(U[F[t]]*w).sum(1)
        Q,QN,_=scatter(26000,ar*ok);r,rn,ru=scatter(9000,ar*ok);px=np.clip((ru*Sz).astype(int),0,Sz-1);h=H[px[:,1],px[:,0]];keep=(h[:,2]>(.55 if cut else .45))&(h[:,0]>(.25 if cut else .30));r,rn,h=r[keep],rn[keep],h[keep];cnt=min(len(r),1500 if cut else 1250);r,rn,h=r[:cnt],rn[:cnt],h[:cnt]
        top=Q[:,1].max();zc=(Q[Q[:,1]>top-.09][:,2].max()+Q[Q[:,1]>top-.09][:,2].min())/2;crown=np.array([.012,top-.004,zc-.045]);full=ss(.35,1.,h[:,0])*ss(.4,.95,h[:,2]);front=ss(.03,.085,r[:,2]-zc)*ss(top-.10,top-.05,r[:,1])
        flow=nrm(r-crown);sd=np.sign(r[:,0]+.02)[:,None]*np.array([[1.,0,0]]);flow=nrm(flow+np.array([0,-.55,0])*(1-front)[:,None]);swept=nrm(sd*.55+np.array([[0,.55,.25]]));flow=nrm(flow*(1-.75*front)[:,None]+swept*(.75*front)[:,None]);clump=np.sin(r@np.array([[190.,60,120],[70,150,-110],[-130,90,170]]).T);flow=nrm(flow+clump*(.20 if cut else .26)+rg.normal(0,.16,r.shape))
        L=(.021 if cut else .040)*(.35+.65*full)*(1-.35*front)*rg.uniform(.7,1.25,cnt);lift=(.0085 if cut else .0075)*(.25+.75*full)*(1+.9*front)*rg.uniform(.5,1.3,cnt);W=(.0062 if cut else .0088)*rg.uniform(.75,1.25,cnt);roll=rg.normal(0,.35,cnt);col=rg.integers(0,4,cnt);shade=rg.uniform(0,1,cnt)
        c=r-rn*.0012;dr=nrm(flow-(flow*rn).sum(1,keepdims=True)*rn);nn=rn;out=[]
        for k in range(SEG+1):
            u=k/SEG;side=nrm(np.cross(dr,nn));side=nrm(side*np.cos(roll)[:,None]+nn*np.sin(roll)[:,None]);wd=W*(1-.45*u)
            for e in(-1,1):out.append(np.c_[c+side*(e*wd/2)[:,None]-HEAD,nrm(nn+side*e*.45),dr,(col+.5+e*.47)/4,np.full(cnt,u*.985+.005),shade,np.clip(.35+.65*u,0,1)*(.6+.4*full)])
            if k==SEG:break
            c=c+dr*(L/SEG)[:,None];q=near(c,Q);nn=nrm(nn*.4+QN[q]*.6);hh=lift*(((k+1)/SEG)*(1.55-.55*(k+1)/SEG)) ;c=c-nn*((c-Q[q])*nn).sum(1,keepdims=True)+nn*hh[:,None];dr=dr+np.array([0,-.10,0])*(1-front)[:,None];dr=nrm(dr-(dr*nn).sum(1,keepdims=True)*nn*.7)
        V=np.stack(out,1).astype('<f4');open(sys.argv[2]+f'/locks_{f}_{cut}.bin','wb').write(np.array([cnt,2*(SEG+1)],'<u4').tobytes()+V.tobytes());print(f,cut,cnt,'locks',V.shape,end='; ')
