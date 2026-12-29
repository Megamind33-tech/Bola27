from PIL import Image,ImageDraw,ImageFont
import urllib.request,os
F={'a':'ofl/archivoblack/ArchivoBlack-Regular.ttf','b':'ofl/anton/Anton-Regular.ttf','c':'ofl/racingsansone/RacingSansOne-Regular.ttf','d':'ofl/poppins/Poppins-SemiBold.ttf'}
for k,p in F.items():
    if not os.path.exists(f'src/{k}.ttf'): urllib.request.urlretrieve('https://raw.githubusercontent.com/google/fonts/main/'+p,f'src/{k}.ttf')
ADS=[('BOLA27','c',(6,44,27),(255,255,255)),('zambara tea','d',(196,30,18),(255,238,214)),('NORTHLINE RAIL','a',(8,26,64),(255,255,255)),('okavo','d',(250,250,248),(14,92,58)),('KITE & HOLLOW','b',(16,16,18),(247,184,40)),('MERIDIAN TOOLS','a',(240,96,16),(12,12,14))]
im=Image.new('RGB',(2048,1536))
for i,(t,f,bg,fg) in enumerate(ADS):
    a=Image.new('RGB',(2048,256),bg);d=ImageDraw.Draw(a);n=1 if len(t)>9 else 2
    for j in range(n):
        s=150 if n==2 else 160;ft=ImageFont.truetype(f'src/{f}.ttf',s)
        d.text((2048*(j+.5)/n,128),t,fg,font=ft,anchor='mm')
    im.paste(a,(0,256*i))
im.save('src/ads.png')
