--!strict
-- ShopPlan: 상가 전수를 분류하고(실내 있음/봉인) 보강·껍데기 전환 계획을 세운다.
-- 기존 Interior.furnishShop 결과(240동 1층 중공 껍데기)는 절대 덮어쓰지 않는다.
-- - 이미 실내 있는 상가: Seat 부품·InteractionKind 마커만 보강(가구 이동·삭제 금지).
-- - interiorBlocked 등으로 솔리드인 상가만 RoomShell.hollowizeShop 대상으로 돌려준다.
--
-- 판정 소스(빌드 후 모델 속성·자식 기준, 데이터 파일을 다시 해석하지 않는다):
--   model:GetAttribute("interior") ~= nil  → 실내 있음(furnishShop 완료)
--   model:FindFirstChild("ShopFloor")      → 실내 바닥 있음(중공 껍데기 완성)
--   model:FindFirstChild("Body", true)     → 1층 통 몸통(봉인 상태)
-- 원본 데이터 레코드(Blocks/VWorldBlocks 항목)는 BuildingStream이 byId 색인으로 넘겨준다.

local Geometry = require(script.Parent.Parent.Geometry)
local RoomShell = require(script.Parent.RoomShell)

local ShopPlan = {}

export type ShopRecord = {
	model: Model,
	interiorKind: string?, -- 기존 실내 업종(nil이면 봉인 상가)
	hasShopFloor: boolean,
	needsShell: boolean, -- RoomShell.hollowizeShop 대상
	data: any?, -- 원본 데이터 레코드(id/name/params)
}

-- ── 모델 스캔 ─────────────────────────────────────────────

local function findShopFloor(model: Model): BasePart?
	local floor = model:FindFirstChild("ShopFloor", true)
	if floor and floor:IsA("BasePart") then
		return floor :: BasePart
	end
	return nil
end

local function findSolidBody(model: Model): BasePart?
	local body = model:FindFirstChild("Body", true)
	if body and body:IsA("BasePart") then
		return body :: BasePart
	end
	return nil
end

-- district 안의 shophouse 모델을 전수 분류한다. dataById: blockId → 데이터 레코드.
function ShopPlan.scan(district: Folder, dataById: { [string]: any }): { ShopRecord }
	local out: { ShopRecord } = {}
	for _, child in district:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local blockId = child:GetAttribute("blockId")
		local data = if type(blockId) == "string" then dataById[blockId] else nil
		-- shophouse만 대상: 데이터 레코드 kind 또는 모델 속성으로 판별.
		local isShop = (data and (data :: any).kind == "shophouse")
			or child:FindFirstChild("ShopFloor", true) ~= nil
		if not isShop then
			continue
		end
		local kind = child:GetAttribute("interior")
		local interiorKind = if type(kind) == "string" then kind else nil
		local hasFloor = findShopFloor(child) ~= nil
		table.insert(out, {
			model = child,
			interiorKind = interiorKind,
			hasShopFloor = hasFloor,
			needsShell = findSolidBody(child) ~= nil and not hasFloor,
			data = data,
		})
	end
	return out
end

-- 1) 기존 실내 상가 보강(Seat, InteractionKind 마커). 2) 봉인 상가에 RoomShell 전환.
-- 반환: 보강 수, 껍데기 전환 수
function ShopPlan.apply(district: Folder, records: { ShopRecord }): (number, number)
	local enriched = 0
	local shelled = 0
	for _, rec in records do
		if rec.interiorKind ~= nil and rec.hasShopFloor then
			-- 기존 실내 보존: 마커만 추가한다(가구 이동·삭제 금지).
			if ShopPlan.enrich(rec.model, rec.interiorKind) then
				enriched += 1
			end
		elseif rec.needsShell then
			if ShopPlan.hollowizeShop(rec) then
				shelled += 1
			end
		end
	end
	_ = district
	return enriched, shelled
end

-- ── 실내 상가 보강(Seat/마커) ──────────────────────────────

local SEAT_H = 0.45 -- 미터
local SEAT_COLOR = Color3.fromRGB(120, 90, 64)
local DOOR_CLEAR_X = 1.55 -- 문 중심 좌우 출입 동선 확보 폭(m)
local DOOR_CLEAR_DEPTH = 2.45 -- 문 안쪽 출입 동선 확보 깊이(m)
local DOOR_CLEAR_RADIUS = 1.85 -- 문 중심 반경 확보 거리(m)

-- 모델의 실제 출입문 위치를 ShopFloor 로컬 좌표(studs)로 찾고, 뒷벽 방향 부호(+1/-1)를 돌려준다.
local function resolveDoorAndBackSign(model: Model, floor: BasePart): (Vector3?, number)
	local fc = floor.CFrame
	local halfD = floor.Size.Z / 2

	-- 1) 랜드마크(Dress.open doorAt) 또는 키트가 배치한 실제 EntranceDoorGlass 우선
	local bestGlass: BasePart? = nil
	local landmarkFolder = model:FindFirstChild("Landmark")
	if landmarkFolder then
		local lg = landmarkFolder:FindFirstChild("EntranceDoorGlass", true)
		if lg and lg:IsA("BasePart") then
			bestGlass = lg :: BasePart
		end
	end
	if not bestGlass then
		local g = model:FindFirstChild("EntranceDoorGlass", true)
		if g and g:IsA("BasePart") then
			bestGlass = g :: BasePart
		end
	end
	if bestGlass then
		local dl = fc:PointToObjectSpace(bestGlass.Position)
		local backSign = if math.abs(dl.Z) >= 0.3 then (if dl.Z > 0 then -1 else 1) else -1
		return dl, backSign
	end

	-- 2) Opening.markOpening 이 기록한 openingWorldCF
	local openCF = model:GetAttribute("openingWorldCF")
	if typeof(openCF) == "CFrame" then
		local dl = fc:PointToObjectSpace((openCF :: CFrame).Position)
		local backSign = if math.abs(dl.Z) >= 0.3 then (if dl.Z > 0 then -1 else 1) else -1
		return dl, backSign
	end

	-- 3) Interior.luau 의 ShopLiningBack(항상 진짜 뒷벽) 기준
	local liningBack = model:FindFirstChild("ShopLiningBack", true)
	if liningBack and liningBack:IsA("BasePart") then
		local bl = fc:PointToObjectSpace((liningBack :: BasePart).Position)
		local backSign = if bl.Z >= 0 then 1 else -1
		return Vector3.new(0, 0, -backSign * halfD), backSign
	end

	return Vector3.new(0, 0, halfD), -1
end
ShopPlan.resolveDoor = resolveDoorAndBackSign

local function insideDoorClearance(
	lx: number,
	lz: number,
	doorLocal: Vector3?,
	spm: number
): boolean
	if not doorLocal then
		return false
	end
	local dx = math.abs(lx - doorLocal.X)
	local dz = math.abs(lz - doorLocal.Z)
	local r = DOOR_CLEAR_RADIUS * spm
	return (dx < DOOR_CLEAR_X * spm and dz < DOOR_CLEAR_DEPTH * spm) or (dx * dx + dz * dz < r * r)
end

-- 가게당 좌석(Seat) 최대 2개와 InteractionKind 마커를 얹는다.
-- 실제 출입문(EntranceDoorGlass / openingWorldCF / ShopLiningBack 반대편)에서
-- 좌우 ≥1.55m 또는 깊이 ≥2.45m 이격된 진짜 뒷벽 쪽에만 놓아 문 막힘을 원천 차단한다.
function ShopPlan.enrich(model: Model, interiorKind: string?): boolean
	if model:GetAttribute("shopEnriched") == true then
		return false
	end
	local floor = findShopFloor(model)
	if not floor then
		return false
	end
	local spm = Geometry.m2s(1)
	local fc = floor.CFrame -- studs, applyRotation 반영됨
	local fs = floor.Size
	local halfW = fs.X / 2
	local halfD = fs.Z / 2
	local doorLocal, backZSign = resolveDoorAndBackSign(model, floor)

	-- 기존에 출입문 통로를 막고 있는 좌석이 있으면 충돌/배치를 정리한다.
	if doorLocal then
		for _, d in model:GetDescendants() do
			if d:IsA("Seat") then
				local rel = fc:PointToObjectSpace(d.Position)
				if insideDoorClearance(rel.X, rel.Z, doorLocal, spm) then
					d:Destroy()
				end
			end
		end
	end

	local seatZ = backZSign * math.max(0, halfD - 0.48 * spm)
	local maxX = math.max(0, halfW - 0.50 * spm)
	local seatY = fs.Y / 2 + (SEAT_H / 2) * spm
	local seatYaw = if backZSign > 0 then math.pi else 0
	local placedXs: { number } = {}

	local function overlapsPlaced(lx: number): boolean
		for _, px in placedXs do
			if math.abs(lx - px) < 0.72 * spm then
				return true
			end
		end
		return false
	end

	local function pickSeatX(preferredX: number): number?
		local candidates: { number } = { math.clamp(preferredX, -maxX, maxX) }
		if doorLocal then
			table.insert(candidates, math.clamp(doorLocal.X + 1.75 * spm, -maxX, maxX))
			table.insert(candidates, math.clamp(doorLocal.X - 1.75 * spm, -maxX, maxX))
			table.insert(candidates, maxX)
			table.insert(candidates, -maxX)
		end
		for _, cx in candidates do
			if
				math.abs(cx) <= maxX + 1e-3
				and not overlapsPlaced(cx)
				and not insideDoorClearance(cx, seatZ, doorLocal, spm)
			then
				return cx
			end
		end
		return nil
	end

	local seatIdx = 0
	-- ShopFit 이 꾸민 가게는 뒷벽이 냉장고·주방이라 좌석을 덧대지 않는다
	for _, sx in if model:FindFirstChild("ShopFit") then {} else { -0.8, 0.8 } do
		local chosenX = pickSeatX(sx * spm)
		if chosenX == nil then
			continue
		end
		seatIdx += 1
		table.insert(placedXs, chosenX)
		local seat = Instance.new("Seat")
		seat.Name = string.format("ShopSeat_%d", seatIdx)
		seat.Anchored = true
		seat.Size = Vector3.new(0.5, SEAT_H, 0.5) * spm
		seat.Color = SEAT_COLOR
		seat.Material = Enum.Material.Wood
		seat.CFrame = fc * CFrame.new(chosenX, seatY, seatZ) * CFrame.Angles(0, seatYaw, 0)
		seat:SetAttribute("InteractionKind", "Seat")
		seat.Parent = model
	end
	-- 실내 상가 천장 따뜻한 간접등 1기 (이미 CeilingLight 가 있으면 중복 생성 생략)
	local ceiling = model:FindFirstChild("ShopCeiling", true)
	if
		ceiling
		and ceiling:IsA("BasePart")
		and model:FindFirstChild("ShopInteriorLamp") == nil
		and model:FindFirstChild("CeilingLight", true) == nil
	then
		local lamp = Instance.new("Part")
		lamp.Name = "ShopInteriorLamp"
		lamp.Anchored = true
		lamp.CanCollide = false
		lamp.CanTouch = false
		lamp.CastShadow = false
		lamp.Size = Vector3.new(
			math.min(ceiling.Size.X * 0.55, Geometry.m2s(2.4)),
			Geometry.m2s(0.06),
			Geometry.m2s(0.24)
		)
		lamp.CFrame = ceiling.CFrame * CFrame.new(0, -(ceiling.Size.Y / 2 + Geometry.m2s(0.04)), 0)
		lamp.Color = Color3.fromRGB(255, 232, 188)
		lamp.Material = Enum.Material.SmoothPlastic
		lamp:SetAttribute("Role", "ShopLamp")
		lamp.Parent = model
		Geometry.nightLight(
			lamp,
			Enum.NormalId.Bottom,
			135,
			5.5,
			1.5,
			Color3.fromRGB(255, 232, 192)
		)
	end
	model:SetAttribute("InteractionKind", "ShopCounter")
	if interiorKind then
		model:SetAttribute("shopKind", interiorKind)
	end
	model:SetAttribute("shopEnriched", true)
	return true
end

-- 중공 전환 시 출입 동선과 시야를 가리는 비실내 디오라마 벽·커튼·셔터만 제거(포스터·화분·천장등 유지).
local DIORAMA_ROLES: { [string]: boolean } = {
	ShopInteriorBack = true,
	ShopCurtain = true,
	ShopFrostFilm = true,
	RollShutterSlat = true,
	ShopShelf = true,
	ShopGoods = true,
	ShopFixture = true,
}

local function stripWindowDiorama(model: Model)
	local sf = model:FindFirstChild("Scene1Shopfront")
	if not sf then
		return
	end
	for _, child in sf:GetChildren() do
		if child:IsA("BasePart") then
			local role = child:GetAttribute("Role")
			if
				child.Name == "ShopInteriorAmbientBand"
				or (type(role) == "string" and DIORAMA_ROLES[role])
			then
				child:Destroy()
			end
		end
	end
end

-- 봉인 상가 1개를 중공 껍데기로 전환한다(RoomShell 위임).
function ShopPlan.hollowizeShop(rec: ShopRecord): boolean
	local ok = RoomShell.hollowizeShop(rec.model, rec)
	if ok then
		stripWindowDiorama(rec.model)
	end
	return ok
end

return ShopPlan
