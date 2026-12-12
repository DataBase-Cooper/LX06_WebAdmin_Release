from PIL import Image,ImageDraw
from pathlib import Path
import os
os.chdir(Path(__file__).parent)
n=1024
im=Image.new('RGBA',(n,n))
mask=Image.new('L',im.size)
ImageDraw.Draw(mask).rounded_rectangle((28,28,995,995),238,fill=255)
d=ImageDraw.Draw(im)
for y in range(n):
    k=y/n
    d.line((0,y,n,y),fill=(int(22-15*k),int(179-91*k),int(164-62*k)))
im.putalpha(mask)
d.rounded_rectangle((213,129,811,902),166,fill='#054e59')
d.rounded_rectangle((213,112,811,879),166,fill='#F2FFFB')
d.ellipse((286,362,738,814),fill='#103B43')
d.ellipse((325,401,699,775),fill='#19545B')
for i,h in enumerate([70,148,240,114,62]):
    x=512+(i-2)*66
    d.rounded_rectangle((x-21,588-h//2,x+21,588+h//2),21,fill='#70F6CE' if i!=2 else '#FFCF77')
d.rounded_rectangle((411,213,613,265),26,fill='#0B8B81')
im=im.resize((256,256),Image.Resampling.LANCZOS)
im.save("speaker.png")
im.save("speaker.ico",sizes=[(i,i) for i in [16,20,24,32,40,48,64,96,128,256]])
