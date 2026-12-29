import json,struct,numpy as np
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(f):
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),b[28+n:]
def acc(j,B,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);n=NC[a['type']];d=np.dtype(CT[a['componentType']]);s=v.get('byteStride',0)
    if s and s!=d.itemsize*n:return np.stack([np.frombuffer(B,d,n,o+k*s) for k in range(a['count'])])
    return np.frombuffer(B,d,a['count']*n,o).reshape(a['count'],n) if n>1 else np.frombuffer(B,d,a['count'],o)
