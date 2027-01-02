# python3 tools/pack.py stage : a copy of the project for the app, everything in it packed as tight as it goes without losing anything. Needs python's brotli and numpy.
# The pictures: their own file where that gives the same dots, otherwise Godot's file through brotli (scripts/pic.gd opens both). The movements of the crowd: what changes, through brotli. The scenes: unpacked, because the app's own packing is the better one.
import sys,os,glob,re,struct,hashlib,subprocess,shutil
from concurrent.futures import ProcessPoolExecutor
import numpy as np,brotli
W=os.environ.get('WORK','/tmp/bola27');HERE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));os.chdir(HERE);KEEP=W+'/packed';PK=KEEP+'/now'
def tight(b): # brotli, remembered
    f=f'{KEEP}/{hashlib.md5(b).hexdigest()}.br'
    if not os.path.exists(f):
        with open(f+f'.{os.getpid()}.part','wb') as o:o.write(brotli.compress(b,quality=11,lgwin=24))
        os.replace(f+f'.{os.getpid()}.part',f)
    return open(f,'rb').read()
def phone(t):
    for k in ('path.etc2','path.astc','path'):
        m=re.search(r'^'+re.escape(k)+r'="res://(.*?)"',t,re.M)
        if m:return m[1]
def one(j):
    name,src=j
    if src.endswith('folk_moves.bin'):
        n,wide,rows,k=np.fromfile('assets/folk/folk.bin',np.int32,4);a=np.fromfile(src,np.uint16).reshape(-1,wide*4,4);m=np.where(a&0x8000,-(a.astype(np.int32)&0x7fff)-1,a.astype(np.int32))
        d=np.diff(m[...,:3].transpose(2,1,0),axis=2,prepend=0);d=(d+32768)%65536-32768;z=(((d<<1)^(d>>31))&0xffff).astype(np.uint16);v=np.concatenate([z.ravel(),a[...,3].T.ravel()]);b=(v&255).astype('u1').tobytes()+(v>>8).astype('u1').tobytes();h=b''
    else:b=open(src,'rb').read();h=b'V\0'
    open(f'{PK}/{name}.pk','wb').write(h+struct.pack('<I',len(b))+tight(b))
def main():
    S=sys.argv[1];os.makedirs(KEEP,exist_ok=True);shutil.rmtree(PK,True);os.makedirs(PK);G=[W+'/godot','--headless','--path','.','-s','tools/pack.gd','--']
    subprocess.run(G+['plain',PK],check=True,timeout=120,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    gone=set();J=[('folk+folk_moves.bin','assets/folk/folk_moves.bin')];gone.add('assets/folk/folk_moves.bin')
    for f in glob.glob('assets/**/*.import',recursive=True):
        t=open(f).read()
        if f=='assets/ui/poster.png.import':gone|=set(re.findall(r'res://(\.godot/imported/[^"]*)"',t));continue # the picture while the app starts: Godot reads it itself, before the game
        if 'type="CompressedTexture2D' not in t:continue
        if f in('assets/men/kit_color.png.import','assets/men/kit_normal.png.import'):gone|={f,f[:-7]}|set(re.findall(r'res://(\.godot/imported/[^"]*)"',t));continue # only art/ still draws from them: the men wear athlete_color and athlete_relief
        src=f[:-7];name=src[7:].replace('/','+');gone|={src,f}|{x for x in re.findall(r'res://(\.godot/imported/[^"]*)"',t)}
        if not os.path.exists(f'{PK}/{name}.pk'):J.append((name,phone(t)))
    with ProcessPoolExecutor(4) as e:list(e.map(one,sorted(J,key=lambda j:-os.path.getsize(j[1]))))
    R=[subprocess.Popen(G+['check',PK,str(i),'3'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True) for i in range(3)];out=''.join(p.communicate(timeout=150)[0] for p in R);L=[l for l in out.splitlines() if re.match('PACK|NOT|MISS|by|move',l)];print('\n'.join(L))
    if out.count(' 0 WRONG')!=3:sys.exit('something packed is not the same')
    def no(d,names):
        r=os.path.relpath(d,HERE);r='' if r=='.' else r+'/';return [n for n in names if r+n in gone or r+n in ('art','tools','build','.godot/editor') or n.endswith(('.cpp','.h','.sh')) or (r=='.godot/imported/' and '.s3tc.' in n)]
    shutil.copytree(HERE,S,ignore=no,dirs_exist_ok=True);os.makedirs(S+'/packed')
    open(S+'/assets/ui/poster.png.import','w').write('[remap]\n\nimporter="keep"\n')
    x=open(S+'/export_presets.cfg').read();assert 'exclude_filter="art/*' in x;open(S+'/export_presets.cfg','w').write(x.replace('exclude_filter="art/*','exclude_filter="assets/ui/poster.png, art/*',1)) # it goes in by itself
    for f in glob.glob(PK+'/*.pk'):shutil.copy(f,S+'/packed')
    for f in glob.glob('assets/**/*.glb.import',recursive=True): # the scenes
        t=open(f).read();d=re.search(r'^path="res://(.*?)"',t,re.M)
        q=f'{PK}/{os.path.basename(f)[:-7]}.scn'
        if d and os.path.exists(q) and os.path.exists(f'{S}/{d[1]}'):
            shutil.copy(q,f'{S}/{d[1]}');m=f'{S}/{d[1][:-4]}.md5';x=open(m).read();open(m,'w').write(re.sub('dest_md5="[^"]*"','dest_md5="%s"'%hashlib.md5(open(q,'rb').read()).hexdigest(),x))
    print('packed',len(glob.glob(PK+'/*.pk')),'things,',round(sum(os.path.getsize(f) for f in glob.glob(PK+'/*.pk'))/1e6,1),'MB')
if __name__=='__main__':main()
