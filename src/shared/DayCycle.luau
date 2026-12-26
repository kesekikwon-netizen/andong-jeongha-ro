--!strict
-- 낮·밤 순환. 서버가 서버 시각(workspace:GetServerTimeNow)으로 Lighting.ClockTime 을 정한다.
-- Lighting 은 서버에서 복제되므로 모든 플레이어가 같은 시각을 본다. 하루 길이는 Config.DayLengthMinutes.
--
-- 오버라이드(캡처·QA 용):
--   - workspace 속성 ClockOverride (숫자, 0..24) → 그 시각에 고정
--   - workspace 속성 TimePreset ("dawn"|"morning"|"afternoon"|"dusk"|"night") → 해당 대표 시각에 고정

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Presets = require(script.Parent.Lighting.Presets)

local DayCycle = {}

DayCycle.NIGHT_ON = 17.8 -- 시, 이 시각부터 가로등·창문·간판 조명이 켜지기 시작한다
DayCycle.NIGHT_OFF = 6.3 -- 시, 이 시각에 꺼진다
DayCycle.PRESET_HOURS = Presets.NAMED_HOURS

function DayCycle.isNight(clock: number): boolean
	local c = clock % 24
	return c >= DayCycle.NIGHT_ON or c < DayCycle.NIGHT_OFF
end

-- 부드러운 야간 계수: 0 = 완전 낮, 1 = 완전 밤.
-- 17:36~19:00 점진 점등, 05:30~06:45 점진 소등.
function DayCycle.nightFactor(clock: number): number
	local c = clock % 24
	if c >= 19.0 or c < 5.5 then
		return 1
	elseif c >= 17.6 then
		local t = (c - 17.6) / 1.4
		return t * t * (3 - 2 * t)
	elseif c < 6.75 then
		local t = 1 - (c - 5.5) / 1.25
		return t * t * (3 - 2 * t)
	end
	return 0
end

function DayCycle.periodName(clock: number): "dawn" | "morning" | "afternoon" | "dusk" | "night"
	local c = clock % 24
	if c >= 5.0 and c < 7.2 then
		return "dawn"
	elseif c >= 7.2 and c < 11.5 then
		return "morning"
	elseif c >= 11.5 and c < 17.0 then
		return "afternoon"
	elseif c >= 17.0 and c < 19.5 then
		return "dusk"
	end
	return "night"
end

-- 한국 초등학교 일과 구간 (학교 종·아이들 소리·보행자 밀도에 사용)
function DayCycle.schoolPhase(
	clock: number
): "arrival" | "class" | "lunch" | "dismissal" | "afterschool" | "closed"
	local c = clock % 24
	if c >= 8.0 and c < 9.0 then
		return "arrival"
	elseif c >= 12.0 and c < 13.2 then
		return "lunch"
	elseif c >= 14.3 and c < 15.8 then
		return "dismissal"
	elseif c >= 9.0 and c < 14.3 then
		return "class"
	elseif c >= 15.8 and c < 17.8 then
		return "afterschool"
	end
	return "closed"
end

function DayCycle.clockAt(serverTime: number): number
	local day = Config.DayLengthMinutes * 60
	return (Config.DayStartHour + (serverTime % day) / day * 24) % 24
end

function DayCycle.resolveClock(serverTime: number): number
	local override = workspace:GetAttribute("ClockOverride")
	if type(override) == "number" then
		return override % 24
	end
	local preset = workspace:GetAttribute("TimePreset")
	if type(preset) == "string" then
		local h = Presets.NAMED_HOURS[preset]
		if h then
			return h
		end
	end
	return DayCycle.clockAt(serverTime)
end

local DAY_AMBIENT = Color3.fromRGB(118, 122, 130)
local NIGHT_AMBIENT = Color3.fromRGB(54, 60, 76)
local DAY_OUTDOOR = Color3.fromRGB(170, 180, 198)
local NIGHT_OUTDOOR = Color3.fromRGB(70, 80, 102)

local started = false

function DayCycle.startServer()
	if started or not RunService:IsServer() then
		return
	end
	started = true
	pcall(Presets.setupBase)

	local acc = 1
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		local clock = DayCycle.resolveClock(workspace:GetServerTimeNow())
		Lighting.ClockTime = clock
		local okPreset = pcall(Presets.apply, clock)
		if not okPreset then
			local n = DayCycle.nightFactor(clock)
			Lighting.Ambient = DAY_AMBIENT:Lerp(NIGHT_AMBIENT, n)
			Lighting.OutdoorAmbient = DAY_OUTDOOR:Lerp(NIGHT_OUTDOOR, n)
		end
	end)
end

return DayCycle
