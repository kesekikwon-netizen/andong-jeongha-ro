--!strict
-- 한국형 놀이터 키트: 안전고무바닥 + 그네(Seat) + 미끄럼틀 + 시소 + 벤치.
-- 좌표계: 원점 = 학교 정문, +X = 동, +Z = 남, 단위 m.
--
-- 배치지(실측):
--   * 석미한아름아파트 단지 광장 (101동 Z=-31.9 와 103동 Z=75.2 사이, 102동 X=-50.5 동측).
--     scripts/check_overlap.py 기준 건물 AABB 충돌 0 m² 인 빈 땅이다.
--   * 강남초 남동측 잔디는 강남1길 88-* 상가열과 AABB 충돌이 있어 쓰지 않는다.
--     대신 학교 운동장 남서쪽 담장 안쪽(annex 동측, tree-s01~04 남측) 소형 코너에 놓는다.
--
-- 파트 생성은 Geometry 모듈만 사용한다. 그네는 Seat 클래스로 앉을 수 있게 만든다.

local Geometry = require(script.Parent.Parent.Geometry)
local Config = require(script.Parent.Parent.Parent.Config)
local PlaygroundTypes = require(script.Parent.Parent.Playground.PlaygroundTypes)
local ParkParcel = require(script.Parent.Parent.Playground.ParkParcel)
local ParkGround = require(script.Parent.Parent.Playground.ParkGround)
local CastleSlides = require(script.Parent.Parent.Playground.CastleSlides)
local SkyCastle = require(script.Parent.Parent.Playground.SkyCastle)
local SwingsAndRides = require(script.Parent.Parent.Playground.SwingsAndRides)
local NeighborhoodParks = require(script.Parent.Parent.Playground.NeighborhoodParks)
local NeighborhoodRides = require(script.Parent.Parent.Playground.NeighborhoodRides)

local Playground = {}

local COLORS = {
	rubber = Color3.fromRGB(178, 84, 70), -- 안전고무바닥(적갈색 EPDM)
	rubberAlt = Color3.fromRGB(96, 128, 92), -- 잔디색 구역 패드
	steel = Color3.fromRGB(120, 126, 134),
	steelRed = Color3.fromRGB(196, 62, 52),
	steelYellow = Color3.fromRGB(238, 188, 48),
	steelBlue = Color3.fromRGB(46, 96, 168),
	seat = Color3.fromRGB(52, 56, 62),
	slide = Color3.fromRGB(238, 188, 48),
	wood = Color3.fromRGB(120, 90, 60),
	chain = Color3.fromRGB(90, 94, 100),
	spring = Color3.fromRGB(160, 60, 50),
}

-- 그네: 상부 보 빔 + 체인 2줄 + Seat 1개. 좌우로 count 개.
local function buildSwing(parent: Instance, cx: number, cz: number, seats: number): number
	local height = 2.3
	local bayW = 1.2
	local spanW = bayW * (seats + 1)
	local parts = 0
	-- A자 기둥 4개 (앞·뒤 2개씩)
	for _, sx in { -1, 1 } do
		for _, sz in { 1, -1 } do
			Geometry.box({
				name = "SwingLeg",
				size = Vector3.new(0.12, height, 0.12),
				position = Vector3.new(cx + sx * (spanW / 2), height / 2, cz + sz * 0.7),
				color = COLORS.steelRed,
				parent = parent,
				material = Enum.Material.Metal,
			})
			parts += 1
		end
	end
	-- 상부 보 (앞·뒤 2줄)
	for _, sz in { 1, -1 } do
		Geometry.box({
			name = "SwingBeam",
			size = Vector3.new(spanW + 0.4, 0.12, 0.12),
			position = Vector3.new(cx, height, cz + sz * 0.7),
			color = COLORS.steelRed,
			parent = parent,
			material = Enum.Material.Metal,
		})
		parts += 1
	end
	-- 그네 좌석 (Seat 클래스, 체인 2줄씩)
	for i = 1, seats do
		local sx = cx - spanW / 2 + bayW * i
		for _, sz in { 0.34, -0.34 } do
			Geometry.box({
				name = "SwingChain",
				size = Vector3.new(0.05, height - 0.75, 0.05),
				position = Vector3.new(sx + sz, (height - 0.75) / 2 + 0.75, cz),
				color = COLORS.chain,
				parent = parent,
				material = Enum.Material.Metal,
				canCollide = false,
			})
			parts += 1
		end
		local seat = Instance.new("Seat")
		seat.Name = "SwingSeat" .. tostring(i)
		seat.Anchored = true
		seat.Size = Vector3.new(0.6, 0.1, 0.34) * Config.StudsPerMeter
		seat.Position = Vector3.new(sx, 1.4, cz) * Config.StudsPerMeter
		seat.Color = COLORS.seat
		seat.Material = Enum.Material.SmoothPlastic
		seat.Parent = parent
		parts += 1
	end
	return parts
end

-- 미끄럼틀: 계단 5단 + 플랫폼 + 경사 미끄럼판 + 난간
local function buildSlide(parent: Instance, cx: number, cz: number, yaw: number): number
	local deckH = 1.5
	local parts = 0
	-- 플랫폼
	Geometry.box({
		name = "SlidePlatform",
		size = Vector3.new(1.2, 0.12, 1.2),
		position = Vector3.new(cx, deckH, cz),
		color = COLORS.steelYellow,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		rotationY = yaw,
	})
	parts += 1
	-- 계단 5단 (플랫폼 -Z 쪽)
	for i = 1, 5 do
		Geometry.box({
			name = "SlideStep",
			size = Vector3.new(1.0, 0.1, 0.3),
			position = Vector3.new(cx, 0.15 + (i - 1) * (deckH / 5), cz - 0.9 + (i - 1) * 0.24),
			color = COLORS.steelBlue,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
			rotationY = yaw,
		})
		parts += 1
	end
	-- 미끄럼판 (플랫폼 +Z 쪽으로 30° 경사)
	local slideLen = 2.6
	local slide = Geometry.box({
		name = "SlideChute",
		size = Vector3.new(0.8, 0.08, slideLen),
		position = Vector3.new(cx, deckH / 2 - 0.1, cz + 0.6 + slideLen / 2 * 0.87),
		color = COLORS.slide,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		rotationY = yaw,
	})
	slide.CFrame = slide.CFrame * CFrame.Angles(math.rad(-30), 0, 0)
	parts += 1
	-- 난간 기둥 4개 + 상부 레일
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Geometry.box({
				name = "SlideRailPost",
				size = Vector3.new(0.08, 0.6, 0.08),
				position = Vector3.new(cx + sx * 0.55, deckH + 0.35, cz + sz * 0.55),
				color = COLORS.steelYellow,
				parent = parent,
				material = Enum.Material.Metal,
				rotationY = yaw,
			})
			parts += 1
		end
	end
	for _, sz in { -1, 1 } do
		Geometry.box({
			name = "SlideRail",
			size = Vector3.new(1.2, 0.08, 0.08),
			position = Vector3.new(cx, deckH + 0.68, cz + sz * 0.55),
			color = COLORS.steelYellow,
			parent = parent,
			material = Enum.Material.Metal,
			rotationY = yaw,
		})
		parts += 1
	end
	-- 받침 기둥 2개
	for _, sx in { -1, 1 } do
		Geometry.box({
			name = "SlideLeg",
			size = Vector3.new(0.1, deckH - 0.1, 0.1),
			position = Vector3.new(
				cx + sx * 0.5,
				(deckH - 0.1) / 2,
				cz + 0.6 + slideLen / 2 * 0.87
			),
			color = COLORS.steelYellow,
			parent = parent,
			material = Enum.Material.Metal,
			rotationY = yaw,
		})
		parts += 1
	end
	return parts
end

-- 시소: 중앙 받침 + 기울어진 판 + 양쪽 손잡이
local function buildSeesaw(parent: Instance, cx: number, cz: number, yaw: number): number
	local parts = 0
	-- 중앙 받침
	Geometry.box({
		name = "SeesawPivot",
		size = Vector3.new(0.4, 0.5, 0.5),
		position = Vector3.new(cx, 0.25, cz),
		color = COLORS.steel,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yaw,
	})
	parts += 1
	-- 판 (살짝 기울여 두었다)
	local board = Geometry.box({
		name = "SeesawBoard",
		size = Vector3.new(3.4, 0.12, 0.4),
		position = Vector3.new(cx, 0.58, cz),
		color = COLORS.steelBlue,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		rotationY = yaw,
	})
	board.CFrame = board.CFrame * CFrame.Angles(0, 0, math.rad(8))
	parts += 1
	-- 손잡이 (양끝)
	for _, sx in { -1, 1 } do
		Geometry.box({
			name = "SeesawHandle",
			size = Vector3.new(0.08, 0.08, 0.5),
			position = Vector3.new(cx + sx * 1.5, 0.86, cz),
			color = COLORS.steel,
			parent = parent,
			material = Enum.Material.Metal,
			rotationY = yaw,
		})
		parts += 1
	end
	return parts
end

-- 벤치: 등받이 있는 나무 벤치
local function buildBench(parent: Instance, cx: number, cz: number, yaw: number): number
	Geometry.box({
		name = "PlayBenchSeat",
		size = Vector3.new(1.8, 0.1, 0.45),
		position = Vector3.new(cx, 0.45, cz),
		color = COLORS.wood,
		parent = parent,
		material = Enum.Material.Wood,
		rotationY = yaw,
	})
	Geometry.box({
		name = "PlayBenchBack",
		size = Vector3.new(1.8, 0.45, 0.08),
		position = Vector3.new(cx, 0.72, cz - 0.2),
		color = COLORS.wood,
		parent = parent,
		material = Enum.Material.Wood,
		rotationY = yaw,
	})
	for _, sx in { -1, 1 } do
		Geometry.box({
			name = "PlayBenchLeg",
			size = Vector3.new(0.1, 0.42, 0.4),
			position = Vector3.new(cx + sx * 0.8, 0.21, cz),
			color = COLORS.steel,
			parent = parent,
			material = Enum.Material.Metal,
			rotationY = yaw,
		})
	end
	return 4
end

-- 스프링 타는 놀이기구(장난감 자동차)
local function buildSpringRider(parent: Instance, cx: number, cz: number): number
	Geometry.box({
		name = "SpringRiderSpring",
		size = Vector3.new(0.22, 0.35, 0.22),
		position = Vector3.new(cx, 0.18, cz),
		color = COLORS.spring,
		parent = parent,
		material = Enum.Material.Metal,
	})
	local body = Geometry.box({
		name = "SpringRiderBody",
		size = Vector3.new(0.9, 0.4, 0.35),
		position = Vector3.new(cx, 0.55, cz),
		color = COLORS.steelRed,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	body.CFrame = body.CFrame * CFrame.Angles(0, 0, math.rad(-6))
	Geometry.box({
		name = "SpringRiderHandle",
		size = Vector3.new(0.3, 0.08, 0.08),
		position = Vector3.new(cx - 0.35, 0.78, cz),
		color = COLORS.steel,
		parent = parent,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	return 3
end

-- 놀이터 1개를 만든다: 안전고무바닥 + 기구들 + 벤치.
local function buildOne(
	parent: Instance,
	name: string,
	cx: number,
	cz: number,
	w: number,
	d: number,
	layout: string
): number
	local parts = 0
	-- 안전고무바닥 (차도 없는 구역: 통행용, 두께 얇게)
	Geometry.box({
		name = name .. "_RubberFloor",
		size = Vector3.new(w, 0.08, d),
		position = Vector3.new(cx, 0.04, cz),
		color = COLORS.rubber,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	-- 잔디색 완충 패드 (기구 아래)
	Geometry.box({
		name = name .. "_SafetyPad",
		size = Vector3.new(w - 2, 0.1, d - 2),
		position = Vector3.new(cx, 0.05, cz),
		color = COLORS.rubberAlt,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	parts += 2

	if layout == "swing_row" then
		-- 그네 3좌석 (서쪽) + 미끄럼틀 (동측, 남향) + 벤치 1 (북측)
		parts += buildSwing(parent, cx - w / 4, cz, 3)
		parts += buildSlide(parent, cx + w / 4, cz + d / 6, 0)
		parts += buildBench(parent, cx, cz - d / 2 + 0.8, 0)
		parts += buildSpringRider(parent, cx + w / 4, cz - d / 6)
	elseif layout == "compact" then
		-- 시소 + 스프링 기구 + 벤치 (소형 코너용)
		parts += buildSeesaw(parent, cx - 2.5, cz, 0)
		parts += buildSpringRider(parent, cx + 2.2, cz)
		parts += buildBench(parent, cx, cz + d / 2 - 0.8, 180)
	else
		parts += buildSwing(parent, cx - w / 4, cz, 2)
		parts += buildSeesaw(parent, cx + 2.5, cz)
		parts += buildBench(parent, cx, cz - d / 2 + 0.8, 0)
	end
	return parts
end

-- 정하동 어린이공원(CadastralLand_park) 메인 놀이터: ParkGround + CastleSlides + SwingsAndRides
local function buildJeonghaParkPlayground(parent: Instance): number
	local parkModel = Instance.new("Model")
	parkModel.Name = PlaygroundTypes.PLAYGROUND_ID
	parkModel.Parent = parent

	local layout = ParkParcel.getZoneLayout()
	local groundParts = ParkGround.build(parkModel)
	local castleRes = CastleSlides.build(parkModel, layout)
	local swingsRes = SwingsAndRides.buildCommit1(parkModel, layout)
	local ridesRes = SwingsAndRides.buildCommit2(parkModel, layout)

	local skyRes = SkyCastle.build(parkModel, layout, ParkParcel.localToWorld)

	local totalParts = groundParts
		+ castleRes.parts
		+ swingsRes.parts
		+ ridesRes.parts
		+ skyRes.parts
	local equipCount = #castleRes.equipmentIds
		+ #swingsRes.equipmentIds
		+ #ridesRes.equipmentIds
		+ #skyRes.equipmentIds

	parkModel:SetAttribute(PlaygroundTypes.ATTR.PLAYGROUND_ID, PlaygroundTypes.PLAYGROUND_ID)
	parkModel:SetAttribute("PartCount", totalParts)
	parkModel:SetAttribute("EquipmentCount", equipCount)
	parkModel:SetAttribute("ParcelVerified", ParkParcel.isVerifiedInCadastral())
	parkModel:SetAttribute("CommitStage", 2)

	if totalParts > PlaygroundTypes.LIMITS.MAX_TOTAL_PARTS then
		warn(
			string.format(
				"[Playground] %s exceeded part budget: %d > %d",
				PlaygroundTypes.PLAYGROUND_ID,
				totalParts,
				PlaygroundTypes.LIMITS.MAX_TOTAL_PARTS
			)
		)
	else
		print(
			string.format(
				"[Playground] %s: ground=%d castle=%d swings=%d rides=%d total=%d/%d parts, equip=%d",
				PlaygroundTypes.PLAYGROUND_ID,
				groundParts,
				castleRes.parts,
				swingsRes.parts,
				ridesRes.parts,
				totalParts,
				PlaygroundTypes.LIMITS.MAX_TOTAL_PARTS,
				equipCount
			)
		)
	end
	return totalParts
end

-- district: District 폴더(부모). 모든 놀이터를 하위 Model 로 만든다.
-- 반환: (놀이터 수, 파트 수)
function Playground.buildAll(district: Instance): (number, number)
	local model = Instance.new("Model")
	model.Name = "Playgrounds"
	model.Parent = district

	local sites = {
		{
			name = "SchoolCornerPlayground",
			cx = 96.5,
			cz = 33.0,
			w = 9.0,
			d = 6.5,
			layout = "compact",
		},
	}

	local built = 0
	local parts = 0
	for _, site in sites do
		parts += buildOne(model, site.name, site.cx, site.cz, site.w, site.d, site.layout)
		built += 1
	end

	parts += buildJeonghaParkPlayground(model)
	built += 1

	-- 정하동 등록 공원 2곳 (Park_254_2 강남1공원/정상택지1공원, Park_320_1 강남3공원/정상택지3공원)
	for _, parkId in NeighborhoodParks.getParkOrder() do
		local parkModel = Instance.new("Model")
		parkModel.Name = parkId
		parkModel.Parent = model
		local groundParts = NeighborhoodParks.buildPark(parkModel, parkId)
		local rideRes = NeighborhoodRides.buildForPark(parkModel, parkId)
		local pTotal = groundParts + rideRes.parts
		parkModel:SetAttribute(PlaygroundTypes.ATTR.PLAYGROUND_ID, parkId)
		parkModel:SetAttribute("PartCount", pTotal)
		parkModel:SetAttribute("EquipmentCount", #rideRes.equipmentIds)
		print(
			string.format(
				"[Playground] %s: ground=%d rides=%d total=%d parts, equip=%d",
				parkId,
				groundParts,
				rideRes.parts,
				pTotal,
				#rideRes.equipmentIds
			)
		)
		parts += pTotal
		built += 1
	end

	return built, parts
end

return Playground
