--!strict
-- 롤러코스터 열차를 서버 시각에 맞춰 움직이고, 내가 타면 탑승 화면(Ride)을 켠다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Track = require(ReplicatedStorage.Shared.Coaster.Track)
local Ride = require(script.Ride)
local TrainSound = require(script.TrainSound)

local Coaster = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new

type CarRig = {
	parts: { BasePart },
	rest: { CFrame },
	bars: { [number]: boolean },
	seats: { Seat },
	seatRest: { [Seat]: CFrame }, -- 차 안에서 자리의 위치. 지을 때 한 번만 잰다
}
type TrainRig = { cars: { CarRig }, sound: TrainSound.Rig, s: number, speed: number, here: boolean }

local function rig(car: Instance, index: number): CarRig
	local base = Track.at(Track.DOCK - (index - 1) * Track.CAR_PITCH)
	local r: CarRig = { parts = {}, rest = {}, bars = {}, seats = {}, seatRest = {} }
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(r.parts, d)
			table.insert(r.rest, base:ToObjectSpace(d.CFrame))
			if d.Name == "LapBar" then
				r.bars[#r.parts] = true
			elseif d:IsA("Seat") then
				table.insert(r.seats, d)
				r.seatRest[d] = r.rest[#r.rest]
			end
		end
	end
	return r
end

-- 달릴 때 탄 사람의 팔: 내리막과 고리에서는 만세, 나머지는 손잡이
local function arms(seat: Seat, raise: number, clock: number)
	local hum = seat.Occupant
	local character = hum and hum.Parent
	if not character then
		return
	end
	for _, side in { "Left", "Right" } do
		local upper = character:FindFirstChild(side .. "UpperArm")
		local lower = character:FindFirstChild(side .. "LowerArm")
		local shoulder = upper and upper:FindFirstChild(side .. "Shoulder")
		local elbow = lower and lower:FindFirstChild(side .. "Elbow")
		local sway = math.sin(clock * 9 + (if side == "Left" then 0 else 1.7)) * 7 * raise
		local lean = if side == "Left" then -1 else 1
		if shoulder and shoulder:IsA("Motor6D") then
			shoulder.Transform = CFrame.Angles(
				math.rad(48 + 112 * raise + sway),
				0,
				math.rad(lean * (4 + 12 * raise))
			)
		end
		if elbow and elbow:IsA("Motor6D") then
			elbow.Transform = CFrame.Angles(math.rad(42 - 24 * raise), 0, 0)
		end
	end
end

function Coaster.start()
	local district = workspace:WaitForChild("District", 120)
	local model = district and district:WaitForChild("JeonghaExpress", 60)
	if not model then
		return
	end
	local trains: { TrainRig } = {}
	for k = 1, Track.TRAINS do
		local t = model:WaitForChild("Train_" .. k, 20) :: Instance
		local cars = {}
		for i = 1, Track.CARS do
			cars[i] = rig(t:WaitForChild("Car_" .. i, 20) :: Instance, i)
		end
		trains[k] = {
			cars = cars,
			sound = TrainSound.new(cars[2].parts[1]),
			s = 0,
			speed = 0,
			here = false,
		}
	end
	local info = model:FindFirstChild("NextTrain", true)
	local label = info and info:FindFirstChild("Text", true) :: TextLabel?

	local player = Players.LocalPlayer
	local moved: { BasePart }, to: { CFrame } = {}, {}
	local lapse = 0
	RunService:BindToRenderStep("CoasterTrains", Enum.RenderPriority.Camera.Value - 5, function(dt)
		local now = workspace:GetServerTimeNow()
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local mySeat = hum and hum.SeatPart
		table.clear(moved)
		table.clear(to)
		local eye = workspace.CurrentCamera.CFrame.Position
		for k, t in trains do
			local s, speed, here, clock = Track.train(k, now)
			local docked = here and t.here
			t.s, t.speed, t.here = s, speed, here
			TrainSound.update(t.sound, speed, here, clock, dt, eye)
			if docked and mySeat == nil then
				continue -- 역에 서 있는 동안은 움직일 것이 없다
			end
			-- 안전바: 출발 1.5초 전에 내려온다
			local open = if here then math.clamp((clock - 1.5) / 0.7, 0, 1) else 0
			for i, car in t.cars do
				local at = Track.at(s - (i - 1) * Track.CAR_PITCH)
				for n, part in car.parts do
					table.insert(moved, part)
					local rest = car.rest[n]
					if car.bars[n] and open > 0 then
						rest = rest * CFrame.new(V(0, 0.5, -0.18) * SPM * open)
					end
					table.insert(to, at * rest)
				end
				for _, seat in car.seats do
					if seat == mySeat then
						Ride.follow({
							s = s,
							car = i,
							speed = speed,
							here = here,
							clock = clock,
							seatRest = car.seatRest[seat],
						})
					end
				end
			end
		end
		if #moved > 0 then
			workspace:BulkMoveTo(moved, to, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if not (mySeat and mySeat:GetAttribute("CoasterSeat")) then
			Ride.stop()
		end
		lapse += dt
		if label and lapse > 0.5 then
			lapse = 0
			local k, left = Track.docked(now)
			label.Text = if k
				then string.format("탑승 중 · %d초 뒤 출발", math.ceil(left))
				else string.format("다음 열차 %d초", math.ceil(left))
		end
	end)
	RunService.PreSimulation:Connect(function()
		for _, t in trains do
			if t.here then
				continue
			end
			for i, car in t.cars do
				local at = Track.at(t.s - (i - 1) * Track.CAR_PITCH)
				local raise = math.clamp((-at.LookVector.Y - 0.25) * 3, 0, 1)
				if at.UpVector.Y < 0.3 then
					raise = 1
				end
				for _, seat in car.seats do
					arms(seat, raise, os.clock())
				end
			end
		end
	end)
end

return Coaster
