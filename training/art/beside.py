# art/beside.py <before> <after> <out> <prefix, as 7_> : the pictures of tools/compare.gd from two versions, the old above the new
import sys,os
from PIL import Image,ImageDraw
a,b,o,k=sys.argv[1:5];os.makedirs(o,exist_ok=True)
SHEETS={'body':['front','side','back'],'face':['face','profile','chest'],'detail':['knees','calves','hand','boots'],'run':[f'run{i}' for i in range(6)],'dribble':[f'dribble{i}' for i in range(6)],'shot':[f'shot{i}' for i in range(6)]}
for n,l in SHEETS.items():
    P=[[Image.open(f'{d}/{k}{x}.png').convert('RGB') for x in l] for d in(a,b)];w,h=P[0][0].size;s=min(1,2100/(w*len(l)));w,h=int(w*s),int(h*s);S=Image.new('RGB',(w*len(l),h*2+4),'white')
    for r in(0,1):
        for c,p in enumerate(P[r]):S.paste(p.resize((w,h),Image.LANCZOS),(c*w,r*(h+4)))
        ImageDraw.Draw(S).text((8,r*(h+4)+6),['BEFORE','AFTER'][r],fill='yellow',font_size=22)
    S.save(f'{o}/{k}{n}.jpg',quality=90)
