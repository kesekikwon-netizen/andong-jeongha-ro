--!strict
-- ApartmentInterior: 아파트 40동의 1층 로비·계단·세대 문·이동식 엘리베이터 카 모듈.
-- Apartment.luau는 각 동을 솔리드 Body 박스로 지었으므로 이 모듈이 1층을 중공으로 바꾸고
-- 공용부(로비 바닥·계단·복도 벽)와 세대 문(DoorSet hinge)·엘리베이터 카(ElevatorService가 움직임)를 채운다.
-- 좌표는 아파트 기록 좌표계(m), RoomShell.placeBox가 rotationY 회전까지 반영한다.
-- 파트 예산: 동당 ~40(40동 약 1600). 실내 파트는 그림자를 끈다.

local Geometry = require(script.Parent.Parent.Geometry)
local RoomShell = require(script.Parent.RoomShell)
local DoorSet = require(script.Parent.DoorSet)
local Opening = require(script.Parent.Opening)
local ApartmentComplexes = require(script.Parent.Parent.Parent.Data.ApartmentComplexes)

local ApartmentInterior = {}

export type AptShellInfo = {
	dong: string,
	coreX: number, -- 계단 코어 중심 x(m)
	lobbyY: number, -- 로비 천장 높이(m)
	floors: number,
	floorHeight: number,
	car: BasePart, -- 엘리베이터 카(서비스가 움직임)
}

local WALL = Color3.fromRGB(228, 228, 222)
local FLOOR = Color3.fromRGB(198, 194, 184)
local DOORC = Color3.fromRGB(120, 90, 60)
local ELEVC = Color3.fromRGB(180, 184, 190)

local WALL_T = 0.2
local DOOR_H = 2.1
local CORRIDOR_D = 2.2 -- 복도 폭(m, 남측 외벽 안쪽 띠)

-- ── 부품 헬퍼 ─────────────────────────────────────────────

local function box(
	pl: any,
	parent: Instance,
	name: string,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?
): Part
	return RoomShell.placeBox(pl, parent, {
		name = name,
		size = size,
		position = pos,
		color = color,
		material = material or Enum.Material.Concrete,
		canCollide = if canCollide ~= nil then canCollide else true,
		castShadow = false,
	})
end

-- x축 방향 벽을 개구부 목록만 비워 만든다. fixed = 벽의 z.
local function wallWithOpenings(
	pl: any,
	parent: Instance,
	fixed: number,
	lo: number,
	hi: number,
	doors: { { x: number, w: number, h: number? } },
	namePrefix: string,
	color: Color3,
	fh: number
)
	local edges: { number } = { lo }
	for _, d in doors do
		table.insert(edges, d.x - d.w / 2)
		table.insert(edges, d.x + d.w / 2)
	end
	table.insert(edges, hi)
	table.sort(edges)
	for i = 1, #edges - 1, 2 do
		local a, b = edges[i], edges[i + 1]
		if b - a >= 0.05 then
			box(
				pl,
				parent,
				string.format("%s_%d", namePrefix, i),
				Vector3.new(b - a, fh, WALL_T),
				Vector3.new((a + b) / 2, fh / 2, fixed),
				color
			)
		end
	end
	for _, d in doors do
		local h = d.h or DOOR_H
		if fh - h >= 0.05 then
			box(
				pl,
				parent,
				namePrefix .. "Header",
				Vector3.new(d.w, fh - h, WALL_T),
				Vector3.new(d.x, (h + fh) / 2, fixed),
				color
			)
		end
	end
end

-- ── 공개 API ───────────────────────────────────────────────

-- 아파트 1동의 1층을 중공 로비+계단+세대문으로 바꾼다(멱등).
-- record: 데이터 레코드(params.offsetX/offsetZ/width/depth/floors/floorHeight/corePosition/unitsPerFloor)
function ApartmentInterior.buildLobby(aptModel: Model, record: any): AptShellInfo?
	if aptModel:GetAttribute("aptLobbyBuilt") == true then
		return nil
	end
	local p = (record :: any).params or {}
	local complex, dongOv =
		ApartmentComplexes.resolve(tostring((record :: any).id or ""), aptModel.Name)
	local width: number = p.width or 24
	local depth: number = p.depth or 9
	local ox: number = p.offsetX or 0
	local oz: number = p.offsetZ or 0
	local fh: number = p.floorHeight or 2.95
	local rawFloors: number = (dongOv and dongOv.floors) or p.floors or 12
	local floors: number = if complex.buildingType == "apartment"
		then math.clamp(rawFloors, 3, 20)
		else math.clamp(rawFloors, 1, 15)
	local units: number = (dongOv and dongOv.units)
		or p.unitsPerFloor
		or math.max(2, math.floor(width / 13 + 0.5))
	local corePosition: string = p.corePosition or "center"

	local body = aptModel:FindFirstChild("Body", true)
	if not (body and body:IsA("BasePart")) then
		return nil
	end
	local pl = RoomShell.placerFor(record)
	local bodyPart = body :: BasePart
	local spm = Geometry.m2s(1)

	-- 1) Body·Core가 1층(y < fh)을 덮고 있을 때만 상층부(2층 이상)로 줄인다.
	--    이미 2~3층 기단 위에서 시작하는 Body는 높이를 유지해 PodiumBase 와 겹침을 방지한다.
	local upperH = math.max(fh, (floors - 1) * fh)
	local bodyBottomY = bodyPart.Position.Y - bodyPart.Size.Y / 2
	if bodyBottomY < (fh - 0.1) * spm then
		bodyPart.Size = Vector3.new(bodyPart.Size.X, upperH * spm, bodyPart.Size.Z)
		bodyPart.CFrame = CFrame.new(
			bodyPart.Position.X,
			(fh + upperH / 2) * spm,
			bodyPart.Position.Z
		) * (bodyPart.CFrame - bodyPart.CFrame.Position)
	end

	local core = aptModel:FindFirstChild("Core", true)
	if core and core:IsA("BasePart") then
		local corePart = core :: BasePart
		local coreBottomY = corePart.Position.Y - corePart.Size.Y / 2
		if coreBottomY < (fh - 0.1) * spm then
			corePart.Size = Vector3.new(corePart.Size.X, upperH * spm, corePart.Size.Z)
			corePart.CFrame = CFrame.new(
				corePart.Position.X,
				(fh + upperH / 2) * spm,
				corePart.Position.Z
			) * (corePart.CFrame - corePart.CFrame.Position)
		end
	end

	-- 2) 1층 껍데기: 남측 로비 출입구 + 북측 모든 코어 현관(Apartment.luau coreXs 와 1:1 일치) 개방
	local x0, x1 = ox - width / 2, ox + width / 2
	local z0, z1 = oz - depth / 2, oz + depth / 2
	local coreX = if corePosition == "side" then x1 - 2.0 else ox
	local corridorZ = z1 - CORRIDOR_D

	local coreCount = if complex.buildingType == "apartment"
		then math.clamp(math.ceil(units / 2), 1, 4)
		else 1
	local northDoors: { { x: number, w: number, h: number? } } = {}
	local northDoorH = math.min(2.50, fh - 0.15)
	if complex.buildingType == "apartment" then
		for c = 1, coreCount do
			local cx = ox - width / 2 + width * (c - 0.5) / coreCount
			table.insert(northDoors, { x = cx, w = 2.2, h = northDoorH })
		end
	else
		table.insert(northDoors, { x = ox, w = 2.2, h = northDoorH })
	end

	box(pl, aptModel, "AptFloor", Vector3.new(width, 0.12, depth), Vector3.new(ox, 0.06, oz), FLOOR)
	box(
		pl,
		aptModel,
		"AptCeiling",
		Vector3.new(width, 0.2, depth),
		Vector3.new(ox, fh - 0.1, oz),
		WALL
	)
	wallWithOpenings(pl, aptModel, z0 + WALL_T / 2, x0, x1, northDoors, "AptWallN", WALL, fh)
	box(
		pl,
		aptModel,
		"AptWallW",
		Vector3.new(WALL_T, fh, depth - 2 * WALL_T),
		Vector3.new(x0 + WALL_T / 2, fh / 2, oz),
		WALL
	)
	box(
		pl,
		aptModel,
		"AptWallE",
		Vector3.new(WALL_T, fh, depth - 2 * WALL_T),
		Vector3.new(x1 - WALL_T / 2, fh / 2, oz),
		WALL
	)

	-- 남측 외벽: 출입구(coreX, 폭 2.0)만 비운다
	local doorW = 2.0
	local dl, dr = coreX - doorW / 2, coreX + doorW / 2
	if dl - x0 >= 0.05 then
		box(
			pl,
			aptModel,
			"AptWallS_L",
			Vector3.new(dl - x0, fh, WALL_T),
			Vector3.new((x0 + dl) / 2, fh / 2, z1 - WALL_T / 2),
			WALL
		)
	end
	if x1 - dr >= 0.05 then
		box(
			pl,
			aptModel,
			"AptWallS_R",
			Vector3.new(x1 - dr, fh, WALL_T),
			Vector3.new((dr + x1) / 2, fh / 2, z1 - WALL_T / 2),
			WALL
		)
	end
	box(
		pl,
		aptModel,
		"AptWallSHeader",
		Vector3.new(doorW, fh - 2.4, WALL_T),
		Vector3.new(coreX, (2.4 + fh) / 2, z1 - WALL_T / 2),
		WALL
	)

	-- 3) 복도 벽(북측): 계단 통로 + 세대 문 개구부
	local stairX = coreX - 2.2
	local spanX = math.max(width - 8.0, units * 1.5)
	local unitDoors: { { x: number, w: number, h: number? } } = {}
	for u = 1, units do
		local ux = ox - spanX / 2 + spanX * (u - 0.5) / units
		if math.abs(ux - stairX) > 1.6 then
			table.insert(unitDoors, { x = ux, w = 1.0, h = DOOR_H })
		end
	end
	table.insert(unitDoors, { x = stairX, w = 1.6, h = 2.4 }) -- 계단 통로
	wallWithOpenings(
		pl,
		aptModel,
		corridorZ,
		x0 + 0.2,
		x1 - 0.2,
		unitDoors,
		"AptCorrWall",
		WALL,
		fh
	)

	-- 4) 계단(복도 북쪽, 6단 상승) — 세대 공용 계단 코어의 1층 시작부
	for s = 1, 6 do
		box(
			pl,
			aptModel,
			string.format("AptStairStep_%d", s),
			Vector3.new(1.2, 0.3, 0.3),
			Vector3.new(stairX, 0.15 + 0.3 * (s - 1), corridorZ - 0.3 - 0.3 * (s - 1)),
			FLOOR
		)
	end

	-- 5) 세대 문(hinge, 프롬프트로 개폐)
	for _, d in unitDoors do
		if d.w >= 1.6 then
			continue -- 계단 통로는 문 없음
		end
		local leaf = box(
			pl,
			aptModel,
			"AptUnitDoor",
			Vector3.new(d.w, (d.h or DOOR_H), 0.1),
			Vector3.new(d.x, (d.h or DOOR_H) / 2, corridorZ),
			DOORC,
			Enum.Material.Wood
		)
		DoorSet.bindDoor(leaf, string.format("apt:%s:u%d", aptModel.Name, math.floor(d.x * 10)), {
			kind = "hinge",
			openYaw = 95,
			promptAnchor = leaf,
		})
	end

	-- 6) 엘리베이터 카(복도 북쪽 대기, ElevatorService가 층간 이동)
	local car = box(
		pl,
		aptModel,
		"ElevatorCar",
		Vector3.new(1.6, 2.4, 1.6),
		Vector3.new(coreX + 2.4, 1.2 + 0.06, corridorZ - 1.0),
		ELEVC,
		Enum.Material.Metal
	)
	car:SetAttribute("InteractionKind", "ElevatorCar")
	car:SetAttribute("AptDong", aptModel.Name)
	car:SetAttribute("FloorHeight", fh * Geometry.m2s(1))
	car:SetAttribute("AptFloors", floors)
	_ = units

	-- 로비 안내 데스크(통과에 지장 없게 비충돌)
	box(
		pl,
		aptModel,
		"LobbyDesk",
		Vector3.new(2.0, 1.0, 0.7),
		Vector3.new(ox - width * 0.25, 0.56, corridorZ + CORRIDOR_D / 2),
		Color3.fromRGB(178, 170, 152),
		Enum.Material.Wood,
		false
	)

	-- 검증기용 개구부 월드 좌표(남측 출입구 중심) 및 남·북 모든 출입구 장애물 충돌 정리
	local openingCF = CFrame.new(pl.toWorld(coreX, 2.4 / 2, z1))
		* CFrame.Angles(0, math.rad(pl.rotY), 0)
	Opening.markOpening(aptModel, openingCF, doorW, 2.4)
	Opening.clearEntranceVolume(aptModel, openingCF, doorW, 2.4)
	for _, nd in northDoors do
		local nCF = CFrame.new(pl.toWorld(nd.x, northDoorH / 2, z0))
			* CFrame.Angles(0, math.rad(pl.rotY), 0)
		Opening.clearEntranceVolume(aptModel, nCF, nd.w, northDoorH)
	end

	aptModel:SetAttribute("aptLobbyBuilt", true)
	aptModel:SetAttribute("InteractionKind", "Lobby")
	-- 검증기(TraversalProbe)용: 기록 원점 대비 출입구 위치와 건물 깊이
	aptModel:SetAttribute("kitDepth", depth)
	aptModel:SetAttribute("openingRotY", pl.rotY)
	local info: AptShellInfo = {
		dong = aptModel.Name,
		coreX = coreX,
		lobbyY = fh,
		floors = floors,
		floorHeight = fh,
		car = car,
	}
	return info
end

return ApartmentInterior
