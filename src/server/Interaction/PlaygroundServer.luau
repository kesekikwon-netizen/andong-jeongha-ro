--!strict
--!native
-- PlaygroundServer: 정하동 어린이공원 놀이터 서버 권한 상태머신 (Commit 1 + Commit 2 전체 기구).
-- 미끄럼틀(원통/물결/유아), 그네(일반/바구니/유아), 시소(1~2인), 회전무대(외부 밀기+1~4인),
-- 짚라인(활강+자동 복귀), 트램펄린(안전 정점 1.8~2.4m), 스프링 놀이기구(2축 감쇠), 모래놀이터를
-- 서버 단일 진실로 시뮬레이션하고 기존 Remotes.Interaction 으로만 동기화한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Ids = require(ReplicatedStorage.Shared.Interaction.Ids)
local State = require(ReplicatedStorage.Shared.Interaction.State)
local PromptFactory = require(script.Parent.PromptFactory)
local PlaygroundPose = require(script.Parent.PlaygroundPose)
local PlaygroundTypes = require(ReplicatedStorage.Shared.Build.Playground.PlaygroundTypes)
local ParkParcel = require(ReplicatedStorage.Shared.Build.Playground.ParkParcel)
local NeighborhoodParks = require(ReplicatedStorage.Shared.Build.Playground.NeighborhoodParks)

local PlaygroundServer = {}

export type EquipState = "idle" | "active" | "returning"

type RideKindGroup = "slide" | "swing" | "seesaw" | "merry" | "zipline" | "spring"

type SlideRider = {
	character: Model,
	player: Player?,
	humanoid: Humanoid,
	root: BasePart,
	equipId: string,
	dist: number,
	speed: number,
	startedAt: number,
	diedConn: RBXScriptConnection?,
	ancestryConn: RBXScriptConnection?,
}

type SeatedOccupant = {
	character: Model,
	player: Player?,
	humanoid: Humanoid,
	root: BasePart,
	seat: Seat,
	seatIndex: number,
	pumpAxis: number,
	resonantPump: boolean,
	lastInputAt: number,
	diedConn: RBXScriptConnection?,
	ancestryConn: RBXScriptConnection?,
}

type SlideData = {
	waypoints: { Vector3 },
	cumDist: { number },
	totalLength: number,
	exitPos: Vector3,
	exitForward: Vector3,
	speedMps: number,
	lastLaunchAt: number,
	riders: { [Model]: SlideRider },
	riderCount: number,
}

type PartOffset = {
	part: BasePart,
	relCF: CFrame,
}

type SwingData = {
	restPivot: CFrame,
	restParts: { PartOffset },
	pivotPos: Vector3,
	axis: Vector3,
	ropeLengthStuds: number,
	maxAngleRad: number,
	seatCapacity: number,
	seats: { Seat },
	angle: number,
	omega: number,
	occupants: { [Model]: SeatedOccupant },
	occupantCount: number,
}

type SeesawData = {
	pivotModel: Model,
	restPivot: CFrame,
	restParts: { PartOffset },
	pivotPos: Vector3,
	axis: Vector3,
	maxAngleRad: number,
	seats: { Seat },
	angle: number,
	omega: number,
	occupants: { [Model]: SeatedOccupant },
	occupantCount: number,
}

type MerryData = {
	spinModel: Model,
	restPivot: CFrame,
	restParts: { PartOffset },
	pivotPos: Vector3,
	maxSpinRadS: number,
	seats: { Seat },
	pushTrigger: BasePart?,
	pushPrompt: ProximityPrompt?,
	angle: number,
	omega: number,
	occupants: { [Model]: SeatedOccupant },
	occupantCount: number,
}

type ZipLineData = {
	trolley: Model,
	trolleyRestPivot: CFrame,
	restParts: { PartOffset },
	startPos: Vector3,
	endPos: Vector3,
	travelDir: Vector3,
	totalLength: number,
	exitPos: Vector3,
	seats: { Seat },
	progress: number,
	speed: number,
	rider: SeatedOccupant?,
	startedAt: number,
}

type TrampolineData = {
	bouncePad: BasePart,
	apexM: number,
	restPos: Vector3,
	recoilTimer: number,
}

type SpringData = {
	pivotModel: Model,
	restPivot: CFrame,
	restParts: { PartOffset },
	pivotPos: Vector3,
	axis: Vector3,
	sideAxis: Vector3,
	maxPitchRad: number,
	maxRollRad: number,
	seats: { Seat },
	pitch: number,
	pitchVel: number,
	roll: number,
	rollVel: number,
	occupants: { [Model]: SeatedOccupant },
	occupantCount: number,
}

type SandPitData = {
	centerPos: Vector3,
}

type EquipRecord = {
	equipId: string,
	playgroundId: string,
	equipKind: PlaygroundTypes.EquipKind,
	label: string,
	model: Model,
	trigger: BasePart,
	prompt: ProximityPrompt?,
	state: EquipState,
	slide: SlideData?,
	swing: SwingData?,
	seesaw: SeesawData?,
	merry: MerryData?,
	zipline: ZipLineData?,
	trampoline: TrampolineData?,
	spring: SpringData?,
	sandpit: SandPitData?,
}

type RateBucket = {
	windowStart: number,
	windowCount: number,
	lastActionAt: number,
	lastInputAt: number,
}

type ActiveRideRef = {
	equipId: string,
	equipKind: PlaygroundTypes.EquipKind,
	kindGroup: RideKindGroup,
}

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local CHILD = PlaygroundTypes.CHILD_NAMES
local LIMITS = PlaygroundTypes.LIMITS

local GRAVITY_STUDS = 9.81 * SPM
local MAX_DT = 0.05
local SLIDE_LAUNCH_SPACING_SEC = 0.55
local SLIDE_MAX_DURATION_SEC = 15.0
local SLIDE_SURFACE_OFFSET_STUDS = 0.35

local SWING_DAMPING_OCCUPIED = 0.22
local SWING_DAMPING_IDLE = 0.90
local SWING_PUMP_ACCEL = 3.8
local SWING_COUNTER_ACCEL = 0.55
local SWING_MAX_OMEGA = 4.6
local SWING_IDLE_ANGLE_EPS = 0.004
local SWING_IDLE_OMEGA_EPS = 0.015

local SEESAW_SPRING_K = 4.2
local SEESAW_DAMPING_OCCUPIED = 1.15
local SEESAW_DAMPING_IDLE = 2.6
local SEESAW_SOLO_WEIGHT_ACCEL = 1.65
local SEESAW_PUMP_ACCEL = 5.4
local SEESAW_MAX_OMEGA = 3.2

local MERRY_PUSH_IMPULSE = 2.15
local MERRY_RIDER_PUMP_ACCEL = 2.40
local MERRY_DAMPING_OCCUPIED = 0.14
local MERRY_DAMPING_IDLE = 0.25

local ZIP_ACCEL_STUDS = 16.0
local ZIP_MAX_SPEED_STUDS = 24.0
local ZIP_RETURN_SPEED_STUDS = 12.5
local ZIP_MAX_DURATION_SEC = 12.0

local TRAMPOLINE_COOLDOWN_SEC = 0.30
local TRAMPOLINE_MAX_VY_STUDS = 122.0
local TRAMPOLINE_MAX_HORIZ_STUDS = 18.0
local TRAMPOLINE_RECOIL_SEC = 0.16

local SPRING_K = 22.0
local SPRING_DAMPING = 2.0
local SPRING_PUMP_ACCEL = 18.0
local SPRING_MAX_PITCH_RAD = math.rad(24)
local SPRING_MAX_ROLL_RAD = math.rad(10)

local RESEAT_COOLDOWN_SEC = 0.85
local RATE_ACTION_MIN_SEC = 0.22
local RATE_INPUT_MIN_SEC = 0.035
local RATE_BURST_MAX = 32
local MAX_PAYLOAD_KEYS = 10
local MAX_PAYLOAD_DEPTH = 2

local SLIDE_KINDS: { [string]: boolean } = {
	TubeSlide = true,
	WaveSlide = true,
	ToddlerSlide = true,
}

local SWING_KINDS: { [string]: boolean } = {
	NormalSwing = true,
	BasketSwing = true,
	ToddlerSwing = true,
}

local running = false
local interactRemote: RemoteEvent? = nil
local equips: { [string]: EquipRecord } = {}
local equipOrder: { string } = {}
local activeRides: { [Model]: ActiveRideRef } = {}
local rateBuckets: { [Player]: RateBucket } = {}
local actionCooldowns: { [Model]: { [string]: number } } = {}
local seatCooldowns: { [Model]: { [Seat]: number } } = {}
local connections: { RBXScriptConnection } = {}
local playerConns: { [Player]: { RBXScriptConnection } } = {}

-- ── 유한수·페이로드 검증 헬퍼 ──────────────────────────────────

local function isFiniteNumber(v: unknown): boolean
	if typeof(v) ~= "number" then
		return false
	end
	local n = v :: number
	return n == n and math.abs(n) ~= math.huge
end

local function isFiniteVector3(v: Vector3): boolean
	return isFiniteNumber(v.X) and isFiniteNumber(v.Y) and isFiniteNumber(v.Z)
end

local function validateTableLimits(tbl: any, depth: number): boolean
	if depth > MAX_PAYLOAD_DEPTH then
		return false
	end
	local count = 0
	for k, v in tbl do
		count += 1
		if count > MAX_PAYLOAD_KEYS then
			return false
		end
		if typeof(k) ~= "string" or #k > 32 then
			return false
		end
		if typeof(v) == "table" then
			if not validateTableLimits(v, depth + 1) then
				return false
			end
		elseif typeof(v) == "number" then
			if not isFiniteNumber(v) then
				return false
			end
		elseif typeof(v) == "string" then
			if #v > 64 then
				return false
			end
		elseif typeof(v) ~= "boolean" then
			return false
		end
	end
	return true
end

local function checkRateLimit(player: Player, isInput: boolean): boolean
	local now = os.clock()
	local b = rateBuckets[player]
	if not b then
		b = {
			windowStart = now,
			windowCount = 0,
			lastActionAt = 0,
			lastInputAt = 0,
		}
		rateBuckets[player] = b
	end
	if now - b.windowStart >= 1.0 then
		b.windowStart = now
		b.windowCount = 0
	end
	b.windowCount += 1
	if b.windowCount > RATE_BURST_MAX then
		return false
	end
	if isInput then
		if now - b.lastInputAt < RATE_INPUT_MIN_SEC then
			return false
		end
		b.lastInputAt = now
	else
		if now - b.lastActionAt < RATE_ACTION_MIN_SEC then
			return false
		end
		b.lastActionAt = now
	end
	return true
end

local function checkCooldown(character: Model, key: string, durationSec: number): boolean
	local now = os.clock()
	local map = actionCooldowns[character]
	if map and map[key] and now - map[key] < durationSec then
		return false
	end
	if not map then
		map = {}
		actionCooldowns[character] = map
	end
	map[key] = now
	return true
end

local function getCharacterParts(character: Model): (Humanoid?, BasePart?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootInst = character:FindFirstChild("HumanoidRootPart")
	local root = if rootInst and rootInst:IsA("BasePart") then rootInst :: BasePart else nil
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil
	end
	if not isFiniteVector3(root.Position) then
		return nil, nil
	end
	return humanoid, root
end

local function setEquipState(rec: EquipRecord, nextState: EquipState)
	if rec.state ~= nextState then
		rec.state = nextState
		if rec.model.Parent then
			rec.model:SetAttribute("EquipState", nextState)
		end
	end
end

local function getParkSurfaceHeights(playgroundId: string): (number, number)
	local spec = NeighborhoodParks.getParkSpec(playgroundId)
	if spec then
		return spec.grassTopY, spec.epdmTopY
	end
	return ParkParcel.getGroundY(), ParkParcel.getEpdmY()
end

local function clampWorldStudsToParcel(playgroundId: string, pos: Vector3, insetM: number): Vector3
	local xM = pos.X / SPM
	local zM = pos.Z / SPM
	local cxM, czM = xM, zM
	if
		playgroundId == PlaygroundTypes.PLAYGROUND_ID
		or NeighborhoodParks.getParkSpec(playgroundId) ~= nil
	then
		cxM, czM = NeighborhoodParks.clampPoint(playgroundId, xM, zM, insetM)
	end
	local grassY = getParkSurfaceHeights(playgroundId)
	local minY = grassY * SPM
	local y = if isFiniteNumber(pos.Y) then math.max(pos.Y, minY) else minY + 3.0
	return Vector3.new(cxM * SPM, y, czM * SPM)
end

local function notifyClient(player: Player?, action: string, payload: { [string]: any })
	if player and interactRemote and player.Parent == Players then
		interactRemote:FireClient(player, action, payload)
	end
end

local function broadcastNearbyEvent(
	origin: Vector3,
	radiusStuds: number,
	payload: { [string]: any },
	excludePlayer: Player?
)
	if not interactRemote then
		return
	end
	for _, p in Players:GetPlayers() do
		if excludePlayer and p == excludePlayer then
			continue
		end
		local char = p.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") and (hrp.Position - origin).Magnitude <= radiusStuds then
			interactRemote:FireClient(p, "playgroundEvent", payload)
		end
	end
end

local function snapshotRestParts(pivotModel: Model, restPivot: CFrame): { PartOffset }
	local inv = restPivot:Inverse()
	local out: { PartOffset } = {}
	for _, desc in pivotModel:GetDescendants() do
		if desc:IsA("BasePart") then
			table.insert(out, {
				part = desc,
				relCF = inv * desc.CFrame,
			})
		end
	end
	return out
end

local function pivotModelGuarded(pivotModel: Model, targetPivot: CFrame, restParts: { PartOffset })
	if not pivotModel.Parent then
		return
	end
	pivotModel:PivotTo(targetPivot)
	-- SeatWeld 연결 상태에서 외부 텔레포트가 일어나더라도 좌석·파트 상대 오프셋 이탈을 즉시 복원한다
	for _, item in restParts do
		local p = item.part
		if p.Parent then
			local expected = targetPivot * item.relCF
			if
				(p.Position - expected.Position).Magnitude > 0.04
				or expected.LookVector:Dot(p.CFrame.LookVector) < 0.998
			then
				p.CFrame = expected
			end
		end
	end
end

local function resolveCharacterFromHit(hit: BasePart): (Model?, Player?)
	local cur: Instance? = hit.Parent
	while cur and cur ~= workspace do
		if cur:IsA("Model") then
			local plr = Players:GetPlayerFromCharacter(cur)
			if plr then
				return cur, plr
			end
		end
		cur = cur.Parent
	end
	return nil, nil
end

local function setSeatCooldown(character: Model, seat: Seat)
	if not character.Parent then
		return
	end
	local sc = seatCooldowns[character]
	if not sc then
		sc = {}
		seatCooldowns[character] = sc
	end
	sc[seat] = os.clock() + RESEAT_COOLDOWN_SEC
end

local function clearSeatCooldown(character: Model, seat: Seat)
	local sc = seatCooldowns[character]
	if sc then
		sc[seat] = nil
	end
end

local function destroySeatWeld(seat: Seat)
	local seatWeld = seat:FindFirstChild("SeatWeld")
	if seatWeld and seatWeld:IsA("Weld") then
		seatWeld:Destroy()
	end
end

local function clearAnySeatWeld(humanoid: Humanoid)
	local curSeat = humanoid.SeatPart
	if curSeat and curSeat:IsA("Seat") then
		destroySeatWeld(curSeat)
	elseif curSeat then
		local seatWeld = curSeat:FindFirstChild("SeatWeld")
		if seatWeld and seatWeld:IsA("Weld") then
			seatWeld:Destroy()
		end
	end
	humanoid.Sit = false
end

local function findAvailableSeat(
	seats: { Seat },
	occupants: { [Model]: SeatedOccupant },
	character: Model,
	preferredSeat: Seat?,
	preferredIndex: number?,
	isPassiveTouch: boolean
): (Seat?, number?)
	local now = os.clock()
	local sc = seatCooldowns[character]

	local function isSeatFree(seat: Seat): boolean
		if not seat.Parent then
			return false
		end
		-- 수동 재탑승([E]/start)은 즉시 허용하고, 하차 직후 발걸침 자동 착석(isPassiveTouch)만 쿨다운 차단
		if isPassiveTouch and sc and sc[seat] and now < sc[seat] then
			return false
		end
		for charKey, occ in occupants do
			if occ.seat == seat and charKey ~= character then
				return false
			end
		end
		local existingOcc = seat.Occupant
		if existingOcc ~= nil and existingOcc.Parent ~= character then
			return false
		end
		return true
	end

	if preferredSeat then
		for idx, s in seats do
			if s == preferredSeat and isSeatFree(s) then
				return s, idx
			end
		end
	end

	if preferredIndex and preferredIndex >= 1 and preferredIndex <= #seats then
		local s = seats[preferredIndex]
		if isSeatFree(s) then
			return s, preferredIndex
		end
	end

	for idx, s in seats do
		if isSeatFree(s) then
			return s, idx
		end
	end
	return nil, nil
end

local function placeSafeExit(
	playgroundId: string,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	rawExitPos: Vector3,
	facingDir: Vector3,
	linearVel: Vector3
)
	if not character.Parent or not humanoid.Parent or not root.Parent or humanoid.Health <= 0 then
		if root.Parent then
			root.Anchored = false
		end
		return
	end
	-- Anchored Seat 에 SeatWeld 가 남아 있으면 root.CFrame 이동 시 Seat 까지 끌려가므로 반드시 먼저 해제
	clearAnySeatWeld(humanoid)
	humanoid.AutoRotate = true
	root.Anchored = false

	local dir = Vector3.new(facingDir.X, 0, facingDir.Z)
	if dir.Magnitude < 1e-3 then
		dir = Vector3.new(0, 0, 1)
	else
		dir = dir.Unit
	end

	local hipY = math.max(humanoid.HipHeight + root.Size.Y * 0.5 + 0.35, 2.8)
	local _, epdmY = getParkSurfaceHeights(playgroundId)
	local groundY = epdmY * SPM + hipY
	local safePos = clampWorldStudsToParcel(playgroundId, rawExitPos, 1.2)
	safePos = Vector3.new(safePos.X, math.max(safePos.Y, groundY), safePos.Z)

	root.CFrame = CFrame.lookAt(safePos, safePos + dir, Vector3.yAxis)
	root.AssemblyLinearVelocity = linearVel
	root.AssemblyAngularVelocity = Vector3.zero
end

-- ── 스플라인(Catmull-Rom) 보간 헬퍼 ──────────────────────────

local function evalCatmullRom(
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	t: number
): Vector3
	local t2 = t * t
	local t3 = t2 * t
	return 0.5
		* (
			(2 * p1)
			+ (-p0 + p2) * t
			+ (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
			+ (-p0 + 3 * p1 - 3 * p2 + p3) * t3
		)
end

local function sampleSlidePath(slide: SlideData, dist: number): (Vector3, Vector3)
	local wps = slide.waypoints
	local cum = slide.cumDist
	local n = #wps
	if n == 0 then
		return slide.exitPos, slide.exitForward
	end
	if n == 1 then
		return wps[1], slide.exitForward
	end
	local clampedDist = math.clamp(dist, 0, slide.totalLength)
	local seg = 1
	for i = 1, n - 1 do
		if clampedDist <= cum[i + 1] or i == n - 1 then
			seg = i
			break
		end
	end
	local segLen = math.max(cum[seg + 1] - cum[seg], 1e-4)
	local t = math.clamp((clampedDist - cum[seg]) / segLen, 0, 1)

	local p0 = wps[math.max(1, seg - 1)]
	local p1 = wps[seg]
	local p2 = wps[math.min(n, seg + 1)]
	local p3 = wps[math.min(n, seg + 2)]

	local pos = evalCatmullRom(p0, p1, p2, p3, t)
	local dtSample = 0.03
	local posAhead: Vector3
	if t + dtSample <= 1 then
		posAhead = evalCatmullRom(p0, p1, p2, p3, t + dtSample)
	else
		posAhead = evalCatmullRom(p0, p1, p2, p3, math.max(0, t - dtSample))
		posAhead = pos + (pos - posAhead)
	end
	local delta = posAhead - pos
	local tangent = if delta.Magnitude > 1e-4 then delta.Unit else slide.exitForward
	return pos, tangent
end

-- ── 탑승 해제 (기구별) ───────────────────────────────────────

local function disconnectOccupant(occ: SeatedOccupant)
	if occ.diedConn then
		occ.diedConn:Disconnect()
		occ.diedConn = nil
	end
	if occ.ancestryConn then
		occ.ancestryConn:Disconnect()
		occ.ancestryConn = nil
	end
end

local function finishSlideRider(
	rec: EquipRecord,
	rider: SlideRider,
	landedCleanly: boolean,
	skipExitTeleport: boolean?
)
	local slide = rec.slide
	if not slide or slide.riders[rider.character] == nil then
		return
	end
	slide.riders[rider.character] = nil
	slide.riderCount = math.max(0, slide.riderCount - 1)
	if activeRides[rider.character] and activeRides[rider.character].equipId == rec.equipId then
		activeRides[rider.character] = nil
	end
	if rider.diedConn then
		rider.diedConn:Disconnect()
		rider.diedConn = nil
	end
	if rider.ancestryConn then
		rider.ancestryConn:Disconnect()
		rider.ancestryConn = nil
	end
	PlaygroundPose.clear(rider.character)
	if slide.riderCount == 0 then
		setEquipState(rec, "idle")
	end

	if skipExitTeleport then
		if rider.humanoid.Parent then
			clearAnySeatWeld(rider.humanoid)
			rider.humanoid.AutoRotate = true
		end
		if rider.root.Parent then
			rider.root.Anchored = false
		end
	else
		local fwd = if slide.exitForward.Magnitude > 1e-3
			then slide.exitForward
			else Vector3.new(0, 0, 1)
		placeSafeExit(
			rec.playgroundId,
			rider.character,
			rider.humanoid,
			rider.root,
			slide.exitPos,
			fwd,
			if landedCleanly then fwd * 6 else Vector3.zero
		)
	end

	notifyClient(rider.player, "playgroundState", {
		active = false,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
	if landedCleanly then
		broadcastNearbyEvent(slide.exitPos, 45, {
			event = "slideLanded",
			equipId = rec.equipId,
			equipKind = rec.equipKind,
			position = { slide.exitPos.X, slide.exitPos.Y, slide.exitPos.Z },
		})
	end
end

local function dismountSwingOccupant(
	rec: EquipRecord,
	occ: SeatedOccupant,
	applyExitMomentum: boolean,
	skipExitTeleport: boolean?
)
	local swing = rec.swing
	if not swing or swing.occupants[occ.character] == nil then
		return
	end
	swing.occupants[occ.character] = nil
	swing.occupantCount = math.max(0, swing.occupantCount - 1)
	if activeRides[occ.character] and activeRides[occ.character].equipId == rec.equipId then
		activeRides[occ.character] = nil
	end
	disconnectOccupant(occ)
	PlaygroundPose.clear(occ.character)
	setSeatCooldown(occ.character, occ.seat)
	destroySeatWeld(occ.seat)

	if skipExitTeleport then
		if occ.humanoid.Parent then
			clearAnySeatWeld(occ.humanoid)
			occ.humanoid.AutoRotate = true
		end
		if occ.root.Parent then
			occ.root.Anchored = false
		end
	else
		local rVec = occ.seat.Position - swing.pivotPos
		local tangentVel = swing.axis:Cross(rVec) * swing.omega
		local horizVel = Vector3.new(tangentVel.X, 0, tangentVel.Z)
		local maxExit = math.min(LIMITS.SWING_MAX_EXIT_SPEED_STUDS, 28)
		if horizVel.Magnitude > maxExit then
			horizVel = horizVel.Unit * maxExit
		end
		local stepDir = if horizVel.Magnitude > 1.0
			then horizVel.Unit
			else Vector3.new(occ.seat.CFrame.LookVector.X, 0, occ.seat.CFrame.LookVector.Z)
		if stepDir.Magnitude < 1e-3 then
			stepDir = Vector3.new(0, 0, 1)
		else
			stepDir = stepDir.Unit
		end

		local exitVel = if applyExitMomentum
			then Vector3.new(
				horizVel.X,
				math.clamp(math.max(tangentVel.Y, 0) + 8, 2, 16),
				horizVel.Z
			)
			else Vector3.zero
		placeSafeExit(
			rec.playgroundId,
			occ.character,
			occ.humanoid,
			occ.root,
			occ.seat.Position + stepDir * 3.0 + Vector3.new(0, 1.4, 0),
			stepDir,
			exitVel
		)
	end

	notifyClient(occ.player, "playgroundState", {
		active = false,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
	notifyClient(occ.player, "playgroundEvent", {
		event = "swingDismount",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { occ.seat.Position.X, occ.seat.Position.Y, occ.seat.Position.Z },
	})
end

local function dismountSeesawOccupant(
	rec: EquipRecord,
	occ: SeatedOccupant,
	skipExitTeleport: boolean?
)
	local seesaw = rec.seesaw
	if not seesaw or seesaw.occupants[occ.character] == nil then
		return
	end
	seesaw.occupants[occ.character] = nil
	seesaw.occupantCount = math.max(0, seesaw.occupantCount - 1)
	if activeRides[occ.character] and activeRides[occ.character].equipId == rec.equipId then
		activeRides[occ.character] = nil
	end
	disconnectOccupant(occ)
	PlaygroundPose.clear(occ.character)
	setSeatCooldown(occ.character, occ.seat)
	destroySeatWeld(occ.seat)

	if skipExitTeleport then
		if occ.humanoid.Parent then
			clearAnySeatWeld(occ.humanoid)
			occ.humanoid.AutoRotate = true
		end
		if occ.root.Parent then
			occ.root.Anchored = false
		end
	else
		local sideOut = Vector3.new(seesaw.axis.X, 0, seesaw.axis.Z)
		if sideOut.Magnitude < 1e-3 then
			sideOut = Vector3.new(1, 0, 0)
		else
			sideOut = sideOut.Unit
		end
		placeSafeExit(
			rec.playgroundId,
			occ.character,
			occ.humanoid,
			occ.root,
			occ.seat.Position + sideOut * 2.4 + Vector3.new(0, 1.0, 0),
			sideOut,
			Vector3.zero
		)
	end

	notifyClient(occ.player, "playgroundState", {
		active = false,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
end

local function dismountMerryOccupant(
	rec: EquipRecord,
	occ: SeatedOccupant,
	applyExitMomentum: boolean,
	skipExitTeleport: boolean?
)
	local merry = rec.merry
	if not merry or merry.occupants[occ.character] == nil then
		return
	end
	merry.occupants[occ.character] = nil
	merry.occupantCount = math.max(0, merry.occupantCount - 1)
	if activeRides[occ.character] and activeRides[occ.character].equipId == rec.equipId then
		activeRides[occ.character] = nil
	end
	disconnectOccupant(occ)
	PlaygroundPose.clear(occ.character)
	setSeatCooldown(occ.character, occ.seat)
	destroySeatWeld(occ.seat)

	if skipExitTeleport then
		if occ.humanoid.Parent then
			clearAnySeatWeld(occ.humanoid)
			occ.humanoid.AutoRotate = true
		end
		if occ.root.Parent then
			occ.root.Anchored = false
		end
	else
		local radial = Vector3.new(
			occ.seat.Position.X - merry.pivotPos.X,
			0,
			occ.seat.Position.Z - merry.pivotPos.Z
		)
		local outDir = if radial.Magnitude > 1e-3 then radial.Unit else Vector3.new(0, 0, 1)
		local tangent = Vector3.new(0, 1, 0):Cross(radial) * merry.omega
		local horizVel = Vector3.new(tangent.X, 0, tangent.Z)
		if horizVel.Magnitude > 16 then
			horizVel = horizVel.Unit * 16
		end
		local exitVel = if applyExitMomentum
			then Vector3.new(horizVel.X, 4, horizVel.Z)
			else Vector3.zero
		placeSafeExit(
			rec.playgroundId,
			occ.character,
			occ.humanoid,
			occ.root,
			occ.seat.Position + outDir * 2.6 + Vector3.new(0, 1.0, 0),
			outDir,
			exitVel
		)
	end

	notifyClient(occ.player, "playgroundState", {
		active = false,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
end

local function dismountZipRider(rec: EquipRecord, reachedEnd: boolean, skipExitTeleport: boolean?)
	local zip = rec.zipline
	if not zip or not zip.rider then
		return
	end
	local occ = zip.rider
	zip.rider = nil
	if activeRides[occ.character] and activeRides[occ.character].equipId == rec.equipId then
		activeRides[occ.character] = nil
	end
	disconnectOccupant(occ)
	PlaygroundPose.clear(occ.character)
	setSeatCooldown(occ.character, occ.seat)
	destroySeatWeld(occ.seat)

	local _, epdmY = getParkSurfaceHeights(rec.playgroundId)
	local dropPos = if reachedEnd
		then zip.exitPos
		else Vector3.new(occ.seat.Position.X, epdmY * SPM, occ.seat.Position.Z)
	if skipExitTeleport then
		if occ.humanoid.Parent then
			clearAnySeatWeld(occ.humanoid)
			occ.humanoid.AutoRotate = true
		end
		if occ.root.Parent then
			occ.root.Anchored = false
		end
	else
		placeSafeExit(
			rec.playgroundId,
			occ.character,
			occ.humanoid,
			occ.root,
			dropPos,
			zip.travelDir,
			if reachedEnd then zip.travelDir * 5 else Vector3.zero
		)
	end

	-- 도르래 자동 출발점 복귀 전환
	setEquipState(rec, "returning")

	notifyClient(occ.player, "playgroundState", {
		active = false,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
	broadcastNearbyEvent(dropPos, 45, {
		event = "zipLanded",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { dropPos.X, dropPos.Y, dropPos.Z },
	})
end

local function dismountSpringOccupant(
	rec: EquipRecord,
	occ: SeatedOccupant,
	skipExitTeleport: boolean?
)
	local spring = rec.spring
	if not spring or spring.occupants[occ.character] == nil then
		return
	end
	spring.occupants[occ.character] = nil
	spring.occupantCount = math.max(0, spring.occupantCount - 1)
	if activeRides[occ.character] and activeRides[occ.character].equipId == rec.equipId then
		activeRides[occ.character] = nil
	end
	disconnectOccupant(occ)
	PlaygroundPose.clear(occ.character)
	setSeatCooldown(occ.character, occ.seat)
	destroySeatWeld(occ.seat)

	if skipExitTeleport then
		if occ.humanoid.Parent then
			clearAnySeatWeld(occ.humanoid)
			occ.humanoid.AutoRotate = true
		end
		if occ.root.Parent then
			occ.root.Anchored = false
		end
	else
		local sideOut = Vector3.new(spring.axis.X, 0, spring.axis.Z)
		if sideOut.Magnitude < 1e-3 then
			sideOut = Vector3.new(1, 0, 0)
		else
			sideOut = sideOut.Unit
		end
		placeSafeExit(
			rec.playgroundId,
			occ.character,
			occ.humanoid,
			occ.root,
			occ.seat.Position + sideOut * 2.2 + Vector3.new(0, 1.0, 0),
			sideOut,
			Vector3.zero
		)
	end

	notifyClient(occ.player, "playgroundState", {
		active = false,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
end

local function releaseCharacter(
	character: Model,
	applyExitMomentum: boolean,
	skipExitTeleport: boolean?
)
	local ref = activeRides[character]
	if not ref then
		return
	end
	local rec = equips[ref.equipId]
	if not rec then
		activeRides[character] = nil
		PlaygroundPose.clear(character)
		return
	end
	if rec.slide and rec.slide.riders[character] then
		finishSlideRider(rec, rec.slide.riders[character], false, skipExitTeleport)
	elseif rec.swing and rec.swing.occupants[character] then
		dismountSwingOccupant(
			rec,
			rec.swing.occupants[character],
			applyExitMomentum,
			skipExitTeleport
		)
	elseif rec.seesaw and rec.seesaw.occupants[character] then
		dismountSeesawOccupant(rec, rec.seesaw.occupants[character], skipExitTeleport)
	elseif rec.merry and rec.merry.occupants[character] then
		dismountMerryOccupant(
			rec,
			rec.merry.occupants[character],
			applyExitMomentum,
			skipExitTeleport
		)
	elseif rec.zipline and rec.zipline.rider and rec.zipline.rider.character == character then
		dismountZipRider(rec, false, skipExitTeleport)
	elseif rec.spring and rec.spring.occupants[character] then
		dismountSpringOccupant(rec, rec.spring.occupants[character], skipExitTeleport)
	else
		activeRides[character] = nil
		PlaygroundPose.clear(character)
	end
end

local function ensureEquipmentAligned(rec: EquipRecord)
	if rec.state ~= "idle" then
		return
	end
	if rec.swing then
		pivotModelGuarded(rec.model, rec.swing.restPivot, rec.swing.restParts)
	elseif rec.seesaw then
		pivotModelGuarded(rec.seesaw.pivotModel, rec.seesaw.restPivot, rec.seesaw.restParts)
	elseif rec.merry then
		pivotModelGuarded(rec.merry.spinModel, rec.merry.restPivot, rec.merry.restParts)
	elseif rec.zipline then
		pivotModelGuarded(rec.zipline.trolley, rec.zipline.trolleyRestPivot, rec.zipline.restParts)
	elseif rec.spring then
		pivotModelGuarded(rec.spring.pivotModel, rec.spring.restPivot, rec.spring.restParts)
	end
end

-- ── 탑승 시작 (기구별) ───────────────────────────────────────

local function startSlideForCharacter(
	rec: EquipRecord,
	character: Model,
	player: Player?,
	skipDistanceCheck: boolean
): (boolean, string)
	local slide = rec.slide
	if not slide or #slide.waypoints < 2 then
		return false, "invalid_waypoints"
	end
	local humanoid, root = getCharacterParts(character)
	if not humanoid or not root then
		return false, "invalid_character"
	end
	if activeRides[character] ~= nil and activeRides[character].equipId == rec.equipId then
		return false, "already_riding"
	end
	if not skipDistanceCheck then
		if
			(root.Position - rec.trigger.Position).Magnitude > LIMITS.MAX_INTERACT_DISTANCE_STUDS
		then
			return false, "too_far"
		end
	end

	local now = os.clock()
	if now - slide.lastLaunchAt < SLIDE_LAUNCH_SPACING_SEC then
		return false, "spacing_cooldown"
	end
	if not checkCooldown(character, rec.equipId, LIMITS.SLIDE_COOLDOWN_SEC) then
		return false, "player_cooldown"
	end
	if activeRides[character] ~= nil then
		releaseCharacter(character, false, true)
	end
	slide.lastLaunchAt = now

	clearAnySeatWeld(humanoid)

	local startPos, startTangent = sampleSlidePath(slide, 0)
	local lookCF = CFrame.lookAt(
		startPos + Vector3.new(0, SLIDE_SURFACE_OFFSET_STUDS, 0),
		startPos + Vector3.new(0, SLIDE_SURFACE_OFFSET_STUDS, 0) + startTangent,
		Vector3.yAxis
	) * CFrame.Angles(math.rad(14), 0, 0)

	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	humanoid.AutoRotate = false
	humanoid.Sit = true
	root.CFrame = lookCF
	PlaygroundPose.apply(character, "slide")

	local rider: SlideRider = {
		character = character,
		player = player,
		humanoid = humanoid,
		root = root,
		equipId = rec.equipId,
		dist = 0,
		speed = math.max(2.4 * SPM, slide.speedMps * SPM * 0.45),
		startedAt = now,
		diedConn = nil,
		ancestryConn = nil,
	}

	rider.diedConn = humanoid.Died:Connect(function()
		finishSlideRider(rec, rider, false)
	end)
	rider.ancestryConn = character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			finishSlideRider(rec, rider, false)
			actionCooldowns[character] = nil
			seatCooldowns[character] = nil
		end
	end)

	slide.riders[character] = rider
	slide.riderCount += 1
	activeRides[character] = {
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		kindGroup = "slide",
	}
	setEquipState(rec, "active")

	notifyClient(player, "playgroundState", {
		active = true,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
	})
	notifyClient(player, "playgroundEvent", {
		event = "slideStart",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { startPos.X, startPos.Y, startPos.Z },
	})
	return true, "ok"
end

local function mountSeatedEquipment(
	rec: EquipRecord,
	kindGroup: RideKindGroup,
	poseName: PlaygroundPose.PoseName,
	seats: { Seat },
	seatCapacity: number,
	occupants: { [Model]: SeatedOccupant },
	currentCount: number,
	character: Model,
	player: Player?,
	preferredSeat: Seat?,
	preferredIndex: number?,
	skipDistanceCheck: boolean,
	onCountInc: () -> (),
	onRelease: (SeatedOccupant) -> ()
): (SeatedOccupant?, string)
	if #seats == 0 then
		return nil, "no_seats"
	end
	local humanoid, root = getCharacterParts(character)
	if not humanoid or not root then
		return nil, "invalid_character"
	end
	if activeRides[character] ~= nil and activeRides[character].equipId == rec.equipId then
		return occupants[character], "already_on"
	end
	if currentCount >= seatCapacity then
		return nil, "seat_full"
	end
	ensureEquipmentAligned(rec)
	if not skipDistanceCheck then
		local distTrigger = (root.Position - rec.trigger.Position).Magnitude
		local distSeat = if preferredSeat
			then (root.Position - preferredSeat.Position).Magnitude
			else math.huge
		if math.min(distTrigger, distSeat) > LIMITS.MAX_INTERACT_DISTANCE_STUDS then
			return nil, "too_far"
		end
	end
	if activeRides[character] ~= nil then
		releaseCharacter(character, false, true)
	end

	local isPassiveTouch = preferredSeat ~= nil and skipDistanceCheck
	local seat, seatIdx = findAvailableSeat(
		seats,
		occupants,
		character,
		preferredSeat,
		preferredIndex,
		isPassiveTouch
	)
	if not seat or not seatIdx then
		return nil, "seat_unavailable"
	end

	local occ: SeatedOccupant = {
		character = character,
		player = player,
		humanoid = humanoid,
		root = root,
		seat = seat,
		seatIndex = seatIdx,
		pumpAxis = 0,
		resonantPump = false,
		lastInputAt = os.clock(),
		diedConn = nil,
		ancestryConn = nil,
	}

	-- 동기 Seat.Occupant 재진입(이중 등록·카운트 누수)을 막기 위해 seat:Sit 호출 전에 등록한다
	occupants[character] = occ
	activeRides[character] = {
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		kindGroup = kindGroup,
	}
	clearSeatCooldown(character, seat)
	onCountInc()
	setEquipState(rec, "active")

	occ.diedConn = humanoid.Died:Connect(function()
		onRelease(occ)
	end)
	occ.ancestryConn = character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			onRelease(occ)
			actionCooldowns[character] = nil
			seatCooldowns[character] = nil
		end
	end)

	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	seat.Disabled = false
	if humanoid.SeatPart ~= seat then
		clearAnySeatWeld(humanoid)
		destroySeatWeld(seat)
		seat:Sit(humanoid)
		if seat.Occupant ~= humanoid then
			-- 프롬프트 원거리 발동 직후 착석 실패 시 좌석 바로 위로 정렬해 1회 재시도
			root.CFrame = seat.CFrame * CFrame.new(0, 1.0, 0)
			seat:Sit(humanoid)
		end
	end
	if seat.Occupant ~= humanoid then
		onRelease(occ)
		return nil, "sit_failed"
	end
	PlaygroundPose.apply(character, poseName)

	notifyClient(player, "playgroundState", {
		active = true,
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		label = rec.label,
		seatIndex = seatIdx,
		seatCapacity = seatCapacity,
	})
	return occ, "ok"
end

local function startSwingForCharacter(
	rec: EquipRecord,
	character: Model,
	player: Player?,
	preferredSeat: Seat?,
	preferredIndex: number?,
	skipDistanceCheck: boolean
): (boolean, string)
	local swing = rec.swing
	if not swing then
		return false, "not_swing"
	end
	local occ, msg = mountSeatedEquipment(
		rec,
		"swing",
		"grip",
		swing.seats,
		swing.seatCapacity,
		swing.occupants,
		swing.occupantCount,
		character,
		player,
		preferredSeat,
		preferredIndex,
		skipDistanceCheck,
		function()
			swing.occupantCount += 1
		end,
		function(o)
			dismountSwingOccupant(rec, o, false)
		end
	)
	if not occ then
		return false, msg
	end
	if msg == "ok" then
		if math.abs(swing.omega) < 0.4 then
			swing.omega = 0.95
		end
		notifyClient(player, "playgroundEvent", {
			event = "swingMount",
			equipId = rec.equipId,
			equipKind = rec.equipKind,
		})
	end
	return true, msg
end

local function startSeesawForCharacter(
	rec: EquipRecord,
	character: Model,
	player: Player?,
	preferredSeat: Seat?,
	preferredIndex: number?,
	skipDistanceCheck: boolean
): (boolean, string)
	local seesaw = rec.seesaw
	if not seesaw then
		return false, "not_seesaw"
	end
	local occ, msg = mountSeatedEquipment(
		rec,
		"seesaw",
		"seesaw",
		seesaw.seats,
		#seesaw.seats,
		seesaw.occupants,
		seesaw.occupantCount,
		character,
		player,
		preferredSeat,
		preferredIndex,
		skipDistanceCheck,
		function()
			seesaw.occupantCount += 1
		end,
		function(o)
			dismountSeesawOccupant(rec, o)
		end
	)
	if not occ then
		return false, msg
	end
	return true, msg
end

local function startMerryForCharacter(
	rec: EquipRecord,
	character: Model,
	player: Player?,
	preferredSeat: Seat?,
	preferredIndex: number?,
	skipDistanceCheck: boolean
): (boolean, string)
	local merry = rec.merry
	if not merry then
		return false, "not_merry"
	end
	local occ, msg = mountSeatedEquipment(
		rec,
		"merry",
		"merry",
		merry.seats,
		#merry.seats,
		merry.occupants,
		merry.occupantCount,
		character,
		player,
		preferredSeat,
		preferredIndex,
		skipDistanceCheck,
		function()
			merry.occupantCount += 1
		end,
		function(o)
			dismountMerryOccupant(rec, o, false)
		end
	)
	if not occ then
		return false, msg
	end
	if msg == "ok" and math.abs(merry.omega) < 0.6 then
		merry.omega = 1.15
	end
	return true, msg
end

local function pushMerryForCharacter(
	rec: EquipRecord,
	character: Model,
	skipDistanceCheck: boolean
): (boolean, string)
	local merry = rec.merry
	if not merry then
		return false, "not_merry"
	end
	local _, root = getCharacterParts(character)
	if not root then
		return false, "invalid_character"
	end
	if merry.occupants[character] ~= nil then
		return false, "seated_cannot_push_outside"
	end
	local pushPart = merry.pushTrigger or rec.trigger
	if not skipDistanceCheck then
		if (root.Position - pushPart.Position).Magnitude > LIMITS.MAX_INTERACT_DISTANCE_STUDS then
			return false, "too_far"
		end
	end
	if not checkCooldown(character, rec.equipId .. "_push", 0.35) then
		return false, "cooldown"
	end
	if activeRides[character] ~= nil and activeRides[character].equipId ~= rec.equipId then
		releaseCharacter(character, false, true)
	end
	merry.omega =
		math.clamp(merry.omega + MERRY_PUSH_IMPULSE, -merry.maxSpinRadS, merry.maxSpinRadS)
	setEquipState(rec, "active")
	broadcastNearbyEvent(merry.pivotPos, 45, {
		event = "merryPush",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { merry.pivotPos.X, merry.pivotPos.Y, merry.pivotPos.Z },
	})
	return true, "ok"
end

local function startZipLineForCharacter(
	rec: EquipRecord,
	character: Model,
	player: Player?,
	preferredSeat: Seat?,
	skipDistanceCheck: boolean
): (boolean, string)
	local zip = rec.zipline
	if not zip then
		return false, "not_zipline"
	end
	if rec.state ~= "idle" or zip.rider ~= nil then
		return false, "zipline_busy"
	end
	if not checkCooldown(character, rec.equipId, LIMITS.ZIP_COOLDOWN_SEC) then
		return false, "cooldown"
	end
	local tempOccs: { [Model]: SeatedOccupant } = {}
	local occ, msg = mountSeatedEquipment(
		rec,
		"zipline",
		"zip",
		zip.seats,
		1,
		tempOccs,
		0,
		character,
		player,
		preferredSeat,
		1,
		skipDistanceCheck,
		function()
			zip.rider = tempOccs[character]
		end,
		function()
			dismountZipRider(rec, false)
		end
	)
	if not occ then
		return false, msg
	end
	zip.rider = occ
	zip.progress = 0
	zip.speed = 6.0
	zip.startedAt = os.clock()
	notifyClient(player, "playgroundEvent", {
		event = "zipStart",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { zip.startPos.X, zip.startPos.Y, zip.startPos.Z },
	})
	return true, "ok"
end

local function startSpringForCharacter(
	rec: EquipRecord,
	character: Model,
	player: Player?,
	preferredSeat: Seat?,
	skipDistanceCheck: boolean
): (boolean, string)
	local spring = rec.spring
	if not spring then
		return false, "not_spring"
	end
	local occ, msg = mountSeatedEquipment(
		rec,
		"spring",
		"spring",
		spring.seats,
		#spring.seats,
		spring.occupants,
		spring.occupantCount,
		character,
		player,
		preferredSeat,
		1,
		skipDistanceCheck,
		function()
			spring.occupantCount += 1
		end,
		function(o)
			dismountSpringOccupant(rec, o)
		end
	)
	if not occ then
		return false, msg
	end
	if msg == "ok" then
		-- 착석 즉시 경쾌한 앞뒤·좌우 스프링 탄성 반동
		spring.pitchVel = math.clamp(spring.pitchVel + 4.8, -6, 6)
		spring.rollVel = math.clamp(spring.rollVel + 1.5, -4, 4)
	end
	return true, msg
end

local function triggerTrampolineBounce(
	rec: EquipRecord,
	character: Model,
	skipDistanceCheck: boolean
): (boolean, string)
	local tramp = rec.trampoline
	if not tramp then
		return false, "not_trampoline"
	end
	local humanoid, root = getCharacterParts(character)
	if not humanoid or not root then
		return false, "invalid_character"
	end
	if not skipDistanceCheck then
		local horiz = Vector3.new(
			root.Position.X - tramp.bouncePad.Position.X,
			0,
			root.Position.Z - tramp.bouncePad.Position.Z
		).Magnitude
		if horiz > 12 then
			return false, "too_far"
		end
	end
	if not checkCooldown(character, rec.equipId, TRAMPOLINE_COOLDOWN_SEC) then
		return false, "cooldown"
	end
	if activeRides[character] ~= nil then
		releaseCharacter(character, false, true)
	end

	local g = math.max(workspace.Gravity, 120)
	local apexStuds = tramp.apexM * SPM
	local vY = math.min(math.sqrt(2 * g * apexStuds), TRAMPOLINE_MAX_VY_STUDS)
	local curVel = root.AssemblyLinearVelocity
	local horizVel = Vector3.new(curVel.X, 0, curVel.Z)
	if horizVel.Magnitude > TRAMPOLINE_MAX_HORIZ_STUDS then
		horizVel = horizVel.Unit * TRAMPOLINE_MAX_HORIZ_STUDS
	end

	clearAnySeatWeld(humanoid)
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.new(horizVel.X, vY, horizVel.Z)

	-- 매트 시각 반동(눌림→복원) + 클라이언트 소유 플레이어 HRP 수직 도약 동기화
	tramp.recoilTimer = TRAMPOLINE_RECOIL_SEC
	setEquipState(rec, "active")

	local padPos = tramp.restPos + Vector3.new(0, tramp.bouncePad.Size.Y * 0.5, 0)
	local player = Players:GetPlayerFromCharacter(character)
	if player then
		notifyClient(player, "playgroundEvent", {
			event = "trampolineBounce",
			equipId = rec.equipId,
			equipKind = rec.equipKind,
			position = { padPos.X, padPos.Y, padPos.Z },
			bounceVy = vY,
			maxHoriz = TRAMPOLINE_MAX_HORIZ_STUDS,
			forRider = true,
		})
	end
	broadcastNearbyEvent(padPos, 45, {
		event = "trampolineBounce",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { padPos.X, padPos.Y, padPos.Z },
	}, player)
	return true, "ok"
end

local function triggerSandScoop(
	rec: EquipRecord,
	character: Model,
	skipDistanceCheck: boolean
): (boolean, string)
	local sand = rec.sandpit
	if not sand then
		return false, "not_sandpit"
	end
	local _, root = getCharacterParts(character)
	if not root then
		return false, "invalid_character"
	end
	if not skipDistanceCheck then
		if
			(root.Position - rec.trigger.Position).Magnitude > LIMITS.MAX_INTERACT_DISTANCE_STUDS
		then
			return false, "too_far"
		end
	end
	if not checkCooldown(character, rec.equipId, LIMITS.SAND_COOLDOWN_SEC) then
		return false, "cooldown"
	end

	local _, epdmY = getParkSurfaceHeights(rec.playgroundId)
	local fxPos = Vector3.new(root.Position.X, epdmY * SPM + 0.5, root.Position.Z)
	broadcastNearbyEvent(fxPos, 45, {
		event = "sandScoop",
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		position = { fxPos.X, fxPos.Y, fxPos.Z },
	})
	return true, "ok"
end

-- ── 시뮬레이션 스텝 (Heartbeat / 결정적 테스트 공용) ─────────

local function stepSlide(rec: EquipRecord, dt: number)
	local slide = rec.slide
	if not slide or slide.riderCount == 0 then
		return
	end
	local now = os.clock()
	local toFinish: { { rider: SlideRider, clean: boolean } } = {}

	for character, rider in slide.riders do
		if
			not character.Parent
			or not rider.root.Parent
			or not rider.humanoid.Parent
			or rider.humanoid.Health <= 0
		then
			table.insert(toFinish, { rider = rider, clean = false })
			continue
		end

		if now - rider.startedAt > SLIDE_MAX_DURATION_SEC then
			table.insert(toFinish, { rider = rider, clean = true })
			continue
		end

		local _, tangent = sampleSlidePath(slide, rider.dist)
		local sinSlope = math.clamp(-tangent.Y, 0, 1)
		local progress = if slide.totalLength > 1e-4 then rider.dist / slide.totalLength else 1

		local minSpeed = 2.2 * SPM
		local maxSpeed = math.max(slide.speedMps * SPM * 1.25, minSpeed + 2)
		local accel = GRAVITY_STUDS * (sinSlope * 0.72 + 0.14) - 0.16 * rider.speed
		if progress > 0.85 then
			accel -= 18.0
		end
		rider.speed = math.clamp(rider.speed + accel * dt, minSpeed, maxSpeed)
		rider.dist += rider.speed * dt

		if rider.dist >= slide.totalLength then
			table.insert(toFinish, { rider = rider, clean = true })
		else
			local nextPos, nextTangent = sampleSlidePath(slide, rider.dist)
			local safePos = clampWorldStudsToParcel(rec.playgroundId, nextPos, 0.25)
			local ridePos =
				Vector3.new(safePos.X, nextPos.Y + SLIDE_SURFACE_OFFSET_STUDS, safePos.Z)
			local lookCF = CFrame.lookAt(ridePos, ridePos + nextTangent, Vector3.yAxis)
				* CFrame.Angles(math.rad(14), 0, 0)
			rider.root.CFrame = lookCF
			rider.humanoid.Sit = true
		end
	end

	for _, item in toFinish do
		finishSlideRider(rec, item.rider, item.clean)
	end
end

local function stepSwing(rec: EquipRecord, dt: number)
	local swing = rec.swing
	if not swing or (rec.state == "idle" and swing.occupantCount == 0) then
		return
	end

	local now = os.clock()
	local totalAxis = 0
	local resonantCount = 0
	local staleList: { SeatedOccupant } = {}

	for character, occ in swing.occupants do
		if
			not character.Parent
			or not occ.root.Parent
			or not occ.humanoid.Parent
			or occ.humanoid.Health <= 0
		then
			table.insert(staleList, occ)
			continue
		end
		if now - occ.lastInputAt > 2.5 then
			occ.pumpAxis = 0
			occ.resonantPump = false
		end
		if occ.resonantPump then
			resonantCount += 1
		else
			totalAxis += occ.pumpAxis
		end
	end
	for _, stale in staleList do
		dismountSwingOccupant(rec, stale, false)
	end

	local effAxis = 0
	if resonantCount > 0 then
		if swing.omega >= 0 or (math.abs(swing.omega) < 0.08 and math.abs(swing.angle) < 0.08) then
			effAxis = 1
		else
			effAxis = -1
		end
	elseif swing.occupantCount > 0 then
		effAxis = math.clamp(totalAxis / math.max(1, swing.occupantCount), -1, 1)
	end

	local gOverL = GRAVITY_STUDS / math.max(swing.ropeLengthStuds, 2.0)
	local damping = if swing.occupantCount > 0 then SWING_DAMPING_OCCUPIED else SWING_DAMPING_IDLE

	local pumpAlpha = 0
	if math.abs(effAxis) > 0.05 then
		local multiBoost = 1 + 0.12 * math.max(0, swing.occupantCount - 1)
		if math.abs(swing.omega) < 0.25 or effAxis * swing.omega >= 0 then
			pumpAlpha = effAxis * SWING_PUMP_ACCEL * multiBoost
		else
			pumpAlpha = effAxis * SWING_COUNTER_ACCEL * multiBoost
		end
	end

	local alpha = -gOverL * math.sin(swing.angle) - damping * swing.omega + pumpAlpha
	swing.omega = math.clamp(swing.omega + alpha * dt, -SWING_MAX_OMEGA, SWING_MAX_OMEGA)
	swing.angle += swing.omega * dt

	if swing.angle > swing.maxAngleRad then
		swing.angle = swing.maxAngleRad
		if swing.omega > 0 then
			swing.omega = 0
		end
	elseif swing.angle < -swing.maxAngleRad then
		swing.angle = -swing.maxAngleRad
		if swing.omega < 0 then
			swing.omega = 0
		end
	end

	if
		swing.occupantCount == 0
		and math.abs(swing.angle) < SWING_IDLE_ANGLE_EPS
		and math.abs(swing.omega) < SWING_IDLE_OMEGA_EPS
	then
		swing.angle = 0
		swing.omega = 0
		pivotModelGuarded(rec.model, swing.restPivot, swing.restParts)
		setEquipState(rec, "idle")
		return
	end

	if rec.model.Parent then
		local rotCF = CFrame.fromAxisAngle(swing.axis, swing.angle)
		local pivoted = CFrame.new(swing.pivotPos)
			* rotCF
			* CFrame.new(-swing.pivotPos)
			* swing.restPivot
		pivotModelGuarded(rec.model, pivoted, swing.restParts)
	end
end

local function stepSeesaw(rec: EquipRecord, dt: number)
	local seesaw = rec.seesaw
	if not seesaw or (rec.state == "idle" and seesaw.occupantCount == 0) then
		return
	end

	local now = os.clock()
	local weightTorque = 0
	local pumpTorque = 0
	local staleList: { SeatedOccupant } = {}

	for character, occ in seesaw.occupants do
		if
			not character.Parent
			or not occ.root.Parent
			or not occ.humanoid.Parent
			or occ.humanoid.Health <= 0
		then
			table.insert(staleList, occ)
			continue
		end
		if now - occ.lastInputAt > 2.5 then
			occ.pumpAxis = 0
			occ.resonantPump = false
		end
		-- Seat_1 = -1측, Seat_2 = +1측
		local sideSign = if occ.seatIndex == 1 then -1 else 1
		weightTorque += sideSign * SEESAW_SOLO_WEIGHT_ACCEL

		local effInput = occ.pumpAxis
		if occ.resonantPump then
			effInput = if seesaw.omega >= 0 then 1 else -1
		end
		if math.abs(effInput) > 0.05 then
			pumpTorque += effInput * sideSign * SEESAW_PUMP_ACCEL
		end
	end
	for _, stale in staleList do
		dismountSeesawOccupant(rec, stale)
	end

	-- 2인 탑승 시 양측 무게 상쇄(weightTorque≈0) → 펌프 입력으로 경쾌하게 시소 운동
	local damping = if seesaw.occupantCount > 0
		then SEESAW_DAMPING_OCCUPIED
		else SEESAW_DAMPING_IDLE
	local alpha = -SEESAW_SPRING_K * seesaw.angle
		- damping * seesaw.omega
		+ weightTorque
		+ pumpTorque
	seesaw.omega = math.clamp(seesaw.omega + alpha * dt, -SEESAW_MAX_OMEGA, SEESAW_MAX_OMEGA)
	seesaw.angle += seesaw.omega * dt

	if seesaw.angle > seesaw.maxAngleRad then
		seesaw.angle = seesaw.maxAngleRad
		if seesaw.omega > 0 then
			seesaw.omega = -seesaw.omega * 0.25
		end
	elseif seesaw.angle < -seesaw.maxAngleRad then
		seesaw.angle = -seesaw.maxAngleRad
		if seesaw.omega < 0 then
			seesaw.omega = -seesaw.omega * 0.25
		end
	end

	if
		seesaw.occupantCount == 0
		and math.abs(seesaw.angle) < SWING_IDLE_ANGLE_EPS
		and math.abs(seesaw.omega) < SWING_IDLE_OMEGA_EPS
	then
		seesaw.angle = 0
		seesaw.omega = 0
		pivotModelGuarded(seesaw.pivotModel, seesaw.restPivot, seesaw.restParts)
		setEquipState(rec, "idle")
		return
	end

	if seesaw.pivotModel.Parent then
		local rotCF = CFrame.fromAxisAngle(seesaw.axis, seesaw.angle)
		local pivoted = CFrame.new(seesaw.pivotPos)
			* rotCF
			* CFrame.new(-seesaw.pivotPos)
			* seesaw.restPivot
		pivotModelGuarded(seesaw.pivotModel, pivoted, seesaw.restParts)
	end
end

local function stepMerry(rec: EquipRecord, dt: number)
	local merry = rec.merry
	if not merry or (rec.state == "idle" and merry.occupantCount == 0) then
		return
	end

	local now = os.clock()
	local riderPump = 0
	local staleList: { SeatedOccupant } = {}
	for character, occ in merry.occupants do
		if
			not character.Parent
			or not occ.root.Parent
			or not occ.humanoid.Parent
			or occ.humanoid.Health <= 0
		then
			table.insert(staleList, occ)
			continue
		end
		if now - occ.lastInputAt > 2.5 then
			occ.pumpAxis = 0
			occ.resonantPump = false
		end
		if occ.resonantPump then
			riderPump += 1
		else
			riderPump += occ.pumpAxis
		end
	end
	for _, stale in staleList do
		dismountMerryOccupant(rec, stale, false)
	end

	local damping = if merry.occupantCount > 0 then MERRY_DAMPING_OCCUPIED else MERRY_DAMPING_IDLE
	local pumpAlpha = if merry.occupantCount > 0
		then math.clamp(riderPump / merry.occupantCount, -1, 1) * MERRY_RIDER_PUMP_ACCEL
		else 0
	merry.omega = math.clamp(
		merry.omega + (pumpAlpha - damping * merry.omega) * dt,
		-merry.maxSpinRadS,
		merry.maxSpinRadS
	)
	merry.angle = (merry.angle + merry.omega * dt) % (math.pi * 2)

	if merry.occupantCount == 0 and math.abs(merry.omega) < 0.02 then
		merry.omega = 0
		setEquipState(rec, "idle")
		return
	end

	if merry.spinModel.Parent then
		local rotCF = CFrame.fromAxisAngle(Vector3.yAxis, merry.angle)
		local pivoted = CFrame.new(merry.pivotPos)
			* rotCF
			* CFrame.new(-merry.pivotPos)
			* merry.restPivot
		pivotModelGuarded(merry.spinModel, pivoted, merry.restParts)
	end
end

local function stepZipLine(rec: EquipRecord, dt: number)
	local zip = rec.zipline
	if not zip or rec.state == "idle" then
		return
	end

	if rec.state == "active" then
		local occ = zip.rider
		if
			not occ
			or not occ.character.Parent
			or not occ.root.Parent
			or not occ.humanoid.Parent
			or occ.humanoid.Health <= 0
		then
			dismountZipRider(rec, false)
			return
		end

		if os.clock() - zip.startedAt > ZIP_MAX_DURATION_SEC then
			dismountZipRider(rec, true)
			return
		end

		local accel = ZIP_ACCEL_STUDS
		if zip.progress > 0.84 then
			accel = -26.0
		end
		zip.speed = math.clamp(zip.speed + accel * dt, 5.5, ZIP_MAX_SPEED_STUDS)
		zip.progress += (zip.speed * dt) / math.max(zip.totalLength, 1.0)

		if zip.progress >= 1.0 then
			zip.progress = 1.0
			local endOffset = zip.endPos - zip.startPos
			pivotModelGuarded(zip.trolley, zip.trolleyRestPivot + endOffset, zip.restParts)
			dismountZipRider(rec, true)
		else
			local curOffset = (zip.endPos - zip.startPos) * zip.progress
			pivotModelGuarded(zip.trolley, zip.trolleyRestPivot + curOffset, zip.restParts)
		end
	elseif rec.state == "returning" then
		zip.progress -= (ZIP_RETURN_SPEED_STUDS * dt) / math.max(zip.totalLength, 1.0)
		if zip.progress <= 0 then
			zip.progress = 0
			zip.speed = 0
			pivotModelGuarded(zip.trolley, zip.trolleyRestPivot, zip.restParts)
			setEquipState(rec, "idle")
		else
			local curOffset = (zip.endPos - zip.startPos) * zip.progress
			pivotModelGuarded(zip.trolley, zip.trolleyRestPivot + curOffset, zip.restParts)
		end
	end
end

local function stepTrampoline(rec: EquipRecord, dt: number)
	local tramp = rec.trampoline
	if not tramp or tramp.recoilTimer <= 0 then
		return
	end
	tramp.recoilTimer = math.max(0, tramp.recoilTimer - dt)
	if not tramp.bouncePad.Parent then
		tramp.recoilTimer = 0
		setEquipState(rec, "idle")
		return
	end
	if tramp.recoilTimer <= 0 then
		tramp.bouncePad.Position = tramp.restPos
		setEquipState(rec, "idle")
	else
		local t = 1 - (tramp.recoilTimer / TRAMPOLINE_RECOIL_SEC)
		local dipStuds = math.sin(t * math.pi) * (0.09 * SPM)
		tramp.bouncePad.Position = tramp.restPos - Vector3.new(0, dipStuds, 0)
	end
end

local function stepSpring(rec: EquipRecord, dt: number)
	local spring = rec.spring
	if not spring or (rec.state == "idle" and spring.occupantCount == 0) then
		return
	end

	local now = os.clock()
	local effAxis = 0
	local staleList: { SeatedOccupant } = {}
	for character, occ in spring.occupants do
		if
			not character.Parent
			or not occ.root.Parent
			or not occ.humanoid.Parent
			or occ.humanoid.Health <= 0
		then
			table.insert(staleList, occ)
			continue
		end
		if now - occ.lastInputAt > 2.5 then
			occ.pumpAxis = 0
			occ.resonantPump = false
		end
		if occ.resonantPump then
			effAxis = if spring.pitchVel >= 0 then 1 else -1
		else
			effAxis = occ.pumpAxis
		end
	end
	for _, stale in staleList do
		dismountSpringOccupant(rec, stale)
	end

	local idleDrive = if spring.occupantCount > 0 and math.abs(effAxis) < 0.05
		then math.sin(now * 4.2) * 4.5
		else 0
	local pitchAlpha = -SPRING_K * spring.pitch
		- SPRING_DAMPING * spring.pitchVel
		+ effAxis * SPRING_PUMP_ACCEL
		+ idleDrive
	local rollDrive = if spring.occupantCount > 0
		then math.sin(now * 5.2) * (math.abs(effAxis) * 4.0 + 1.4)
		else 0
	local rollAlpha = -SPRING_K * 1.15 * spring.roll - SPRING_DAMPING * spring.rollVel + rollDrive

	spring.pitchVel = math.clamp(spring.pitchVel + pitchAlpha * dt, -6, 6)
	spring.pitch =
		math.clamp(spring.pitch + spring.pitchVel * dt, -spring.maxPitchRad, spring.maxPitchRad)
	spring.rollVel = math.clamp(spring.rollVel + rollAlpha * dt, -4, 4)
	spring.roll =
		math.clamp(spring.roll + spring.rollVel * dt, -spring.maxRollRad, spring.maxRollRad)

	if
		spring.occupantCount == 0
		and math.abs(spring.pitch) < SWING_IDLE_ANGLE_EPS
		and math.abs(spring.pitchVel) < SWING_IDLE_OMEGA_EPS
		and math.abs(spring.roll) < SWING_IDLE_ANGLE_EPS
	then
		spring.pitch = 0
		spring.pitchVel = 0
		spring.roll = 0
		spring.rollVel = 0
		pivotModelGuarded(spring.pivotModel, spring.restPivot, spring.restParts)
		setEquipState(rec, "idle")
		return
	end

	if spring.pivotModel.Parent then
		local rotCF = CFrame.fromAxisAngle(spring.axis, spring.pitch)
			* CFrame.fromAxisAngle(spring.sideAxis, spring.roll)
		local pivoted = CFrame.new(spring.pivotPos)
			* rotCF
			* CFrame.new(-spring.pivotPos)
			* spring.restPivot
		pivotModelGuarded(spring.pivotModel, pivoted, spring.restParts)
	end
end

function PlaygroundServer.stepSimulation(rawDt: number)
	if not running then
		return
	end
	if not isFiniteNumber(rawDt) or rawDt <= 0 then
		return
	end
	local dt = math.min(rawDt, MAX_DT)
	for _, id in equipOrder do
		local rec = equips[id]
		if not rec then
			continue
		end
		if rec.slide then
			stepSlide(rec, dt)
		elseif rec.swing then
			stepSwing(rec, dt)
		elseif rec.seesaw then
			stepSeesaw(rec, dt)
		elseif rec.merry then
			stepMerry(rec, dt)
		elseif rec.zipline then
			stepZipLine(rec, dt)
		elseif rec.trampoline then
			stepTrampoline(rec, dt)
		elseif rec.spring then
			stepSpring(rec, dt)
		end
	end
end

-- ── 기구 스캔 및 바인딩 (시작 시 1회) ────────────────────────

local function parseWaypointIndex(name: string): number?
	local prefix = CHILD.WAYPOINT_PREFIX
	if string.sub(name, 1, #prefix) ~= prefix then
		return nil
	end
	local n = tonumber(string.sub(name, #prefix + 1))
	if n and n >= 1 then
		return math.floor(n)
	end
	return nil
end

local function collectWaypoints(model: Model): { Vector3 }
	local host = model:FindFirstChild(CHILD.WAYPOINTS_HOST)
	local indexed: { { idx: number, pos: Vector3 } } = {}
	if host then
		for _, child in host:GetChildren() do
			if child:IsA("Attachment") then
				local idx = parseWaypointIndex(child.Name)
				if idx then
					table.insert(indexed, { idx = idx, pos = child.WorldPosition })
				end
			end
		end
	end
	table.sort(indexed, function(a, b)
		return a.idx < b.idx
	end)
	local out: { Vector3 } = {}
	for i, item in indexed do
		out[i] = item.pos
	end
	return out
end

local function parseSeatIndex(name: string): number
	for _, prefix in { CHILD.SWING_SEAT_PREFIX, CHILD.SEAT_PREFIX } do
		if string.sub(name, 1, #prefix) == prefix then
			local n = tonumber(string.sub(name, #prefix + 1))
			if n then
				return math.floor(n)
			end
		end
	end
	return 99
end

local function collectSeats(rootInst: Instance): { Seat }
	local seats: { Seat } = {}
	for _, desc in rootInst:GetDescendants() do
		if desc:IsA("Seat") then
			table.insert(seats, desc)
		end
	end
	table.sort(seats, function(a, b)
		local ia, ib = parseSeatIndex(a.Name), parseSeatIndex(b.Name)
		if ia ~= ib then
			return ia < ib
		end
		return a.Name < b.Name
	end)
	return seats
end

local function readPivotAndAxis(model: Model, pivotModel: Model): (CFrame, Vector3, Vector3)
	local restPivot = pivotModel:GetPivot()
	local px = model:GetAttribute(ATTR.PIVOT_X)
	local py = model:GetAttribute(ATTR.PIVOT_Y)
	local pz = model:GetAttribute(ATTR.PIVOT_Z)
	local pivotPos = if isFiniteNumber(px)
			and isFiniteNumber(py)
			and isFiniteNumber(pz)
		then Vector3.new((px :: number) * SPM, (py :: number) * SPM, (pz :: number) * SPM)
		else restPivot.Position

	local axisAttr = model:GetAttribute(ATTR.SWING_AXIS)
	local axis: Vector3
	if
		typeof(axisAttr) == "Vector3"
		and isFiniteVector3(axisAttr)
		and axisAttr.Magnitude > 1e-4
	then
		axis = axisAttr.Unit
	else
		axis = restPivot.RightVector.Unit
	end
	return restPivot, pivotPos, axis
end

local function buildSlideData(model: Model, equipKind: PlaygroundTypes.EquipKind): SlideData?
	local waypoints = collectWaypoints(model)
	if #waypoints < 2 then
		return nil
	end
	local cumDist: { number } = { 0 }
	local totalLength = 0
	for i = 2, #waypoints do
		totalLength += (waypoints[i] - waypoints[i - 1]).Magnitude
		cumDist[i] = totalLength
	end

	local exitPartInst = model:FindFirstChild(CHILD.EXIT_PAD)
	local exitPos: Vector3
	if exitPartInst and exitPartInst:IsA("BasePart") then
		local ep = exitPartInst :: BasePart
		exitPos = ep.Position + Vector3.new(0, ep.Size.Y * 0.5, 0)
	else
		exitPos = waypoints[#waypoints]
	end

	local lastSeg = waypoints[#waypoints] - waypoints[#waypoints - 1]
	local flatFwd = Vector3.new(lastSeg.X, 0, lastSeg.Z)
	local exitForward = if flatFwd.Magnitude > 1e-3 then flatFwd.Unit else Vector3.new(0, 0, 1)

	local defaultSpeed = if equipKind == "TubeSlide"
		then 6.2
		elseif equipKind == "WaveSlide" then 5.4
		else 3.4
	local attrSpeed = model:GetAttribute(ATTR.SLIDE_SPEED_MPS)
	local speedMps = if isFiniteNumber(attrSpeed)
		then math.clamp(attrSpeed :: number, 2.0, 10.0)
		else defaultSpeed

	return {
		waypoints = waypoints,
		cumDist = cumDist,
		totalLength = totalLength,
		exitPos = exitPos,
		exitForward = exitForward,
		speedMps = speedMps,
		lastLaunchAt = 0,
		riders = {},
		riderCount = 0,
	}
end

local function buildSwingData(model: Model, equipKind: PlaygroundTypes.EquipKind): SwingData?
	local seats = collectSeats(model)
	if #seats == 0 then
		return nil
	end
	local restPivot, pivotPos, axis = readPivotAndAxis(model, model)
	-- W(+각도)가 좌석 정면(LookVector) 방향으로 전진하도록 축 부호 정규화
	if axis:Cross(Vector3.new(0, -1, 0)):Dot(seats[1].CFrame.LookVector) < 0 then
		axis = -axis
	end
	local ropeAttr = model:GetAttribute(ATTR.ROPE_LENGTH_M)
	local ropeM = if isFiniteNumber(ropeAttr) then math.clamp(ropeAttr :: number, 0.8, 6.0) else 2.2
	local capMaxDeg = if equipKind == "ToddlerSwing"
		then LIMITS.TODDLER_SWING_MAX_ANGLE_DEG
		else LIMITS.SWING_MAX_ANGLE_DEG
	local maxDegAttr = model:GetAttribute(ATTR.MAX_ANGLE_DEG)
	local maxDeg = if isFiniteNumber(maxDegAttr)
		then math.clamp(maxDegAttr :: number, 15, capMaxDeg)
		else capMaxDeg
	local capAttr = model:GetAttribute(ATTR.SEAT_CAPACITY)
	local defaultCap = if equipKind == "BasketSwing" then math.max(3, #seats) else #seats
	local seatCapacity = if isFiniteNumber(capAttr)
		then math.clamp(math.floor(capAttr :: number), 1, #seats)
		else math.clamp(defaultCap, 1, #seats)

	return {
		restPivot = restPivot,
		restParts = snapshotRestParts(model, restPivot),
		pivotPos = pivotPos,
		axis = axis,
		ropeLengthStuds = ropeM * SPM,
		maxAngleRad = math.rad(maxDeg),
		seatCapacity = seatCapacity,
		seats = seats,
		angle = 0,
		omega = 0,
		occupants = {},
		occupantCount = 0,
	}
end

local function buildSeesawData(model: Model): SeesawData?
	local beamChild = model:FindFirstChild(CHILD.BEAM)
	local pivotModel: Model = if beamChild and beamChild:IsA("Model") then beamChild else model
	local seats = collectSeats(pivotModel)
	if #seats == 0 then
		seats = collectSeats(model)
	end
	if #seats == 0 then
		return nil
	end
	local restPivot, pivotPos, axis = readPivotAndAxis(model, pivotModel)
	local maxDegAttr = model:GetAttribute(ATTR.MAX_ANGLE_DEG)
	local maxDeg = if isFiniteNumber(maxDegAttr)
		then math.clamp(maxDegAttr :: number, 10, LIMITS.SEESAW_MAX_ANGLE_DEG)
		else LIMITS.SEESAW_MAX_ANGLE_DEG
	return {
		pivotModel = pivotModel,
		restPivot = restPivot,
		restParts = snapshotRestParts(pivotModel, restPivot),
		pivotPos = pivotPos,
		axis = axis,
		maxAngleRad = math.rad(maxDeg),
		seats = seats,
		angle = 0,
		omega = 0,
		occupants = {},
		occupantCount = 0,
	}
end

local function buildMerryData(model: Model): MerryData?
	local deckChild = model:FindFirstChild(CHILD.DECK)
	local spinModel: Model = if deckChild and deckChild:IsA("Model") then deckChild else model
	local seats = collectSeats(spinModel)
	if #seats == 0 then
		seats = collectSeats(model)
	end
	if #seats == 0 then
		return nil
	end
	local restPivot, pivotPos, _ = readPivotAndAxis(model, spinModel)
	local maxSpinAttr = model:GetAttribute(ATTR.SPIN_MAX_RAD_S)
	local maxSpin = if isFiniteNumber(maxSpinAttr)
		then math.clamp(maxSpinAttr :: number, 0.8, LIMITS.MERRY_MAX_SPIN_RAD_S)
		else LIMITS.MERRY_MAX_SPIN_RAD_S
	local pushInst = model:FindFirstChild(CHILD.PUSH_TRIGGER)
	local pushTrigger = if pushInst and pushInst:IsA("BasePart") then pushInst :: BasePart else nil
	return {
		spinModel = spinModel,
		restPivot = restPivot,
		restParts = snapshotRestParts(spinModel, restPivot),
		pivotPos = pivotPos,
		maxSpinRadS = maxSpin,
		seats = seats,
		pushTrigger = pushTrigger,
		pushPrompt = nil,
		angle = 0,
		omega = 0,
		occupants = {},
		occupantCount = 0,
	}
end

local function buildZipLineData(model: Model, playgroundId: string): ZipLineData?
	local trolleyInst = model:FindFirstChild(CHILD.TROLLEY)
	if not trolleyInst or not trolleyInst:IsA("Model") then
		return nil
	end
	local trolley = trolleyInst :: Model
	local wps = collectWaypoints(model)
	if #wps < 2 then
		return nil
	end
	local seats = collectSeats(trolley)
	if #seats == 0 then
		return nil
	end
	local startPos = wps[1]
	local endPos = wps[#wps]
	local delta = endPos - startPos
	local totalLength = delta.Magnitude
	if totalLength < 2.0 then
		return nil
	end
	local flatDir = Vector3.new(delta.X, 0, delta.Z)
	local travelDir = if flatDir.Magnitude > 1e-3 then flatDir.Unit else Vector3.new(1, 0, 0)

	local _, epdmY = getParkSurfaceHeights(playgroundId)
	local exitPartInst = model:FindFirstChild(CHILD.EXIT_PAD)
	local exitPos = if exitPartInst and exitPartInst:IsA("BasePart")
		then (exitPartInst :: BasePart).Position + Vector3.new(
			0,
			(exitPartInst :: BasePart).Size.Y * 0.5,
			0
		)
		else Vector3.new(endPos.X, epdmY * SPM, endPos.Z)

	local trolleyRest = trolley:GetPivot()
	return {
		trolley = trolley,
		trolleyRestPivot = trolleyRest,
		restParts = snapshotRestParts(trolley, trolleyRest),
		startPos = startPos,
		endPos = endPos,
		travelDir = travelDir,
		totalLength = totalLength,
		exitPos = exitPos,
		seats = seats,
		progress = 0,
		speed = 0,
		rider = nil,
		startedAt = 0,
	}
end

local function buildTrampolineData(model: Model, fallbackTrigger: BasePart): TrampolineData
	local padInst = model:FindFirstChild(CHILD.BOUNCE_PAD)
	local pad = if padInst and padInst:IsA("BasePart") then padInst :: BasePart else fallbackTrigger
	local apexAttr = model:GetAttribute(ATTR.BOUNCE_APEX_M)
	local apexM = if isFiniteNumber(apexAttr)
		then math.clamp(
			apexAttr :: number,
			LIMITS.TRAMPOLINE_MIN_APEX_M,
			LIMITS.TRAMPOLINE_MAX_APEX_M
		)
		else 2.1
	return {
		bouncePad = pad,
		apexM = apexM,
		restPos = pad.Position,
		recoilTimer = 0,
	}
end

local function buildSpringData(model: Model): SpringData?
	local seats = collectSeats(model)
	if #seats == 0 then
		return nil
	end
	local restPivot, pivotPos, axis = readPivotAndAxis(model, model)
	-- 좌석 정면(LookVector)과 직교하는 수평 피치축으로 정규화해 항상 앞뒤(+W=전방, -S=후방)로 흔들린다
	local seatFwd = Vector3.new(seats[1].CFrame.LookVector.X, 0, seats[1].CFrame.LookVector.Z)
	if seatFwd.Magnitude > 1e-3 then
		seatFwd = seatFwd.Unit
		axis = Vector3.new(0, 1, 0):Cross(seatFwd).Unit
	end
	local sideAxis = axis:Cross(Vector3.yAxis)
	if sideAxis.Magnitude < 1e-3 then
		sideAxis = Vector3.new(0, 0, 1)
	else
		sideAxis = sideAxis.Unit
	end
	return {
		pivotModel = model,
		restPivot = restPivot,
		restParts = snapshotRestParts(model, restPivot),
		pivotPos = pivotPos,
		axis = axis,
		sideAxis = sideAxis,
		maxPitchRad = SPRING_MAX_PITCH_RAD,
		maxRollRad = SPRING_MAX_ROLL_RAD,
		seats = seats,
		pitch = 0,
		pitchVel = 0,
		roll = 0,
		rollVel = 0,
		occupants = {},
		occupantCount = 0,
	}
end

local function ensurePrompt(
	playgroundId: string,
	trigger: BasePart,
	idSuffix: string,
	label: string,
	actionText: string,
	keyCode: Enum.KeyCode?,
	exclusivity: Enum.ProximityPromptExclusivity?
): ProximityPrompt?
	local cleanObj = string.gsub(idSuffix, "[%s_]+", "-")
	local spec = NeighborhoodParks.getParkSpec(playgroundId)
	local parkScope = if spec then spec.displayName else "정하어린이공원"
	local interactionId = Ids.make(parkScope, cleanObj, "play")
	local resolvedKey = keyCode or Enum.KeyCode.E

	local existing = trigger:FindFirstChildOfClass("ProximityPrompt")
	if existing then
		existing.ObjectText = label
		existing.ActionText = actionText
		existing.KeyboardKeyCode = resolvedKey
		existing.HoldDuration = 0
		existing.MaxActivationDistance = math.min(
			if existing.MaxActivationDistance > 0 then existing.MaxActivationDistance else 10,
			LIMITS.MAX_INTERACT_DISTANCE_STUDS
		)
		existing.RequiresLineOfSight = false
		if exclusivity then
			existing.Exclusivity = exclusivity
		end
		existing:SetAttribute("InteractionId", interactionId)
		trigger:SetAttribute("InteractionId", interactionId)
		trigger:SetAttribute("InteractionKind", PlaygroundTypes.INTERACTION_KIND)
		return existing
	end

	local prompt = PromptFactory.attach({
		id = interactionId,
		kind = PlaygroundTypes.INTERACTION_KIND,
		objectText = label,
		actionText = actionText,
		keyboardKeyCode = resolvedKey,
		holdDuration = 0,
		maxActivationDistance = 10,
		requiresLineOfSight = false,
		parent = trigger,
	})
	if prompt then
		if exclusivity then
			prompt.Exclusivity = exclusivity
		end
		prompt:SetAttribute("InteractionId", interactionId)
	end
	return prompt
end

local function hookSeats(
	seats: { Seat },
	occupants: { [Model]: SeatedOccupant },
	onMount: (Model, Player?, Seat) -> boolean,
	onDismount: (SeatedOccupant) -> ()
)
	for _, seat in seats do
		table.insert(
			connections,
			seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				if not running then
					return
				end
				local occHum = seat.Occupant
				if occHum then
					local char = occHum.Parent
					if not char or not char:IsA("Model") then
						return
					end
					-- 이미 명시적 탑승([E]/start)으로 등록된 경우 수동 재탑승을 쿨다운으로 튕기지 않는다
					if occupants[char] ~= nil then
						return
					end
					local sc = seatCooldowns[char]
					if sc and sc[seat] and os.clock() < sc[seat] then
						occHum.Sit = false
						return
					end
					local player = Players:GetPlayerFromCharacter(char)
					if not onMount(char, player, seat) then
						occHum.Sit = false
					end
				else
					for _, occ in occupants do
						if occ.seat == seat then
							onDismount(occ)
							break
						end
					end
				end
			end)
		)
	end
end

local function registerEquipment(model: Model)
	local equipIdAttr = model:GetAttribute(ATTR.EQUIP_ID)
	local equipKindAttr = model:GetAttribute(ATTR.EQUIP_KIND)
	if typeof(equipIdAttr) ~= "string" or typeof(equipKindAttr) ~= "string" then
		return
	end
	local equipId = equipIdAttr :: string
	local equipKind = equipKindAttr :: PlaygroundTypes.EquipKind
	if equips[equipId] ~= nil then
		return
	end

	-- 정적 보행 기구(터널 언덕·평균대)는 별도 서버 탑승 상태가 필요 없다
	if equipKind == "TunnelHill" or equipKind == "BalanceBeam" then
		return
	end

	local triggerInst = model:FindFirstChild(CHILD.TRIGGER)
	local trigger: BasePart? = if triggerInst and triggerInst:IsA("BasePart")
		then triggerInst :: BasePart
		else model.PrimaryPart
	if not trigger then
		for _, desc in model:GetDescendants() do
			if desc:IsA("BasePart") then
				trigger = desc
				break
			end
		end
	end
	if not trigger then
		return
	end

	local labelAttr = model:GetAttribute(ATTR.EQUIP_LABEL)
	local label = if typeof(labelAttr) == "string" and labelAttr ~= ""
		then labelAttr :: string
		else (PlaygroundTypes.EQUIP_LABELS :: any)[equipKind] or equipId

	local pgIdAttr = model:GetAttribute(ATTR.PLAYGROUND_ID)
	local playgroundId = if typeof(pgIdAttr) == "string" and pgIdAttr ~= ""
		then pgIdAttr :: string
		else PlaygroundTypes.PLAYGROUND_ID

	local slideData: SlideData? = nil
	local swingData: SwingData? = nil
	local seesawData: SeesawData? = nil
	local merryData: MerryData? = nil
	local zipData: ZipLineData? = nil
	local trampData: TrampolineData? = nil
	local springData: SpringData? = nil
	local sandData: SandPitData? = nil
	local actionText = "타기"

	if SLIDE_KINDS[equipKind] then
		slideData = buildSlideData(model, equipKind)
		if not slideData then
			Util.log("playground: slide missing waypoints:", equipId)
			return
		end
		actionText = "미끄럼틀 타기"
	elseif SWING_KINDS[equipKind] then
		swingData = buildSwingData(model, equipKind)
		if not swingData then
			Util.log("playground: swing missing seats:", equipId)
			return
		end
		actionText = "그네 타기"
	elseif equipKind == "Seesaw" then
		seesawData = buildSeesawData(model)
		if not seesawData then
			Util.log("playground: seesaw missing seats:", equipId)
			return
		end
		actionText = "시소 타기"
	elseif equipKind == "MerryGoRound" then
		merryData = buildMerryData(model)
		if not merryData then
			Util.log("playground: merry-go-round missing seats:", equipId)
			return
		end
		actionText = "회전무대 타기"
	elseif equipKind == "ZipLine" then
		zipData = buildZipLineData(model, playgroundId)
		if not zipData then
			Util.log("playground: zipline missing trolley/waypoints:", equipId)
			return
		end
		actionText = "짚라인 타기"
	elseif equipKind == "Trampoline" then
		trampData = buildTrampolineData(model, trigger)
		actionText = "점프하기"
	elseif equipKind == "SpringRider" then
		springData = buildSpringData(model)
		if not springData then
			Util.log("playground: spring rider missing seat:", equipId)
			return
		end
		actionText = "스프링 타기"
	elseif equipKind == "SandPit" then
		sandData = { centerPos = trigger.Position }
		actionText = "모래놀이 하기"
	else
		return
	end

	local prompt = ensurePrompt(playgroundId, trigger, equipId, label, actionText)

	local rec: EquipRecord = {
		equipId = equipId,
		playgroundId = playgroundId,
		equipKind = equipKind,
		label = label,
		model = model,
		trigger = trigger,
		prompt = prompt,
		state = "idle",
		slide = slideData,
		swing = swingData,
		seesaw = seesawData,
		merry = merryData,
		zipline = zipData,
		trampoline = trampData,
		spring = springData,
		sandpit = sandData,
	}
	model:SetAttribute("EquipState", "idle")
	equips[equipId] = rec
	table.insert(equipOrder, equipId)

	if prompt then
		table.insert(
			connections,
			prompt.Triggered:Connect(function(player: Player)
				if not running or not checkRateLimit(player, false) then
					return
				end
				local character = player.Character
				if not character then
					return
				end
				if rec.slide then
					startSlideForCharacter(rec, character, player, false)
				elseif rec.swing then
					startSwingForCharacter(rec, character, player, nil, nil, false)
				elseif rec.seesaw then
					startSeesawForCharacter(rec, character, player, nil, nil, false)
				elseif rec.merry then
					startMerryForCharacter(rec, character, player, nil, nil, false)
				elseif rec.zipline then
					startZipLineForCharacter(rec, character, player, nil, false)
				elseif rec.trampoline then
					triggerTrampolineBounce(rec, character, false)
				elseif rec.spring then
					startSpringForCharacter(rec, character, player, nil, false)
				elseif rec.sandpit then
					triggerSandScoop(rec, character, false)
				end
			end)
		)
	end

	if rec.slide then
		local touchParts: { BasePart } = {}
		local touchInst = model:FindFirstChild(CHILD.TOUCH_PAD)
			or model:FindFirstChild(CHILD.TOUCH_START)
		if touchInst and touchInst:IsA("BasePart") then
			table.insert(touchParts, touchInst :: BasePart)
		end
		if trigger:GetAttribute("TouchStart") == true then
			local already = false
			for _, p in touchParts do
				if p == trigger then
					already = true
					break
				end
			end
			if not already then
				table.insert(touchParts, trigger)
			end
		end
		for _, touchPart in touchParts do
			touchPart.CanTouch = true
			table.insert(
				connections,
				touchPart.Touched:Connect(function(hit: BasePart)
					if not running then
						return
					end
					local char, player = resolveCharacterFromHit(hit)
					if char and player then
						startSlideForCharacter(rec, char, player, false)
					end
				end)
			)
		end
	elseif rec.swing then
		local swing = rec.swing
		hookSeats(swing.seats, swing.occupants, function(char, player, seat)
			local ok = startSwingForCharacter(rec, char, player, seat, nil, true)
			return ok
		end, function(occ)
			dismountSwingOccupant(rec, occ, true)
		end)
	elseif rec.seesaw then
		local seesaw = rec.seesaw
		hookSeats(seesaw.seats, seesaw.occupants, function(char, player, seat)
			local ok = startSeesawForCharacter(rec, char, player, seat, nil, true)
			return ok
		end, function(occ)
			dismountSeesawOccupant(rec, occ)
		end)
	elseif rec.merry then
		local merry = rec.merry
		hookSeats(merry.seats, merry.occupants, function(char, player, seat)
			local ok = startMerryForCharacter(rec, char, player, seat, nil, true)
			return ok
		end, function(occ)
			dismountMerryOccupant(rec, occ, true)
		end)
		if merry.pushTrigger then
			local pushPrompt = ensurePrompt(
				rec.playgroundId,
				merry.pushTrigger,
				equipId .. "-push",
				"회전무대 밀기",
				"밀어 돌리기",
				Enum.KeyCode.F,
				Enum.ProximityPromptExclusivity.AlwaysShow
			)
			merry.pushPrompt = pushPrompt
			if pushPrompt then
				table.insert(
					connections,
					pushPrompt.Triggered:Connect(function(player: Player)
						if not running or not checkRateLimit(player, false) then
							return
						end
						if player.Character then
							pushMerryForCharacter(rec, player.Character, false)
						end
					end)
				)
			end
		end
	elseif rec.zipline then
		local zip = rec.zipline
		for _, seat in zip.seats do
			table.insert(
				connections,
				seat:GetPropertyChangedSignal("Occupant"):Connect(function()
					if not running then
						return
					end
					local occHum = seat.Occupant
					if occHum then
						local char = occHum.Parent
						if not char or not char:IsA("Model") then
							return
						end
						if zip.rider and zip.rider.character == char then
							return
						end
						local sc = seatCooldowns[char]
						if sc and sc[seat] and os.clock() < sc[seat] then
							occHum.Sit = false
							return
						end
						local player = Players:GetPlayerFromCharacter(char)
						local ok = startZipLineForCharacter(rec, char, player, seat, true)
						if not ok then
							occHum.Sit = false
						end
					elseif zip.rider and zip.rider.seat == seat then
						dismountZipRider(rec, false)
					end
				end)
			)
		end
	elseif rec.trampoline then
		local tramp = rec.trampoline
		tramp.bouncePad.CanTouch = true
		table.insert(
			connections,
			tramp.bouncePad.Touched:Connect(function(hit: BasePart)
				if not running then
					return
				end
				local char, player = resolveCharacterFromHit(hit)
				if char and player then
					triggerTrampolineBounce(rec, char, false)
				end
			end)
		)
	elseif rec.spring then
		local spring = rec.spring
		hookSeats(spring.seats, spring.occupants, function(char, player, seat)
			local ok = startSpringForCharacter(rec, char, player, seat, true)
			return ok
		end, function(occ)
			dismountSpringOccupant(rec, occ)
		end)
	end
end

local function hookPlayer(player: Player)
	if playerConns[player] then
		return
	end
	local list: { RBXScriptConnection } = {}
	table.insert(
		list,
		player.CharacterRemoving:Connect(function(character: Model)
			releaseCharacter(character, false)
			actionCooldowns[character] = nil
			seatCooldowns[character] = nil
		end)
	)
	playerConns[player] = list
end

-- ── 리모트 요청 핸들러 (InteractionServer 경유) ───────────────

function PlaygroundServer.handleRemote(player: Player, payload: unknown)
	if not running then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	if not validateTableLimits(payload, 1) then
		return
	end
	if not State.validatePayload(payload, State.PROMPT_PAYLOADS.Playground) then
		return
	end

	local data = payload :: { [string]: any }
	local op = if typeof(data.op) == "string" then data.op :: string else ""
	local character = player.Character
	if not character then
		return
	end

	-- 탑승 중 하차 요청은 스틱 버스트 한계에 막히지 않도록 항상 허용한다
	if op == "dismount" then
		if activeRides[character] ~= nil then
			releaseCharacter(character, true)
		end
		return
	end

	local isInput = op == "input" or op == "pump"
	if not checkRateLimit(player, isInput) then
		return
	end

	if op == "start" then
		local equipId = data.equipId
		if typeof(equipId) ~= "string" then
			return
		end
		local rec = equips[equipId]
		if not rec then
			return
		end
		local seatIdx: number? = if isFiniteNumber(data.seatIndex)
			then math.clamp(math.floor(data.seatIndex :: number), 1, 6)
			else nil
		if rec.slide then
			startSlideForCharacter(rec, character, player, false)
		elseif rec.swing then
			startSwingForCharacter(rec, character, player, nil, seatIdx, false)
		elseif rec.seesaw then
			startSeesawForCharacter(rec, character, player, nil, seatIdx, false)
		elseif rec.merry then
			startMerryForCharacter(rec, character, player, nil, seatIdx, false)
		elseif rec.zipline then
			startZipLineForCharacter(rec, character, player, nil, false)
		elseif rec.trampoline then
			triggerTrampolineBounce(rec, character, false)
		elseif rec.spring then
			startSpringForCharacter(rec, character, player, nil, false)
		elseif rec.sandpit then
			triggerSandScoop(rec, character, false)
		end
		return
	end

	if op == "push" then
		local equipId = data.equipId
		if typeof(equipId) ~= "string" then
			return
		end
		local rec = equips[equipId]
		if rec and rec.merry then
			pushMerryForCharacter(rec, character, false)
		end
		return
	end

	if op == "input" or op == "pump" then
		local ref = activeRides[character]
		if not ref then
			return
		end
		local rec = equips[ref.equipId]
		if not rec then
			return
		end
		local occ: SeatedOccupant? = nil
		if rec.swing then
			occ = rec.swing.occupants[character]
		elseif rec.seesaw then
			occ = rec.seesaw.occupants[character]
		elseif rec.merry then
			occ = rec.merry.occupants[character]
		elseif rec.spring then
			occ = rec.spring.occupants[character]
		end
		if not occ then
			return
		end
		occ.lastInputAt = os.clock()
		if op == "pump" then
			local axisVal = if isFiniteNumber(data.axis) then data.axis :: number else 1
			occ.resonantPump = math.abs(axisVal) > 0.05
			occ.pumpAxis = 0
		else
			local axisVal = if isFiniteNumber(data.axis) then data.axis :: number else 0
			occ.resonantPump = false
			occ.pumpAxis = math.clamp(axisVal, -1, 1)
		end
		return
	end
end

-- ── 시작 / 정리 / 플레이테스트 API ───────────────────────────

function PlaygroundServer.start(interact: RemoteEvent, district: Folder)
	if running then
		PlaygroundServer.cleanup()
	end
	interactRemote = interact
	running = true

	local rootSearch: Instance = district:FindFirstChild("Playgrounds") or district

	for _, desc in rootSearch:GetDescendants() do
		if desc:IsA("Model") and desc:GetAttribute(ATTR.EQUIP_ID) ~= nil then
			registerEquipment(desc)
		end
	end

	for _, player in Players:GetPlayers() do
		hookPlayer(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(hookPlayer))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			if player.Character then
				releaseCharacter(player.Character, false)
				actionCooldowns[player.Character] = nil
				seatCooldowns[player.Character] = nil
			end
			rateBuckets[player] = nil
			local list = playerConns[player]
			if list then
				for _, c in list do
					c:Disconnect()
				end
				playerConns[player] = nil
			end
		end)
	)

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			PlaygroundServer.stepSimulation(dt)
		end)
	)

	Util.log(string.format("playground server started: %d interactive equipment", #equipOrder))
end

function PlaygroundServer.cleanup()
	running = false

	local charsToRelease: { Model } = {}
	for character in activeRides do
		table.insert(charsToRelease, character)
	end
	for _, character in charsToRelease do
		releaseCharacter(character, false)
	end

	for _, id in equipOrder do
		local rec = equips[id]
		if not rec then
			continue
		end
		if rec.swing and rec.model.Parent then
			rec.swing.angle = 0
			rec.swing.omega = 0
			pivotModelGuarded(rec.model, rec.swing.restPivot, rec.swing.restParts)
		elseif rec.seesaw and rec.seesaw.pivotModel.Parent then
			rec.seesaw.angle = 0
			rec.seesaw.omega = 0
			pivotModelGuarded(rec.seesaw.pivotModel, rec.seesaw.restPivot, rec.seesaw.restParts)
		elseif rec.merry and rec.merry.spinModel.Parent then
			rec.merry.angle = 0
			rec.merry.omega = 0
			pivotModelGuarded(rec.merry.spinModel, rec.merry.restPivot, rec.merry.restParts)
		elseif rec.zipline and rec.zipline.trolley.Parent then
			rec.zipline.progress = 0
			rec.zipline.speed = 0
			pivotModelGuarded(
				rec.zipline.trolley,
				rec.zipline.trolleyRestPivot,
				rec.zipline.restParts
			)
		elseif rec.trampoline and rec.trampoline.bouncePad.Parent then
			rec.trampoline.recoilTimer = 0
			rec.trampoline.bouncePad.Position = rec.trampoline.restPos
		elseif rec.spring and rec.spring.pivotModel.Parent then
			rec.spring.pitch = 0
			rec.spring.pitchVel = 0
			rec.spring.roll = 0
			rec.spring.rollVel = 0
			pivotModelGuarded(rec.spring.pivotModel, rec.spring.restPivot, rec.spring.restParts)
		end
		setEquipState(rec, "idle")
	end

	for _, c in connections do
		c:Disconnect()
	end
	connections = {}

	for _, list in playerConns do
		for _, c in list do
			c:Disconnect()
		end
	end
	playerConns = {}

	equips = {}
	equipOrder = {}
	activeRides = {}
	rateBuckets = {}
	actionCooldowns = {}
	seatCooldowns = {}
	interactRemote = nil
end

function PlaygroundServer.isRunning(): boolean
	return running
end

function PlaygroundServer.getEquipmentIds(): { string }
	return table.clone(equipOrder)
end

function PlaygroundServer.getEquipmentState(equipId: string): {
	equipId: string,
	equipKind: PlaygroundTypes.EquipKind,
	state: EquipState,
	occupantCount: number,
	angleDeg: number,
	omega: number,
	progress: number,
}?
	local rec = equips[equipId]
	if not rec then
		return nil
	end
	local count = 0
	local angleDeg = 0
	local omega = 0
	local progress = 0
	if rec.slide then
		count = rec.slide.riderCount
	elseif rec.swing then
		count = rec.swing.occupantCount
		angleDeg = math.deg(rec.swing.angle)
		omega = rec.swing.omega
	elseif rec.seesaw then
		count = rec.seesaw.occupantCount
		angleDeg = math.deg(rec.seesaw.angle)
		omega = rec.seesaw.omega
	elseif rec.merry then
		count = rec.merry.occupantCount
		angleDeg = math.deg(rec.merry.angle)
		omega = rec.merry.omega
	elseif rec.zipline then
		count = if rec.zipline.rider then 1 else 0
		progress = rec.zipline.progress
	elseif rec.spring then
		count = rec.spring.occupantCount
		angleDeg = math.deg(rec.spring.pitch)
		omega = rec.spring.pitchVel
	end
	return {
		equipId = rec.equipId,
		equipKind = rec.equipKind,
		state = rec.state,
		occupantCount = count,
		angleDeg = angleDeg,
		omega = omega,
		progress = progress,
	}
end

function PlaygroundServer.getCharacterRide(character: Model): ActiveRideRef?
	local ref = activeRides[character]
	if not ref then
		return nil
	end
	return {
		equipId = ref.equipId,
		equipKind = ref.equipKind,
		kindGroup = ref.kindGroup,
	}
end

function PlaygroundServer.tryStartForCharacter(
	character: Model,
	equipId: string,
	seatIndex: number?
): (boolean, string)
	if not running then
		return false, "not_running"
	end
	local rec = equips[equipId]
	if not rec then
		return false, "unknown_equip"
	end
	local player = Players:GetPlayerFromCharacter(character)
	if rec.slide then
		return startSlideForCharacter(rec, character, player, false)
	elseif rec.swing then
		return startSwingForCharacter(rec, character, player, nil, seatIndex, false)
	elseif rec.seesaw then
		return startSeesawForCharacter(rec, character, player, nil, seatIndex, false)
	elseif rec.merry then
		return startMerryForCharacter(rec, character, player, nil, seatIndex, false)
	elseif rec.zipline then
		return startZipLineForCharacter(rec, character, player, nil, false)
	elseif rec.trampoline then
		return triggerTrampolineBounce(rec, character, false)
	elseif rec.spring then
		return startSpringForCharacter(rec, character, player, nil, false)
	elseif rec.sandpit then
		return triggerSandScoop(rec, character, false)
	end
	return false, "unsupported_kind"
end

function PlaygroundServer.pushMerryForCharacter(
	character: Model,
	equipId: string
): (boolean, string)
	if not running then
		return false, "not_running"
	end
	local rec = equips[equipId]
	if not rec or not rec.merry then
		return false, "unknown_merry"
	end
	return pushMerryForCharacter(rec, character, false)
end

function PlaygroundServer.setCharacterPump(character: Model, axis: number): boolean
	if not running or not isFiniteNumber(axis) then
		return false
	end
	local ref = activeRides[character]
	if not ref then
		return false
	end
	local rec = equips[ref.equipId]
	if not rec then
		return false
	end
	local occ: SeatedOccupant? = nil
	if rec.swing then
		occ = rec.swing.occupants[character]
	elseif rec.seesaw then
		occ = rec.seesaw.occupants[character]
	elseif rec.merry then
		occ = rec.merry.occupants[character]
	elseif rec.spring then
		occ = rec.spring.occupants[character]
	end
	if not occ then
		return false
	end
	occ.lastInputAt = os.clock()
	occ.resonantPump = false
	occ.pumpAxis = math.clamp(axis, -1, 1)
	return true
end

function PlaygroundServer.dismountCharacter(character: Model): boolean
	if not activeRides[character] then
		return false
	end
	releaseCharacter(character, true)
	return true
end

return PlaygroundServer
