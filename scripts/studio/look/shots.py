# shots.py out.png name:cx,cy,cz:lx,ly,lz ...  -> takes the pictures one after another and makes a sheet
import json,sys,subprocess
from PIL import Image,ImageDraw
S=sys.argv[1]; out=sys.argv[2]; m=3.5714
sid=json.load(open(S+'/v_play.json'))['studio_id']; ims=[]
for a in sys.argv[3:]:
    n,p,l=a.split(':'); f=f'{S}/v__{n}.json'
    json.dump({"studio_id":sid,"datamodel_type":"Edit","capture_id":n,"camera_position":[float(c)*m for c in p.split(',')],"look_at_position":[float(c)*m for c in l.split(',')]},open(f,'w'))
    subprocess.run([sys.executable,S+'/mcp.py','call','screen_capture',f,f'{S}/_{n}.png'],capture_output=True,timeout=25); ims.append((n,Image.open(f'{S}/_{n}.png').convert('RGB')))
W=700;H=488; sh=Image.new('RGB',(W*2,H*((len(ims)+1)//2)))
for i,(n,im) in enumerate(ims):
    im.thumbnail((W,H)); sh.paste(im,((i%2)*W,(i//2)*H)); ImageDraw.Draw(sh).text(((i%2)*W+5,(i//2)*H+5),n,fill=(255,0,0))
sh.save(out)
