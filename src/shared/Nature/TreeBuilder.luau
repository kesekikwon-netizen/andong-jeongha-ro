--!strict
-- 한국형 가로수·조경수 빌더(5수종 × 3수령: young/mid/mature, SeasonSpec.SEASON = 2026-05-w1).
--
-- 메시 우선순위(urgent_nature_weeds: 공유 MeshPart 로 파트 폭증 방지):
--   1) ReplicatedStorage.MeshTemplates 에 Blender v2 템플릿(예: Tree_Ginkgo_Mid_v2)이 올라와 있으면 최우선 사용.
--   2) 아직 v2 업로드 전에는 ReplicatedStorage.MeshTemplates 의 기존 공유 MeshPart
--      (Tree_Pine / Tree_Ginkgo / Tree_Deciduous, 나무당 1 MeshPart)를 3수령 높이·회전·배치로 재사용.
--      → 프로시저럴 20~30파트 폭증(+10,433 BaseParts 회귀)을 완전히 차단하고 인스턴싱 성능 확보.
--   3) MeshTemplates 가 없는 오프라인/헤드리스 환경에서만 경량 프로시저럴 폴백(나무당 4~7파트) 사용.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Util = require(script.Parent.Parent.Build.Streetscape.Util)
local MeshTemplates = require(script.Parent.Parent.Build.MeshTemplates)
local SeasonSpec = require(script.Parent.SeasonSpec)

local TreeBuilder = {}

TreeBuilder.TAG_WIND_CANOPY = "WindCanopy"

local function findV2Template(species: string, age: SeasonSpec.Age): string?
	local folder = ReplicatedStorage:FindFirstChild("MeshTemplates")
	if not folder then
		return nil
	end
	local sp = SeasonSpec.getSpecies(species)
	local exact = sp.templateBase .. "_" .. SeasonSpec.ageTag(age) .. "_v2"
	local tExact = folder:FindFirstChild(exact)
	if tExact and tExact:IsA("Model") then
		return exact
	end
	local generic = sp.templateBase
	local tGen = folder:FindFirstChild(generic)
	if
		tGen
		and tGen:IsA("Model")
		and tGen:GetAttribute("NatureVersion") == SeasonSpec.NATURE_VERSION
	then
		return generic
	end
	return nil
end

local function findSharedMeshTemplate(species: string): string?
	local folder = ReplicatedStorage:FindFirstChild("MeshTemplates")
	if not folder then
		return nil
	end
	local preferred = if species == "pine"
		then "Tree_Pine"
		elseif species == "ginkgo" then "Tree_Ginkgo"
		else "Tree_Deciduous"
	local t = folder:FindFirstChild(preferred)
	if t and t:IsA("Model") then
		return preferred
	end
	local fallback = folder:FindFirstChild("Tree_Deciduous")
	if fallback and fallback:IsA("Model") then
		return "Tree_Deciduous"
	end
	return nil
end

-- 원기둥 줄기/지주목(from → to)
local function limb(
	ctx: Util.Ctx,
	parent: Instance,
	role: string,
	from: Vector3,
	to: Vector3,
	dia: number,
	color: Color3,
	collide: boolean,
	shadow: boolean,
	tag: string?
)
	local delta = to - from
	local len = delta.Magnitude
	if len < 0.05 then
		return
	end
	Util.part(ctx, parent, role, {
		size = Vector3.new(len, dia, dia),
		cf = Util.between(from, to) * CFrame.Angles(0, math.rad(90), 0),
		color = color,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		collide = collide,
		shadow = shadow,
		tag = tag,
	})
end

-- 유목용 한국형 삼각 지주목 + 흑색 결속 보호대(근거리 유목 전용)
function TreeBuilder.addStakes(
	ctx: Util.Ctx,
	parent: Instance,
	base: Vector3,
	heightM: number,
	rng: Random
)
	local stakeH = math.clamp(heightM * 0.34, 1.35, 1.85)
	local woodCol = Color3.fromRGB(132, 108, 78)
	local bandCol = Color3.fromRGB(52, 50, 48)
	for k = 1, 3 do
		local a = k * (math.pi * 2 / 3) + rng:NextNumber() * 0.25
		local foot = base + Vector3.new(math.cos(a) * 0.50, 0, math.sin(a) * 0.50)
		local head = base + Vector3.new(math.cos(a) * 0.14, stakeH, math.sin(a) * 0.14)
		limb(ctx, parent, "TreeStake", foot, head, 0.055, woodCol, false, false, Util.TAG_NEAR)
	end
	Util.part(ctx, parent, "TreeStakeBand", {
		size = Vector3.new(0.16, 0.26, 0.26),
		cf = Util.upright(base + Vector3.new(0, stakeH - 0.12, 0)),
		color = bandCol,
		material = Enum.Material.Fabric,
		shape = Enum.PartType.Cylinder,
		tag = Util.TAG_NEAR,
	})
end

export type BuildOpts = {
	age: SeasonSpec.Age?,
	dbh: number?,
	scale: number?,
	detail: number?,
	stakes: boolean?,
}

export type ShrubPlaceOpts = {
	kind: MeshTemplates.ShrubKind?,
	yawRad: number?,
	color: Color3?,
	role: string?,
	name: string?,
	collide: boolean?,
	shadow: boolean?,
	wind: boolean?,
	sinkM: number?,
}

-- 소형 실사 식생(관목·생울타리·화분·고사리) 배치 헬퍼 (BACKLOG F3).
-- ReplicatedStorage.MeshTemplates 의 PBR 잎 메시(Shrub_*)를 1파트로 배치하며, ctx.total 을 자동 갱신한다.
function TreeBuilder.placeShrub(
	ctx: Util.Ctx,
	parent: Instance,
	posM: Vector3,
	sizeM: Vector3,
	opts: ShrubPlaceOpts?
): BasePart?
	local o = opts or {}
	local placed, added = MeshTemplates.placeShrub(parent, {
		positionM = posM,
		sizeM = sizeM,
		yawRad = o.yawRad,
		kind = o.kind,
		color = o.color,
		role = o.role or "Shrub",
		name = o.name or "Shrub",
		canCollide = o.collide == true,
		castShadow = o.shadow == true,
		tag = if o.wind then TreeBuilder.TAG_WIND_CANOPY else nil,
		sinkM = o.sinkM,
	})
	if placed and added > 0 then
		ctx.total += added
		if o.wind then
			placed:SetAttribute("WindPivotBottom", true)
		end
	end
	return placed
end

function TreeBuilder.build(
	ctx: Util.Ctx,
	parent: Instance,
	species: string,
	base: Vector3,
	rng: Random,
	opts: BuildOpts?
): SeasonSpec.Age
	local o = opts or {}
	local sp = SeasonSpec.getSpecies(species)
	local hashSeed = math.floor(base.X * 19 + base.Z * 37)
	local age: SeasonSpec.Age = o.age or SeasonSpec.pickAge(o.dbh, hashSeed)
	local ap = SeasonSpec.AGES[age] or SeasonSpec.AGES.mid
	local scale = (o.scale or 1.0) * (0.94 + rng:NextNumber() * 0.12)
	local detail = o.detail or 3
	local yaw = rng:NextNumber() * math.pi * 2
	local targetH = sp.baseHeightM * ap.heightMul * scale

	-- 1) Blender v2 메시 템플릿 우선 사용(업로드 완료 시 자동 승격)
	local v2Name = findV2Template(species, age)
	if v2Name then
		local clone, added = MeshTemplates.place(v2Name, parent, {
			positionM = base,
			targetHeightM = targetH,
			yawRad = yaw,
			role = sp.role,
			canCollide = false,
			castShadow = detail >= 2,
		})
		if clone and added > 0 then
			ctx.total += added
			clone:SetAttribute("Species", species)
			clone:SetAttribute("TreeAge", age)
			clone:SetAttribute("Season", SeasonSpec.SEASON)
			if detail >= 3 then
				for _, d in clone:GetDescendants() do
					if d:IsA("MeshPart") and string.find(d.Name, "Canopy", 1, true) then
						CollectionService:AddTag(d, TreeBuilder.TAG_WIND_CANOPY)
					end
				end
				if o.stakes == true or (o.stakes == nil and ap.stakes) then
					TreeBuilder.addStakes(ctx, parent, base, targetH, rng)
				end
			end
			return age
		end
	end

	-- 2) 공유 MeshPart 템플릿(Tree_Pine / Tree_Ginkgo / Tree_Deciduous, 나무당 1 MeshPart)
	local sharedName = findSharedMeshTemplate(species)
	if sharedName then
		local clone, added = MeshTemplates.place(sharedName, parent, {
			positionM = base,
			targetHeightM = targetH,
			yawRad = yaw,
			role = sp.role,
			canCollide = false,
			castShadow = detail >= 2,
		})
		if clone and added > 0 then
			ctx.total += added
			clone:SetAttribute("Species", species)
			clone:SetAttribute("TreeAge", age)
			clone:SetAttribute("Season", SeasonSpec.SEASON)
			if detail >= 3 then
				for _, d in clone:GetDescendants() do
					if d:IsA("MeshPart") then
						-- 단일 메시 나무는 바닥 피벗 흔들림 플래그를 붙여 줄기가 지면에서 뜨지 않게 한다
						d:SetAttribute("WindPivotBottom", true)
						CollectionService:AddTag(d, TreeBuilder.TAG_WIND_CANOPY)
					end
				end
				if o.stakes == true or (o.stakes == nil and ap.stakes) then
					TreeBuilder.addStakes(ctx, parent, base, targetH, rng)
				end
			end
			return age
		end
	end

	-- 3) 오프라인/헤드리스 경량 폴백(MeshTemplates 부재 시에만 실행, 비구형 교차 잎다발)
	local trunkDia = sp.baseTrunkDiaM * ap.trunkMul * scale
	local crownR = sp.baseCrownRadiusM * ap.crownMul * scale
	local forkH = targetH * sp.forkRatio
	local barkCol = Util.lerpColor(sp.barkLower, 0.05, rng)
	local midCol = Util.lerpColor(sp.leafMid, 0.06, rng)
	local sunCol = Util.lerpColor(sp.leafSun, 0.06, rng)
	local shadeCol = Util.lerpColor(sp.leafShade, 0.06, rng)

	limb(
		ctx,
		parent,
		"TreeTrunk",
		base,
		base + Vector3.new(0, forkH + (targetH - forkH) * 0.25, 0),
		trunkDia,
		barkCol,
		true,
		true
	)

	local clusters = if detail >= 3 then 4 elseif detail == 2 then 3 else 2
	for k = 1, clusters do
		local a = yaw + (k - 1) * (math.pi * 2 / clusters)
		local r = if k == 1 then 0 else crownR * 0.48
		local y = forkH + (targetH - forkH) * (if k == 1 then 0.66 else 0.44 + (k % 2) * 0.14)
		local w = crownR * (if k == 1 then 1.30 else 1.00)
		local h = (targetH - forkH) * (if sp.evergreen then 0.34 else 0.48)
		local p = Util.part(ctx, parent, sp.role, {
			size = Vector3.new(w, h, w * 0.72),
			cf = CFrame.new(base + Vector3.new(math.cos(a) * r, y, math.sin(a) * r))
				* CFrame.Angles(0.18 * (k % 2), a, 0.14 * ((k + 1) % 2)),
			color = if k == 1 then sunCol elseif k % 2 == 0 then midCol else shadeCol,
			material = Enum.Material.LeafyGrass,
			shadow = k == 1,
		})
		if p and detail >= 3 and k == 1 then
			CollectionService:AddTag(p, TreeBuilder.TAG_WIND_CANOPY)
		end
	end

	return age
end

return TreeBuilder
