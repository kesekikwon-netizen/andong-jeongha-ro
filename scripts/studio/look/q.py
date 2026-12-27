import json,subprocess,sys
def ex(dm,c):
    b=json.load(open('jn.json',encoding='utf-8')); b['datamodel_type']=dm;b['code']=c;json.dump(b,open('_q.json','w',encoding='utf-8'))
    return subprocess.run([sys.executable,'mcp.py','call','execute_luau','_q.json'],capture_output=True,timeout=45,encoding='utf-8',errors='replace').stdout.strip()[-1500:]
if __name__=='__main__': print(ex(sys.argv[1],open(sys.argv[2],encoding='utf-8').read()))
