# Many short sounds in one file, with the place of each: a file of its own for every word would be mostly headers.
import os,subprocess,numpy as np
def pack(files,out,q=1,rate=24000,gap=.16,R=24000):
    o=[];at=[];n=0;g=np.zeros(int(gap*R),'<f4')
    for f in files:x=np.fromfile(f,'<f4');at.append([round(n/R,3),round(len(x)/R,3)]);o+=[x,g];n+=len(x)+len(g)
    os.makedirs(os.path.dirname(out),exist_ok=True);subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac','1','-ar',str(R),'-i','-','-ar',str(rate),'-map_metadata','-1','-c:a','libvorbis','-q:a',str(q),out],input=np.concatenate(o).tobytes(),check=True);print(out,round(n/R),'s',os.path.getsize(out)//1000,'kB');return at
