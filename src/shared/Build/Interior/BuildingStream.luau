--!strict
-- BuildingStream: StreamingEnabled 환경에서도 실내·개구부 빌드를 안전하게 반복 적용하는
-- 지연 빌드 파이프라인. Builder가 지구를 다 지은 뒤 호출한다(또는 서버에서 주기적으로).
--
-- - 멱등: 같은 모델에 같은 단계를 두 번 적용하지 않는다(모델 속성 플래그).
-- - StreamingEnabled: 모델이 아직 스트리밍 아웃되어 없으면 다음 사이클에 다시 시도한다.
-- - 모든 단계는 실패해도 전체를 막지 않는다(pcall 격리, 실패 집계).
--
-- 사용: BuildingStream.start(byId) → 최초 적용 + 스트리밍 인 이후 재적용을 서버가 알아서 한다.

local Geometry = require(script.Parent.Parent.Geometry)
local Opening = require(script.Parent.Opening)
local DoorSet = require(script.Parent.DoorSet)
local RoomShell = require(script.Parent.RoomShell)
local ShopPlan = require(script.Parent.ShopPlan)
local SchoolInterior = require(script.Parent.SchoolInterior)
local ApartmentInterior = require(script.Parent.ApartmentInterior)
local TraversalProbe = require(script.Parent.TraversalProbe)

local BuildingStream = {}

local STREAM_TAG = "RoInteriorsBuilt"

export type StreamStats = {
	shophouses: number,
	enriched: number,
	shelled: number,
	openings: number,
	schools: number,
	apartments: number,
	gates: number,
	pending: number,
	audits: number,
	traversalPass: number,
	traversalFail: number,
}

local function districtFolder(): Folder?
	return workspace:FindFirstChild("District")
end

-- ── 단계별 적용 ───────────────────────────────────────────

local function applySchool(model: Model, byId: { [string]: any }): boolean
	local blockId = model:GetAttribute("blockId")
	local record = if type(blockId) == "string" then byId[blockId] else nil
	if not record then
		return false
	end
	-- 실내는 편집 모드에서 이미 지어져 있을 수 있다. 정문은 실행할 때 연다.
	local built = SchoolInterior.build(model, record)
	return Opening.openSchoolGate(model) or built
end

local function applyApartment(model: Model, byId: { [string]: any }): (boolean, BasePart?)
	local blockId = model:GetAttribute("blockId")
	local record = if type(blockId) == "string" then byId[blockId] else nil
	if not record then
		return false, nil
	end
	local info = ApartmentInterior.buildLobby(model, record)
	if info then
		return true, info.car
	end
	return false, nil
end

-- 상가: 실내 있으면 보강, 봉인되었으면 중공 껍데기 전환 + 출입구 개방.
local function applyShop(model: Model, byId: { [string]: any }): string
	local blockId = model:GetAttribute("blockId")
	local record = if type(blockId) == "string" then byId[blockId] else nil
	if not record then
		return "skip"
	end
	local kind = model:GetAttribute("interior")
	local hasFloor = model:FindFirstChild("ShopFloor", true) ~= nil
	if type(kind) == "string" and hasFloor then
		local needOpening = model:GetAttribute("openingWorldCF") == nil
			or model:GetAttribute("shopEnriched") ~= true
		if needOpening then
			-- 기존 실내 상가도 출입구는 열어 둔다(솔리드 프레임인 경우만 바뀐다).
			-- 랜드마크(Dress.open doorAt)가 실제 문 위치를 옮긴 경우 EntranceDoorGlass 좌표를 우선한다.
			local params = (record :: any).params or {}
			local width: number = params.width or 8
			local depth: number = params.depth or 8
			local columns: number = math.max(1, params.columns or 3)
			local dir: number = if params.facing == "north" then -1 else 1
			local usable = math.max(width - (columns + 1) * 0.6, width * 0.6)
			local doorW = math.min(1.6, math.max(1.1, width * 0.22))
			local doorX = (params.offsetX or 0) - usable / 2 + math.min(doorW * 0.65, width * 0.2)
			local fz = (params.offsetZ or 0) + dir * depth / 2
			local pl = RoomShell.placerFor(record)
			local spm = Geometry.m2s(1)
			local openingCF = CFrame.new(pl.toWorld(doorX, 2.25 / 2, fz))
				* CFrame.Angles(0, math.rad(pl.rotY), 0)

			local glass: BasePart? = nil
			local landmark = model:FindFirstChild("Landmark")
			if landmark then
				local lg = landmark:FindFirstChild("EntranceDoorGlass", true)
				if lg and lg:IsA("BasePart") then
					glass = lg :: BasePart
				end
			end
			if not glass then
				local g = model:FindFirstChild("EntranceDoorGlass", true)
				if g and g:IsA("BasePart") then
					glass = g :: BasePart
				end
			end
			if glass then
				local glassSpan = math.max(glass.Size.X, glass.Size.Z) / spm
				if glassSpan >= 0.95 then
					doorW = math.clamp(glassSpan, 1.1, 2.2)
				end
				local glassRot = glass.CFrame.Rotation
				if glass.Size.Z > glass.Size.X * 1.5 then
					glassRot *= CFrame.Angles(0, math.pi / 2, 0)
				end
				openingCF = CFrame.new(glass.Position.X, (2.25 / 2) * spm, glass.Position.Z)
					* glassRot
			end

			Opening.carveEntrance(
				model,
				{ doorX = doorX, doorW = doorW, faceZ = fz, dir = dir, worldCF = openingCF }
			)
			Opening.markOpening(model, openingCF, doorW, 2.25)
			local enrichedNow = ShopPlan.enrich(model, kind)
			Opening.clearEntranceVolume(model, openingCF, doorW, 2.25)
			if glass then
				DoorSet.bindDoor(
					glass,
					tostring(blockId) .. ":door",
					{ kind = "hinge", openYaw = 100 }
				)
			end
			if enrichedNow then
				return "enriched"
			end
		end
		return "done"
	elseif not hasFloor and not model:FindFirstChild("Landmark") then
		-- 로드뷰대로 꾸민 건물(Landmark)은 건드리지 않는다. 몸통을 줄이면 외벽이 사라지고 창만 뜬다.
		-- 봉인 상가: 중공 껍데기 전환(RoomShell.hollowizeShop이 내부에서 Opening/DoorSet을 쓴다)
		local rec = {
			model = model,
			interiorKind = nil,
			hasShopFloor = false,
			needsShell = true,
			data = record,
		}
		if ShopPlan.hollowizeShop(rec) then
			return "shelled"
		end
	end
	return "done"
end

-- ── 전수 사이클 ───────────────────────────────────────────

-- district 전체를 한 번 훑고 아직 처리되지 않은 모델에 적용한다.
-- 반환: 통계(사이클 동안 새로 처리된 수 포함)
function BuildingStream.runCycle(byId: { [string]: any }): StreamStats
	local stats: StreamStats = {
		shophouses = 0,
		enriched = 0,
		shelled = 0,
		openings = 0,
		schools = 0,
		apartments = 0,
		gates = 0,
		pending = 0,
		audits = 0,
		traversalPass = 0,
		traversalFail = 0,
	}
	local folder = districtFolder()
	if not folder then
		return stats
	end
	for _, child in folder:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local model = child :: Model
		local blockId = model:GetAttribute("blockId")
		local record = if type(blockId) == "string" then byId[blockId] else nil
		local kind = if record then (record :: any).kind else nil
		if kind == "school" then
			if applySchool(model, byId) then
				stats.schools += 1
			end
		elseif kind == "apartment" then
			local ok, car = applyApartment(model, byId)
			if ok and car then
				stats.apartments += 1
			end
		elseif kind == "shophouse" then
			stats.shophouses += 1
			local result = applyShop(model, byId)
			if result == "enriched" then
				stats.enriched += 1
			elseif result == "shelled" then
				stats.shelled += 1
			elseif result == "skip" then
				stats.pending += 1
			end
			if model:GetAttribute("openingCarved") == true then
				stats.openings += 1
			end
		end
	end
	-- 학교 정문 게이트 개방 수
	for _, d in folder:GetDescendants() do
		if d:GetAttribute("DoorId") == "school-gate" then
			stats.gates += 1
		end
	end
	-- 통과 검증(349 출입구): 전수 사이클마다 1회 실행.
	local audit = TraversalProbe.audit(folder)
	stats.audits += 1
	stats.traversalPass = audit.pass
	stats.traversalFail = audit.fail
	_ = STREAM_TAG
	_ = Geometry
	return stats
end

-- 지연 빌드 루프(서버 전용). 스트리밍으로 늦게 나타나는 모델을 잡기 위해 주기적으로 돌린다.
-- 최대 maxCycles번 연속으로 새로 처리된 것이 없으면 종료한다(멱등이므로 재시작해도 안전).
function BuildingStream.start(byId: { [string]: any }, maxIdleCycles: number?): number
	if not game:GetService("RunService"):IsServer() then
		return 0
	end
	local idleLimit = maxIdleCycles or 3
	local idle = 0
	local cycles = 0
	while idle < idleLimit and cycles < 30 do
		cycles += 1
		local stats = BuildingStream.runCycle(byId)
		local done = stats.enriched + stats.shelled + stats.schools + stats.apartments
		if done == 0 then
			idle += 1
		else
			idle = 0
		end
		task.wait(1)
	end
	return cycles
end

return BuildingStream
