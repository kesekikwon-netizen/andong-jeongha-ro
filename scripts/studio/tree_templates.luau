-- 실사 나무 + 소형 관목·화분·생울타리 본보기 만들기(편집 모드에서 한 번 실행).
-- 결과는 플레이스의 ReplicatedStorage.MeshTemplates 에 저장된다.
-- 원본: Creator Store 무료 모델(2026-12-26 확인, 스크립트 없음)
--   8205214267  RedwoodTree-Var01 (lekhiv)              → Tree_Pine, Shrub_PineDwarf, Shrub_Fern
--   98950444096614 (PBR) Realistic Oak Trees Pack Free (Letaij) → Tree_Deciduous, Tree_Ginkgo,
--                  Shrub_Boxwood, Shrub_Hedge, Shrub_Azalea, Shrub_PotPlant
-- 준비: insert_asset 로 두 모델을 ServerStorage.TreeTrial 에 Pine1, OakPack 이름으로 넣는다.
-- 이전 본보기는 ServerStorage.OldTreeTemplates 에 남겨 둔다.
local MT = game.ReplicatedStorage.MeshTemplates
local trial = game.ServerStorage.TreeTrial
local old = game.ServerStorage:FindFirstChild("OldTreeTemplates")
if not old then
	old = Instance.new("Folder")
	old.Name = "OldTreeTemplates"
	old.Parent = game.ServerStorage
end

local function make(
	name: string,
	parts: { BasePart },
	leafTint: Color3,
	targetHeightM: number?,
	attr: string?
)
	local current = MT:FindFirstChild(name)
	if current then
		if
			old:FindFirstChild(name)
			or current:GetAttribute("RealTree")
			or current:GetAttribute("RealPlant")
		then
			current:Destroy()
		else
			current.Parent = old
		end
	end
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute(attr or "RealTree", true)
	for _, src in parts do
		local p = src:Clone()
		for _, d in p:GetDescendants() do
			if not d:IsA("SurfaceAppearance") then
				d:Destroy()
			end
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CollisionFidelity = Enum.CollisionFidelity.Box
		p.RenderFidelity = Enum.RenderFidelity.Automatic
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		local leaf = sa ~= nil and sa.AlphaMode == Enum.AlphaMode.Transparency
		if leaf then
			sa.Color = leafTint
		end
		p.Name = if leaf then "Leaves" else "Trunk"
		p.Parent = m
	end
	m.Parent = MT
	-- 어느 쪽에서 재도 같은 크기로 맞춘다: 나무 6m, 소형 관목·화분 1m
	local _, size = m:GetBoundingBox()
	m:ScaleTo((targetHeightM or 6) * 3.5714 / size.Y)
end

local function pick(model: Instance, names: { string }): { BasePart }
	local out = {}
	for _, n in names do
		table.insert(out, model:FindFirstChild(n, true) :: BasePart)
	end
	return out
end

local function pickLeaf(model: Instance, names: { string }): { BasePart }
	for _, n in names do
		local found = model:FindFirstChild(n, true)
		if found and found:IsA("BasePart") then
			local sa = found:FindFirstChildOfClass("SurfaceAppearance")
			if sa and sa.AlphaMode == Enum.AlphaMode.Transparency then
				return { found }
			end
		end
	end
	return { model:FindFirstChild(names[1], true) :: BasePart }
end

local pack = trial.OakPack
-- 1) 수목 5종 (줄기 + PBR 알파-컷아웃 잎)
make(
	"Tree_Pine",
	pick(trial.Pine1, { "OuterLeaves", "Trunk" }),
	Color3.new(0.86, 1, 0.72),
	6,
	"RealTree"
)
make(
	"Tree_Deciduous",
	pick(pack, { "Tree02", "Tree02.001" }),
	Color3.new(0.84, 1, 0.6),
	6,
	"RealTree"
)
make(
	"Tree_Deciduous__2",
	pick(pack, { "Tree08", "Tree08.001" }),
	Color3.new(0.84, 1, 0.6),
	6,
	"RealTree"
)
make(
	"Tree_Ginkgo",
	pick(pack, { "Tree07", "Tree07.001" }),
	Color3.new(0.92, 1, 0.52),
	6,
	"RealTree"
)
make(
	"Tree_Ginkgo__2",
	pick(pack, { "Tree03.001", "Tree03.002" }),
	Color3.new(0.92, 1, 0.52),
	6,
	"RealTree"
)

-- 2) 소형 관목·생울타리·화분·고사리 9종 (줄기 제외, 1파트 PBR 잎 메시, BACKLOG F3)
make(
	"Shrub_Boxwood",
	pickLeaf(pack, { "Tree02", "Tree02.001" }),
	Color3.new(0.76, 0.96, 0.56),
	1.0,
	"RealPlant"
)
make(
	"Shrub_Boxwood__2",
	pickLeaf(pack, { "Tree08", "Tree08.001" }),
	Color3.new(0.84, 1.0, 0.60),
	1.0,
	"RealPlant"
)
make(
	"Shrub_Hedge",
	pickLeaf(pack, { "Tree02", "Tree02.001" }),
	Color3.new(0.74, 0.94, 0.54),
	1.0,
	"RealPlant"
)
make(
	"Shrub_Hedge__2",
	pickLeaf(pack, { "Tree08", "Tree08.001" }),
	Color3.new(0.80, 0.98, 0.58),
	1.0,
	"RealPlant"
)
make(
	"Shrub_Azalea",
	pickLeaf(pack, { "Tree07", "Tree07.001" }),
	Color3.new(0.86, 1.0, 0.56),
	1.0,
	"RealPlant"
)
make(
	"Shrub_PineDwarf",
	pickLeaf(trial.Pine1, { "OuterLeaves", "Trunk" }),
	Color3.new(0.80, 0.98, 0.66),
	1.0,
	"RealPlant"
)
make(
	"Shrub_PotPlant",
	pickLeaf(pack, { "Tree03.001", "Tree03.002" }),
	Color3.new(0.88, 1.0, 0.58),
	1.0,
	"RealPlant"
)
make(
	"Shrub_PotPlant__2",
	pickLeaf(pack, { "Tree08", "Tree08.001" }),
	Color3.new(0.84, 1.0, 0.62),
	1.0,
	"RealPlant"
)
make(
	"Shrub_Fern",
	pickLeaf(trial.Pine1, { "OuterLeaves", "Trunk" }),
	Color3.new(0.76, 0.98, 0.58),
	1.0,
	"RealPlant"
)

return "tree + shrub templates ready"
