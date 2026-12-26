--!strict
--!native
-- 노변 소품: 맨홀(하수·통신·한전 각형), 빗물받이, 횡단보도 볼라드, 교통표지(일시정지·어린이보호구역·
-- 속도제한 30·주정차금지·도로명판), 도로반사경(골목 교차부), 버스정류장 쉘터(대로), 대로 횡단보도 신호등,
-- 골목 화분·고무대야·스티로폼 텃밭, 전주 밑 종량제 봉투, 지상 변압기.

local Util = require(script.Parent.Util)
local RoadIndex = require(script.Parent.RoadIndex)
local Clearance = require(script.Parent.Clearance)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Street = require(script.Parent.Parent.Kits.Street)

local Props = {}

local IRON_COVER = Color3.fromRGB(78, 78, 80)
local IRON_FRAME = Color3.fromRGB(62, 62, 64)

local function disc(
	ctx: Util.Ctx,
	parent: Instance,
	role: string,
	c: Vector3,
	dia: number,
	thick: number,
	color: Color3,
	material: Enum.Material,
	tag: string?
): Part?
	return Util.part(ctx, parent, role, {
		size = Vector3.new(thick, dia, dia),
		cf = Util.upright(c),
		color = color,
		material = material,
		shape = Enum.PartType.Cylinder,
		tag = tag,
	})
end

-- ── 맨홀 / 빗물받이 ─────────────────────────────────────
local function manholes(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	parent: Instance,
	L: Util.LodSettings,
	dy: number?,
	fromS: number?
)
	local rng = Util.rng(ctx, "manhole", r.id)
	local lift = dy or 0
	local s = math.max(5 + rng:NextNumber() * 10, fromS or 0)
	while s < r.length - 3 do
		local p, dir = RoadIndex.sample(r, s)
		local lateral = (rng:NextNumber() - 0.5) * r.half
		local c = p + Util.right(dir) * lateral
		local kind = rng:NextNumber()
		local top = Util.ROAD_TOP + lift + 0.006
		if kind < 0.7 then
			if L.rank >= 2 then
				disc(
					ctx,
					parent,
					"ManholeFrame",
					Vector3.new(c.X, top - 0.002, c.Z),
					0.72,
					0.010,
					IRON_FRAME,
					Enum.Material.Metal
				)
			end
			disc(
				ctx,
				parent,
				"ManholeCover",
				Vector3.new(c.X, top, c.Z),
				0.65,
				0.012,
				IRON_COVER,
				Enum.Material.Metal
			)
		else
			if L.rank >= 2 then
				Util.flatStrip(
					ctx,
					parent,
					"ManholeFrame",
					c,
					dir,
					0.94,
					0.94,
					top + 0.004,
					0.010,
					IRON_FRAME,
					Enum.Material.Metal
				)
			end
			Util.flatStrip(
				ctx,
				parent,
				"ManholeCoverSquare",
				c,
				dir,
				0.86,
				0.86,
				top + 0.006,
				0.012,
				IRON_COVER,
				Enum.Material.Metal
			)
		end
		s += r.class.manholeSpacing * (0.7 + rng:NextNumber() * 0.6)
	end
end

local function drains(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	parent: Instance,
	dy: number?,
	fromS: number?
)
	local rng = Util.rng(ctx, "drain", r.id)
	local lift = dy or 0
	for _, side in { -1, 1 } do
		local s = math.max(4 + rng:NextNumber() * 6, fromS or 0)
		while s < r.length - 3 do
			local p, dir = RoadIndex.sample(r, s)
			local rv = Util.right(dir) * side
			local c: Vector3
			local across: number
			local top: number
			if r.walk > 0 then
				c = p + rv * (if r.source == "school" then r.half - 0.37 else r.half - 0.25) -- 연석 앞 빗물받이
				across = 0.42
				top = Util.ROAD_TOP + lift + 0.008
			else
				c = p + rv * (r.half + r.class.gutter * 0.5) -- 측구 그레이팅
				across = r.class.gutter * 0.8
				top = Util.ROAD_TOP + lift + 0.014
			end
			if not RoadIndex.onOtherRoad(ctx.index, r, c, 0) then
				Util.flatStrip(
					ctx,
					parent,
					"DrainGrate",
					c,
					dir,
					across,
					0.95,
					top,
					0.012,
					Color3.fromRGB(48, 48, 46),
					Enum.Material.DiamondPlate
				)
			end
			s += r.class.drainSpacing * (0.8 + rng:NextNumber() * 0.4)
		end
	end
end

-- ── 볼라드 ─────────────────────────────────────────────
local function bollard(
	ctx: Util.Ctx,
	parent: Instance,
	p: Vector3,
	L: Util.LodSettings,
	stone: boolean
)
	if RoadIndex.isInsideSite(p.X, p.Z) or not Clearance.claim(ctx.clear, p, 0.15, 1) then
		return
	end
	if stone then
		Util.part(ctx, parent, "BollardStone", {
			size = Vector3.new(0.4, 0.4, 0.4),
			cf = CFrame.new(p + Vector3.new(0, Util.WALK_TOP + 0.2, 0)),
			color = Color3.fromRGB(190, 186, 178),
			material = Enum.Material.Granite,
			shape = Enum.PartType.Ball,
			collide = true,
		})
		return
	end
	-- 탄성 볼라드(진회색 + 황색 반사띠), 높이 0.85m
	Util.part(ctx, parent, "Bollard", {
		size = Vector3.new(0.85, 0.2, 0.2),
		cf = Util.upright(p + Vector3.new(0, Util.WALK_TOP + 0.425, 0)),
		color = Color3.fromRGB(64, 66, 70),
		material = Enum.Material.Rubber,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
	if L.rank >= 3 then
		Util.part(ctx, parent, "BollardReflector", {
			size = Vector3.new(0.1, 0.205, 0.205),
			cf = Util.upright(p + Vector3.new(0, Util.WALK_TOP + 0.68, 0)),
			color = Color3.fromRGB(240, 200, 40),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			reflectance = 0.2,
			tag = Util.TAG_NEAR,
		})
	end
end

-- ── 표지 ───────────────────────────────────────────────
local function signPost(ctx: Util.Ctx, parent: Instance, p: Vector3, h: number): Part?
	return Util.part(ctx, parent, "SignPost", {
		size = Vector3.new(h, 0.076, 0.076),
		cf = Util.upright(p + Vector3.new(0, h / 2, 0)),
		color = Color3.fromRGB(150, 152, 154),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
end

-- face: 표지 앞면이 바라볼 방향(운전자 쪽)
local function roundSign(
	ctx: Util.Ctx,
	parent: Instance,
	c: Vector3,
	face: Vector3,
	ring: Color3,
	fill: Color3,
	text: string,
	textColor: Color3,
	L: Util.LodSettings
)
	local yaw = math.atan2(face.X, face.Z)
	local base = CFrame.new(c) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, math.rad(90), 0)
	Util.part(ctx, parent, "SignPlate", {
		size = Vector3.new(0.02, 0.6, 0.6),
		cf = base,
		color = ring,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
	})
	if L.rank >= 2 then
		local inner = Util.part(ctx, parent, "SignFace", {
			size = Vector3.new(0.42, 0.42, 0.01),
			cf = CFrame.new(c + face * 0.015) * CFrame.Angles(0, yaw, 0),
			color = fill,
			material = Enum.Material.SmoothPlastic,
			transparency = 1,
		})
		if inner then
			Util.label(inner, text, textColor, Enum.NormalId.Back, Vector2.new(120, 120), fill)
		end
	end
end

local function boardSign(
	ctx: Util.Ctx,
	parent: Instance,
	c: Vector3,
	face: Vector3,
	size: Vector2,
	bg: Color3,
	text: string,
	textColor: Color3,
	role: string
)
	local yaw = math.atan2(face.X, face.Z)
	local b = Util.part(ctx, parent, role, {
		size = Vector3.new(size.X, size.Y, 0.03),
		cf = CFrame.new(c) * CFrame.Angles(0, yaw, 0),
		color = bg,
		material = Enum.Material.Metal,
	})
	if b then
		-- 로컬 -Z(Front)가 yaw 방향의 반대 → 운전자를 보는 면은 Back
		Util.label(b, text, textColor, Enum.NormalId.Back, Vector2.new(size.X * 200, size.Y * 200))
	end
end

-- 역삼각형 일시정지(적색 테두리 백색 바탕, "정지")
local function stopSign(
	ctx: Util.Ctx,
	parent: Instance,
	c: Vector3,
	face: Vector3,
	L: Util.LodSettings
)
	local yaw = math.atan2(face.X, face.Z)
	local cf = CFrame.new(c) * CFrame.Angles(0, yaw + math.rad(90), 0)
	-- 웨지 두 개로 역삼각형(꼭짓점 아래)
	for _, sgn in { -1, 1 } do
		Util.part(ctx, parent, "SignPlate", {
			size = Vector3.new(0.02, 0.7, 0.45),
			cf = cf
				* CFrame.new(0, 0, sgn * 0.225)
				* CFrame.Angles(math.rad(180), if sgn > 0 then 0 else math.rad(180), 0),
			color = Color3.fromRGB(200, 40, 40),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Wedge,
		})
	end
	if L.rank >= 2 then
		local t = Util.part(ctx, parent, "SignFace", {
			size = Vector3.new(0.5, 0.22, 0.01),
			cf = CFrame.new(c + face * 0.02 + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, yaw, 0),
			color = Color3.new(1, 1, 1),
			material = Enum.Material.SmoothPlastic,
		})
		if t then
			Util.label(
				t,
				"정지",
				Color3.fromRGB(200, 40, 40),
				Enum.NormalId.Back,
				Vector2.new(140, 60),
				Color3.new(1, 1, 1)
			)
		end
	end
end

-- 도로반사경(주황 기둥 + 원형 거울)
local function mirror(
	ctx: Util.Ctx,
	parent: Instance,
	p: Vector3,
	face: Vector3,
	L: Util.LodSettings
)
	if RoadIndex.isInsideSite(p.X, p.Z) or not Clearance.claim(ctx.clear, p, 0.2, 3) then
		return
	end
	local orange = Color3.fromRGB(236, 110, 30)
	Util.part(ctx, parent, "MirrorPost", {
		size = Vector3.new(3.0, 0.09, 0.09),
		cf = Util.upright(p + Vector3.new(0, 1.5, 0)),
		color = orange,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
	local yaw = math.atan2(face.X, face.Z)
	local c = p + Vector3.new(0, 3.05, 0) + face * 0.06
	Util.part(ctx, parent, "MirrorRim", {
		size = Vector3.new(0.08, 0.8, 0.8),
		cf = CFrame.new(c) * CFrame.Angles(0, yaw + math.rad(90), 0),
		color = orange,
		material = Enum.Material.Plastic,
		shape = Enum.PartType.Cylinder,
	})
	if L.rank >= 2 then
		Util.part(ctx, parent, "MirrorGlass", {
			size = Vector3.new(0.02, 0.7, 0.7),
			cf = CFrame.new(c + face * 0.045) * CFrame.Angles(0, yaw + math.rad(90), 0),
			color = Color3.fromRGB(200, 210, 220),
			material = Enum.Material.Glass,
			shape = Enum.PartType.Cylinder,
			reflectance = 0.6,
		})
	end
end

-- 신호등(대로 횡단보도): 차량 3색 캔티레버 + 보행 2색
local function vehicleSignal(
	ctx: Util.Ctx,
	parent: Instance,
	p: Vector3,
	toRoad: Vector3,
	face: Vector3,
	reach: number
)
	if RoadIndex.isInsideSite(p.X, p.Z) or not Clearance.claim(ctx.clear, p, 0.25, 6) then
		return
	end
	local H = 6.0
	Util.part(ctx, parent, "SignalPole", {
		size = Vector3.new(H, 0.24, 0.24),
		cf = Util.upright(p + Vector3.new(0, H / 2, 0)),
		color = Color3.fromRGB(120, 124, 128),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
	Util.part(ctx, parent, "SignalArm", {
		size = Vector3.new(0.14, 0.14, reach),
		cf = Util.frame(p + toRoad * (reach / 2) + Vector3.new(0, H - 0.3, 0), toRoad),
		color = Color3.fromRGB(120, 124, 128),
		material = Enum.Material.Metal,
	})
	local head = p + toRoad * (reach - 0.6) + Vector3.new(0, H - 0.50, 0)
	local faceYaw = math.atan2(face.X, face.Z)
	Util.part(ctx, parent, "SignalHead", {
		size = Vector3.new(1.2, 0.4, 0.3),
		cf = Util.frame(head, face),
		color = Color3.fromRGB(28, 28, 30),
		material = Enum.Material.Metal,
	})
	-- 적색 1등만 점등(Neon), 황·녹은 어두운 소등 렌즈; 실린더 축을 운전자 방향(face)으로 정렬
	local cols = {
		Color3.fromRGB(230, 40, 30),
		Color3.fromRGB(68, 54, 24),
		Color3.fromRGB(28, 56, 36),
	}
	for k = 1, 3 do
		local lp = head + Util.right(face) * ((k - 2) * 0.36) + face * 0.155
		Util.part(ctx, parent, "SignalLamp", {
			size = Vector3.new(0.025, 0.26, 0.26),
			cf = CFrame.new(lp) * CFrame.Angles(0, faceYaw + math.rad(90), 0),
			color = cols[k],
			material = if k == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
		})
	end
end

local function pedSignal(ctx: Util.Ctx, parent: Instance, p: Vector3, face: Vector3)
	if RoadIndex.isInsideSite(p.X, p.Z) or not Clearance.claim(ctx.clear, p, 0.2, 3) then
		return
	end
	Util.part(ctx, parent, "SignalPole", {
		size = Vector3.new(3.0, 0.14, 0.14),
		cf = Util.upright(p + Vector3.new(0, Util.WALK_TOP + 1.5, 0)),
		color = Color3.fromRGB(120, 124, 128),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
	local head = p + Vector3.new(0, Util.WALK_TOP + 2.6, 0) + face * 0.15
	Util.part(ctx, parent, "PedSignalHead", {
		size = Vector3.new(0.34, 0.7, 0.2),
		cf = Util.frame(head, face),
		color = Color3.fromRGB(28, 28, 30),
		material = Enum.Material.SmoothPlastic,
	})
	Util.part(ctx, parent, "PedSignalLamp", {
		size = Vector3.new(0.26, 0.26, 0.02),
		cf = Util.frame(head + face * 0.105 + Vector3.new(0, 0.16, 0), face),
		color = Color3.fromRGB(230, 40, 30),
		material = Enum.Material.Neon,
	})
	Util.part(ctx, parent, "PedSignalLamp", {
		size = Vector3.new(0.26, 0.26, 0.02),
		cf = Util.frame(head + face * 0.105 - Vector3.new(0, 0.16, 0), face),
		color = Color3.fromRGB(30, 60, 40),
		material = Enum.Material.SmoothPlastic,
	})
end

-- 버스정류장 쉘터(대로 보도)
local function busShelter(
	ctx: Util.Ctx,
	parent: Instance,
	c: Vector3,
	dir: Vector3,
	toRoad: Vector3,
	name: string
)
	if RoadIndex.isInsideSite(c.X, c.Z) then
		return
	end
	local back = -toRoad
	local W = 4.5
	local frame = Color3.fromRGB(60, 66, 74)
	local function at(x: number, y: number, z: number): Vector3
		return c + dir * x + Vector3.new(0, Util.WALK_TOP + y, 0) + back * z
	end
	for _, x in { -W / 2, W / 2 } do
		for _, z in { -0.55, 0.55 } do
			Util.part(ctx, parent, "ShelterPost", {
				size = Vector3.new(0.1, 2.5, 0.1),
				cf = Util.frame(at(x, 1.25, z), dir),
				color = frame,
				material = Enum.Material.Metal,
				collide = true,
			})
		end
	end
	Util.part(ctx, parent, "ShelterRoof", {
		size = Vector3.new(1.6, 0.1, W + 0.4),
		cf = Util.frame(at(0, 2.55, 0), dir) * CFrame.Angles(0, 0, 0),
		color = Color3.fromRGB(80, 90, 100),
		material = Enum.Material.Metal,
		shadow = true,
	})
	Util.part(ctx, parent, "ShelterGlass", {
		size = Vector3.new(0.02, 2.0, W),
		cf = Util.frame(at(0, 1.3, 0.58), dir),
		color = Color3.fromRGB(190, 210, 220),
		material = Enum.Material.Glass,
		transparency = 0.6,
	})
	Util.part(ctx, parent, "ShelterBench", {
		size = Vector3.new(0.4, 0.06, W * 0.7),
		cf = Util.frame(at(0, 0.45, 0.3), dir),
		color = Color3.fromRGB(150, 110, 70),
		material = Enum.Material.WoodPlanks,
		collide = true,
	})
	for _, bx in { -W * 0.28, W * 0.28 } do
		Util.part(ctx, parent, "ShelterBenchLeg", {
			size = Vector3.new(0.32, 0.42, 0.06),
			cf = Util.frame(at(bx, 0.21, 0.3), dir),
			color = frame,
			material = Enum.Material.Metal,
		})
	end
	local roadFace = if toRoad:Dot(Util.right(dir)) > 0
		then Enum.NormalId.Left
		else Enum.NormalId.Right
	local board = Util.part(ctx, parent, "ShelterSign", {
		size = Vector3.new(0.05, 0.3, 1.6),
		cf = Util.frame(at(-W / 4, 2.3, -0.55), dir),
		color = Color3.fromRGB(20, 90, 170),
		material = Enum.Material.SmoothPlastic,
	})
	if board then
		Util.label(
			board,
			name .. " 정류장",
			Color3.new(1, 1, 1),
			roadFace,
			Vector2.new(400, 75),
			Color3.fromRGB(20, 90, 170)
		)
	end
	-- BIS 안내 단말(LED)
	local bis = Util.part(ctx, parent, "BusInfoDisplay", {
		size = Vector3.new(0.08, 0.35, 0.9),
		cf = Util.frame(at(W / 4, 2.2, -0.5), dir),
		color = Color3.fromRGB(20, 20, 20),
		material = Enum.Material.SmoothPlastic,
	})
	if bis then
		Util.label(
			bis,
			"곧 도착",
			Color3.fromRGB(255, 150, 40),
			roadFace,
			Vector2.new(200, 80),
			Color3.fromRGB(10, 10, 10)
		)
	end
end

-- 골목 생활 소품
local POT_COLORS = {
	rubber = Color3.fromRGB(200, 46, 40), -- 고무대야
	foam = Color3.fromRGB(238, 238, 232), -- 스티로폼 상자
	clay = Color3.fromRGB(150, 86, 56), -- 토분
	bag = Color3.fromRGB(236, 236, 228), -- 종량제 봉투
}

local function alleyClutter(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance, L: Util.LodSettings)
	if L.props < 3 or r.class.rank > 2 then
		return
	end
	local baseY = if r.walk > 0 then Util.WALK_TOP else 0
	local rng = Util.rng(ctx, "clutter", r.id)
	local s = 4 + rng:NextNumber() * 10
	while s < r.length - 3 do
		if rng:NextNumber() < 0.55 then
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local p, dir = RoadIndex.sample(r, s)
			local rv = Util.right(dir) * side
			local c = p + rv * (r.half + r.class.gutter + 0.45)
			if
				not RoadIndex.isInsideSite(c.X, c.Z)
				and not RoadIndex.onOtherRoad(ctx.index, r, c, 0.1)
				and Clearance.claim(ctx.clear, c, 0.4, 1.5)
			then
				local kind = rng:NextNumber()
				if kind < 0.3 then
					disc(
						ctx,
						parent,
						"RubberBasin",
						c + Vector3.new(0, baseY + 0.18, 0),
						0.62,
						0.36,
						POT_COLORS.rubber,
						Enum.Material.Rubber,
						Util.TAG_NEAR
					)
					local _, added = MeshTemplates.placeShrub(parent, {
						positionM = c + Vector3.new(0, baseY + 0.33, 0),
						sizeM = Vector3.new(0.60, 0.42, 0.60),
						yawRad = rng:NextNumber(0, math.pi * 2),
						kind = "pot_plant",
						color = Color3.fromRGB(70, 120, 50),
						role = "PotPlant",
						name = "PotPlant",
						canCollide = false,
						castShadow = false,
						tag = Util.TAG_NEAR,
						sinkM = 0.03,
					})
					ctx.total += added
				elseif kind < 0.55 then
					Util.part(ctx, parent, "FoamBox", {
						size = Vector3.new(0.6, 0.3, 0.42),
						cf = Util.frame(c + Vector3.new(0, baseY + 0.15, 0), dir),
						color = POT_COLORS.foam,
						material = Enum.Material.SmoothPlastic,
						tag = Util.TAG_NEAR,
					})
					local _, added = MeshTemplates.placeShrub(parent, {
						positionM = c + Vector3.new(0, baseY + 0.28, 0),
						sizeM = Vector3.new(0.56, 0.26, 0.40),
						yawRad = math.atan2(dir.X, dir.Z),
						kind = "fern",
						color = Color3.fromRGB(86, 136, 56),
						role = "PotPlant",
						name = "PotPlant",
						canCollide = false,
						castShadow = false,
						tag = Util.TAG_NEAR,
						sinkM = 0.02,
					})
					ctx.total += added
				elseif kind < 0.78 then
					for k = 1, rng:NextInteger(1, 3) do
						local q = c + dir * ((k - 2) * 0.45)
						disc(
							ctx,
							parent,
							"ClayPot",
							q + Vector3.new(0, baseY + 0.16, 0),
							0.34,
							0.32,
							POT_COLORS.clay,
							Enum.Material.Concrete,
							Util.TAG_NEAR
						)
						local _, added = MeshTemplates.placeShrub(parent, {
							positionM = q + Vector3.new(0, baseY + 0.30, 0),
							sizeM = Vector3.new(0.46, 0.44, 0.46),
							yawRad = rng:NextNumber(0, math.pi * 2),
							kind = "pot_plant",
							color = Util.lerpColor(Color3.fromRGB(70, 118, 52), 0.15, rng),
							role = "PotPlant",
							name = "PotPlant",
							canCollide = false,
							castShadow = false,
							tag = Util.TAG_NEAR,
							sinkM = 0.025,
						})
						ctx.total += added
					end
				elseif kind < 0.84 then
					-- 플라스틱 의자(평상 대용, 골목 어르신 쉼터 — 불투명 양측 다리 프레임)
					local chairCol = if rng:NextNumber() < 0.5
						then Color3.fromRGB(220, 60, 50)
						else Color3.fromRGB(240, 240, 236)
					local chairSide = Util.right(rv)
					Util.part(ctx, parent, "PlasticChair", {
						size = Vector3.new(0.45, 0.05, 0.45),
						cf = Util.frame(c + Vector3.new(0, baseY + 0.45, 0), rv),
						color = chairCol,
						material = Enum.Material.SmoothPlastic,
						tag = Util.TAG_NEAR,
					})
					Util.part(ctx, parent, "PlasticChair", {
						size = Vector3.new(0.45, 0.45, 0.05),
						cf = Util.frame(c + rv * 0.2 + Vector3.new(0, baseY + 0.68, 0), rv),
						color = chairCol,
						material = Enum.Material.SmoothPlastic,
						tag = Util.TAG_NEAR,
					})
					for _, sg in { -1, 1 } do
						Util.part(ctx, parent, "PlasticChair", {
							size = Vector3.new(0.045, 0.43, 0.40),
							cf = Util.frame(
								c + chairSide * (sg * 0.19) + Vector3.new(0, baseY + 0.215, 0),
								rv
							),
							color = chairCol,
							material = Enum.Material.SmoothPlastic,
							tag = Util.TAG_NEAR,
						})
					end
				elseif kind < 0.88 then
					-- 수도 계량기 뚜껑(청색 주철 원형)
					disc(
						ctx,
						parent,
						"WaterMeterLid",
						c + Vector3.new(0, baseY + 0.012, 0),
						0.4,
						0.024,
						Color3.fromRGB(46, 86, 148),
						Enum.Material.Metal,
						Util.TAG_NEAR
					)
				else
					-- 종량제 봉투 더미 (지면에 접지)
					for k = 1, rng:NextInteger(2, 4) do
						local q = c
							+ Vector3.new(
								(rng:NextNumber() - 0.5) * 0.42,
								baseY + 0.13 + (k - 1) * 0.015,
								(rng:NextNumber() - 0.5) * 0.42
							)
						Util.part(ctx, parent, "TrashBag", {
							size = Vector3.new(0.28, 0.26, 0.26),
							cf = CFrame.new(q),
							color = if rng:NextNumber() < 0.7
								then POT_COLORS.bag
								else Color3.fromRGB(240, 220, 120),
							material = Enum.Material.Plastic,
							shape = Enum.PartType.Ball,
							tag = Util.TAG_NEAR,
						})
					end
				end
			end
		end
		s += 6 + rng:NextNumber() * 10
	end
end

-- 오버레이(학교 둘레)용 공개: dy = 노면 높이 차, fromS = 이 s 이후만(기존 StreetscapeDetail 범위 밖)
Props.manholes = manholes
Props.drains = drains

function Props.build(ctx: Util.Ctx): number
	Street.ensureMaterials()
	local before = ctx.total
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate and r.length >= 6 then
			local L = Util.LOD[r.lod]
			local parent = ctx.shared.roadModel(r)
			manholes(ctx, r, parent, L)
			if L.props >= 2 then
				drains(ctx, r, parent)
			end
			alleyClutter(ctx, r, parent, L)
			local school = RoadIndex.inSchoolZone(r)
			-- 도로 끝 표지류
			for e = 1, 2 do
				local E = r.ends[e]
				if E.junction and r.length >= 12 then
					local inbound = if e == 2 then 1 else -1
					local sAt = if e == 1 then E.otherHalf + 1.2 else r.length - E.otherHalf - 1.2
					local p, dir = RoadIndex.sample(r, sAt)
					local travel = dir * inbound -- 끝을 향해 달리는 차량 진행방향
					local rv = Util.right(travel) -- 진입 차량 오른쪽(국내 우측통행)
					local edge = r.half
						+ (if r.class.sidewalk > 0 then 0.6 else r.class.gutter + 0.3)
					local post = p + rv * edge
					local face = -travel
					local signed = false
					if
						E.otherRank > r.class.rank
						and not RoadIndex.onOtherRoad(ctx.index, r, post, 0.1)
						and Clearance.claim(ctx.clear, post, 0.15, 3)
					then
						local base = Vector3.new(
							post.X,
							if r.class.sidewalk > 0 then Util.WALK_TOP else 0,
							post.Z
						)
						signPost(ctx, parent, base, 2.9)
						stopSign(ctx, parent, base + Vector3.new(0, 2.5, 0) + face * 0.06, face, L)
						if school and L.props >= 2 then
							roundSign(
								ctx,
								parent,
								base + Vector3.new(0, 1.85, 0) + face * 0.06,
								face,
								Color3.fromRGB(210, 40, 40),
								Color3.new(1, 1, 1),
								"30",
								Color3.fromRGB(20, 20, 20),
								L
							)
						end
						signed = true
					end
					if
						school
						and L.props >= 2
						and not signed
						and Util.chance(ctx, "zone", r.id, e) < 0.6
					then
						if
							not RoadIndex.onOtherRoad(ctx.index, r, post, 0.1)
							and Clearance.claim(ctx.clear, post, 0.15, 3)
						then
							local base = Vector3.new(
								post.X,
								if r.class.sidewalk > 0 then Util.WALK_TOP else 0,
								post.Z
							)
							signPost(ctx, parent, base, 3.1)
							boardSign(
								ctx,
								parent,
								base + Vector3.new(0, 2.75, 0) + face * 0.06,
								face,
								Vector2.new(0.9, 0.55),
								Color3.fromRGB(250, 210, 30),
								"어린이\n보호구역",
								Color3.fromRGB(20, 20, 20),
								"SignSchoolZone"
							)
							roundSign(
								ctx,
								parent,
								base + Vector3.new(0, 2.1, 0) + face * 0.06,
								face,
								Color3.fromRGB(210, 40, 40),
								Color3.new(1, 1, 1),
								"30",
								Color3.fromRGB(20, 20, 20),
								L
							)
						end
					end
					-- 도로명판(이름 있는 도로, 끝 하나에만): 교차로 모퉁이
					if r.name ~= "" and e == 2 and L.props >= 2 then
						local np = p - rv * edge
						if
							not RoadIndex.onOtherRoad(ctx.index, r, np, 0.1)
							and Clearance.claim(ctx.clear, np, 0.15, 3)
						then
							local base = Vector3.new(
								np.X,
								if r.class.sidewalk > 0 then Util.WALK_TOP else 0,
								np.Z
							)
							signPost(ctx, parent, base, 3.0)
							boardSign(
								ctx,
								parent,
								base + Vector3.new(0, 2.8, 0) + face * 0.06,
								face,
								Vector2.new(0.9, 0.24),
								Color3.fromRGB(26, 70, 150),
								r.name .. " →",
								Color3.new(1, 1, 1),
								"SignStreetName"
							)
						end
					end
					-- 골목 교차부 도로반사경: 건너편 모퉁이에서 골목 쪽을 바라본다
					if
						r.class.rank <= 2
						and L.props >= 2
						and Util.chance(ctx, "mirror", r.id, e) < 0.55
					then
						local mp = p + travel * (E.otherHalf + 1.6) - rv * (r.half + 0.4)
						if not RoadIndex.onOtherRoad(ctx.index, nil, mp, 0.15) then
							mirror(ctx, parent, mp, -travel, L)
						end
					end
				end
			end
			-- 주정차금지 표지(골목 전주 일부)는 Utility 전주 위치 근처 기둥으로 대신: 골목 20%
			if
				r.class.rank <= 2
				and L.props >= 3
				and Util.chance(ctx, "nopark", r.id) < 0.25
				and r.length > 25
			then
				local p, dir = RoadIndex.sample(r, r.length / 2)
				local side = if Util.chance(ctx, "noparkside", r.id) < 0.5 then -1 else 1
				local rv = Util.right(dir) * side
				local post = p + rv * (r.half + r.class.gutter + 0.25)
				if
					not RoadIndex.onOtherRoad(ctx.index, r, post, 0.1)
					and Clearance.claim(ctx.clear, post, 0.15, 3)
				then
					signPost(ctx, parent, post, 2.6)
					roundSign(
						ctx,
						parent,
						post + Vector3.new(0, 2.3, 0) + dir * 0.06,
						dir,
						Color3.fromRGB(210, 40, 40),
						Color3.fromRGB(30, 80, 170),
						"주정차\n금지",
						Color3.new(1, 1, 1),
						L
					)
				end
			end
			-- 대로: 버스정류장(양측 1개씩) + 지상 변압기
			if r.class.key == "boulevard" and r.length >= 30 then
				for _, side in { -1, 1 } do
					local s = r.length * (if side > 0 then 0.4 else 0.6)
					local p, dir = RoadIndex.sample(r, s)
					local rv = Util.right(dir) * side
					local c = p + rv * (r.half + 1.6)
					if
						not RoadIndex.onOtherRoad(ctx.index, r, c, 0.2)
						and Clearance.claim(ctx.clear, c, 2.2, 3)
					then
						busShelter(ctx, parent, c, dir, -rv, r.name)
						ctx.stats.busStops = (ctx.stats.busStops or 0) + 1
					end
				end
			end
		end
	end
	-- 횡단보도 끝 볼라드 + 대로 신호등
	for _, x in ctx.shared.crossings do
		local r: RoadIndex.Road = ctx.index.roads[x.roadId]
		local L = Util.LOD[r.lod]
		if x.ramps and L.props >= 2 then
			local parent = ctx.shared.roadModel(r)
			local p, dir = RoadIndex.sample(r, x.s)
			for _, side in { -1, 1 } do
				local rv = Util.right(dir) * side
				for _, k in { -1, 0, 1 } do
					bollard(ctx, parent, p + rv * (r.half + 0.45) + dir * (k * 1.5), L, false)
				end
				if r.class.key == "boulevard" then
					pedSignal(ctx, parent, p + rv * (r.half + 0.6) + dir * (x.depth / 2 + 0.6), -rv)
				end
			end
			if r.class.key == "boulevard" and x.stopS then
				local sp, sdir = RoadIndex.sample(r, x.stopS)
				local travel = sdir * x.inbound
				local rv = Util.right(travel)
				vehicleSignal(
					ctx,
					parent,
					sp + rv * (r.half + 0.6) + travel * 1.0,
					-rv,
					-travel,
					r.half + 0.2
				)
			end
		end
	end
	return ctx.total - before
end

return Props
