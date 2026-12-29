import json,urllib.request as u,concurrent.futures as c,os
H={'User-Agent':'asset-fetch/1.0'}
g=lambda x:u.urlopen(u.Request(x,headers=H),timeout=120).read()
jobs=[]
for a in ['kloofendal_48d_partly_cloudy_puresky']:
    f=json.loads(g(f'https://api.polyhaven.com/files/{a}'));jobs.append((f['hdri']['4k']['hdr']['url'],f'src/sky.hdr'))
for a,n in [('concrete_floor_worn_001','tread'),('concrete_wall_008','wall'),('brushed_concrete','cast')]:
    f=json.loads(g(f'https://api.polyhaven.com/files/{a}'))
    for k,s in [('Diffuse','col'),('nor_gl','nor'),('Rough','rgh')]:
        jobs.append((f[k]['2k']['jpg']['url'],f'src/{n}_{s}.jpg'))
def d(j): open(j[1],'wb').write(g(j[0])); return j[1],os.path.getsize(j[1])
for r in c.ThreadPoolExecutor(6).map(d,jobs): print(r)
