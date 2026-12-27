# pick.py out.jpg name... : 이름에 맞는 건물을 새로 찍어 한 장으로
import json,sys,concurrent.futures as cf,pairlib
from PIL import Image
P=json.load(open('pairs.json',encoding='utf-8')); D={n:p for f,n,p in P if p}; N=[n for n in sys.argv[2:] if n in D]
with cf.ThreadPoolExecutor(4) as ex:
    fs=[ex.submit(pairlib.real,*D[n]) for n in N]
    for i,f in enumerate(fs): pairlib.pair(f.result(),f'_p{i}.jpg')
ims=[Image.open(f'_p{i}.jpg') for i in range(len(N))]; W=1000; ims=[i.resize((W,i.size[1]*W//i.size[0])) for i in ims]; h=max(i.size[1] for i in ims)
s=Image.new('RGB',(2*W+8,(h+6)*((len(ims)+1)//2)))
for k,i in enumerate(ims): s.paste(i,((k%2)*(W+8),k//2*(h+6)))
s.save(sys.argv[1],quality=88)
