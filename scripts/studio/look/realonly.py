import json,os,sys,math,pairlib,concurrent.futures as cf
from PIL import Image
P=json.load(open(os.path.expanduser('~')+'/Documents/ro/.worktrees/PANOS.json',encoding='utf8'))
W=[tuple(float(v) for v in a.split(',')) for a in sys.argv[2:]]
def g(w):
    p=min(P,key=lambda k:math.hypot(P[k][0]-w[0],P[k][1]-w[1])); return pairlib.real(p,w[2]),P[p]
with cf.ThreadPoolExecutor(4) as e: r=list(e.map(g,W))
s=Image.new('RGB',(700*len(r),700)); [s.paste(a[0].resize((700,700)),(i*700,0)) for i,(a,q) in enumerate(r)]; s.save(sys.argv[1],quality=88); print([(q,round(a[3])) for a,q in r])
