--!strict
--!native
-- 아파트 단지 대지 키트(ApartmentSite): Data/Sites/*.luau 테이블을 받아
-- 공도 접속 내부 도로, 2.5×5.0m 지상 주차장(백색 구획선·장애인/전기차·번호·차막이·주차 차량),
-- 보행로, 조경 화단·수목·생울타리, 단지 경계 펜스, 문주·차단기·경비실, 어린이놀이터,
-- 분리수거장, 자전거 거치대, 동 현관 광장을 데이터 기반으로 일관되게 생성한다.
--
-- 아키텍처 불변식(ENGINEERING.md Domain A/D/E):
--   * 모든 기존 건물 AABB(site.buildings)에 대해 내부 충돌 검사를 수행해 주차 구획·차량·소품이
--     건물 벽면이나 실내를 절대 침범하지 않는다.
--   * 주차 차량은 Streetscape/Vehicles.car(MeshTemplates 인스턴싱 1파트/대)를 재사용한다.
--   * 모든 파트는 Role 속성을 부여해 ExteriorPbr 후처리와 충돌하지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Util = require(script.Parent.Parent.Streetscape.Util)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local Sites = require(script.Parent.Parent.Parent.Data.Sites)
local Types = require(script.Parent.Parent.Parent.Data.Sites.Types)
local SeasonSpec = require(script.Parent.Parent.Parent.Nature.SeasonSpec)
local TreeBuilder = require(script.Parent.Parent.Parent.Nature.TreeBuilder)
local WallWeeds = require(script.Parent.Parent.Parent.Nature.WallWeeds)

local ApartmentSite = {}
local SPM = Config.StudsPerMeter

local COLORS = {
	asphalt = Color3.fromRGB(94, 95, 98),
	driveAsphalt = Color3.fromRGB(86, 87, 90),
	paving = Color3.fromRGB(174, 166, 156),
	pavingPlaza = Color3.fromRGB(186, 178, 166),
	concrete = Color3.fromRGB(168, 166, 160),
	curb = Color3.fromRGB(178, 174, 168),
	grass = Color3.fromRGB(84, 108, 56),
	soil = Color3.fromRGB(80, 66, 52),
	rubber = Color3.fromRGB(188, 146, 104),
	rubberBorder = Color3.fromRGB(164, 88, 72),
	lineWhite = Color3.fromRGB(242, 242, 238),
	lineBlue = Color3.fromRGB(48, 114, 192),
	lineEvGreen = Color3.fromRGB(52, 146, 86),
	bumpYellow = Color3.fromRGB(224, 182, 44),
	bumpBlack = Color3.fromRGB(42, 44, 48),
	wheelStop = Color3.fromRGB(66, 68, 72),
	brownFence = Color3.fromRGB(86, 56, 40),
	stoneWall = Color3.fromRGB(164, 160, 152),
	stoneCoping = Color3.fromRGB(110, 108, 104),
	meshGreen = Color3.fromRGB(56, 104, 66),
	whiteFence = Color3.fromRGB(236, 238, 236),
	gateStone = Color3.fromRGB(188, 184, 176),
	gateAccent = Color3.fromRGB(52, 82, 70),
	guardBody = Color3.fromRGB(224, 220, 212),
	guardRoof = Color3.fromRGB(64, 70, 76),
	steel = Color3.fromRGB(168, 172, 178),
	woodBench = Color3.fromRGB(134, 96, 62),
	slideYellow = Color3.fromRGB(232, 186, 44),
	playBlue = Color3.fromRGB(52, 110, 176),
	playRed = Color3.fromRGB(196, 68, 58),
}

local PAD_Y = 0.05 -- m (Ground Y=0 위 5cm)
local DRIVE_Y = 0.09 -- m (단지 내 차로 윗면)
local WALK_Y = 0.14 -- m (단지 보행로/화단 연석 윗면)

-- 점 (x, z) 가 site.buildings 중 어느 건물(padM 여유) 내부에 있는지 OBB 검사
local function insideAnyBuilding(
	buildings: { Types.BuildingFootprint },
	x: number,
	z: number,
	padM: number
): boolean
	for _, b in buildings do
		local dx = x - b.x
		local dz = z - b.z
		local rad = math.rad(-b.rotDeg)
		local ca, sa = math.cos(rad), math.sin(rad)
		local lx = dx * ca - dz * sa
		local lz = dx * sa + dz * ca
		if math.abs(lx) <= b.w * 0.5 + padM and math.abs(lz) <= b.d * 0.5 + padM then
			return true
		end
	end
	return false
end

local function hasIndex(list: { number }?, idx: number): boolean
	if not list then
		return false
	end
	for _, v in list do
		if v == idx then
			return true
		end
	end
	return false
end

type ValidationSkips = {
	pads: { [number]: boolean },
	ways: { [number]: boolean },
	waySegs: { [string]: boolean },
	beds: { [number]: boolean },
	rows: { [number]: boolean },
	items: { [string]: boolean },
}

local function parseValidationSkips(siteId: string, errs: { string }): ValidationSkips
	local skip: ValidationSkips = {
		pads = {},
		ways = {},
		waySegs = {},
		beds = {},
		rows = {},
		items = {},
	}
	local prefix = siteId .. "."
	local prefixLen = #prefix
	for _, err in errs do
		local rest = if string.sub(err, 1, prefixLen) == prefix
			then string.sub(err, prefixLen + 1)
			else err
		local padIdx = string.match(rest, "^pads%[(%d+)%]")
		if padIdx then
			local n = tonumber(padIdx)
			if n then
				skip.pads[n] = true
			end
			continue
		end
		local wayIdx = string.match(rest, "^ways%[(%d+)%]")
		if wayIdx then
			local n = tonumber(wayIdx)
			if n then
				skip.ways[n] = true
			end
			continue
		end
		local wName, wSeg = string.match(rest, "^way:([^%[]+)%[(%d+)%]")
		if wName and wSeg then
			skip.waySegs[wName .. "#" .. wSeg] = true
			continue
		end
		local bedIdx = string.match(rest, "^plantingBeds%[(%d+)%]")
		if bedIdx then
			local n = tonumber(bedIdx)
			if n then
				skip.beds[n] = true
			end
			continue
		end
		local rowIdx = string.match(rest, "^parkingRows%[(%d+)%]")
		if rowIdx then
			local n = tonumber(rowIdx)
			if n then
				skip.rows[n] = true
			end
			continue
		end
		local itemKey = string.match(rest, "^([^%s]+#%d+)")
		if itemKey then
			skip.items[itemKey] = true
		end
	end
	return skip
end

-- 1) 단지 바닥 패드
local function buildPads(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	skip: ValidationSkips
)
	for padIdx, pad in site.pads do
		if skip.pads[padIdx] then
			continue
		end
		local cx, cz = pad.center[1], pad.center[2]
		if not DistrictBounds.contains(cx, cz, 1) then
			continue
		end
		local role, col, mat, topY =
			"ParkingLotAsphalt", COLORS.asphalt, Enum.Material.Asphalt, PAD_Y
		if pad.kind == "paving" then
			role, col, mat, topY = "PlazaPaving", COLORS.paving, Enum.Material.Pavement, WALK_Y
		elseif pad.kind == "concrete" then
			role, col, mat, topY =
				"YardConcrete", COLORS.concrete, Enum.Material.Concrete, PAD_Y + 0.01
		elseif pad.kind == "grass" then
			role, col, mat, topY = "YardGrass", COLORS.grass, Enum.Material.Grass, PAD_Y + 0.01
		elseif pad.kind == "soil" then
			role, col, mat, topY = "YardDirt", COLORS.soil, Enum.Material.Ground, PAD_Y + 0.01
		elseif pad.kind == "rubber" then
			role, col, mat, topY = "PlaygroundRubber", COLORS.rubber, Enum.Material.Plastic, WALK_Y
		end
		Util.part(ctx, parent, role, {
			size = Vector3.new(pad.size[1], topY + 0.04, pad.size[2]),
			cf = Util.frameYaw(Vector3.new(cx, (topY - 0.04) * 0.5, cz), pad.yawDeg),
			color = col,
			material = mat,
			collide = true,
		})
	end
end

-- 연석이 다른 차로(또는 같은 차로의 다른 구간) 위에 놓이는 자리인가
local function onDrive(site: Types.SiteSpec, x: number, z: number, way: any, seg: number): boolean
	for _, other in site.ways do
		if other.kind ~= "walkway" then
			for i = 1, #other.points - 1 do
				if other ~= way or i ~= seg then
					local a, b = other.points[i], other.points[i + 1]
					local dx, dz = b[1] - a[1], b[2] - a[2]
					local len2 = dx * dx + dz * dz
					if len2 > 0.04 then
						local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / len2, 0, 1)
						local ex, ez = x - (a[1] + dx * t), z - (a[2] + dz * t)
						local half = other.widthM * 0.5 - 0.02
						if ex * ex + ez * ez < half * half then
							return true
						end
					end
				end
			end
		end
	end
	return false
end

-- 주차장 아스팔트와 맞닿은 자리(실제로는 한 장으로 이어진 마당이라 연석이 없다)
local function besideLot(site: Types.SiteSpec, x: number, z: number, reach: number): boolean
	for _, pad in site.pads do
		if
			pad.kind ~= "paving"
			and pad.kind ~= "concrete"
			and pad.kind ~= "grass"
			and pad.kind ~= "soil"
			and pad.kind ~= "rubber"
		then
			local q = Util.frameYaw(Vector3.new(pad.center[1], 0, pad.center[2]), pad.yawDeg)
				:PointToObjectSpace(Vector3.new(x, 0, z))
			if
				math.abs(q.X) < pad.size[1] * 0.5 + reach
				and math.abs(q.Z) < pad.size[2] * 0.5 + reach
			then
				return true
			end
		end
	end
	return false
end

-- 2) 공도 접속 내부 순환 차로 & 보행로
local function buildWays(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	skip: ValidationSkips
)
	for wayIdx, way in site.ways do
		if skip.ways[wayIdx] then
			continue
		end
		local pts = way.points
		if #pts < 2 then
			continue
		end
		local isWalk = way.kind == "walkway"
		local topY = if isWalk then WALK_Y else DRIVE_Y
		local thick = topY + 0.04
		local role = if isWalk then "SiteWalkway" else "SiteDriveway"
		local col = if isWalk then COLORS.paving else COLORS.driveAsphalt
		local mat = if isWalk then Enum.Material.Pavement else Enum.Material.Asphalt

		local totalLen = 0
		local segLens: { number } = {}
		for i = 1, #pts - 1 do
			if skip.waySegs[way.name .. "#" .. tostring(i)] then
				segLens[i] = 0
				continue
			end
			local a = Vector3.new(pts[i][1], 0, pts[i][2])
			local b = Vector3.new(pts[i + 1][1], 0, pts[i + 1][2])
			local l = (b - a).Magnitude
			segLens[i] = l
			totalLen += l
		end

		for i = 1, #pts - 1 do
			if skip.waySegs[way.name .. "#" .. tostring(i)] then
				continue
			end
			local a = Vector3.new(pts[i][1], 0, pts[i][2])
			local b = Vector3.new(pts[i + 1][1], 0, pts[i + 1][2])
			local len = segLens[i]
			if len < 0.2 then
				continue
			end
			local dir = (b - a) / len
			local mid = (a + b) * 0.5
			if not DistrictBounds.contains(mid.X, mid.Z, 1) then
				continue
			end
			Util.part(ctx, parent, role, {
				size = Vector3.new(way.widthM, thick, len + way.widthM * 0.35),
				cf = Util.frame(Vector3.new(mid.X, topY - thick * 0.5, mid.Z), dir),
				color = col,
				material = mat,
				collide = true,
			})
			-- 연결부 매끄러운 원형 교차 접합(사각 틈 제거)
			if i > 1 then
				Util.part(ctx, parent, role, {
					size = Vector3.new(thick, way.widthM, way.widthM),
					cf = Util.upright(Vector3.new(a.X, topY - thick * 0.5, a.Z)),
					color = col,
					material = mat,
					shape = Enum.PartType.Cylinder,
					collide = true,
				})
			end
			-- 양측 연석
			if way.curbs then
				local rv = Util.right(dir)
				for _, side in { -1, 1 } do
					local cp = mid + rv * (side * (way.widthM * 0.5 + 0.09))
					if not insideAnyBuilding(site.buildings, cp.X, cp.Z, 0.2) then
						-- 갈림길에서는 연석을 끊어 차로를 가로막지 않는다
						local steps = math.max(1, math.ceil(len / 0.5))
						local open: number? = nil
						for k = 0, steps do
							local s = (k + 0.5) * len / steps
							local at = cp + dir * (s - len * 0.5)
							local free = k < steps
								and not onDrive(site, at.X, at.Z, way, i)
								and not besideLot(site, at.X, at.Z, if isWalk then 0.2 else 3.4)
							if free and not open then
								open = k * len / steps
							elseif not free and open then
								local from, to = open :: number, k * len / steps
								open = nil
								if to - from > 0.6 then
									local c = cp + dir * ((from + to) * 0.5 - len * 0.5)
									Util.part(ctx, parent, "SiteCurb", {
										size = Vector3.new(0.18, 0.16, to - from),
										cf = Util.frame(Vector3.new(c.X, topY + 0.04, c.Z), dir),
										color = COLORS.curb,
										material = Enum.Material.Granite,
										collide = true,
									})
								end
							end
						end
					end
				end
			end
			-- 단지 차로 노면 주행 화살표(↑): 긴 직선 구간 24m 간격 1매(저파트 고시인성)
			if not isWalk and len >= 14.0 then
				local arrowCount = math.clamp(math.floor(len / 24.0), 1, 3)
				for ai = 1, arrowCount do
					local frac = ai / (arrowCount + 1)
					local ap = a:Lerp(b, frac)
					if
						DistrictBounds.contains(ap.X, ap.Z, 2)
						and not insideAnyBuilding(site.buildings, ap.X, ap.Z, 1.5)
					then
						local arrowPlate = Util.part(ctx, parent, "DriveLaneArrow", {
							size = Vector3.new(1.15, 0.004, 2.2),
							cf = Util.frame(Vector3.new(ap.X, topY + 0.008, ap.Z), dir),
							color = COLORS.lineWhite,
							material = Enum.Material.SmoothPlastic,
							transparency = 1,
							tag = Util.TAG_MID,
						})
						if arrowPlate then
							Util.label(
								arrowPlate,
								"↑",
								COLORS.lineWhite,
								Enum.NormalId.Top,
								Vector2.new(96, 144)
							)
						end
					end
				end
			end
		end

		-- 단지 내 과속방지턱(황·흑 교차 띠)
		if not isWalk and way.speedBumps and totalLen > 6 then
			for _, frac in way.speedBumps do
				local targetS = math.clamp(frac, 0.05, 0.95) * totalLen
				local acc = 0
				for i = 1, #segLens do
					if acc + segLens[i] >= targetS then
						local t = (targetS - acc) / math.max(segLens[i], 0.01)
						local a = Vector3.new(pts[i][1], 0, pts[i][2])
						local b = Vector3.new(pts[i + 1][1], 0, pts[i + 1][2])
						local dir = (b - a).Unit
						local p = a:Lerp(b, t)
						local rv = Util.right(dir)
						local stripes = 6
						local sw = (way.widthM - 0.4) / stripes
						for si = 1, stripes do
							local off = -(way.widthM - 0.4) * 0.5 + sw * (si - 0.5)
							local sp = p + rv * off
							Util.part(ctx, parent, "SpeedBump", {
								size = Vector3.new(sw - 0.02, 0.08, 1.4),
								cf = Util.frame(Vector3.new(sp.X, topY + 0.03, sp.Z), dir),
								color = if si % 2 == 1 then COLORS.bumpYellow else COLORS.bumpBlack,
								material = Enum.Material.SmoothPlastic,
								collide = false,
							})
						end
						break
					end
					acc += segLens[i]
				end
			end
		end
	end
end

-- 3) 2.5×5.0m 지상 주차장(구획선·장애인/전기차·구획번호·차막이·주차 차량)
local LOT_LAMP_EVERY = 8
local LOT_LAMP_H = 5.2
local LAMP_POST = Color3.fromRGB(62, 66, 70)

local function buildLotLamp(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	at: Vector3,
	faceDir: Vector3
)
	if
		insideAnyBuilding(site.buildings, at.X, at.Z, 1.6)
		or not DistrictBounds.contains(at.X, at.Z, 1)
	then
		return
	end
	Util.part(ctx, parent, "LotLampPost", {
		size = Vector3.new(0.14, LOT_LAMP_H, 0.14),
		cf = CFrame.new(at.X, LOT_LAMP_H / 2, at.Z),
		color = LAMP_POST,
		material = Enum.Material.Metal,
		collide = true,
	})
	local head = at + faceDir * 0.75
	Util.part(ctx, parent, "LotLampArm", {
		size = Vector3.new(0.3, 0.09, 1.7),
		cf = Util.frame(Vector3.new(head.X, LOT_LAMP_H, head.Z), faceDir),
		color = LAMP_POST,
		material = Enum.Material.Metal,
	})
	local lensAt = at + faceDir * 1.15
	local lens = Util.part(ctx, parent, "LotLampLens", {
		size = Vector3.new(0.24, 0.05, 0.75),
		cf = Util.frame(Vector3.new(lensAt.X, LOT_LAMP_H - 0.07, lensAt.Z), faceDir),
		color = Color3.fromRGB(255, 240, 214),
		material = Enum.Material.SmoothPlastic,
	})
	if lens then
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 152, 15, 1.9, Color3.fromRGB(255, 240, 214))
	end
end

-- 한국 아파트 지상 주차장 실제 10종 차종 분포(장애인·전기차 구획은 승용·SUV·경차만 배정)
local function pickApartmentVehicleKind(
	bayRng: Random,
	passengerOnly: boolean
): Vehicles.VehicleKind
	local u = bayRng:NextNumber()
	if passengerOnly then
		if u < 0.36 then
			return "sedan"
		elseif u < 0.62 then
			return "suv"
		elseif u < 0.80 then
			return "crossover"
		elseif u < 0.92 then
			return "compact"
		else
			return "compact_box"
		end
	end
	if u < 0.27 then
		return "sedan"
	elseif u < 0.49 then
		return "suv"
	elseif u < 0.62 then
		return "crossover"
	elseif u < 0.73 then
		return "compact"
	elseif u < 0.80 then
		return "compact_box"
	elseif u < 0.87 then
		return "van"
	elseif u < 0.91 then
		return "taxi"
	elseif u < 0.95 then
		return "porter"
	elseif u < 0.98 then
		return "cargo_box"
	else
		return "shuttle"
	end
end

-- 한국형 고무·콘크리트 차막이 위 노란 반사 띠 2줄(추가 파트 0건, SurfaceGui 활용)
local function addWheelStopStripes(stopPart: BasePart)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "WheelStopStripes"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(160, 24)
	sg.LightInfluence = 0.65
	sg.AlwaysOnTop = false
	sg.Parent = stopPart
	for _, xScale in { 0.16, 0.66 } do
		local stripe = Instance.new("Frame")
		stripe.BackgroundColor3 = COLORS.bumpYellow
		stripe.BorderSizePixel = 0
		stripe.Position = UDim2.fromScale(xScale, 0.12)
		stripe.Size = UDim2.fromScale(0.18, 0.76)
		stripe.Parent = sg
	end
end

local function countBaseParts(inst: Instance): number
	local n = if inst:IsA("BasePart") then 1 else 0
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local function buildParkingRows(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	_rng: Random,
	skip: ValidationSkips
): (number, number)
	local baysBuilt = 0
	local carsBuilt = 0
	local groundY = PAD_Y + 0.008

	for rowIdx, row in site.parkingRows do
		if skip.rows[rowIdx] then
			continue
		end
		local bw = row.bayWidthM or 2.5
		local bd = row.bayDepthM or 5.0
		local fill = if row.fillRate ~= nil then row.fillRate else 0.65
		local startNum = row.startNumber or 1
		local wheelStops = row.wheelStops ~= false

		local rad = math.rad(row.yawDeg)
		local rowCF = CFrame.new(row.origin[1], 0, row.origin[2]) * CFrame.Angles(0, rad, 0)
		local along = rowCF.RightVector -- +X: 구획 진행 방향(항상 동쪽 전개)
		local fSign = if row.facingSign == -1 then -1 else 1
		local faceDir = (rowCF.LookVector * -1) * fSign -- +Z_local * facingSign: 차량 전면(차로 방향)

		local skippedAnyInRow = false
		local validInRow = 0
		for k = 1, row.count do
			if skip.items[row.name .. "#" .. tostring(k)] then
				skippedAnyInRow = true
			else
				validInRow += 1
			end
		end
		if validInRow == 0 then
			continue
		end

		-- 구획열 바닥 아스팔트 패드 보장(인접 바닥이 비어 있어도 항상 아스팔트 위)
		local spanW = row.count * bw
		local rowCenter = (rowCF * CFrame.new((row.count - 1) * bw * 0.5, 0, 0)).Position
		if not skippedAnyInRow then
			if DistrictBounds.contains(rowCenter.X, rowCenter.Z, 1) then
				Util.part(ctx, parent, "ParkingLotAsphalt", {
					size = Vector3.new(spanW + 0.8, PAD_Y + 0.04, bd + 0.6),
					cf = CFrame.new(rowCenter.X, (PAD_Y - 0.04) * 0.5, rowCenter.Z)
						* CFrame.Angles(0, rad, 0),
					color = COLORS.asphalt,
					material = Enum.Material.Asphalt,
					collide = true,
				})
			end

			-- 뒤쪽 경계선(통짜 1파트로 파트 절약)
			local backPos = rowCenter - faceDir * (bd * 0.5 - 0.08)
			Util.part(ctx, parent, "ParkingLine", {
				size = Vector3.new(spanW + 0.12, 0.012, 0.12),
				cf = CFrame.new(backPos.X, groundY, backPos.Z) * CFrame.Angles(0, rad, 0),
				color = COLORS.lineWhite,
				material = Enum.Material.SmoothPlastic,
			})
		end

		local consecutiveCars = 0
		for k = 1, row.count do
			if skip.items[row.name .. "#" .. tostring(k)] then
				consecutiveCars = 0
				continue
			end
			local bayCenter = (rowCF * CFrame.new((k - 1) * bw, 0, 0)).Position
			if
				not DistrictBounds.contains(bayCenter.X, bayCenter.Z, 2)
				or insideAnyBuilding(site.buildings, bayCenter.X, bayCenter.Z, 1.8)
			then
				continue
			end
			if skippedAnyInRow then
				Util.part(ctx, parent, "ParkingLotAsphalt", {
					size = Vector3.new(bw + 0.2, PAD_Y + 0.04, bd + 0.6),
					cf = CFrame.new(bayCenter.X, (PAD_Y - 0.04) * 0.5, bayCenter.Z)
						* CFrame.Angles(0, rad, 0),
					color = COLORS.asphalt,
					material = Enum.Material.Asphalt,
					collide = true,
				})
				local bayBackPos = bayCenter - faceDir * (bd * 0.5 - 0.08)
				Util.part(ctx, parent, "ParkingLine", {
					size = Vector3.new(bw + 0.12, 0.012, 0.12),
					cf = CFrame.new(bayBackPos.X, groundY, bayBackPos.Z) * CFrame.Angles(0, rad, 0),
					color = COLORS.lineWhite,
					material = Enum.Material.SmoothPlastic,
				})
			end

			local isAccessible = hasIndex(row.accessibleBays, k)
			local isEv = hasIndex(row.evBays, k)
			local lineCol = if isAccessible
				then COLORS.lineBlue
				elseif isEv then COLORS.lineEvGreen
				else COLORS.lineWhite

			-- 왼쪽 구획선(및 마지막 구획 오른쪽 구획선, 실측 13cm 백색 도료)
			local leftP = bayCenter - along * (bw * 0.5)
			Util.part(ctx, parent, "ParkingLine", {
				size = Vector3.new(0.13, 0.014, bd),
				cf = CFrame.new(leftP.X, groundY, leftP.Z) * CFrame.Angles(0, rad, 0),
				color = lineCol,
				material = Enum.Material.SmoothPlastic,
			})
			if k == row.count then
				local rightP = bayCenter + along * (bw * 0.5)
				Util.part(ctx, parent, "ParkingLine", {
					size = Vector3.new(0.13, 0.014, bd),
					cf = CFrame.new(rightP.X, groundY, rightP.Z) * CFrame.Angles(0, rad, 0),
					color = lineCol,
					material = Enum.Material.SmoothPlastic,
				})
			end

			-- 장애인/전기차 전용 노면 색 패드 + 선명한 한국형 전용 표식(추가 파트 0건)
			if isAccessible or isEv then
				local padPart = Util.part(
					ctx,
					parent,
					if isAccessible then "ParkingBayBlue" else "ParkingBayEv",
					{
						size = Vector3.new(bw - 0.26, 0.008, bd - 0.26),
						cf = CFrame.new(bayCenter.X, groundY - 0.001, bayCenter.Z)
							* CFrame.Angles(0, rad, 0),
						color = if isAccessible
							then Color3.fromRGB(48, 106, 178)
							else Color3.fromRGB(48, 138, 84),
						material = Enum.Material.SmoothPlastic,
						transparency = 0.18,
					}
				)
				if padPart then
					Util.label(
						padPart,
						if isAccessible then "장애인" else "전기차",
						COLORS.lineWhite,
						Enum.NormalId.Top,
						Vector2.new(128, 104)
					)
				end
			end

			-- 구획 번호(노면 진입부 표기, 근거리)
			local numPos = bayCenter + faceDir * (bd * 0.36)
			local numPlate = Util.part(ctx, parent, "ParkingBayNumber", {
				size = Vector3.new(0.65, 0.004, 0.55),
				cf = Util.frame(Vector3.new(numPos.X, groundY + 0.004, numPos.Z), -faceDir),
				color = COLORS.lineWhite,
				material = Enum.Material.SmoothPlastic,
				transparency = 1,
				tag = Util.TAG_NEAR,
			})
			if numPlate then
				Util.label(
					numPlate,
					tostring(startNum + k - 1),
					COLORS.lineWhite,
					Enum.NormalId.Top,
					Vector2.new(96, 80)
				)
			end

			-- 주차장 보안등: 여덟 칸마다 뒤쪽 경계선 위에 하나(밤에 차로와 차를 비춘다)
			if k % LOT_LAMP_EVERY == 4 or (row.count < 4 and k == 1) then
				buildLotLamp(
					ctx,
					parent,
					site,
					bayCenter + along * (bw * 0.5) - faceDir * (bd * 0.5 + 0.1),
					faceDir
				)
			end

			-- 한국형 고무·콘크리트 차막이(뒤쪽 0.92m 안쪽, 노란 반사 띠 포함)
			if wheelStops then
				local stopP = bayCenter - faceDir * (bd * 0.5 - 0.92)
				local stopPart = Util.part(ctx, parent, "WheelStop", {
					size = Vector3.new(1.68, 0.11, 0.16),
					cf = CFrame.new(stopP.X, PAD_Y + 0.055, stopP.Z) * CFrame.Angles(0, rad, 0),
					color = COLORS.wheelStop,
					material = Enum.Material.Concrete,
					collide = true,
					tag = Util.TAG_MID,
				})
				if stopPart then
					addWheelStopStripes(stopPart)
				end
			end

			baysBuilt += 1

			-- 주차 차량: 한국 아파트 10종 실제 차종(sedan/suv/crossover/compact/compact_box/van/taxi/porter/cargo_box/shuttle)
			-- Vehicles.parkedVehicle 공용 API 를 사용해 차종별 실사 도색·트림(택시 갓등·탑차 적재함·학원차 띠)을 보존한다.
			local baySeed = Util.hash(ctx.seed, "bay", site.id, rowIdx * 97 + k * 31)
			local bayRng = Random.new(baySeed)
			local roll = bayRng:NextNumber()
			local wantCar = roll < fill and consecutiveCars < 4
			if wantCar then
				consecutiveCars += 1
				local kind = pickApartmentVehicleKind(bayRng, isAccessible or isEv)
				local spec = Vehicles.TYPES[kind] or Vehicles.TYPES.sedan
				local reversePark = bayRng:NextNumber() < 0.78
				local facing = if reversePark then faceDir else -faceDir
				-- 구획 폭·깊이 내 자연스러운 실제 주차 오차(대형 승합·탑차는 앞뒤 여유 보정해 차로 침범 방지)
				local maxAlong = math.max(0.06, (bw - spec.W) * 0.28)
				local jitterAlong = (bayRng:NextNumber() - 0.5) * 2 * math.min(0.18, maxAlong)
				local maxDepth = math.max(0.06, (bd - spec.L) * 0.35)
				local jitterDepth = (bayRng:NextNumber() - 0.5) * 2 * math.min(0.22, maxDepth)
				local jitterYaw = math.rad((bayRng:NextNumber() - 0.5) * 7.0)
				local cFacing = (CFrame.Angles(0, jitterYaw, 0) * facing).Unit
				local carPos = bayCenter + along * jitterAlong + faceDir * (0.12 + jitterDepth)
				local posStuds = Vector3.new(carPos.X, PAD_Y, carPos.Z) * SPM
				local lookStuds = Vector3.new(carPos.X + cFacing.X, PAD_Y, carPos.Z + cFacing.Z)
					* SPM
				local carModel = Vehicles.parkedVehicle(
					kind,
					baySeed,
					CFrame.lookAt(posStuds, lookStuds),
					parent,
					3
				)
				local addedParts = countBaseParts(carModel)
				if addedParts > 0 then
					ctx.total += addedParts
					carsBuilt += 1
				end
			else
				consecutiveCars = 0
			end
		end
	end

	return baysBuilt, carsBuilt
end

-- 4) 단지 조경 화단(경계석 + 잔디/흙 + 3수령 수목 + 유기적 생울타리 + 발치 잡초)
local function buildPlantingBeds(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	rng: Random,
	skip: ValidationSkips
)
	local hc = SeasonSpec.HEDGE_COLORS
	for bedIdx, bed in site.plantingBeds do
		if skip.beds[bedIdx] then
			continue
		end
		local cx, cz = bed.center[1], bed.center[2]
		if not DistrictBounds.contains(cx, cz, 2) then
			continue
		end
		local w, d = bed.size[1], bed.size[2]
		local cf = Util.frameYaw(Vector3.new(cx, 0, cz), bed.yawDeg)

		-- 화단 흙/잔디 바닥
		Util.part(ctx, parent, "SitePlantingSoil", {
			size = Vector3.new(w, 0.22, d),
			cf = cf * CFrame.new(0, 0.11, 0),
			color = hc.soil,
			material = Enum.Material.Ground,
			collide = true,
		})
		Util.part(ctx, parent, "SitePlantingGrass", {
			size = Vector3.new(math.max(0.5, w - 0.3), 0.04, math.max(0.5, d - 0.3)),
			cf = cf * CFrame.new(0, 0.23, 0),
			color = COLORS.grass,
			material = Enum.Material.Grass,
			collide = false,
		})

		-- 화강석 화단 경계석 4변
		if bed.curb ~= false then
			local edgeSpecs = {
				{ sz = Vector3.new(w + 0.18, 0.28, 0.16), off = Vector3.new(0, 0.14, d * 0.5) },
				{ sz = Vector3.new(w + 0.18, 0.28, 0.16), off = Vector3.new(0, 0.14, -d * 0.5) },
				{ sz = Vector3.new(0.16, 0.28, d + 0.18), off = Vector3.new(w * 0.5, 0.14, 0) },
				{ sz = Vector3.new(0.16, 0.28, d + 0.18), off = Vector3.new(-w * 0.5, 0.14, 0) },
			}
			for _, es in edgeSpecs do
				Util.part(ctx, parent, "SitePlanterCurb", {
					size = es.sz,
					cf = cf * CFrame.new(es.off),
					color = COLORS.curb,
					material = Enum.Material.Granite,
					collide = true,
				})
			end
		end

		-- 상록 회양목 생울타리(긴 축 따라 유기적 덩어리 배치)
		if bed.hedge then
			local longZ = d >= w
			local span = if longZ then d else w
			local count = math.max(2, math.floor(span / 2.6))
			local step = span / count
			for i = 1, count do
				local u = -span * 0.5 + (i - 0.5) * step
				local localPos = if longZ then Vector3.new(0, 0.55, u) else Vector3.new(u, 0.55, 0)
				local wp = (cf * CFrame.new(localPos)).Position
				local p = Util.part(ctx, parent, "SiteHedge", {
					size = if longZ
						then Vector3.new(
							math.min(w * 0.62, 1.35),
							0.78 + rng:NextNumber() * 0.18,
							step * 0.92
						)
						else Vector3.new(
							step * 0.92,
							0.78 + rng:NextNumber() * 0.18,
							math.min(d * 0.62, 1.35)
						),
					cf = CFrame.new(wp) * cf.Rotation,
					color = Util.lerpColor(if i % 2 == 0 then hc.mid else hc.shade, 0.08, rng),
					material = Enum.Material.Grass,
					collide = true,
					shadow = true,
				})
				if p then
					local m = Instance.new("SpecialMesh")
					m.MeshType = Enum.MeshType.Sphere
					m.Parent = p
				end
			end
		end

		-- 수목 식재(Nature/TreeBuilder)
		if bed.trees then
			for _, t in bed.trees do
				local wp = (cf * CFrame.new(t.dx, 0.22, t.dz)).Position
				if not insideAnyBuilding(site.buildings, wp.X, wp.Z, 2.2) then
					TreeBuilder.build(ctx, parent, t.species, wp, rng, {
						age = t.age :: any,
						detail = 3,
					})
				end
			end
		end

		-- 화단 경계 발치 초봄 풀포기
		local tuftP = (cf * CFrame.new(w * 0.45, 0.24, 0)).Position
		WallWeeds.tuft(ctx, parent, tuftP, 0.9, rng, 3)
	end
end

-- 5) 단지 경계 담장 & 펜스(갈색 장식 철제 펜스 / 석재 담장 / 녹색 메쉬 / 흰 피켓)
--    실내 상가(ShopFloor) 출입문·전면 앞(3.5m 이내)을 가로막는 구간은 자동 절개해 도보 진입을 보장한다.
type ShopClearBox = {
	fx: number,
	fz: number,
	rx: number,
	rz: number,
	zx: number,
	zz: number,
	uMin: number,
	uMax: number,
	vMin: number,
	vMax: number,
}

local function collectShopClearanceBoxes(district: Instance?): { ShopClearBox }
	local boxes: { ShopClearBox } = {}
	if not district then
		return boxes
	end
	for _, child in district:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local shopFloor = child:FindFirstChild("ShopFloor")
		if not (shopFloor and shopFloor:IsA("BasePart")) then
			continue
		end
		local body = child:FindFirstChild("Body") or shopFloor
		local mark = child:FindFirstChild("Storefront_1")
			or child:FindFirstChild("ShellFrontHeader")
			or child:FindFirstChild("EntranceDoorGlass")
		if not (body and body:IsA("BasePart") and mark and mark:IsA("BasePart")) then
			continue
		end
		local side = math.sign(body.CFrame:VectorToObjectSpace(mark.Position - body.Position).Z)
		if side == 0 then
			side = 1
		end
		local nVec = body.CFrame.ZVector * side
		local nLen = math.sqrt(nVec.X * nVec.X + nVec.Z * nVec.Z)
		if nLen < 1e-4 then
			continue
		end
		local zx, zz = nVec.X / nLen, nVec.Z / nLen
		local wM = body.Size.X / SPM
		local dM = body.Size.Z / SPM
		local bx = body.Position.X / SPM
		local bz = body.Position.Z / SPM
		table.insert(boxes, {
			fx = bx + zx * (dM * 0.5),
			fz = bz + zz * (dM * 0.5),
			rx = zz,
			rz = -zx,
			zx = zx,
			zz = zz,
			uMin = -wM * 0.5 - 0.6,
			uMax = wM * 0.5 + 0.6,
			vMin = -dM - 0.2,
			vMax = 3.5,
		})
	end
	return boxes
end

local function clipSegToShopBox(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	box: ShopClearBox
): (number?, number?)
	local dx, dz = bx - ax, bz - az
	local uA = (ax - box.fx) * box.rx + (az - box.fz) * box.rz
	local vA = (ax - box.fx) * box.zx + (az - box.fz) * box.zz
	local du = dx * box.rx + dz * box.rz
	local dv = dx * box.zx + dz * box.zz
	local t0, t1 = 0.0, 1.0
	local ps = { -du, du, -dv, dv }
	local qs = { uA - box.uMin, box.uMax - uA, vA - box.vMin, box.vMax - vA }
	for i = 1, 4 do
		local p, q = ps[i], qs[i]
		if math.abs(p) < 1e-9 then
			if q < 0 then
				return nil, nil
			end
		else
			local t = q / p
			if p < 0 then
				if t > t0 then
					t0 = t
				end
			else
				if t < t1 then
					t1 = t
				end
			end
			if t0 > t1 then
				return nil, nil
			end
		end
	end
	return t0, t1
end

local function openFenceSpans(a: Vector3, b: Vector3, shopBoxes: { ShopClearBox }): { { number } }
	local blocked: { { number } } = {}
	for _, box in shopBoxes do
		local t0, t1 = clipSegToShopBox(a.X, a.Z, b.X, b.Z, box)
		if t0 ~= nil and t1 ~= nil and t1 > t0 + 1e-4 then
			table.insert(blocked, { t0, t1 })
		end
	end
	if #blocked == 0 then
		return { { 0.0, 1.0 } }
	end
	table.sort(blocked, function(x, y)
		return x[1] < y[1]
	end)
	local open: { { number } } = {}
	local cur = 0.0
	for _, iv in blocked do
		if iv[1] > cur + 1e-4 then
			table.insert(open, { cur, iv[1] })
		end
		if iv[2] > cur then
			cur = iv[2]
		end
	end
	if cur < 1.0 - 1e-4 then
		table.insert(open, { cur, 1.0 })
	end
	return open
end

local function buildFences(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	shopBoxes: { ShopClearBox }
)
	for _, f in site.fences do
		local fullA = Vector3.new(f.a[1], 0, f.a[2])
		local fullB = Vector3.new(f.b[1], 0, f.b[2])
		local fullLen = (fullB - fullA).Magnitude
		if fullLen < 0.8 then
			continue
		end
		local spans = openFenceSpans(fullA, fullB, shopBoxes)
		for _, span in spans do
			local a = fullA:Lerp(fullB, span[1])
			local b = fullA:Lerp(fullB, span[2])
			local delta = b - a
			local len = delta.Magnitude
			if len < 0.8 then
				continue
			end
			local dir = delta / len
			local mid = (a + b) * 0.5
			local h = f.heightM or 1.4
			local baseH = 0.42

			-- 화강석 하부 기초
			Util.part(ctx, parent, "SiteFenceBase", {
				size = Vector3.new(0.28, baseH, len),
				cf = Util.frame(Vector3.new(mid.X, baseH * 0.5, mid.Z), dir),
				color = COLORS.stoneWall,
				material = Enum.Material.Granite,
				collide = true,
				shadow = true,
			})

			if f.style == "stone_wall" then
				Util.part(ctx, parent, "SiteStoneWall", {
					size = Vector3.new(0.26, h - baseH, len),
					cf = Util.frame(Vector3.new(mid.X, baseH + (h - baseH) * 0.5, mid.Z), dir),
					color = COLORS.stoneWall,
					material = Enum.Material.Concrete,
					collide = true,
					shadow = true,
				})
				Util.part(ctx, parent, "SiteStoneCoping", {
					size = Vector3.new(0.34, 0.09, len + 0.08),
					cf = Util.frame(Vector3.new(mid.X, h + 0.04, mid.Z), dir),
					color = COLORS.stoneCoping,
					material = Enum.Material.Slate,
				})
			else
				local railCol = if f.style == "brown_ornate"
					then COLORS.brownFence
					elseif f.style == "mesh_green" then COLORS.meshGreen
					else COLORS.whiteFence
				-- 투명 충돌 프록시 + 가로 레일 2단 + 2.4m 기둥(파트 예산 절약)
				Util.part(ctx, parent, "SiteFenceCollider", {
					size = Vector3.new(0.14, h - baseH, len),
					cf = Util.frame(Vector3.new(mid.X, baseH + (h - baseH) * 0.5, mid.Z), dir),
					color = railCol,
					material = Enum.Material.Metal,
					transparency = 1,
					collide = true,
				})
				for _, ry in { baseH + 0.14, h - 0.10 } do
					Util.part(ctx, parent, "SiteFenceRail", {
						size = Vector3.new(0.06, 0.06, len),
						cf = Util.frame(Vector3.new(mid.X, ry, mid.Z), dir),
						color = railCol,
						material = Enum.Material.Metal,
					})
				end
				local posts = math.max(2, math.floor(len / 2.4) + 1)
				for pi = 0, posts - 1 do
					local pp = a + dir * ((len * pi) / (posts - 1))
					Util.part(ctx, parent, "SiteFencePost", {
						size = Vector3.new(0.08, h - baseH + 0.06, 0.08),
						cf = Util.frame(Vector3.new(pp.X, baseH + (h - baseH) * 0.5, pp.Z), dir),
						color = railCol,
						material = Enum.Material.Metal,
					})
				end
				-- 중간 살대(0.6m 간격 — 2m 근거리에서도 철제 펜스로 또렷이 읽히면서 저파트 유지)
				local bars = math.max(1, math.floor(len / 0.65))
				for bi = 1, bars - 1 do
					local bp = a + dir * ((len * bi) / bars)
					Util.part(ctx, parent, "SiteFenceBar", {
						size = Vector3.new(0.035, h - baseH - 0.12, 0.035),
						cf = Util.frame(Vector3.new(bp.X, baseH + (h - baseH) * 0.5, bp.Z), dir),
						color = railCol,
						material = Enum.Material.Metal,
						tag = Util.TAG_NEAR,
					})
				end
			end
		end
	end
end

-- 6) 단지 출입구 문주 + 차단기 + 경비실
local function buildGates(ctx: Util.Ctx, parent: Instance, site: Types.SiteSpec)
	for _, g in site.gates do
		local cf = Util.frameYaw(Vector3.new(g.pos[1], 0, g.pos[2]), g.yawDeg)
		local halfW = g.widthM * 0.5
		-- 양측 화강석 문주
		for _, sx in { -1, 1 } do
			Util.part(ctx, parent, "SiteGatePier", {
				size = Vector3.new(1.1, 3.6, 1.1),
				cf = cf * CFrame.new(sx * (halfW + 0.75), 1.8, 0),
				color = COLORS.gateStone,
				material = Enum.Material.Granite,
				collide = true,
				shadow = true,
			})
		end
		-- 문주 상단 간판 보(단지명)
		local beam = Util.part(ctx, parent, "SiteGateBeam", {
			size = Vector3.new(g.widthM + 2.8, 0.85, 0.7),
			cf = cf * CFrame.new(0, 3.85, 0),
			color = COLORS.gateAccent,
			material = Enum.Material.Concrete,
			shadow = true,
		})
		if beam and g.label ~= "" then
			Util.label(
				beam,
				g.label,
				Color3.fromRGB(246, 246, 242),
				Enum.NormalId.Front,
				Vector2.new(420, 96)
			)
			Util.label(
				beam,
				g.label,
				Color3.fromRGB(246, 246, 242),
				Enum.NormalId.Back,
				Vector2.new(420, 96)
			)
		end
		-- 차량 차단기(열린 상태 각도로 배치해 차량·보행 통행 방해 없음)
		if g.hasBarrierArm then
			Util.part(ctx, parent, "GateBarrierBox", {
				size = Vector3.new(0.42, 1.05, 0.36),
				cf = cf * CFrame.new(halfW - 0.1, 0.52, 0.5),
				color = Color3.fromRGB(224, 178, 38),
				material = Enum.Material.Metal,
				collide = true,
			})
			Util.part(ctx, parent, "GateBarrierArm", {
				size = Vector3.new(0.08, 2.8, 0.08),
				cf = cf * CFrame.new(halfW - 0.25, 2.2, 0.5) * CFrame.Angles(0, 0, math.rad(18)),
				color = COLORS.playRed,
				material = Enum.Material.Metal,
			})
		end
		-- 경비실
		if g.hasGuardHouse then
			local gcf = cf * CFrame.new(-(halfW + 2.8), 0, 1.8)
			Util.part(ctx, parent, "GuardHouseBody", {
				size = Vector3.new(3.2, 2.6, 2.6),
				cf = gcf * CFrame.new(0, 1.3, 0),
				color = COLORS.guardBody,
				material = Enum.Material.Concrete,
				collide = true,
				shadow = true,
			})
			Util.part(ctx, parent, "GuardHouseRoof", {
				size = Vector3.new(3.6, 0.24, 3.0),
				cf = gcf * CFrame.new(0, 2.72, 0),
				color = COLORS.guardRoof,
				material = Enum.Material.Metal,
				shadow = true,
			})
			Util.part(ctx, parent, "GuardHouseWindow", {
				size = Vector3.new(2.2, 1.05, 0.12),
				cf = gcf * CFrame.new(0, 1.55, 1.3),
				color = Color3.fromRGB(54, 72, 86),
				material = Enum.Material.Glass,
				transparency = 0.25,
			})
		end
	end
end

-- 7) 부속 시설(어린이놀이터·분리수거장·자전거 거치대·동 현관 광장·쉼터)
local function buildAmenities(
	ctx: Util.Ctx,
	parent: Instance,
	site: Types.SiteSpec,
	skip: ValidationSkips
)
	for amIdx, am in site.amenities do
		if skip.items[am.kind .. "#" .. tostring(amIdx)] then
			continue
		end
		local cf = Util.frameYaw(Vector3.new(am.pos[1], 0, am.pos[2]), am.yawDeg)
		local w = if am.size then am.size[1] else 6.0
		local d = if am.size then am.size[2] else 4.0

		if am.kind == "playground" then
			-- 탄성 고무 안전바닥 + 테두리
			Util.part(ctx, parent, "PlaygroundRubber", {
				size = Vector3.new(w, 0.10, d),
				cf = cf * CFrame.new(0, 0.05, 0),
				color = COLORS.rubber,
				material = Enum.Material.Plastic,
				collide = true,
			})
			Util.part(ctx, parent, "PlaygroundBorder", {
				size = Vector3.new(w + 0.5, 0.14, d + 0.5),
				cf = cf * CFrame.new(0, 0.04, 0),
				color = COLORS.rubberBorder,
				material = Enum.Material.Concrete,
				collide = true,
			})
			-- 조합놀이대(지붕 + 플랫폼 + 노란 미끄럼틀 — shot 15 관측)
			Util.part(ctx, parent, "PlayTowerDeck", {
				size = Vector3.new(2.2, 0.18, 2.2),
				cf = cf * CFrame.new(-1.5, 1.6, 0),
				color = COLORS.playBlue,
				material = Enum.Material.SmoothPlastic,
				collide = true,
				shadow = true,
			})
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					Util.part(ctx, parent, "PlayTowerPost", {
						size = Vector3.new(0.14, 3.2, 0.14),
						cf = cf * CFrame.new(-1.5 + sx * 0.95, 1.6, sz * 0.95),
						color = COLORS.playRed,
						material = Enum.Material.Metal,
						collide = true,
					})
				end
			end
			Util.part(ctx, parent, "PlayTowerRoof", {
				size = Vector3.new(2.6, 0.45, 2.6),
				cf = cf * CFrame.new(-1.5, 3.35, 0),
				color = COLORS.playRed,
				material = Enum.Material.Plastic,
				shadow = true,
			})
			Util.part(ctx, parent, "PlaySlide", {
				size = Vector3.new(0.85, 0.14, 3.4),
				cf = cf * CFrame.new(-1.5, 0.92, 2.35) * CFrame.Angles(math.rad(28), 0, 0),
				color = COLORS.slideYellow,
				material = Enum.Material.SmoothPlastic,
				collide = true,
				shadow = true,
			})
			-- 그네 2연
			for _, sx in { -1, 1 } do
				Util.part(ctx, parent, "SwingFramePost", {
					size = Vector3.new(0.12, 2.5, 0.12),
					cf = cf * CFrame.new(2.6 + sx * 1.6, 1.25, -1.2),
					color = COLORS.playBlue,
					material = Enum.Material.Metal,
					collide = true,
				})
			end
			Util.part(ctx, parent, "SwingFrameBar", {
				size = Vector3.new(3.5, 0.12, 0.12),
				cf = cf * CFrame.new(2.6, 2.5, -1.2),
				color = COLORS.playBlue,
				material = Enum.Material.Metal,
			})
			-- 벤치 2개
			for _, bx in { -3.2, 3.2 } do
				Util.part(ctx, parent, "ParkBench", {
					size = Vector3.new(1.8, 0.45, 0.55),
					cf = cf * CFrame.new(bx, 0.28, d * 0.40),
					color = COLORS.woodBench,
					material = Enum.Material.Wood,
					collide = true,
				})
			end
		elseif am.kind == "waste_shelter" then
			-- 재활용 분리수거장(콘크리트 바닥 + 강재 지붕 + 4종 분리수거함)
			Util.part(ctx, parent, "WastePad", {
				size = Vector3.new(w, 0.10, d),
				cf = cf * CFrame.new(0, 0.05, 0),
				color = COLORS.concrete,
				material = Enum.Material.Concrete,
				collide = true,
			})
			Util.part(ctx, parent, "WasteRoof", {
				size = Vector3.new(w + 0.3, 0.12, d + 0.3),
				cf = cf * CFrame.new(0, 2.35, 0),
				color = COLORS.guardRoof,
				material = Enum.Material.Metal,
				shadow = true,
			})
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					Util.part(ctx, parent, "WastePost", {
						size = Vector3.new(0.10, 2.3, 0.10),
						cf = cf * CFrame.new(sx * (w * 0.46), 1.15, sz * (d * 0.44)),
						color = COLORS.steel,
						material = Enum.Material.Metal,
					})
				end
			end
			local binCols = {
				Color3.fromRGB(58, 118, 178), -- 플라스틱
				Color3.fromRGB(72, 134, 78), -- 종이
				Color3.fromRGB(214, 168, 48), -- 캔/병
				Color3.fromRGB(118, 122, 126), -- 일반
			}
			for bi, bc in binCols do
				local bx = -w * 0.34 + (bi - 1) * (w * 0.23)
				Util.part(ctx, parent, "RecycleBin", {
					size = Vector3.new(0.75, 0.92, 0.72),
					cf = cf * CFrame.new(bx, 0.56, 0),
					color = bc,
					material = Enum.Material.Plastic,
					collide = true,
					tag = Util.TAG_NEAR,
				})
			end
		elseif am.kind == "bike_rack" then
			-- 아파트 자전거 거치대(지붕 캐노피 + 스틸 거치 바)
			Util.part(ctx, parent, "BikeRackPad", {
				size = Vector3.new(w, 0.08, d),
				cf = cf * CFrame.new(0, 0.04, 0),
				color = COLORS.paving,
				material = Enum.Material.Pavement,
			})
			Util.part(ctx, parent, "BikeRackRoof", {
				size = Vector3.new(w + 0.2, 0.08, d + 0.2),
				cf = cf * CFrame.new(0, 2.15, 0),
				color = Color3.fromRGB(146, 172, 188),
				material = Enum.Material.Glass,
				transparency = 0.35,
			})
			for _, sx in { -1, 1 } do
				Util.part(ctx, parent, "BikeRackPost", {
					size = Vector3.new(0.09, 2.1, 0.09),
					cf = cf * CFrame.new(sx * (w * 0.44), 1.05, -d * 0.35),
					color = COLORS.steel,
					material = Enum.Material.Metal,
				})
			end
			local slots = math.max(3, math.floor(w / 0.75))
			for si = 1, slots do
				local rx = -w * 0.40 + (si - 0.5) * ((w * 0.80) / slots)
				Util.part(ctx, parent, "BikeRackLoop", {
					size = Vector3.new(0.05, 0.55, 0.65),
					cf = cf * CFrame.new(rx, 0.35, 0.1),
					color = COLORS.steel,
					material = Enum.Material.Metal,
					tag = Util.TAG_NEAR,
				})
			end
		elseif am.kind == "entrance_plaza" then
			Util.part(ctx, parent, "EntrancePlaza", {
				size = Vector3.new(w, 0.12, d),
				cf = cf * CFrame.new(0, 0.08, 0),
				color = COLORS.pavingPlaza,
				material = Enum.Material.Pavement,
				collide = true,
			})
			-- 출입구 볼라드 2기
			for _, sx in { -1, 1 } do
				Util.part(ctx, parent, "EntranceBollard", {
					size = Vector3.new(0.75, 0.16, 0.16),
					cf = cf
						* CFrame.new(sx * (w * 0.38), 0.50, d * 0.40)
						* CFrame.Angles(0, 0, math.rad(90)),
					color = COLORS.steel,
					material = Enum.Material.Metal,
					shape = Enum.PartType.Cylinder,
					collide = true,
					tag = Util.TAG_NEAR,
				})
			end
		elseif am.kind == "bench_court" then
			Util.part(ctx, parent, "BenchCourtPad", {
				size = Vector3.new(w, 0.10, d),
				cf = cf * CFrame.new(0, 0.06, 0),
				color = COLORS.pavingPlaza,
				material = Enum.Material.Pavement,
				collide = true,
			})
			for _, sz in { -1, 1 } do
				Util.part(ctx, parent, "ParkBench", {
					size = Vector3.new(2.0, 0.46, 0.55),
					cf = cf * CFrame.new(0, 0.32, sz * (d * 0.28)),
					color = COLORS.woodBench,
					material = Enum.Material.Wood,
					collide = true,
				})
			end
		end
	end
end

function ApartmentSite.buildOne(
	ctx: Util.Ctx,
	site: Types.SiteSpec,
	shopBoxes: { ShopClearBox }?
): (number, number, number)
	if type(site.id) ~= "string" or site.id == "" then
		warn("[ApartmentSite] skipping site with missing site.id")
		return 0, 0, 0
	end
	local ok, errs = Sites.validate(site)
	local skip = parseValidationSkips(site.id, errs)
	if not ok then
		for _, err in errs do
			warn("[ApartmentSite] skipping invalid item in " .. site.id .. ": " .. err)
		end
	end
	local before = ctx.total
	local model = Util.model("Site_" .. site.id, ctx.root)
	model:SetAttribute("siteId", site.id)
	model:SetAttribute("siteName", site.name)
	model:SetAttribute("verified", site.verified)
	model:SetAttribute("season", SeasonSpec.SEASON)
	model:SetAttribute("LOD", "near")

	local rng = Util.rng(ctx, "site", site.id)
	local clearBoxes = shopBoxes or collectShopClearanceBoxes(ctx.root.Parent)
	buildPads(ctx, model, site, skip)
	buildWays(ctx, model, site, skip)
	local bays, cars = buildParkingRows(ctx, model, site, rng, skip)
	buildPlantingBeds(ctx, model, site, rng, skip)
	buildFences(ctx, model, site, clearBoxes)
	buildGates(ctx, model, site)
	buildAmenities(ctx, model, site, skip)

	local parts = ctx.total - before
	model:SetAttribute("parts", parts)
	model:SetAttribute("parkingBays", bays)
	model:SetAttribute("parkedCars", cars)
	ctx.stats.siteBays = (ctx.stats.siteBays or 0) + bays
	ctx.stats.siteCars = (ctx.stats.siteCars or 0) + cars
	return parts, bays, cars
end

function ApartmentSite.buildAll(ctx: Util.Ctx): number
	local shopBoxes = collectShopClearanceBoxes(ctx.root.Parent)
	local totalParts = 0
	for _, site in Sites.ALL do
		local p = ApartmentSite.buildOne(ctx, site, shopBoxes)
		totalParts += p
	end
	return totalParts
end

return ApartmentSite
