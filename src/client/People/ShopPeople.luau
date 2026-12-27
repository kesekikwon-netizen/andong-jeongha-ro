--!strict
-- 가게 안 점원과 손님. ShopFit 이 표시한 자리(Spot)에, 가까운 가게 두 곳까지만 세운다.
-- 사람은 처음에 한 번만 만들고 자리를 옮겨 다시 쓴다.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local AnimGraph = require(ReplicatedStorage.Shared.People.AnimGraph)
local Archetypes = require(ReplicatedStorage.Shared.People.Archetypes)
local PeopleModels = require(ReplicatedStorage.Shared.People.PeopleModels)

local ShopPeople = {}

local SPM = Config.StudsPerMeter
local HIDDEN = CFrame.new(0, -160, 0)
local NEAR = 26 * SPM -- 이 안의 가게만 채운다
local SEAT = 0.46 * SPM -- 의자 앉는 면
local BACK = 0.17 * SPM -- 자리 가운데에서 등받이까지
-- 앉은 자세(도). 애니메이션을 섞지 않고 관절을 바로 놓아 무릎과 팔이 엉키지 않게 한다
local SITTING: { [string]: Vector3 } = {
	LeftHip = Vector3.new(86, 0, -4),
	RightHip = Vector3.new(86, 0, 4),
	LeftKnee = Vector3.new(-84, 0, 0),
	RightKnee = Vector3.new(-84, 0, 0),
	LeftShoulder = Vector3.new(28, 0, -3),
	RightShoulder = Vector3.new(28, 0, 3),
	LeftElbow = Vector3.new(58, 0, 0),
	RightElbow = Vector3.new(58, 0, 0),
	Neck = Vector3.new(-6, 0, 0),
}
local CAST: { Archetypes.Role } = {
	"shopkeeper",
	"shopkeeper",
	"shopkeeper",
	"shopkeeper",
	"parent",
	"parent",
	"parent",
	"parent",
	"elder",
	"elder",
	"pupil",
	"pupil",
	"pupil",
	"pupil",
	"pupil",
	"pupil",
}

-- 자리가 남으면 어른끼리만 바꿔 앉힌다(학생 자리에 어른이 앉지 않게)
local ADULT: { [string]: boolean } = { parent = true, elder = true }

type Person = {
	rig: Archetypes.Rig,
	anim: AnimGraph.Controller,
	joints: { [string]: { motor: Motor6D, rest: CFrame } },
	spot: Attachment?,
	seed: number,
}
type Shop = { centre: Vector3, spots: { Attachment } }

local shops: { Shop } = {}
local people: { Person } = {}

local function build(folder: Instance)
	for i, role in CAST do
		local rig = Archetypes.build(folder, role, 4100 + i * 37)
		rig.rootPart.CFrame = HIDDEN
		local joints = {}
		for _, d in rig.model:GetDescendants() do
			if d:IsA("Motor6D") then
				joints[d.Name] = { motor = d, rest = d.C0 }
			end
		end
		table.insert(people, {
			rig = rig,
			anim = AnimGraph.new(rig.animator, rig.heightScale),
			joints = joints,
			spot = nil,
			seed = i,
		})
		task.wait()
	end
end

-- 관절을 앉은 자세 또는 원래대로
local function bend(p: Person, sitting: boolean)
	for name, angle in SITTING do
		local j = p.joints[name]
		if j then
			-- 사람마다 팔 각도를 조금씩 다르게
			local own = if string.find(name, "Shoulder") then (p.seed * 7) % 13 - 6 else 0
			j.motor.C0 = if sitting
				then j.rest * CFrame.Angles(
					math.rad(angle.X + own),
					math.rad(angle.Y),
					math.rad(angle.Z)
				)
				else j.rest
		end
	end
end

-- 허벅지 밑이 앉는 면에, 등이 등받이에 닿는 몸통 자리
local function seated(p: Person): CFrame
	local root, hip = p.joints.Root, p.joints.LeftHip
	local lower = root and root.motor.Part1
	local thigh = hip and hip.motor.Part1
	if not (lower and thigh) then
		return CFrame.new(0, SEAT + p.rig.rootPart.Size.Y / 2, 0)
	end
	local pelvis = root.motor.C0 * root.motor.C1:Inverse()
	local leg = pelvis * hip.motor.C0 * hip.motor.C1:Inverse()
	local under = leg.Position.Y - thigh.Size.Z / 2
	local back = pelvis.Position.Z + lower.Size.Z / 2
	return CFrame.new(0, SEAT - under, BACK - back)
end

local function place(p: Person, spot: Attachment)
	p.spot = spot
	local at = spot.WorldCFrame
	if spot:GetAttribute("Pose") == "sit" then
		p.anim:pause()
		bend(p, true)
		p.rig.rootPart.CFrame = at * seated(p)
	else
		bend(p, false)
		p.rig.rootPart.CFrame = at * CFrame.new(0, p.rig.rootOffsetStuds, 0)
	end
end

local function leave(p: Person)
	p.spot = nil
	bend(p, false)
	p.anim:pause()
	p.rig.rootPart.CFrame = HIDDEN
end

-- 지금 채워야 할 자리. 점원이 먼저, 밤에는 손님 없이 점원만.
local function wanted(eye: Vector3): { Attachment }
	local close: { { shop: Shop, d: number } } = {}
	for _, shop in shops do
		local d = (shop.centre - eye).Magnitude
		if d < NEAR then
			table.insert(close, { shop = shop, d = d })
		end
	end
	table.sort(close, function(a, b)
		return a.d < b.d
	end)
	local open = Lighting.ClockTime > 7 and Lighting.ClockTime < 23
	local out: { Attachment } = {}
	for i = 1, math.min(2, #close) do
		for _, clerks in { true, false } do
			for _, spot in close[i].shop.spots do
				local clerk = spot:GetAttribute("Pose") == "clerk"
				if clerk == clerks and (clerk or open) then
					table.insert(out, spot)
				end
			end
		end
	end
	return out
end

local function assign(spots: { Attachment })
	local taken: { [Attachment]: boolean } = {}
	for _, p in people do
		local spot = p.spot
		if spot then
			if table.find(spots, spot) then
				taken[spot] = true
			else
				leave(p)
			end
		end
	end
	for _, spot in spots do
		if taken[spot] then
			continue
		end
		local role = tostring(spot:GetAttribute("Role"))
		local pick: Person? = nil
		for _, p in people do
			if not p.spot then
				if p.rig.role == role then
					pick = p
					break
				elseif not pick and ADULT[role] and ADULT[p.rig.role] then
					pick = p
				end
			end
		end
		if pick then
			place(pick, spot)
		end
	end
end

function ShopPeople.start()
	local district = workspace:WaitForChild("District", 120)
	if not district then
		return
	end
	PeopleModels.waitReady(30)
	for _, model in district:GetChildren() do
		local fit = model:FindFirstChild("ShopFit")
		local holder = fit and fit:FindFirstChild("ShopPeople")
		if holder and holder:IsA("BasePart") then
			local spots: { Attachment } = {}
			for _, a in holder:GetChildren() do
				if a:IsA("Attachment") then
					table.insert(spots, a)
				end
			end
			if #spots > 0 then
				table.insert(shops, { centre = holder.Position, spots = spots })
			end
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShopPeopleLocal"
	folder.Parent = workspace
	build(folder)
	while folder.Parent do
		local cam = workspace.CurrentCamera
		if cam then
			assign(wanted(cam.CFrame.Position))
			local now = os.clock()
			for _, p in people do
				local spot = p.spot
				if spot and spot:GetAttribute("Pose") ~= "sit" then
					local turn = math.floor(now / 6 + p.seed * 1.7) % 3
					local state: AnimGraph.AnimState = if turn == 0
						then "look_around"
						elseif spot:GetAttribute("Pose") == "clerk" then "shop_idle"
						else "wait"
					p.anim:update(state, 0, 0, true)
				end
			end
		end
		task.wait(0.4)
	end
end

return ShopPeople
