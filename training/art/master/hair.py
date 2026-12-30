# His hair for a phone: short curls in seven see-through layers over the scalp, long on top and faded into the skin above ears and neck. It is soft at the edge from any distance.
# <blender python> hair.py master.glb <folder of the phone textures>   writes head_color.jpg (scalp and fade) and hair.jpg (red: how long, green: how high each curl reaches, blue: light and dark curls)
# lite.py takes `Fade` from here for the layers themselves.
import sys,json,struct,os,numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.interpolate import LinearNDInterpolator,NearestNDInterpolator
from scipy.ndimage import gaussian_filter,distance_transform_edt,map_coordinates
Image.MAX_IMAGE_PIXELS=None
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def head(path):
    b=open(path,'rb').read();n=struct.unpack('<I',b[12:16])[0];js=json.loads(b[20:20+n]);z=b[28+n:];a=next(m for m in js['meshes'] if m['name']=='Head')['primitives'][0]['attributes']
    def acc(i,k):q=js['accessors'][i];v=js['bufferViews'][q['bufferView']];return np.frombuffer(z,np.float32,q['count']*k,v['byteOffset']).reshape(-1,k).astype(float)
    return acc(a['POSITION'],3),acc(a['TEXCOORD_0'],2)
def noise(P,size,seed): # smooth noise in space, so no seam and no stretch
    g=np.random.default_rng(seed).normal(size=(48,48,48));return map_coordinates(g,(P/size).reshape(-1,3).T%48,order=1,mode='grid-wrap').reshape(P.shape[:-1])
class Fade:
    def __init__(s,glb):
        s.v,s.uv=head(glb);m=np.asarray(Image.open(os.path.dirname(glb)+'/head_hair.png').convert('RGB'),np.float32)[...,1]/255;s.mask=m;N=len(m);_,i=np.unique(np.round(s.uv*1e6),axis=0,return_index=True);s.near=NearestNDInterpolator(s.uv[i],s.v[i]);s.lin=LinearNDInterpolator(s.uv[i],s.v[i])
        k=m>.5;e=k[1:-1,1:-1]&~(k[:-2,1:-1]&k[2:,1:-1]&k[1:-1,:-2]&k[1:-1,2:]);y,x=np.nonzero(e);y+=1;x+=1;q=(y>300)&(x>6);s.line=s.at(np.stack([(x[q]+.5)/N,(y[q]+.5)/N],1));s.tree=cKDTree(s.line);s.c=np.array([0,s.line[:,1].mean(),np.mean([s.line[:,2].min(),s.line[:,2].max()])])
    def at(s,uv):p=s.lin(uv);b=np.isnan(p[...,0]);p[b]=s.near(uv[b]);return p
    def both(s,P,inside,uv): # how long (0 bare, 1 full) and how dark the roots are; at the sides both begin at the ear and grow upward, at the forehead the line is clean and the hair low
        d=s.tree.query(P)[0]*np.where(inside,1,-1);q=P-s.c;az=np.abs(np.arctan2(q[...,0],q[...,2]));side=st(.95,1.3,az);back=st(1.9,2.4,az);d=d+noise(P,.0030,1)*.0014*(1-side*.3)+noise(P,.011,2)*(.0010+.002*side)
        low=.034*side*(1-back)+.016*back;ear=np.ones(d.shape)
        for c in((.215,.240),(.513,.806)):ear=np.minimum(ear,st(.045,.062,np.hypot(uv[...,0]-c[0],(uv[...,1]-c[1]))))
        long=np.clip((d+low*.35)/(.030+.022*side),0,1);dark=np.clip((d+.0015+low)/(.007+.043*side),0,1);return long*np.where(inside,1,ear),dark*np.where(inside,1,ear)
    def __call__(s,P,inside,uv):return s.both(P,inside,uv)[0]
if __name__=='__main__':
    GLB,OUT=sys.argv[1:3];F=Fade(GLB);src=os.path.dirname(GLB);C=np.asarray(Image.open(src+'/head_color.png').convert('RGB').resize((2048,2048),Image.LANCZOS),np.float32);N=2048;yy,xx=np.mgrid[0:N,0:1400];P=F.at(np.stack([(xx+.5)/N,(yy+.5)/N],-1));m=F.mask[:,:1400];D,dk=F.both(P,m>.5,np.stack([(xx+.5)/N,(yy+.5)/N],-1));print('line',len(F.line),'centre',F.c.round(3))
    # the scalp: the skin beside the hair, carried in under it, with the roots showing through
    lin=(C[:,:1400]/255)**2.2;lum=C[:,:1400].mean(-1);near=F.tree.query(P)[0];az=np.abs(np.arctan2(P[...,0]-0,P[...,2]-F.c[2]));nape=(az>2.0)&(near<.050+.030*st(2.3,2.7,az)+.006*noise(P,.014,9));bad=(m>.01)|((near<.010)&(lum<.80*gaussian_filter(np.where(m>.01,90,lum),30)))|(near<.002)|nape|((az>1.45)&(near<.06)&(lum<48));bad=gaussian_filter(bad.astype(np.float32),5)>.08;i=distance_transform_edt(bad,return_distances=False,return_indices=True);skin=lin[i[0],i[1]];w=st(0,16,distance_transform_edt(bad));far=np.stack([gaussian_filter(skin[...,k],34) for k in range(3)],-1);ok=~bad;mean=np.median(lin[600:1700,300:1000][ok[600:1700,300:1000]],0);z=.6*(1-st(2.2,2.8,az))[...,None];neck=np.median(lin[(az>1.9)&(az<2.5)&(near<.07)&~bad],0);far=far*z+(mean*.4+neck*.6)*(1-z)*st(1.9,2.4,az)[...,None]+mean*(1-z)*(1-st(1.9,2.4,az))[...,None];grain=1+.10*noise(P,.0011,3)+.06*noise(P,.004,4);w=np.maximum(w,st(2.5,3.0,az));skin=np.where(bad[...,None],skin*(1-w[...,None])+far*w[...,None],lin)*np.where(bad,grain,1)[...,None]
    zone=gaussian_filter((m>.02).astype(np.float32),3);keep=np.where(bad,1,0)*st(0,.4,gaussian_filter(bad.astype(np.float32),4));base=lin*(1-keep[...,None])+skin*keep[...,None]
    dot=noise(P,.00062,5);root=np.clip(dk**.62*.97+dot*.22*np.clip(dk*(1-dk)*4,0,1),0,1);dark=np.array([.0085,.0072,.0066]);ash=base.mean(-1,keepdims=True)*np.array([1.06,.99,.95]);under=base*(1-.75*root[...,None])+ash*.75*root[...,None];out=under*(1-root[...,None])+dark*root[...,None]
    C[:,:1400]=np.clip(out,0,1)**(1/2.2)*255;Image.fromarray(np.clip(C,0,255).astype(np.uint8)).save(OUT+'/head_color.jpg',quality=92,subsampling=0)
    for f,flat in(('orm',None),('normal',(128,128,255))): # the old shade and relief of hair must not stay on bare skin
        a=np.asarray(Image.open(src+f'/head_{f}.png').convert('RGB').resize((2048,2048),Image.LANCZOS),np.float32);a=a.copy();q=keep[...,None];a[:,:1400]=a[:,:1400]*(1-q)+(np.median(a[700:1600,700:1000].reshape(-1,3),0) if flat is None else np.array(flat,np.float32))*q;Image.fromarray(a.astype(np.uint8)).resize((1024,1024) if f=='orm' else (2048,2048),Image.LANCZOS).save(OUT+f'/head_{f}.jpg',quality=92,subsampling=0)
    # the curls: little tufts, each its own height, wound round its middle
    keep=(D>0);p=P[keep];rg=np.random.default_rng(8);g=.0031;cell=np.floor(p/g);best=np.full(len(p),9.);sec=best.copy();who=np.zeros((len(p),3));mid=np.zeros((len(p),3))
    H=lambda c,k:np.modf(np.abs(np.sin(c@np.array([12.9898,78.233,37.719])*(1+k*.137))*43758.5453))[0]
    for a in(-1,0,1):
        for b in(-1,0,1):
            for c in(-1,0,1):
                q=cell+[a,b,c];o=(q+np.stack([H(q,k) for k in range(3)],1))*g;d=np.linalg.norm(p-o,axis=1)/g;k=d<best;sec=np.where(k,best,np.minimum(sec,d));best=np.where(k,d,best);who[k]=q[k];mid[k]=o[k]
    tall=.42+.58*H(who,5);r=p-mid;ang=np.arctan2(r[:,0]+r[:,2],r[:,1]);coil=.5+.5*np.sin(best*17+ang+H(who,6)*6.28);h=np.clip(tall*(1.12-.62*best**1.5)*(.80+.20*coil)+.10*noise(p,.0007,6),0.02,1);shade=np.clip(.15+.45*H(who,7)+.4*coil,0,1)
    o=np.zeros((N,1400,3),np.float32);o[...,0]=D;o[...,1][keep]=h;o[...,2][keep]=shade;Image.fromarray((np.clip(o[:,:1024],0,1)*255).astype(np.uint8)).save(OUT+'/hair.jpg',quality=93,subsampling=0);print('height',np.percentile(h,[5,50,95]).round(2))
