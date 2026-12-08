"""يرسم أيقونة التطبيق بأحجام أندرويد المختلفة: طريق ذهبي نحو قبة، وعملة."""
import sys, os
from PIL import Image, ImageDraw
def draw(n):
    S=n*4; im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
    r=S*0.22
    # خلفية: سماء متدرجة داخل مربع مستدير
    sky=Image.new('RGBA',(S,S)); sd=ImageDraw.Draw(sky)
    for y in range(S):
        t=y/S; c=(int(79+(255-79)*t*.55),int(180+(220-180)*t),int(255-(255-200)*t),255); sd.line([(0,y),(S,y)],fill=c)
    mask=Image.new('L',(S,S),0); ImageDraw.Draw(mask).rounded_rectangle([0,0,S-1,S-1],radius=r,fill=255)
    im.paste(sky,(0,0),mask); d=ImageDraw.Draw(im)
    # أرض خضراء
    d.rectangle([0,S*.62,S,S],fill=(110,205,110,255))
    # قبة ومئذنة في الأفق
    d.pieslice([S*.36,S*.36,S*.64,S*.64],180,360,fill=(255,250,240,255)); d.rectangle([S*.38,S*.5,S*.62,S*.63],fill=(255,250,240,255))
    d.rectangle([S*.68,S*.3,S*.73,S*.63],fill=(255,250,240,255)); d.polygon([(S*.665,S*.3),(S*.735,S*.3),(S*.705,S*.22)],fill=(20,184,166,255))
    # طريق مرصوف ذهبي
    d.polygon([(S*.47,S*.62),(S*.53,S*.62),(S*.9,S),(S*.1,S)],fill=(245,205,140,255))
    d.polygon([(S*.495,S*.62),(S*.505,S*.62),(S*.52,S),(S*.48,S)],fill=(255,250,240,255))
    # عملة
    cx,cy,cr=S*.5,S*.8,S*.12
    d.ellipse([cx-cr,cy-cr,cx+cr,cy+cr],fill=(243,198,35,255),outline=(160,110,0,255),width=int(S*.015))
    d.ellipse([cx-cr*.55,cy-cr*.55,cx+cr*.55,cy+cr*.55],outline=(255,236,150,255),width=int(S*.012))
    im=Image.composite(im,Image.new('RGBA',(S,S),(0,0,0,0)),mask)
    return im.resize((n,n),Image.LANCZOS)
out=sys.argv[1]
for name,n in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    p=os.path.join(out,f'mipmap-{name}'); os.makedirs(p,exist_ok=True); draw(n).save(os.path.join(p,'ic_launcher.png'))
draw(512).save(os.path.join(out,'icon-512.png'))
