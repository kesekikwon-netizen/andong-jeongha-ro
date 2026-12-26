--!strict
-- 거리 부속(스트리트스케이프) 디테일: 빗물받이 그레이팅 / 원형 주철 맨홀 / 주차금지 황색 점선 /
-- 한국형 지상 배전함(개폐기) / 횡단보도 탄력봉.
-- 가공선(Beam 처짐 전선)은 Streetscape/Utility.luau 가 실제 전주(Roadside PoleBody) 간 연결로 담당하므로
-- 여기서 공중에 뜨는 직선 막대(OverheadWire_*)는 생성하지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Street = require(script.Parent.Parent.Kits.Street)
local RoadIndex = require(script.Parent.Parent.Streetscape.RoadIndex)

local StreetscapeDetail = {}

local COLORS = {
	metal = Color3.fromRGB(118, 122, 128),
	iron = Color3.fromRGB(78, 78, 80),
	ironRing = Color3.fromRGB(64, 64, 66),
	yellow = Color3.fromRGB(218, 176, 58),
	orange = Color3.fromRGB(224, 92, 32),
	white = Color3.fromRGB(232, 232, 226),
	cabinet = Color3.fromRGB(108, 114, 112),
	cabinetDark = Color3.fromRGB(68, 72, 74),
	plinth = Color3.fromRGB(168, 166, 160),
	rubber = Color3.fromRGB(36, 38, 40),
}

local CENTER_CLEAR = 0.5
local CENTER_KEEPOUT = 0.6
local MAX_PARTS_PER_STREET = 220

function StreetscapeDetail.attach(parent: Instance, street: any, profile: any): number
	Street.ensureMaterials()
	local prof = if profile then profile else {}
	local level = if typeof(prof.detailLevel) == "number" then prof.detailLevel else 0

	local vertical = street.vertical == true
	local rotationY: number = street.rotationY or 0
	local length: number = street.length
	local width: number = street.width
	local sw = street.sidewalk or 2
	local base = if vertical then (street.x or 0) else (street.z or 0)
	local center = if vertical then (street.zCenter or 0) else (street.xCenter or 0)
	local sName = tostring(street.name or "")
	local crossRaw = if vertical then street.crosswalkZ else street.crosswalkX
	local crossAlong = if typeof(crossRaw) == "number" then (crossRaw :: number) - center else nil

	local roads = Instance.new("Model")
	roads.Name = "StreetscapeParts"

	local count = 0

	local function blockedAt(lateral: number, along: number, sizeAlong: number): boolean
		if math.abs(lateral) < CENTER_KEEPOUT then
			return true
		end
		local cuts = street.cuts
		if cuts and cuts.side and math.abs(lateral) > width / 2 - 1.2 then
			local sideCuts = cuts.side[if lateral > 0 then 1 else -1]
			for _, c in sideCuts or {} do
				if along + sizeAlong / 2 > c[1] - 0.6 and along - sizeAlong / 2 < c[2] + 0.6 then
					return true
				end
			end
		end
		if
			math.abs(along) + sizeAlong / 2 > length / 2 + 0.05
			and math.abs(lateral) > width / 2 - 1.2
		then
			return true
		end
		return false
	end

	local function toPos(lateral: number, along: number, y: number): Vector3
		if vertical then
			return Vector3.new(base + lateral, y, center + along)
		end
		return Vector3.new(center + along, y, base + lateral)
	end

	local rotRad = math.rad(rotationY)
	local rotCos, rotSin = math.cos(rotRad), math.sin(rotRad)
	local pivotX = if vertical then base else center
	local pivotZ = if vertical then center else base
	local function insideSiteAt(lateral: number, along: number): boolean
		local p = toPos(lateral, along, 0)
		local dx, dz = p.X - pivotX, p.Z - pivotZ
		local wx = pivotX + dx * rotCos + dz * rotSin
		local wz = pivotZ - dx * rotSin + dz * rotCos
		return RoadIndex.isInsideSite(wx, wz)
	end

	local function place(
		lateral: number,
		along: number,
		y: number,
		sizeAcross: number,
		sizeAlong: number,
		sizeY: number,
		name: string,
		color: Color3,
		material: Enum.Material,
		canCollide: boolean,
		role: string?,
		variant: string?,
		transparency: number?
	): Part?
		if
			count >= MAX_PARTS_PER_STREET
			or blockedAt(lateral, along, sizeAlong)
			or insideSiteAt(lateral, along)
		then
			return nil
		end
		local size = if vertical
			then Vector3.new(sizeAcross, sizeY, sizeAlong)
			else Vector3.new(sizeAlong, sizeY, sizeAcross)
		local p = Geometry.box({
			name = name,
			size = size,
			position = toPos(lateral, along, y),
			color = color,
			parent = roads,
			material = material,
			transparency = transparency,
			canCollide = canCollide,
			castShadow = false,
		})
		if role then
			p:SetAttribute("Role", role)
		end
		if variant then
			p.MaterialVariant = variant
		end
		count += 1
		return p
	end

	local function placeCyl(
		lateral: number,
		along: number,
		y: number,
		dia: number,
		h: number,
		name: string,
		color: Color3,
		material: Enum.Material,
		canCollide: boolean,
		role: string?,
		variant: string?
	): Part?
		if
			count >= MAX_PARTS_PER_STREET
			or blockedAt(lateral, along, dia)
			or insideSiteAt(lateral, along)
		then
			return nil
		end
		local p = Geometry.box({
			name = name,
			size = Vector3.new(h, dia, dia),
			position = toPos(lateral, along, y),
			color = color,
			parent = roads,
			material = material,
			shape = Enum.PartType.Cylinder,
			canCollide = canCollide,
			castShadow = false,
		})
		p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, 0, math.rad(90))
		if role then
			p:SetAttribute("Role", role)
		end
		if variant then
			p.MaterialVariant = variant
		end
		count += 1
		return p
	end

	-- 1. 측구 빗물받이 그레이팅(콘크리트 측구 안, 어두운 프레임 + 철제 격자 슬롯)
	if level >= 1 then
		local drainLat = width / 2 - 0.22
		local step = 14
		local drainCount = math.floor(length / step)
		for i = 1, math.min(drainCount, 10) do
			local along = -length / 2 + step * (i - 0.5)
			if crossAlong and math.abs(along - crossAlong) < 3.0 then
				continue
			end
			for _, sideSign in { 1, -1 } do
				local frame = place(
					sideSign * drainLat,
					along,
					0.205,
					0.36,
					0.78,
					0.008,
					"DrainGrating_" .. tostring(i),
					COLORS.iron,
					Enum.Material.DiamondPlate,
					false,
					"StreetDrain"
				)
				if not frame then
					break
				end
				-- 중앙 배수 프레임 테두리 2줄
				place(
					sideSign * drainLat,
					along,
					0.209,
					0.30,
					0.05,
					0.004,
					"DrainBar_" .. tostring(i),
					COLORS.ironRing,
					Enum.Material.Metal,
					false,
					"StreetDrain"
				)
			end
		end
	end

	-- 2. 원형 주철 맨홀 (플러시 0.65m 주철 뚜껑 + 얇은 외곽 링, 검은 얼룩 콜라 제거)
	if level >= 2 then
		local step = 20
		local manholeCount = math.floor(length / step)
		local manholeLat = math.max(width * 0.22, CENTER_CLEAR + 0.45)
		for i = 1, math.min(manholeCount, 9) do
			local along = -length / 2 + step * (i - 0.5)
			if crossAlong and math.abs(along - crossAlong) < 3.0 then
				continue
			end
			local sideSign = if i % 2 == 1 then 1 else -1
			local lat = sideSign * manholeLat
			-- 주철 외곽 프레임
			placeCyl(
				lat,
				along,
				0.206,
				0.72,
				0.006,
				"ManholeRing_" .. tostring(i),
				COLORS.ironRing,
				Enum.Material.Metal,
				false,
				"StreetManhole"
			)
			-- 주철 맨홀 뚜껑
			placeCyl(
				lat,
				along,
				0.209,
				0.65,
				0.006,
				"Manhole_" .. tostring(i),
				COLORS.iron,
				Enum.Material.Metal,
				false,
				"StreetManhole"
			)
		end
	end

	-- 3. 주차금지 노면 보조 점선 (SchoolEast 는 이미 황색 실선 길가장자리선이므로 중복 점선 생략)
	if level >= 2 and street.centerLine == "yellow-solid" and sName ~= "SchoolEast" then
		local step = 9
		local dashLat = width / 2 - 0.75
		local dashCount = math.floor(length / step)
		for i = 1, math.min(dashCount, 10) do
			local along = -length / 2 + step * (i - 0.5)
			if crossAlong and math.abs(along - crossAlong) < 3.5 then
				continue
			end
			for _, sideSign in { 1, -1 } do
				if
					not place(
						sideSign * dashLat,
						along,
						0.215,
						0.12,
						3,
						0.008,
						"ParkingBanDash_" .. tostring(i),
						COLORS.yellow,
						Enum.Material.Concrete,
						false,
						"StreetPaint",
						Street.MATS.paint,
						0.14
					)
				then
					break
				end
			end
		end
	end

	-- 4. 한국형 지상 배전함(한전 개폐기): 콘크리트 좌대 + 짙은 회녹 본체 + 환기 루버 + 안전띠.
	--    정문 앞·교차로·상가 정면 중앙을 피해 보도 뒤쪽에 배치(거대 회색 큐브 제거).
	if level >= 2 and sw >= 1.8 then
		local step = 52
		local cabLat = width / 2 + math.max(sw - 0.52, 0.75)
		local cabCount = math.floor(length / step)
		for i = 1, math.min(cabCount, 3) do
			local along = -length / 2 + 24 + step * (i - 1)
			-- 정문·횡단보도 근방(SchoolEast along=-18..+14) 회피
			if sName == "SchoolEast" and along > -22 and along < 16 then
				continue
			end
			if crossAlong and math.abs(along - crossAlong) < 8 then
				continue
			end
			local baseY = 0.45
			-- 콘크리트 좌대
			if
				not place(
					cabLat,
					along,
					baseY + 0.08,
					0.56,
					1.04,
					0.16,
					"UtilityCabinetPlinth_" .. tostring(i),
					COLORS.plinth,
					Enum.Material.Concrete,
					true,
					"StreetCabinet"
				)
			then
				break
			end
			-- 개폐기 본체
			place(
				cabLat,
				along,
				baseY + 0.16 + 0.56,
				0.50,
				0.96,
				1.12,
				"UtilityCabinet_" .. tostring(i),
				COLORS.cabinet,
				Enum.Material.Metal,
				true,
				"StreetCabinet"
			)
			-- 지붕 캡
			place(
				cabLat,
				along,
				baseY + 0.16 + 1.15,
				0.56,
				1.02,
				0.07,
				"UtilityCabinetCap_" .. tostring(i),
				COLORS.cabinetDark,
				Enum.Material.Metal,
				false,
				"StreetCabinet"
			)
			-- 전면 환기 루버 & 하단 황색 주의띠
			place(
				cabLat - 0.255,
				along,
				baseY + 0.88,
				0.02,
				0.72,
				0.32,
				"UtilityCabinetLouver_" .. tostring(i),
				COLORS.cabinetDark,
				Enum.Material.DiamondPlate,
				false,
				"StreetCabinet"
			)
			place(
				cabLat - 0.255,
				along,
				baseY + 0.30,
				0.02,
				0.92,
				0.10,
				"UtilityCabinetBand_" .. tostring(i),
				COLORS.yellow,
				Enum.Material.SmoothPlastic,
				false,
				"StreetCabinet"
			)
		end
	end

	-- 5. 횡단보도 양측 주황색 탄력봉(고무 받침 + 원통 기둥 + 2줄 백색 반사띠, 보행신호등 ±2.70m 외측 ±3.15m 정렬)
	if level >= 2 and crossAlong ~= nil then
		local postLat = width / 2 + 0.34
		for _, off in { -3.15, 3.15 } do
			local along = math.clamp(crossAlong + off, -length / 2 + 1, length / 2 - 1)
			for _, sideSign in { 1, -1 } do
				local lat = sideSign * postLat
				if
					placeCyl(
						lat,
						along,
						0.47,
						0.22,
						0.04,
						"DelineatorBase",
						COLORS.rubber,
						Enum.Material.Rubber,
						false,
						"StreetDelineator"
					)
				then
					placeCyl(
						lat,
						along,
						0.49 + 0.36,
						0.08,
						0.72,
						"DelineatorPost",
						COLORS.orange,
						Enum.Material.Plastic,
						false,
						"StreetDelineator"
					)
					for _, bandY in { 0.96, 1.09 } do
						placeCyl(
							lat,
							along,
							bandY,
							0.086,
							0.06,
							"DelineatorBand",
							COLORS.white,
							Enum.Material.SmoothPlastic,
							false,
							"StreetDelineator"
						)
					end
				end
			end
		end
	end

	-- 도로 축선 위 피벗 기준 rotationY 회전 적용
	local spm = Config.StudsPerMeter
	local pivot = CFrame.new(
		(if vertical then base else center) * spm,
		0,
		(if vertical then center else base) * spm
	)
	for _, d in roads:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: Part
			if rotationY ~= 0 then
				local r = CFrame.Angles(0, math.rad(rotationY), 0)
				p.CFrame = pivot * r * (pivot:Inverse() * p.CFrame)
			end
			p.Parent = parent
		end
	end
	roads:Destroy()

	return count
end

return StreetscapeDetail
