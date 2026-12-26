--!strict
-- Opening: 기존 키트(Shophouse/School/Apartment)가 남긴 출입 봉인을 개구부로 바꾼다.
-- SSoT 파일은 건드리지 않고, 이미 지어진 모델 뒤처리(adapter)만 한다.
--
-- 해제 대상:
--  1. 상가 EntranceDoorFrame(솔리드 박스 문) → 좌우 선틀 + 상인방으로 분할
--  2. 상가 StorefrontCollider(보이지 않는 충돌벽) → 문 폭 개구부로 분할
--  3. 상가 EntranceHandle(CanCollide=true), WoodSlat(1층 정면 클래딩) → 통과 가능
--  4. 학교 GateBar/GateRib/GateArchCap(자바라 정문 봉인) → 개구부 + DoorSet fold 문
--  5. 아파트 Body(솔리드 몸통) → 1층 로비 개구부는 RoomShell이, DoorLeaf 봉인 해제는 여기서
--
-- 개구부 원칙: 지나갈 구간은 CanCollide=false, 남는 벽은 좌우/상부 분할로 채운다.
-- 모든 치수는 기본적으로 미터 단위이며, 빌드 후 파트 분할·체적 정리는 로컬 stud 좌표계로 처리한다
-- (stud 좌표를 Geometry.box에 직접 넘기지 않는다).

local Geometry = require(script.Parent.Parent.Geometry)
local DoorSet = require(script.Parent.DoorSet)

local Opening = {}

local DOOR_H = 2.25 -- Shophouse EntranceDoor 높이(프레임 중심 y = doorH/2 + 0.12)
local JAMB_W = 0.09 -- 선틀 폭(Shophouse와 동일)

export type DoorSpec = {
	doorX: number, -- 문 중심 x (미터)
	doorW: number, -- 문 폭 (미터)
	faceZ: number, -- 정면 벽면 z (미터)
	dir: number, -- 정면 방향(+1=남, -1=북)
	doorH: number?, -- 문 상단 높이(미터, 기본 2.25)
	worldCF: CFrame?, -- 문 개구부 중심 월드 자세(studs, 선택)
}

-- ── 내부 유틸 ─────────────────────────────────────────────

local function safeDestroy(inst: Instance?)
	if inst then
		if inst:IsA("BasePart") then
			(inst :: BasePart).CanCollide = false
		end
		inst:Destroy()
	end
end

local function findAll(model: Instance, name: string): { Instance }
	local out: { Instance } = {}
	for _, d in model:GetDescendants() do
		if d.Name == name then
			table.insert(out, d)
		end
	end
	return out
end

-- ── 상가 출입문 언래핑 ─────────────────────────────────────

-- 솔리드 EntranceDoorFrame 1개를 로컬 stud 좌표계 기준 좌/우 선틀 + 상인방 3개로 분할한다.
local function splitSolidFrame(frame: BasePart, model: Model, jambS: number)
	local fcf = frame.CFrame
	local fs = frame.Size
	local fmat = frame.Material
	local fcol = frame.Color
	local parentInst: Instance = frame.Parent or model
	safeDestroy(frame)

	local function makeFramePart(partSize: Vector3, localOffset: Vector3)
		local part = Instance.new("Part")
		part.Name = "EntranceDoorFrame"
		part.Anchored = true
		part.CanCollide = true
		part.Material = fmat
		part.Color = fcol
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = partSize
		part.CFrame = fcf * CFrame.new(localOffset)
		part.Parent = parentInst
	end

	-- 좌 선틀, 우 선틀, 상인방(높이 = jambS). 문 통로 체적은 완전히 비운다.
	makeFramePart(Vector3.new(jambS, fs.Y, fs.Z), Vector3.new(-(fs.X - jambS) / 2, 0, 0))
	makeFramePart(Vector3.new(jambS, fs.Y, fs.Z), Vector3.new((fs.X - jambS) / 2, 0, 0))
	local lintelW = math.max(jambS, fs.X - 2 * jambS)
	makeFramePart(Vector3.new(lintelW, jambS, fs.Z), Vector3.new(0, (fs.Y - jambS) / 2, 0))
end

-- EntranceDoorFrame(솔리드 박스) → 좌우 선틀 + 상인방. 문 구간은 비워 통과 가능하게 한다.
-- 실내 상가(선틀형, 부품 크기가 이미 얇음)는 그대로 둔다.
local function unwrapEntranceFrame(model: Model, spec: DoorSpec): boolean
	local spm = Geometry.m2s(1)
	local doorH = spec.doorH or DOOR_H
	local jambS = JAMB_W * spm
	local unwrapped = false
	for _, f in findAll(model, "EntranceDoorFrame") do
		if not f:IsA("BasePart") then
			continue
		end
		local frame = f :: BasePart
		-- 솔리드 프레임 판정(stud): 세로·가로 모두 개구부 65% 이상인 단일 박스만 분할
		if frame.Size.Y < doorH * spm * 0.65 or frame.Size.X < spec.doorW * spm * 0.65 then
			continue
		end
		splitSolidFrame(frame, model, jambS)
		unwrapped = true
	end
	return unwrapped
end

-- StorefrontCollider(보이지 않는 충돌벽)를 문 폭만 비우고 col.CFrame 로컬 stud 기준으로 좌우로 나눈다.
local function splitStorefrontColliders(model: Model, spec: DoorSpec): number
	local changed = 0
	local spm = Geometry.m2s(1)
	local doorH = spec.doorH or DOOR_H
	local doorWS = spec.doorW * spm
	local minSeg = 0.05 * spm

	local function splitColliderAtLocal(col: BasePart, localCenter: Vector3): boolean
		if math.abs(localCenter.Z) > col.Size.Z / 2 + 1.5 * spm then
			return false
		end
		local halfX = col.Size.X / 2
		local cutL = localCenter.X - doorWS / 2
		local cutR = localCenter.X + doorWS / 2
		if math.min(halfX, cutR) - math.max(-halfX, cutL) <= 0.005 then
			return false
		end

		local colCF = col.CFrame
		local colSize = col.Size
		local colColor = col.Color
		local colMat = col.Material
		local colCanQuery = col.CanQuery
		local colParent: Instance = col.Parent or model
		local oldName = col.Name
		safeDestroy(col)

		local function rebuildSeg(segName: string, x0: number, x1: number)
			if x1 - x0 < minSeg then
				return
			end
			local seg = Instance.new("Part")
			seg.Name = segName
			seg.Anchored = true
			seg.Transparency = 1
			seg.CanCollide = true
			seg.CanQuery = colCanQuery
			seg.CastShadow = false
			seg.Color = colColor
			seg.Material = colMat
			seg.TopSurface = Enum.SurfaceType.Smooth
			seg.BottomSurface = Enum.SurfaceType.Smooth
			seg.Size = Vector3.new(x1 - x0, colSize.Y, colSize.Z)
			seg.CFrame = colCF * CFrame.new((x0 + x1) / 2, 0, 0)
			seg.Parent = colParent
		end

		rebuildSeg(oldName .. "_L", -halfX, math.min(cutL, halfX))
		rebuildSeg(oldName .. "_R", math.max(cutR, -halfX), halfX)
		return true
	end

	if spec.worldCF then
		local worldPos = (spec.worldCF :: CFrame).Position
		local targets: { BasePart } = {}
		for _, d in model:GetDescendants() do
			if
				d:IsA("BasePart")
				and (
					d.Name == "StorefrontCollider"
					or string.find(d.Name, "StorefrontCollider", 1, true) == 1
				)
			then
				table.insert(targets, d :: BasePart)
			end
		end
		for _, col in targets do
			local localCenter = col.CFrame:PointToObjectSpace(worldPos)
			if splitColliderAtLocal(col, localCenter) then
				changed += 1
			end
		end
	else
		for _, c in findAll(model, "StorefrontCollider") do
			if not c:IsA("BasePart") then
				continue
			end
			local col = c :: BasePart
			local yTop = col.Position.Y + col.Size.Y / 2
			local yBot = col.Position.Y - col.Size.Y / 2
			if yBot >= doorH * spm or yTop <= 0.1 * spm then
				continue
			end
			local fallbackPos = Vector3.new(spec.doorX * spm, (doorH / 2) * spm, spec.faceZ * spm)
			local localCenter = col.CFrame:PointToObjectSpace(fallbackPos)
			if splitColliderAtLocal(col, localCenter) then
				changed += 1
			end
		end
	end
	return changed
end

local OBSTACLE_EXACT: { [string]: boolean } = {
	EntranceHandle = true,
	WoodSlat = true,
	Awning = true,
	FacadeCanopy = true,
	ShutterBox = true,
	Balcony_1 = true,
	Canopy = true,
	Mullion = true,
	Storefront = true,
	Sign = true,
	Trim = true,
	GateFrame = true,
	DeckRail = true,
	PilotiPillar = true,
}

local OBSTACLE_SUBSTRINGS: { string } = {
	"Handle",
	"Slat",
	"Awning",
	"Balcony",
	"Mullion",
	"Sign",
	"Trim",
	"Canopy",
	"Shutter",
	"DeckRail",
	"PilotiPillar",
}

local function isEntranceObstacle(name: string): boolean
	if OBSTACLE_EXACT[name] then
		return true
	end
	if
		string.find(name, "Storefront", 1, true) ~= nil
		and string.find(name, "StorefrontCollider", 1, true) == nil
	then
		return true
	end
	for _, sub in OBSTACLE_SUBSTRINGS do
		if string.find(name, sub, 1, true) ~= nil then
			return true
		end
	end
	return false
end

-- ── 학교 정문(자바라 게이트) ───────────────────────────────

-- GateBar/GateRib/GateArchCap를 모아 접히는 fold 문으로 바꾼다(통행 개방).
local function collectGateParts(schoolModel: Model): { Instance }?
	local bar = schoolModel:FindFirstChild("GateBar", true)
	if not (bar and bar:IsA("BasePart")) then
		return nil
	end
	local parts: { Instance } = { bar }
	for _, d in schoolModel:GetDescendants() do
		local n = d.Name
		if n == "GateRib" or n == "GateArchCap" then
			table.insert(parts, d)
		end
	end
	return parts
end

-- ── 공개 API ───────────────────────────────────────────────

-- 개구부 검증 마커: TraversalProbe가 읽는 월드 좌표·폭·높이를 모델 속성으로 기록한다.
-- worldCF: 개구부 중심(바닥~상단 중간, studs) 자세. doorW/doorH: 미터.
function Opening.markOpening(model: Model, worldCF: CFrame, doorW: number, doorH: number)
	model:SetAttribute("openingWorldCF", worldCF)
	model:SetAttribute("openingDoorW", doorW)
	model:SetAttribute("openingDoorH", doorH)
end

-- 개구부 통과 체적 안의 장식·돌출·솔리드 프레임 충돌 장애물을 정리한다(문 잎 제외).
function Opening.clearEntranceVolume(
	model: Model,
	worldCF: CFrame,
	doorW: number,
	doorH: number
): number
	local spm = Geometry.m2s(1)
	local jambS = JAMB_W * spm
	local probe = Instance.new("Part")
	probe.Anchored = true
	probe.CanCollide = false
	probe.CanQuery = false
	probe.Transparency = 1
	probe.Size = Vector3.new(doorW * 0.9, doorH * 0.9, 1.5) * spm
	probe.CFrame = worldCF
	probe.Parent = workspace

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { model }
	local parts = workspace:GetPartsInPart(probe, overlap)
	probe:Destroy()

	local cleared = 0
	for _, inst in parts do
		if not inst:IsA("BasePart") then
			continue
		end
		local part = inst :: BasePart
		if not part.CanCollide then
			continue
		end
		if part:GetAttribute("DoorState") ~= nil or part:GetAttribute("DoorLeaf") == true then
			continue
		end
		if part.Name == "EntranceDoorFrame" then
			if part.Size.X >= doorW * spm * 0.65 and part.Size.Y >= doorH * spm * 0.65 then
				splitSolidFrame(part, model, jambS)
			else
				part.CanCollide = false -- 얇은 문틀은 장식이다. 지나가는 사람이 걸리지 않게 한다
			end
			cleared += 1
			continue
		end
		if isEntranceObstacle(part.Name) then
			part.CanCollide = false
			cleared += 1
		end
	end
	return cleared
end

-- 상가 모델의 정면 출입구를 개구부로 만들고, 문 잎이 있으면 DoorSet 옵션을 돌려준다.
-- 개구부 크기: 폭 spec.doorW, 높이 spec.doorH(기본 2.25). 최소 0.9m 통로 보장은 호출자가 doorW로 한다.
-- 반환: 바인딩에 쓸 DoorSet 옵션(문이 없으면 nil). 이미 개방된 모델이면 nil(멱등).
function Opening.carveEntrance(model: Model, spec: DoorSpec): (DoorSet.BindOptions?, string?)
	if model:GetAttribute("openingCarved") == true then
		return nil, "already"
	end
	if spec.doorW < 0.9 then
		return nil, "too-narrow"
	end

	local unwrapped = unwrapEntranceFrame(model, spec)
	splitStorefrontColliders(model, spec)
	if spec.worldCF then
		Opening.clearEntranceVolume(model, spec.worldCF, spec.doorW, spec.doorH or DOOR_H)
	end

	-- EntranceDoorGlass(문 유리)는 시각 요소로 CanCollide=false 유지 — 그대로 둔다.
	model:SetAttribute("openingCarved", true)
	local opts: DoorSet.BindOptions = { kind = "hinge", openYaw = 100 }
	if unwrapped then
		-- 언래핑했으면 문 잎(유리)도 열 수 있게 표시만 둔다(충돌 없음, 시각 전환).
		local glass = model:FindFirstChild("EntranceDoorGlass", true)
		if glass and glass:IsA("BasePart") then
			glass:SetAttribute("DoorLeaf", true)
			opts.promptAnchor = glass
		end
	end
	return opts, nil
end

-- 학교 정문 자바라 게이트를 열 수 있는 fold 문으로 바꾼다. 게이트가 없으면 false.
function Opening.openSchoolGate(schoolModel: Model): boolean
	if schoolModel:GetAttribute("gateOpened") == true then
		return false
	end
	local parts = collectGateParts(schoolModel)
	if not parts then
		return false
	end

	-- GateBar(긴 몸통)에 fold 스팬 표시, GateRib/GateArchCap에 축상 위치(t) 부여.
	local bar = parts[1] :: BasePart
	local gateX = bar.Position.X
	local z0, z1 = math.huge, -math.huge
	for _, p in parts do
		if p:IsA("BasePart") then
			local pos = (p :: BasePart).Position
			z0 = math.min(z0, pos.Z)
			z1 = math.max(z1, pos.Z)
		end
	end
	local span = z1 - z0
	if span < 1.0 then
		return false
	end
	-- 게이트 폭 방향(모델 회전 전 로컬 Z)에 DoorFoldT 부여: rib 배치 규칙과 동일한 비율.
	for _, p in parts do
		if not p:IsA("BasePart") then
			continue
		end
		local part = p :: BasePart
		part:SetAttribute("DoorLeaf", true)
		part:SetAttribute("DoorFoldT", (part.Position.Z - z0) / span)
		if part.Name == "GateBar" then
			part:SetAttribute("DoorFoldSpan", true)
		end
	end

	local bindOpts: DoorSet.BindOptions = {
		kind = "fold",
		foldLen = 0.9, -- 완전히 접어 게이트 기둥 옆에 모은다(stud)
		promptAnchor = bar,
	}
	DoorSet.bindDoor(bar, "school-gate", bindOpts)
	schoolModel:SetAttribute("gateOpened", true)
	_ = gateX
	return true
end

return Opening
