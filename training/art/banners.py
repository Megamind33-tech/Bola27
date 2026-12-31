# Home-made banners for the rail in front of the stands. <python with PIL, numpy> banners.py <font.ttf> <banners.png>
import sys,numpy as np;from PIL import Image,ImageDraw,ImageFont
B=(18,42,110);W=(232,232,226);Y=(228,190,40);R=(168,18,22);K=(18,18,22)
T=[('BLUE TILL THE END',B,W),('WE SING FOR YOU',W,B),('NORTH STAND',Y,K),('ALWAYS  AND  EVERYWHERE',B,Y),('ONE TOWN  ONE TEAM',W,K),('THE TWELFTH MAN',K,W),('RED ON TOUR',R,W),('FAR FROM HOME  NEVER QUIET',W,R)]
o=Image.new('RGB',(1024,1024))
for i,(t,g,c) in enumerate(T):
    m=Image.new('RGB',(1024,128),g);d=ImageDraw.Draw(m);s=100
    while d.textlength(t,font=ImageFont.truetype(sys.argv[1],s))>900:s-=2
    f=ImageFont.truetype(sys.argv[1],s);b=d.textbbox((0,0),t,font=f);d.text((512-(b[0]+b[2])/2,64-(b[1]+b[3])/2),t,font=f,fill=c)
    if i%2:d.rectangle((0,0,1023,9),fill=c);d.rectangle((0,118,1023,127),fill=c)
    a=np.asarray(m).astype(float);y,x=np.mgrid[0:128,0:1024];r=np.random.RandomState(i);p=r.rand(4)*6
    sag=(6*np.sin(x/90+p[0])+4*np.sin(x/37+p[1])).astype(int);a=a[np.clip(y+sag,0,127),x] # cloth hangs and folds
    fold=1+.10*np.sin(x/23+p[2]+y/60)+.08*np.sin(x/61+p[3])-.10*(y/128);o.paste(Image.fromarray(np.clip(a*fold[...,None],0,255).astype('u1')),(0,i*128))
o.save(sys.argv[2])
