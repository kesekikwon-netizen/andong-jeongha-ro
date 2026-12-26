"""Talk to the open Roblox Studio. usage: mcp.py tools | mcp.py studios | mcp.py call <tool> <json-args> [png]"""
import base64, json, os, subprocess, sys, threading, time
sys.stdout.reconfigure(encoding="utf-8")
class Mcp:
    def __init__(self):
        self.p = subprocess.Popen(["cmd.exe","/c",r"%USERPROFILE%\Documents\APK1\tools\studio-mcp.cmd"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
        self.a,self.n={},0
        threading.Thread(target=self.read,daemon=True).start()
        self.call("initialize",{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"director","version":"1"}})
        self.w({"jsonrpc":"2.0","method":"notifications/initialized"})
    def read(self):
        for l in self.p.stdout:
            m=json.loads(l)
            if "id" in m: self.a[m["id"]]=m
    def w(self,m): self.p.stdin.write((json.dumps(m)+"\n").encode()); self.p.stdin.flush()
    def call(self,method,params,t=60):
        self.n+=1; self.w({"jsonrpc":"2.0","id":self.n,"method":method,"params":params}); end=time.time()+t
        while self.n not in self.a:
            if time.time()>end: raise TimeoutError(method)
            time.sleep(.05)
        m=self.a.pop(self.n)
        if "error" in m: raise RuntimeError(m["error"])
        return m["result"]
m=Mcp()
try:
    if sys.argv[1]=="tools":
        for t in m.call("tools/list",{})["tools"]: print(t["name"],"-",t.get("description","")[:160].replace("\n"," "),list(t["inputSchema"].get("properties",{})))
    else:
        [time.sleep(1) for _ in range(8) if "\"id\"" not in json.dumps(m.call("tools/call",{"name":"list_roblox_studios","arguments":{}})).replace("\\\"","\"")]
        if sys.argv[1]=="studios": name,args="list_roblox_studios",{}
        else: name,args=sys.argv[2],json.load(open(sys.argv[3],encoding="utf-8"))
        for c in m.call("tools/call",{"name":name,"arguments":args})["content"]:
            if c["type"]=="image":
                open(sys.argv[4],"wb").write(base64.b64decode(c["data"])); print("saved",sys.argv[4])
            else: print(c.get("text",""))
finally: m.p.stdin.close()
