# walk.py startPano... : follow the links, print id x z of the panoramas inside a box (metres), at most 70 requests
import json,sys,urllib.request,math,concurrent.futures as cf
lat0,lon0=36.549777,128.731262; x0,x1,z0,z1=map(float,sys.argv[1].split(','))
def xz(la,lo): return (lo-lon0)*111320*math.cos(math.radians(lat0)),-(la-lat0)*110950
def m(p):
    try: return p,json.load(urllib.request.urlopen(urllib.request.Request(f"https://panorama.map.naver.com/metadataV3/basic/{p}?lang=ko",headers={"User-Agent":"Mozilla/5.0","Referer":"https://map.naver.com/"}),timeout=15))
    except Exception as e: return p,None
seen=set(sys.argv[2:]); front=list(seen); n=0; out=[]
while front and n<70:
    batch=front[:70-n]; front=front[70-n:]; n+=len(batch); nxt=[]
    with cf.ThreadPoolExecutor(4) as ex:
        for p,d in ex.map(m,batch):
            if not d: continue
            x,z=xz(d['latitude'],d['longitude']); out.append((p,x,z,d['camera_angle'][1],d['info'].get('title')))
            for l in d['links']:
                lx,lz=xz(l['latitude'],l['longitude'])
                if l['id'] not in seen and x0<=lx<=x1 and z0<=lz<=z1: seen.add(l['id']); nxt.append(l['id'])
    front+=nxt
for p,x,z,y,t in sorted(out,key=lambda r:(r[4] or '',r[2])): print(f"{p} x{x:.0f} z{z:.0f} yaw{y:.0f} {t}")
