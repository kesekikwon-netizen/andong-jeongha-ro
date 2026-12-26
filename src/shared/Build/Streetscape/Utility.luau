--!strict
-- 배전주(콘크리트 전주) + 완철/애자 + 주상변압기 + 보안등 + 가공선(Beam 현수선) + 통신선 다발/여유장 + 인입선.
-- 대로에는 독립 강관 가로등을 추가로 세운다.
--
-- 경간: 대로 38m, 2차로 35m, 골목 28~30m(±15% 지터). 도로마다 한쪽(해시)에 세우고 막히면 반대편/±3m.
-- 전선은 Beam(파트 아님) → 파트 예산을 거의 쓰지 않으면서 실사 같은 처짐과 엉킴을 낸다.
-- 국내 배전선 구성: 상부 완철 특고압 3선(22.9kV) + 하부 완철 저압 2선 + 5~6m 높이 통신선 다발(케이블TV·통신 3~6가닥).

local Geometry = require(script.Parent.Parent.Geometry)
local Util = require(script.Parent.Util)
local Classes = require(script.Parent.Classes)
local RoadIndex = require(script.Parent.RoadIndex)
local Clearance = require(script.Parent.Clearance)

local C = Classes.COLORS
local Utility = {}

local STEEL = Color3.fromRGB(112, 116, 120)
local WIRE = Color3.fromRGB(42, 44, 48)
local INSUL = Color3.fromRGB(214, 214, 206)
local LAMP_HEAD = Color3.fromRGB(70, 74, 80)
local LAMP_LENS = Color3.fromRGB(255, 246, 214)
local LAMP_LIGHT = Color3.fromRGB(255, 232, 196)
local FLYERS = {
	Color3.fromRGB(240, 236, 220),
	Color3.fromRGB(250, 214, 60),
	Color3.fromRGB(230, 90, 70),
	Color3.fromRGB(120, 180, 230),
	Color3.fromRGB(245, 245, 245),
}

export type Pole = {
	id: number,
	roadId: number,
	s: number,
	pos: Vector3,
	dir: Vector3,
	H: number,
	holder: BasePart,
	power: { Vector3 },
	lv: { Vector3 },
	tel: { Vector3 },
	lod: string,
}

-- 콘크리트 전주 1기. toRoad: 전주에서 차도 쪽 단위벡터. 반환 Pole(실패 시 nil)
local function buildPole(
	ctx: Util.Ctx,
	parent: Instance,
	p: Vector3,
	dir: Vector3,
	toRoad: Vector3,
	H: number,
	L: Util.LodSettings,
	rng: Random,
	lamp: boolean,
	label: string
): Pole?
	local d = L.pole
	local near = Util.TAG_NEAR
	local body: Part?
	if d >= 2 then
		body = Util.part(ctx, parent, "UtilityPole", {
			size = Vector3.new(H * 0.5, 0.42, 0.42),
			cf = Util.upright(p + Vector3.new(0, H * 0.25, 0)),
			color = C.concretePole,
			material = Enum.Material.Concrete,
			shape = Enum.PartType.Cylinder,
			collide = true,
			shadow = true,
		})
		Util.part(ctx, parent, "UtilityPole", {
			size = Vector3.new(H * 0.5, 0.33, 0.33),
			cf = Util.upright(p + Vector3.new(0, H * 0.75, 0)),
			color = Util.lerpColor(C.concretePole, 0.03, rng),
			material = Enum.Material.Concrete,
			shape = Enum.PartType.Cylinder,
			collide = true,
			shadow = true,
		})
	else
		body = Util.part(ctx, parent, "UtilityPole", {
			size = Vector3.new(H, 0.37, 0.37),
			cf = Util.upright(p + Vector3.new(0, H / 2, 0)),
			color = C.concretePole,
			material = Enum.Material.Concrete,
			shape = Enum.PartType.Cylinder,
			collide = true,
			shadow = true,
		})
	end
	if not body then
		return nil
	end
	-- 하단 황·흑 안전표지
	if d >= 3 then
		for k = 1, 4 do
			Util.part(ctx, parent, if k % 2 == 1 then "PoleSafetyYellow" else "PoleSafetyBlack", {
				size = Vector3.new(0.42, 0.445, 0.445),
				cf = Util.upright(p + Vector3.new(0, 0.5 + (k - 0.5) * 0.42, 0)),
				color = if k % 2 == 1
					then Color3.fromRGB(240, 196, 30)
					else Color3.fromRGB(30, 30, 30),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Cylinder,
			})
		end
	elseif d == 2 then
		Util.part(ctx, parent, "PoleSafetyWrap", {
			size = Vector3.new(1.7, 0.445, 0.445),
			cf = Util.upright(p + Vector3.new(0, 1.35, 0)),
			color = Color3.fromRGB(220, 182, 40),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
		})
	end
	local F = Util.frame(p, dir) -- 로컬 Z = 도로방향, 로컬 X = 도로를 가로지름
	local across = Util.right(dir)
	-- 상부 완철 + 애자 3
	local topY = H - 0.35
	Util.part(ctx, parent, "Crossarm", {
		size = Vector3.new(2.4, 0.1, 0.1),
		cf = F * CFrame.new(0, topY, 0),
		color = STEEL,
		material = Enum.Material.Metal,
	})
	local power: { Vector3 } = {}
	for _, x in { -1.05, 0, 1.05 } do
		local ip = (F * CFrame.new(x, topY + 0.18, 0)).Position
		table.insert(power, ip + Vector3.new(0, 0.12, 0))
		if d >= 3 then
			Util.part(ctx, parent, "Insulator", {
				size = Vector3.new(0.26, 0.14, 0.14),
				cf = Util.upright(ip),
				color = INSUL,
				material = Enum.Material.Glass,
				shape = Enum.PartType.Cylinder,
				tag = near,
			})
		end
	end
	-- 하부 완철(저압)
	local lv: { Vector3 } = {}
	local lvY = H - 1.4
	if d >= 2 then
		Util.part(ctx, parent, "Crossarm", {
			size = Vector3.new(1.6, 0.09, 0.09),
			cf = F * CFrame.new(0, lvY, 0),
			color = STEEL,
			material = Enum.Material.Metal,
		})
	end
	for _, x in { -0.65, 0.65 } do
		table.insert(lv, (F * CFrame.new(x, lvY + 0.08, 0)).Position)
	end
	-- 주상변압기(33%): 차도 반대쪽에 1~3대
	if rng:NextNumber() < 0.33 then
		local n = if rng:NextNumber() < 0.7 then 1 else (if rng:NextNumber() < 0.6 then 2 else 3)
		local back = -toRoad
		for k = 1, n do
			local off = (k - (n + 1) / 2) * 0.62
			local tp = p + back * 0.48 + dir * off + Vector3.new(0, H - 3.0, 0)
			Util.part(ctx, parent, "PoleTransformer", {
				size = Vector3.new(1.05, 0.56, 0.56),
				cf = Util.upright(tp),
				color = Color3.fromRGB(150, 154, 156),
				material = Enum.Material.Metal,
				shape = Enum.PartType.Cylinder,
				shadow = true,
			})
			if d >= 3 then
				Util.part(ctx, parent, "TransformerBushing", {
					size = Vector3.new(0.22, 0.09, 0.09),
					cf = Util.upright(tp + Vector3.new(0, 0.62, 0)),
					color = INSUL,
					material = Enum.Material.Glass,
					shape = Enum.PartType.Cylinder,
					tag = near,
				})
			end
		end
		if d >= 2 then
			Util.part(ctx, parent, "TransformerBracket", {
				size = Vector3.new(0.08, 0.12, math.max(0.7, n * 0.62)),
				cf = Util.frame(p + back * 0.25 + Vector3.new(0, H - 3.55, 0), dir),
				color = STEEL,
				material = Enum.Material.Metal,
			})
		end
	end
	-- 보안등(차도 쪽)
	if lamp then
		local ly = math.min(H - 3.2, 7.2)
		local yaw = Util.yaw(toRoad)
		Util.part(ctx, parent, "PoleLampArm", {
			size = Vector3.new(0.07, 0.07, 1.5),
			cf = Util.frameYaw(p + toRoad * 0.85 + Vector3.new(0, ly, 0), yaw)
				* CFrame.Angles(math.rad(-8), 0, 0),
			color = STEEL,
			material = Enum.Material.Metal,
		})
		local tip = p + toRoad * 1.6 + Vector3.new(0, ly + 0.1, 0)
		if d >= 2 then
			Util.part(ctx, parent, "PoleLampHead", {
				size = Vector3.new(0.3, 0.11, 0.6),
				cf = Util.frameYaw(tip, yaw),
				color = LAMP_HEAD,
				material = Enum.Material.SmoothPlastic,
			})
		end
		local lens = Util.part(ctx, parent, "PoleLampLens", {
			name = "PoleLampLens",
			size = Vector3.new(0.22, 0.04, 0.46),
			cf = Util.frameYaw(tip - Vector3.new(0, 0.07, 0), yaw),
			color = LAMP_LENS,
			material = Enum.Material.Neon,
		})
		if lens then
			Geometry.nightLight(lens, Enum.NormalId.Bottom, 115, 15, 2.0, LAMP_LIGHT)
		end
	end
	-- 통신선 고정점(차도 쪽으로 약간)
	local tel: { Vector3 } = {}
	local telY = 5.0 + rng:NextNumber() * 0.5
	for k = 1, 6 do
		local jitter = across * ((rng:NextNumber() - 0.5) * 0.35)
		table.insert(tel, p + toRoad * 0.25 + jitter + Vector3.new(0, telY - k * 0.09, 0))
	end
	if d >= 2 then
		Util.part(ctx, parent, "CableClamp", {
			size = Vector3.new(0.5, 0.5, 0.12),
			cf = Util.frame(p + toRoad * 0.2 + Vector3.new(0, telY - 0.25, 0), toRoad),
			color = Color3.fromRGB(40, 40, 42),
			material = Enum.Material.Plastic,
		})
	end
	-- 근거리 잔디테일: 번호표, 발판 볼트, 전단지, 단자함
	if d >= 3 then
		local plate = Util.part(ctx, parent, "PoleNumberPlate", {
			size = Vector3.new(0.26, 0.36, 0.01),
			cf = Util.frame(p + toRoad * 0.215 + Vector3.new(0, 2.6, 0), toRoad),
			color = Color3.fromRGB(236, 236, 232),
			material = Enum.Material.Metal,
			tag = near,
		})
		if plate then
			Util.label(
				plate,
				label,
				Color3.fromRGB(20, 40, 120),
				Enum.NormalId.Back,
				Vector2.new(80, 110)
			)
		end
		for k = 1, 6 do
			local a = if k % 2 == 0 then 1 else -1
			local bp = p + across * (a * 0.2) + Vector3.new(0, 2.9 + k * 0.42, 0)
			Util.part(ctx, parent, "PoleStepBolt", {
				size = Vector3.new(0.22, 0.03, 0.03),
				cf = Util.frame(bp, dir) * CFrame.new(a * 0.05, 0, 0),
				color = Color3.fromRGB(80, 78, 74),
				material = Enum.Material.Metal,
				tag = near,
			})
		end
		if rng:NextNumber() < 0.55 then
			for k = 1, rng:NextInteger(1, 3) do
				local a = rng:NextNumber() * math.pi * 2
				local face = Vector3.new(math.cos(a), 0, math.sin(a))
				Util.part(ctx, parent, "PoleFlyer", {
					size = Vector3.new(
						0.21 + rng:NextNumber() * 0.1,
						0.28 + rng:NextNumber() * 0.12,
						0.004
					),
					cf = Util.frame(
						p
							+ face * 0.215
							+ Vector3.new(0, 1.3 + k * 0.32 + rng:NextNumber() * 0.2, 0),
						face
					),
					color = FLYERS[rng:NextInteger(1, #FLYERS)],
					material = Enum.Material.Fabric,
					tag = near,
				})
			end
		end
		if rng:NextNumber() < 0.25 then
			Util.part(ctx, parent, "PoleTerminalBox", {
				size = Vector3.new(0.34, 0.5, 0.18),
				cf = Util.frame(p - toRoad * 0.3 + Vector3.new(0, 3.6, 0), -toRoad),
				color = Color3.fromRGB(178, 180, 176),
				material = Enum.Material.Metal,
				tag = near,
			})
		end
	end
	return {
		id = 0,
		roadId = 0,
		s = 0,
		pos = p,
		dir = dir,
		H = H,
		holder = body :: BasePart,
		power = power,
		lv = lv,
		tel = tel,
		lod = "near",
	}
end

local function losClear(ctx: Util.Ctx, a: Vector3, b: Vector3): boolean
	local d = b - a
	local dist = d.Magnitude
	if dist < 2.0 then
		return true
	end
	local u = d.Unit
	local hit = Clearance.cast(ctx.clear, a + u * 0.85, u, dist - 1.7)
	return hit == nil
end

local function span(ctx: Util.Ctx, A: Pole, B: Pole, rng: Random)
	local L = Util.LOD[if Util.LOD[A.lod].rank >= Util.LOD[B.lod].rank then A.lod else B.lod]
	local dist = (B.pos - A.pos).Magnitude
	-- 완철 좌우가 서로 엇갈리지 않게: A 의 x 순서를 B 로 맞춘다(방향이 반대면 뒤집기)
	local flip = A.dir:Dot(B.dir) < 0
	local function pick(list: { Vector3 }, k: number): Vector3
		return if flip then list[#list + 1 - k] else list[k]
	end
	for k = 1, #A.power do
		Util.wire(
			ctx,
			A.holder,
			A.power[k],
			B.holder,
			pick(B.power, k),
			dist * 0.011 + rng:NextNumber() * 0.08,
			0.024,
			WIRE,
			"PowerLine"
		)
	end
	if L.rank >= 2 then
		for k = 1, #A.lv do
			Util.wire(
				ctx,
				A.holder,
				A.lv[k],
				B.holder,
				pick(B.lv, k),
				dist * 0.016 + rng:NextNumber() * 0.15,
				0.022,
				WIRE,
				"LowVoltageLine"
			)
		end
	end
	-- 통신선 다발: 가닥마다 처짐·굵기·끝점이 달라 엉켜 보인다 (슬림 1.6~2.8cm)
	local n = math.min(L.telecom, 2 + rng:NextInteger(0, 4))
	for k = 1, n do
		local sag = 0.5 + dist * 0.012 + rng:NextNumber() * 0.9
		local w = 0.016 + rng:NextNumber() * 0.012
		local col = if rng:NextNumber() < 0.75 then WIRE else Color3.fromRGB(68, 70, 74)
		local a = A.tel[rng:NextInteger(1, #A.tel)]
		local b = B.tel[rng:NextInteger(1, #B.tel)]
		Util.wire(ctx, A.holder, a, B.holder, b, sag, w, col, "TelecomCable")
		-- 근거리: 접속함(흑색 원통)과 여유장 고리
		if L.rank >= 3 and k == 1 and rng:NextNumber() < 0.35 then
			local t = 0.12 + rng:NextNumber() * 0.15
			local cp = Util.wirePoint(a, b, sag, t)
			Util.part(ctx, ctx.shared.utilityModel, "CableClosure", {
				size = Vector3.new(0.55, 0.16, 0.16),
				cf = CFrame.new(cp)
					* Util.between(a, b).Rotation
					* CFrame.Angles(0, math.rad(90), 0),
				color = Color3.fromRGB(26, 26, 28),
				material = Enum.Material.Plastic,
				tag = Util.TAG_NEAR,
			})
		end
	end
	if L.rank >= 3 and rng:NextNumber() < 0.3 then
		Util.coil(
			ctx,
			A.holder,
			A.tel[1] + (B.pos - A.pos).Unit * 0.5 - Vector3.new(0, 0.3, 0),
			(B.pos - A.pos).Unit,
			0.35,
			WIRE
		)
	end
end

-- 인입선: 전주에서 좌우(또는 길 건너) 건물 벽까지
local function drops(ctx: Util.Ctx, P: Pole, rng: Random, L: Util.LodSettings)
	if L.drops <= 0 then
		return
	end
	local across = Util.right(P.dir)
	local made = 0
	local tries = {
		across,
		-across,
		(across + P.dir * 0.55).Unit,
		(across - P.dir * 0.55).Unit,
		(-across + P.dir * 0.55).Unit,
		(-across - P.dir * 0.55).Unit,
	}
	for _, dir in tries do
		if made >= L.drops then
			break
		end
		local from = P.lv[1] - Vector3.new(0, 0.35 + rng:NextNumber() * 0.55, 0)
		local rayStart = from + dir * 0.45
		local dist, hitPos = Clearance.cast(ctx.clear, rayStart, dir, 17)
		if
			dist
			and hitPos
			and dist > 0.8
			and not RoadIndex.isInsideSite(hitPos.X, hitPos.Z, -0.8)
		then
			local totalDist = dist + 0.45
			local hookPos = hitPos - dir * 0.06 - Vector3.new(0, 0.25 + rng:NextNumber() * 1.1, 0)
			local hook = Util.part(ctx, ctx.shared.utilityModel, "WireHook", {
				size = Vector3.new(0.12, 0.12, 0.12),
				cf = CFrame.new(hookPos),
				color = Color3.fromRGB(60, 60, 60),
				material = Enum.Material.Metal,
			})
			if hook then
				Util.wire(
					ctx,
					P.holder,
					from,
					hook,
					hookPos,
					0.22 + totalDist * 0.022,
					0.018,
					WIRE,
					"ServiceDrop"
				)
				-- 통신 인입선 1가닥 추가(근거리 상가/주택)
				if L.rank >= 3 and #P.tel > 0 then
					local tFrom = P.tel[rng:NextInteger(1, #P.tel)]
					Util.wire(
						ctx,
						P.holder,
						tFrom,
						hook,
						hookPos - Vector3.new(0, 0.14, 0),
						0.30 + totalDist * 0.026,
						0.015,
						Color3.fromRGB(54, 56, 60),
						"ServiceDrop"
					)
				end
				made += 1
			end
		end
	end
end

-- 대로 강관 가로등
local function steelLamp(
	ctx: Util.Ctx,
	parent: Instance,
	p: Vector3,
	toRoad: Vector3,
	L: Util.LodSettings
)
	local H = 10
	local yaw = Util.yaw(toRoad)
	if L.rank >= 2 then
		Util.part(ctx, parent, "LampBase", {
			size = Vector3.new(0.9, 0.42, 0.42),
			cf = Util.upright(p + Vector3.new(0, 0.45, 0)),
			color = Color3.fromRGB(70, 74, 78),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			collide = true,
		})
	end
	Util.part(ctx, parent, "LampPole", {
		size = Vector3.new(H, 0.2, 0.2),
		cf = Util.upright(p + Vector3.new(0, H / 2, 0)),
		color = Color3.fromRGB(128, 132, 136),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		collide = true,
		shadow = true,
	})
	Util.part(ctx, parent, "LampArm", {
		size = Vector3.new(0.12, 0.12, 2.4),
		cf = Util.frameYaw(p + toRoad * 1.15 + Vector3.new(0, H - 0.1, 0), yaw)
			* CFrame.Angles(math.rad(-6), 0, 0),
		color = Color3.fromRGB(128, 132, 136),
		material = Enum.Material.Metal,
	})
	local tip = p + toRoad * 2.4 + Vector3.new(0, H + 0.05, 0)
	Util.part(ctx, parent, "LampHead", {
		size = Vector3.new(0.4, 0.16, 0.85),
		cf = Util.frameYaw(tip, yaw),
		color = LAMP_HEAD,
		material = Enum.Material.SmoothPlastic,
	})
	local lens = Util.part(ctx, parent, "LampLens", {
		name = "LampLens",
		size = Vector3.new(0.3, 0.04, 0.7),
		cf = Util.frameYaw(tip - Vector3.new(0, 0.1, 0), yaw),
		color = LAMP_LENS,
		material = Enum.Material.Neon,
	})
	if lens then
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 120, 22, 2.4, LAMP_LIGHT)
	end
end

function Utility.build(ctx: Util.Ctx): number
	local before = ctx.total
	local model = ctx.shared.utilityModel :: Model
	local poles: { Pole } = {}
	local byRoad: { [number]: { Pole } } = {}
	local lampsOnPoles = ctx.opts.lampsOnPoles ~= false
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate and r.length >= 6 then
			local L = Util.LOD[r.lod]
			local rng = Util.rng(ctx, "poles", r.id)
			local pref = if Util.chance(ctx, "poleside", r.id) < 0.5 then -1 else 1
			local list: { Pole } = {}
			local s0 = if r.ends[1].junction then r.ends[1].otherHalf + 1.5 else 2
			local s1 = r.length - (if r.ends[2].junction then r.ends[2].otherHalf + 1.5 else 2)
			local s = s0 + rng:NextNumber() * 6
			while s <= s1 do
				local placed = false
				for _, shift in { 0, 3, -3, 6 } do
					if placed then
						break
					end
					local ss = s + shift
					if ss >= s0 and ss <= s1 then
						local nearCross = false
						for _, x in ctx.shared.crossings do
							if x.roadId == r.id and math.abs(x.s - ss) < x.depth / 2 + 1.5 then
								nearCross = true
							end
						end
						if not nearCross then
							local p, dir = RoadIndex.sample(r, ss)
							for _, side in { pref, -pref } do
								local rv = Util.right(dir) * side
								local off = if r.class.sidewalk > 0
									then r.half + 0.5
									else r.half + r.class.gutter + 0.28
								local c = p + rv * off
								if
									not RoadIndex.isInsideSite(c.X, c.Z)
									and not RoadIndex.onOtherRoad(ctx.index, r, c, 0.2)
									and Clearance.claim(ctx.clear, c, 0.4, r.class.poleHeight - 1)
								then
									local label = string.format(
										"%s %d",
										if r.name ~= "" then r.name else "골목",
										#list + 1
									)
									local P = buildPole(
										ctx,
										model,
										c,
										dir,
										-rv,
										r.class.poleHeight,
										L,
										rng,
										lampsOnPoles,
										label
									)
									if P then
										P.id = #poles + 1
										P.roadId = r.id
										P.s = ss
										P.lod = r.lod
										table.insert(poles, P)
										table.insert(list, P)
										ctx.stats.poles = (ctx.stats.poles or 0) + 1
									end
									placed = true
									break
								end
							end
						end
					end
				end
				s += r.class.poleSpacing * (0.85 + rng:NextNumber() * 0.3)
			end
			byRoad[r.id] = list
			-- 대로 강관 가로등(양측 엇갈림)
			if r.class.steelLamps > 0 then
				local k = 0
				local t = s0 + 6
				while t <= s1 - 2 do
					local side = if k % 2 == 0 then 1 else -1
					local p, dir = RoadIndex.sample(r, t)
					local rv = Util.right(dir) * side
					local c = p + rv * (r.half + 0.55)
					if
						not RoadIndex.isInsideSite(c.X, c.Z)
						and Clearance.claim(ctx.clear, c, 0.35, 9)
					then
						steelLamp(ctx, model, Vector3.new(c.X, Util.WALK_TOP, c.Z), -rv, L)
						ctx.stats.steelLamps = (ctx.stats.steelLamps or 0) + 1
					end
					k += 1
					t += r.class.steelLamps / 2
				end
			end
		end
	end
	-- 학교 둘레 기존 Roadside 전주(pole-e01..e04, pole-s01..s02 등)를 발견해
	-- Streetscape 배전선·통신선 다발·여유장 고리·상가 인입선으로 연결한다.
	local folder = ctx.root.Parent
	if folder then
		local spm = Util.SPM
		local existingByRoad: { [number]: { Pole } } = {}
		for _, d in folder:GetDescendants() do
			if
				d:IsA("BasePart")
				and d.Name == "PoleBody"
				and d:GetAttribute("RoadsideUtilityPole") == true
			then
				local px, pz = d.Position.X / spm, d.Position.Z / spm
				if RoadIndex.isInsideSite(px, pz) then
					continue
				end
				local pos = Vector3.new(px, 0, pz)
				local H = tonumber(d:GetAttribute("PoleHeight")) or 9.5
				-- 가장 가까운 도로(SchoolEast / SchoolSouth 등) 찾기
				local bestR: RoadIndex.Road? = nil
				local bestDist, bestS = math.huge, 0
				for _, r in ctx.index.roads :: { RoadIndex.Road } do
					local dd, ss = RoadIndex.project(r, pos)
					if dd < bestDist then
						bestDist = dd
						bestS = ss
						bestR = r
					end
				end
				if bestR and bestDist <= bestR.half + bestR.walk + 5.0 then
					local _, dir = RoadIndex.sample(bestR, bestS)
					local F = Util.frame(pos, dir)
					local across = Util.right(dir)
					local topY = H - 0.55
					local lvY = H - 1.55
					local power: { Vector3 } = {}
					for _, x in { -0.95, 0, 0.95 } do
						table.insert(power, (F * CFrame.new(x, topY + 0.27, 0)).Position)
					end
					local lv: { Vector3 } = {}
					for _, x in { -0.60, 0.60 } do
						table.insert(lv, (F * CFrame.new(x, lvY + 0.23, 0)).Position)
					end
					local tel: { Vector3 } = {}
					local rngT = Util.rng(ctx, "rspole", math.floor(px * 10), math.floor(pz * 10))
					local telY = 5.15 + rngT:NextNumber() * 0.35
					for k = 1, 6 do
						local jitter = across * ((rngT:NextNumber() - 0.5) * 0.28)
						table.insert(tel, pos + jitter + Vector3.new(0, telY - k * 0.09, 0))
					end
					-- Streetscape.clear() 시 Beam/Attachment 누수를 막기 위해 utilityModel 내부에 비가시 앵커를 둔다
					local anchor = Geometry.box({
						name = "RoadsidePoleAnchor",
						size = Vector3.new(0.1, 0.1, 0.1),
						position = pos + Vector3.new(0, H * 0.5, 0),
						color = Color3.new(1, 1, 1),
						parent = model,
						transparency = 1,
						canCollide = false,
						castShadow = false,
					})
					anchor:SetAttribute("Role", "UtilityAnchor")
					local P: Pole = {
						id = #poles + 1,
						roadId = bestR.id,
						s = bestS,
						pos = pos,
						dir = dir,
						H = H,
						holder = anchor,
						power = power,
						lv = lv,
						tel = tel,
						lod = "near",
					}
					table.insert(poles, P)
					local rlist = existingByRoad[bestR.id]
					if not rlist then
						rlist = {}
						existingByRoad[bestR.id] = rlist
					end
					table.insert(rlist, P)
					ctx.stats.roadsidePolesWired = (ctx.stats.roadsidePolesWired or 0) + 1
				end
			end
		end
		for rid, rlist in existingByRoad do
			local target = byRoad[rid]
			if not target then
				target = {}
				byRoad[rid] = target
			end
			for _, P in rlist do
				table.insert(target, P)
			end
			table.sort(target, function(u, v)
				return u.s < v.s
			end)
		end
	end
	-- 같은 도로 연속 전주 연결
	local linked: { [string]: boolean } = {}
	local function link(A: Pole, B: Pole)
		local k = if A.id < B.id then A.id .. "-" .. B.id else B.id .. "-" .. A.id
		if linked[k] then
			return
		end
		local dist = (B.pos - A.pos).Magnitude
		if dist < 3 or dist > 58 then
			return
		end
		-- note_street_sites / note_wires_park: 가공선 스팬이 단지나 공원·놀이터 위를 가로지르지 않게 3점 검사
		for _, t in { 0.25, 0.5, 0.75 } do
			local sx = A.pos.X + (B.pos.X - A.pos.X) * t
			local sz = A.pos.Z + (B.pos.Z - A.pos.Z) * t
			if RoadIndex.isInsideSite(sx, sz) then
				return
			end
		end
		if not losClear(ctx, A.power[2], B.power[2]) then
			return
		end
		linked[k] = true
		span(ctx, A, B, Util.rng(ctx, "span", k))
	end
	for _, list in byRoad do
		for i = 1, #list - 1 do
			link(list[i], list[i + 1])
		end
	end
	-- 교차로 건너 연결: 도로 끝 전주 ↔ 만나는 도로의 가장 가까운 전주 (48m 이내)
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		local list = byRoad[r.id]
		if list and #list > 0 then
			for e = 1, 2 do
				local E = r.ends[e]
				if E.junction then
					local P = if e == 1 then list[1] else list[#list]
					local best: Pole? = nil
					local bestD = 48
					for _, oid in E.others do
						local cand: { Pole } = byRoad[oid] or {}
						for _, Q in cand do
							local dd = (Q.pos - P.pos).Magnitude
							if dd < bestD then
								best = Q
								bestD = dd
							end
						end
					end
					if best then
						link(P, best)
					end
				end
			end
		end
	end
	-- 인입선
	for _, P in poles do
		drops(ctx, P, Util.rng(ctx, "drop", P.id), Util.LOD[P.lod])
	end
	ctx.shared.poles = poles
	ctx.stats.spans = 0
	for _ in linked do
		ctx.stats.spans += 1
	end
	return ctx.total - before
end

return Utility
