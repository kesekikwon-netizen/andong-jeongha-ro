"""Integrator: push src/client/init.client.luau into StarterPlayer.StarterPlayerScripts.Client (LocalScript) via Studio MCP."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mcp_driver import C
from studio_sync import long_str
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(ROOT, "src", "client", "init.client.luau"), encoding="utf-8").read()
c = C()
try:
    print("[client]", c.luau('local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Client")\nif not s then return "Client script missing" end\ns.Source = ' + long_str(src) + '\nreturn "ok " .. s.ClassName .. " " .. #s.Source', 120))
finally:
    c.close()
