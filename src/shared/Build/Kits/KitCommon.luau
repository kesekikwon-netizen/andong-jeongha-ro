--!strict
-- 외관 디테일 키트 공용 헬퍼 (WindowKit / BalconyKit / RoofKit / RooftopEquipment / FacadeTrim).
--
-- 규칙
--   * 모든 치수·좌표는 미터. 스터드 변환은 Geometry(Config.StudsPerMeter)만 한다.
--   * 파트 생성은 Geometry.box 를 통한다(쐐기·코너쐐기·원통도 Geometry.box 의 shape 옵션).
--   * 키트가 만든 모든 BasePart 에는 Role 어트리뷰트가 붙는다 → 통합 담당의 재질 패스가
--     Role 별로 MaterialVariant 를 배정한다. (예: "WindowFrame", "WindowGlass", "RoofSheet")
--   * 장식 파트는 기본 CanCollide=false, CanTouch=false.
--   * 결정론: 같은 seed → 같은 결과. 로드뷰 이미지는 텍스처로 쓰지 않는다(상시 지침 7).
--
-- 프레임 규약 (벽 부착 키트)
--   cf = 미터 단위 월드 CFrame. cf.LookVector = 벽 바깥쪽 법선(로컬 -Z), cf.UpVector = +Y.
--   로컬 +X = cf.RightVector(벽을 따라가는 방향). KitCommon.wallFrame() 으로 만든다.

local Geometry = require(script.Parent.Parent.Geometry)
local Config = require(script.Parent.Parent.Parent.Config)

local KitCommon = {}

export type Lod = "near" | "mid" | "far"
export type Budget = { limit: number, used: number, lod: Lod }
export type KitResult = {
	model: Model?,
	instances: { BasePart },
	parts: number,
	lod: Lod?,
	dropped: number,
}
export type PartSpec = {
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	role: string,
	material: Enum.Material?,
	transparency: number?,
	reflectance: number?,
	castShadow: boolean?,
	canCollide: boolean?,
	weathering: number?,
	shape: Enum.PartType?,
}
export type Emitter = {
	parent: Instance,
	parts: { BasePart },
	budget: Budget?,
	lod: Lod,
	dropped: number,
}

KitCommon.ROLE_ATTR = "Role"
KitCommon.KIT_ATTR = "Kit"
KitCommon.LOD_ATTR = "Lod"
KitCommon.WEATHER_ATTR = "Weathering"

-- 건물 1동당 파트 예산(통합 담당과 합의한 티어).
KitCommon.BUDGETS = { near = 120, mid = 40, far = 10 }

local LOD_RANK: { [string]: number } = { near = 3, mid = 2, far = 1 }
local LOD_BY_RANK: { [number]: Lod } = { [3] = "near", [2] = "mid", [1] = "far" }

-- "near"|"mid"|"far" 또는 숫자(1=near, 2=mid, 3=far). 그 외/nil → "near".
function KitCommon.normLod(lod: any): Lod
	if lod == "near" or lod == "mid" or lod == "far" then
		return lod
	end
	if lod == 2 then
		return "mid"
	elseif lod == 3 then
		return "far"
	end
	return "near"
end

function KitCommon.rank(lod: Lod): number
	return LOD_RANK[lod] or 3
end

function KitCommon.lower(lod: Lod): Lod?
	return LOD_BY_RANK[KitCommon.rank(lod) - 1]
end

-- ── 예산 ────────────────────────────────────────────────
-- 건물 하나당 newBudget 하나를 만들어 그 건물의 모든 키트 호출에 같이 넘긴다.
function KitCommon.newBudget(lod: any, limit: number?): Budget
	local l = KitCommon.normLod(lod)
	return { limit = limit or KitCommon.BUDGETS[l], used = 0, lod = l }
end

function KitCommon.remaining(budget: Budget?): number
	if budget == nil then
		return math.huge
	end
	return math.max(0, budget.limit - budget.used)
end

function KitCommon.charge(budget: Budget?, n: number)
	if budget then
		budget.used += n
	end
end

-- 요청 LOD 부터 낮은 쪽으로 내려가며 costs[lod] 가 남은 예산에 맞는 첫 LOD 를 고른다.
function KitCommon.fit(budget: Budget?, lod: Lod, cost: (Lod) -> number): Lod?
	local l: Lod? = lod
	local left = KitCommon.remaining(budget)
	while l ~= nil do
		if cost(l) <= left then
			return l
		end
		l = KitCommon.lower(l)
	end
	return nil
end

-- ── 난수 ────────────────────────────────────────────────
local function hashString(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end

-- seed: Random | number | string | nil → Random (nil 이면 0 고정, 결정론 유지)
function KitCommon.rng(seed: any): Random
	if typeof(seed) == "Random" then
		return seed :: Random
	elseif type(seed) == "number" then
		return Random.new(math.floor(seed))
	elseif type(seed) == "string" then
		return Random.new(hashString(seed))
	end
	return Random.new(0)
end

function KitCommon.chance(rng: Random, p: number): boolean
	return rng:NextNumber() < p
end

-- ── 좌표 ────────────────────────────────────────────────
function KitCommon.toStuds(cf: CFrame): CFrame
	return CFrame.new(cf.Position * Config.StudsPerMeter) * cf.Rotation
end

-- 벽 프레임: origin(미터)에서 facing 방향을 바깥 법선으로 하는 CFrame.
-- facing: "south"(+Z) | "north"(-Z) | "east"(+X) | "west"(-X) | 숫자(도, 0=+Z 남, 90=+X 동)
-- yawOffsetDeg: 지구 회전각(예: +6.5°)을 더할 때.
function KitCommon.wallFrame(origin: Vector3, facing: any, yawOffsetDeg: number?): CFrame
	local deg = 0
	if facing == "south" then
		deg = 0
	elseif facing == "east" then
		deg = 90
	elseif facing == "north" then
		deg = 180
	elseif facing == "west" then
		deg = 270
	elseif type(facing) == "number" then
		deg = facing
	end
	deg += yawOffsetDeg or 0
	local r = math.rad(deg)
	local n = Vector3.new(math.sin(r), 0, math.cos(r))
	return CFrame.lookAt(origin, origin + n)
end

-- 수평 프레임(지붕·옥상 설비): 위치 + Y축 회전(도). 로컬 X=폭, Z=깊이.
function KitCommon.flatFrame(origin: Vector3, yawDeg: number?): CFrame
	return CFrame.new(origin) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
end

-- ── 색 ──────────────────────────────────────────────────
local GRIME = Color3.fromRGB(84, 80, 72)

function KitCommon.mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- 밝기만 ±amt 비율로 흔든다(색상 유지).
function KitCommon.jitter(c: Color3, rng: Random, amt: number): Color3
	local k = 1 + (rng:NextNumber() * 2 - 1) * amt
	return Color3.new(
		math.clamp(c.R * k, 0, 1),
		math.clamp(c.G * k, 0, 1),
		math.clamp(c.B * k, 0, 1)
	)
end

-- 풍화: 0(새것)~1(심함). 그을음 쪽으로 끌어당기고 채도를 약간 뺀다.
function KitCommon.weather(c: Color3, w: number): Color3
	w = math.clamp(w, 0, 1)
	local grey = (c.R + c.G + c.B) / 3
	local desat = Color3.new(
		c.R + (grey - c.R) * 0.3 * w,
		c.G + (grey - c.G) * 0.3 * w,
		c.B + (grey - c.B) * 0.3 * w
	)
	return desat:Lerp(GRIME, 0.22 * w)
end

-- 풍화 변형 3종(깨끗/보통/노후) 중 하나. style.weathering 이 숫자면 그대로 쓴다.
KitCommon.WEATHER_VARIANTS = { 0.08, 0.35, 0.7 }
function KitCommon.pickWeathering(style: any, rng: Random): number
	if type(style) == "table" and type(style.weathering) == "number" then
		return math.clamp(style.weathering, 0, 1)
	end
	return KitCommon.WEATHER_VARIANTS[rng:NextInteger(1, #KitCommon.WEATHER_VARIANTS)]
end

-- style 테이블에서 키를 읽되 없으면 기본값.
function KitCommon.get(style: any, key: string, default: any): any
	if type(style) == "table" and style[key] ~= nil then
		return style[key]
	end
	return default
end

-- ── 파트 생성 ───────────────────────────────────────────
function KitCommon.part(parent: Instance, spec: PartSpec): Part
	local p = Geometry.box({
		name = spec.name,
		size = spec.size,
		position = spec.cf.Position,
		color = spec.color,
		parent = parent,
		material = spec.material,
		transparency = spec.transparency,
		canCollide = spec.canCollide == true,
		castShadow = spec.castShadow,
		shape = spec.shape,
	})
	p.CFrame = KitCommon.toStuds(spec.cf)
	p.CanTouch = false
	if spec.reflectance ~= nil then
		p.Reflectance = spec.reflectance
	end
	p:SetAttribute(KitCommon.ROLE_ATTR, spec.role)
	if spec.weathering ~= nil then
		p:SetAttribute(KitCommon.WEATHER_ATTR, math.floor(spec.weathering * 100 + 0.5) / 100)
	end
	return p
end

-- 원통 축을 세로(Y)로 세우는 회전. Geometry 원통은 로컬 X 축 → size = (높이, 지름, 지름).
KitCommon.UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- ── Emitter: 예산을 지키며 중요도 순으로 파트를 쌓는다 ──────────
function KitCommon.emitter(parent: Instance, lod: Lod, budget: Budget?): Emitter
	return { parent = parent, parts = {}, budget = budget, lod = lod, dropped = 0 }
end

-- 예산이 남아 있으면 파트를 만들고 반환, 아니면 nil (dropped 증가).
function KitCommon.add(e: Emitter, spec: PartSpec): Part?
	if KitCommon.remaining(e.budget) < 1 then
		e.dropped += 1
		return nil
	end
	local p = KitCommon.part(e.parent, spec)
	table.insert(e.parts, p)
	KitCommon.charge(e.budget, 1)
	return p
end

function KitCommon.newModel(parent: Instance?, name: string, kit: string, lod: Lod): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute(KitCommon.KIT_ATTR, kit)
	m:SetAttribute(KitCommon.LOD_ATTR, lod)
	m.Parent = parent
	return m
end

function KitCommon.result(model: Model?, e: Emitter?): KitResult
	if e == nil then
		return { model = model, instances = {}, parts = 0, lod = nil, dropped = 0 }
	end
	return { model = model, instances = e.parts, parts = #e.parts, lod = e.lod, dropped = e.dropped }
end

-- 여러 결과를 하나로 합친다(그리드·스택 호출용).
function KitCommon.merge(into: KitResult, r: KitResult)
	for _, p in r.instances do
		table.insert(into.instances, p)
	end
	into.parts += r.parts
	into.dropped += r.dropped
end

function KitCommon.collect(root: Instance): { BasePart }
	local list = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

-- ── 템플릿 복제 (반복 요소: 창·발코니 유닛) ─────────────────────
-- 원점(CFrame.identity) 기준으로 한 번 만들어 캐시하고, 이후엔 Clone + PivotTo.
local templates: { [string]: Model } = {}

function KitCommon.template(key: string, build: (Model) -> ()): Model
	local cached = templates[key]
	if cached then
		return cached
	end
	local m = Instance.new("Model")
	m.Name = "Tpl"
	build(m)
	m.WorldPivot = CFrame.identity
	templates[key] = m
	return m
end

function KitCommon.templateParts(tpl: Model): number
	local n = tpl:GetAttribute("PartCount")
	if type(n) == "number" then
		return n
	end
	local c = #KitCommon.collect(tpl)
	tpl:SetAttribute("PartCount", c)
	return c
end

-- 템플릿을 cf(미터)에 복제 배치. 예산은 호출자가 fit 으로 먼저 확인한다.
function KitCommon.instantiate(
	tpl: Model,
	parent: Instance,
	cf: CFrame,
	name: string,
	budget: Budget?
): (Model, { BasePart })
	local m = tpl:Clone()
	m.Name = name
	m:PivotTo(KitCommon.toStuds(cf))
	m.Parent = parent
	local parts = KitCommon.collect(m)
	KitCommon.charge(budget, #parts)
	return m, parts
end

function KitCommon.clearTemplates()
	for k, m in templates do
		m:Destroy()
		templates[k] = nil
	end
end

function KitCommon.fmt(n: number): string
	return string.format("%.2f", n)
end

function KitCommon.colorKey(c: Color3): string
	return string.format(
		"%02x%02x%02x",
		math.floor(c.R * 255),
		math.floor(c.G * 255),
		math.floor(c.B * 255)
	)
end

return KitCommon
