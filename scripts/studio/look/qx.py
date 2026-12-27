import json,subprocess,sys
b=json.load(open('jn.json',encoding='utf-8')); b['datamodel_type']=sys.argv[1]; b['code']=open(sys.argv[2],encoding='utf8').read(); json.dump(b,open('_qx.json','w',encoding='utf-8'))
print(subprocess.run([sys.executable,'mcp.py','call','execute_luau','_qx.json'],capture_output=True,timeout=50,encoding='utf-8',errors='replace').stdout[:int(sys.argv[3])])
