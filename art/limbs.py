# Gives him a footballer's reach: the scanned body has short legs for its height (hip 49% of it; people stand nearer 52%, Winter's body segment
# table), so thighs, shins and arms are stretched along their own bones, in the bodies, the clothes, the skeleton and the height of the hips in
# every recording. Runs after kit.py; player.gd SIZE brings the whole man back to his height.   python3 art/limbs.py
import json,struct,os;import numpy as np;from glb import load,acc
OUT=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/athlete/';KL,KA=1.09,1.07
j,B=load(OUT+'athlete.glb')
if j['asset'].get('extras',{}).get('limbs'):raise SystemExit('already done')
B=bytearray(B);JI=j['skins'][0]['joints'];BN=[j['nodes'][i]['name'] for i in JI];par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])};H=np.zeros((21,3))
for k,i in enumerate(JI):H[k]=np.array(j['nodes'][i].get('translation',[0]*3))+(H[JI.index(par[i])] if par.get(i) in JI else 0)
ix=BN.index;D=np.zeros((21,3));ST={}
for s in 'LR':
    for chain,k in((('thigh_','shin_','foot_','toe_'),KL),(('uparm_','loarm_','hand_'),KA)):
        for a,b in zip(chain,chain[1:]):
            v=H[ix(b+s)]-H[ix(a+s)];go=k if b!='toe_' else 1;D[ix(b+s)]=D[ix(a+s)]+v*(go-1);ST[ix(a+s)]=(H[ix(a+s)],v,go-1)
up=-D[ix('foot_L')][1];print('legs +%.3f m'%up);D[:,1]+=up
def put(i,a):
    A=j['accessors'][i];v=j['bufferViews'][A['bufferView']];o=v.get('byteOffset',0)+A.get('byteOffset',0);a=np.asarray(a,'<f4');n=a.reshape(len(a),-1).shape[1];s=v.get('byteStride',0) or 4*n
    for k in range(len(a)):B[o+k*s:o+k*s+4*n]=a[k].tobytes()
    if 'min' in A:f=a.reshape(len(a),-1);A['min']=f.min(0).tolist();A['max']=f.max(0).tolist()
seen=set()
for m in j['meshes']:
    for p in m['primitives']:
        i=p['attributes']['POSITION']
        if i in seen:continue
        seen.add(i);P=acc(j,bytes(B),i).astype(float);J=acc(j,bytes(B),p['attributes']['JOINTS_0']);W=acc(j,bytes(B),p['attributes']['WEIGHTS_0']);out=P*0;sw=W.sum(1,keepdims=True)
        for c in range(4):
            q=D[J[:,c]].copy()
            for b,(a,v,g) in ST.items():
                h=J[:,c]==b;t=np.clip((P[h]-a)@v/(v@v),0,1);q[h]+=t[:,None]*v*g
            out+=W[:,c:c+1]/sw*(P+q)
        put(i,out)
N=H+D
for k,i in enumerate(JI):j['nodes'][i]['translation']=(N[k]-(N[JI.index(par[i])] if par.get(i) in JI else 0)).tolist()
ib=j['skins'][0]['inverseBindMatrices'];M=np.tile(np.eye(4),(21,1,1));M[:,3,:3]=-N;put(ib,M.reshape(21,16))
F=lambda y:y+(y-H[ix('foot_L')][1])*(up/(H[0,1]-H[ix('foot_L')][1]));done=set()
for a in j['animations']:
    for c in a['channels']:
        if c['target']['path']=='translation':
            o=a['samplers'][c['sampler']]['output']
            if o in done:continue
            done.add(o);v=acc(j,bytes(B),o).copy();v[:,1]=F(v[:,1]);put(o,v)
j['asset'].setdefault('extras',{})['limbs']=1;s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4);open(OUT+'athlete.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(s)+len(B))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(B),0x4E4942)+bytes(B))
m=json.load(open(OUT+'moves.json'))
if not m.get('_limbs'):
    a=np.fromfile(OUT+'moves.bin','<f4').reshape(-1,87);a[:,1]=F(a[:,1]);a.tofile(OUT+'moves.bin');m['_limbs']={"at":0,"n":1};json.dump(m,open(OUT+'moves.json','w'),separators=(',',':'))
