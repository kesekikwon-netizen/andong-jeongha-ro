--!strict
--!native
-- 거리 미세 움직임 컨트롤러 (클라이언트 전용, 60 fps 보장):
--   1. 상가 돌출 간판(LandmarkBlade) · 차양(AwningFabric) · 가로등 배너 · 깃발의 미세 바람 흔들림
--   2. 2~3층 주거 발코니 난간에 경량 클라이언트 전용 빨랫줄·빨래(최대 14곳)를 걸어 부드럽게 펄럭이게 함
--   3. 카메라 반경 55m + 후방 시야 컬링, 20 Hz 단일 workspace:BulkMoveTo(할당 0건)
--   4. 비(WeatherPreset="rain")일 때 바람 진폭·속도 자동 증폭, stop() 시 모든 원본 CFrame 완벽 복원.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local StreetMotion = {}

local SPM = Config.StudsPerMeter
local ACTIVE_RADIUS_M = 55
local ACTIVE_RADIUS_STUDS = ACTIVE_RADIUS_M * SPM
local ACTIVE_RADIUS_SQ = ACTIVE_RADIUS_STUDS * ACTIVE_RADIUS_STUDS
local UPDATE_INTERVAL = 0.05 -- 20 Hz
local MAX_LAUNDRY_LINES = 12
local MIN_LAUNDRY_SPACING_M = 22

type MotionKind = "sign" | "awning" | "banner" | "flag" | "laundry"

type MotionEntry = {
	part: BasePart,
	kind: MotionKind,
	origin: CFrame,
	pos: Vector3,
	phase: number,
	ampRad: number,
	freq: number,
	pivotOffset: Vector3, -- 로컬 피벗 오프셋(상단/벽면 기준 회전)
	axisX: number,
	axisY: number,
	axisZ: number,
	owned: boolean, -- true = StreetMotionLocal 이 생성한 클라이언트 전용 파트
}

export type Stats = {
	signs: number,
	awnings: number,
	banners: number,
	flags: number,
	laundryLines: number,
	laundryCloths: number,
	totalRegistered: number,
	activeLastFrame: number,
	avgStepMs: number,
	rainBoost: number,
}

local LAUNDRY_COLORS: { Color3 } = {
	Color3.fromRGB(242, 240, 234), -- 아이보리 수건
	Color3.fromRGB(192, 214, 232), -- 연하늘 셔츠
	Color3.fromRGB(234, 224, 202), -- 크림 시트
	Color3.fromRGB(198, 220, 208), -- 연민트 티셔츠
	Color3.fromRGB(228, 202, 202), -- 연살구 수건
	Color3.fromRGB(224, 228, 234), -- 밝은 회백색
}

local started = false
local localFolder: Folder? = nil
local entries: { MotionEntry } = {}
local registeredSet: { [BasePart]: boolean } = {}
local moveParts: { BasePart } = {}
local moveCFrames: { CFrame } = {}
local connections: { RBXScriptConnection } = {}
local laundryAnchorsM: { Vector3 } = {}

local countSigns = 0
local countAwnings = 0
local countBanners = 0
local countFlags = 0
local countLaundryLines = 0
local countLaundryCloths = 0
local activeLastFrame = 0
local avgStepMs = 0
local hasStepSample = false
local lastUpdateClock = 0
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

local function registerEntry(
	part: BasePart,
	kind: MotionKind,
	ampRad: number,
	freq: number,
	pivotOffset: Vector3,
	axisX: number,
	axisY: number,
	axisZ: number,
	owned: boolean
)
	if registeredSet[part] then
		return
	end
	registeredSet[part] = true
	local p = part.Position
	local phase = (p.X * 0.063 + p.Z * 0.047 + p.Y * 0.09) % (math.pi * 2)
	table.insert(entries, {
		part = part,
		kind = kind,
		origin = part.CFrame,
		pos = p,
		phase = phase,
		ampRad = ampRad,
		freq = freq,
		pivotOffset = pivotOffset,
		axisX = axisX,
		axisY = axisY,
		axisZ = axisZ,
		owned = owned,
	})
	if kind == "sign" then
		countSigns += 1
	elseif kind == "awning" then
		countAwnings += 1
	elseif kind == "banner" then
		countBanners += 1
	elseif kind == "flag" then
		countFlags += 1
	elseif kind == "laundry" then
		countLaundryCloths += 1
	end
end

local function isTooCloseToLaundry(posM: Vector3): boolean
	local minD2 = MIN_LAUNDRY_SPACING_M * MIN_LAUNDRY_SPACING_M
	for _, prev in laundryAnchorsM do
		local dx = prev.X - posM.X
		local dz = prev.Z - posM.Z
		if dx * dx + dz * dz < minD2 then
			return true
		end
	end
	return false
end

-- 실제 2~3층 발코니 수평 난간 위에 경량 클라이언트 전용 건조대·빨랫줄 + 빨래 4장 부착(충돌 0, 서버 파트 0)
local function attachLaundryLine(rail: BasePart, parent: Instance)
	if countLaundryLines >= MAX_LAUNDRY_LINES then
		return
	end
	-- 경사진 계단 손잡이 등 비수평 난간 제외
	if math.abs(rail.CFrame.UpVector.Y) < 0.98 then
		return
	end
	local posM = rail.Position / SPM
	if isTooCloseToLaundry(posM) then
		return
	end

	-- 난간 장변 축을 구한다(X 또는 Z)
	local sz = rail.Size
	local alongX = sz.X >= sz.Z
	local spanStuds = math.min(if alongX then sz.X else sz.Z, 4.2 * SPM)
	if spanStuds < 1.8 * SPM then
		return
	end
	local lineLen = math.max(1.5 * SPM, spanStuds * 0.72)

	table.insert(laundryAnchorsM, posM)
	countLaundryLines += 1

	local lineModel = Instance.new("Model")
	lineModel.Name = string.format("BalconyLaundry_%02d", countLaundryLines)
	lineModel.Parent = parent

	-- 난간 상단 위 0.54m 높이에 양끝 지주 + 얇은 빨랫줄 설치(빨래 밑단이 난간 상단을 +10cm 여유로 비켜 겹침 0)
	local postH = 0.54 * SPM
	local railTopCF = rail.CFrame * CFrame.new(0, sz.Y * 0.5, 0)
	local alignedRailCF = if alongX
		then railTopCF
		else railTopCF * CFrame.Angles(0, math.pi * 0.5, 0)
	local alignedCF = alignedRailCF * CFrame.new(0, postH, 0)

	for _, side in { -1, 1 } do
		local post = Instance.new("Part")
		post.Name = if side < 0 then "LaundryPostL" else "LaundryPostR"
		post.Anchored = true
		post.CanCollide = false
		post.CanTouch = false
		post.CanQuery = false
		post.CastShadow = false
		post.Material = Enum.Material.Metal
		post.Color = Color3.fromRGB(162, 166, 172)
		post.Size = Vector3.new(0.08, postH, 0.08)
		post.CFrame = alignedRailCF * CFrame.new(side * (lineLen * 0.5), postH * 0.5, 0)
		post.Parent = lineModel
	end

	local cord = Instance.new("Part")
	cord.Name = "Clothesline"
	cord.Anchored = true
	cord.CanCollide = false
	cord.CanTouch = false
	cord.CanQuery = false
	cord.CastShadow = false
	cord.Material = Enum.Material.SmoothPlastic
	cord.Color = Color3.fromRGB(210, 212, 216)
	cord.Size = Vector3.new(lineLen, 0.07, 0.07)
	cord.CFrame = alignedCF
	cord.Parent = lineModel

	local clothCount = 4
	local seed = math.abs(math.floor(posM.X * 19 + posM.Z * 31))
	for i = 1, clothCount do
		local t = (i - 0.5) / clothCount - 0.5
		local u = t * (lineLen * 0.84)
		local wM = 0.32 + ((seed + i * 3) % 3) * 0.07
		local hM = 0.34 + ((seed + i * 5) % 3) * 0.05 -- 최대 0.44m (< 0.54m 지주 높이, 난간 겹침 0)
		local col = LAUNDRY_COLORS[((seed + i * 2) % #LAUNDRY_COLORS) + 1]

		local cloth = Instance.new("Part")
		cloth.Name = string.format("LaundryCloth_%d", i)
		cloth.Anchored = true
		cloth.CanCollide = false
		cloth.CanTouch = false
		cloth.CanQuery = false
		cloth.CastShadow = false
		cloth.Material = Enum.Material.Fabric
		cloth.Color = col
		cloth.Size = Vector3.new(wM * SPM, hM * SPM, 0.05 * SPM)
		cloth.CFrame = alignedCF * CFrame.new(u, -(hM * 0.5 * SPM + 0.03), 0)
		cloth.Parent = lineModel

		-- 상단 빨랫줄 고정변(pivotOffset = +Y * halfH)을 축으로 X축 펄럭임
		registerEntry(
			cloth,
			"laundry",
			math.rad(8.5 + (i % 3) * 1.6),
			2.4 + (i % 3) * 0.35,
			Vector3.new(0, hM * 0.5 * SPM, 0),
			1.0,
			0.18,
			0.12,
			true
		)
	end
end

local function inspectPart(d: BasePart, folder: Instance)
	if not d.Anchored or d.Transparency >= 0.95 then
		return
	end
	local name = d.Name
	local roleAttr = d:GetAttribute("Role")
	local role = if type(roleAttr) == "string" then roleAttr else ""
	local posY = d.Position.Y

	-- 보행자 높이 충돌체(문·벽·바닥·연석)는 절대 건드리지 않는다
	if d.CanCollide and posY < 2.35 * SPM then
		return
	end

	-- 1) 상가 돌출 블레이드 간판(LandmarkBlade / BladeSign): 벽면 쪽 미세 흔들림
	if
		(name == "LandmarkBlade" or name == "BladeSign" or role == "BladeSign")
		and posY >= 2.2 * SPM
		and d.Size.Magnitude < 24
	then
		registerEntry(
			d,
			"sign",
			math.rad(0.7),
			1.55,
			Vector3.new(0, 0, -d.Size.Z * 0.48),
			0.0,
			1.0,
			0.25,
			false
		)
		return
	end

	-- 2) 상가 천 차양 앞자락(AwningValance) · 천막(AwningFabric): 상단 축 펄럭임
	if name == "AwningValance" and posY >= 2.0 * SPM and d.Size.Magnitude < 32 then
		registerEntry(
			d,
			"awning",
			math.rad(2.4),
			2.25,
			Vector3.new(0, d.Size.Y * 0.5, 0),
			1.0,
			0.0,
			0.12,
			false
		)
		return
	end
	if
		(role == "AwningFabric" or name == "AwningFabric")
		and posY >= 2.1 * SPM
		and d.Size.Magnitude < 32
	then
		registerEntry(
			d,
			"awning",
			math.rad(0.65),
			1.75,
			Vector3.new(0, d.Size.Y * 0.5, -d.Size.Z * 0.45),
			1.0,
			0.0,
			0.10,
			false
		)
		return
	end

	-- 3) 가로등 배너(RoadsideLamp Banner / Banner): 상단 축 흔들림
	if
		(
			(role == "RoadsideLamp" and string.find(name, "Banner") ~= nil)
			or name == "Banner"
			or name == "StreetBanner"
		)
		and posY >= 2.6 * SPM
		and d.Size.Magnitude < 16
	then
		registerEntry(
			d,
			"banner",
			math.rad(2.4),
			2.1,
			Vector3.new(0, d.Size.Y * 0.5, 0),
			0.85,
			0.35,
			0.5,
			false
		)
		return
	end

	-- 4) 깃발·페넌트(놀이터 성·학교 등, 깃대 및 실내 FlagBoard/간판 제외): 활발한 천 파동
	if
		(string.find(name, "Flag") ~= nil or string.find(name, "Pennant") ~= nil)
		and string.find(name, "Pole") == nil
		and string.find(name, "pole") == nil
		and string.find(name, "Board") == nil
		and string.find(name, "Sign") == nil
		and string.find(name, "Stone") == nil
		and role ~= "ShopProp"
		and d.Size.Magnitude < 16
	then
		registerEntry(
			d,
			"flag",
			math.rad(6.0),
			2.9,
			Vector3.new(-d.Size.X * 0.48, 0, 0),
			0.2,
			1.0,
			0.35,
			false
		)
		return
	end

	-- 5) 2~3층 실제 개방 주거 발코니 수평 난간 탐색 → 경량 클라이언트 빨랫줄 설치
	--    (옥상 안전난간 RoofRailing/RailTop, 계단참 LandingRail, 유리 앞 BalconySafetyRail 엄격 제외)
	local parentName = if d.Parent then d.Parent.Name else ""
	local isNonBalconyRail = name == "RailTop"
		or name == "LandingRail"
		or name == "BalconySafetyRail"
		or string.find(name, "Stair") ~= nil
		or string.find(name, "Roof") ~= nil
		or string.find(name, "Safety") ~= nil
		or parentName == "RoofRailing"
		or string.find(parentName, "Roof") ~= nil
		or string.find(parentName, "Stair") ~= nil
	if
		countLaundryLines < MAX_LAUNDRY_LINES
		and not isNonBalconyRail
		and posY >= 3.8 * SPM
		and posY <= 13.5 * SPM
		and d.Size.Y < 1.35 * SPM
		and (
			name == "RailingTopRail"
			or role == "RailingTopRail"
			or string.match(name, "^Rail_%d+") ~= nil
			or string.find(name, "BalconyRail") ~= nil
			or string.find(name, "JulietRail") ~= nil
		)
	then
		attachLaundryLine(d, folder)
	end
end

local function scanDistrict(district: Instance, folder: Instance)
	for i, inst in district:GetDescendants() do
		if not started or localFolder ~= folder then
			return
		end
		if inst:IsA("BasePart") then
			inspectPart(inst, folder)
		end
		if i % 8000 == 0 then
			task.wait()
		end
	end
end

function StreetMotion.stats(): Stats
	return {
		signs = countSigns,
		awnings = countAwnings,
		banners = countBanners,
		flags = countFlags,
		laundryLines = countLaundryLines,
		laundryCloths = countLaundryCloths,
		totalRegistered = #entries,
		activeLastFrame = activeLastFrame,
		avgStepMs = math.floor(avgStepMs * 1000 + 0.5) / 1000,
		rainBoost = math.floor(currentRainBoost * 100 + 0.5) / 100,
	}
end

function StreetMotion.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	lastUpdateClock = os.clock()

	local folder = Instance.new("Folder")
	folder.Name = "StreetMotionLocal"
	folder.Parent = workspace
	localFolder = folder

	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if district then
		task.spawn(scanDistrict, district, folder)
	end
	table.insert(
		connections,
		workspace.ChildAdded:Connect(function(child: Instance)
			if child.Name == Config.DistrictFolderName and localFolder then
				task.spawn(scanDistrict, child, localFolder)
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

			local cam = workspace.CurrentCamera
			if not cam or #entries == 0 then
				activeLastFrame = 0
				return
			end

			local t0 = os.clock()
			local targetRainBoost = if isRainWeather() then 1.65 else 1.0
			currentRainBoost += (targetRainBoost - currentRainBoost) * 0.15

			local gustWave = 0.5 + 0.5 * math.sin(now * 0.52)
			local windStrength = (0.68 + 0.48 * gustWave * gustWave) * currentRainBoost

			local camCF = cam.CFrame
			local camPos = camCF.Position
			local camLook = camCF.LookVector

			table.clear(moveParts)
			table.clear(moveCFrames)

			for i = #entries, 1, -1 do
				local e = entries[i]
				local part = e.part
				if not part.Parent or not part:IsDescendantOf(workspace) then
					registeredSet[part] = nil
					if e.kind == "sign" then
						countSigns = math.max(0, countSigns - 1)
					elseif e.kind == "awning" then
						countAwnings = math.max(0, countAwnings - 1)
					elseif e.kind == "banner" then
						countBanners = math.max(0, countBanners - 1)
					elseif e.kind == "flag" then
						countFlags = math.max(0, countFlags - 1)
					elseif e.kind == "laundry" then
						countLaundryCloths = math.max(0, countLaundryCloths - 1)
					end
					table.remove(entries, i)
					continue
				end

				local dx = e.pos.X - camPos.X
				local dy = e.pos.Y - camPos.Y
				local dz = e.pos.Z - camPos.Z
				local d2 = dx * dx + dy * dy + dz * dz
				if d2 > ACTIVE_RADIUS_SQ then
					continue
				end
				-- 카메라 후방 컬링(10m 근접 가장자리는 유지)
				if d2 > 1200 then
					local invD = 1 / math.sqrt(d2)
					local dot = (dx * camLook.X + dy * camLook.Y + dz * camLook.Z) * invD
					if dot < 0.12 then
						continue
					end
				end

				local freq = e.freq * (if currentRainBoost > 1.2 then 1.25 else 1.0)
				local s1 = math.sin(now * freq + e.phase)
				local s2 = math.sin(now * (freq * 1.87) + e.phase * 1.6) * 0.38
				local angle = (s1 + s2) * e.ampRad * windStrength
				local rot = CFrame.Angles(angle * e.axisX, angle * e.axisY, angle * e.axisZ)
				local piv = e.pivotOffset

				table.insert(moveParts, part)
				table.insert(moveCFrames, e.origin * CFrame.new(piv) * rot * CFrame.new(-piv))
			end

			activeLastFrame = #moveParts
			if activeLastFrame > 0 then
				workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			end

			local stepMs = (os.clock() - t0) * 1000
			if not hasStepSample then
				avgStepMs = stepMs
				hasStepSample = true
			else
				avgStepMs = avgStepMs * 0.9 + stepMs * 0.1
			end
		end)
	)
end

function StreetMotion.stop()
	if not started then
		return
	end
	started = false
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)

	-- District 의 기존 파트는 원본 CFrame 으로 깔끔하게 복원
	for _, e in entries do
		if not e.owned and e.part.Parent then
			e.part.CFrame = e.origin
		end
	end
	if localFolder then
		localFolder:Destroy()
		localFolder = nil
	end
	table.clear(entries)
	table.clear(registeredSet)
	table.clear(moveParts)
	table.clear(moveCFrames)
	table.clear(laundryAnchorsM)
	countSigns = 0
	countAwnings = 0
	countBanners = 0
	countFlags = 0
	countLaundryLines = 0
	countLaundryCloths = 0
	activeLastFrame = 0
	avgStepMs = 0
	hasStepSample = false
	currentRainBoost = 1.0
end

return StreetMotion
