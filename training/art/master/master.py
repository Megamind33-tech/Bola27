# The master footballer: one athletic man of 1.80 m, and the skeleton every player will have. Units: metres, y up, facing +z, his left is +x.
# Body, joint positions and first skin weights are MakeHuman's (CC0). What is made here: his build, his proportions (fitted to measured men),
# the skeleton (Godot's humanoid names, legs on the hips, arms on the chest, hinges that bend about one clean axis, twist bones), and the weights for it.
# python3 master.py <makehuman/data folder> <out.npz>
import json,os,re,sys,numpy as np
STATURE=1.80
# joint centre to joint centre, as a share of stature: 100 young athletic men, de Leva 1996 (after Zatsiorsky)
MEN=dict(upper_arm=.2817/1.741,forearm=.2689/1.741,thigh=.4222/1.741,shank=.4340/1.741)
HIPS=.183 # hip joint to hip joint, metres (Bell 1990: about 0.72 of the breadth of the pelvis bones, 25 cm)
SIDES=(('Left','.L'),('Right','.R'))
FINGERS=dict(Thumb=('Metacarpal','Proximal','Distal'),Index=('Proximal','Intermediate','Distal'),Middle=('Proximal','Intermediate','Distal'),Ring=('Proximal','Intermediate','Distal'),Little=('Proximal','Intermediate','Distal'))

def obj(p):
    v,vt,f,ft,g=[],[],[],[],[];cur=''
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t:continue
        if t[0]=='v':v.append([float(x) for x in t[1:4]])
        elif t[0]=='vt':vt.append([float(x) for x in t[1:3]])
        elif t[0]=='g':cur=l[2:].strip()
        elif t[0]=='f':q=[x.split('/') for x in t[1:]];f.append([int(x[0])-1 for x in q]);ft.append([int(x[1])-1 for x in q]);g.append(cur)
    return np.array(v),np.array(vt),f,ft,np.array(g)

class Man:
    def __init__(s,data):
        s.D=data;s.V0,s.UV,s.F,s.FT,s.G=obj(data+'/3dobjs/base.obj');s.T={};s.sk=json.load(open(data+'/rigs/default.mhskel'));s.mw=json.load(open(data+'/rigs/default_weights.mhw'))['weights']
        s.body=np.array([i for i,g in enumerate(s.G) if g=='body']);s.nb=max(max(s.F[i]) for i in s.body)+1
    def t(s,n):
        if n not in s.T:
            d=np.zeros_like(s.V0)
            for l in open(f'{s.D}/targets/{n}.target'):
                if l[0]!='#' and l.strip():a=l.split();d[int(a[0])]=[float(x) for x in a[1:4]]
            s.T[n]=d
        return s.T[n]
    def file(s,n,w): # the target that pushes a slider this way
        for up,down in (('-incr','-decr'),('-up','-down'),('-out','-in'),('-forward','-backward'),('','')):
            if os.path.exists(f'{s.D}/targets/{n}{up}.target'):return n+(up if w>0 else down)
        raise KeyError(n)
    def shape(s,k): # signed sliders: + the incr target, - the decr one
        v=s.V0.copy();M='macrodetails/'
        for r,w in k['race'].items():v+=w*s.t(f'{M}{r}-male-young')
        m,a=k['muscle'],k['lean']
        for x,w in (('averagemuscle',1-m),('maxmuscle',m)):
            for y,u in (('minweight',a),('averageweight',1-a)):
                v+=w*u*s.t(f'{M}universal-male-young-{x}-{y}');v+=k['ideal']*w*u*s.t(f'{M}proportions/male-young-{x}-{y}-idealproportions')
        for n,w in k['more'].items():
            if w:
                for q in ((n,n.replace('/l-','/r-')) if '/l-' in n else (n,)):v+=abs(w)*s.t(s.file(q,w))
        low=v[:s.nb,1].min();v=v-[0,low,0];c=STATURE/v[:s.nb,1].max();return v*c
    def joint(s,v,n):return v[s.sk['joints'][n]].mean(0)
    def at(s,v,b,end='head'):
        p=s.joint(v,s.sk['bones'][b][end])
        if end=='head' and b[:10]=='upperleg01':p=p*[HIPS/2/abs(p[0]),1,1] # the ball of the hip: MakeHuman has it at the side of the thigh
        if end=='head' and b[:10]=='upperarm01':p=p-[np.sign(p[0])*.014,0,0] # the ball of the shoulder is under the bone one can feel, not in the muscle
        return p
    def lengths(s,v):
        A=s.at;d=lambda a,b:float(np.linalg.norm(A(v,a)-A(v,b)))/STATURE
        return dict(upper_arm=d('upperarm01.L','lowerarm01.L'),forearm=d('lowerarm01.L','wrist.L'),thigh=d('upperleg01.L','lowerleg01.L'),shank=d('lowerleg01.L','foot.L'))

# his own face, nobody's in particular
FACE={'head/head-rectangular':.25,'head/head-square':.12,'head/head-fat':-.35,'head/head-scale-horiz':-.12,'head/head-back-scale-depth':.15,'cheek/l-cheek-bones':.45,'cheek/l-cheek-inner':-.2,'cheek/l-cheek-volume':-.35,'chin/chin-width':.12,'chin/chin-bones':.35,'chin/chin-prominent':.2,'chin/chin-height':.1,
    'nose/nose-width1':-.1,'nose/nose-width3':-.25,'nose/nose-hump':.1,'nose/nose-base':.15,'nose/nose-scale-vert':.1,'mouth/mouth-lowerlip-volume':.15,'mouth/mouth-upperlip-volume':.1,'mouth/mouth-scale-horiz':.1,'mouth/mouth-cupidsbow':.3,
    'eyes/l-eye-height2':-.12,'eyes/l-eye-scale':-.1,'eyes/l-eye-corner2':.15,'forehead/forehead-scale-vert':.1,'neck/neck-scale-horiz':.25,'neck/neck-scale-depth':.15,'ears/l-ear-scale':-.15,'ears/l-ear-wing':-.3}
SLIDE=dict(upper_arm='measure/measure-upperarm-length',forearm='measure/measure-lowerarm-length',thigh='measure/measure-upperleg-height',shank='measure/measure-lowerleg-height')
def build(data):
    """his build: strong thighs and calves, lean waist, no body builder's chest"""
    m=Man(data);k=dict(race=dict(caucasian=.35,african=.65),muscle=.82,lean=.6,ideal=.35,more={'measure/measure-thigh-circ':.12,'measure/measure-calf-circ':.15,'measure/measure-waist-circ':-.1,**FACE})
    for _ in range(12): # his proportions
        v=m.shape(k);L=m.lengths(v);e={q:MEN[q]-L[q] for q in MEN}
        if max(map(abs,e.values()))<2e-4:break
        J=np.zeros((4,4));Q=list(MEN)
        for j,q in enumerate(Q):
            o=dict(k['more']);o[SLIDE[q]]=o.get(SLIDE[q],0)+.1;l=m.lengths(m.shape(dict(k,more=o)));J[:,j]=[(l[r]-L[r])/.1 for r in Q]
        for q,x in zip(Q,np.linalg.solve(J,[e[r] for r in Q])):k['more'][SLIDE[q]]=float(np.clip(k['more'].get(SLIDE[q],0)+x,-1.5,1.5))
    v=m.shape(k);v[:,0]-=(v[:m.nb,0].max()+v[:m.nb,0].min())/2;return m,v,k

def skeleton(m,v):
    """[(name, parent, where it turns, where it points)]"""
    a=lambda b,e='head':m.at(v,b,e);B=[('Root',None,np.zeros(3),np.array([0,.1,0])),('Hips','Root',None,None)]
    hl,hr=a('upperleg01.L'),a('upperleg01.R');mid=(hl+hr)/2;p=mid+[0,.025,0]
    sp=[a('spine05'),a('spine03'),a('spine02'),a('neck01'),a('head')];sp=[np.array([0,x[1],x[2]]) for x in sp];sp[0]=np.array([0,mid[1]+.105,sp[0][2]]);p=np.array([0,p[1],p[2]])
    B[1]=('Hips','Root',p,sp[0]);top=np.array([0,v[:m.nb,1].max(),sp[4][2]])
    B+=[('Spine','Hips',sp[0],sp[1]),('Chest','Spine',sp[1],sp[2]),('UpperChest','Chest',sp[2],sp[3]),('Neck','UpperChest',sp[3],sp[4]),('Head','Neck',sp[4],top)]
    j=a('jaw');jt=a('jaw','tail');B+=[('Jaw','Head',np.array([0,j[1],j[2]]),np.array([0,jt[1],jt[2]]))]
    for S,x in SIDES:
        B.append((S+'Eye','Head',a('eye'+x),a('eye'+x)+[0,0,.03]))
    for S,x in SIDES:
        sh,el,wr=a('upperarm01'+x),a('lowerarm01'+x),a('wrist'+x);kn=a('finger3-1'+x)
        B+=[(S+'Shoulder','UpperChest',a('clavicle'+x),sh),(S+'UpperArm',S+'Shoulder',sh,el),(S+'UpperArmTwist',S+'UpperArm',sh,sh+(el-sh)*.5),(S+'UpperArmTwist2',S+'UpperArm',sh+(el-sh)*.5,el),(S+'LowerArm',S+'UpperArm',el,wr),(S+'LowerArmTwist2',S+'LowerArm',el+(wr-el)*.5,wr),(S+'LowerArmTwist',S+'LowerArm',el+(wr-el)*.9,wr),(S+'ElbowHalf',S+'LowerArm',el,el+(wr-el)*.2),(S+'Hand',S+'LowerArm',wr,kn)]
        for i,(f,parts) in enumerate(FINGERS.items(),1):
            for q,part in enumerate(parts,1):B.append((S+f+part,S+'Hand' if q==1 else S+f+parts[q-2],a(f'finger{i}-{q}'+x),a(f'finger{i}-{q}'+x,'tail')))
    for S,x in SIDES:
        h,k,f=a('upperleg01'+x),a('lowerleg01'+x),a('foot'+x);sole=v[:m.nb][np.abs(v[:m.nb,0]-f[0])<.06];sole=sole[sole[:,1]<.03];ball=np.array([(a('toe1-1'+x)[0]*.55+a('toe5-1'+x)[0]*.45),.022,a('toe1-1'+x)[2]*.6+a('toe5-1'+x)[2]*.4]);tip=np.array([ball[0],.015,sole[:,2].max()])
        B+=[(S+'UpperLeg','Hips',h,k),(S+'UpperLegTwist',S+'UpperLeg',h,h+(k-h)*.5),(S+'HipHalf',S+'UpperLeg',h,h+(k-h)*.2),(S+'LowerLeg',S+'UpperLeg',k,f),(S+'KneeHalf',S+'LowerLeg',k,k+(f-k)*.2),(S+'Foot',S+'LowerLeg',f,ball),(S+'Toes',S+'Foot',ball,tip)]
    return B

def axes(B):
    """each bone's own directions: y along it, x the hinge. Knees and elbows bend about x and nothing else; both sides are mirror images"""
    P={n:(h,t) for n,_,h,t in B};u=lambda a:a/np.linalg.norm(a);R={}
    for n,_,h,t in B:
        y=u(t-h);x=np.array([1.,0,0])
        S=n[:4] if n.startswith('Left') else 'Right' if n.startswith('Right') else ''
        if re.search('UpperArm|LowerArm|Shoulder|Elbow',n):
            a,b=P[S+'UpperArm'];c=P[S+'LowerArm'][1];x=np.cross(b-a,c-b);x=u(x) # so that a turn forward about x bends the elbow, on both sides
        elif re.search('Hand$',n) or any(f in n for f in FINGERS):
            i,l=P[S+'IndexProximal'][0],P[S+'LittleProximal'][0];x=u(l-i);w=P[S+'Hand'][0];palm=P[S+'ThumbDistal'][0]-(w+P[S+'IndexProximal'][0])/2 # across the knuckles; a turn forward closes the hand
            if 'Thumb' in n:palm=l-P[S+'ThumbProximal'][0];x=np.cross(y,palm)
            x=x-y*x.dot(y);x=x if np.cross(x,y).dot(palm)>0 else -x
        elif re.search('Leg|Hip.|Knee',n) and n!='Hips':
            a,b=P[S+'UpperLeg'];c=P[S+'LowerLeg'][1];out=u(c-a);x=u(np.cross(np.cross(out,[1.,0,0]),out)) # straight across, square to the whole leg
        x=u(x-y*x.dot(y));R[n]=np.stack([x,y,np.cross(x,y)],1)
    return R

def weights(m,v,B):
    """MakeHuman's weights gathered on to these bones; at most four a point"""
    ix={b[0]:i for i,b in enumerate(B)};P={n:(h,t) for n,_,h,t in B};W=np.zeros((len(v),len(B)));mp={}
    def to(b):
        S,x=('Left','.L') if b.endswith('.L') else ('Right','.R') if b.endswith('.R') else ('','');n=b[:-2] if S else b
        if n in('root','pelvis'):return 'Hips'
        if n in('spine05','spine04'):return 'Spine'
        if n=='spine03':return 'Chest'
        if n in('spine02','spine01','breast'):return 'UpperChest'
        if n in('neck01','neck02'):return 'Neck'
        if n in('clavicle','shoulder01'):return S+'Shoulder'
        if n in('upperarm01','upperarm02'):return S+'UpperArm'
        if n in('lowerarm01','lowerarm02'):return S+'LowerArm'
        if n=='wrist' or n.startswith('metacarpal'):return S+'Hand'
        if n in('upperleg01','upperleg02'):return S+'UpperLeg'
        if n in('lowerleg01','lowerleg02'):return S+'LowerLeg'
        if n=='foot':return S+'Foot'
        if n.startswith('toe'):return S+'Toes'
        g=re.match(r'finger(\d)-(\d)',n)
        if g:f=list(FINGERS)[int(g[1])-1];return S+f+FINGERS[f][int(g[2])-1]
        if n=='eye':return S+'Eye'
        if n=='jaw' or n.startswith('tongue') or n in('oris04','oris06','oris07') or n.startswith(('oris04','oris06','oris07')):return 'Jaw'
        return 'Head'
    for b,l in m.mw.items():
        if l:a=np.array(l);np.add.at(W[:,ix[to(b)]],a[:,0].astype(int),a[:,1])
    def share(bone,steps): # the skin of a long bone is handed from one twist bone to the next along it
        h,t=P[bone];d=t-h;q=np.clip(((v-h)@d)/(d@d),0,1);w=W[:,ix[bone]].copy();W[:,ix[bone]]=0;at=[a for a,_ in steps]
        for i,(_,b) in enumerate(steps):y=np.zeros(len(steps));y[i]=1;W[:,ix[b]]+=w*np.interp(q,at,y)
    for S,_ in SIDES:
        share(S+'UpperArm',[(.0,S+'UpperArmTwist'),(.45,S+'UpperArmTwist2'),(.9,S+'UpperArm')]);share(S+'LowerArm',[(.1,S+'LowerArm'),(.55,S+'LowerArmTwist2'),(.95,S+'LowerArmTwist')]);share(S+'UpperLeg',[(.05,S+'UpperLegTwist'),(.9,S+'UpperLeg')])
    def half(joint,above,below): # skin shared by the two sides of a joint goes to a bone that turns half as far: it keeps its fullness when the joint is bent
        a=sum(W[:,ix[b]] for b in above);b=sum(W[:,ix[c]] for c in below);m=np.minimum(a,b)
        for g,t in ((above,a),(below,b)):
            for c in g:W[:,ix[c]]*=np.where(t>0,1-m/np.maximum(t,1e-9),1)
        W[:,ix[joint]]+=2*m
    for S,_ in SIDES:half(S+'HipHalf',['Hips'],[S+'UpperLegTwist']);half(S+'KneeHalf',[S+'UpperLeg'],[S+'LowerLeg']);half(S+'ElbowHalf',[S+'UpperArm'],[S+'LowerArm'])
    r=np.argsort(np.argsort(-W,1,kind='stable'),1);W[r>3]=0;W[W<.004]=0;s=W.sum(1,keepdims=True);W[s[:,0]==0,ix['Head']]=1;return W/W.sum(1,keepdims=True)

if __name__=='__main__':
    m,v,k=build(sys.argv[1]);B=skeleton(m,v);R=axes(B);W=weights(m,v,B);n=m.nb
    tri=[];tuv=[]
    for i in m.body:
        f,t=m.F[i],m.FT[i]
        for j in range(1,len(f)-1):tri.append([f[0],f[j],f[j+1]]);tuv.append([t[0],t[j],t[j+1]])
    names=[b[0] for b in B];np.savez_compressed(sys.argv[2],V=v[:n],Vall=v,Wall=W.astype(np.float32),tri=np.array(tri),tuv=np.array(tuv),UV=m.UV,W=W[:n],names=names,parent=[names.index(b[1]) if b[1] else -1 for b in B],head=np.array([b[2] for b in B]),tail=np.array([b[3] for b in B]),axes=np.array([R[q] for q in names]))
    print('MASTER',n,'points',len(tri),'triangles',len(B),'bones; sliders',{a.split('/')[-1]:round(b,2) for a,b in k['more'].items()});print({a:'%.3f of %.3f'%(b,MEN[a]) for a,b in m.lengths(v).items()})
