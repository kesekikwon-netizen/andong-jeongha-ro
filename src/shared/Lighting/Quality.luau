--!strict
-- 기기 성능·품질 스위치 (클라이언트/서버 공용).
--
-- 우선순위:
--   1. workspace 속성 LifeQuality ("high" | "medium" | "low")
--   2. Quality.set(tier) 수동 지정
--   3. 자동 판정: PreferredInput (터치 기기는 medium 시작, 키보드/게임패드는 high 시작) +
--      클라이언트 프레임 타임 이동 평균이 임계치를 넘으면 자동으로 한 단계 낮춘다.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

export type Tier = "high" | "medium" | "low"

export type Limits = {
	tier: Tier,
	maxCars: number,
	maxPedestrians: number,
	carAnimDistM: number,
	pedAnimDistM: number,
	pedShadowDistM: number,
	maxAudioEmitters: number,
	ambientWires: boolean,
	clouds: boolean,
	dof: boolean,
	sunRays: boolean,
	nightFillLights: number,
	lampLightDistM: number,
	maxActiveLamps: number,
	shopBreathMax: number,
	wetRoadSheen: boolean,
	envSpecularScale: number,
	shadowSoftnessScale: number,
}

local LIMITS: { [Tier]: Limits } = {
	high = {
		tier = "high",
		maxCars = 56,
		maxPedestrians = 56,
		carAnimDistM = 170,
		pedAnimDistM = 135,
		pedShadowDistM = 35,
		maxAudioEmitters = 24,
		ambientWires = true,
		clouds = true,
		dof = true,
		sunRays = true,
		nightFillLights = 42,
		lampLightDistM = 95,
		maxActiveLamps = 68,
		shopBreathMax = 6,
		wetRoadSheen = true,
		envSpecularScale = 1.0,
		shadowSoftnessScale = 1.0,
	},
	medium = {
		tier = "medium",
		maxCars = 34,
		maxPedestrians = 34,
		carAnimDistM = 120,
		pedAnimDistM = 95,
		pedShadowDistM = 0,
		maxAudioEmitters = 14,
		ambientWires = true,
		clouds = true,
		dof = false,
		sunRays = true,
		nightFillLights = 24,
		lampLightDistM = 70,
		maxActiveLamps = 40,
		shopBreathMax = 2,
		wetRoadSheen = true,
		envSpecularScale = 0.85,
		shadowSoftnessScale = 1.0,
	},
	low = {
		tier = "low",
		maxCars = 18,
		maxPedestrians = 18,
		carAnimDistM = 85,
		pedAnimDistM = 70,
		pedShadowDistM = 0,
		maxAudioEmitters = 8,
		ambientWires = false,
		clouds = false,
		dof = false,
		sunRays = false,
		nightFillLights = 10,
		lampLightDistM = 48,
		maxActiveLamps = 20,
		shopBreathMax = 0,
		wetRoadSheen = false,
		envSpecularScale = 0.5,
		shadowSoftnessScale = 0.7,
	},
}

local Quality = {}

local function normalizeTier(v: unknown): Tier?
	if v == "high" or v == "medium" or v == "low" then
		return v :: Tier
	end
	return nil
end

local function detectInitialTier(): Tier
	if not RunService:IsClient() then
		return "high"
	end
	local okPref, pref = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if okPref and pref ~= nil then
		local okTouch, touchEnum = pcall(function()
			return (Enum :: any).PreferredInput.Touch
		end)
		if okTouch and pref == touchEnum then
			return "medium"
		end
		return "high"
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "medium"
	end
	return "high"
end

local autoTier: Tier = detectInitialTier()
local manualTier: Tier? = nil
local currentTier: Tier = autoTier
local listeners: { (Tier, Limits) -> () } = {}
local monitorStarted = false

local function computeEffective(): Tier
	local attr = normalizeTier(workspace:GetAttribute("LifeQuality"))
	if attr then
		return attr
	end
	if manualTier then
		return manualTier
	end
	return autoTier
end

local function notifyIfChanged()
	local nextTier = computeEffective()
	if nextTier ~= currentTier then
		currentTier = nextTier
		local lim = LIMITS[currentTier]
		for _, fn in listeners do
			task.spawn(fn, currentTier, lim)
		end
	end
end

function Quality.get(): Tier
	local eff = computeEffective()
	if eff ~= currentTier then
		currentTier = eff
	end
	return currentTier
end

function Quality.limits(tier: Tier?): Limits
	local t = tier or Quality.get()
	return LIMITS[t] or LIMITS.high
end

function Quality.set(tier: Tier | "auto")
	if tier == "auto" then
		manualTier = nil
	else
		manualTier = normalizeTier(tier)
	end
	notifyIfChanged()
end

function Quality.onChanged(fn: (Tier, Limits) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local idx = table.find(listeners, fn)
		if idx then
			table.remove(listeners, idx)
		end
	end
end

local monitorConns: { RBXScriptConnection } = {}

-- 클라이언트 프레임 타임 감시: 6초 연속 저프레임(평균 >38ms)이면 자동 단계 하향,
-- 충분히 여유(평균 <18ms 14초)면 초기 자동 단계까지 복귀.
function Quality.startMonitor()
	if monitorStarted or not RunService:IsClient() then
		return
	end
	monitorStarted = true

	local baseTier = detectInitialTier()
	autoTier = baseTier
	notifyIfChanged()

	table.insert(
		monitorConns,
		workspace:GetAttributeChangedSignal("LifeQuality"):Connect(notifyIfChanged)
	)

	local avgDt = 1 / 60
	local slowAcc = 0
	local fastAcc = 0
	table.insert(
		monitorConns,
		RunService.Heartbeat:Connect(function(dt: number)
			local clamped = math.clamp(dt, 0.004, 0.2)
			avgDt = avgDt * 0.95 + clamped * 0.05
			if avgDt > 0.038 then
				slowAcc += dt
				fastAcc = 0
				if slowAcc >= 6 then
					slowAcc = 0
					if autoTier == "high" then
						autoTier = "medium"
						notifyIfChanged()
					elseif autoTier == "medium" then
						autoTier = "low"
						notifyIfChanged()
					end
				end
			elseif avgDt < 0.018 then
				fastAcc += dt
				slowAcc = 0
				if fastAcc >= 14 and autoTier ~= baseTier then
					fastAcc = 0
					if autoTier == "low" then
						autoTier = "medium"
						notifyIfChanged()
					elseif autoTier == "medium" and baseTier == "high" then
						autoTier = "high"
						notifyIfChanged()
					end
				end
			else
				slowAcc = math.max(0, slowAcc - dt * 0.5)
				fastAcc = math.max(0, fastAcc - dt * 0.5)
			end
		end)
	)
end

function Quality.stopMonitor()
	if not monitorStarted then
		return
	end
	monitorStarted = false
	for _, c in monitorConns do
		c:Disconnect()
	end
	table.clear(monitorConns)
end

return Quality
