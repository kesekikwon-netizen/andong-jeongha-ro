--!strict
-- 방울총의 도는 고리와, 진열대 위에서 천천히 도는 총을 돌린다(각 화면에서만).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WeaponModel = require(ReplicatedStorage.Shared.Night.WeaponModel)

local Spinner = {}

type Spin = { weld: Weld, center: CFrame, angle: number, tail: CFrame, rate: number }

local spins: { [Instance]: Spin } = {}
local shows: { [Instance]: CFrame } = {}

local function add(w: Instance)
	local center, tail = w:GetAttribute("Center"), w:GetAttribute("Tail")
	if w:IsA("Weld") and typeof(center) == "CFrame" and typeof(tail) == "CFrame" then
		spins[w] = {
			weld = w,
			center = center,
			tail = tail,
			angle = (w:GetAttribute("Angle") or 0) :: number,
			rate = (w:GetAttribute("Rate") or 1) :: number,
		}
	end
end

function Spinner.start()
	CollectionService:GetInstanceAddedSignal(WeaponModel.SPIN):Connect(add)
	CollectionService:GetInstanceRemovedSignal(WeaponModel.SPIN):Connect(function(w)
		spins[w] = nil
	end)
	for _, w in CollectionService:GetTagged(WeaponModel.SPIN) do
		add(w)
	end
	local function show(p: Instance)
		if p:IsA("BasePart") then
			shows[p] = p.CFrame
		end
	end
	CollectionService:GetInstanceAddedSignal("NightShow"):Connect(show)
	for _, p in CollectionService:GetTagged("NightShow") do
		show(p)
	end
	RunService.PreRender:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local eye, t = cam.CFrame.Position, os.clock()
		for p, home in shows do
			if (home.Position - eye).Magnitude < 260 then
				(p :: BasePart).CFrame = home
					* CFrame.new(0, math.sin(t * 1.6) * 0.25, 0)
					* CFrame.Angles(0, t * 0.7, 0)
			end
		end
		for _, s in spins do
			local part = s.weld.Part0
			if part and (part.Position - eye).Magnitude < 90 then
				s.weld.C0 = s.center * CFrame.Angles(0, 0, s.angle + t * s.rate) * s.tail
			end
		end
	end)
end

return Spinner
