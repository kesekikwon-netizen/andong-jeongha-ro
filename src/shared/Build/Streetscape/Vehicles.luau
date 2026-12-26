--!strict
-- 한국형 주차 차량 템플릿 배치기 + lane nature 공용 API `Vehicles.parkedVehicle(kind, colorSeed, cf)`.
--
-- 설계 계약 (verdict_life_2 & ENGINEERING.md):
--   1. 차종별 1:1 엄격 매핑: 어떤 차종도 다른 차종(예: compact → Car_Porter)을 반환하지 않는다.
--   2. Blender 제작 메시 템플릿(ReplicatedStorage.MeshTemplates.Car_<Kind> / _LOD1) 우선 사용:
--      근거리(LOD0) ≤ 6 인스턴스(Body, Glass, Wheel_FL/FR/RL/RR), 원거리(LOD1) = 1 인스턴스.
--      Body 파트에 Color 틴트를 적용해 하나의 메시로 모든 도색 색상을 표현한다.
--   3. 템플릿 미임포트 환경 폴백도 근거리 ≤ 6파트 / 원거리 1파트로 파트 폭발을 방지한다.
--   4. 모든 파트 Role 속성(Car*, Scooter*) 부여 → ExteriorPbr 후처리가 색·재질을 덮지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local RoadNetwork = require(script.Parent.Parent.Parent.Data.RoadNetwork)
local Util = require(script.Parent.Util)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local Vehicles = {}

local SPM = Config.StudsPerMeter

export type VehicleKind =
	"compact"
	| "sedan"
	| "suv"
	| "van"
	| "porter"
	| "compact_box"
	| "crossover"
	| "shuttle"
	| "cargo_box"
	| "taxi"

export type CarType = {
	key: VehicleKind,
	templateLod0: string,
	templateLod1: string,
	L: number, -- 전장 (m)
	W: number, -- 전폭 (m)
	H: number, -- 전고 (m)
	rr: number, -- 바퀴 반지름 (m)
	hood: number,
	trunk: number,
	ovF: number,
	ovR: number,
	rearRun: number,
	isTruck: boolean?,
	boxCargo: boolean?,
	isTaxi: boolean?,
	fixedColor: Color3?,
}

-- 9종 한국 동네 일반 차종(무상표), Blender assets/blender/life/build_vehicles.py 치수와 1:1 일치
Vehicles.TYPES = {
	compact = {
		key = "compact",
		templateLod0 = "Car_Compact",
		templateLod1 = "Car_Compact_LOD1",
		L = 3.6,
		W = 1.6,
		H = 1.5,
		rr = 0.28,
		hood = 0.68,
		trunk = 0,
		ovF = 0.66,
		ovR = 0.64,
		rearRun = 0.28,
	} :: CarType,
	sedan = {
		key = "sedan",
		templateLod0 = "Car_Sedan",
		templateLod1 = "Car_Sedan_LOD1",
		L = 4.72,
		W = 1.82,
		H = 1.44,
		rr = 0.31,
		hood = 1.15,
		trunk = 0.56,
		ovF = 0.94,
		ovR = 0.98,
		rearRun = 1.0,
	} :: CarType,
	suv = {
		key = "suv",
		templateLod0 = "Car_SUV",
		templateLod1 = "Car_SUV_LOD1",
		L = 4.62,
		W = 1.88,
		H = 1.68,
		rr = 0.36,
		hood = 1.0,
		trunk = 0,
		ovF = 0.91,
		ovR = 0.95,
		rearRun = 0.24,
	} :: CarType,
	van = {
		key = "van",
		templateLod0 = "Car_Van",
		templateLod1 = "Car_Van_LOD1",
		L = 5.1,
		W = 1.92,
		H = 1.92,
		rr = 0.35,
		hood = 0.72,
		trunk = 0,
		ovF = 0.93,
		ovR = 1.01,
		rearRun = 0.16,
	} :: CarType,
	porter = {
		key = "porter",
		templateLod0 = "Car_Porter",
		templateLod1 = "Car_Porter_LOD1",
		L = 4.85,
		W = 1.74,
		H = 1.96,
		rr = 0.34,
		hood = 0.22,
		trunk = 0,
		ovF = 0.9,
		ovR = 1.18,
		rearRun = 0.08,
		isTruck = true,
	} :: CarType,
	compact_box = {
		key = "compact_box",
		templateLod0 = "Car_CompactBox",
		templateLod1 = "Car_CompactBox_LOD1",
		L = 3.6,
		W = 1.6,
		H = 1.7,
		rr = 0.28,
		hood = 0.52,
		trunk = 0,
		ovF = 0.6,
		ovR = 0.56,
		rearRun = 0.14,
	} :: CarType,
	crossover = {
		key = "crossover",
		templateLod0 = "Car_Crossover",
		templateLod1 = "Car_Crossover_LOD1",
		L = 4.35,
		W = 1.82,
		H = 1.56,
		rr = 0.34,
		hood = 0.96,
		trunk = 0,
		ovF = 0.84,
		ovR = 0.86,
		rearRun = 0.48,
	} :: CarType,
	shuttle = {
		key = "shuttle",
		templateLod0 = "Car_Shuttle",
		templateLod1 = "Car_Shuttle_LOD1",
		L = 5.2,
		W = 1.94,
		H = 2.04,
		rr = 0.35,
		hood = 0.7,
		trunk = 0,
		ovF = 0.94,
		ovR = 1.04,
		rearRun = 0.14,
		fixedColor = Color3.fromRGB(234, 188, 44),
	} :: CarType,
	cargo_box = {
		key = "cargo_box",
		templateLod0 = "Car_CargoBox",
		templateLod1 = "Car_CargoBox_LOD1",
		L = 4.9,
		W = 1.78,
		H = 2.3,
		rr = 0.34,
		hood = 0.22,
		trunk = 0,
		ovF = 0.93,
		ovR = 1.19,
		rearRun = 0.08,
		isTruck = true,
		boxCargo = true,
		fixedColor = Color3.fromRGB(236, 238, 240),
	} :: CarType,
	taxi = {
		key = "taxi",
		templateLod0 = "Car_Taxi",
		templateLod1 = "Car_Taxi_LOD1",
		L = 4.72,
		W = 1.82,
		H = 1.44,
		rr = 0.31,
		hood = 1.15,
		trunk = 0.56,
		ovF = 0.94,
		ovR = 0.98,
		rearRun = 1.0,
		isTaxi = true,
	} :: CarType,
}

Vehicles.KINDS = {
	"compact",
	"sedan",
	"suv",
	"van",
	"porter",
	"compact_box",
	"crossover",
	"shuttle",
	"cargo_box",
	"taxi",
} :: { VehicleKind }

-- 국내 등록 차량 색상 비중 근사(흰·은·회·검 위주)
local PAINT = {
	{ 0.36, Color3.fromRGB(232, 233, 232) },
	{ 0.56, Color3.fromRGB(154, 158, 162) },
	{ 0.74, Color3.fromRGB(32, 34, 38) },
	{ 0.84, Color3.fromRGB(86, 90, 96) },
	{ 0.9, Color3.fromRGB(36, 58, 106) },
	{ 0.95, Color3.fromRGB(132, 32, 38) },
	{ 1.0, Color3.fromRGB(194, 184, 162) },
}

-- 메시 외곽 치수(m). 폭에는 사이드미러가 포함되므로 차폭보다 조금 넓다.
function Vehicles.meshSizeM(spec: CarType): Vector3
	return Vector3.new(spec.W * 1.1, spec.H, spec.L)
end

-- 경차·승합차·택시 실사 색상 팔레트(무상표)
local COMPACT_PAINT = {
	{ 0.28, Color3.fromRGB(234, 235, 232) }, -- 진주 화이트
	{ 0.46, Color3.fromRGB(168, 194, 208) }, -- 스카이블루 그레이
	{ 0.62, Color3.fromRGB(182, 200, 190) }, -- 민트 실버
	{ 0.76, Color3.fromRGB(224, 214, 188) }, -- 크림 베이지
	{ 0.88, Color3.fromRGB(78, 82, 88) }, -- 다크 그레이
	{ 1.0, Color3.fromRGB(168, 46, 52) }, -- 체리 레드
}

local VAN_PAINT = {
	{ 0.42, Color3.fromRGB(234, 235, 236) }, -- 화이트
	{ 0.76, Color3.fromRGB(30, 32, 36) }, -- 블랙
	{ 0.92, Color3.fromRGB(92, 96, 102) }, -- 메탈릭 그레이
	{ 1.0, Color3.fromRGB(164, 168, 174) }, -- 실버
}

local TAXI_SILVER = Color3.fromRGB(190, 196, 202)
local TAXI_WHITE = Color3.fromRGB(232, 235, 238)
local PORTER_BLUE = Color3.fromRGB(36, 74, 134)
local GLASS = Color3.fromRGB(26, 32, 38)
local TIRE = Color3.fromRGB(24, 24, 26)
local TRIM = Color3.fromRGB(34, 35, 38)

local function pickFromTable(tbl: { { any } }, x: number): Color3
	local u = math.clamp(x, 0, 1)
	for _, e in tbl do
		if u <= (e[1] :: number) then
			return e[2] :: Color3
		end
	end
	return tbl[1][2] :: Color3
end

function Vehicles.pickColor(x: number): Color3
	return pickFromTable(PAINT, x)
end

local function colorForSeed(spec: CarType, seed: number): Color3
	if spec.fixedColor then
		return spec.fixedColor
	end
	local h = (math.abs(math.floor(seed)) * 1103515245 + 12345) % 2147483648
	local u = (h % 10000) / 10000
	if spec.key == "porter" then
		return if u < 0.32 then PAINT[1][2] else PORTER_BLUE
	elseif spec.key == "taxi" then
		return if u < 0.55 then TAXI_WHITE else TAXI_SILVER
	elseif spec.key == "compact" or spec.key == "compact_box" then
		return pickFromTable(COMPACT_PAINT, u)
	elseif spec.key == "van" then
		return pickFromTable(VAN_PAINT, u)
	end
	return Vehicles.pickColor(u)
end

function Vehicles.colorForSeed(spec: CarType, seed: number): Color3
	return colorForSeed(spec, seed)
end

-- 엄격한 1:1 차종 → 템플릿 이름 조회. 다른 차종 템플릿은 절대 반환하지 않는다.
function Vehicles.templateNameFor(kind: VehicleKind, lodRank: number?): string?
	local spec = Vehicles.TYPES[kind]
	if not spec then
		return nil
	end
	local rank = lodRank or 3
	if rank <= 1 and MeshTemplates.has(spec.templateLod1) then
		return spec.templateLod1
	end
	if MeshTemplates.has(spec.templateLod0) then
		return spec.templateLod0
	end
	return nil
end

local tintDonors: { [string]: SurfaceAppearance } = {}

local function findTintDonor(meshId: string): SurfaceAppearance?
	local cached = tintDonors[meshId]
	if cached and cached.Parent then
		return cached
	end
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if not district then
		return nil
	end
	for _, inst in district:GetDescendants() do
		if inst:IsA("SurfaceAppearance") then
			local p = inst.Parent
			if p and p:IsA("MeshPart") and p:GetAttribute("Role") == "ParkedCarMesh" then
				tintDonors[p.MeshId] = inst
				if p.MeshId == meshId then
					return inst
				end
			end
		end
	end
	return nil
end

-- Body 메시에만 도색 틴트를 입힌다(유리·타이어·휠·트림은 원색 유지).
-- PBR SurfaceAppearance 가 붙은 단일 메시도 sa.Color 를 함께 틴트해 차종 색이 반영되게 하며,
-- TextureID 만 있는 단일 메시에는 편집 빌드 시 SurfaceAppearance 생성, 런타임 시 기존 도너 복제로 색을 입힌다.
local function applyBodyTint(model: Model, paint: Color3)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			if role == "CarTrim" then
				continue
			end
			local n = string.lower(d.Name)
			local skipPart = string.find(n, "glass") ~= nil
				or string.find(n, "window") ~= nil
				or string.find(n, "wheel") ~= nil
				or string.find(n, "tire") ~= nil
				or string.find(n, "lamp") ~= nil
				or string.find(n, "trim") ~= nil
				or string.find(n, "mirror") ~= nil
			if
				not skipPart
				and (
					string.find(n, "body") ~= nil
					or string.find(n, "lod1") ~= nil
					or n == "parkedcarmesh"
					or role == "ParkedCarMesh"
				)
			then
				d.Color = paint
				if d:IsA("MeshPart") then
					local sa = d:FindFirstChildOfClass("SurfaceAppearance")
					if sa then
						sa.Color = paint
					elseif d.TextureID ~= "" then
						local created = Instance.new("SurfaceAppearance")
						local okMap = pcall(function()
							created.ColorMap = d.TextureID
							created.Color = paint
						end)
						if okMap then
							created.Parent = d
						else
							created:Destroy()
							local donor = findTintDonor(d.MeshId)
							if donor then
								local cloned = donor:Clone()
								cloned.Color = paint
								cloned.Parent = d
							end
						end
					end
				end
			end
		end
	end
end

-- 템플릿 미임포트 시 경량 폴백(근거리 6파트 이하, 원거리 1파트).
local function buildLeanFallback(
	parent: Instance?,
	spec: CarType,
	paint: Color3,
	baseCF: CFrame,
	lodRank: number
): (Model, number)
	local m = Instance.new("Model")
	m.Name = "ParkedCar_" .. spec.key
	m:SetAttribute("Role", "ParkedCar")
	m:SetAttribute("carType", spec.key)
	m:SetAttribute("verified", false)
	if parent then
		m.Parent = parent
	end

	local count = 0
	local function addPart(
		name: string,
		role: string,
		sizeM: Vector3,
		localPosM: Vector3,
		col: Color3,
		mat: Enum.Material,
		shape: Enum.PartType?,
		collide: boolean,
		shadow: boolean
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = collide
		p.CanTouch = false
		p.CanQuery = collide
		p.CastShadow = shadow
		p.Size = sizeM * SPM
		p.CFrame = baseCF * CFrame.new(localPosM * SPM)
		p.Color = col
		p.Material = mat
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p:SetAttribute("Role", role)
		p.Parent = m
		count += 1
	end

	local L, W, H, rr = spec.L, spec.W, spec.H, spec.rr
	local cl = rr * 0.58

	-- 원거리(LOD1): 단일 1파트 실루엣
	if lodRank <= 1 then
		addPart(
			"Body_LOD1",
			"CarBody",
			Vector3.new(W - 0.1, H - cl, L - 0.16),
			Vector3.new(0, cl + (H - cl) * 0.5, 0),
			paint,
			Enum.Material.SmoothPlastic,
			nil,
			true,
			false
		)
		return m, count
	end

	-- 근거리(LOD0 폴백): 정확히 6파트(차체 + 유리/적재함 + 바퀴 4)
	local bodyH = math.max(0.55, H * 0.44)
	if spec.isTruck then
		local cabL = 1.66
		local bedL = L - cabL - 0.2
		local cabZ = L * 0.5 - cabL * 0.5 - 0.1
		local bedZ = -(L * 0.5 - bedL * 0.5 - 0.1)
		addPart(
			"Body",
			"CarBody",
			Vector3.new(W - 0.08, H - cl, cabL),
			Vector3.new(0, cl + (H - cl) * 0.5, cabZ),
			paint,
			Enum.Material.SmoothPlastic,
			nil,
			true,
			true
		)
		local cargoH = if spec.boxCargo then H - cl - 0.35 else 0.58
		local cargoCol = if spec.boxCargo then Color3.fromRGB(232, 234, 236) else paint
		addPart(
			"Cargo",
			"CarCargo",
			Vector3.new(W, cargoH, bedL),
			Vector3.new(0, cl + 0.38 + cargoH * 0.5, bedZ),
			cargoCol,
			Enum.Material.Metal,
			nil,
			true,
			true
		)
	else
		addPart(
			"Body",
			"CarBody",
			Vector3.new(W - 0.1, bodyH, L - 0.18),
			Vector3.new(0, cl + bodyH * 0.5, 0),
			paint,
			Enum.Material.SmoothPlastic,
			nil,
			true,
			true
		)
		local gh = math.max(0.45, H - (cl + bodyH))
		local gLen = math.max(1.2, L - spec.hood - spec.trunk - 0.45)
		local gZ = (spec.trunk - spec.hood) * 0.35
		addPart(
			"Glass",
			"CarGlass",
			Vector3.new(W - 0.26, gh, gLen),
			Vector3.new(0, cl + bodyH + gh * 0.5, gZ),
			GLASS,
			Enum.Material.Glass,
			nil,
			false,
			true
		)
	end

	local wf = L * 0.5 - spec.ovF
	local wr = -(L * 0.5 - spec.ovR)
	local wx = W * 0.5 - 0.1
	for _, z in { wf, wr } do
		for _, sx in { -1, 1 } do
			addPart(
				"Wheel",
				"CarTire",
				Vector3.new(0.2, rr * 2, rr * 2),
				Vector3.new(sx * wx, rr, z),
				TIRE,
				Enum.Material.Rubber,
				Enum.PartType.Cylinder,
				false,
				false
			)
		end
	end

	return m, count
end

-- Studio 에 전용 GLB 가 아직 올라오지 않은 차종도 원시 박스 대신
-- 가장 가까운 3D 메시를 목표 차종 치수(L/W/H)로 맞추고 전용 트림(택시 갓등, 탑차 적재함, 학원차 경광등·띠)을
-- 붙여 실루엣과 차종을 유지한다. Vehicles.templateNameFor() 의 1:1 엄격 계약은 그대로 유지한다.
local DONOR_MESH_KIND: { [VehicleKind]: VehicleKind } = {
	sedan = "sedan",
	taxi = "sedan",
	suv = "suv",
	compact = "suv",
	compact_box = "suv",
	crossover = "suv",
	van = "suv",
	shuttle = "suv",
	porter = "porter",
	cargo_box = "porter",
}
local FALLBACK_DONORS: { VehicleKind } = { "sedan", "suv", "porter" }

-- 차종에 사용할 3D 메시 템플릿, 네이티브 여부, 메시 맞춤 크기(m)를 돌려준다.
function Vehicles.meshTemplateFor(kind: VehicleKind, lodRank: number?): (string?, boolean, Vector3)
	local spec = Vehicles.TYPES[kind] or Vehicles.TYPES.sedan
	local rank = lodRank or 3
	local exact = Vehicles.templateNameFor(spec.key, rank)
	if exact then
		return exact, true, Vehicles.meshSizeM(spec)
	end
	local donor = DONOR_MESH_KIND[spec.key] or "sedan"
	local donorTmpl = Vehicles.templateNameFor(donor, rank)
	if not donorTmpl then
		for _, k in FALLBACK_DONORS do
			donorTmpl = Vehicles.templateNameFor(k, rank)
			if donorTmpl then
				donor = k
				break
			end
		end
	end
	if not donorTmpl then
		return nil, false, Vehicles.meshSizeM(spec)
	end
	-- 탑차(cargo_box)가 포터 기반 메시를 쓸 때는 운전실 높이(1.96m)를 유지하고 적재함 트림으로 2.30m 를 만든다.
	if spec.key == "cargo_box" and donor == "porter" then
		return donorTmpl, false, Vector3.new(spec.W * 1.1, 1.96, spec.L)
	end
	return donorTmpl, false, Vehicles.meshSizeM(spec)
end

function Vehicles.hasMesh(kind: VehicleKind, lodRank: number?): boolean
	local tmpl = Vehicles.meshTemplateFor(kind, lodRank)
	return tmpl ~= nil
end

local function makeTrimPart(
	parent: Instance,
	name: string,
	sizeM: Vector3,
	cf: CFrame,
	col: Color3,
	mat: Enum.Material,
	collide: boolean,
	shadow: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = shadow
	p.Size = sizeM * SPM
	p.CFrame = cf
	p.Color = col
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Role", "CarTrim")
	p.Parent = parent
	return p
end

local function addTaxiFaceLabel(part: BasePart, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "TaxiSign_" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 96
	gui.LightInfluence = 0.25
	gui.Brightness = 1.15
	gui.AlwaysOnTop = false
	gui.Parent = part
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = "택시"
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(22, 46, 84)
	lbl.Parent = gui
end

-- 차종 구분용 경량 트림(≤ 2파트, 수평 외곽은 본체 메시 안에 넣어 RimSpin 휠 위치를 보존한다).
-- carFrame: 지면 중심(stud), LookVector(-Z) = 차 앞, +Z = 차 뒤, +Y = 위.
function Vehicles.attachVariantTrim(
	parent: Instance,
	spec: CarType,
	carFrame: CFrame,
	isExactMesh: boolean,
	isMoving: boolean?
): { BasePart }
	local added: { BasePart } = {}
	if isExactMesh then
		return added
	end
	local moving = isMoving == true
	if spec.key == "taxi" then
		local cap = makeTrimPart(
			parent,
			"TaxiCap",
			Vector3.new(0.56, 0.18, 0.22),
			carFrame * CFrame.new(0, (spec.H + 0.06) * SPM, 0.08 * SPM),
			Color3.fromRGB(246, 242, 224),
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		addTaxiFaceLabel(cap, Enum.NormalId.Front)
		addTaxiFaceLabel(cap, Enum.NormalId.Back)
		table.insert(added, cap)
	elseif spec.key == "cargo_box" then
		-- 1톤 탑차 흰색 밀폐 적재함(운전실 뒤 -0.66m .. +2.38m, 높이 0.82 .. 2.30m)
		local box = makeTrimPart(
			parent,
			"CargoBox",
			Vector3.new(spec.W - 0.04, 1.48, 3.04),
			carFrame * CFrame.new(0, (0.82 + 0.74) * SPM, 0.86 * SPM),
			Color3.fromRGB(238, 240, 242),
			Enum.Material.SmoothPlastic,
			not moving,
			true
		)
		table.insert(added, box)
	elseif spec.key == "shuttle" then
		-- 노란 어린이 학원 차량 지붕 경광등 + 측면 안전띠(거울 폭 안쪽 유지)
		local beacon = makeTrimPart(
			parent,
			"ShuttleBeacon",
			Vector3.new(0.72, 0.12, 0.2),
			carFrame * CFrame.new(0, (spec.H + 0.03) * SPM, -0.35 * SPM),
			Color3.fromRGB(244, 148, 22),
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		local belt = makeTrimPart(
			parent,
			"ShuttleBelt",
			Vector3.new(spec.W + 0.02, 0.14, spec.L * 0.68),
			carFrame * CFrame.new(0, 0.92 * SPM, 0.1 * SPM),
			Color3.fromRGB(36, 40, 48),
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		table.insert(added, beacon)
		table.insert(added, belt)
	end
	return added
end

-- 절차적 주차장(Vehicles.car) 호출에 동네 실제 차종 다양성을 반영(구획 폭·길이 준수).
local function diversifyParkingKind(requested: CarType, seed: number): CarType
	local bucket = (math.abs(math.floor(seed)) * 73 + 19) % 100
	if requested.key == "compact" then
		return if bucket < 65 then Vehicles.TYPES.compact else Vehicles.TYPES.compact_box
	elseif requested.key == "sedan" then
		if bucket < 68 then
			return Vehicles.TYPES.sedan
		elseif bucket < 86 then
			return Vehicles.TYPES.crossover
		else
			return Vehicles.TYPES.taxi
		end
	elseif requested.key == "suv" then
		if bucket < 52 then
			return Vehicles.TYPES.suv
		elseif bucket < 72 then
			return Vehicles.TYPES.van
		elseif bucket < 83 then
			return Vehicles.TYPES.porter
		elseif bucket < 92 then
			return Vehicles.TYPES.cargo_box
		else
			return Vehicles.TYPES.shuttle
		end
	end
	return requested
end

-- lane nature 및 전 구역 주차장 공용 API:
--   Vehicles.parkedVehicle(kind, colorSeed, cf, parent?, lodRank?)
--   cf: 지면 위 주차 위치·방향 CFrame (stud 단위, LookVector 가 차 앞)
function Vehicles.parkedVehicle(
	kind: VehicleKind,
	colorSeed: number,
	cf: CFrame,
	parent: Instance?,
	lodRank: number?
): Model
	local spec = Vehicles.TYPES[kind] or Vehicles.TYPES.sedan
	local rank = lodRank or 3
	local tmpl, isExact, fitSizeM = Vehicles.meshTemplateFor(spec.key, rank)
	local paint = colorForSeed(spec, colorSeed)
	if tmpl then
		local posM = cf.Position / SPM
		local look = cf.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local dir = if flatLook.Magnitude > 1e-4 then flatLook.Unit else Vector3.new(0, 0, 1)
		-- 템플릿 앞면은 +Z(ForwardYawDeg 적용 후)이므로 LookVector 쪽으로 돌린다
		local yawRad = math.atan2(dir.X, dir.Z)
		local targetParent: Instance = parent or workspace
		local m, added = MeshTemplates.place(tmpl, targetParent, {
			positionM = posM,
			targetLengthM = fitSizeM.Z,
			targetSizeM = fitSizeM,
			yawRad = yawRad,
			role = "ParkedCarMesh",
			modelName = "ParkedCar_" .. spec.key,
			canCollide = true,
			castShadow = rank >= 2,
		})
		if m and added > 0 then
			m:SetAttribute("Role", "ParkedCar")
			m:SetAttribute("carType", spec.key)
			m:SetAttribute("verified", false)
			applyBodyTint(m, paint)
			local carFrame = CFrame.lookAt(posM * SPM, (posM + dir) * SPM)
			Vehicles.attachVariantTrim(m, spec, carFrame, isExact, false)
			return m
		end
	end

	local m = buildLeanFallback(parent, spec, paint, cf, rank)
	return m
end

-- 기존 Streetscape/KoreanStreet 호환 시그니처.
-- 반환: 만든 파트 수
function Vehicles.car(
	ctx: Util.Ctx,
	parent: Instance,
	pos: Vector3,
	facing: Vector3,
	ground: number,
	t: CarType,
	color: Color3,
	lodRank: number
): number
	if lodRank < 1 then
		return 0
	end
	local requested = Vehicles.TYPES[t.key] or t
	local posSeed = math.floor(math.abs(pos.X * 13 + pos.Z * 31))
	local spec = diversifyParkingKind(requested, posSeed)
	local tmpl, isExact, fitSizeM = Vehicles.meshTemplateFor(spec.key, lodRank)
	local paint = if spec.key == "sedan"
			or spec.key == "suv"
			or spec.key == "crossover"
		then (spec.fixedColor or color)
		else colorForSeed(spec, posSeed)
	if tmpl then
		local flatFace = Vector3.new(facing.X, 0, facing.Z)
		local dir = if flatFace.Magnitude > 1e-4 then flatFace.Unit else Vector3.new(0, 0, 1)
		local yawRad = math.atan2(dir.X, dir.Z)
		local posM = Vector3.new(pos.X, ground, pos.Z)
		local m, added = MeshTemplates.place(tmpl, parent, {
			positionM = posM,
			targetLengthM = fitSizeM.Z,
			targetSizeM = fitSizeM,
			yawRad = yawRad,
			role = "ParkedCarMesh",
			modelName = "ParkedCar_" .. spec.key,
			canCollide = true,
			castShadow = lodRank >= 2,
		})
		if m and added > 0 then
			m:SetAttribute("Role", "ParkedCar")
			m:SetAttribute("carType", spec.key)
			m:SetAttribute("verified", false)
			applyBodyTint(m, paint)
			local carFrame = CFrame.lookAt(posM * SPM, (posM + dir) * SPM)
			local trimParts = Vehicles.attachVariantTrim(m, spec, carFrame, isExact, false)
			local totalAdded = added + #trimParts
			ctx.total += totalAdded
			return totalAdded
		end
	end

	local base = Util.frame(Vector3.new(pos.X, ground, pos.Z), facing)
	local baseStuds = CFrame.new(base.Position * SPM) * base.Rotation
	local _, added = buildLeanFallback(parent, spec, paint, baseStuds, lodRank)
	ctx.total += added
	return added
end

-- 이륜차(배달 스쿠터 포함). 근거리 전용.
function Vehicles.scooter(
	ctx: Util.Ctx,
	parent: Instance,
	pos: Vector3,
	facing: Vector3,
	ground: number,
	color: Color3,
	topCase: boolean
): number
	local before = ctx.total
	local m = Util.model("ParkedScooter", parent)
	m:SetAttribute("Role", "ParkedScooter")
	local base = Util.frame(Vector3.new(pos.X, ground, pos.Z), facing)
	local function P(
		role: string,
		size: Vector3,
		x: number,
		y: number,
		z: number,
		col: Color3,
		rotX: number?,
		shape: Enum.PartType?,
		collide: boolean?
	)
		Util.part(ctx, m, role, {
			size = size,
			cf = base * CFrame.new(x, y, z) * CFrame.Angles(math.rad(rotX or 0), 0, 0),
			color = col,
			material = if role == "ScooterTire"
				then Enum.Material.Rubber
				else Enum.Material.SmoothPlastic,
			shape = shape,
			collide = collide,
			tag = Util.TAG_NEAR,
		})
	end
	P(
		"ScooterTire",
		Vector3.new(0.1, 0.42, 0.42),
		0,
		0.21,
		0.58,
		TIRE,
		0,
		Enum.PartType.Cylinder,
		true
	)
	P(
		"ScooterTire",
		Vector3.new(0.1, 0.42, 0.42),
		0,
		0.21,
		-0.55,
		TIRE,
		0,
		Enum.PartType.Cylinder,
		true
	)
	P("ScooterBody", Vector3.new(0.3, 0.34, 0.72), 0, 0.5, -0.2, color, 0, nil, true)
	P("ScooterShield", Vector3.new(0.36, 0.62, 0.07), 0, 0.62, 0.48, color, -12)
	P("ScooterSeat", Vector3.new(0.27, 0.08, 0.56), 0, 0.71, -0.2, TRIM)
	if topCase then
		P(
			"ScooterTopCase",
			Vector3.new(0.4, 0.32, 0.4),
			0,
			0.92,
			-0.46,
			Color3.fromRGB(226, 226, 222)
		)
	end
	return ctx.total - before
end

-- ── 도로 연석 평행주차 배치 (verdict_life_5 #3 & critic_review.md §4 #2) ──
-- lane street 의 Data/Streets 및 Data/RoadNetwork 좌표를 읽어 강남1길 및 상가 도로
-- 연석에 실제 로드뷰와 같이 평행주차 차량을 배치한다.
-- 절대 금지 구역: 횡단보도(±9m), 교차로/모서리(±9.5m), 학교 정문 앞(서측 z -6..+18),
-- 옆길/진입로 입구(반경 7.5m).

export type CurbSpot = {
	streetName: string,
	side: number,
	posM: Vector3,
	facing: Vector3,
	kind: VehicleKind,
	seed: number,
}

local CURB_FOLDER_NAME = "CurbParkedVehicles"
local CURB_KINDS: { VehicleKind } = {
	"sedan",
	"compact",
	"taxi",
	"suv",
	"porter",
	"van",
	"shuttle",
	"cargo_box",
	"crossover",
	"compact_box",
	"sedan",
	"suv",
	"taxi",
	"compact",
}

local function streetFrameM(street: any): (Vector3, CFrame)
	local vertical = street.vertical == true
	local base = if vertical then (street.x or 0) else (street.z or 0)
	local center = if vertical then (street.zCenter or 0) else (street.xCenter or 0)
	local pivot = if vertical then Vector3.new(base, 0, center) else Vector3.new(center, 0, base)
	return pivot, CFrame.Angles(0, math.rad(street.rotationY or 0), 0)
end

local function streetToWorldM(street: any, across: number, along: number): Vector3
	local pivot, rot = streetFrameM(street)
	local localV = if street.vertical == true
		then Vector3.new(across, 0, along)
		else Vector3.new(along, 0, across)
	return pivot + rot:VectorToWorldSpace(localV)
end

local function streetDirM(street: any): Vector3
	local _, rot = streetFrameM(street)
	local localD = if street.vertical == true then Vector3.new(0, 0, 1) else Vector3.new(1, 0, 0)
	local w = rot:VectorToWorldSpace(localD)
	local flat = Vector3.new(w.X, 0, w.Z)
	return if flat.Magnitude > 1e-4 then flat.Unit else localD
end

local function worldToStreetLocalM(street: any, p: Vector3): (number, number)
	local pivot, rot = streetFrameM(street)
	local l = rot:VectorToObjectSpace(p - pivot)
	if street.vertical == true then
		return l.X, l.Z
	end
	return l.Z, l.X
end

-- 교차로·횡단보도·학교 정문·옆길 입구를 모두 피한 연석 주차 자리 계산(순수 함수, 테스트 가능)
function Vehicles.planCurbParked(): { CurbSpot }
	local spots: { CurbSpot } = {}

	-- 1) 모든 횡단보도 중심점 수집
	local crossPts: { Vector3 } = {}
	for _, st in Streets do
		if st.vertical == true and type(st.crosswalkZ) == "number" then
			local along = (st.crosswalkZ :: number) - (st.zCenter or 0)
			table.insert(crossPts, streetToWorldM(st, 0, along))
		elseif st.vertical ~= true and type(st.crosswalkX) == "number" then
			local along = (st.crosswalkX :: number) - (st.xCenter or 0)
			table.insert(crossPts, streetToWorldM(st, 0, along))
		end
	end

	-- 2) 모든 옆길/골목(RoadNetwork) 끝점 수집(진입로 입구 막힘 방지)
	local drivewayPts: { Vector3 } = {}
	for _, road in RoadNetwork do
		local pts = road.points
		if pts and #pts >= 2 then
			local p1 = pts[1]
			local p2 = pts[#pts]
			table.insert(drivewayPts, Vector3.new(p1[1], 0, p1[2]))
			table.insert(drivewayPts, Vector3.new(p2[1], 0, p2[2]))
		end
	end

	-- 3) 도로별 허용 연석 측(4차로 간선 SchoolNorth 는 주정차 금지, 좁은 상가길은 한쪽, 9m 본선은 양쪽)
	local allowedSides: { [string]: { number } } = {
		-- SchoolEast 는 양쪽이 황색선이라 세워 둔 차가 없다(네이버 거리뷰 2026-04-10)
		-- SchoolSouth 는 로드뷰대로 Build/Landmarks/SchoolLaneStreet 가 세운다(직접 몰 수 있는 차)
		Gangnam6Gil = { 1 }, -- 강남6길 남측 상가 연석
		Gangnam7Gil = { 1 }, -- 강남7길 남측 상가 연석
		SouthLane = { -1, 1 }, -- 남단 상가 본선 양측 연석(7-ELEVEN/bhc 앞 포함)
	}

	-- 3D 메시 기반(전용 또는 근접 메시+트림) 차종만 샘플링해 박스 폴백 혼재 방지
	local availableKinds: { VehicleKind } = {}
	for _, k in CURB_KINDS do
		if Vehicles.hasMesh(k, 3) then
			table.insert(availableKinds, k)
		end
	end
	local kindPool = if #availableKinds > 0 then availableKinds else CURB_KINDS

	local placed: { Vector3 } = {}
	local seedIdx = 1

	for _, st in Streets do
		local name = tostring(st.name or "")
		local sides = allowedSides[name]
		if not sides then
			continue
		end
		local halfW = (st.width :: number) * 0.5
		local halfL = (st.length :: number) * 0.5
		local dir = streetDirM(st)

		for _, side in sides do
			-- 양 끝 교차로 이격 14m 확보
			local s = -halfL + 14.0
			local sMax = halfL - 14.0
			while s <= sMax do
				local h = (seedIdx * 1103515245 + 12345) % 2147483648
				seedIdx += 1
				local kind = kindPool[(h // 17) % #kindPool + 1]
				-- 학교 앞(SchoolEast) 서측 담장 쪽에는 트럭·승합차보다 승용/SUV/경차 위주
				if
					name == "SchoolEast"
					and side == -1
					and (
						kind == "porter"
						or kind == "cargo_box"
						or kind == "van"
						or kind == "shuttle"
					)
				then
					if #availableKinds == 0 or Vehicles.hasMesh("sedan", 3) then
						kind = "sedan"
					else
						for _, ak in availableKinds do
							if
								ak ~= "porter"
								and ak ~= "cargo_box"
								and ak ~= "van"
								and ak ~= "shuttle"
							then
								kind = ak
								break
							end
						end
					end
				end
				local spec = Vehicles.TYPES[kind]
				local across = side * (halfW - spec.W * 0.5 - 0.1)
				local p = streetToWorldM(st, across, s)

				local ok = true
				-- A) 학교 정문 앞(SchoolEast 서측 z -8..+19) 절대 비움
				if name == "SchoolEast" and side == -1 and p.Z >= -8.0 and p.Z <= 19.0 then
					ok = false
				end

				-- B) 모든 횡단보도(±9.5m) 비움
				if ok then
					for _, cp in crossPts do
						if (Vector3.new(p.X - cp.X, 0, p.Z - cp.Z)).Magnitude < 9.5 then
							ok = false
							break
						end
					end
				end

				-- C) 다른 Street 교차로·T자 모서리(상대 도로 폭/2 + 보도 + 7.5m) 비움
				if ok then
					for _, other in Streets do
						if other ~= st then
							local oAcross, oAlong = worldToStreetLocalM(other, p)
							local oHalfW = (other.width :: number) * 0.5
								+ (other.sidewalk or 2.0)
								+ 7.5
							local oHalfL = (other.length :: number) * 0.5 + 7.5
							if math.abs(oAcross) < oHalfW and math.abs(oAlong) < oHalfL then
								ok = false
								break
							end
						end
					end
				end

				-- D) 옆길/진입로 입구(반경 7.5m) 비움
				if ok then
					for _, dp in drivewayPts do
						if (Vector3.new(p.X - dp.X, 0, p.Z - dp.Z)).Magnitude < 7.5 then
							ok = false
							break
						end
					end
				end

				-- E) 기존 배치 차량과 겹침 방지(최소 중심 간격 6.8m)
				if ok then
					for _, prev in placed do
						if (Vector3.new(p.X - prev.X, 0, p.Z - prev.Z)).Magnitude < 6.8 then
							ok = false
							break
						end
					end
				end

				-- 자연스러운 빈 칸(약 18% 확률로 한 칸 비워 실사 리듬 유지)
				if ok and (h // 31) % 100 >= 18 then
					-- 국내 우측 평행주차 방향: 진행 차선 방향과 일치
					-- (진행 방향의 오른쪽 = dir × +Y. 세로 도로와 가로 도로에서 side 의 부호 뜻이 다르다)
					local outward = p - streetToWorldM(st, 0, s)
					local facing = if dir:Cross(Vector3.yAxis):Dot(outward) > 0 then dir else -dir
					table.insert(spots, {
						streetName = name,
						side = side,
						posM = Vector3.new(p.X, 0.2, p.Z),
						facing = facing,
						kind = kind,
						seed = h,
					})
					table.insert(placed, p)
					-- 다음 차량까지 여유로운 평행주차 간격(차장 + 2.0~4.1m 여유, 범퍼 밀착 방지)
					s += spec.L + 2.0 + ((h // 53) % 16) * 0.14
				else
					s += 4.2
				end
			end
		end
	end

	return spots
end

-- 지정 부모 아래에 강남1길·상가 도로 연석 주차 차량 모델들을 생성한다(1대당 ≤ 6파트).
function Vehicles.buildCurbParked(parent: Instance): (Folder, number)
	local existing = parent:FindFirstChild(CURB_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = CURB_FOLDER_NAME
	folder.Parent = parent

	local spots = Vehicles.planCurbParked()
	for idx, sp in spots do
		local lookAt = sp.posM + sp.facing
		local cf = CFrame.lookAt(sp.posM * SPM, lookAt * SPM)
		local m = Vehicles.parkedVehicle(sp.kind, sp.seed, cf, folder, 3)
		m.Name = string.format("CurbCar_%s_%02d_%s", sp.streetName, idx, sp.kind)
		m:SetAttribute("streetName", sp.streetName)
		m:SetAttribute("curbSide", sp.side)
	end
	folder:SetAttribute("carCount", #spots)
	return folder, #spots
end

-- 이미 배치돼 있으면 재사용하고, 없으면 한 번만 배치하는 멱등 헬퍼.
function Vehicles.ensureCurbParked(parent: Instance): number
	local existing = parent:FindFirstChild(CURB_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		local cnt = existing:GetAttribute("carCount")
		if type(cnt) == "number" and cnt > 0 then
			return cnt
		end
	end
	local _, count = Vehicles.buildCurbParked(parent)
	return count
end

return Vehicles
