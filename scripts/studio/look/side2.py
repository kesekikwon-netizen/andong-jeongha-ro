# side2.py out.png lat0 lon0 pano:bearing ... -> left road view, right Studio from the same spot
import json,sys,subprocess,urllib.request,io,math,os
from PIL import Image,ImageDraw
S=os.path.dirname(os.path.abspath(__file__)); out=sys.argv[1]; lat0,lon0=float(sys.argv[2]),float(sys.argv[3]); M=3.5714
UA={"User-Agent":"Mozilla/5.0","Referer":"https://map.naver.com/"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=20).read()
sid=json.load(open(S+'/v_play.json'))['studio_id']; rows=[]
for a in sys.argv[4:]:
    p,b=a.rsplit(':',1); b=float(b); m=json.loads(get(f"https://panorama.map.naver.com/metadataV3/basic/{p}?lang=ko")); yaw=m['camera_angle'][1]
    k=min(range(4),key=lambda k:abs((yaw+90*k-b+180)%360-180)); fb=(yaw+90*k)%360
    im=Image.new('RGB',(1024,1024))
    for r in(1,2):
        for c in(1,2): im.paste(Image.open(io.BytesIO(get(f"https://panorama.pstatic.net/image/{p}/512/M/{'frbl'[k]}/{c}/{r}"))).convert('RGB'),((c-1)*512,(r-1)*512))
    x=(m['longitude']-lon0)*111320*math.cos(math.radians(lat0)); z=-(m['latitude']-lat0)*110950
    d=math.radians(fb); f=f'{S}/_p.json'
    json.dump({"studio_id":sid,"datamodel_type":"Edit","capture_id":"p","camera_position":[x*M,2.4*M,z*M],"look_at_position":[(x+math.sin(d)*10)*M,2.4*M,(z-math.cos(d)*10)*M]},open(f,'w'))
    subprocess.run([sys.executable,S+'/mcp.py','call','screen_capture',f,S+'/_p.png'],capture_output=True,timeout=25)
    st=Image.open(S+'/_p.png').convert('RGB'); w,h=st.size; t=math.tan(math.radians(35)) # 70 deg vertical
    hh=int(512*t); real=im.crop((0,512-hh,1024,512+hh)); 
    want=h/2/t; cw=int(min(w/2,want)); st=st.crop((w//2-cw,0,w//2+cw,h)); rw=int(512*cw/want); real=real.crop((512-rw,0,512+rw,real.size[1]))
    H=520; real=real.resize((int(real.size[0]*H/real.size[1]),H)); st=st.resize(real.size); row=Image.new('RGB',(real.size[0]*2+6,H)); row.paste(real,(0,0)); row.paste(st,(real.size[0]+6,0)); ImageDraw.Draw(row).text((4,4),f"{p} x{x:.0f} z{z:.0f} bearing {fb:.0f}",fill=(255,0,0)); rows.append(row)
W=max(r.size[0] for r in rows); sh=Image.new('RGB',(W,sum(r.size[1]+4 for r in rows))); y=0
for r in rows: sh.paste(r,(0,y)); y+=r.size[1]+4
sh.save(out)
