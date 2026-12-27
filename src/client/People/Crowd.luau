--!strict
--!native
-- 클라이언트 보행자 군중 시뮬레이션 (초등학생 · 학부모/주민 · 어르신 · 상인).
--
-- ENGINEERING.md & verdict_life_3 준수:
--   - 표준 R15 리그(Archetypes) + Animation Graph / Animator(AnimGraph) 전용 구동
--   - 명시적 상태 머신: "walk" | "wait_cross" | "look_around" | "cross" | "talk" | "wave" | "shop_idle"
--   - dt 독립 각속도 제한 회전(1프레임 180도 스냅 금지) 및 발 미끄러짐 없는 속도-보폭 동기화
--   - 사전 할당 재사용 공간 해시(핫 패스 프레임당 테이블 할당 0건)로 보행자 간 회피·인사(wave)
--   - 매 프레임 HumanoidRootPart 56개만 단일 workspace:BulkMoveTo 이동, 거리별 Animator LOD + 그림자 토글
--   - 명시적 Crowd.stop() 정리 경로(연결·AnimGraph·CrossingState·PeopleLocal·버퍼 일괄 해제)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HornSignal = require(ReplicatedStorage.Shared.Drive.HornSignal)
local Traffic = require(ReplicatedStorage.Shared.Traffic)
local Quality = require(ReplicatedStorage.Shared.Lighting.Quality)
local Archetypes = require(ReplicatedStorage.Shared.People.Archetypes)
local AnimGraph = require(ReplicatedStorage.Shared.People.AnimGraph)
local PeopleModels = require(ReplicatedStorage.Shared.People.PeopleModels)
local Planner = require(ReplicatedStorage.Shared.People.Planner)
local CrossingState = require(ReplicatedStorage.Shared.People.CrossingState)
local Signals = require(ReplicatedStorage.Shared.Signals)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local Crowd = {}

local SPM = Config.StudsPerMeter
local MAX_POOL = 56
local PARK_HIDDEN_CF = CFrame.new(0, -140, 0)
local TWO_PI = math.pi * 2

-- 회전·보행·공간 해시 상수
local MAX_TURN_RATE = 4.6 -- rad/s (180도 회전에 ~0.7s, 스냅 방지)
local TURN_STIFFNESS = 9.0
local LOOK_STIFFNESS = 6.5
local LATERAL_STIFFNESS = 5.5
local MAX_LATERAL_M = 0.65
local MAX_CAR_DODGE_M = 1.35
local CELL_SIZE_M = 3.0
local GRID_BIAS = 16384
local GRID_STRIDE = 32768
local AVOID_DIST2 = 2.25 -- 1.5m 반경 개인 공간
local WAVE_MIN_DIST2 = 3.24 -- 1.8m
local WAVE_MAX_DIST2 = 17.64 -- 4.2m
local MAX_HAZARDS = 96
local DRIVE_RIG_TAG = "DriveRig"
local HORN_RANGE_M = 18.0
local HORN_RANGE2 = HORN_RANGE_M * HORN_RANGE_M
local HORN_ACTIVE_SEC = 1.45

export type State =
	"walk"
	| "wait_cross"
	| "look_around"
	| "cross"
	| "talk"
	| "wave"
	| "shop_idle"
	| "yield_car"

export type Stats = {
	total: number,
	visible: number,
	animating: number,
	crossing: number,
	reacting: number,
	hazards: number,
	hornReactions: number,
	carReactions: number,
	instances: number,
	avgStepMs: number,
}

type DriveRigRec = {
	car: Model,
	chassis: BasePart,
	seat: VehicleSeat?,
}

type Agent = {
	id: number,
	rig: Archetypes.Rig,
	anim: AnimGraph.Controller,
	role: Archetypes.Role,
	state: State,
	returnState: State,
	trackIdx: number,
	dist: number,
	dirSign: number, -- 1 or -1
	speed: number,
	actualSpeed: number,
	posX: number,
	posZ: number,
	y: number,
	rightX: number,
	rightZ: number,
	lateralOffset: number,
	yaw: number,
	targetYaw: number,
	lookYaw: number,
	targetLookYaw: number,
	phase: number,
	stateTimer: number,
	crossIdx: number?,
	crossForward: boolean,
	crossT: number,
	crossStartX: number,
	crossStartZ: number,
	talkSpotIdx: number?,
	shopPostIdx: number?,
	inScene1: boolean,
	nextCrossCooldown: number,
	nextLookCooldown: number,
	nextWaveCooldown: number,
	carReactCooldown: number,
	lastHornSeqSeen: number,
	yieldTargetLat: number,
	yieldCarX: number,
	yieldCarZ: number,
	yieldHurry: boolean,
	yieldElapsed: number,
	yieldDodged: boolean,
	activeThisFrame: boolean,
	hidden: boolean,
	animating: boolean,
	shadowEnabled: boolean,
}

-- 밤의 좀비: 가까이 오면 반대쪽으로 뛰어 달아난다(client/Night 가 알려 준다)
local PANIC_RANGE = 15 * SPM
local PANIC_SPEED = 3.6 -- m/s
local PANIC_WORDS = { "으악!", "좀비다!", "도망쳐!", "엄마야!", "살려 줘요!" }
local panicSource: ((Vector3, number) -> Vector3?)? = nil
local panicUntil: { [number]: number } = {}
local panicCheck: { [number]: number } = {}

local started = false
local rootFolder: Folder? = nil
local plan: Planner.WorldPlan? = nil
local agents: { Agent } = {}
local rootParts: { BasePart } = {}
local rootCFrames: { CFrame } = {}
local conn: RBXScriptConnection? = nil
local rigAddConn: RBXScriptConnection? = nil
local rigRemConn: RBXScriptConnection? = nil
local hornAttrConn: RBXScriptConnection? = nil
local hornUnsub: (() -> ())? = nil

-- 사전 할당 재사용 차량 위험 버퍼(프레임당 할당 0건)
local driveRigs: { DriveRigRec } = {}
local hazX: { number } = table.create(MAX_HAZARDS, 0)
local hazZ: { number } = table.create(MAX_HAZARDS, 0)
local hazVx: { number } = table.create(MAX_HAZARDS, 0)
local hazVz: { number } = table.create(MAX_HAZARDS, 0)
local hazSpeed: { number } = table.create(MAX_HAZARDS, 0)
local hazFx: { number } = table.create(MAX_HAZARDS, 0)
local hazFz: { number } = table.create(MAX_HAZARDS, 0)
local hazHalfW: { number } = table.create(MAX_HAZARDS, 0)
local hazHalfL: { number } = table.create(MAX_HAZARDS, 0)
local hazIsPlayer: { boolean } = table.create(MAX_HAZARDS, false)
local hazCount = 0

local lastHornX = 0
local lastHornZ = 0
local lastHornClock = -1e9
local lastHornSeq = 0
local lastServerHornSeq = 0
local totalHornReactions = 0
local totalCarReactions = 0

-- 사전 할당 재사용 공간 해시 (프레임당 테이블 할당 0건)
local gridCells: { [number]: number } = {}
local gridNext: { number } = table.create(MAX_POOL, 0)
local activeGridKeys: { number } = table.create(MAX_POOL, 0)
local activeGridKeyCount = 0

local totalInstances = 0
local avgStepMs = 0
local hasStepSample = false

local function dirToYaw(fx: number, fz: number): number
	if fx * fx + fz * fz < 1e-8 then
		return 0
	end
	return math.atan2(-fx, -fz) % TWO_PI
end

local function angleDiff(current: number, target: number): number
	local d = (target - current) % TWO_PI
	if d > math.pi then
		d -= TWO_PI
	end
	return d
end

local function stepYawSmooth(current: number, target: number, dt: number): (number, number)
	local diff = angleDiff(current, target)
	local alpha = 1 - math.exp(-TURN_STIFFNESS * dt)
	local maxStep = MAX_TURN_RATE * dt
	local delta = math.clamp(diff * alpha, -maxStep, maxStep)
	return (current + delta) % TWO_PI, math.abs(diff)
end

-- 스칼라 기반 트랙 샘플링 (핫 패스 Vector3 할당 0건)
local function sampleTrackScalars(
	tr: Planner.SidewalkTrack,
	s: number
): (number, number, number, number)
	local clamped = math.clamp(s, 0, tr.total)
	local cum = tr.cum
	local lo, hi = 1, #cum
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if cum[mid] <= clamped then
			lo = mid
		else
			hi = mid
		end
	end
	local span = cum[hi] - cum[lo]
	local f = if span > 1e-6 then math.clamp((clamped - cum[lo]) / span, 0, 1) else 0
	local p0 = tr.pts[lo]
	local p1 = tr.pts[hi]
	local dx = p1.X - p0.X
	local dz = p1.Z - p0.Z
	local px = p0.X + dx * f
	local pz = p0.Z + dz * f
	local len2 = dx * dx + dz * dz
	if len2 > 1e-8 then
		local inv = 1 / math.sqrt(len2)
		return px, pz, dx * inv, dz * inv
	end
	return px, pz, 0, 1
end

local function cameraOrPlayerPosScalars(): (boolean, number, number)
	local cam = workspace.CurrentCamera
	if cam then
		local p = cam.CFrame.Position
		return true, p.X / SPM, p.Z / SPM
	end
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local p = root.Position
		return true, p.X / SPM, p.Z / SPM
	end
	return false, 0, 0
end

local function clearSpatialHash()
	for k = 1, activeGridKeyCount do
		gridCells[activeGridKeys[k]] = nil
	end
	activeGridKeyCount = 0
end

local function insertSpatialHash(agentIdx: number, x: number, z: number)
	local cx = math.floor(x / CELL_SIZE_M)
	local cz = math.floor(z / CELL_SIZE_M)
	local key = (cx + GRID_BIAS) * GRID_STRIDE + (cz + GRID_BIAS)
	local head = gridCells[key]
	if head == nil then
		activeGridKeyCount += 1
		activeGridKeys[activeGridKeyCount] = key
		gridNext[agentIdx] = 0
	else
		gridNext[agentIdx] = head
	end
	gridCells[key] = agentIdx
end

-- 주변 보행자 회피(측면 양보 + 감속) 및 인사(wave) 대상 탐색 (할당 0건)
local function evaluateNeighbors(selfIdx: number, now: number): (number, number, number)
	local a = agents[selfIdx]
	local ax = a.posX + a.rightX * a.lateralOffset
	local az = a.posZ + a.rightZ * a.lateralOffset
	local fx = -math.sin(a.yaw)
	local fz = -math.cos(a.yaw)
	local rx = -fz
	local rz = fx

	local cx = math.floor(ax / CELL_SIZE_M)
	local cz = math.floor(az / CELL_SIZE_M)

	local lateralPush = 0
	local speedFactor = 1.0
	local waveTargetIdx = 0
	local bestWaveD2 = WAVE_MAX_DIST2

	for ox = -1, 1 do
		local rowBase = (cx + ox + GRID_BIAS) * GRID_STRIDE
		for oz = -1, 1 do
			local j = gridCells[rowBase + (cz + oz + GRID_BIAS)]
			while j ~= nil and j ~= 0 do
				if j ~= selfIdx then
					local b = agents[j]
					if b.activeThisFrame then
						local bx = b.posX + b.rightX * b.lateralOffset
						local bz = b.posZ + b.rightZ * b.lateralOffset
						local dx = bx - ax
						local dz = bz - az
						local d2 = dx * dx + dz * dz

						if d2 < AVOID_DIST2 and d2 > 1e-6 then
							local ahead = dx * fx + dz * fz
							local side = dx * rx + dz * rz
							if ahead > -0.25 then
								local dist = math.sqrt(d2)
								local weight = (1.5 - dist) / 1.5
								-- 정면 충돌 시 우측 통행 쪽으로 살짝 비켜선다
								local pushSign = if math.abs(side) < 0.15
									then 1
									elseif side > 0 then -1
									else 1
								lateralPush += pushSign * weight * 0.65
								if ahead > 0 and math.abs(side) < 0.65 and dist < 1.1 then
									local slow = math.clamp(dist / 1.1, 0.35, 1.0)
									if slow < speedFactor then
										speedFactor = slow
									end
								end
							end
						elseif
							a.nextWaveCooldown <= 0
							and a.state == "walk"
							and d2 >= WAVE_MIN_DIST2
							and d2 < bestWaveD2
						then
							local ahead = dx * fx + dz * fz
							if ahead > 0.7 then
								-- 같은 학교·동네 주민끼리 간헐적으로 반갑게 손인사
								local greetRoll = (a.id * 7 + b.id * 13 + math.floor(now * 0.25))
									% 11
								if greetRoll == 0 then
									bestWaveD2 = d2
									waveTargetIdx = j
								end
							end
						end
					end
				end
				j = gridNext[j]
			end
		end
	end

	return math.clamp(lateralPush, -MAX_LATERAL_M, MAX_LATERAL_M), speedFactor, waveTargetIdx
end

local function registerDriveRig(inst: Instance)
	if not inst:IsA("Model") then
		return
	end
	for i = 1, #driveRigs do
		if driveRigs[i].car == inst then
			return
		end
	end
	local function attach(chassis: BasePart, seat: VehicleSeat?)
		if not started or not inst.Parent or not chassis.Parent then
			return
		end
		for i = 1, #driveRigs do
			if driveRigs[i].car == inst then
				return
			end
		end
		table.insert(driveRigs, {
			car = inst,
			chassis = chassis,
			seat = seat,
		})
	end
	local chassis = inst:FindFirstChild("Chassis")
	if chassis and chassis:IsA("BasePart") then
		local seatInst = inst:FindFirstChild("DriverSeat")
		local seat = if seatInst and seatInst:IsA("VehicleSeat") then seatInst else nil
		attach(chassis, seat)
		return
	end
	-- 서버에서 DriveRig 태그가 Chassis 복제보다 1프레임 먼저 도착하는 경우를 대비해 비동기 대기
	task.spawn(function()
		local ch = inst:WaitForChild("Chassis", 10)
		if not ch or not ch:IsA("BasePart") then
			return
		end
		local seatInst = inst:FindFirstChild("DriverSeat") or inst:WaitForChild("DriverSeat", 3)
		local seat = if seatInst and seatInst:IsA("VehicleSeat") then seatInst else nil
		attach(ch, seat)
	end)
end

local function unregisterDriveRig(inst: Instance)
	for i = #driveRigs, 1, -1 do
		if driveRigs[i].car == inst then
			table.remove(driveRigs, i)
		end
	end
end

local function recordHornStuds(posStuds: Vector3)
	lastHornX = posStuds.X / SPM
	lastHornZ = posStuds.Z / SPM
	lastHornClock = os.clock()
	lastHornSeq += 1
end

-- 프레임당 할당 0건으로 주행 교통(TrafficLocal) + 플레이어 운전 차량(DriveRig) 위험 목록 수집.
local function collectVehicleHazards()
	local n = Traffic.writeHazards(
		hazX,
		hazZ,
		hazVx,
		hazVz,
		hazSpeed,
		hazFx,
		hazFz,
		hazHalfW,
		hazHalfL,
		hazIsPlayer,
		0,
		MAX_HAZARDS
	)
	for i = #driveRigs, 1, -1 do
		local rec = driveRigs[i]
		if not rec.car.Parent or not rec.chassis.Parent then
			table.remove(driveRigs, i)
			continue
		end
		if n >= MAX_HAZARDS then
			break
		end
		local ch = rec.chassis
		local vel = ch.AssemblyLinearVelocity
		local vx = vel.X / SPM
		local vz = vel.Z / SPM
		local spd = math.sqrt(vx * vx + vz * vz)
		local occupied = rec.seat ~= nil and rec.seat.Occupant ~= nil
		if spd > 0.25 or occupied then
			local pos = ch.Position
			local lv = ch.CFrame.LookVector
			local fLen = math.sqrt(lv.X * lv.X + lv.Z * lv.Z)
			local fx = if fLen > 1e-4 then lv.X / fLen else 0
			local fz = if fLen > 1e-4 then lv.Z / fLen else -1
			local sz = ch.Size
			n += 1
			hazX[n] = pos.X / SPM
			hazZ[n] = pos.Z / SPM
			hazVx[n] = vx
			hazVz[n] = vz
			hazSpeed[n] = spd
			hazFx[n] = fx
			hazFz[n] = fz
			hazHalfW[n] = math.min(sz.X, sz.Z) * 0.5 / SPM + 0.18
			hazHalfL[n] = math.max(sz.X, sz.Z) * 0.5 / SPM + 0.15
			hazIsPlayer[n] = true
		end
	end
	hazCount = n
end

-- 보행자 위치(ax, az) 기준 가장 위협적인 접근 차량 평가 (할당 0건).
-- threat: 0 없음, 1 근접 정차/서행 플레이어 차량, 2 근접 주행 차량(교차로 대기/살핌), 3 직선 접근·회피 필요.
local function evaluateVehicleHazard(
	ax: number,
	az: number
): (number, number, number, number, number, number)
	local bestThreat = 0
	local bestScore = 1e9
	local bestCarX = 0
	local bestCarZ = 0
	local bestEscX = 0
	local bestEscZ = 0
	local bestSpeed = 0

	for h = 1, hazCount do
		local rx = ax - hazX[h]
		local rz = az - hazZ[h]
		local d2 = rx * rx + rz * rz
		if d2 > 225 then
			continue
		end
		local spd = hazSpeed[h]
		local hx = hazFx[h]
		local hz = hazFz[h]
		if spd > 0.45 then
			hx = hazVx[h] / spd
			hz = hazVz[h] / spd
		end
		local hrx = -hz
		local hrz = hx
		local along = rx * hx + rz * hz
		local across = rx * hrx + rz * hrz
		local absAcross = math.abs(across)
		local halfW = hazHalfW[h]
		local halfL = hazHalfL[h]
		local clearFront = along - halfL
		local clearSide = absAcross - halfW

		local threat = 0
		if spd > 0.45 then
			local urgentReach = math.clamp(spd * 1.45, 5.2, 13.5)
			local nearReach = math.clamp(spd * 2.1, 10.5, 15.0)
			if
				(clearFront > -halfL - 0.3 and clearFront < urgentReach and clearSide < 1.35)
				or d2 < (halfW + 0.95) * (halfW + 0.95)
			then
				threat = 3
			elseif clearFront > -0.6 and clearFront < nearReach and clearSide < 2.75 then
				threat = 2
			end
		elseif hazIsPlayer[h] then
			if clearFront > -halfL - 0.6 and clearFront < 3.2 and clearSide < 1.25 then
				threat = 1
			end
		end

		if threat > 0 then
			if threat > bestThreat or (threat == bestThreat and d2 < bestScore) then
				bestThreat = threat
				bestScore = d2
				bestCarX = hazX[h]
				bestCarZ = hazZ[h]
				local escSign = if across >= 0 then 1 else -1
				bestEscX = hrx * escSign
				bestEscZ = hrz * escSign
				bestSpeed = spd
			end
		end
	end

	return bestThreat, bestCarX, bestCarZ, bestEscX, bestEscZ, bestSpeed
end

local function lookYawToward(
	agentYaw: number,
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number
): number
	local dx = toX - fromX
	local dz = toZ - fromZ
	if dx * dx + dz * dz < 1e-4 then
		return 0
	end
	local wantYaw = dirToYaw(dx, dz)
	return math.clamp(angleDiff(agentYaw, wantYaw), -0.8, 0.8)
end

local function roleBaseSpeed(role: Archetypes.Role, rng: Random): number
	if role == "pupil" then
		return 1.12 + rng:NextNumber() * 0.22
	elseif role == "elder" then
		return 0.86 + rng:NextNumber() * 0.18
	elseif role == "shopkeeper" then
		return 1.00 + rng:NextNumber() * 0.14
	end
	return 1.22 + rng:NextNumber() * 0.22
end

local function createCrowd(folder: Instance)
	local world = Planner.build()
	plan = world
	table.clear(agents)
	table.clear(rootParts)
	table.clear(rootCFrames)
	totalInstances = 1 -- PeopleLocal Folder

	local rng = Random.new(20261227)
	local s1Tracks: { number } = {}
	local allTrackIdx: { number } = {}
	for i, tr in world.tracks do
		table.insert(allTrackIdx, i)
		if tr.inScene1 then
			table.insert(s1Tracks, i)
		end
	end
	if #allTrackIdx == 0 then
		return
	end

	local nextId = 1
	local function addAgent(a: Agent)
		table.insert(agents, a)
		table.insert(rootParts, a.rig.rootPart)
		table.insert(rootCFrames, PARK_HIDDEN_CF)
		totalInstances += a.rig.instanceCount
	end

	local function buildRigAndAnim(
		role: Archetypes.Role,
		seed: number
	): (Archetypes.Rig, AnimGraph.Controller)
		local rig = Archetypes.build(folder, role, seed)
		local anim = AnimGraph.new(rig.animator, rig.heightScale)
		return rig, anim
	end

	-- 1. Scene 1 대화 쌍 (4쌍 = 8명: 학부모·어르신·학생 대화)
	local talkPairs = math.min(4, #world.talkSpots)
	for i = 1, talkPairs do
		local spot = world.talkSpots[i]
		local roleA: Archetypes.Role = spot.preferredRole
		local roleB: Archetypes.Role = if roleA == "pupil"
			then "pupil"
			elseif roleA == "elder" then (if i % 2 == 0 then "elder" else "parent")
			else "parent"
		local rightX = -spot.dirM.Z
		local rightZ = spot.dirM.X
		local pAX = spot.posM.X - rightX * 0.58
		local pAZ = spot.posM.Z - rightZ * 0.58
		local pBX = spot.posM.X + rightX * 0.58
		local pBZ = spot.posM.Z + rightZ * 0.58
		local yawA = dirToYaw(rightX, rightZ)
		local yawB = dirToYaw(-rightX, -rightZ)
		local idA = nextId
		local idB = nextId + 1
		nextId += 2
		local trIdx = if #s1Tracks > 0 then s1Tracks[(i - 1) % #s1Tracks + 1] else allTrackIdx[1]

		local rigA, animA = buildRigAndAnim(roleA, idA * 173)
		addAgent({
			id = idA,
			rig = rigA,
			anim = animA,
			role = roleA,
			state = "talk",
			returnState = "talk",
			trackIdx = trIdx,
			dist = 10,
			dirSign = 1,
			speed = roleBaseSpeed(roleA, rng),
			actualSpeed = 0,
			posX = pAX,
			posZ = pAZ,
			y = spot.y,
			rightX = -rightZ,
			rightZ = rightX,
			lateralOffset = 0,
			yaw = yawA,
			targetYaw = yawA,
			lookYaw = 0,
			targetLookYaw = 0,
			phase = rng:NextNumber() * TWO_PI,
			stateTimer = 9 + rng:NextNumber() * 14,
			crossIdx = nil,
			crossForward = true,
			crossT = 0,
			crossStartX = pAX,
			crossStartZ = pAZ,
			talkSpotIdx = i,
			shopPostIdx = nil,
			inScene1 = spot.inScene1,
			nextCrossCooldown = 14,
			nextLookCooldown = 18,
			nextWaveCooldown = 12 + rng:NextNumber() * 16,
			carReactCooldown = 0,
			lastHornSeqSeen = 0,
			yieldTargetLat = 0,
			yieldCarX = pAX,
			yieldCarZ = pAZ,
			yieldHurry = false,
			yieldElapsed = 0,
			yieldDodged = false,
			activeThisFrame = false,
			hidden = true,
			animating = false,
			shadowEnabled = false,
		})

		local rigB, animB = buildRigAndAnim(roleB, idB * 173 + 9)
		addAgent({
			id = idB,
			rig = rigB,
			anim = animB,
			role = roleB,
			state = "talk",
			returnState = "talk",
			trackIdx = trIdx,
			dist = 12,
			dirSign = -1,
			speed = roleBaseSpeed(roleB, rng),
			actualSpeed = 0,
			posX = pBX,
			posZ = pBZ,
			y = spot.y,
			rightX = rightZ,
			rightZ = -rightX,
			lateralOffset = 0,
			yaw = yawB,
			targetYaw = yawB,
			lookYaw = 0,
			targetLookYaw = 0,
			phase = rng:NextNumber() * TWO_PI,
			stateTimer = 9 + rng:NextNumber() * 14,
			crossIdx = nil,
			crossForward = true,
			crossT = 0,
			crossStartX = pBX,
			crossStartZ = pBZ,
			talkSpotIdx = i,
			shopPostIdx = nil,
			inScene1 = spot.inScene1,
			nextCrossCooldown = 14,
			nextLookCooldown = 18,
			nextWaveCooldown = 12 + rng:NextNumber() * 16,
			carReactCooldown = 0,
			lastHornSeqSeen = 0,
			yieldTargetLat = 0,
			yieldCarX = pBX,
			yieldCarZ = pBZ,
			yieldHurry = false,
			yieldElapsed = 0,
			yieldDodged = false,
			activeThisFrame = false,
			hidden = true,
			animating = false,
			shadowEnabled = false,
		})
	end

	-- 2. 상인 (강남1길 동측 상가 앞, 5명)
	local shopCount = math.min(5, #world.shopPosts)
	for i = 1, shopCount do
		local post = world.shopPosts[i]
		local id = nextId
		nextId += 1
		local trIdx = if #s1Tracks > 0 then s1Tracks[1] else allTrackIdx[1]
		local shopYaw = dirToYaw(post.facingM.X, post.facingM.Z)
		local rig, anim = buildRigAndAnim("shopkeeper", id * 211)
		addAgent({
			id = id,
			rig = rig,
			anim = anim,
			role = "shopkeeper",
			state = "shop_idle",
			returnState = "shop_idle",
			trackIdx = trIdx,
			dist = 0,
			dirSign = 1,
			speed = roleBaseSpeed("shopkeeper", rng),
			actualSpeed = 0,
			posX = post.posM.X,
			posZ = post.posM.Z,
			y = post.y,
			rightX = -post.facingM.Z,
			rightZ = post.facingM.X,
			lateralOffset = 0,
			yaw = shopYaw,
			targetYaw = shopYaw,
			lookYaw = 0,
			targetLookYaw = 0,
			phase = rng:NextNumber() * TWO_PI,
			stateTimer = 10 + rng:NextNumber() * 10,
			crossIdx = nil,
			crossForward = true,
			crossT = 0,
			crossStartX = post.posM.X,
			crossStartZ = post.posM.Z,
			talkSpotIdx = nil,
			shopPostIdx = i,
			inScene1 = post.inScene1,
			nextCrossCooldown = 999,
			nextLookCooldown = 999,
			nextWaveCooldown = 999,
			carReactCooldown = 0,
			lastHornSeqSeen = 0,
			yieldTargetLat = 0,
			yieldCarX = post.posM.X,
			yieldCarZ = post.posM.Z,
			yieldHurry = false,
			yieldElapsed = 0,
			yieldDodged = false,
			activeThisFrame = false,
			hidden = true,
			animating = false,
			shadowEnabled = false,
		})
	end

	-- 3. 보도 보행 + 횡단보도 횡단 보행자 (학생·어르신·학부모/주민, 풀 56명 채움)
	while #agents < MAX_POOL do
		local id = nextId
		nextId += 1
		local preferS1 = #s1Tracks > 0 and (#agents < 34 or id % 2 == 0)
		local pool = if preferS1 then s1Tracks else allTrackIdx
		local trIdx = pool[rng:NextInteger(1, #pool)]
		local tr = world.tracks[trIdx]

		local role: Archetypes.Role
		local slot = id % 10
		if tr.inScene1 and (slot == 0 or slot == 3 or slot == 6) then
			role = "pupil"
		elseif slot == 2 or slot == 7 then
			role = "elder"
		else
			role = "parent"
		end

		local startDist = rng:NextNumber() * tr.total
		local px, pz, dx, dz = sampleTrackScalars(tr, startDist)
		local dirSign = if rng:NextNumber() < 0.5 then 1 else -1
		local fx = dx * dirSign
		local fz = dz * dirSign
		local startYaw = dirToYaw(fx, fz)
		local rig, anim = buildRigAndAnim(role, id * 257)

		addAgent({
			id = id,
			rig = rig,
			anim = anim,
			role = role,
			state = "walk",
			returnState = "walk",
			trackIdx = trIdx,
			dist = startDist,
			dirSign = dirSign,
			speed = roleBaseSpeed(role, rng),
			actualSpeed = 0,
			posX = px,
			posZ = pz,
			y = tr.y,
			rightX = -fz,
			rightZ = fx,
			lateralOffset = 0,
			yaw = startYaw,
			targetYaw = startYaw,
			lookYaw = 0,
			targetLookYaw = 0,
			phase = rng:NextNumber() * TWO_PI,
			stateTimer = 0,
			crossIdx = nil,
			crossForward = true,
			crossT = 0,
			crossStartX = px,
			crossStartZ = pz,
			talkSpotIdx = nil,
			shopPostIdx = nil,
			inScene1 = tr.inScene1,
			nextCrossCooldown = 5 + rng:NextNumber() * 14,
			nextLookCooldown = 14 + rng:NextNumber() * 24,
			nextWaveCooldown = 8 + rng:NextNumber() * 18,
			carReactCooldown = 0,
			lastHornSeqSeen = 0,
			yieldTargetLat = 0,
			yieldCarX = px,
			yieldCarZ = pz,
			yieldHurry = false,
			yieldElapsed = 0,
			yieldDodged = false,
			activeThisFrame = false,
			hidden = true,
			animating = false,
			shadowEnabled = false,
		})
	end

	print(
		string.format(
			"[ro] people: %d R15 pedestrians (%d instances, %d tracks, %d crossings, %d talkSpots, %d shopPosts)",
			#agents,
			totalInstances,
			#world.tracks,
			#world.crossings,
			#world.talkSpots,
			#world.shopPosts
		)
	)
end

local function startCrossingIfNear(a: Agent, world: Planner.WorldPlan): boolean
	if a.nextCrossCooldown > 0 then
		return false
	end
	local tr = world.tracks[a.trackIdx]
	if not tr or #tr.crossIndices == 0 then
		return false
	end
	for _, ci in tr.crossIndices do
		local cw = world.crossings[ci]
		local dxF = a.posX - cw.fromM.X
		local dzF = a.posZ - cw.fromM.Z
		local dFrom2 = dxF * dxF + dzF * dzF
		local dxT = a.posX - cw.toM.X
		local dzT = a.posZ - cw.toM.Z
		local dTo2 = dxT * dxT + dzT * dzT
		if dFrom2 < 3.24 or dTo2 < 3.24 then
			a.state = "wait_cross"
			a.crossIdx = ci
			a.crossForward = dFrom2 <= dTo2
			a.crossT = 0
			a.stateTimer = 1.6 + (a.id % 5) * 0.3
			local curX = a.posX + a.rightX * a.lateralOffset
			local curZ = a.posZ + a.rightZ * a.lateralOffset
			a.posX = curX
			a.posZ = curZ
			a.lateralOffset = 0
			a.crossStartX = curX
			a.crossStartZ = curZ
			local endPt = if a.crossForward then cw.toM else cw.fromM
			a.targetYaw = dirToYaw(endPt.X - curX, endPt.Z - curZ)
			return true
		end
	end
	return false
end

local function findNearestTrack(
	world: Planner.WorldPlan,
	px: number,
	pz: number,
	fallbackIdx: number
): (number, number)
	local bestIdx = fallbackIdx
	local bestD2 = math.huge
	local bestS = 0
	for ti, tr in world.tracks do
		local mx, mz = sampleTrackScalars(tr, tr.total * 0.5)
		local mdx = mx - px
		local mdz = mz - pz
		local reach = tr.total + 25
		if mdx * mdx + mdz * mdz < reach * reach then
			for k = 0, 8 do
				local s = tr.total * (k / 8)
				local sx, sz = sampleTrackScalars(tr, s)
				local ddx = sx - px
				local ddz = sz - pz
				local d2 = ddx * ddx + ddz * ddz
				if d2 < bestD2 then
					bestD2 = d2
					bestIdx = ti
					bestS = s
				end
			end
		end
	end
	return bestIdx, bestS
end

local function crosswalkHeight(cw: Planner.CrossPath, crossT: number): number
	if crossT < 0.12 then
		return cw.yCurb + (cw.yRoad - cw.yCurb) * (crossT / 0.12)
	elseif crossT > 0.88 then
		return cw.yRoad + (cw.yCurb - cw.yRoad) * ((crossT - 0.88) / 0.12)
	end
	return cw.yRoad
end

local function enterYieldCar(
	a: Agent,
	curX: number,
	curZ: number,
	carX: number,
	carZ: number,
	escX: number,
	escZ: number,
	duration: number,
	stepDist: number
)
	if a.state ~= "yield_car" then
		if a.state == "talk" or a.state == "shop_idle" then
			a.returnState = a.state
		else
			a.returnState = "walk"
		end
		a.yieldElapsed = 0
		a.yieldDodged = false
		a.yieldTargetLat = a.lateralOffset
	end
	a.state = "yield_car"
	a.stateTimer = math.max(a.stateTimer, duration)
	a.yieldCarX = carX
	a.yieldCarZ = carZ
	a.targetYaw = dirToYaw(carX - curX, carZ - curZ)
	a.targetLookYaw = 0
	if stepDist > 0.05 and not a.yieldDodged then
		a.yieldDodged = true
		local proj = escX * a.rightX + escZ * a.rightZ
		local sideSign = if math.abs(proj) > 0.15
			then (if proj >= 0 then 1 else -1)
			else (if a.lateralOffset >= 0 then 1 else -1)
		local goal =
			math.clamp(a.lateralOffset + sideSign * stepDist, -MAX_CAR_DODGE_M, MAX_CAR_DODGE_M)
		a.yieldTargetLat = goal
	end
end

local function shout(root: BasePart, words: string)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(150, 40)
	board.StudsOffset = Vector3.new(0, 4.4, 0)
	board.MaxDistance = 130
	board.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Theme.FONT
	l.TextSize = 24
	l.TextColor3 = Color3.fromRGB(255, 240, 170)
	l.TextStrokeTransparency = 0.2
	l.Text = words
	l.Parent = board
	board.Parent = root
	task.delay(1.6, function()
		board:Destroy()
	end)
end

-- 좀비가 가까우면 놀라서 뛰기 시작한다
local function feelPanic(
	a: Agent,
	agentIdx: number,
	world: Planner.WorldPlan,
	x: number,
	z: number,
	now: number
)
	local source = panicSource
	if not source or now < (panicCheck[agentIdx] or 0) then
		return
	end
	panicCheck[agentIdx] = now + 0.3
	local from = source(Vector3.new(x * SPM, a.y * SPM, z * SPM), PANIC_RANGE)
	if not from then
		return
	end
	if now > (panicUntil[agentIdx] or 0) then
		shout(rootParts[agentIdx], PANIC_WORDS[a.id % #PANIC_WORDS + 1])
	end
	panicUntil[agentIdx] = now + 3
	if a.state == "cross" or a.state == "wait_cross" then
		a.yieldHurry = true
		return
	end
	if a.state ~= "walk" then
		if a.state == "talk" or a.state == "shop_idle" or a.returnState ~= "walk" then
			a.trackIdx, a.dist = findNearestTrack(world, x, z, a.trackIdx)
		end
		a.state = "walk"
		a.returnState = "walk"
	end
	local tr = world.tracks[a.trackIdx]
	if tr then
		local _, _, dx, dz = sampleTrackScalars(tr, a.dist)
		local away = dx * (x - from.X / SPM) + dz * (z - from.Z / SPM)
		a.dirSign = if away >= 0 then 1 else -1
	end
	a.nextLookCooldown = math.max(a.nextLookCooldown, 5)
	a.nextWaveCooldown = math.max(a.nextWaveCooldown, 8)
end

local function updateAgent(agentIdx: number, world: Planner.WorldPlan, dt: number, now: number)
	local a = agents[agentIdx]
	a.nextCrossCooldown = math.max(0, a.nextCrossCooldown - dt)
	a.nextLookCooldown = math.max(0, a.nextLookCooldown - dt)
	a.nextWaveCooldown = math.max(0, a.nextWaveCooldown - dt)
	a.carReactCooldown = math.max(0, a.carReactCooldown - dt)

	local prevWorldX = a.posX + a.rightX * a.lateralOffset
	local prevWorldZ = a.posZ + a.rightZ * a.lateralOffset

	feelPanic(a, agentIdx, world, prevWorldX, prevWorldZ, now)
	local panic = now < (panicUntil[agentIdx] or 0)

	-- 0) 경적(H) 및 접근 차량 감지(할당 0건)
	local threat, hazCarX, hazCarZ, escX, escZ = evaluateVehicleHazard(prevWorldX, prevWorldZ)

	if now - lastHornClock <= HORN_ACTIVE_SEC and a.lastHornSeqSeen ~= lastHornSeq then
		local hdx = prevWorldX - lastHornX
		local hdz = prevWorldZ - lastHornZ
		local hd2 = hdx * hdx + hdz * hdz
		if hd2 <= HORN_RANGE2 then
			a.lastHornSeqSeen = lastHornSeq
			totalHornReactions += 1
			local hDist = math.sqrt(hd2)
			local awayX = if hDist > 0.05 then hdx / hDist else a.rightX
			local awayZ = if hDist > 0.05 then hdz / hDist else a.rightZ
			if a.state == "cross" then
				a.yieldHurry = true
				a.targetLookYaw = lookYawToward(a.yaw, prevWorldX, prevWorldZ, lastHornX, lastHornZ)
			elseif a.state == "wait_cross" then
				a.stateTimer = math.max(a.stateTimer, 1.45)
				a.targetLookYaw = lookYawToward(a.yaw, prevWorldX, prevWorldZ, lastHornX, lastHornZ)
			else
				local baseRoleState = if a.state == "yield_car" then a.returnState else a.state
				local stepAside = if hDist < 10.5
					then (if baseRoleState == "talk" or baseRoleState == "shop_idle"
						then 0.45
						else 1.05)
					else 0
				enterYieldCar(
					a,
					prevWorldX,
					prevWorldZ,
					lastHornX,
					lastHornZ,
					awayX,
					awayZ,
					1.35 + (a.id % 4) * 0.15,
					stepAside
				)
			end
		end
	end

	-- 주행·접근 차량 직선 위협 시 한 번만 회피 진입(원거리 경적으로 멈춘 상태에서는 근접 위협 시 1회 옆걸음 업그레이드)
	if
		(threat == 3 or (threat == 1 and a.state == "walk"))
		and a.carReactCooldown <= 0
		and a.state ~= "cross"
		and a.state ~= "wait_cross"
		and (a.state ~= "yield_car" or (threat == 3 and not a.yieldDodged))
	then
		if a.state ~= "yield_car" then
			totalCarReactions += 1
		end
		local baseRoleState = if a.state == "yield_car" then a.returnState else a.state
		local dodgeDist = if threat == 3
			then (if baseRoleState == "talk" or baseRoleState == "shop_idle" then 0.55 else 1.1)
			else 0.7
		enterYieldCar(a, prevWorldX, prevWorldZ, hazCarX, hazCarZ, escX, escZ, 1.1, dodgeDist)
	end

	if a.state == "yield_car" then
		a.phase += dt * 2.2
		a.stateTimer -= dt
		a.yieldElapsed += dt
		if threat >= 2 then
			a.yieldCarX = hazCarX
			a.yieldCarZ = hazCarZ
			if a.yieldElapsed < 3.6 then
				a.stateTimer = math.max(a.stateTimer, 0.55)
			end
		end
		a.targetYaw = dirToYaw(a.yieldCarX - prevWorldX, a.yieldCarZ - prevWorldZ)
		a.targetLookYaw = math.sin(a.phase * 1.1) * 0.18
		local latDelta = a.yieldTargetLat - a.lateralOffset
		local maxLatStep = 2.2 * dt
		a.lateralOffset += math.clamp(latDelta, -maxLatStep, maxLatStep)
		if (a.stateTimer <= 0 and threat < 2) or a.yieldElapsed >= 4.2 then
			a.state = a.returnState
			a.yieldDodged = false
			a.targetLookYaw = 0
			a.carReactCooldown = 0.85
			if a.state == "talk" then
				a.stateTimer = 10 + (a.id % 6) * 2
			elseif a.state == "shop_idle" then
				a.stateTimer = 12 + (a.id % 5) * 2
			end
		end
	elseif a.state == "talk" then
		a.phase += dt * 1.9
		a.stateTimer -= dt
		a.lateralOffset *= math.exp(-3.5 * dt)
		a.targetLookYaw = math.sin(a.phase * 0.55) * 0.22
		if a.stateTimer <= 0 then
			if a.talkSpotIdx then
				-- 대화 중 간헐적으로 반갑게 손인사 후 다시 대화
				if a.nextWaveCooldown <= 0 then
					a.returnState = "talk"
					a.state = "wave"
					a.stateTimer = 1.7
					a.nextWaveCooldown = 26 + (a.id % 7) * 3
				else
					a.stateTimer = 11 + (a.id % 7) * 2
				end
			else
				a.state = "walk"
				a.nextLookCooldown = 20
			end
		end
	elseif a.state == "wave" then
		a.phase += dt * 2.0
		a.stateTimer -= dt
		a.targetLookYaw = 0
		if a.stateTimer <= 0 then
			a.state = a.returnState
			if a.state == "talk" then
				a.stateTimer = 11 + (a.id % 6) * 2
			end
		end
	elseif a.state == "look_around" then
		a.phase += dt * 1.8
		a.stateTimer -= dt
		a.targetLookYaw = math.sin(a.phase * 1.35) * 0.62
		if a.stateTimer <= 0 then
			a.state = "walk"
			a.targetLookYaw = 0
			a.nextLookCooldown = 22 + (a.id % 9) * 3
		end
	elseif a.state == "shop_idle" then
		local postIdx = a.shopPostIdx
		local post = if postIdx then world.shopPosts[postIdx] else nil
		if post then
			a.stateTimer -= dt
			if a.stateTimer > 8 then
				-- 상가 문 앞 서서 거리 살피기
				a.phase += dt * 1.4
				a.posX = post.posM.X
				a.posZ = post.posM.Z
				a.y = post.y
				a.lateralOffset *= math.exp(-4.0 * dt)
				a.targetYaw = dirToYaw(post.facingM.X, post.facingM.Z)
				a.targetLookYaw = math.sin(a.phase * 0.6) * 0.35
			else
				-- 짧은 상가 앞 왕복(진열 확인·정리 느낌, ~1.12 m/s 자연 보폭)
				local u = math.clamp(1 - a.stateTimer / 8, 0, 1)
				local backForth = if u < 0.5 then u * 2 else (1 - u) * 2
				local prevX = a.posX
				local prevZ = a.posZ
				a.posX = post.posM.X + (post.patrolEndM.X - post.posM.X) * backForth
				a.posZ = post.posM.Z + (post.patrolEndM.Z - post.posM.Z) * backForth
				a.y = post.y
				a.lateralOffset *= math.exp(-4.0 * dt)
				local dmx = a.posX - prevX
				local dmz = a.posZ - prevZ
				if dmx * dmx + dmz * dmz > 1e-8 then
					a.targetYaw = dirToYaw(dmx, dmz)
				end
				a.targetLookYaw = 0
				if a.stateTimer <= 0 then
					a.stateTimer = 16 + (a.id % 6) * 2.5
				end
			end
		end
	elseif a.state == "wait_cross" then
		local ci = a.crossIdx
		local cw = if ci then world.crossings[ci] else nil
		if not cw then
			a.state = "walk"
		else
			a.phase += dt * 2.4
			a.stateTimer -= dt
			if a.crossT > 0 then
				-- 차도에서 물러나는 중이면 출발 연석(crossT = 0)까지 부드럽게 걸어 되돌아온다
				local endPt = if a.crossForward then cw.toM else cw.fromM
				local dcx = endPt.X - a.crossStartX
				local dcz = endPt.Z - a.crossStartZ
				local span = math.max(1, math.sqrt(dcx * dcx + dcz * dcz))
				a.crossT = math.max(0, a.crossT - (a.speed * 1.45 * dt) / span)
				a.posX = a.crossStartX + dcx * a.crossT
				a.posZ = a.crossStartZ + dcz * a.crossT
				a.y = crosswalkHeight(cw, a.crossT)
				if a.crossT <= 0.01 then
					a.crossT = 0
					a.posX = a.crossStartX
					a.posZ = a.crossStartZ
					a.y = cw.yCurb
					a.targetYaw = dirToYaw(dcx, dcz)
				else
					a.targetYaw = dirToYaw(-dcx, -dcz)
				end
			end
			if threat >= 2 then
				-- 접근 차량이 있으면 연석에서 기다리며 차 쪽을 주시한다
				a.stateTimer = math.max(a.stateTimer, 0.55)
				a.targetLookYaw = lookYawToward(a.yaw, prevWorldX, prevWorldZ, hazCarX, hazCarZ)
			else
				-- 횡단보도 연석에서 좌우 차량 살피기
				a.targetLookYaw = math.sin(a.phase * 1.45) * 0.68
			end
			-- 보행 신호가 녹색일 때만 발을 내디디고, 기다리는 동안에는 차를 세우지 않는다
			local go = Signals.mayWalk(cw.centerM, cw.toM - cw.fromM, Signals.now())
			if go or a.crossT > 0.01 then
				CrossingState.mark(a.id, cw.centerM.X, cw.centerM.Z, now, 0.9)
			end
			if go and a.stateTimer <= 0 and threat < 2 and a.crossT <= 0.01 then
				a.state = "cross"
				a.crossT = 0
				a.yieldHurry = false
				a.targetLookYaw = 0
			end
		end
	elseif a.state == "cross" then
		local ci = a.crossIdx
		local cw = if ci then world.crossings[ci] else nil
		if not cw then
			a.state = "walk"
		else
			local endPt = if a.crossForward then cw.toM else cw.fromM
			local dcx = endPt.X - a.crossStartX
			local dcz = endPt.Z - a.crossStartZ
			local span = math.max(1, math.sqrt(dcx * dcx + dcz * dcz))
			if threat == 3 and a.crossT < 0.24 then
				-- 방금 차도에 발을 내디뎠는데 차가 바로 다가오면 wait_cross 로 전환해 연석까지 부드럽게 후퇴한다
				totalCarReactions += 1
				a.crossT = math.max(0, a.crossT - (a.speed * 1.45 * dt) / span)
				a.posX = a.crossStartX + dcx * a.crossT
				a.posZ = a.crossStartZ + dcz * a.crossT
				a.y = crosswalkHeight(cw, a.crossT)
				a.state = "wait_cross"
				a.stateTimer = math.max(a.stateTimer, 0.9)
				a.targetYaw = dirToYaw(-dcx, -dcz)
				a.targetLookYaw = lookYawToward(a.yaw, prevWorldX, prevWorldZ, hazCarX, hazCarZ)
				CrossingState.mark(a.id, cw.centerM.X, cw.centerM.Z, now, 0.9)
			else
				local hurry = a.yieldHurry or threat >= 2
				local speedMul = if hurry then 1.68 else 1.12
				local stepDist = a.speed * speedMul * dt
				a.crossT = math.min(1, a.crossT + stepDist / span)
				a.posX = a.crossStartX + dcx * a.crossT
				a.posZ = a.crossStartZ + dcz * a.crossT
				a.lateralOffset = 0
				a.targetYaw = dirToYaw(dcx, dcz)
				a.targetLookYaw = if threat >= 2
					then lookYawToward(a.yaw, prevWorldX, prevWorldZ, hazCarX, hazCarZ)
					else 0

				-- 연석 <-> 차도 부드러운 높이 보간
				a.y = crosswalkHeight(cw, a.crossT)

				CrossingState.mark(a.id, cw.centerM.X, cw.centerM.Z, now, 0.9)
				if a.crossT >= 1 then
					CrossingState.clear(a.id)
					a.state = "walk"
					a.yieldHurry = false
					a.crossIdx = nil
					a.nextCrossCooldown = 22 + (a.id % 9) * 2.5
					local bestIdx, bestS = findNearestTrack(world, a.posX, a.posZ, a.trackIdx)
					a.trackIdx = bestIdx
					a.dist = bestS
					a.y = world.tracks[bestIdx].y
				end
			end
		end
	else
		-- state == "walk"
		local tr = world.tracks[a.trackIdx]
		if tr then
			local lateralTarget, speedFactor, waveNeighborIdx = evaluateNeighbors(agentIdx, now)
			if panic then
				speedFactor = PANIC_SPEED / math.max(a.speed, 0.4)
				waveNeighborIdx = 0
			end

			if waveNeighborIdx ~= 0 then
				local nb = agents[waveNeighborIdx]
				local nbx = nb.posX + nb.rightX * nb.lateralOffset
				local nbz = nb.posZ + nb.rightZ * nb.lateralOffset
				a.returnState = "walk"
				a.state = "wave"
				a.stateTimer = 1.7 + (a.id % 3) * 0.2
				a.nextWaveCooldown = 28 + (a.id % 7) * 4
				a.targetYaw = dirToYaw(nbx - prevWorldX, nbz - prevWorldZ)
				a.targetLookYaw = 0
			elseif a.nextLookCooldown <= 0 then
				a.state = "look_around"
				a.stateTimer = 2.1 + (a.id % 4) * 0.35
				a.phase = 0
			else
				-- 큰 방향 전환 중에는 전진 속도를 줄여 제자리 선회처럼 자연스럽게 회전
				local turnDiff = math.abs(angleDiff(a.yaw, a.targetYaw))
				local turnSlow = math.max(0.28, math.cos(math.min(turnDiff, math.pi * 0.5)))
				local stepDist = a.speed * speedFactor * turnSlow * dt
				a.dist += stepDist * a.dirSign
				if a.dist >= tr.total then
					a.dist = tr.total
					a.dirSign = -1
				elseif a.dist <= 0 then
					a.dist = 0
					a.dirSign = 1
				end

				local px, pz, dx, dz = sampleTrackScalars(tr, a.dist)
				local fx = dx * a.dirSign
				local fz = dz * a.dirSign
				a.posX = px
				a.posZ = pz
				a.y = tr.y
				a.rightX = -fz
				a.rightZ = fx
				a.targetYaw = dirToYaw(fx, fz)
				if threat == 2 then
					-- 인접 차로에 차량이 지나갈 때는 보도 안쪽으로 살짝 비켜서며 곁눈질한다
					local carProj = escX * a.rightX + escZ * a.rightZ
					local sideBias = if carProj >= 0 then 0.48 else -0.48
					lateralTarget =
						math.clamp(lateralTarget + sideBias, -MAX_CAR_DODGE_M, MAX_CAR_DODGE_M)
					a.targetLookYaw = lookYawToward(a.yaw, prevWorldX, prevWorldZ, hazCarX, hazCarZ)
				else
					a.targetLookYaw = 0
				end

				local latAlpha = 1 - math.exp(-LATERAL_STIFFNESS * dt)
				a.lateralOffset += (lateralTarget - a.lateralOffset) * latAlpha

				if not panic then
					startCrossingIfNear(a, world)
				end
			end
		end
	end

	-- dt 독립 부드러운 yaw / lookYaw 보간
	local newYaw = stepYawSmooth(a.yaw, a.targetYaw, dt)
	a.yaw = newYaw
	local lookAlpha = 1 - math.exp(-LOOK_STIFFNESS * dt)
	a.lookYaw += (a.targetLookYaw - a.lookYaw) * lookAlpha

	-- 실제 지상 이동 거리 기반 속도 계산 (발 미끄러짐 방지)
	local curWorldX = a.posX + a.rightX * a.lateralOffset
	local curWorldZ = a.posZ + a.rightZ * a.lateralOffset
	local movedDx = curWorldX - prevWorldX
	local movedDz = curWorldZ - prevWorldZ
	local instantSpeed = if dt > 1e-4
		then math.sqrt(movedDx * movedDx + movedDz * movedDz) / dt
		else 0
	local speedAlpha = 1 - math.exp(-18.0 * dt)
	a.actualSpeed += (instantSpeed - a.actualSpeed) * speedAlpha
	if a.actualSpeed < 0.02 then
		a.actualSpeed = 0
	end
end

local function toAnimState(a: Agent): AnimGraph.AnimState
	local st = a.state
	if st == "walk" or st == "cross" then
		return "walk"
	elseif st == "yield_car" or st == "wait_cross" then
		return if a.actualSpeed > 0.35 then "walk" else "look_around"
	elseif st == "look_around" then
		return "look_around"
	elseif st == "talk" then
		return "talk"
	elseif st == "wave" then
		return "wave"
	elseif st == "shop_idle" then
		return "shop_idle"
	end
	return "wait"
end

local function setShadows(a: Agent, enabled: boolean)
	if a.shadowEnabled == enabled then
		return
	end
	a.shadowEnabled = enabled
	for _, part in a.rig.shadowParts do
		part.CastShadow = enabled
	end
end

local function step(dt: number)
	local world = plan
	if not world or #agents == 0 then
		return
	end
	local t0 = os.clock()
	local safeDt = math.min(dt, 0.1)
	local now = t0
	local clock = Lighting.ClockTime
	local hasCam, camX, camZ = cameraOrPlayerPosScalars()
	local lim = Quality.limits()
	local maxCount = math.min(#agents, lim.maxPedestrians)
	local animDist2 = lim.pedAnimDistM * lim.pedAnimDistM
	local shadowDist2 = lim.pedShadowDistM * lim.pedShadowDistM

	-- 1단계: 활성 에이전트 판정, 차량 위험 수집 및 재사용 공간 해시 채우기 (할당 0건)
	collectVehicleHazards()
	clearSpatialHash()
	local night = workspace:GetAttribute("NightPhase") == "night"
	for i = 1, #agents do
		local a = agents[i]
		local activity = Planner.roleActivity(a.role, clock)
		if night then
			activity = math.max(activity, 0.6)
		end
		local activeBySchedule = ((a.id * 29) % 100) / 100 < activity
		local withinCap = i <= maxCount and activeBySchedule
		a.activeThisFrame = withinCap
		if withinCap then
			insertSpatialHash(
				i,
				a.posX + a.rightX * a.lateralOffset,
				a.posZ + a.rightZ * a.lateralOffset
			)
		end
	end

	-- 2단계: 상태 갱신, 거리 기반 Animator LOD, HumanoidRootPart CFrame 기록
	for i = 1, #agents do
		local a = agents[i]
		if not a.activeThisFrame then
			if not a.hidden then
				a.hidden = true
				a.animating = false
				CrossingState.clear(a.id)
				setShadows(a, false)
				a.anim:pause()
			end
			rootCFrames[i] = PARK_HIDDEN_CF
			continue
		end

		updateAgent(i, world, safeDt, now)

		local wx = a.posX + a.rightX * a.lateralOffset
		local wz = a.posZ + a.rightZ * a.lateralOffset
		local d2 = 0
		if hasCam then
			local dx = wx - camX
			local dz = wz - camZ
			d2 = dx * dx + dz * dz
		end

		if d2 > animDist2 then
			if not a.hidden then
				a.hidden = true
				a.animating = false
				setShadows(a, false)
				a.anim:pause()
			end
			rootCFrames[i] = PARK_HIDDEN_CF
		else
			a.hidden = false
			a.animating = true
			local allowShadow = shadowDist2 > 0 and d2 <= shadowDist2
			setShadows(a, allowShadow)
			a.anim:update(toAnimState(a), a.actualSpeed, a.lookYaw, true)
			rootCFrames[i] = CFrame.new(wx * SPM, a.y * SPM + a.rig.rootOffsetStuds, wz * SPM)
				* CFrame.Angles(0, a.yaw, 0)
		end
	end

	-- 3단계: HumanoidRootPart 56개만 단일 BulkMoveTo 로 이동 (사지는 R15 Animator 구동)
	workspace:BulkMoveTo(rootParts, rootCFrames, Enum.BulkMoveMode.FireCFrameChanged)

	local stepMs = (os.clock() - t0) * 1000
	if not hasStepSample then
		avgStepMs = stepMs
		hasStepSample = true
	else
		avgStepMs = avgStepMs * 0.9 + stepMs * 0.1
	end
end

function Crowd.setPanicSource(source: (Vector3, number) -> Vector3?)
	panicSource = source
end

function Crowd.panicking(): number
	local n, now = 0, os.clock()
	for _, t in panicUntil do
		if now < t then
			n += 1
		end
	end
	return n
end

function Crowd.triggerHornAt(posStuds: Vector3)
	recordHornStuds(posStuds)
end

function Crowd.stats(): Stats
	local vis = 0
	local animCount = 0
	local cross = 0
	local react = 0
	for _, a in agents do
		if not a.hidden then
			vis += 1
		end
		if a.animating then
			animCount += 1
		end
		if a.state == "wait_cross" or a.state == "cross" then
			cross += 1
		end
		if a.state == "yield_car" or a.yieldHurry then
			react += 1
		end
	end
	return {
		total = #agents,
		visible = vis,
		animating = animCount,
		crossing = cross,
		reacting = react,
		hazards = hazCount,
		hornReactions = totalHornReactions,
		carReactions = totalCarReactions,
		instances = totalInstances,
		avgStepMs = math.floor(avgStepMs * 1000 + 0.5) / 1000,
	}
end

function Crowd.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	Quality.startMonitor()

	local folder = Instance.new("Folder")
	folder.Name = "PeopleLocal"
	folder.Parent = workspace
	rootFolder = folder

	-- 운전 차량(DriveRig) 및 경적(HornSignal) 감시 바인딩
	for _, inst in CollectionService:GetTagged(DRIVE_RIG_TAG) do
		registerDriveRig(inst)
	end
	rigAddConn = CollectionService:GetInstanceAddedSignal(DRIVE_RIG_TAG):Connect(registerDriveRig)
	rigRemConn = CollectionService:GetInstanceRemovedSignal(DRIVE_RIG_TAG)
		:Connect(unregisterDriveRig)
	hornUnsub = HornSignal.onClientHorn(function(posStuds: Vector3)
		recordHornStuds(posStuds)
	end)
	hornAttrConn = workspace:GetAttributeChangedSignal(HornSignal.ATTR_LAST_SEQ):Connect(function()
		local seq = workspace:GetAttribute(HornSignal.ATTR_LAST_SEQ)
		local pos = workspace:GetAttribute(HornSignal.ATTR_LAST_POS)
		if type(seq) == "number" and seq ~= lastServerHornSeq and typeof(pos) == "Vector3" then
			lastServerHornSeq = seq
			-- 로컬 경적이 방금 동일 프레임에 이미 전달됐으면 중복 카운트 방지
			if os.clock() - lastHornClock > 0.15 then
				recordHornStuds(pos :: Vector3)
			end
		end
	end)

	-- 서버가 만드는 본보기를 기다리는 동안 다른 시작 작업을 막지 않는다
	task.spawn(function()
		PeopleModels.waitReady(25)
		if rootFolder ~= folder then
			return
		end
		createCrowd(folder)
		step(0)
		conn = RunService.Heartbeat:Connect(step)
	end)
end

function Crowd.stop()
	if not started then
		return
	end
	started = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if rigAddConn then
		rigAddConn:Disconnect()
		rigAddConn = nil
	end
	if rigRemConn then
		rigRemConn:Disconnect()
		rigRemConn = nil
	end
	if hornAttrConn then
		hornAttrConn:Disconnect()
		hornAttrConn = nil
	end
	if hornUnsub then
		hornUnsub()
		hornUnsub = nil
	end
	for _, a in agents do
		a.anim:destroy()
	end
	CrossingState.clearAll()
	if rootFolder then
		rootFolder:Destroy()
		rootFolder = nil
	end
	clearSpatialHash()
	table.clear(agents)
	table.clear(rootParts)
	table.clear(rootCFrames)
	table.clear(driveRigs)
	hazCount = 0
	totalHornReactions = 0
	totalCarReactions = 0
	for i = 1, MAX_POOL do
		gridNext[i] = 0
		activeGridKeys[i] = 0
	end
	totalInstances = 0
	avgStepMs = 0
	hasStepSample = false
end

return Crowd
