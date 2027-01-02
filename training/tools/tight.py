# python3 tools/tight.py in.apk out.apk : the same app, with every file in it that gains by it packed by zopfli (slow here, no slower to open on the phone). It has to be aligned and signed afterwards. Needs python's zopfli.
import sys,os,zipfile,hashlib,zlib
from concurrent.futures import ProcessPoolExecutor
import zopfli.zlib
KEEP=os.environ.get('WORK','/tmp/bola27')+'/packed'
def tight(b):
    f=f'{KEEP}/{hashlib.md5(b).hexdigest()}.z'
    if not os.path.exists(f):
        with open(f+f'.{os.getpid()}.part','wb') as o:o.write(zopfli.zlib.compress(b,numiterations=5)[2:-4])
        os.replace(f+f'.{os.getpid()}.part',f)
    d=open(f,'rb').read();assert zlib.decompress(d,-15)==b;return d
class Done: # what zipfile takes for a packer
    def __init__(s,d):s.d=d
    def compress(s,b):return b''
    def flush(s):return s.d
def main():
    z=zipfile.ZipFile(sys.argv[1]);L=[i for i in z.infolist() if not (i.filename.startswith('META-INF/') and i.filename.endswith(('.SF','.RSA','.DSA','.EC','MANIFEST.MF')))]
    names=[i.filename for i in L];assert len(names)==len(set(names)),'the same file twice: '+str({n for n in names if names.count(n)>1})
    os.makedirs(KEEP,exist_ok=True);B=[z.read(i) for i in L];want=[k for k,i in enumerate(L) if i.file_size>200 and i.filename!='resources.arsc' and not i.filename.endswith(('.pk','.sample'))];want.sort(key=lambda k:-len(B[k]))
    with ProcessPoolExecutor(4) as e:P=dict(zip(want,e.map(tight,[B[k] for k in want],chunksize=1)))
    real=zipfile._get_compressor;o=zipfile.ZipFile(sys.argv[2],'w')
    for k,i in enumerate(L):
        n=zipfile.ZipInfo(i.filename,(1980,1,1,0,0,0));n.external_attr=i.external_attr;small=k in P and len(P[k])<len(B[k])*.97;n.compress_type=8 if small else 0
        zipfile._get_compressor=(lambda *a,d=P[k]:Done(d)) if small else real
        o.writestr(n,B[k],compress_type=n.compress_type)
    zipfile._get_compressor=real;o.close();a=zipfile.ZipFile(sys.argv[2]);assert a.testzip() is None and all(a.read(i.filename)==b for i,b in zip(L,B));print('tight',os.path.getsize(sys.argv[1]),'->',os.path.getsize(sys.argv[2]))
if __name__=='__main__':main()
