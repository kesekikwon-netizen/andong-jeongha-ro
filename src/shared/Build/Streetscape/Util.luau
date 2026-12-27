--!strict
-- Streetscape 공용 유틸: 결정론적 해시/난수, 폴리라인 수학, 파트·전선 팩토리, LOD 표, 파트 예산.
--
-- 좌표계: 원점 = 학교 정문, +X = 동, +Z = 남, 단위 m. 파트 생성은 Geometry.box 만 거친다(상시 지침 6).
-- 모든 파트는 SetAttribute("Role", ...) 를 가진다 → 재질 패스가 Role 로 재질/텍스처를 정한다.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)

local Util = {}

Util.SPM = Config.StudsPerMeter
Util.ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)
Util.CURB_RISE = 0.15 -- 연석 노출 높이(국내 표준 15cm)
Util.WALK_TOP = Util.ROAD_TOP + Util.CURB_RISE -- 보도 윗면
-- 노면 위 얇은 층 높이(RoadNet 차선 윗면 0.202 와 겹치지 않게 층을 나눈다)
Util.Y_WEAR = Util.ROAD_TOP + 0.004 -- 보수 패치·균열·물웅덩이(윗면 ≈0.187~0.19)
Util.Y_PAINT = Util.ROAD_TOP + 0.016 -- 횡단보도·정지선·주차선(윗면 ≈0.206)

-- 클라이언트 LOD/스트리밍 스크립트가 멀리서 숨길 수 있는 태그
Util.TAG_NEAR = "StreetscapeNear" -- 근거리 전용 잔디테일(균열, 전단지, 발판 볼트…)
Util.TAG_MID = "StreetscapeMid" -- 중거리까지 보이는 디테일
Util.TAG_ROOT = "Streetscape"

export type Lod = "near" | "mid" | "far"

export type LodSettings = {
	rank: number, -- near 3 / mid 2 / far 1
	chunk: number, -- 보도·측구·담장 조각 길이(m)
	curbUnit: number, -- 연석 한 개 길이(m). near 1m = 실제 화강석 경계석 단위
	tree: number, -- 가로수 디테일 단계 1~3
	pole: number, -- 전주 디테일 단계 1~3
	props: number, -- 소품 단계 1~3
	wear: number, -- 노면 마모 밀도 배율
	telecom: number, -- 스팬당 통신선 가닥 수 상한
	drops: number, -- 전주당 인입선 수 상한
}

Util.LOD = {
	near = {
		rank = 3,
		chunk = 3,
		curbUnit = 1,
		tree = 3,
		pole = 3,
		props = 3,
		wear = 1,
		telecom = 6,
		drops = 2,
	} :: LodSettings,
	mid = {
		rank = 2,
		chunk = 6,
		curbUnit = 3,
		tree = 2,
		pole = 2,
		props = 2,
		wear = 0.4,
		telecom = 3,
		drops = 1,
	} :: LodSettings,
	far = {
		rank = 1,
		chunk = 12,
		curbUnit = 12,
		tree = 1,
		pole = 1,
		props = 1,
		wear = 0,
		telecom = 1,
		drops = 0,
	} :: LodSettings,
}

export type Ctx = {
	root: Model,
	opts: { [string]: any },
	stats: { [string]: number },
	total: number,
	beams: number,
	budget: number,
	seed: number,
	index: any, -- RoadIndex.Index
	clear: any, -- Clearance
	features: { [string]: boolean },
	-- 모듈 간 공유 산출물(크로스워크 끝점, 보도 구간 등)
	shared: { [string]: any },
}

-- ── 해시 / 난수 ─────────────────────────────────────────
-- 값 목록을 31비트 정수로. 2^53 안에서만 곱해 플랫폼 무관하게 같은 값이 나온다.
function Util.hash(...: any): number
	local h = 5381
	for i = 1, select("#", ...) do
		local s = tostring((select(i, ...)))
		for j = 1, #s do
			h = (h * 33 + string.byte(s, j)) % 2147483647
		end
		h = (h * 33 + 31) % 2147483647
	end
	return h
end

function Util.rng(ctx: Ctx, ...: any): Random
	return Random.new(Util.hash(ctx.seed, ...))
end

-- 0~1 결정론적 값(난수 객체 없이 한 번만 필요할 때)
function Util.chance(ctx: Ctx, ...: any): number
	return (Util.hash(ctx.seed, ...) % 100000) / 100000
end

-- ── 벡터 ───────────────────────────────────────────────
function Util.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- 진행 방향 d 의 오른쪽(+X 동, +Z 남 평면에서 북행이면 동쪽)
function Util.right(d: Vector3): Vector3
	return Vector3.new(-d.Z, 0, d.X)
end

-- Geometry.box rotationY 규약: 로컬 Z 가 d 와 나란한 yaw(도)
function Util.yaw(d: Vector3): number
	return math.deg(math.atan2(d.X, d.Z))
end

-- 위치 p(m), 로컬 Z 를 d 방향으로 두는 프레임
function Util.frame(p: Vector3, d: Vector3): CFrame
	return CFrame.new(p) * CFrame.Angles(0, math.atan2(d.X, d.Z), 0)
end

function Util.frameYaw(p: Vector3, yawDeg: number): CFrame
	return CFrame.new(p) * CFrame.Angles(0, math.rad(yawDeg), 0)
end

-- 세운 원기둥(Roblox 원기둥 축 = 로컬 X)
function Util.upright(p: Vector3): CFrame
	return CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90))
end

-- a→b 를 잇는 막대(로컬 Z 가 a→b). 길이는 호출자가 size.Z 로 준다.
function Util.between(a: Vector3, b: Vector3): CFrame
	local mid = (a + b) / 2
	if (b - a).Magnitude < 1e-4 then
		return CFrame.new(mid)
	end
	return CFrame.lookAt(mid, b)
end

function Util.distToSegment(p: Vector3, a: Vector3, b: Vector3): (number, number)
	local ab = b - a
	local len2 = ab.X * ab.X + ab.Z * ab.Z
	local t = 0
	if len2 > 1e-9 then
		t = math.clamp(((p.X - a.X) * ab.X + (p.Z - a.Z) * ab.Z) / len2, 0, 1)
	end
	local q = a + ab * t
	return math.sqrt((p.X - q.X) ^ 2 + (p.Z - q.Z) ^ 2), t
end

function Util.lerpColor(c: Color3, jitter: number, rng: Random): Color3
	local k = 1 + (rng:NextNumber() * 2 - 1) * jitter
	return Color3.new(
		math.clamp(c.R * k, 0, 1),
		math.clamp(c.G * k, 0, 1),
		math.clamp(c.B * k, 0, 1)
	)
end

-- ── 파트 팩토리 ─────────────────────────────────────────
export type Spec = {
	size: Vector3, -- m
	cf: CFrame, -- 위치 m + 회전
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	collide: boolean?, -- 기본 false (보도·연석·기둥처럼 밟히는 것만 true)
	shadow: boolean?, -- 기본 false
	transparency: number?,
	reflectance: number?,
	name: string?,
	tag: string?, -- Util.TAG_NEAR / TAG_MID
}

-- 예산 안이면 파트를 만들고 Role 을 붙인다. 예산 초과 시 nil.
function Util.part(ctx: Ctx, parent: Instance, role: string, spec: Spec): Part?
	if ctx.total >= ctx.budget then
		ctx.stats.skippedBudget = (ctx.stats.skippedBudget or 0) + 1
		return nil
	end
	local part = Geometry.box({
		name = spec.name or role,
		size = spec.size,
		position = spec.cf.Position,
		color = spec.color,
		parent = parent,
		material = spec.material,
		transparency = spec.transparency,
		canCollide = spec.collide == true,
		castShadow = spec.shadow == true,
		shape = spec.shape,
	})
	part.CFrame = CFrame.new(spec.cf.Position * Util.SPM) * spec.cf.Rotation
	if spec.reflectance then
		part.Reflectance = spec.reflectance
	end
	part:SetAttribute("Role", role)
	if spec.tag then
		CollectionService:AddTag(part, spec.tag)
	end
	ctx.total += 1
	ctx.stats[role] = (ctx.stats[role] or 0) + 1
	return part
end

-- 노면에 붙는 평판(두께 thick, 윗면 y = top)
function Util.flatStrip(
	ctx: Ctx,
	parent: Instance,
	role: string,
	center: Vector3,
	dir: Vector3,
	across: number,
	along: number,
	top: number,
	thick: number,
	color: Color3,
	material: Enum.Material?,
	tag: string?
): Part?
	return Util.part(ctx, parent, role, {
		size = Vector3.new(across, thick, along),
		cf = Util.frame(Vector3.new(center.X, top - thick / 2, center.Z), dir),
		color = color,
		material = material or Enum.Material.SmoothPlastic,
		tag = tag,
	})
end

-- 노면 페인트(도료). wear 0~1 → 퇴색(투명도) + Attribute "Wear"
function Util.paint(
	ctx: Ctx,
	parent: Instance,
	role: string,
	center: Vector3,
	dir: Vector3,
	across: number,
	along: number,
	color: Color3,
	wear: number
): Part?
	local p = Util.part(ctx, parent, role, {
		size = Vector3.new(across, 0.02, along),
		cf = Util.frame(Vector3.new(center.X, Util.Y_PAINT - 0.01, center.Z), dir),
		color = color,
		material = Enum.Material.SmoothPlastic,
		transparency = math.clamp(wear * 0.35, 0, 0.35),
	})
	if p then
		p:SetAttribute("Wear", math.floor(wear * 100) / 100)
	end
	return p
end

-- 처진 전선(현수선 근사): Beam 1개. 파트 예산을 쓰지 않는다.
-- a, b: 끝점(m). sag: 최대 처짐(m). 부착 파트(holderA/B)는 이 모듈이 만든 파트여야 한다.
function Util.wire(
	ctx: Ctx,
	holderA: BasePart,
	a: Vector3,
	holderB: BasePart,
	b: Vector3,
	sag: number,
	widthM: number,
	color: Color3,
	role: string
): Beam
	local spm = Util.SPM
	local function attach(holder: BasePart, p: Vector3): Attachment
		local att = Instance.new("Attachment")
		att.Name = role .. "Att"
		att.Parent = holder
		-- 부착점 X축(Attachment.Axis)을 아래로: 베지어 제어점이 아래로 내려가 처짐이 된다.
		att.WorldCFrame = CFrame.fromMatrix(p * spm, Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
		return att
	end
	local a0 = attach(holderA, a)
	local a1 = attach(holderB, b)
	local beam = Instance.new("Beam")
	beam.Name = role
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	local d = sag * spm / 0.75 -- 3차 베지어 두 제어점이 같은 깊이 d 일 때 최대 처짐 = 0.75d
	beam.CurveSize0 = d
	beam.CurveSize1 = -d
	beam.Width0 = widthM * spm
	beam.Width1 = widthM * spm
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Color = ColorSequence.new(color)
	beam.LightInfluence = 1
	beam.Transparency = NumberSequence.new(0)
	beam:SetAttribute("Role", role)
	beam.Parent = holderA
	ctx.beams += 1
	ctx.stats["beam:" .. role] = (ctx.stats["beam:" .. role] or 0) + 1
	return beam
end

-- 통신선 여유장(감아 둔 고리): 같은 점 근처 두 부착점을 큰 곡률로 이은 Beam 고리.
function Util.coil(
	ctx: Ctx,
	holder: BasePart,
	p: Vector3,
	along: Vector3,
	radius: number,
	color: Color3
)
	local spm = Util.SPM
	local side = Util.right(along)
	local a = p - side * 0.04
	local b = p + side * 0.04
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	a0.WorldCFrame = CFrame.fromMatrix(a * spm, (Vector3.new(0, -1, 0) - side).Unit, along)
	local a1 = Instance.new("Attachment")
	a1.Parent = holder
	a1.WorldCFrame = CFrame.fromMatrix(b * spm, (Vector3.new(0, 1, 0) - side).Unit, along)
	local beam = Instance.new("Beam")
	beam.Name = "CableCoil"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.CurveSize0 = radius * 2.6 * spm
	beam.CurveSize1 = radius * 2.6 * spm
	beam.Width0 = 0.05 * spm
	beam.Width1 = 0.05 * spm
	beam.FaceCamera = true
	beam.Segments = 16
	beam.Color = ColorSequence.new(color)
	beam:SetAttribute("Role", "CableCoil")
	beam.Parent = holder
	ctx.beams += 1
	ctx.stats["beam:CableCoil"] = (ctx.stats["beam:CableCoil"] or 0) + 1
end

-- 3차 베지어 위 점(전선 위 접속함 위치 계산용). Util.wire 와 같은 제어점 규칙.
function Util.wirePoint(a: Vector3, b: Vector3, sag: number, t: number): Vector3
	local d = sag / 0.75
	local p1 = a + Vector3.new(0, -d, 0)
	local p2 = b + Vector3.new(0, -d, 0)
	local u = 1 - t
	return a * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + b * (t * t * t)
end

-- SurfaceGui 텍스트(간판·노면 문구). face 기본 Front.
function Util.label(
	part: BasePart,
	text: string,
	textColor: Color3,
	face: Enum.NormalId?,
	canvas: Vector2?,
	bg: Color3?
)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face or Enum.NormalId.Front
	gui.CanvasSize = canvas or Vector2.new(300, 100)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.LightInfluence = 1
	gui.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = if bg then 0 else 1
	if bg then
		t.BackgroundColor3 = bg
	end
	t.BorderSizePixel = 0
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = textColor
	Util.applyKoreanFont(t)
	t.Parent = gui
end

-- ── 한글 글꼴(통합자가 이 3줄만 바꾸면 Streetscape 전체 문구가 바뀐다) ──
Util.KOREAN_FONT_FAMILY = "rbxasset://fonts/families/NotoSansKR.json" -- Ui/Theme.FONT 와 같은 패밀리
Util.KOREAN_FONT_WEIGHT = "Bold" -- Enum.FontWeight 항목 이름
Util.KOREAN_FONT_FALLBACK = "SourceSansBold" -- Font.new 실패 시 Enum.Font 항목 이름

function Util.applyKoreanFont(t: TextLabel)
	local ok = pcall(function()
		t.FontFace =
			Font.new(Util.KOREAN_FONT_FAMILY, (Enum.FontWeight :: any)[Util.KOREAN_FONT_WEIGHT])
	end)
	if not ok then
		pcall(function()
			t.Font = (Enum.Font :: any)[Util.KOREAN_FONT_FALLBACK]
		end)
	end
end

-- 배치 생략 사유 집계(Stage-0 자체 점검). stats["skip:<사유>"]
function Util.skip(ctx: Ctx, reason: string)
	local k = "skip:" .. reason
	ctx.stats[k] = (ctx.stats[k] or 0) + 1
end

-- 교차로 모서리 반경(m): 연석·보도·도색은 상대 도로 반폭 + 이 값만큼 물러선다
Util.CORNER_R = 1.5

function Util.model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

return Util
