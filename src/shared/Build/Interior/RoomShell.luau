--!strict
-- RoomShell: 솔리드 건물 1층을 중공 껍데기(바닥·4벽·천장·출입구)로 바꾸는 모듈과,
-- record(Blocks/VWorldBlocks 항목) 좌표 → 회전된 월드 좌표 변환 헬퍼를 제공한다.
--
-- Builder.applyRotation 은 모델을 pivot(기록 offset) 기준 rotationY 로 돌린다. 이 모듈이
-- 빌드 뒤에 파트를 추가할 때는 같은 변환을 적용해야 벽이 어긋나지 않는다. placerFor() 가
-- 그 변환을 만들고, placeBox() 가 Geometry.box 에 회전까지 반영해 만든다.
--
-- hollowizeShop: interiorBlocked 등으로 1층이 통 몸통(Body)인 상가를 중공으로 전환한다.
-- 가구는 카운터 + 좌석 2 + 천장 조명만 얹어 이웃 침범(Builder.sealIntrudedInteriors 의
-- 재발)을 일으키지 않게 한다. 문→카운터 동선은 방 깊이에서 카운터 0.6m를 제한 나머지이므로
-- 항상 ≥0.9m 이다.

local Geometry = require(script.Parent.Parent.Geometry)
local Opening = require(script.Parent.Opening)
local DoorSet = require(script.Parent.DoorSet)

local RoomShell = {}

local T = 0.2 -- 껍데기 벽 두께(m, Shophouse SHELL_WALL_T와 동일)
local STOREFRONT_TOP = 2.6 -- 유리 상단(Shophouse와 동일)
local FLOOR_SLAB_T = 0.1

export type Placement = {
	rotY: number,
	toWorld: (mx: number, my: number, mz: number) -> Vector3,
	toWorldCF: (cf: CFrame) -> CFrame,
}

-- record(rotationY, params.offsetX/offsetZ)에 대한 빌드 후 좌표 변환을 만든다.
function RoomShell.placerFor(record: any): Placement
	local spm = Geometry.m2s(1)
	local p = (record :: any).params or {}
	local ox: number = p.offsetX or 0
	local oz: number = p.offsetZ or 0
	local rot: number = (record :: any).rotationY or 0
	local rad = math.rad(rot)
	local c, s = math.cos(rad), math.sin(rad)
	local pivot = Vector3.new(ox * spm, 0, oz * spm)
	local pivotCF = CFrame.new(pivot)
	local r = CFrame.Angles(0, rad, 0)
	return {
		rotY = rot,
		toWorld = function(mx: number, my: number, mz: number): Vector3
			local lx = mx * spm - pivot.X
			local lz = mz * spm - pivot.Z
			return Vector3.new(pivot.X + lx * c + lz * s, my * spm, pivot.Z - lx * s + lz * c)
		end,
		toWorldCF = function(cf: CFrame): CFrame
			return pivotCF * r * pivotCF:Inverse() * cf
		end,
	}
end

export type BoxOpts = {
	name: string,
	size: Vector3, -- 미터
	position: Vector3, -- 미터(기록 좌표계)
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	castShadow: boolean?,
}

-- placeBox: 기록 좌표계(m)로 파트를 만들고 빌드 회전을 적용한다.
-- Geometry.box는 position에 스터드 변환만 하므로, 회전된 월드 좌표(스터드)를 미터로 되돌려
-- 넣고 자세는 rotationY로 맞춘다(Builder.applyRotation과 동일한 축순서: Y회전 후 배치).
function RoomShell.placeBox(pl: Placement, parent: Instance, opts: BoxOpts): Part
	local spm = Geometry.m2s(1)
	local cf = pl.toWorldCF(
		CFrame.new(opts.position.X * spm, opts.position.Y * spm, opts.position.Z * spm)
	)
	local part = Geometry.box({
		name = opts.name,
		size = opts.size,
		position = Vector3.new(cf.X / spm, cf.Y / spm, cf.Z / spm),
		color = opts.color,
		parent = parent,
		material = opts.material,
		transparency = opts.transparency,
		canCollide = opts.canCollide,
		rotationY = if pl.rotY ~= 0 then pl.rotY else nil,
		castShadow = opts.castShadow,
	})
	return part
end

-- ── 상가 중공 전환 ─────────────────────────────────────────

local WALL_COLOR = Color3.fromRGB(210, 202, 184)
local COUNTER_COLOR = Color3.fromRGB(196, 200, 204)
local SEAT_COLOR = Color3.fromRGB(120, 90, 64)
local DOOR_CLEAR_H = 2.25 -- 개구 상단 높이(미터, 검증기 기준)

local function findBody(model: Model): BasePart?
	local body = model:FindFirstChild("Body", true)
	if body and body:IsA("BasePart") then
		return body :: BasePart
	end
	return nil
end

-- 솔리드 상가 1개를 1층 중공 껍데기로 전환한다. rec는 ShopPlan.scan의 레코드.
function RoomShell.hollowizeShop(model: Model, rec: any): boolean
	if model:GetAttribute("hollowized") == true then
		return false
	end
	local data = rec.data
	if not data then
		return false
	end
	local p = data.params or {}
	local width: number = p.width or 8
	local depth: number = p.depth or 8
	local ox: number = p.offsetX or 0
	local oz: number = p.offsetZ or 0
	local floors: number = math.clamp(p.floors or 3, 1, 5)
	local fh: number = p.floorHeight or 3.6
	local columns: number = math.max(1, p.columns or 3)
	local dir: number = if p.facing == "north" then -1 else 1

	local body = findBody(model)
	if not body then
		return false
	end

	local pl = RoomShell.placerFor(data)

	-- 1) 통 몸통 처리: 2층 이상이면 상층부만 남기고, 1층이면 지운다.
	if floors >= 2 then
		local upperH = (floors - 1) * fh
		body.Size = Vector3.new(width, upperH, depth) * Geometry.m2s(1)
		local c = pl.toWorld(ox, fh + upperH / 2, oz)
		body.CFrame = CFrame.new(c) * CFrame.Angles(0, math.rad(pl.rotY), 0)
	else
		body:Destroy()
	end

	-- 1층 외장이 상층과 다른 상가는 1층이 별도 통 몸통(GroundBody)이다. 지우고 외장만 벽에 넘긴다.
	-- 부분 필로티 상가는 GroundBody 폭이 상가 폭이므로 차량 통로 쪽을 막지 않게 껍데기를 거기에 맞춘다.
	local wallColor, wallMaterial, wallCladding = WALL_COLOR, nil :: Enum.Material?, nil :: any
	local ground = model:FindFirstChild("GroundBody", true)
	if ground and ground:IsA("BasePart") then
		local spm = Geometry.m2s(1)
		wallColor, wallMaterial = ground.Color, ground.Material
		wallCladding = ground:GetAttribute("Cladding")
		local shopW = ground.Size.X / spm
		if shopW < width - 0.5 then
			local center = pl.toWorld(ox, 0, oz)
			local right = CFrame.Angles(0, math.rad(pl.rotY), 0).RightVector
			ox += (ground.Position - center):Dot(right) / spm
			width = shopW
		end
		ground:Destroy()
	end

	-- 2) 1층 껍데기(Shophouse.buildGroundShell 와 같은 구성)
	local left, right = ox - width / 2, ox + width / 2
	local zFace = oz + dir * depth / 2 -- 정면 외벽면
	local zBack = oz - dir * depth / 2
	local usable = math.max(width - (columns + 1) * 0.6, width * 0.6)
	local doorW = math.min(1.6, math.max(1.1, width * 0.22))
	local doorX = ox - usable / 2 + math.min(doorW * 0.65, width * 0.2)
	local doorL, doorR = doorX - doorW / 2, doorX + doorW / 2
	local glassL, glassR = ox - usable / 2, ox + usable / 2

	local function box(name: string, size: Vector3, pos: Vector3, opts: BoxOpts?): Part
		local o: BoxOpts = if opts
			then opts
			else {
				name = name,
				size = size,
				position = pos,
				color = wallColor,
				material = wallMaterial,
			}
		local part = RoomShell.placeBox(pl, model, {
			name = name,
			size = size,
			position = pos,
			color = o.color,
			material = o.material,
			transparency = o.transparency,
			canCollide = o.canCollide,
			castShadow = o.castShadow,
		})
		if not opts and wallCladding then
			part:SetAttribute("Cladding", wallCladding)
		end
		return part
	end

	-- 바닥 슬래브 + 천장 슬래브
	box(
		"HollowFloor",
		Vector3.new(width, FLOOR_SLAB_T, depth),
		Vector3.new(ox, FLOOR_SLAB_T / 2, oz),
		{
			color = Color3.fromRGB(180, 176, 166),
			material = Enum.Material.Concrete,
		}
	)
	box("HollowCeiling", Vector3.new(width, 0.2, depth), Vector3.new(ox, fh - 0.1, oz), {
		color = WALL_COLOR,
		material = Enum.Material.Concrete,
	})
	-- 뒤·좌·우 벽
	box("HollowWallBack", Vector3.new(width, fh, T), Vector3.new(ox, fh / 2, zBack + dir * T / 2))
	box("HollowWallW", Vector3.new(T, fh, depth), Vector3.new(left + T / 2, fh / 2, oz))
	box("HollowWallE", Vector3.new(T, fh, depth), Vector3.new(right - T / 2, fh / 2, oz))
	-- 정면: 기둥(문 구간 제외) + 상인방 + 보이지 않는 충돌벽(문 폭만 개방)
	if glassL - left >= 0.05 then
		box(
			"HollowFrontPierL",
			Vector3.new(math.min(glassL, doorL) - left, STOREFRONT_TOP, T),
			Vector3.new(
				(left + math.min(glassL, doorL)) / 2,
				STOREFRONT_TOP / 2,
				zFace - dir * T / 2
			)
		)
	end
	if right - math.max(glassR, doorR) >= 0.05 then
		box(
			"HollowFrontPierR",
			Vector3.new(right - math.max(glassR, doorR), STOREFRONT_TOP, T),
			Vector3.new(
				(math.max(glassR, doorR) + right) / 2,
				STOREFRONT_TOP / 2,
				zFace - dir * T / 2
			)
		)
	end
	box(
		"HollowFrontHeader",
		Vector3.new(width, fh - STOREFRONT_TOP, T),
		Vector3.new(ox, (STOREFRONT_TOP + fh) / 2, zFace - dir * T / 2)
	)
	for i, seg in { { math.max(glassL, left), doorL }, { doorR, math.min(glassR, right) } } do
		local w = seg[2] - seg[1]
		if w >= 0.05 then
			box(
				"StorefrontColliderH" .. i,
				Vector3.new(w, STOREFRONT_TOP, T),
				Vector3.new((seg[1] + seg[2]) / 2, STOREFRONT_TOP / 2, zFace - dir * T / 2),
				{ color = Color3.fromRGB(200, 200, 200), transparency = 1, castShadow = false }
			)
		end
	end

	-- 3) 출입구 개방(기존 솔리드 EntranceDoorFrame 해제) + 문잎(유리) 바인딩
	-- 검증기용 개구부 위치(월드, studs): 정면 벽면 중심, 바닥~개구 상단 중간
	local openingCenter = pl.toWorld(doorX, DOOR_CLEAR_H / 2, zFace)
	local openingCF = CFrame.new(openingCenter) * CFrame.Angles(0, math.rad(pl.rotY), 0)
	local opts = Opening.carveEntrance(
		model,
		{ doorX = doorX, doorW = doorW, faceZ = zFace, dir = dir, worldCF = openingCF }
	)
	Opening.markOpening(model, openingCF, doorW, DOOR_CLEAR_H)
	Opening.clearEntranceVolume(model, openingCF, doorW, DOOR_CLEAR_H)
	local glass = model:FindFirstChild("EntranceDoorGlass", true)
	if glass and glass:IsA("BasePart") then
		DoorSet.bindDoor(
			glass :: BasePart,
			tostring(data.id) .. ":door",
			opts or { kind = "hinge" }
		)
	end

	-- 4) 최소 가구: 카운터(뒷벽) + 좌석 2 + 천장 조명. 문→카운터 동선 ≥0.9m.
	local counterW = math.min(width - 1.2, 2.4)
	if counterW >= 0.9 then
		box(
			"Counter",
			Vector3.new(counterW, 0.95, 0.6),
			Vector3.new(ox, 0.475 + FLOOR_SLAB_T, zBack + dir * 0.5),
			{
				color = COUNTER_COLOR,
				material = Enum.Material.SmoothPlastic,
			}
		)
		model:SetAttribute("InteractionKind", "ShopCounter")
	end
	-- 출입문 앞 통로(좌우 1.55m × 깊이 2.45m)는 어떤 경우에도 좌석으로 막지 않는다.
	local seatZ = zBack + dir * 1.15
	local seatDepthFromDoor = math.abs(seatZ - zFace)
	local minSeatX, maxSeatX = left + 0.55, right - 0.55
	local placedSeatXs: { number } = {}
	local seatIdx = 0
	for _, sx in { -0.8, 0.8 } do
		local cands = {
			math.clamp(ox + sx, minSeatX, maxSeatX),
			math.clamp(doorX + 1.75, minSeatX, maxSeatX),
			math.clamp(doorX - 1.75, minSeatX, maxSeatX),
			maxSeatX,
			minSeatX,
		}
		local chosenX: number? = nil
		for _, cx in cands do
			if cx < minSeatX - 1e-3 or cx > maxSeatX + 1e-3 then
				continue
			end
			local dup = false
			for _, px in placedSeatXs do
				if math.abs(cx - px) < 0.72 then
					dup = true
					break
				end
			end
			if dup then
				continue
			end
			local dxDoor = math.abs(cx - doorX)
			if
				seatDepthFromDoor < 2.45
				and (
					dxDoor < 1.55
					or (dxDoor * dxDoor + seatDepthFromDoor * seatDepthFromDoor) < 1.85 * 1.85
				)
			then
				continue
			end
			chosenX = cx
			break
		end
		if chosenX == nil then
			continue
		end
		seatIdx += 1
		table.insert(placedSeatXs, chosenX)
		local seat = Instance.new("Seat")
		seat.Name = "ShopSeat_" .. tostring(seatIdx)
		seat.Anchored = true
		seat.Size = Vector3.new(0.5, 0.45, 0.5) * Geometry.m2s(1)
		seat.Color = SEAT_COLOR
		seat.Material = Enum.Material.Wood
		local c = pl.toWorld(chosenX, 0.225 + FLOOR_SLAB_T, seatZ)
		seat.CFrame = CFrame.new(c) * CFrame.Angles(0, math.rad(pl.rotY), 0)
		seat:SetAttribute("InteractionKind", "Seat")
		seat.Parent = model
	end
	local lamp = box(
		"CeilingLight",
		Vector3.new(math.clamp(width * 0.5, 0.8, 3.0), 0.05, 0.4),
		Vector3.new(ox, fh - 0.08, oz),
		{
			color = Color3.fromRGB(255, 246, 228),
			material = Enum.Material.Neon,
			canCollide = false,
			castShadow = false,
		}
	)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Color = Color3.fromRGB(255, 246, 228)
	light.Brightness = 1.2
	light.Range = math.clamp(math.max(width, depth) * 2.8, 12, 30)
	light.Angle = 120
	light.Shadows = false
	light.Parent = lamp

	-- 5) 출입 계단(Shophouse와 동일한 디테일)
	box(
		"EntranceStep",
		Vector3.new(doorW + 0.35, 0.14, 0.26),
		Vector3.new(doorX, 0.07, zFace + dir * 0.13),
		{
			color = Color3.fromRGB(172, 166, 156),
			material = Enum.Material.Concrete,
		}
	)

	model:SetAttribute("interior", "shop")
	model:SetAttribute("hollowized", true)
	return true
end

return RoomShell
