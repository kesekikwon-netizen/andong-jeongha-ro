--!strict
-- 클라이언트 공간 환경음 컨트롤러 (Audio API 전용).
--
-- 구성:
--   1. 2D 근거리 동네 바탕음(조용한 주택가 + 새소리 + 밤 귀뚜라미 + 바람) — 실내 진입 시 EQ 로 저역만 통과
--   2. 3D 원거리 도로 교통음(강남로·강남5길·남단 간선 방향 앵커)
--   3. 3D 학교 종소리 & 운동장 아이들 소리(강남초 교사동·운동장 위치, 한국 초등학교 일과 시각 연동)
--   4. 3D 전주·가공선 변압기 웅성거림(플레이어 근처 전주를 실시간 풀링 — 407동 전역 확장 가능)
--   5. 3D 상가 출입문 종소리(플레이어 상가 출입 및 주변 상가 간헐적 열림 효과)
--   6. Quality 스위치에 따라 동시 활성 3D 이미터 수·전선 음향 자동 조절

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Audio.Catalog)
local SoundGraph = require(ReplicatedStorage.Shared.Audio.SoundGraph)
local Quality = require(ReplicatedStorage.Shared.Lighting.Quality)
local Bounds = require(ReplicatedStorage.Shared.Locomotion.Bounds)
local PlaceZones = require(script.Parent.PlaceZones)

local Soundscape = {}

local SPM = Config.StudsPerMeter
local WIRE_POOL_MAX = 4
local SHOP_CHIME_COOLDOWN = 8

-- Studio Play 검증 완료 ProSoundEffects 무료 음원(2026-12-27 IsLoaded=true 확인)
local MARKET_HUM_ASSET = "rbxassetid://9112758136" -- 63.2s, 상가거리 활기 바탕음
local RAIN_LOOP_ASSET = "rbxassetid://9112854440" -- 55.9s, 5월 봄비 바탕음
local MARKET_BASE_VOL = 0.14
local RAIN_BASE_VOL = 0.28

export type PlayerReport = {
	name: string,
	asset: string,
	isReady: boolean,
	timeLength: number,
	isPlaying: boolean,
	volume: number,
}

export type Stats = {
	zone: PlaceZones.ZoneId,
	zoneLabel: string,
	weather: string,
	isRaining: boolean,
	indoorBlend: number,
	weights: { [PlaceZones.ZoneId]: number },
	players: { PlayerReport },
}

local started = false
local rootFolder: Folder? = nil
local anchorFolder: Folder? = nil
local connections: { RBXScriptConnection } = {}
local unsubQuality: (() -> ())? = nil

-- 2D 장소·날씨 바탕 레이어(Audio API 전용)
local outdoorBus: SoundGraph.Bus? = nil
local pStreet: AudioPlayer? = nil
local pBirds: AudioPlayer? = nil
local pCrickets: AudioPlayer? = nil
local pWind: AudioPlayer? = nil
local pMarket: AudioPlayer? = nil
local pPerimeterTraffic: AudioPlayer? = nil
local pRain: AudioPlayer? = nil

-- 3D 공간 노드
local schoolBellNode: SoundGraph.SpatialNode? = nil
local schoolKidsNode: SoundGraph.SpatialNode? = nil
local trafficNodes: { SoundGraph.SpatialNode } = {}
local wireNodes: { SoundGraph.SpatialNode } = {}
local shopDoorNode: SoundGraph.SpatialNode? = nil

-- 장소별 부드러운 크로스페이드 상태
local activeZone: PlaceZones.ZoneId = "commercial"
local lastZoneWeights: { [PlaceZones.ZoneId]: number } = {
	park = 0,
	school = 0,
	apartment = 0,
	perimeter = 0,
	commercial = 1,
}
local blendedZoneMix: PlaceZones.ZoneMix = {
	street = 0.75,
	birds = 0.55,
	crickets = 0.45,
	wind = 0.65,
	market = 0.85,
	traffic = 0.8,
	schoolKids = 0.3,
}
local rainAudioBlend = 0
local lastWeatherMode = "clear"

-- 동적 탐색된 월드 포인트(미터)
local polePositionsM: { Vector3 } = {}
local shopPositionsM: { Vector3 } = {}
local shopCooldowns: { [number]: number } = {}
local lastBellIndex = -1
local wasIndoor = false
local indoorBlend = 0 -- 0 = 실외, 1 = 실내

local function resolveWeatherMode(): string
	local preset = workspace:GetAttribute("WeatherPreset")
	if type(preset) == "string" and preset ~= "" then
		local low = string.lower(preset :: string)
		if low == "rain" or low == "rainy" or low == "shower" then
			return "rain"
		end
		return "clear"
	end
	local legacy = workspace:GetAttribute("WeatherOverride")
	if type(legacy) == "string" and legacy ~= "" then
		local low = string.lower(legacy :: string)
		if low == "rain" or low == "rainy" or low == "shower" then
			return "rain"
		end
		return "clear"
	end
	return "clear"
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function playerPosM(): Vector3?
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position / SPM
	end
	local cam = workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position / SPM
	end
	return nil
end

local function detectIndoor(): boolean
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local head = char and char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return false
	end
	rayParams.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(head.Position, Vector3.new(0, 40, 0), rayParams)
	local dist = if hit then (hit.Position - head.Position).Magnitude else nil
	return Bounds.verdict(head.Position, dist).indoor
end

local function scanDistrictAnchors(district: Instance)
	table.clear(polePositionsM)
	table.clear(shopPositionsM)
	for i, d in district:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			if role == "UtilityPole" or d.Name == "UtilityPole" or d.Name == "Pole" then
				local p = d.Position / SPM
				if p.Y > 1.5 and p.Y < 10 then
					table.insert(polePositionsM, Vector3.new(p.X, 6.2, p.Z))
				end
			elseif
				d.Name == "ShopDoor"
				or d.Name == "EntranceDoor"
				or d.Name == "StorefrontDoor"
				or role == "ShopDoor"
			then
				local p = d.Position / SPM
				table.insert(shopPositionsM, Vector3.new(p.X, 1.5, p.Z))
			end
		elseif d:IsA("Model") and d:GetAttribute("interior") ~= nil then
			local cf = d:GetPivot()
			local p = cf.Position / SPM
			table.insert(shopPositionsM, Vector3.new(p.X, 1.5, p.Z))
		end
		if i % 6000 == 0 then
			task.wait()
		end
	end

	-- 전주/상가가 아직 스캔되지 않았거나 Scene 1 기본 보강 지점 보장
	if #polePositionsM == 0 then
		for _, z in { -55, -20, 18, 52, 85 } do
			table.insert(polePositionsM, Vector3.new(111.5, 6.5, z))
		end
	end
	if #shopPositionsM == 0 then
		for _, z in { -32, -10, 12, 34, 58 } do
			table.insert(shopPositionsM, Vector3.new(124.0, 1.5, z))
		end
	end
end

local function safePlay(p: AudioPlayer?)
	if not p then
		return
	end
	pcall(function()
		if not p.IsPlaying then
			p:Play()
		end
	end)
end

-- 지정 위치(미터)에서 상가 출입문 종소리 1회 재생
function Soundscape.playShopDoor(posM: Vector3)
	local node = shopDoorNode
	if not node then
		return
	end
	node.anchor.Position = posM * SPM
	local entry = if math.floor(posM.X + posM.Z) % 2 == 0
		then Catalog.SOURCES.shopDoorBell
		else Catalog.SOURCES.shopDoorChime
	node.player.Asset = entry.id
	node.player.Volume = entry.baseVolume
	node.player.PlaybackSpeed = 0.96 + (math.abs(math.floor(posM.Z * 7)) % 9) * 0.01
	pcall(function()
		node.player.TimePosition = 0
		node.player:Play()
	end)
end

local function updateWirePool(listenerM: Vector3, allowWires: boolean)
	if #wireNodes == 0 then
		return
	end
	if not allowWires or #polePositionsM == 0 then
		for _, node in wireNodes do
			node.player.Volume = 0
		end
		return
	end
	-- 리스너에서 가장 가까운 전주 최대 WIRE_POOL_MAX 개 선택
	local chosen: { { pos: Vector3, d2: number } } = {}
	for _, pos in polePositionsM do
		local dx = pos.X - listenerM.X
		local dz = pos.Z - listenerM.Z
		local d2 = dx * dx + dz * dz
		if d2 < 45 * 45 then
			table.insert(chosen, { pos = pos, d2 = d2 })
		end
	end
	table.sort(chosen, function(a, b)
		return a.d2 < b.d2
	end)
	local baseVol = Catalog.SOURCES.wireHum.baseVolume
	for i, node in wireNodes do
		local pick = chosen[i]
		if pick then
			node.anchor.Position = pick.pos * SPM
			node.player.Volume = baseVol * (1 - indoorBlend * 0.75)
			safePlay(node.player)
		else
			node.player.Volume = 0
		end
	end
end

local function checkSchoolBell(clock: number)
	local node = schoolBellNode
	if not node then
		return
	end
	local c = clock % 24
	for idx, bellHour in Catalog.SCHOOL_BELL_HOURS do
		if math.abs(c - bellHour) < 0.035 then
			if lastBellIndex ~= idx then
				lastBellIndex = idx
				node.player.Volume = Catalog.SOURCES.schoolBell.baseVolume
					* (1 - indoorBlend * 0.45)
				pcall(function()
					node.player.TimePosition = 0
					node.player:Play()
				end)
			end
			return
		end
	end
end

local function checkShopDoorProximity(listenerM: Vector3, now: number, clock: number)
	local c = clock % 24
	if c < 8.5 or c > 21.5 then
		return
	end
	for idx, pos in shopPositionsM do
		local dx = pos.X - listenerM.X
		local dz = pos.Z - listenerM.Z
		local d2 = dx * dx + dz * dz
		if d2 < 4.5 * 4.5 then
			local nextAllowed = shopCooldowns[idx] or 0
			if now >= nextAllowed then
				shopCooldowns[idx] = now + SHOP_CHIME_COOLDOWN
				Soundscape.playShopDoor(pos)
				return
			end
		end
	end
end

function Soundscape.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	Quality.startMonitor()

	local folder = Instance.new("Folder")
	folder.Name = "RoAudioGraph"
	folder.Parent = ReplicatedStorage
	rootFolder = folder

	local anchors = Instance.new("Folder")
	anchors.Name = "RoAudioAnchors"
	anchors.Parent = workspace
	anchorFolder = anchors

	local output = SoundGraph.ensureListener(folder)
	local bus = SoundGraph.createBus(folder, "OutdoorAmbience", output, {
		withEq = true,
		withReverb = true,
		volume = 1,
	})
	outdoorBus = bus

	-- 2D 동네 장소·날씨 바탕 레이어(Audio API 전용)
	local sStreet = Catalog.SOURCES.streetQuiet
	local sBirds = Catalog.SOURCES.birdsMorning
	local sCrickets = Catalog.SOURCES.nightCrickets
	local sWind = Catalog.SOURCES.windLeaves
	local sTraffic = Catalog.SOURCES.farTraffic

	local stPlayer = SoundGraph.createPlayer2D(
		folder,
		"StreetQuiet",
		sStreet.id,
		bus.fader,
		{ looping = true, volume = sStreet.baseVolume }
	)
	local bPlayer = SoundGraph.createPlayer2D(
		folder,
		"BirdsMorning",
		sBirds.id,
		bus.fader,
		{ looping = true, volume = 0 }
	)
	local cPlayer = SoundGraph.createPlayer2D(
		folder,
		"NightCrickets",
		sCrickets.id,
		bus.fader,
		{ looping = true, volume = 0 }
	)
	local wPlayer = SoundGraph.createPlayer2D(
		folder,
		"WindLeaves",
		sWind.id,
		bus.fader,
		{ looping = true, volume = sWind.baseVolume * 0.5 }
	)
	local mPlayer = SoundGraph.createPlayer2D(
		folder,
		"CommercialHum",
		MARKET_HUM_ASSET,
		bus.fader,
		{ looping = true, volume = 0 }
	)
	local ptPlayer = SoundGraph.createPlayer2D(
		folder,
		"PerimeterTraffic",
		sTraffic.id,
		bus.fader,
		{ looping = true, volume = 0 }
	)
	local rPlayer = SoundGraph.createPlayer2D(
		folder,
		"SpringRain",
		RAIN_LOOP_ASSET,
		bus.fader,
		{ looping = true, volume = 0 }
	)
	pStreet, pBirds, pCrickets, pWind = stPlayer, bPlayer, cPlayer, wPlayer
	pMarket, pPerimeterTraffic, pRain = mPlayer, ptPlayer, rPlayer
	safePlay(stPlayer)
	safePlay(bPlayer)
	safePlay(cPlayer)
	safePlay(wPlayer)
	safePlay(mPlayer)
	safePlay(ptPlayer)
	safePlay(rPlayer)

	-- 3D 학교 종(교사동 동쪽 스피커 위치) & 운동장 아이들 소리(강남초 운동장 중앙)
	schoolBellNode = SoundGraph.createSpatialNode(
		anchors,
		"SchoolBellSpeaker",
		Vector3.new(92.0, 9.0, 6.0) * SPM,
		Catalog.SOURCES.schoolBell.id,
		22 * SPM,
		150 * SPM,
		{ looping = false, volume = Catalog.SOURCES.schoolBell.baseVolume }
	)
	schoolKidsNode = SoundGraph.createSpatialNode(
		anchors,
		"SchoolPlaygroundVoices",
		Vector3.new(64.0, 3.0, 12.0) * SPM,
		Catalog.SOURCES.schoolKids.id,
		16 * SPM,
		110 * SPM,
		{ looping = true, volume = 0 }
	)
	if schoolKidsNode then
		safePlay(schoolKidsNode.player)
	end

	-- 3D 원거리 교통음(강남5길·남단 본선·충효로 동측 북/남·남측 외곽 간선)
	local trafficPoints: { Vector3 } = {
		Vector3.new(115, 3, -72),
		Vector3.new(120, 3, 102),
		Vector3.new(430, 3, -30),
		Vector3.new(435, 3, 185),
		Vector3.new(150, 3, 308),
	}
	for i, pt in trafficPoints do
		local node = SoundGraph.createSpatialNode(
			anchors,
			string.format("FarTraffic_%d", i),
			pt * SPM,
			Catalog.SOURCES.farTraffic.id,
			18 * SPM,
			145 * SPM,
			{ looping = true, volume = Catalog.SOURCES.farTraffic.baseVolume * 0.5 }
		)
		safePlay(node.player)
		table.insert(trafficNodes, node)
	end

	-- 3D 전주·전선 웅성거림 풀
	for i = 1, WIRE_POOL_MAX do
		local node = SoundGraph.createSpatialNode(
			anchors,
			string.format("WireHum_%d", i),
			Vector3.new(111.5, 6.5, (i - 2) * 35) * SPM,
			Catalog.SOURCES.wireHum.id,
			4 * SPM,
			18 * SPM,
			{ looping = true, volume = 0 }
		)
		table.insert(wireNodes, node)
	end

	-- 3D 상가 출입문 종소리 1회용 공유 앵커
	shopDoorNode = SoundGraph.createSpatialNode(
		anchors,
		"ShopDoorChime",
		Vector3.new(124, 1.8, 10) * SPM,
		Catalog.SOURCES.shopDoorBell.id,
		3 * SPM,
		22 * SPM,
		{ looping = false, volume = 0 }
	)

	-- 지구 스캔(비동기, 프레임 끊김 없음)
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if district then
		task.spawn(scanDistrictAnchors, district)
	end
	table.insert(
		connections,
		workspace.ChildAdded:Connect(function(child: Instance)
			if child.Name == Config.DistrictFolderName then
				task.spawn(scanDistrictAnchors, child)
			end
		end)
	)

	local function applyAmbientMix(stepDt: number)
		local pM = playerPosM()
		if pM then
			local nextZone, targetMix, weights = PlaceZones.sample(pM.X, pM.Z)
			lastZoneWeights = weights
			if nextZone ~= activeZone then
				activeZone = nextZone
				workspace:SetAttribute("RoAudioZone", activeZone)
			elseif workspace:GetAttribute("RoAudioZone") == nil then
				workspace:SetAttribute("RoAudioZone", activeZone)
			end
			local alpha = 1 - math.exp(-2.8 * math.max(stepDt, 0.05))
			blendedZoneMix.street += (targetMix.street - blendedZoneMix.street) * alpha
			blendedZoneMix.birds += (targetMix.birds - blendedZoneMix.birds) * alpha
			blendedZoneMix.crickets += (targetMix.crickets - blendedZoneMix.crickets) * alpha
			blendedZoneMix.wind += (targetMix.wind - blendedZoneMix.wind) * alpha
			blendedZoneMix.market += (targetMix.market - blendedZoneMix.market) * alpha
			blendedZoneMix.traffic += (targetMix.traffic - blendedZoneMix.traffic) * alpha
			blendedZoneMix.schoolKids += (targetMix.schoolKids - blendedZoneMix.schoolKids) * alpha
		end

		lastWeatherMode = resolveWeatherMode()
		local targetRain = if lastWeatherMode == "rain" then 1 else 0
		rainAudioBlend += (targetRain - rainAudioBlend) * (1 - math.exp(
			-3.2 * math.max(stepDt, 0.05)
		))
		if targetRain == 0 and rainAudioBlend < 0.005 then
			rainAudioBlend = 0
		end

		local clock = Lighting.ClockTime
		local mix = Catalog.mixAt(clock)
		local c = clock % 24
		local marketTimeMul = if c >= 9.0 and c < 21.0
			then 1.0
			elseif c >= 7.0 and c < 22.5 then 0.5
			else 0.18
		local rainQuietMul = 1 - 0.55 * rainAudioBlend
		local rainWindMul = 1 + 0.40 * rainAudioBlend

		if pStreet then
			pStreet.Volume = Catalog.SOURCES.streetQuiet.baseVolume
				* mix.street
				* blendedZoneMix.street
				* (1 - 0.30 * rainAudioBlend)
		end
		if pBirds then
			pBirds.Volume = Catalog.SOURCES.birdsMorning.baseVolume
				* mix.birds
				* blendedZoneMix.birds
				* rainQuietMul
		end
		if pCrickets then
			pCrickets.Volume = Catalog.SOURCES.nightCrickets.baseVolume
				* mix.crickets
				* blendedZoneMix.crickets
				* rainQuietMul
		end
		if pWind then
			pWind.Volume = Catalog.SOURCES.windLeaves.baseVolume
				* mix.wind
				* blendedZoneMix.wind
				* rainWindMul
		end
		if pMarket then
			pMarket.Volume = MARKET_BASE_VOL
				* marketTimeMul
				* blendedZoneMix.market
				* (1 - 0.35 * rainAudioBlend)
		end
		if pPerimeterTraffic then
			pPerimeterTraffic.Volume = Catalog.SOURCES.farTraffic.baseVolume
				* mix.farTraffic
				* blendedZoneMix.traffic
		end
		if pRain then
			pRain.Volume = RAIN_BASE_VOL * rainAudioBlend
		end
		if schoolKidsNode then
			schoolKidsNode.player.Volume = Catalog.SOURCES.schoolKids.baseVolume
				* mix.schoolKids
				* blendedZoneMix.schoolKids
				* rainQuietMul
				* (1 - indoorBlend * 0.55)
		end
	end

	-- 즉시 초기 구역·날씨 믹스 반영
	applyAmbientMix(1)
	table.insert(
		connections,
		workspace:GetAttributeChangedSignal("WeatherPreset"):Connect(function()
			applyAmbientMix(0.25)
		end)
	)
	table.insert(
		connections,
		workspace:GetAttributeChangedSignal("WeatherOverride"):Connect(function()
			applyAmbientMix(0.25)
		end)
	)

	local accSlow = 1
	local accFast = 0
	local nextAmbientShopChime = os.clock() + 18
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			accFast += dt
			if accFast >= 0.2 then
				local stepDt = accFast
				accFast = 0
				local indoor = detectIndoor()
				local targetBlend = if indoor then 1 else 0
				indoorBlend += (targetBlend - indoorBlend) * math.min(1, stepDt * 5)

				if outdoorBus and outdoorBus.eq then
					-- 실내에서는 야외 고역(-14dB)과 전체 음량 감쇠, 은은한 실내 잔향
					outdoorBus.eq.HighGain = -14 * indoorBlend
					outdoorBus.eq.MidGain = -5 * indoorBlend
					outdoorBus.fader.Volume = 1 - 0.52 * indoorBlend
				end
				if outdoorBus and outdoorBus.reverb then
					outdoorBus.reverb.WetLevel = -80 + 58 * indoorBlend
				end

				-- 장소별 크로스페이드 + 비 음향 부드러운 보간(5 Hz)
				applyAmbientMix(stepDt)

				-- 상가 출입문 통과 시 종소리 트리거
				if indoor ~= wasIndoor then
					wasIndoor = indoor
					local pM = playerPosM()
					if pM and pM.X > 108 and pM.X < 155 then
						Soundscape.playShopDoor(pM)
					end
				end
			end

			accSlow += dt
			if accSlow < 0.75 then
				return
			end
			accSlow = 0

			local clock = Lighting.ClockTime
			local mix = Catalog.mixAt(clock)
			local lim = Quality.limits()

			local maxTraffic = if lim.tier == "low" then 2 else #trafficNodes
			for i, node in trafficNodes do
				node.player.Volume = if i <= maxTraffic
					then Catalog.SOURCES.farTraffic.baseVolume
						* mix.farTraffic
						* (1 - indoorBlend * 0.65)
					else 0
			end

			checkSchoolBell(clock)

			local listenerM = playerPosM()
			if listenerM then
				updateWirePool(listenerM, lim.ambientWires)
				local now = os.clock()
				checkShopDoorProximity(listenerM, now, clock)

				-- 낮~초저녁 강남1길 상가 앞을 지날 때 간헐적으로 문 열리는 종소리(생활감)
				if
					lim.tier ~= "low"
					and now >= nextAmbientShopChime
					and clock >= 9.0
					and clock <= 20.5
					and #shopPositionsM > 0
				then
					nextAmbientShopChime = now + 22 + (math.floor(now * 13) % 25)
					local nearestPos: Vector3? = nil
					local bestD2 = 24 * 24
					for _, sp in shopPositionsM do
						local dx = sp.X - listenerM.X
						local dz = sp.Z - listenerM.Z
						local d2 = dx * dx + dz * dz
						if d2 > 4.5 * 4.5 and d2 < bestD2 then
							bestD2 = d2
							nearestPos = sp
						end
					end
					if nearestPos then
						Soundscape.playShopDoor(nearestPos)
					end
				end
			end
		end)
	)

	unsubQuality = Quality.onChanged(function(_tier, lim)
		local pM = playerPosM()
		if pM then
			updateWirePool(pM, lim.ambientWires)
		end
	end)
end

function Soundscape.currentZone(): PlaceZones.ZoneId
	return activeZone
end

local function reportPlayer(p: AudioPlayer?): PlayerReport?
	if not p then
		return nil
	end
	return {
		name = p.Name,
		asset = p.Asset,
		isReady = p.IsReady,
		timeLength = p.TimeLength,
		isPlaying = p.IsPlaying,
		volume = math.floor(p.Volume * 1000 + 0.5) / 1000,
	}
end

function Soundscape.stats(): Stats
	local list: { PlayerReport } = {}
	for _, p in { pStreet, pBirds, pCrickets, pWind, pMarket, pPerimeterTraffic, pRain } do
		local rep = reportPlayer(p)
		if rep then
			table.insert(list, rep)
		end
	end
	if schoolKidsNode then
		local rep = reportPlayer(schoolKidsNode.player)
		if rep then
			rep.name = "SchoolPlaygroundVoices"
			table.insert(list, rep)
		end
	end
	return {
		zone = activeZone,
		zoneLabel = PlaceZones.label(activeZone),
		weather = lastWeatherMode,
		isRaining = lastWeatherMode == "rain",
		indoorBlend = math.floor(indoorBlend * 1000 + 0.5) / 1000,
		weights = table.clone(lastZoneWeights),
		players = list,
	}
end

function Soundscape.stop()
	if not started then
		return
	end
	started = false
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	if unsubQuality then
		unsubQuality()
		unsubQuality = nil
	end
	if rootFolder then
		rootFolder:Destroy()
		rootFolder = nil
	end
	if anchorFolder then
		anchorFolder:Destroy()
		anchorFolder = nil
	end
	table.clear(trafficNodes)
	table.clear(wireNodes)
	outdoorBus = nil
	pStreet, pBirds, pCrickets, pWind = nil, nil, nil, nil
	pMarket, pPerimeterTraffic, pRain = nil, nil, nil
	schoolBellNode, schoolKidsNode, shopDoorNode = nil, nil, nil
	rainAudioBlend = 0
	lastWeatherMode = "clear"
	workspace:SetAttribute("RoAudioZone", nil)
end

return Soundscape
