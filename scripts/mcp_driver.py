"""Studio MCP stdio driver (integrator). usage:
  py -3 data/tmp/mcp.py studios
  py -3 data/tmp/mcp.py schema tool1,tool2
  py -3 data/tmp/mcp.py <tool> <json|@file> [out.png]
"""
import json, subprocess, sys, glob, os, time, base64, threading, queue
def find_exe():
    hits = glob.glob(os.path.join(os.environ["LOCALAPPDATA"], "Roblox", "Versions", "*", "StudioMCP.exe"))
    hits.sort(key=os.path.getmtime, reverse=True)
    return hits[0]
class C:
    def __init__(s):
        s.p = subprocess.Popen([find_exe(), "--stdio"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf-8", errors="replace")
        s.q = queue.Queue(); s.i = 0
        threading.Thread(target=s._rd, daemon=True).start()
        s.req("initialize", {"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"grok-integrator","version":"1"}})
        s.p.stdin.write(json.dumps({"jsonrpc":"2.0","method":"notifications/initialized"})+"\n"); s.p.stdin.flush()
        s.sid = None
    def _rd(s):
        for line in s.p.stdout:
            line=line.strip()
            if not line: continue
            try: s.q.put(json.loads(line))
            except Exception: pass
    def req(s, method, params=None, timeout=300):
        s.i += 1; b={"jsonrpc":"2.0","id":s.i,"method":method}
        if params is not None: b["params"]=params
        s.p.stdin.write(json.dumps(b, ensure_ascii=False)+"\n"); s.p.stdin.flush()
        end=time.time()+timeout
        while time.time()<end:
            try: msg=s.q.get(timeout=1)
            except queue.Empty: continue
            if msg.get("id")==s.i: return msg
        raise TimeoutError(method)
    def studio(s, wait=45):
        if s.sid: return s.sid
        end=time.time()+wait
        while time.time()<end:
            r=s.req("tools/call",{"name":"list_roblox_studios","arguments":{}})
            try:
                st=json.loads(r["result"]["content"][0]["text"]).get("studios",[])
                if st:
                    s.sid = st[0].get("id") or st[0].get("studio_id"); return s.sid
            except Exception: pass
            time.sleep(2)
        raise RuntimeError("NO_STUDIO")
    def call(s, tool, args, timeout=600):
        args=dict(args)
        if tool!="list_roblox_studios" and "studio_id" not in args: args["studio_id"]=s.studio()
        return s.req("tools/call", {"name":tool,"arguments":args}, timeout=timeout)
    def text(s, r):
        res=r.get("result") or {}
        out=[]
        for it in res.get("content",[]):
            if it.get("type")=="text": out.append(it["text"])
        return "\n".join(out) if out else json.dumps(r, ensure_ascii=False)[:3000]
    def luau(s, code, timeout=600):
        return s.text(s.call("execute_luau", {"code":code, "datamodel_type":"Edit"}, timeout))
    def capture(s, cam, look, out):
        r=s.call("screen_capture", {"camera_position":cam, "look_at_position":look, "capture_id":os.path.basename(out), "datamodel_type":"Edit"})
        for it in (r.get("result") or {}).get("content",[]):
            if it.get("type")=="image":
                open(out,"wb").write(base64.b64decode(it["data"])); return out
        return s.text(r)
    def close(s):
        try: s.p.terminate()
        except Exception: pass
def main():
    c=C(); cmd=sys.argv[1]
    try:
        if cmd=="studios":
            print(c.studio()); return
        if cmd=="schema":
            want=set(sys.argv[2].split(","))
            r=c.req("tools/list")
            for t in r["result"]["tools"]:
                if t["name"] in want:
                    print("##", t["name"], t.get("description","")[:2000]); print(json.dumps(t["inputSchema"], ensure_ascii=False)[:3000])
            return
        arg=sys.argv[2] if len(sys.argv)>2 else "{}"
        if arg.startswith("@"): arg=open(arg[1:],encoding="utf-8").read()
        args=json.loads(arg); out=sys.argv[3] if len(sys.argv)>3 else None
        r=c.call(cmd, args)
        n=0
        for it in (r.get("result") or {}).get("content",[]):
            if it.get("type")=="image" and out:
                n+=1; open(out,"wb").write(base64.b64decode(it["data"])); print("[saved image]", out)
            elif it.get("type")=="text": print(it["text"][:30000])
        if not (r.get("result") or {}).get("content"): print(json.dumps(r, ensure_ascii=False)[:4000])
    finally:
        c.close()
if __name__=="__main__": main()
