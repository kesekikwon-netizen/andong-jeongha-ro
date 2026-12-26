# crop.py out.png pano:bearing:x0,y0,x1,y1 ... (face px 0..1024) -> enlarged crops
import json,sys,urllib.request,io
from PIL import Image,ImageDraw
UA={"User-Agent":"Mozilla/5.0","Referer":"https://map.naver.com/"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=20).read()
ims=[];cache={}
for a in sys.argv[2:]:
    p,b,q=a.rsplit(':',2); b=float(b); x0,y0,x1,y1=map(int,q.split(',')); key=(p,b)
    if key not in cache:
        yaw=json.loads(get(f"https://panorama.map.naver.com/metadataV3/basic/{p}?lang=ko"))['camera_angle'][1]
        k=min(range(4),key=lambda k:abs((yaw+90*k-b+180)%360-180)); im=None
        for size,n in((512,4),(512,2)):
            lv='L' if n==4 else 'M'
            try:
                im=Image.new('RGB',(size*n,size*n))
                for r in range(1,n+1):
                    for c in range(1,n+1): im.paste(Image.open(io.BytesIO(get(f"https://panorama.pstatic.net/image/{p}/{size}/{lv}/{'frbl'[k]}/{c}/{r}"))).convert('RGB'),((c-1)*size,(r-1)*size))
                print(p,lv,im.size); break
            except Exception as e: print(p,lv,e); im=None
        cache[key]=im
    im=cache[key]; f=im.size[0]/1024; c=im.crop(tuple(int(v*f) for v in(x0,y0,x1,y1))); s=min(1000/c.size[0],640/c.size[1]); c=c.resize((int(c.size[0]*s),int(c.size[1]*s)),Image.LANCZOS); ims.append(c)
sh=Image.new('RGB',(2010,650*((len(ims)+1)//2)))
for i,im in enumerate(ims): sh.paste(im,((i%2)*1005,(i//2)*650))
sh.save(sys.argv[1])
