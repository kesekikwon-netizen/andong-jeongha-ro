#!/usr/bin/env py -3
r"""src/ 전체 트리 → 활성 Roblox Studio 범용 동기화·리빌드.

  py -3 scripts/sync_all_studio.py                 # src/ 전체 동기화 + Builder.build() 리빌드
  py -3 scripts/sync_all_studio.py --no-build      # 스크립트 원본만 갱신
  py -3 scripts/sync_all_studio.py --only Waypoints,Config   # 부분 동기화 (파일명 부분 일치)
  py -3 scripts/sync_all_studio.py --dot Data.WaypointsCycle1   # Studio 내 dot 경로 지정

- 기존 scripts/studio_mcp.py · sync_and_run_studio.py 는 수정하지 않고 독립 구현이다.
- StudioMCP.exe 를 동적 탐지한다:
    1) %LOCALAPPDATA%\Roblox\Versions\*\StudioMCP.exe  (버전 폴더는 언제든 바뀐다)
    2) 실패 시 레지스트리 HKCR\Roblox.Place\shell\open\command 에서 Studio exe 폴더 폴백
- Studio 내 병합 규칙: ReplicatedStorage.Shared 아래 폴더 구조를 src/shared 구조와
  1:1 대응시킨다. Studio에 없는 인스턴스는 만들지 않고, 있는 것만 원본을 덮는다.
- Edit 모드 require 캐시 무효화(클론 스왑) 후 Builder.build() 로 디지털 트윈을 다시 지은다.
- 모든 Studio(Lua) 문자열 주입은 [[...]] 롱스트링 등호 자동 확장으로 안전하게 이스케이프한다.
"""

import argparse
import glob
import json
import os
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")

EXIT_OK, EXIT_FAIL, EXIT_NO_STUDIO = 0, 1, 2


# ── StudioMCP.exe 동적 탐지 ──────────────────────────────────────────────
def find_studio_mcp() -> str:
    pats = [
        os.path.join(
            os.environ.get("LOCALAPPDATA", ""),
            "Roblox",
            "Versions",
            "*",
            "StudioMCP.exe",
        ),
    ]
    for pat in pats:
        if pat and any(c in pat for c in "*?"):
            hits = sorted(glob.glob(pat))
            if hits:
                # 여러 버전이 있으면 가장 최근 수정 순
                hits.sort(key=lambda p: os.path.getmtime(p), reverse=True)
                return hits[0]
        elif pat and os.path.isfile(pat):
            return pat

    # 레지스트리 폴백: Roblox.Place 연결 명령에서 Studio 폴더를 얻는다
    try:
        import winreg  # Windows 전용

        key = winreg.OpenKey(
            winreg.HKEY_CLASSES_ROOT, r"Roblox.Place\shell\open\command"
        )
        cmd = winreg.QueryValueEx(key, "")[0]
        winreg.CloseKey(key)
        # "C:\...\RobloxStudioBeta.exe" "%1" 형태에서 exe 경로를 뽑는다
        path = cmd.strip().strip('"').split('"')[0]
        folder = os.path.dirname(path)
        for name in ("StudioMCP.exe", "RobloxStudioBeta.exe"):
            cand = os.path.join(folder, name)
            if os.path.isfile(cand):
                return cand
    except (OSError, IndexError, AttributeError):
        pass
    return ""


# ── JSON-RPC over stdio 클라이언트 (studio_mcp.py 와 독립 경량판) ────────
class StudioMCP:
    def __init__(self, exe: str):
        self.proc = subprocess.Popen(
            [exe, "--stdio"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        self.next_id = 0

    def send(self, method: str, params: dict | None = None) -> int:
        self.next_id += 1
        body: dict = {"jsonrpc": "2.0", "id": self.next_id, "method": method}
        if params is not None:
            body["params"] = params
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps(body, ensure_ascii=False) + "\n")
        self.proc.stdin.flush()
        return self.next_id

    def read(self, want_id: int, timeout_s: float = 120) -> dict:
        deadline = time.time() + timeout_s
        assert self.proc.stdout is not None
        while time.time() < deadline:
            line = self.proc.stdout.readline()
            if not line:
                time.sleep(0.05)
                continue
            line = line.strip()
            if not line:
                continue
            try:
                msg = json.loads(line)
            except json.JSONDecodeError:
                print(f"[nonjson] {line[:160]}", file=sys.stderr)
                continue
            if msg.get("id") == want_id:
                return msg
            # notifications/progress 등은 건너뛴다
        raise TimeoutError(f"no response for id={want_id}")

    def call(self, name: str, args: dict, timeout_s: float = 120) -> dict:
        rid = self.send("tools/call", {"name": name, "arguments": args})
        return self.read(rid, timeout_s)

    def wait_studio(self, timeout_s: float = 30) -> str:
        deadline = time.time() + timeout_s
        while time.time() < deadline:
            reply = self.call("list_roblox_studios", {})
            try:
                content = reply["result"]["content"]
                data = json.loads(content[0]["text"])
                studios = data.get("studios", [])
                if studios:
                    return studios[0].get("id") or studios[0].get("studio_id", "")
            except (KeyError, IndexError, json.JSONDecodeError, TypeError):
                pass
            time.sleep(2.0)
        raise TimeoutError("Roblox Studio 가 연결되지 않았습니다 (플러그인 연결 확인)")

    def close(self) -> None:
        try:
            if self.proc.stdin:
                self.proc.stdin.close()
        except OSError:
            pass
        self.proc.terminate()


# ── Luau 롱스트링 이스케이프 ─────────────────────────────────────────────
def luau_long_string(s: str) -> str:
    eq = "=" * 4
    while f"]{eq}]" in s:
        eq += "="
    return f"[{eq}[\n{s}]{eq}]"


def luau_find_chain(dot_path: str) -> str:
    chain = " game.ReplicatedStorage.Shared"
    for part in dot_path.split("."):
        chain += f":FindFirstChild({json.dumps(part)})"
    return chain


# ── src/shared → dot 경로 매핑 ───────────────────────────────────────────
def collect_modules(only: set | None) -> list:
    """src/shared 아래 *.luau → (dot_path, abs_path) 목록. init.server/client 는 제외."""
    out = []
    shared = os.path.join(SRC, "shared")
    for dirpath, dirnames, filenames in os.walk(shared):
        dirnames.sort()
        rel = os.path.relpath(dirpath, shared)
        for fn in sorted(filenames):
            if not fn.endswith(".luau"):
                continue
            stem = fn[: -len(".luau")]
            if rel == ".":
                dot = stem
            else:
                dot = rel.replace(os.sep, ".") + "." + stem
            if only and not any(o.lower() in (dot + ".luau").lower() for o in only):
                continue
            out.append((dot, os.path.join(dirpath, fn)))
    return out


# ── Studio 측 실행 코드 ─────────────────────────────────────────────────
def build_sync_luau(modules: list) -> str:
    updates = []
    for dot_path, disk_path in modules:
        with open(disk_path, encoding="utf-8") as f:
            code = f.read()
        updates.append(
            f"do local m ={luau_find_chain(dot_path)};"
            f" if m then m.Source = {luau_long_string(code)} end end"
        )
    return "\n".join(updates) + (
        "\n"
        "-- require 캐시 무효화: Shared 의 ModuleScript 를 클론 스왑해 Edit 캐시를 끊는다\n"
        'local Shared = game.ReplicatedStorage:FindFirstChild("Shared")\n'
        "local swapped = 0\n"
        "if Shared then\n"
        "  for _, desc in ipairs(Shared:GetDescendants()) do\n"
        '    if desc:IsA("ModuleScript") then\n'
        "      local c = desc:Clone()\n"
        "      c.Parent = desc.Parent\n"
        "      desc:Destroy()\n"
        "      swapped += 1\n"
        "    end\n"
        "  end\n"
        "end\n"
        "return swapped\n"
    )


BUILD_LUAU = """
local Shared = game.ReplicatedStorage:FindFirstChild("Shared")
if not Shared then return "Shared folder missing" end
local Builder = require(Shared:FindFirstChild("Build"):FindFirstChild("Builder"))
local ok, err = pcall(function() Builder.build() end)
if not ok then return "build failed: " .. tostring(err) end
local st = Builder.stats()
local HttpService = game:GetService("HttpService")
return HttpService:JSONEncode(st)
"""


def extract_tool_text(reply: dict) -> str:
    try:
        return reply["result"]["content"][0]["text"]
    except (KeyError, IndexError, TypeError):
        return json.dumps(reply, ensure_ascii=False)[:800]


def main() -> int:
    ap = argparse.ArgumentParser(description="src/ 전체 → Studio 범용 동기화·리빌드")
    ap.add_argument(
        "--no-build", action="store_true", help="Builder.build() 리빌드를 하지 않음"
    )
    ap.add_argument(
        "--only", default="", help="부분 동기화: 쉼표로 구분한 파일명 부분 일치"
    )
    ap.add_argument("--exe", default="", help="StudioMCP.exe 경로 직접 지정(탐지 생략)")
    args = ap.parse_args()

    only = {o.strip() for o in args.only.split(",") if o.strip()}
    modules = collect_modules(only)
    if not modules:
        print("[error] 동기화할 모듈이 없습니다 (--only 조건 확인)", file=sys.stderr)
        return EXIT_FAIL
    print(f"[sync] 대상 모듈 {len(modules)}개")

    exe = args.exe or find_studio_mcp()
    if not exe or not os.path.isfile(exe):
        print(
            "[error] StudioMCP.exe 를 찾지 못했습니다. Studio 버전 폴더와 레지스트리를 확인하세요.",
            file=sys.stderr,
        )
        return EXIT_NO_STUDIO
    print(f"[sync] MCP exe: {exe}")

    cli = StudioMCP(exe)
    try:
        rid = cli.send(
            "initialize",
            {
                "protocolVersion": "2024-11-05",
                "capabilities": {},
                "clientInfo": {"name": "sync-all", "version": "1.0"},
            },
        )
        cli.read(rid)
        cli.send("notifications/initialized")
        sid = cli.wait_studio()
        print(f"[sync] studio: {sid}")

        # 플레이 중이면 멈춰서 Edit DataModel 로 돌아온다
        mode = extract_tool_text(
            cli.call("get_studio_mode", {"studio_id": sid}, timeout_s=30)
        )
        if '"edit"' not in mode.lower():
            print("[sync] 플레이 모드 → Edit 모드로 전환")
            cli.call(
                "start_stop_play", {"studio_id": sid, "is_start": False}, timeout_s=60
            )
            time.sleep(2.0)

        code = build_sync_luau(modules)
        reply = cli.call(
            "execute_luau",
            {"studio_id": sid, "datamodel_type": "Edit", "code": code},
            timeout_s=180,
        )
        text = extract_tool_text(reply)
        print(f"[sync] 원본 갱신 + 캐시 스왑 결과: {text[:200]}")
        if "error" in reply:
            print(json.dumps(reply, ensure_ascii=False)[:2000], file=sys.stderr)
            return EXIT_FAIL

        if not args.no_build:
            reply = cli.call(
                "execute_luau",
                {"studio_id": sid, "datamodel_type": "Edit", "code": BUILD_LUAU},
                timeout_s=300,
            )
            text = extract_tool_text(reply)
            print(f"[build] 리빌드 결과: {text[:400]}")
            if "error" in reply:
                print(json.dumps(reply, ensure_ascii=False)[:2000], file=sys.stderr)
                return EXIT_FAIL
        return EXIT_OK
    except (TimeoutError, subprocess.OSError) as e:
        print(f"[error] {e}", file=sys.stderr)
        return EXIT_NO_STUDIO
    finally:
        cli.close()


if __name__ == "__main__":
    sys.exit(main())
