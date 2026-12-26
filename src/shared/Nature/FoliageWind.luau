--!strict
--!native
-- 5월 초 미세 바람(클라이언트 전용, ENGINEERING.md Domain D 준수):
--   * RunService.PreRender 에서 os.clock() 절대 시각으로 위상을 계산 → dt 와 완전 무관.
--   * 카메라 반경 85m 밖 및 카메라 후방 시야(frustum) 밖 나무·풀에는 작업량 0.
--   * 스트리밍 아웃(GetInstanceRemovedSignal / Parent == nil) 즉시 테이블 정리.
--   * 명시적 FoliageWind.cleanup() 으로 모든 연결 해제.
--   * Workspace.GlobalWind 를 공식 가이드(https://create.roblox.com/docs/environment/global-wind.md)대로 구동.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config)

local FoliageWind = {}

local SPM = Config.StudsPerMeter
local ACTIVE_RADIUS_STUDS = 85 * SPM
local ACTIVE_RADIUS_SQ = ACTIVE_RADIUS_STUDS * ACTIVE_RADIUS_STUDS
local UPDATE_INTERVAL = 0.05 -- 20 Hz 시각 갱신(절대 시각 os.clock 기준)

local BASE_WIND = Vector3.new(2.2, 0, 1.0)
local GUST_WIND = Vector3.new(3.8, 0, 1.8)
local RAIN_WIND_BOOST = 1.65

export type Stats = {
	registered: number,
	activeLastFrame: number,
	gustFactor: number,
	rainBoost: number,
}

type SwayEntry = {
	part: BasePart,
	origin: CFrame,
	pos: Vector3,
	phase: number,
	ampRad: number,
	freq: number,
	pivotBottomY: number, -- 0 = center pivot, >0 = shift down to root base before tilting
}

local entries: { [BasePart]: SwayEntry } = {}
local connections: { RBXScriptConnection } = {}
local moveParts: { BasePart } = {}
local moveCFrames: { CFrame } = {}
local started = false
local lastUpdateClock = 0
local activeLastFrame = 0
local lastGustFactor = 0
local currentRainBoost = 1.0

local function isRainWeather(): boolean
	local wp = workspace:GetAttribute("WeatherPreset")
	if type(wp) == "string" and wp ~= "" then
		local low = string.lower(wp :: string)
		return low == "rain" or low == "rainy" or low == "shower"
	end
	local wo = workspace:GetAttribute("WeatherOverride")
	if type(wo) == "string" and wo ~= "" then
		local low = string.lower(wo :: string)
		return low == "rain" or low == "rainy" or low == "shower"
	end
	return false
end

local function registerPart(inst: Instance, isGrass: boolean, forcePivotBottom: boolean?)
	if not inst:IsA("BasePart") or entries[inst] then
		return
	end
	if not inst.Anchored then
		return
	end
	local p = inst.Position
	local phase = (p.X * 0.045 + p.Z * 0.032) % (math.pi * 2)
	local pivotBottom = forcePivotBottom == true or inst:GetAttribute("WindPivotBottom") == true
	entries[inst] = {
		part = inst,
		origin = inst.CFrame,
		pos = p,
		phase = phase,
		ampRad = if isGrass
			then math.rad(2.6)
			elseif pivotBottom then math.rad(0.6)
			else math.rad(1.25),
		freq = if isGrass then 2.3 elseif pivotBottom then 0.85 else 1.1,
		pivotBottomY = if pivotBottom then inst.Size.Y * 0.5 else 0,
	}
end

local TREE_ROLES: { [string]: boolean } = {
	LaneTree = true,
	SouthRoadTree = true,
	Gangnam1WestTree = true,
	VacantTree = true,
	ParkTree = true,
	ForestTree = true,
	TreeCanopy = true,
	AptTree = true,
	CourtyardTree = true,
}

local function scanDistrictFoliage(district: Instance)
	for i, inst in district:GetDescendants() do
		if not started then
			return
		end
		if inst:IsA("MeshPart") and not entries[inst] and inst.Anchored then
			local lowerName = string.lower(inst.Name)
			-- Tree_* 템플릿의 Trunk 메시는 지면에 고정 유지하고 Leaves/수관 메시만 흔든다
			if lowerName == "trunk" or string.find(lowerName, "trunk") ~= nil then
				continue
			end
			local roleAttr = inst:GetAttribute("Role")
			local role = if type(roleAttr) == "string" then roleAttr else ""
			local parentName = if inst.Parent then inst.Parent.Name else ""
			local isTreeRole = TREE_ROLES[role] == true
			local isTreeModel = string.sub(parentName, 1, 5) == "Tree_"
				and inst.Position.Y > 1.8 * SPM
			if
				(isTreeRole or isTreeModel) and (not inst.CanCollide or inst.Position.Y > 2.2 * SPM)
			then
				registerPart(inst, false, true)
			end
		end
		if i % 8000 == 0 then
			task.wait()
		end
	end
end

local function unregisterPart(inst: Instance)
	if inst:IsA("BasePart") then
		entries[inst] = nil
	end
end

local function bindTag(tagName: string, isGrass: boolean)
	for _, inst in CollectionService:GetTagged(tagName) do
		registerPart(inst, isGrass)
	end
	table.insert(
		connections,
		CollectionService:GetInstanceAddedSignal(tagName):Connect(function(inst: Instance)
			registerPart(inst, isGrass)
		end)
	)
	table.insert(
		connections,
		CollectionService:GetInstanceRemovedSignal(tagName):Connect(unregisterPart)
	)
end

function FoliageWind.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	lastUpdateClock = os.clock()

	pcall(function()
		workspace.GlobalWind = BASE_WIND
	end)

	bindTag("WindCanopy", false)
	bindTag("WindGrass", true)

	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if district then
		task.spawn(scanDistrictFoliage, district)
	end
	table.insert(
		connections,
		workspace.ChildAdded:Connect(function(child: Instance)
			if child.Name == Config.DistrictFolderName then
				task.spawn(scanDistrictFoliage, child)
			end
		end)
	)

	table.insert(
		connections,
		RunService.PreRender:Connect(function(_dt: number)
			local now = os.clock()
			if now - lastUpdateClock < UPDATE_INTERVAL then
				return
			end
			lastUpdateClock = now

			-- dt 무관 절대 시각 기반 완만한 5월 산들바람(비 올 때 바람 세기 자동 증폭)
			local targetRain = if isRainWeather() then RAIN_WIND_BOOST else 1.0
			currentRainBoost += (targetRain - currentRainBoost) * 0.12

			local gustWave = 0.5 + 0.5 * math.sin(now * 0.42)
			local gustFactor = gustWave * gustWave
			lastGustFactor = gustFactor
			pcall(function()
				workspace.GlobalWind = (BASE_WIND + GUST_WIND * gustFactor) * currentRainBoost
			end)

			local cam = workspace.CurrentCamera
			if not cam then
				activeLastFrame = 0
				return
			end
			local camCF = cam.CFrame
			local camPos = camCF.Position
			local camLook = camCF.LookVector

			table.clear(moveParts)
			table.clear(moveCFrames)
			local strength = (0.65 + 0.50 * gustFactor) * currentRainBoost
			local freqMul = if currentRainBoost > 1.2 then 1.2 else 1.0

			for part, e in entries do
				if not part.Parent or not part:IsDescendantOf(workspace) then
					entries[part] = nil
					continue
				end
				local dx = e.pos.X - camPos.X
				local dy = e.pos.Y - camPos.Y
				local dz = e.pos.Z - camPos.Z
				local d2 = dx * dx + dy * dy + dz * dz
				if d2 > ACTIVE_RADIUS_SQ then
					continue
				end
				-- 카메라 뒤쪽(시야 밖) 나무·풀 건너뜀(10m 근접 시야 가장자리는 유지)
				if d2 > 1200 then
					local invD = 1 / math.sqrt(d2)
					local dot = (dx * camLook.X + dy * camLook.Y + dz * camLook.Z) * invD
					if dot < 0.15 then
						continue
					end
				end

				local f = e.freq * freqMul
				local s1 = math.sin(now * f + e.phase)
				local s2 = math.sin(now * (f * 1.63) + e.phase * 1.7) * 0.35
				local angle = (s1 + s2) * e.ampRad * strength
				table.insert(moveParts, part)
				if e.pivotBottomY > 0 then
					local shift = e.pivotBottomY
					table.insert(
						moveCFrames,
						e.origin
							* CFrame.new(0, -shift, 0)
							* CFrame.Angles(angle * 0.6, 0, angle)
							* CFrame.new(0, shift, 0)
					)
				else
					table.insert(moveCFrames, e.origin * CFrame.Angles(angle * 0.6, 0, angle))
				end
			end

			activeLastFrame = #moveParts
			if activeLastFrame > 0 then
				workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end)
	)
end

function FoliageWind.stats(): Stats
	local total = 0
	for _ in entries do
		total += 1
	end
	return {
		registered = total,
		activeLastFrame = activeLastFrame,
		gustFactor = math.floor(lastGustFactor * 1000 + 0.5) / 1000,
		rainBoost = math.floor(currentRainBoost * 100 + 0.5) / 100,
	}
end

function FoliageWind.cleanup()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
	for part, e in entries do
		if part.Parent then
			part.CFrame = e.origin
		end
	end
	table.clear(entries)
	table.clear(moveParts)
	table.clear(moveCFrames)
	activeLastFrame = 0
	lastGustFactor = 0
	currentRainBoost = 1.0
	started = false
end

return FoliageWind
