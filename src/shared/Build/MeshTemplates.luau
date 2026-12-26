--!strict
-- MeshTemplates: ReplicatedStorage.MeshTemplates 에 저장된 PBR MeshPart 템플릿을 복제·스케일·배치한다.
-- 템플릿이 없는 오프라인 환경에서는 has() 가 false 를 돌려주므로 호출자가 프로시저럴 폴백을 유지한다.
--
-- 규약:
--   - 템플릿 Model 에 ForwardYawDeg 속성(number)이 있으면 배치 yawRad 에 더해 +Z 전면을 맞춘다.
--   - 모든 자손 BasePart 에 Role 속성을 부여해 ExteriorPbr 후처리가 PBR SurfaceAppearance 를 덮지 않게 한다.
--   - 바운딩박스 바닥 중심을 positionM (미터, Y = 지면) 에 정확히 밀착시킨다.
--   - 소형 식생(placeShrub / replaceSphereShrub, BACKLOG F3):
--     실제 PBR 알파-컷아웃 잎 메시(Shrub_* 또는 Tree_* 의 Leaves MeshPart 에서 자동 파생)를 1파트로
--     복제·맞춤 배치하며, 구형(Sphere/Ball) 관목을 일절 생성하지 않는다.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Parent.Config)

local MeshTemplates = {}

local SPM = Config.StudsPerMeter
local FOLDER_NAME = "MeshTemplates"

export type PlaceOpts = {
	positionM: Vector3, -- 지면 접지점 (m)
	targetHeightM: number?, -- 바운딩박스 Y 목표 높이 (m)
	targetLengthM: number?, -- 바운딩박스 수평 장변 목표 길이 (m)
	targetSizeM: Vector3?, -- 단일 메시 전용: 폭(X)·높이(Y)·길이(Z)를 축마다 맞춘다 (m)
	yawRad: number?, -- 월드 Y 회전 (라디안, +Z 기준)
	role: string?, -- BasePart Role 속성
	partName: string?, -- BasePart 이름 덮어쓰기(선택)
	modelName: string?, -- 복제 Model 이름
	canCollide: boolean?, -- 기본 false
	castShadow: boolean?, -- 기본 true
	tag: string?, -- CollectionService 태그(선택)
}

export type ShrubKind = "boxwood" | "hedge" | "azalea" | "pine_dwarf" | "pot_plant" | "fern"

export type ShrubOpts = {
	positionM: Vector3, -- 지면/화분 흙 접지점 (m, 바닥 기준)
	sizeM: Vector3, -- 목표 폭(X)·높이(Y)·깊이(Z) (m)
	yawRad: number?, -- 월드 Y 회전 (라디안)
	kind: ShrubKind?, -- 식생 종류 (생략 시 이름·크기·색으로 자동 판정)
	color: Color3?, -- 원본 관목 색 (SurfaceAppearance.Color 밝기 보정 틴트 적용)
	role: string?, -- BasePart Role 속성
	name: string?, -- 배치 파트 이름
	canCollide: boolean?, -- 기본 false
	castShadow: boolean?, -- 기본 false
	tag: string?, -- CollectionService 태그(선택)
	sinkM: number?, -- 흙/화분 속으로 살짝 묻는 깊이(m, 기본 0.03)
}

-- 단일 MeshPart 템플릿의 폭·높이·길이를 축별로 맞춘다. 여러 조각이거나 비스듬한 템플릿은 건드리지 않는다.
function MeshTemplates.fitSingleMesh(model: Model, sizeM: Vector3): boolean
	local mesh: MeshPart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if mesh or not d:IsA("MeshPart") then
				return false
			end
			mesh = d
		end
	end
	if not mesh or math.abs(mesh.CFrame.UpVector.Y) < 0.999 then
		return false
	end
	if math.abs(mesh.CFrame.LookVector.Z) < 0.999 then
		return false
	end
	mesh.Size = sizeM * SPM
	return true
end

local function getFolder(): Instance?
	return ReplicatedStorage:FindFirstChild(FOLDER_NAME)
end

function MeshTemplates.has(name: string): boolean
	local folder = getFolder()
	if not folder then
		return false
	end
	local t = folder:FindFirstChild(name)
	return t ~= nil and t:IsA("Model")
end

function MeshTemplates.place(name: string, parent: Instance, opts: PlaceOpts): (Model?, number)
	local folder = getFolder()
	if not folder then
		return nil, 0
	end
	local template = folder:FindFirstChild(name)
	if not template or not template:IsA("Model") then
		return nil, 0
	end
	-- 같은 본보기의 변종(이름__2)이 있으면 자리마다 번갈아 쓴다: 나무가 모두 똑같아 보이지 않게
	local variant = folder:FindFirstChild(name .. "__2")
	if variant and variant:IsA("Model") then
		local p = opts.positionM
		if math.floor(p.X * 7.3 + p.Z * 13.7) % 2 == 0 then
			template = variant
		end
	end

	local clone = template:Clone()
	clone.Name = opts.modelName or name
	clone.Parent = parent

	-- 원본 바운딩박스 기준 균일 스케일
	local _, bbSize = clone:GetBoundingBox()
	local scale = 1
	if opts.targetHeightM and bbSize.Y > 0.05 then
		scale = (opts.targetHeightM * SPM) / bbSize.Y
	elseif opts.targetLengthM then
		local horizMax = math.max(bbSize.X, bbSize.Z)
		if horizMax > 0.05 then
			scale = (opts.targetLengthM * SPM) / horizMax
		end
	end
	scale = math.clamp(scale, 0.05, 20)
	local currentScale = clone:GetScale()
	clone:ScaleTo(currentScale * scale)
	if opts.targetSizeM then
		MeshTemplates.fitSingleMesh(clone, opts.targetSizeM)
	end

	-- 현재 바운딩박스 바닥 중심을 피벗으로 지정해 지면(positionM.Y)에 밀착 + yaw 정렬
	local newCF, newSize = clone:GetBoundingBox()
	local bottomCenter = newCF.Position - Vector3.new(0, newSize.Y / 2, 0)
	local forwardYawAttr = template:GetAttribute("ForwardYawDeg")
	local forwardYawRad = if type(forwardYawAttr) == "number" then math.rad(forwardYawAttr) else 0
	local totalYaw = (opts.yawRad or 0) + forwardYawRad

	clone.WorldPivot = CFrame.new(bottomCenter)
	clone:PivotTo(CFrame.new(opts.positionM * SPM) * CFrame.Angles(0, totalYaw, 0))

	local canCollide = opts.canCollide == true
	local castShadow = if opts.castShadow ~= nil then opts.castShadow else true
	local role = opts.role
	local partName = opts.partName
	local tag = opts.tag
	local partCount = 0

	for _, d in clone:GetDescendants() do
		if d:IsA("BasePart") then
			partCount += 1
			d.Anchored = true
			d.CanCollide = canCollide
			d.CanTouch = false
			d.CastShadow = castShadow
			if role then
				d:SetAttribute("Role", role)
			end
			if partName then
				d.Name = partName
			end
			if tag then
				CollectionService:AddTag(d, tag)
			end
		end
	end

	return clone, partCount
end

-- ── F3 소형 실사 식생(관목·생울타리·화분·고사리) 1파트 PBR 메시 시스템 ─────────

type PlantSpec = {
	name: string,
	sourceTree: string,
	tint: Color3,
	aspectY: number, -- 기본 높이/폭 비율 보정
}

local PLANT_SPECS: { PlantSpec } = {
	{
		name = "Shrub_Boxwood",
		sourceTree = "Tree_Deciduous",
		tint = Color3.new(0.76, 0.96, 0.56),
		aspectY = 0.85,
	},
	{
		name = "Shrub_Boxwood__2",
		sourceTree = "Tree_Deciduous__2",
		tint = Color3.new(0.84, 1.0, 0.60),
		aspectY = 0.88,
	},
	{
		name = "Shrub_Hedge",
		sourceTree = "Tree_Deciduous",
		tint = Color3.new(0.74, 0.94, 0.54),
		aspectY = 0.82,
	},
	{
		name = "Shrub_Hedge__2",
		sourceTree = "Tree_Deciduous__2",
		tint = Color3.new(0.80, 0.98, 0.58),
		aspectY = 0.84,
	},
	{
		name = "Shrub_Azalea",
		sourceTree = "Tree_Ginkgo",
		tint = Color3.new(0.86, 1.0, 0.56),
		aspectY = 0.78,
	},
	{
		name = "Shrub_PineDwarf",
		sourceTree = "Tree_Pine",
		tint = Color3.new(0.80, 0.98, 0.66),
		aspectY = 0.80,
	},
	{
		name = "Shrub_PotPlant",
		sourceTree = "Tree_Ginkgo__2",
		tint = Color3.new(0.88, 1.0, 0.58),
		aspectY = 0.92,
	},
	{
		name = "Shrub_PotPlant__2",
		sourceTree = "Tree_Deciduous__2",
		tint = Color3.new(0.84, 1.0, 0.62),
		aspectY = 0.90,
	},
	{
		name = "Shrub_Fern",
		sourceTree = "Tree_Pine",
		tint = Color3.new(0.76, 0.98, 0.58),
		aspectY = 0.55,
	},
}

local KIND_TO_TEMPLATE: { [ShrubKind]: string } = {
	boxwood = "Shrub_Boxwood",
	hedge = "Shrub_Hedge",
	azalea = "Shrub_Azalea",
	pine_dwarf = "Shrub_PineDwarf",
	pot_plant = "Shrub_PotPlant",
	fern = "Shrub_Fern",
}

local function findFoliageMesh(treeModel: Instance): MeshPart?
	local fallback: MeshPart? = nil
	for _, d in treeModel:GetDescendants() do
		if d:IsA("MeshPart") then
			local sa = d:FindFirstChildOfClass("SurfaceAppearance")
			if sa and sa.AlphaMode == Enum.AlphaMode.Transparency then
				return d
			end
			if d.Name == "Leaves" or d.Name == "OuterLeaves" then
				return d
			end
			if d.Name ~= "Trunk" and not fallback then
				fallback = d
			end
		end
	end
	return fallback
end

local function stripBakedYaw(rot: CFrame): CFrame
	local yaw: number
	if math.abs(rot.LookVector.Y) < 0.7 then
		yaw = math.atan2(-rot.LookVector.X, -rot.LookVector.Z)
	else
		yaw = math.atan2(-rot.RightVector.Z, rot.RightVector.X)
	end
	return CFrame.Angles(0, -yaw, 0) * rot
end

-- ReplicatedStorage.MeshTemplates 에 Shrub_* 템플릿이 없으면 기존 Tree_* 의 실제 PBR 잎 MeshPart 에서
-- 자동 파생해 등록한다(멱등, 이미 전용 Creator Store 템플릿이 있으면 그대로 존중).
function MeshTemplates.ensurePlantTemplates(): number
	local folder = getFolder()
	if not folder then
		return 0
	end
	local created = 0
	for _, spec in PLANT_SPECS do
		if folder:FindFirstChild(spec.name) then
			continue
		end
		local srcTree = folder:FindFirstChild(spec.sourceTree)
			or folder:FindFirstChild("Tree_Deciduous")
			or folder:FindFirstChild("Tree_Pine")
			or folder:FindFirstChild("Tree_Ginkgo")
		if not srcTree then
			continue
		end
		local leafSrc = findFoliageMesh(srcTree)
		if not leafSrc then
			continue
		end
		local model = Instance.new("Model")
		model.Name = spec.name
		model:SetAttribute("RealPlant", true)
		model:SetAttribute("DerivedFrom", srcTree.Name)

		local p = leafSrc:Clone()
		for _, child in p:GetChildren() do
			if not child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		p.Name = "Leaves"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.CFrame = CFrame.new(0, 0, 0) * stripBakedYaw(p.CFrame.Rotation)
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.Color = spec.tint
		end
		p.Parent = model
		model.Parent = folder

		local _, bbSize = model:GetBoundingBox()
		if bbSize.Y > 0.05 then
			local targetStuds = 1.0 * SPM
			model:ScaleTo(model:GetScale() * (targetStuds / bbSize.Y))
		end
		created += 1
	end
	return created
end

-- 어두운 RGB 관목 색을 PBR 알파-컷아웃 잎 ColorMap 에 곱해도 검게 죽지 않는 밝은 승수 틴트로 변환한다.
function MeshTemplates.shrubTint(rawColor: Color3?): Color3
	if not rawColor then
		return Color3.new(0.84, 1.0, 0.60)
	end
	local r, g, b = rawColor.R, rawColor.G, rawColor.B
	-- 분홍·자주 철쭉/꽃 (예: SlopeShrub rgb(186,102,138), Flowers rgb(226,90,120))
	if r > g * 1.15 and r > 0.45 then
		if b > g * 0.90 then
			return Color3.new(1.0, 0.62, 0.80)
		end
		return Color3.new(1.0, 0.68, 0.56)
	end
	-- 연두·개나리 황녹색 (예: WallShrub rgb(176,178,56))
	if r > 0.60 and g > 0.60 and b < 0.36 then
		return Color3.new(1.0, 0.98, 0.46)
	end
	-- 마른 풀·억새 황갈색 (예: SouthJunctionStreet Weeds rgb(150,128,84))
	if r > g * 1.04 and b < g * 0.82 then
		return Color3.new(1.0, 0.90, 0.56)
	end
	-- 짙은 상록 회양목/그늘 잎
	if g < 0.36 then
		return Color3.new(0.70, 0.90, 0.54)
	end
	-- 5월 신록 녹색 톤(Tree_Deciduous 0.84, 1.0, 0.60 계열)
	local maxC = math.max(r, g, b, 0.01)
	return Color3.new(
		math.clamp(0.72 + (r / maxC) * 0.20, 0.66, 0.95),
		math.clamp(0.90 + g * 0.10, 0.88, 1.0),
		math.clamp(0.48 + (b / maxC) * 0.22, 0.46, 0.74)
	)
end

function MeshTemplates.inferShrubKind(name: string?, sizeM: Vector3, color: Color3?): ShrubKind
	local nm = if type(name) == "string" then string.lower(name) else ""
	if
		string.find(nm, "pot", 1, true)
		or string.find(nm, "window", 1, true)
		or string.find(nm, "flower", 1, true)
		or string.find(nm, "nandina", 1, true)
		or string.find(nm, "plantfoliage", 1, true)
		or string.find(nm, "styrofoam", 1, true)
	then
		return "pot_plant"
	end
	if
		string.find(nm, "weed", 1, true)
		or string.find(nm, "fern", 1, true)
		or string.find(nm, "reed", 1, true)
		or string.find(nm, "grass", 1, true)
	then
		return "fern"
	end
	if color then
		if color.R > color.G * 1.15 and color.R > 0.45 then
			return "azalea"
		end
		if color.R > 0.60 and color.G > 0.60 and color.B < 0.36 then
			return "azalea"
		end
	end
	local horizMax = math.max(sizeM.X, sizeM.Z)
	local horizMin = math.max(0.1, math.min(sizeM.X, sizeM.Z))
	if string.find(nm, "hedge", 1, true) or horizMax / horizMin >= 1.65 then
		return "hedge"
	end
	if
		string.find(nm, "pine", 1, true)
		or string.find(nm, "slope", 1, true)
		or string.find(nm, "wall", 1, true)
		or string.find(nm, "edge", 1, true)
		or string.find(nm, "lot", 1, true)
	then
		return "pine_dwarf"
	end
	if horizMax <= 0.62 then
		return "pot_plant"
	end
	return "boxwood"
end

-- 오프라인/헤드리스 폴백용 1파트 용접 잎다발 프로토타입(구형/볼 절대 금지)
local cachedFallbackProto: BasePart? = nil
local cachedFallbackOffset: CFrame = CFrame.identity

local function getFallbackLeafProto(): (BasePart?, CFrame)
	if cachedFallbackProto and cachedFallbackProto.Parent ~= nil then
		return cachedFallbackProto, cachedFallbackOffset
	end
	local scratch = Instance.new("Folder")
	scratch.Name = "_ShrubFallbackScratch"
	scratch.Parent = ReplicatedStorage

	local pieces: { BasePart } = {}
	for k = 0, 5 do
		local yaw = k * (math.pi / 3) + (k % 2) * 0.24
		local rad = 0.20 + (k % 3) * 0.08
		local h = 0.72 + (k % 3) * 0.14
		local lean = 0.24 + (k % 2) * 0.18
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = Vector3.new(0.46, h, 0.20) * SPM
		p.CFrame = CFrame.new(Vector3.new(math.cos(yaw) * rad, h * 0.45, math.sin(yaw) * rad) * SPM)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(lean, 0, 0)
		p.Color = Color3.fromRGB(72, 112, 52)
		p.Material = Enum.Material.LeafyGrass
		p.Parent = scratch
		table.insert(pieces, p)
	end
	local first = table.remove(pieces, 1) :: BasePart
	local ok, union = pcall(function()
		return first:UnionAsync(pieces, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	end)
	if ok and union then
		first:Destroy()
		for _, p in pieces do
			p:Destroy()
		end
		union.Name = "ShrubFallbackProto"
		union.UsePartColor = true
		union.Anchored = true
		union.CanCollide = false
		union.CanTouch = false
		union.CanQuery = false
		union.CastShadow = false
		union.Material = Enum.Material.LeafyGrass
		union.Parent = scratch
		cachedFallbackProto = union
		cachedFallbackOffset = union.CFrame
		return union, union.CFrame
	end
	first:Destroy()
	for _, p in pieces do
		p:Destroy()
	end
	scratch:Destroy()
	return nil, CFrame.identity
end

-- 단일 MeshPart 를 (sizeM.X, sizeM.Y, sizeM.Z) 월드 치수에 맞춰 배치한다(90°/180°/기울어진 FBX 회전 포함).
local function placeSingleLeafMesh(
	templateMesh: MeshPart,
	parent: Instance,
	posM: Vector3,
	sizeM: Vector3,
	yawRad: number,
	rawColor: Color3?,
	opts: ShrubOpts,
	kind: ShrubKind
): MeshPart
	local cl = templateMesh:Clone()
	local rot = stripBakedYaw(cl.CFrame.Rotation)
	local rv = rot.RightVector
	local uv = rot.UpVector
	local bv = -rot.LookVector

	local sxM = math.clamp(sizeM.X, 0.14, 16.0)
	local syM = math.clamp(sizeM.Y, 0.12, 6.0)
	local szM = math.clamp(sizeM.Z, 0.14, 16.0)
	local sinkM = if opts.sinkM ~= nil then opts.sinkM else math.min(0.04, syM * 0.06)

	local lx = math.sqrt((rv.X * sxM) ^ 2 + (rv.Y * syM) ^ 2 + (rv.Z * szM) ^ 2) * SPM
	local ly = math.sqrt((uv.X * sxM) ^ 2 + (uv.Y * syM) ^ 2 + (uv.Z * szM) ^ 2) * SPM
	local lz = math.sqrt((bv.X * sxM) ^ 2 + (bv.Y * syM) ^ 2 + (bv.Z * szM) ^ 2) * SPM
	cl.Size = Vector3.new(lx, ly, lz)
	local worldHalfY = 0.5 * (math.abs(rv.Y) * lx + math.abs(uv.Y) * ly + math.abs(bv.Y) * lz)

	local baseStuds = Vector3.new(posM.X, posM.Y - sinkM, posM.Z) * SPM
	cl.CFrame = CFrame.new(baseStuds + Vector3.new(0, worldHalfY, 0))
		* CFrame.Angles(0, yawRad, 0)
		* rot

	local sa = cl:FindFirstChildOfClass("SurfaceAppearance")
	if sa then
		sa.Color = MeshTemplates.shrubTint(rawColor)
	end
	if rawColor then
		cl.Color = rawColor
	end

	local collide = opts.canCollide == true
	cl.Name = opts.name or "Shrub"
	cl.Anchored = true
	cl.CanCollide = collide
	cl.CanTouch = false
	cl.CanQuery = collide
	cl.CastShadow = opts.castShadow == true
	cl:SetAttribute("Role", opts.role or "Shrub")
	cl:SetAttribute("RealPlant", true)
	cl:SetAttribute("ShrubKind", kind)
	if opts.tag then
		CollectionService:AddTag(cl, opts.tag)
	end
	cl.Parent = parent
	return cl
end

-- 소형 실사 식생 1개를 parent 아래에 배치한다(실사 PBR 잎 메시 우선, 오프라인 시 1파트 용접 잎다발 폴백).
function MeshTemplates.placeShrub(parent: Instance, opts: ShrubOpts): (BasePart?, number)
	MeshTemplates.ensurePlantTemplates()

	local sizeM = opts.sizeM
	local kind: ShrubKind = opts.kind or MeshTemplates.inferShrubKind(opts.name, sizeM, opts.color)
	local posM = opts.positionM
	local yawRad = opts.yawRad or 0

	local folder = getFolder()
	if folder then
		local baseName = KIND_TO_TEMPLATE[kind] or "Shrub_Boxwood"
		local template = folder:FindFirstChild(baseName)
		if template and template:IsA("Model") then
			local variant = folder:FindFirstChild(baseName .. "__2")
			if variant and variant:IsA("Model") then
				if math.floor(posM.X * 11.3 + posM.Z * 17.9) % 2 == 0 then
					template = variant
				end
			end
			-- 단일 MeshPart 템플릿: 불필요한 래퍼 Model 없이 1파트로 직접 배치
			local singleMesh: MeshPart? = nil
			local partCount = 0
			for _, d in template:GetDescendants() do
				if d:IsA("BasePart") then
					partCount += 1
					if d:IsA("MeshPart") then
						singleMesh = d
					end
				end
			end
			if partCount == 1 and singleMesh then
				local placed = placeSingleLeafMesh(
					singleMesh,
					parent,
					posM,
					sizeM,
					yawRad,
					opts.color,
					opts,
					kind
				)
				return placed, 1
			end
			-- 다중 파트 Creator Store 템플릿 지원
			local clone, added = MeshTemplates.place(template.Name, parent, {
				positionM = posM,
				targetHeightM = math.clamp(sizeM.Y, 0.14, 6.0),
				yawRad = yawRad,
				role = opts.role or "Shrub",
				partName = opts.name,
				modelName = opts.name or template.Name,
				canCollide = opts.canCollide == true,
				castShadow = opts.castShadow == true,
				tag = opts.tag,
			})
			if clone and added > 0 then
				local tint = MeshTemplates.shrubTint(opts.color)
				local firstPart: BasePart? = nil
				for _, d in clone:GetDescendants() do
					if d:IsA("BasePart") then
						if not firstPart then
							firstPart = d
						end
						d:SetAttribute("RealPlant", true)
						d:SetAttribute("ShrubKind", kind)
						local sa = d:FindFirstChildOfClass("SurfaceAppearance")
						if sa then
							sa.Color = tint
						elseif opts.color then
							d.Color = opts.color
						end
					end
				end
				return firstPart, added
			end
		end
	end

	-- 오프라인/헤드리스 폴백: 1파트 용접 잎다발(구형/볼 0건)
	local sxM = math.clamp(sizeM.X, 0.14, 16.0)
	local syM = math.clamp(sizeM.Y, 0.12, 6.0)
	local szM = math.clamp(sizeM.Z, 0.14, 16.0)
	local sinkM = if opts.sinkM ~= nil then opts.sinkM else math.min(0.03, syM * 0.05)
	local proto, off = getFallbackLeafProto()
	if proto then
		local cl = proto:Clone()
		local scX = (sxM * SPM) / math.max(0.2, proto.Size.X)
		local scY = (syM * SPM) / math.max(0.2, proto.Size.Y)
		local scZ = (szM * SPM) / math.max(0.2, proto.Size.Z)
		cl.Size = Vector3.new(sxM, syM, szM) * SPM
		cl.CFrame = CFrame.new(Vector3.new(posM.X, posM.Y - sinkM, posM.Z) * SPM)
			* CFrame.Angles(0, yawRad, 0)
			* CFrame.new(off.Position.X * scX, off.Position.Y * scY, off.Position.Z * scZ)
			* off.Rotation
		cl.Name = opts.name or "Shrub"
		cl.Color = opts.color or Color3.fromRGB(72, 112, 52)
		cl.Material = Enum.Material.LeafyGrass
		local collide = opts.canCollide == true
		cl.CanCollide = collide
		cl.CanTouch = false
		cl.CanQuery = collide
		cl.CastShadow = opts.castShadow == true
		cl:SetAttribute("Role", opts.role or "Shrub")
		cl:SetAttribute("RealPlant", true)
		cl:SetAttribute("ShrubKind", kind)
		if opts.tag then
			CollectionService:AddTag(cl, opts.tag)
		end
		cl.Parent = parent
		return cl, 1
	end

	-- 최후 비상 폴백(UnionAsync 미지원 환경): 단일 비구형 경사 잎다발 블록
	local p = Instance.new("Part")
	p.Name = opts.name or "Shrub"
	p.Anchored = true
	p.Size = Vector3.new(sxM, syM, szM) * SPM
	p.CFrame = CFrame.new(Vector3.new(posM.X, posM.Y + syM * 0.5 - sinkM, posM.Z) * SPM)
		* CFrame.Angles(0, yawRad, 0)
	p.Color = opts.color or Color3.fromRGB(72, 112, 52)
	p.Material = Enum.Material.LeafyGrass
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local collide = opts.canCollide == true
	p.CanCollide = collide
	p.CanTouch = false
	p.CanQuery = collide
	p.CastShadow = opts.castShadow == true
	p:SetAttribute("Role", opts.role or "Shrub")
	p:SetAttribute("RealPlant", true)
	p:SetAttribute("ShrubKind", kind)
	if opts.tag then
		CollectionService:AddTag(p, opts.tag)
	end
	p.Parent = parent
	return p, 1
end

-- 기존 구형/볼 관목 BasePart 1개를 동일 위치·치수·색·회전의 실사 소형 식생 메시로 1:1 교체한다(순 파트 +0).
function MeshTemplates.replaceSphereShrub(
	oldPart: BasePart,
	overrideOpts: { role: string?, kind: ShrubKind?, tag: string? }?
): (BasePart?, number)
	local parent = oldPart.Parent
	if not parent then
		return nil, 0
	end
	local sm = oldPart:FindFirstChildOfClass("SpecialMesh")
	local mulX, mulY, mulZ = 1.0, 1.0, 1.0
	if sm then
		mulX = math.clamp(sm.Scale.X, 0.5, 1.25)
		mulY = math.clamp(sm.Scale.Y, 0.5, 1.45)
		mulZ = math.clamp(sm.Scale.Z, 0.5, 1.25)
	end
	local sizeM = Vector3.new(
		(oldPart.Size.X / SPM) * mulX,
		(oldPart.Size.Y / SPM) * mulY,
		(oldPart.Size.Z / SPM) * mulZ
	)
	local posCenterM = oldPart.Position / SPM
	-- 구형 메쉬의 중심에서 실제 바닥 지점(Y - h/2) 산출
	local rawHalfYM = (oldPart.Size.Y / SPM) * 0.5
	local bottomPosM = Vector3.new(posCenterM.X, posCenterM.Y - rawHalfYM, posCenterM.Z)
	local look = oldPart.CFrame.LookVector
	local yawRad = math.atan2(-look.X, -look.Z)

	local existingRole = oldPart:GetAttribute("Role")
	local roleStr = if overrideOpts and overrideOpts.role
		then overrideOpts.role
		elseif type(existingRole) == "string" then existingRole
		else "Shrub"
	local windTag: string? = if overrideOpts and overrideOpts.tag
		then overrideOpts.tag
		elseif CollectionService:HasTag(oldPart, "WindCanopy") then "WindCanopy"
		else nil

	local placed, added = MeshTemplates.placeShrub(parent, {
		positionM = bottomPosM,
		sizeM = sizeM,
		yawRad = yawRad,
		kind = if overrideOpts then overrideOpts.kind else nil,
		color = oldPart.Color,
		role = roleStr,
		name = oldPart.Name,
		canCollide = oldPart.CanCollide,
		castShadow = oldPart.CastShadow,
		tag = windTag,
	})
	if placed and added > 0 then
		-- 기존 거리 LOD 태그 등 유지
		for _, tagName in CollectionService:GetTags(oldPart) do
			if tagName ~= "WindCanopy" then
				CollectionService:AddTag(placed, tagName)
			end
		end
		oldPart:Destroy()
		return placed, added
	end
	return nil, 0
end

return MeshTemplates
