# sbs.py A.png B.png OUT.png [x y w h] [scale]: side by side, optional crop, divider
import sys
from PIL import Image, ImageDraw
a,b,out=sys.argv[1:4]
A=Image.open(a).convert('RGB');B=Image.open(b).convert('RGB')
if len(sys.argv)>=8:
    x,y,w,h=map(int,sys.argv[4:8]);A=A.crop((x,y,x+w,y+h));B=B.crop((x,y,x+w,y+h))
sc=float(sys.argv[8]) if len(sys.argv)>8 else 1.0
if sc!=1.0:
    A=A.resize((int(A.width*sc),int(A.height*sc)),Image.LANCZOS);B=B.resize((int(B.width*sc),int(B.height*sc)),Image.LANCZOS)
gap=8
C=Image.new('RGB',(A.width+B.width+gap,max(A.height,B.height)),(40,40,40))
C.paste(A,(0,0));C.paste(B,(A.width+gap,0));C.save(out,optimize=True)
