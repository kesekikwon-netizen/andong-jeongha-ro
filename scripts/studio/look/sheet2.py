import sys
from PIL import Image
out=sys.argv[1]; fs=sys.argv[2:]
im=[Image.open(f).convert('RGB') for f in fs]; w=900; im=[i.resize((w,int(i.height*w/i.width))) for i in im]
H=sum(i.height for i in im); s=Image.new('RGB',(w,H)); y=0
for i in im: s.paste(i,(0,y)); y+=i.height
s.save(out,quality=88)
