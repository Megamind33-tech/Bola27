# Extra recorded movement and the people off the ball.
#   extras.py moves : standing, waiting, talking and sitting clips -> game/assets/athlete/moves.bin + moves.json
#   extras.py staff : coach, assistants and physio (Microsoft Rocketbox, MIT) -> game/assets/athlete/staff.glb + textures
import sys,json,struct,glob,numpy as np
from scipy.spatial.transform import Rotation as Ro
G='/home/user/Bola27/game/assets/athlete/';BN=['hips','spine','chest','neck','head']+[a+s for s in('.L','.R') for a in('clav','uparm','loarm','hand','thigh','shin','foot','toe')];IX={n:i for i,n in enumerate(BN)};PI=[-1,0,1,2,3,2,5,6,7,0,9,10,11,2,13,14,15,0,17,18,19]
f=open(G+'athlete.glb','rb').read();n=struct.unpack('<I',f[12:16])[0];nodes=json.loads(f[20:20+n])['nodes'];T=np.array([x['translation'] for x in nodes[:21]]);NM=[x['name'] for x in nodes[:21]]
# the game file may list the bones in its own order
order=[NM.index(b.replace('.','_')) for b in BN];T=T[order];H=T.copy()
for i in range(1,21):H[i]=T[i]+H[PI[i]]
def pose(S,r):
    J=np.zeros((len(S),21,3))
    for i,p in enumerate(PI):J[:,i]=r if p<0 else J[:,p]+np.einsum('nij,j->ni',S[:,p],H[i]-H[p])
    return J
def arc(p,q): # turn taking q's direction from p's
    p=p/np.linalg.norm(p);q=q/np.linalg.norm(q);c=np.cross(p,q);return Ro.from_quat(np.r_[c,1+p@q]).as_matrix()
if sys.argv[1]=='moves':
    Z={}
    for z in ['out/rbx_%d.npz'%i for i in range(4)]+['out/rb.npz']:
        z=np.load(z);Z.update({k:z[k] for k in z.files if 'idle' in k or 'sit' in k or 'gestic' in k or 'clap' in k})
    out={};buf=[]
    def loop(S,r,fps,to=15,mix=.7): # the end runs into the beginning
        if fps==0:return S.copy(),r.copy()
        k=int(mix*fps);n=len(S)-k;w=np.linspace(1,0,k);w=w*w*(3-2*w);S=S.copy();r=r.copy()
        for i in range(k):
            for b in range(21):
                d=Ro.from_matrix(S[i,b].T@S[n+i,b]).as_rotvec();S[i,b]=S[i,b]@Ro.from_rotvec(d*w[i]).as_matrix()
        r[:k]=r[:k]*(1-w[:,None])+r[n:n+k]*w[:,None];s=fps//to;return S[:n-n%s:s],r[:n-n%s:s]
    def put(k_,S,r,fps):
        S,r=loop(S,r,fps);J=pose(S,r);r[:,1]-=np.minimum(J[:,[IX['foot.L'],IX['foot.R']],1].min(1)-H[IX['foot.L'],1],J[:,[IX['toe.L'],IX['toe.R']],1].min(1)-H[IX['toe.L'],1]);r[:,[0,2]]-=r[:,[0,2]].mean(0)
        L=np.zeros((len(S),21,4))
        for i in range(21):
            q=Ro.from_matrix(S[:,i] if PI[i]<0 else np.einsum('nji,njk->nik',S[:,PI[i]],S[:,i])).as_quat()
            for z in range(1,len(q)):
                if q[z]@q[z-1]<0:q[z]*=-1
            L[:,i]=q
        inv=np.argsort(order);a=np.concatenate([r,L[:,inv].reshape(len(S),-1)],1).astype('<f4');out[k_]=dict(at=sum(len(x) for x in buf)//(87*4),n=len(a));buf.append(a.tobytes())
        v=np.abs(np.diff(J,axis=0)).max()*15;print(k_,len(a),'hips %.2f'%r[:,1].mean(),'feet apart %.2f'%np.linalg.norm(J[:,IX['foot.L']]-J[:,IX['foot.R']],axis=1).mean(),'fastest %.1f m/s'%v)
    for k_,n in dict(calm0='idle_breathe_03',calm1='idle_look_around_03',calm2='idle_neutral_08',calm3='idle_waiting_01',calm4='idle_shake_leg_01',calm5='idle_stretch_arms_01',calm6='idle_look_around_01',talk0='gestic_talk_excited_01',talk1='gestic_talk_right_01',cross='idle_angry_01',clap='claphands_01',sit0='sit_chair_idle_neutral_01',sit1='sit_chair_idle_neutral_02',sit2='sit_chair_idle_look_around',sit3='sit_chair_idle_relaxed_01',sit4='sit_chair_idle_waiting_01',sit5='sit_chair_gestic_thoughtful').items():put(k_,Z['m_'+n+'_S'],Z['m_'+n+'_P'][:,0],30)
    # ready stances from Anderson Rohr's football recordings (used in the game under their licence; the pack is not redistributed)
    RB=dict(hips='Hips',spine='Spine2',chest='Spine4',neck='Neck',head='Head',clav='Shoulder',uparm='Arm',loarm='ForeArm',hand='Hand',thigh='Thigh',shin='Shin',foot='Foot',toe='Toe')
    for k_,n,a,b,st in(('ready0','Defending_01',40,262,1),('ready1','Defending_02',30,150,1),('ready2','Defending_02',300,425,1),('keeper0','Goalkeeper_Save_01',60,286,1),('keeper1','Goalkeeper_Save_03',95,345,1),('throw','Throw_In',36,474,2),('over','Dribble_03',66,128,2)):
        z=np.load(f'out/rk_{n}.npz');B=[str(x) for x in z['B']];ix=[B.index({'.L':'Left','.R':'Right'}.get(b_[-2:],'')+RB[b_.split('.')[0]]) for b_ in BN];S=z['S'][a:b:st][:,ix].copy();P_=z['P0'][ix];r=z['P'][a:b:st,0].copy();fl=lambda X,s:(X[IX['toe'+s]]-X[IX['foot'+s]])*[1,0,1]
        for s in('.L','.R'):
            for a_,b_ in(('clav','uparm'),('uparm','loarm'),('loarm','hand'),('thigh','shin'),('shin','foot')):S[:,IX[a_+s]]=S[:,IX[a_+s]]@arc(H[IX[b_+s]]-H[IX[a_+s]],P_[IX[b_+s]]-P_[IX[a_+s]])
            S[:,IX['hand'+s]]=S[:,IX['loarm'+s]];X=arc(fl(H,s),fl(P_,s));S[:,IX['foot'+s]]=S[:,IX['foot'+s]]@X;S[:,IX['toe'+s]]=S[:,IX['toe'+s]]@X
        d=S[:4,0,:,2].mean(0) if k_=='over' else S[:,0,:,2].mean(0) if k_!='throw' else S[165:190,0,:,2].mean(0);y=np.arctan2(d[0],d[2]);R=Ro.from_euler('y',-y).as_matrix();S=np.einsum('ij,nbjk->nbik',R,S);r=(r*(H[IX['thigh.L'],1]-.1)/(P_[IX['thigh.L']][1]-P_[IX['foot.L']][1]))@R.T
        if k_=='over': # two step-overs, right foot then left; the engine walks him along the recorded path, so the clip itself stays over his feet
            r[:,[0,2]]-=r[0,[0,2]];J=pose(S,r);way=r.copy();r[:,[0,2]]=0
            for q in range(0,len(r),3):print('  {%.3ff, %.3ff},'%(way[q,0],way[q,2]),' // left foot %.2f %.2f right foot %.2f %.2f'%(*J[q,IX['foot.L'],[0,2]],*J[q,IX['foot.R'],[0,2]]))
            swap=[IX[b_[:-1]+{'L':'R','R':'L'}[b_[-1]]] if b_[-2:] in('.L','.R') else IX[b_] for b_ in BN];X=np.diag([-1,1,1.])
            put(k_+'L',np.einsum('ij,nbjk,kl->nbil',X,S[:,swap],X),r.copy(),0)
        put(k_,S,r,60 if k_ not in('throw','over') else 0)
    open(G+'moves.bin','wb').write(b''.join(buf));out['bones']=NM;json.dump(out,open(G+'moves.json','w'));print('KB',sum(map(len,buf))//1000)
else:
    src=open('athlete.py').read();job=sys.argv[-1];sys.argv=['x'];exec(src[:src.index('body,BB=')]) # load() and the maps it needs
    H=np.array([[*x] for x in T]);
    for i in range(1,21):H[i]=T[i]+H[PI[i]]
    acc=[];views=[];buf=bytearray();w0=src.index('def ac(');
    exec(src[w0:src.index('f4=lambda')]);f4=lambda a:np.asarray(a,'<f4');nodes=[];meshes=[];mats=[]
    for i,n in enumerate(BN):
        z=dict(name=n.replace('.','_'),translation=T[i].tolist());c=[x for x in range(21) if PI[x]==i];nodes.append(z)
        if c:z['children']=c
    ib=np.tile(np.eye(4),(21,1,1));ib[:,:3,3]=-H;sk=dict(joints=list(range(21)),inverseBindMatrices=ac(f4(ib.transpose(0,2,1).reshape(-1,16)),5126,'MAT4'),skeleton=0);made=[]
    for k,p in(('Suit','Professions/Business_Male_02'),('Suit2','Professions/Business_Male_03'),('Track','Adults/Male_Adult_10'),('Physio','Professions/Medical_Male_02')):
        q,B_=load(p);h=np.array([B_['Bip01 '+(m[-1]+' ' if m[-2:] in('.L','.R') else '')+{'hips':'Pelvis','spine':'Spine','chest':'Spine2','neck':'Neck','head':'Head','clav':'Clavicle','uparm':'UpperArm','loarm':'Forearm','hand':'Hand','thigh':'Thigh','shin':'Calf','foot':'Foot','toe':'Toe0'}[m.split('.')[0]]][0] for m in BN]);print(k,'joints differ by up to %.3f m'%np.abs(h-H)[:,1].max())
        for part in('body','head','opacity'):
            if part not in q:continue
            x=q[part];pp=x['p']+x['w']@(H-h);o=np.argsort(-x['w'],1)[:,:4];ww=np.take_along_axis(x['w'],o,1);ww/=ww.sum(1,keepdims=True);o[ww==0]=0;name=k+part.capitalize()
            a=dict(POSITION=ac(f4(pp),5126,'VEC3',34962,True),NORMAL=ac(f4(x['n']/np.maximum(np.linalg.norm(x['n'],axis=1,keepdims=True),1e-6)),5126,'VEC3',34962),TEXCOORD_0=ac(f4(x['uv']),5126,'VEC2',34962),JOINTS_0=ac(o.astype('u1'),5121,'VEC4',34962),WEIGHTS_0=ac(f4(ww),5126,'VEC4',34962))
            nodes.append(dict(name=name,mesh=len(meshes),skin=0));made.append(len(nodes)-1);meshes.append(dict(name=name,primitives=[dict(attributes=a,indices=ac(x['t'].reshape(-1).astype('<u4'),5125,'SCALAR',34963),material=len(mats))]));mats.append(dict(name=name));print(name,len(x['t']))
            im=Image.open(glob.glob(RB+p+f'/Textures/*{part}_color*.tga')[0]);im=im.convert('RGBA' if part=='opacity' else 'RGB').resize((256,256) if part=='opacity' else (512,512) if part=='head' else (1024,1024),Image.LANCZOS);im.save(G+f'staff_{name.lower()}'+('.png' if part=='opacity' else '.jpg'),**({} if part=='opacity' else dict(quality=88)))
    js=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0]+made)],nodes=nodes,meshes=meshes,materials=mats,skins=[sk],accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(buf))])).encode();js+=b' '*(-len(js)%4)
    while len(buf)%4:buf.append(0)
    open(G+'staff.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf);print('MB',len(buf)/1e6)

if job=='referee': # sky-blue shirt, black shorts and socks, no sponsor: painted with the same brush as the players' kits
    from PIL import ImageDraw,ImageFont
    whole=open('/home/user/Bola27/art/athlete.py').read().split('\n');a=next(i for i,l in enumerate(whole) if l.startswith('def fill('));b=next(i for i,l in enumerate(whole) if l.startswith("kit('body_0.jpg'"))
    bt=np.array(Image.open(RB+'Professions/Sports_Male_02/Textures/m301_body_color.tga').convert('RGB'));exec('\n'.join(whole[a:b]))
    word=lambda *x,**k:None
    kit('body_5.jpg',(214,78,14),(232,96,26),(20,20,22),(.1,.1,.1),((6,84,54),(16,98,64)),((214,216,212),(236,238,234))) # home substitutes: orange bibs
    kit('body_6.jpg',(176,196,24),(196,214,40),(20,24,50),(.1,.1,.1),((190,164,96),(206,178,104)),((17,24,58),(25,35,78))) # away substitutes: lime bibs
    kit('body_4.jpg',(70,160,190),(96,186,214),(18,20,24),(.1,.1,.1),((16,17,20),(40,42,46)),((16,17,20),(40,42,46)))

if job=='fist': # the right hand closed round a flag's handle, as moves for the vertices of the footballer's own hand; plus where the handle runs
    # a hand closes the way a real one does: the handle lies slantwise across the palm, and each joint bends until its finger touches it
    p_='Professions/Sports_Male_02';code=src[src.index('def load('):src.index('body,BB=')];a0,B_=load(p_);a0=a0['body'];g=lambda f:B_['Bip01 R Finger'+f][0];w_=B_['Bip01 R Hand'][0]
    pn=np.cross(g('1')-w_,g('4')-w_);pn/=np.linalg.norm(pn);pn*=np.sign(pn@(g('02')-w_));kn=(g('1')+g('4'))/2;along=(kn-w_)/np.linalg.norm(kn-w_)
    HR=.0125;ax=g('1')-g('4');ax-=pn*(ax@pn);ax/=np.linalg.norm(ax);ax=ax*np.cos(.34)+np.cross(np.cross(ax,along),ax)/np.linalg.norm(np.cross(ax,along))*np.sin(.34);ax/=np.linalg.norm(ax);mid=kn+pn*(.0135+HR)-along*.006
    def off(a,b): # nearest a finger bone comes to the handle's middle line
        return min(np.linalg.norm(np.cross(a+(b-a)*t-mid,ax)) for t in np.linspace(0,1,15))
    BEND={}
    for f in range(1,5):
        P=[g(str(f)),g(f'{f}1'),g(f'{f}2')];d=P[2]-P[0];d/=np.linalg.norm(d);P.append(P[2]+d*.020);h=np.cross(d,pn);h/=np.linalg.norm(h);BEND[f]=[0,0,0]
        for q in range(3):
            for deg in range(0,(88,104,72)[q],2):
                R_=Ro.from_rotvec(h*np.radians(deg));T=[P[q]+R_.apply(x-P[q]) for x in P]
                if deg>10 and off(T[q]+(T[q+1]-T[q])*.35,T[q+1])<HR+(.0092,.0082,.0072)[q]:break
                BEND[f][q]=deg
            R_=Ro.from_rotvec(h*np.radians(BEND[f][q]));P=P[:q+1]+[P[q]+R_.apply(x-P[q]) for x in P[q+1:]]
        print('finger',f,'bends',BEND[f],'tip from handle',round(off(P[2],P[3]),4))
    code=code.replace('(14,26,18)[i]+(f-1)*4','BEND[f][i]');assert 'BEND' in code;exec(code);a1,B_=load(p_);a1=a1['body'];hd=a1['w'][:,IX['hand.R']]>.05;D=a1['p']-a0['p']
    tb=np.zeros(len(D)) # thumb folds over the fingers
    b0=g('0');q=a0['p']-b0;t1=g('02')-b0;tl=np.linalg.norm(t1);u=q@(t1/tl);far=np.linalg.norm(q-np.outer(u,t1/tl),axis=1);tb=np.clip(u/.02,0,1)*(far<.021)*hd*(np.linalg.norm(D,axis=1)<.002)
    R_=Ro.from_rotvec(np.cross(t1/tl,-(g('1')-g('4'))/np.linalg.norm(g('1')-g('4')))*.55).as_matrix();D+=(q@R_.T-q)*tb[:,None]
    b=open(G+'athlete.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def rd(i,k):
        c=j['accessors'][i];v=j['bufferViews'][c['bufferView']];return np.frombuffer(B,'<f4',c['count']*k,v.get('byteOffset',0)+c.get('byteOffset',0)).reshape(-1,k)
    at=next(m for m in j['meshes'] if m['name']=='Body')['primitives'][0]['attributes'];P1=rd(at['POSITION'],3);U1=rd(at['TEXCOORD_0'],2)
    from scipy.spatial import cKDTree
    h1=np.where((P1[:,0]<-.5)&(P1[:,1]<1.12))[0];hi=np.where(hd)[0];e,k=cKDTree(np.c_[a0['uv'][hi]*2,a0['p'][hi]]).query(np.c_[U1[h1]*2,P1[h1]]);print('hand vertices',len(h1),'worst match',e.max().round(3))
    dd=D[hi[k]];use=np.linalg.norm(dd,axis=1)>2e-4;root=H[IX['hand.R']];
    c_=mid-root;V=a0['p']+D;tt=a0['t'][hd[a0['t']].all(1)];w3=np.random.default_rng(1).dirichlet([1,1,1],25);sk=np.einsum('kj,njd->nkd',w3,V[tt]).reshape(-1,3);near=np.linalg.norm(np.cross(sk-mid,ax),axis=1);print('skin inside the handle %.1f%%, deepest %.4f'%(100*(near<HR).mean(),HR-near.min()))
    json.dump(dict(at=np.round(P1[h1][use],5).tolist(),by=np.round(dd[use],5).tolist(),centre=c_.round(4).tolist(),axis=ax.round(4).tolist(),palm=pn.round(4).tolist(),point=((kn-w_)/np.linalg.norm(kn-w_)).round(4).tolist()),open(G+'fist.json','w'));print(use.sum(),'move; centre',c_.round(3),'axis',ax.round(3),'palm',pn.round(3))
