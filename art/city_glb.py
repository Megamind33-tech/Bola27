import json,struct,glob,io,sys
import numpy as np
from PIL import Image
C={5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=np.dtype('<'+C[a['componentType']]); k=N[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride',0) or t.itemsize*k
        return np.ndarray((a['count'],k),t,d,o,(s,t.itemsize)).astype('f8' if t.kind=='f' else 'i8')
    def img(m):
        p=j['materials'][m].get('pbrMetallicRoughness',{}); x=p.get('baseColorTexture') or j['materials'][m].get('extensions',{}).get('KHR_materials_pbrSpecularGlossiness',{}).get('diffuseTexture') or j['materials'][m].get('emissiveTexture')
        if not x: return None
        i=j['images'][j['textures'][x['index']]['source']]; v=j['bufferViews'][i['bufferView']]; o=v.get('byteOffset',0); return Image.open(io.BytesIO(d[o:o+v['byteLength']]))
    out=[]
    def walk(n,M):
        q=j['nodes'][n]; L=np.eye(4)
        if 'matrix' in q: L=np.array(q['matrix']).reshape(4,4).T
        else:
            x,y,z,w=q.get('rotation',[0,0,0,1]); R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); L[:3,:3]=R*np.array(q.get('scale',[1,1,1])); L[:3,3]=q.get('translation',[0,0,0])
        M=M@L
        if 'mesh' in q:
            for p in j['meshes'][q['mesh']]['primitives']:
                A=p['attributes']; P=acc(A['POSITION'])@M[:3,:3].T+M[:3,3]; U=acc(A['TEXCOORD_0']) if 'TEXCOORD_0' in A else np.zeros((len(P),2)); I=acc(p['indices']).ravel() if 'indices' in p else np.arange(len(P)); out.append((P,U,I,img(p.get('material',0))))
        for c in q.get('children',[]): walk(c,M)
    for r in j['scenes'][j.get('scene',0)]['nodes']: walk(r,np.eye(4))
    return out
if __name__=='__main__':
    for f in sorted(glob.glob('raw/*.glb')):
        for P,U,I,m in load(f): print(f[4:10],(P.max(0)-P.min(0)).round(2),'uv',U.min(0).round(2),U.max(0).round(2),len(I)//3,m and (m.size,m.mode))
