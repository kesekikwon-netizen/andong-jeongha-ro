--!strict
-- 간판 쉬게 하기: 뒤돌아선 간판, 너무 멀거나 점처럼 작아 읽을 수 없는 간판의 글씨를 그리지 않는다.
-- 정하동에는 글씨판이 5천 개 가까이 있어, 모두 켜 두면 화면이 초당 4장쯤 느려진다(2026-12-27 측정).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local SignRest = {}

local PER_FRAME = 140
local TINY = 1 / 60 -- 판의 긴 변 ÷ 거리가 이보다 작으면 글씨를 알아볼 수 없다

type Sign = { gui: SurfaceGui, part: BasePart, out: Vector3, big: number }

local signs: { Sign } = {}

local function add(d: Instance)
	if not d:IsA("SurfaceGui") or not d.Enabled or d.AlwaysOnTop then
		return
	end
	local p = d.Adornee or d.Parent
	if p and p:IsA("BasePart") and p.Anchored then
		table.insert(signs, {
			gui = d,
			part = p,
			out = Vector3.FromNormalId(d.Face),
			big = math.max(p.Size.X, p.Size.Y, p.Size.Z),
		})
	end
end

function SignRest.start()
	local district = workspace:WaitForChild(Config.DistrictFolderName)
	district.DescendantAdded:Connect(function(d)
		if d:IsA("SurfaceGui") then
			task.defer(add, d)
		end
	end)
	for _, d in district:GetDescendants() do
		add(d)
	end
	local at = 0
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local eye = cam.CFrame.Position
		for _ = 1, math.min(PER_FRAME, #signs) do
			at = at % #signs + 1
			local s = signs[at]
			if not s.gui.Parent then
				signs[at] = signs[#signs]
				table.remove(signs)
				if #signs == 0 then
					return
				end
				continue
			end
			local v = eye - s.part.Position
			local far = v.Magnitude
			local on = far <= s.gui.MaxDistance + s.big
				and s.big > far * TINY
				and v:Dot(s.part.CFrame:VectorToWorldSpace(s.out)) > -s.big
			if s.gui.Enabled ~= on then
				s.gui.Enabled = on
			end
		end
	end)
end

return SignRest
