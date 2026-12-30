# The app's icon: python3 art/icon.py   writes game/icon.png and the two layers Android puts together (game/icon_front.png, game/icon_back.png)
import os;from PIL import Image,ImageDraw,ImageFont
G=os.path.dirname(os.path.abspath(__file__))+'/../game/';F=lambda s:ImageFont.truetype(G+'assets/ui/BarlowCondensed-Bold.ttf',s);N=1728
def back():
    i=Image.new('RGBA',(N,N),(8,60,34,255));d=ImageDraw.Draw(i)
    for k in range(0,N,N//4):d.rectangle((k,0,k+N//8-1,N),fill=(11,72,41,255)) # mown stripes, the halfway line and the centre circle
    c=(255,255,255,46);o=Image.new('RGBA',(N,N));e=ImageDraw.Draw(o);e.line((0,N/2,N,N/2),fill=c,width=20);r=N*.36;e.ellipse((N/2-r,N/2-r,N/2+r,N/2+r),outline=c,width=20);return Image.alpha_composite(i,o)
def front(): # inside the middle two thirds, which every phone's mask leaves whole
    i=Image.new('RGBA',(N,N));d=ImageDraw.Draw(i);d.text((N/2,N*.455),'27',font=F(900),fill='white',anchor='mm');w=N*.20;y=N*.695;d.rounded_rectangle((N/2-w,y-78,N/2+w,y+78),24,fill=(255,196,30,255));d.text((N/2,y),'BOLA',font=F(170),fill=(6,40,24,255),anchor='mm');return i
b,f=back(),front();b.resize((432,432),3).save(G+'icon_back.png');f.resize((432,432),3).save(G+'icon_front.png');c=N//6;Image.alpha_composite(b,f).crop((c,c,N-c,N-c)).resize((256,256),3).save(G+'icon.png')
