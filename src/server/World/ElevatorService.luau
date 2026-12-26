--!strict
-- ElevatorService: 아파트 엘리베이터의 서버 권위 호출·층 이동.
-- 명시적 상태 머신(Idle → Moving → Dwelling → Idle) + 단일 RunService.Heartbeat dt 속도적분.
-- - NaN/Inf/음수 층·층고·파괴된 카에 대해 안전하게 종료·정리한다.
-- - 프롬프트 호출 시 서버에서 플레이어 접속·거리·쿨다운을 검증한다.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ElevatorService = {}

export type CarPhase = "Idle" | "Moving" | "Dwelling"

local SPEED = 6 -- studs/s 상승·하강 속도
local DWELL = 2.0 -- 층 도착 후 정차 시간(s)
local MAX_DT = 0.1
local MAX_CALL_DIST = 14 -- studs (프롬프트 10 + 오차 여유)
local CALL_COOLDOWN = 0.5 -- s

type CarController = {
	car: BasePart,
	phase: CarPhase,
	baseY: number,
	targetFloor: number,
	targetY: number,
	dwellRemaining: number,
	promptConn: RBXScriptConnection?,
}

local controllers: { [BasePart]: CarController } = {}
local lastCallAt: { [number]: number } = {}
local heartbeatConn: RBXScriptConnection? = nil
local playerRemovingConn: RBXScriptConnection? = nil

local function isFiniteNumber(v: unknown): boolean
	return type(v) == "number" and v == v and math.abs(v) ~= math.huge
end

local function readFloors(car: BasePart): number
	local raw = car:GetAttribute("AptFloors")
	if isFiniteNumber(raw) and (raw :: number) >= 1 then
		return math.clamp(math.floor(raw :: number), 1, 100)
	end
	return 5
end

local function readFloorHeight(car: BasePart): number
	local raw = car:GetAttribute("FloorHeight")
	if isFiniteNumber(raw) and (raw :: number) > 0.5 and (raw :: number) <= 100 then
		return raw :: number
	end
	return 9
end

local function readBaseY(car: BasePart): number
	local existing = car:GetAttribute("ElevatorBaseY")
	if isFiniteNumber(existing) then
		return existing :: number
	end
	local y = car.Position.Y
	car:SetAttribute("ElevatorBaseY", y)
	return y
end

local function cleanupController(car: BasePart)
	local ctrl = controllers[car]
	if not ctrl then
		return
	end
	if ctrl.promptConn then
		ctrl.promptConn:Disconnect()
		ctrl.promptConn = nil
	end
	controllers[car] = nil
end

local function stepHeartbeat(dt: number)
	local clampedDt = math.clamp(if isFiniteNumber(dt) then dt else 0, 0, MAX_DT)
	local toRemove: { BasePart } = {}

	for car, ctrl in controllers do
		if car.Parent == nil then
			table.insert(toRemove, car)
			continue
		end

		if ctrl.phase == "Moving" then
			local pos = car.Position
			local diff = ctrl.targetY - pos.Y
			local step = SPEED * clampedDt
			if math.abs(diff) <= step then
				car.Position = Vector3.new(pos.X, ctrl.targetY, pos.Z)
				car:SetAttribute("ElevatorFloor", ctrl.targetFloor)
				ctrl.phase = "Dwelling"
				ctrl.dwellRemaining = DWELL
				car:SetAttribute("ElevatorState", "Dwelling")
			else
				local dir = if diff > 0 then 1 else -1
				car.Position = Vector3.new(pos.X, pos.Y + dir * step, pos.Z)
			end
		elseif ctrl.phase == "Dwelling" then
			ctrl.dwellRemaining -= clampedDt
			if ctrl.dwellRemaining <= 0 then
				ctrl.phase = "Idle"
				ctrl.dwellRemaining = 0
				car:SetAttribute("ElevatorMoving", false)
				car:SetAttribute("ElevatorState", "Idle")
			end
		end
	end

	for _, deadCar in toRemove do
		cleanupController(deadCar)
	end
end

local function ensureLoops()
	if not heartbeatConn then
		heartbeatConn = RunService.Heartbeat:Connect(stepHeartbeat)
	end
	if not playerRemovingConn then
		playerRemovingConn = Players.PlayerRemoving:Connect(function(player)
			lastCallAt[player.UserId] = nil
		end)
	end
end

local function ensureController(car: BasePart): CarController
	local existing = controllers[car]
	if existing then
		return existing
	end
	local baseY = readBaseY(car)
	local curFloor = car:GetAttribute("ElevatorFloor")
	local floorNum = if isFiniteNumber(curFloor) and (curFloor :: number) >= 1
		then math.floor(curFloor :: number)
		else 1
	car:SetAttribute("ElevatorFloor", floorNum)
	car:SetAttribute("ElevatorMoving", false)
	car:SetAttribute("ElevatorState", "Idle")

	local ctrl: CarController = {
		car = car,
		phase = "Idle",
		baseY = baseY,
		targetFloor = floorNum,
		targetY = baseY,
		dwellRemaining = 0,
		promptConn = nil,
	}
	controllers[car] = ctrl
	return ctrl
end

local function canPlayerCallCar(player: Player, car: BasePart): boolean
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return false
	end
	local now = os.clock()
	local last = lastCallAt[player.UserId]
	if last and now - last < CALL_COOLDOWN then
		return false
	end
	local char = player.Character
	if not char or char.Parent == nil then
		return false
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return false
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	if (root.Position - car.Position).Magnitude > MAX_CALL_DIST then
		return false
	end
	lastCallAt[player.UserId] = now
	return true
end

local function findCars(): { BasePart }
	local out: { BasePart } = {}
	local folder = workspace:FindFirstChild("District")
	if not folder then
		return out
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("InteractionKind") == "ElevatorCar" then
			table.insert(out, d :: BasePart)
		end
	end
	return out
end

-- 카 1개의 프롬프트·이동 상태를 준비한다.
local function prepareCar(car: BasePart)
	local ctrl = ensureController(car)
	local existingPrompt = car:FindFirstChild("ElevatorPrompt")
	local prompt: ProximityPrompt
	if existingPrompt and existingPrompt:IsA("ProximityPrompt") then
		prompt = existingPrompt
	else
		local created = Instance.new("ProximityPrompt")
		created.Name = "ElevatorPrompt"
		created.ActionText = "층 이동"
		created.ObjectText = "엘리베이터"
		created.KeyboardKeyCode = Enum.KeyCode.E
		created.HoldDuration = 0
		created.MaxActivationDistance = 10
		created.RequiresLineOfSight = false
		created.Parent = car
		prompt = created
	end

	if ctrl.promptConn then
		ctrl.promptConn:Disconnect()
	end
	ctrl.promptConn = prompt.Triggered:Connect(function(player: Player)
		if car.Parent == nil then
			cleanupController(car)
			return
		end
		if not canPlayerCallCar(player, car) then
			return
		end
		local floors = readFloors(car)
		local curRaw = car:GetAttribute("ElevatorFloor")
		local cur = if isFiniteNumber(curRaw) then math.floor(curRaw :: number) else 1
		local target = if cur >= floors then 1 else cur + 1
		ElevatorService.moveTo(car, target, player)
	end)
end

-- 카를 목표 층으로 이동한다(서버 권위). NaN/Inf·파괴된 카·이동/정차 중 호출은 무시.
function ElevatorService.moveTo(car: BasePart, targetFloor: number, _player: Player?)
	if not RunService:IsServer() then
		return
	end
	if typeof(car) ~= "Instance" or not car:IsA("BasePart") or car.Parent == nil then
		return
	end
	if not isFiniteNumber(targetFloor) then
		return
	end

	ensureLoops()
	local ctrl = ensureController(car)
	if ctrl.phase ~= "Idle" then
		return
	end

	local fh = readFloorHeight(car)
	local floors = readFloors(car)
	local clampedFloor = math.clamp(math.floor(targetFloor), 1, floors)
	local startY = car.Position.Y
	local targetY = ctrl.baseY + fh * (clampedFloor - 1)
	if math.abs(targetY - startY) < 0.5 then
		car:SetAttribute("ElevatorFloor", clampedFloor)
		return
	end

	ctrl.phase = "Moving"
	ctrl.targetFloor = clampedFloor
	ctrl.targetY = targetY
	ctrl.dwellRemaining = 0
	car:SetAttribute("ElevatorMoving", true)
	car:SetAttribute("ElevatorState", "Moving")
end

-- ── 공개 API ───────────────────────────────────────────────

function ElevatorService.start(remotes: Instance?)
	_ = remotes
	if not RunService:IsServer() then
		return
	end
	ensureLoops()
	for _, car in findCars() do
		if not controllers[car] then
			prepareCar(car)
		end
	end
end

-- 새로 스트리밍 인된 카를 다시 훑는다(멱등, 파괴된 카 자동 정리).
function ElevatorService.refresh()
	if not RunService:IsServer() then
		return
	end
	ensureLoops()
	for car in controllers do
		if car.Parent == nil then
			cleanupController(car)
		end
	end
	for _, car in findCars() do
		if not controllers[car] then
			prepareCar(car)
		end
	end
end

-- 모든 연결·상태 정리(누수 방지).
function ElevatorService.stop()
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	if playerRemovingConn then
		playerRemovingConn:Disconnect()
		playerRemovingConn = nil
	end
	for car, ctrl in controllers do
		if ctrl.promptConn then
			ctrl.promptConn:Disconnect()
			ctrl.promptConn = nil
		end
		if car.Parent ~= nil then
			car:SetAttribute("ElevatorMoving", false)
			car:SetAttribute("ElevatorState", "Idle")
		end
	end
	table.clear(controllers)
	table.clear(lastCallAt)
end

return ElevatorService
