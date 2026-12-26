--!strict
-- DetailProps 공용 헬퍼(내부용). KitCommon 위에 얇게 얹는다.
-- 규약: 미터 단위, 벽 프레임 cf.LookVector = 벽 바깥 법선(로컬 -Z), 로컬 +X = 벽을 따라가는 방향.
-- 모든 파트: Geometry.box 경유(Anchored, Smooth 면), CanCollide=false, CanTouch=false, Role 어트리뷰트.
-- 벽 부착 파트는 벽면에서 GAP(0.015m = 0.054 stud) 이상 띄워 동일 평면 Z-파이팅을 막는다.

local KitCommon = require(script.Parent.Parent.Kits.KitCommon)

local Shared = {}
Shared.KitCommon = KitCommon
Shared.KIT = "DetailProps"
Shared.GAP = 0.015

Shared.COLORS = {
	granite = Color3.fromRGB(92, 88, 84),
	graniteLight = Color3.fromRGB(170, 162, 152),
	graniteDark = Color3.fromRGB(58, 56, 54),
	stainless = Color3.fromRGB(196, 198, 200),
	aluminum = Color3.fromRGB(176, 180, 184),
	darkAlu = Color3.fromRGB(70, 72, 76),
	gasYellow = Color3.fromRGB(222, 182, 38),
	meterSilver = Color3.fromRGB(178, 182, 186),
	pvcGrey = Color3.fromRGB(148, 150, 150),
	acWhite = Color3.fromRGB(226, 226, 220),
	acGrille = Color3.fromRGB(52, 54, 56),
	steel = Color3.fromRGB(84, 86, 88),
	rust = Color3.fromRGB(118, 78, 56),
	insulation = Color3.fromRGB(214, 214, 206),
	styrofoam = Color3.fromRGB(240, 240, 236),
	leaf = Color3.fromRGB(64, 104, 52),
	leafDark = Color3.fromRGB(44, 82, 40),
	potTerracotta = Color3.fromRGB(150, 86, 60),
	potGrey = Color3.fromRGB(110, 112, 110),
	concrete = Color3.fromRGB(196, 192, 184),
	shadow = Color3.fromRGB(46, 46, 48),
}

-- 로드뷰 B47/B48/B56 차양 색: 분홍·초록·남색·크림·버건디
Shared.AWNING_COLORS = {
	Color3.fromRGB(222, 132, 156),
	Color3.fromRGB(44, 120, 78),
	Color3.fromRGB(36, 50, 96),
	Color3.fromRGB(234, 224, 198),
	Color3.fromRGB(122, 34, 48),
}

export type Ctx = {
	model: Model,
	e: KitCommon.Emitter,
	rng: Random,
	wx: number,
	lod: KitCommon.Lod,
}

function Shared.begin(
	parent: Instance,
	name: string,
	style: any,
	seed: any,
	lod: any,
	budget: KitCommon.Budget?
): Ctx
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local wx = KitCommon.pickWeathering(style, rng)
	local model = KitCommon.newModel(parent, name, Shared.KIT, l)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)
	return { model = model, e = KitCommon.emitter(model, l, budget), rng = rng, wx = wx, lod = l }
end

-- 그룹 예산: n 개가 모두 들어갈 때만 true (반쪽짜리 소품 방지). 못 들어가면 dropped 에 n 을 더한다.
function Shared.room(c: Ctx, n: number): boolean
	if KitCommon.remaining(c.e.budget) >= n then
		return true
	end
	c.e.dropped += n
	return false
end

function Shared.w(c: Ctx, col: Color3, k: number?): Color3
	return KitCommon.weather(col, c.wx * (k or 1))
end

function Shared.box(
	c: Ctx,
	name: string,
	role: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	extra: any?
): Part?
	local x = extra or {}
	return KitCommon.add(c.e, {
		name = name,
		size = size,
		cf = cf,
		color = color,
		role = role,
		material = material or Enum.Material.SmoothPlastic,
		transparency = x.transparency,
		reflectance = x.reflectance,
		castShadow = x.castShadow,
		shape = x.shape,
		weathering = c.wx,
	})
end

-- 세로 원통(축 = 로컬 Y). cf 는 원통 중심.
function Shared.vcyl(
	c: Ctx,
	name: string,
	role: string,
	cf: CFrame,
	len: number,
	d: number,
	color: Color3,
	material: Enum.Material?
): Part?
	return Shared.box(
		c,
		name,
		role,
		Vector3.new(len, d, d),
		cf * KitCommon.UPRIGHT,
		color,
		material,
		{ shape = Enum.PartType.Cylinder }
	)
end

-- 가로 원통(축 = 로컬 X, 벽을 따라).
function Shared.xcyl(
	c: Ctx,
	name: string,
	role: string,
	cf: CFrame,
	len: number,
	d: number,
	color: Color3,
	material: Enum.Material?
): Part?
	return Shared.box(
		c,
		name,
		role,
		Vector3.new(len, d, d),
		cf,
		color,
		material,
		{ shape = Enum.PartType.Cylinder }
	)
end

-- 벽 법선 방향 원통(축 = 로컬 Z).
function Shared.zcyl(
	c: Ctx,
	name: string,
	role: string,
	cf: CFrame,
	len: number,
	d: number,
	color: Color3,
	material: Enum.Material?
): Part?
	return Shared.box(
		c,
		name,
		role,
		Vector3.new(len, d, d),
		cf * CFrame.Angles(0, math.rad(90), 0),
		color,
		material,
		{ shape = Enum.PartType.Cylinder }
	)
end

-- p0→p1 (프레임 cf 기준 로컬 미터) 을 잇는 빔. 크기 X=w(수평 직교), Y=t, Z=길이. 수직 빔에는 쓰지 않는다.
function Shared.beam(
	c: Ctx,
	name: string,
	role: string,
	cf: CFrame,
	p0: Vector3,
	p1: Vector3,
	w: number,
	t: number,
	color: Color3,
	material: Enum.Material?,
	extra: any?
): Part?
	local mid = (p0 + p1) / 2
	local len = (p1 - p0).Magnitude
	return Shared.box(
		c,
		name,
		role,
		Vector3.new(w, t, len),
		cf * CFrame.lookAt(mid, p1),
		color,
		material,
		extra
	)
end

-- 벽에서 depth 만큼 나온 파트의 중심 z (GAP 포함). 바깥 = -Z.
function Shared.out(depth: number, extraGap: number?): number
	return -(Shared.GAP + (extraGap or 0) + depth / 2)
end

return Shared
