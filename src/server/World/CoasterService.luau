--!strict
-- 롤러코스터 태우기와 내리기. 열차 움직임은 서버 시각만으로 정해지므로(Shared.Coaster.Track)
-- 서버는 자리만 맡는다. 서버 쪽 열차는 늘 역에 서 있고, 달리는 모습은 각 클라이언트가 그린다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Track = require(ReplicatedStorage.Shared.Coaster.Track)

local CoasterService = {}

local PROMPT_REACH = 11
local CLOSE_BEFORE = 0.8 -- 떠나기 직전에는 태우지 않는다(초)

type Car = { [number]: Seat }

local function now(): number
	return workspace:GetServerTimeNow()
end

function CoasterService.start(district: Instance): number
	local model = district:FindFirstChild("JeonghaExpress")
	if not model then
		return 0
	end
	local cars: { [number]: { [number]: Car } } = {}
	local total = 0
	for k = 1, Track.TRAINS do
		cars[k] = {}
		local train = model:FindFirstChild("Train_" .. k)
		for i = 1, Track.CARS do
			local seats: Car = {}
			local car = train and train:FindFirstChild("Car_" .. i)
			for _, d in car and car:GetChildren() or {} do
				if d:IsA("Seat") then
					seats[d:GetAttribute("CoasterSeat") :: number] = d
					total += 1
				end
			end
			cars[k][i] = seats
		end
	end

	local satAt: { [Seat]: number } = {} -- 앉은 서버 시각
	local station = model:FindFirstChild("Station") :: Instance
	local boards: { [number]: BasePart } = {}
	local prompts: { ProximityPrompt } = {}

	local function out(character: Model, car: number)
		local spot = boards[car] and boards[car]:FindFirstChild("ExitSpot") :: Attachment?
		if spot and character.Parent then
			character:PivotTo(CFrame.new(spot.WorldPosition) * CFrame.Angles(0, math.rad(90), 0))
		end
	end

	-- 달리는 중에 자리에서 떨어지면 허공이 아니라 역으로 돌려보낸다
	for _, train in cars do
		for i, seats in train do
			for _, seat in seats do
				local sitting: Model? = nil
				seat:GetPropertyChangedSignal("Occupant"):Connect(function()
					local hum = seat.Occupant
					if hum then
						sitting = hum.Parent :: Model
						satAt[seat] = now()
						return
					end
					local left = sitting
					sitting = nil
					if left then
						task.defer(out, left, i)
					end
				end)
			end
		end
	end

	for _, p in station:GetChildren() do
		local index = p:GetAttribute("Car")
		if type(index) ~= "number" or not p:IsA("BasePart") then
			continue
		end
		boards[index] = p
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "CoasterPrompt"
		prompt.ObjectText = "정하 익스프레스"
		prompt.ActionText = "롤러코스터 타기"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = PROMPT_REACH
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Parent = p
		table.insert(prompts, prompt)
		prompt.Triggered:Connect(function(player: Player)
			local k, left = Track.docked(now())
			local character = player.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if not k or left < CLOSE_BEFORE or not hum or hum.Health <= 0 or hum.SeatPart then
				return
			end
			-- 고른 차부터, 차 있으면 다른 차의 빈자리
			for step = 0, Track.CARS - 1 do
				local car = cars[k][(index - 1 + step) % Track.CARS + 1]
				for n = 1, Track.SEATS do
					local seat = car[n]
					if seat and not seat.Occupant then
						seat:Sit(hum)
						return
					end
				end
			end
		end)
	end

	task.spawn(function()
		local last: number? = nil
		while model.Parent do
			local k, left = Track.docked(now())
			for _, prompt in prompts do
				prompt.Enabled = k ~= nil and left > CLOSE_BEFORE
			end
			if k and k ~= last then
				-- 막 들어온 열차의 손님을 내려 준다
				for _, seats in cars[k] do
					for _, seat in seats do
						local hum = seat.Occupant
						-- 도착한 뒤에 새로 탄 사람은 그대로 둔다
						local before = (satAt[seat] or 0) < now() - (Track.DWELL - left) - 1
						if hum and before then
							hum.Sit = false
							local weld = seat:FindFirstChild("SeatWeld")
							if weld then
								weld:Destroy()
							end
							local player = Players:GetPlayerFromCharacter(hum.Parent)
							if player then
								player:SetAttribute(
									"CoasterRides",
									(player:GetAttribute("CoasterRides") or 0) + 1
								)
							end
						end
					end
				end
			end
			last = k
			task.wait(0.2)
		end
	end)
	return total
end

return CoasterService
