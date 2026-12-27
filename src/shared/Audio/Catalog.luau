--!strict
-- 안동 정하동 Audio API 음원 카탈로그 및 시간대·표면 규칙.
-- 출처 원칙 (verdict_life_1):
--   오직 공식 검증 라이브러리(ProSoundEffects, Roblox Creator Store Free)와 Roblox 엔진 내장 음원만 사용.
--   출처 불명 사용자 업로드·타 게임 리핑 음원 전면 배제.
-- 상세 출처·라이선스·Studio 검증 기록: docs/scene1/audio_sources_life.md

local Catalog = {}

export type SourceEntry = {
	id: string,
	name: string,
	creator: string,
	license: string,
	url: string,
	verifiedDate: string,
	durationSec: number,
	looped: boolean,
	baseVolume: number,
	clipWindowSec: number?, -- 원샷 발소리 재생 길이 상한(긴 루프에서 짧게 컷할 때)
	playbackPitch: number?, -- 기본 피치 배율
	eqLowDb: number?,
	eqMidDb: number?,
	eqHighDb: number?,
}

export type SurfaceKind = "paving" | "dirt" | "grass" | "wood" | "metal"

Catalog.SOURCES = {
	-- 롤러코스터
	coasterRail = {
		id = "rbxassetid://9118695526",
		name = "Roller Coaster 2 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9118695526",
		verifiedDate = "2026-12-27",
		durationSec = 23.0,
		looped = true,
		baseVolume = 0.8,
	},
	coasterChain = {
		id = "rbxassetid://9118044949",
		name = "Ratchet Wrench Gear Winding 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9118044949",
		verifiedDate = "2026-12-27",
		durationSec = 12.0,
		looped = true,
		baseVolume = 0.5,
	},
	coasterWind = {
		id = "rbxassetid://9125742262",
		name = "Plasma Trails Constant Airy Whooshing Windy (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9125742262",
		verifiedDate = "2026-12-27",
		durationSec = 33.0,
		looped = true,
		baseVolume = 0.7,
	},
	coasterRumble = {
		id = "rbxassetid://9118747824",
		name = "Rumble Constant Roar Energy Building 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9118747824",
		verifiedDate = "2026-12-27",
		durationSec = 27.0,
		looped = true,
		baseVolume = 0.5,
	},
	coasterHiss = {
		id = "rbxassetid://9114808843",
		name = "Hiss Clunk Air Releases Mechanical 3 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114808843",
		verifiedDate = "2026-12-27",
		durationSec = 4.0,
		looped = false,
		baseVolume = 0.6,
	},
	coasterLaunch = {
		id = "rbxassetid://9125648149",
		name = "Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9125648149",
		verifiedDate = "2026-12-27",
		durationSec = 1.0,
		looped = false,
		baseVolume = 0.8,
	},
	coasterPassA = {
		id = "rbxassetid://9114373678",
		name = "Fast Pass By Airy Whooshes Windy 4 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114373678",
		verifiedDate = "2026-12-27",
		durationSec = 1.0,
		looped = false,
		baseVolume = 0.7,
	},
	coasterPassB = {
		id = "rbxassetid://9114374050",
		name = "Fast Pass By Airy Whooshes Windy 10 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114374050",
		verifiedDate = "2026-12-27",
		durationSec = 2.0,
		looped = false,
		baseVolume = 0.7,
	},
	coasterCrowdA = {
		id = "rbxassetid://9114015257",
		name = "Crowd Whoops And Screams 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114015257",
		verifiedDate = "2026-12-27",
		durationSec = 4.0,
		looped = false,
		baseVolume = 0.6,
	},
	coasterCrowdB = {
		id = "rbxassetid://9114015329",
		name = "Crowd Whoops And Screams 3 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114015329",
		verifiedDate = "2026-12-27",
		durationSec = 5.0,
		looped = false,
		baseVolume = 0.6,
	},
	coasterCrowdC = {
		id = "rbxassetid://9114015479",
		name = "Crowd Whoops And Screams 6 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114015479",
		verifiedDate = "2026-12-27",
		durationSec = 4.0,
		looped = false,
		baseVolume = 0.6,
	},
	streetQuiet = {
		id = "rbxassetid://9117064941",
		name = "Neighborhood Quiet Suburbs Happy Birds 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9117064941",
		verifiedDate = "2026-12-26",
		durationSec = 115.5,
		looped = true,
		baseVolume = 0.22,
	},
	birdsMorning = {
		id = "rbxassetid://9116970949",
		name = "Morning Forest Birds 6 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9116970949",
		verifiedDate = "2026-12-26",
		durationSec = 75.2,
		looped = true,
		baseVolume = 0.16,
	},
	nightCrickets = {
		id = "rbxassetid://9112765439",
		name = "Crickets Varispeed 2 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9112765439",
		verifiedDate = "2026-12-26",
		durationSec = 51.0,
		looped = true,
		baseVolume = 0.15,
	},
	windLeaves = {
		id = "rbxassetid://9116258071",
		name = "Leaves Rustle Wind Blowing Through Trees 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9116258071",
		verifiedDate = "2026-12-26",
		durationSec = 75.8,
		looped = true,
		baseVolume = 0.14,
	},
	farTraffic = {
		id = "rbxassetid://9112771906",
		name = "Distant Traffic 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9112771906",
		verifiedDate = "2026-12-26",
		durationSec = 27.0,
		looped = true,
		baseVolume = 0.16,
	},
	wireHum = {
		id = "rbxassetid://9112889082",
		name = "Transformer Hum 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9112889082",
		verifiedDate = "2026-12-26",
		durationSec = 36.0,
		looped = true,
		baseVolume = 0.08,
	},
	shopDoorBell = {
		id = "rbxassetid://9119081659",
		name = "Shop Door Bell Small Ceramic Teapot 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9119081659",
		verifiedDate = "2026-12-26",
		durationSec = 4.4,
		looped = false,
		baseVolume = 0.28,
	},
	shopDoorChime = {
		id = "rbxassetid://9125491820",
		name = "Door Chimes Various Tone Sequences Door Bell 12 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9125491820",
		verifiedDate = "2026-12-26",
		durationSec = 4.9,
		looped = false,
		baseVolume = 0.24,
	},
	schoolBell = {
		id = "rbxassetid://9118780128",
		name = "School Bell Exterior Junior High 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9118780128",
		verifiedDate = "2026-12-26",
		durationSec = 32.8,
		looped = false,
		baseVolume = 0.34,
	},
	schoolKids = {
		id = "rbxassetid://9114295858",
		name = "Elementary School Playground 2 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114295858",
		verifiedDate = "2026-12-26",
		durationSec = 45.2,
		looped = true,
		baseVolume = 0.24,
	},
	-- 발소리: ProSoundEffects 공식 라이브러리 + Roblox 내장 음원만 사용 (사용자 업로드 0건)
	stepPavingA = {
		id = "rbxassetid://9114523629",
		name = "Foot Stomp 7 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114523629",
		verifiedDate = "2026-12-26",
		durationSec = 0.9,
		looped = false,
		baseVolume = 0.22,
		clipWindowSec = 0.22,
		playbackPitch = 1.22,
		eqLowDb = -4,
		eqMidDb = 2,
		eqHighDb = 3,
	},
	stepPavingB = {
		id = "rbxassetid://9114523345",
		name = "Foot Stomp 3 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9114523345",
		verifiedDate = "2026-12-26",
		durationSec = 0.9,
		looped = false,
		baseVolume = 0.22,
		clipWindowSec = 0.22,
		playbackPitch = 1.18,
		eqLowDb = -4,
		eqMidDb = 1,
		eqHighDb = 2,
	},
	stepDirtA = {
		id = "rbxassetid://9118686853",
		name = "Rocks Dirt Impacts In Ground 30 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9118686853",
		verifiedDate = "2026-12-26",
		durationSec = 0.5,
		looped = false,
		baseVolume = 0.22,
		clipWindowSec = 0.24,
		playbackPitch = 1.15,
		eqLowDb = -2,
		eqMidDb = 0,
		eqHighDb = 1,
	},
	stepGrassA = {
		id = "rbxassetid://9116258071",
		name = "Leaves Rustle Wind Blowing Through Trees 1 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9116258071",
		verifiedDate = "2026-12-26",
		durationSec = 75.8,
		looped = false,
		baseVolume = 0.24,
		clipWindowSec = 0.2,
		playbackPitch = 1.35,
		eqLowDb = -8,
		eqMidDb = 1,
		eqHighDb = 4,
	},
	stepWoodA = {
		id = "rbxassetid://9126267420",
		name = "Wood Hit Giant Wood Beam Dull Thuds Knocks 11 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9126267420",
		verifiedDate = "2026-12-26",
		durationSec = 0.9,
		looped = false,
		baseVolume = 0.2,
		clipWindowSec = 0.2,
		playbackPitch = 1.45,
		eqLowDb = -6,
		eqMidDb = 3,
		eqHighDb = 0,
	},
	stepWoodB = {
		id = "rbxassetid://9126267607",
		name = "Wood Hit Giant Wood Beam Dull Thuds Knocks 12 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9126267607",
		verifiedDate = "2026-12-26",
		durationSec = 0.8,
		looped = false,
		baseVolume = 0.2,
		clipWindowSec = 0.2,
		playbackPitch = 1.4,
		eqLowDb = -6,
		eqMidDb = 2,
		eqHighDb = 0,
	},
	stepMetalA = {
		id = "rbxassetid://9119915468",
		name = "Tap Dance Metal Taps 2 (SFX)",
		creator = "ProSoundEffects",
		license = "Roblox Creator Store Free (Pro Sound Effects)",
		url = "https://create.roblox.com/store/asset/9119915468",
		verifiedDate = "2026-12-26",
		durationSec = 3.2,
		looped = false,
		baseVolume = 0.2,
		clipWindowSec = 0.16,
		playbackPitch = 0.95,
		eqLowDb = -5,
		eqMidDb = 2,
		eqHighDb = 4,
	},
	stepFallback = {
		id = "rbxasset://sounds/action_footsteps_plastic.mp3",
		name = "Roblox Built-in Footstep",
		creator = "Roblox",
		license = "Roblox Engine Built-in",
		url = "rbxasset://sounds/action_footsteps_plastic.mp3",
		verifiedDate = "2026-12-26",
		durationSec = 0.5,
		looped = false,
		baseVolume = 0.18,
		clipWindowSec = 0.22,
		playbackPitch = 1.0,
	},
} :: { [string]: SourceEntry }

Catalog.SURFACE_STEPS = {
	paving = { "stepPavingA", "stepPavingB" },
	dirt = { "stepDirtA" },
	grass = { "stepGrassA" },
	wood = { "stepWoodA", "stepWoodB" },
	metal = { "stepMetalA" },
} :: { [SurfaceKind]: { string } }

-- 한국 초등학교 종 시각(게임 ClockTime 기준, 시)
Catalog.SCHOOL_BELL_HOURS = {
	8.67, -- 08:40 등교 예비종
	9.0, -- 09:00 1교시 시작
	9.67, -- 09:40 1교시 끝
	10.5, -- 10:30 2교시 끝
	11.33, -- 11:20 3교시 끝
	12.17, -- 12:10 점심시간 시작
	13.0, -- 13:00 5교시 시작
	13.83, -- 13:50 5교시 끝
	14.67, -- 14:40 하교 종
	15.5, -- 15:30 방과후 종
}

function Catalog.classifySurface(material: Enum.Material, indoor: boolean): SurfaceKind
	if
		material == Enum.Material.Metal
		or material == Enum.Material.DiamondPlate
		or material == Enum.Material.CorrodedMetal
	then
		return "metal"
	end
	if material == Enum.Material.Grass or material == Enum.Material.LeafyGrass then
		return "grass"
	end
	if
		material == Enum.Material.Ground
		or material == Enum.Material.Sand
		or material == Enum.Material.Mud
		or material == Enum.Material.Pebble
		or material == Enum.Material.Salt
	then
		return "dirt"
	end
	if
		material == Enum.Material.Wood
		or material == Enum.Material.WoodPlanks
		or (
			indoor
			and (material == Enum.Material.SmoothPlastic or material == Enum.Material.Plastic)
		)
	then
		return "wood"
	end
	return "paving"
end

function Catalog.mixAt(clock: number): {
	street: number,
	birds: number,
	crickets: number,
	farTraffic: number,
	schoolKids: number,
	wind: number,
}
	local c = clock % 24
	local isDay = c >= 6.0 and c < 19.0
	local birds = 0
	if c >= 5.5 and c < 10.0 then
		birds = 1.0
	elseif c >= 10.0 and c < 17.5 then
		birds = 0.55
	elseif c >= 17.5 and c < 19.0 then
		birds = math.max(0, 1 - (c - 17.5) / 1.5) * 0.45
	end

	local crickets = 0
	if c >= 20.0 or c < 5.0 then
		crickets = 1.0
	elseif c >= 18.2 then
		crickets = (c - 18.2) / 1.8
	elseif c < 6.2 then
		crickets = 1 - (c - 5.0) / 1.2
	end

	local farTraffic = 0.35
	if c >= 7.5 and c < 9.5 then
		farTraffic = 0.95
	elseif c >= 9.5 and c < 17.0 then
		farTraffic = 0.72
	elseif c >= 17.0 and c < 20.0 then
		farTraffic = 0.9
	elseif c >= 20.0 and c < 22.5 then
		farTraffic = 0.55
	end

	local schoolKids = 0
	if c >= 8.15 and c < 9.0 then
		schoolKids = 0.72
	elseif c >= 12.1 and c < 13.05 then
		schoolKids = 0.95
	elseif c >= 14.3 and c < 15.8 then
		schoolKids = 0.85
	elseif c >= 15.8 and c < 16.8 then
		schoolKids = 0.38
	end

	return {
		street = if isDay then 0.88 else 0.32,
		birds = birds,
		crickets = crickets,
		farTraffic = farTraffic,
		schoolKids = schoolKids,
		wind = 0.65,
	}
end

return Catalog
