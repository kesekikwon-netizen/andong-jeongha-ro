# pshots.py S out.png name:cx,cy,cz:lx,ly,lz ... -> pictures of the running game (client)
import json,sys,subprocess
from PIL import Image,ImageDraw
S=sys.argv[1]; M=3.5714; sid=json.load(open(S+'/v_play.json'))['studio_id']; ims=[]
for a in sys.argv[3:]:
    n,c,l=a.split(':'); c=[float(x)*M for x in c.split(',')]; l=[float(x)*M for x in l.split(',')]
    json.dump({"studio_id":sid,"datamodel_type":"Client","capture_id":n,"camera_position":c,"look_at_position":l},open(S+'/_q.json','w'))
    subprocess.run([sys.executable,S+'/mcp.py','call','screen_capture',S+'/_q.json',S+'/_q.png'],capture_output=True,timeout=25)
    im=Image.open(S+'/_q.png').convert('RGB'); im=im.resize((800,int(800*im.height/im.width))); ImageDraw.Draw(im).text((5,5),n,fill=(255,0,0)); ims.append(im)
h=max(i.height for i in ims); sh=Image.new('RGB',(1604,(h+4)*((len(ims)+1)//2)))
for i,im in enumerate(ims): sh.paste(im,((i%2)*804,(i//2)*(h+4)))
sh.save(sys.argv[2])
