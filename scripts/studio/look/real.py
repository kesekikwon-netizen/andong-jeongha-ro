# real.py out.png pano:bearing ... -> road view faces only, 1024 px each
import json,sys,urllib.request,io
from PIL import Image,ImageDraw
UA={"User-Agent":"Mozilla/5.0","Referer":"https://map.naver.com/"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=20).read()
ims=[]
for a in sys.argv[2:]:
    p,b=a.rsplit(':',1); b=float(b); yaw=json.loads(get(f"https://panorama.map.naver.com/metadataV3/basic/{p}?lang=ko"))['camera_angle'][1]
    k=min(range(4),key=lambda k:abs((yaw+90*k-b+180)%360-180)); im=Image.new('RGB',(1024,1024))
    for r in(1,2):
        for c in(1,2): im.paste(Image.open(io.BytesIO(get(f"https://panorama.pstatic.net/image/{p}/512/M/{'frbl'[k]}/{c}/{r}"))).convert('RGB'),((c-1)*512,(r-1)*512))
    im=im.crop((0,60,1024,820)); ImageDraw.Draw(im).text((5,5),a,fill=(255,0,0)); ims.append(im)
sh=Image.new('RGB',(2048,760*((len(ims)+1)//2)))
for i,im in enumerate(ims): sh.paste(im,((i%2)*1024,(i//2)*760))
sh.save(sys.argv[1])
