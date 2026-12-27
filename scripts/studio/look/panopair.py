# panopair.py out.jpg "x,z,bearing" ... : 그 자리에서 가장 가까운 거리뷰와 스튜디오를 나란히
import json,sys,os,math,concurrent.futures as cf,pairlib
from PIL import Image
P=json.load(open(os.path.expanduser('~')+'/Documents/ro/.worktrees/PANOS.json',encoding='utf8'))
want=[tuple(float(v) for v in a.split(',')) for a in sys.argv[2:]]
near=[min(P,key=lambda k:math.hypot(P[k][0]-x,P[k][1]-z)) for x,z,b in want]
with cf.ThreadPoolExecutor(4) as ex: got=list(ex.map(lambda t:pairlib.real(t[0],t[1][2]),zip(near,want)))
ims=[]
for i,g in enumerate(got): pairlib.pair(g,f'_n{i}.jpg'); ims.append(Image.open(f'_n{i}.jpg'))
W=1000; ims=[i.resize((W,i.size[1]*W//i.size[0])) for i in ims]; h=max(i.size[1] for i in ims)
s=Image.new('RGB',(2*W+8,(h+6)*((len(ims)+1)//2)))
for k,i in enumerate(ims): s.paste(i,((k%2)*(W+8),k//2*(h+6)))
s.save(sys.argv[1],quality=88)
