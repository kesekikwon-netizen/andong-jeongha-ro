--!strict
-- 밤의 소리. 배경음과 효과음은 서로 다른 묶음(SoundGroup)이라 따로 줄이고 키운다.
-- 효과음은 미리 불러 둔 소리를 돌려 쓴다(새로 만들면 첫 소리가 늦거나 안 난다).
-- 음원은 APM, Pro Sound Effects 와 이미 쓰던 것만 쓴다.

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = {}

type Spec = {
	ids: { number },
	volume: number,
	pitch: number,
	cut: number?, -- 여기까지만 들려준다(초)
	far: number?,
	voices: number,
}

local BLOOP = { 9112751731, 9112751536, 9112751733, 9112751804, 9112751527, 9112751533 }
local SPECS: { [string]: Spec } = {
	-- 총소리: 등급마다 다르다
	shoot1 = { ids = BLOOP, volume = 0.9, pitch = 1.25, cut = 0.5, voices = 8 },
	shoot2 = {
		ids = { 9126089635, 9126089491, 9126090057, 9126090096 },
		volume = 0.5,
		pitch = 1.3,
		cut = 0.4,
		voices = 8,
	},
	shoot3 = {
		ids = { 9117942473, 9117940443, 9117941618 },
		volume = 0.9,
		pitch = 1.5,
		cut = 0.6,
		voices = 5,
	},
	shoot4 = { ids = { 9113218938 }, volume = 1.1, pitch = 1.9, cut = 1.1, voices = 4 },
	shoot5 = {
		ids = { 9119834849, 9119835016, 9119835019 },
		volume = 0.45,
		pitch = 1.25,
		cut = 0.4,
		voices = 8,
	},
	-- 별 무기
	shoot6 = {
		ids = { 9126089635, 9126089491, 9126090057, 9126090096 },
		volume = 0.5,
		pitch = 1.75,
		cut = 0.35,
		voices = 8,
	},
	shoot7 = { ids = { 9119834849, 9119835016 }, volume = 0.6, pitch = 1.9, cut = 0.3, voices = 6 },
	shoot8 = { ids = { 9113218938 }, volume = 0.8, pitch = 2.4, cut = 0.6, voices = 4 },
	shoot9 = { ids = { 9113218938 }, volume = 1, pitch = 1.5, cut = 1.3, voices = 4 },
	shoot10 = { ids = { 9119198150 }, volume = 0.9, pitch = 1.7, cut = 0.9, voices = 5 },
	zap = { ids = { 9119834849, 9119835019 }, volume = 0.6, pitch = 2.3, cut = 0.22, voices = 5 },
	-- 맞는 소리: 물 튀김 + 방울
	hit = {
		ids = { 9117942767, 9117940486, 9117940312, 9117940942 },
		volume = 1,
		pitch = 1.7,
		cut = 0.5,
		voices = 10,
	},
	tick = { ids = BLOOP, volume = 1, pitch = 1.7, cut = 0.4, voices = 8 },
	wall = { ids = { 9114175914, 9114176282 }, volume = 0.6, pitch = 1.3, cut = 0.5, voices = 6 },
	burst = { ids = { 9113218938 }, volume = 1.2, pitch = 1.5, cut = 1.6, far = 420, voices = 5 },
	pop = { ids = { 9125409840 }, volume = 1.3, pitch = 1.5, cut = 0.7, voices = 6 },
	sparkle = { ids = { 9114369623 }, volume = 0.7, pitch = 1.3, cut = 1.6, voices = 4 },
	pick = { ids = { 9126089814, 9126090055 }, volume = 0.9, pitch = 0.9, voices = 2 },
	float = { ids = { 9119198150 }, volume = 0.8, pitch = 1.1, voices = 5 },
	groan = { ids = { 9113787807 }, volume = 0.7, pitch = 1, voices = 4 },
	dash = { ids = { 9126229255 }, volume = 0.9, pitch = 1.2, cut = 0.7, voices = 3 },
	jump = { ids = { 9125648149 }, volume = 0.7, pitch = 1.3, cut = 0.8, voices = 3 },
	boom = { ids = { 9113218938 }, volume = 1.6, pitch = 1, cut = 4.5, far = 900, voices = 4 },
	glass = { ids = { 9119913393 }, volume = 0.9, pitch = 1, far = 420, voices = 3 },
	fall = { ids = { 9114447096 }, volume = 0.8, pitch = 0.9, far = 500, voices = 4 },
	rumble = { ids = { 9113222895 }, volume = 0.7, pitch = 0.8, cut = 7, voices = 1 },
}
local MUSIC = {
	dusk = { id = 1841134066, volume = 0.3 },
	night = { id = 1836289689, volume = 0.36 },
}

type Voice = { sound: Sound, spot: Attachment, turn: number }

local rack: Part
local voices: { [string]: { Voice } } = {}
local turn: { [string]: number } = {}
local music: { [string]: Sound } = {}
local groups: { [string]: SoundGroup } = {}

-- 크기 세 단계
local LEVELS = {
	music = { { "작게", 0.45 }, { "크게", 1 }, { "끔", 0 } },
	effects = { { "크게", 1.4 }, { "작게", 0.6 }, { "끔", 0 } },
}
local level = { music = 1, effects = 1 }

function Sounds.level(group: string): string
	return (LEVELS :: any)[group][(level :: any)[group]][1]
end

function Sounds.cycle(group: string): string
	local list = (LEVELS :: any)[group]
	local n = (level :: any)[group] % #list + 1
	(level :: any)[group] = n
	groups[group].Volume = list[n][2]
	return list[n][1]
end

local function fire(name: string, at: Vector3?, pitch: number?)
	local spec = SPECS[name]
	local list = voices[name]
	if not spec or not list then
		return
	end
	turn[name] = turn[name] % #list + 1
	local v = list[turn[name]]
	v.turn += 1
	local mine = v.turn
	local s = v.sound
	if at then
		v.spot.WorldPosition = at
		s.Parent = v.spot
	else
		s.Parent = SoundService
	end
	s.PlaybackSpeed = spec.pitch * (pitch or 1) * (0.96 + math.random() * 0.08)
	s.Volume = spec.volume
	s.TimePosition = 0
	s:Play()
	local cut = spec.cut
	if cut then
		task.delay(cut, function()
			if v.turn == mine then
				s:Stop()
			end
		end)
	end
end

function Sounds.here(name: string, pitch: number?)
	fire(name, nil, pitch)
end

function Sounds.at(name: string, p: Vector3, pitch: number?)
	fire(name, p, pitch)
end

function Sounds.music(name: string?, speed: number?)
	for key, s in music do
		local on = key == name
		if on and not s.IsPlaying then
			s.TimePosition = 0
			s:Play()
		end
		TweenService:Create(s, TweenInfo.new(2.5), {
			Volume = if on then (MUSIC :: any)[key].volume else 0,
			PlaybackSpeed = if on then speed or 1 else s.PlaybackSpeed,
		}):Play()
		if not on and s.IsPlaying then
			task.delay(2.6, function()
				if s.Volume < 0.01 then
					s:Stop()
				end
			end)
		end
	end
end

function Sounds.start()
	for key in LEVELS do
		local g = Instance.new("SoundGroup")
		g.Name = "Night_" .. key
		g.Volume = (LEVELS :: any)[key][1][2]
		g.Parent = SoundService
		groups[key] = g
	end
	rack = Instance.new("Part")
	rack.Name = "NightSounds"
	rack.Anchored = true
	rack.CanCollide = false
	rack.CanQuery = false
	rack.CanTouch = false
	rack.Transparency = 1
	rack.Size = Vector3.one
	rack.CFrame = CFrame.identity
	rack.Parent = workspace
	local all: { Instance } = {}
	for name, spec in SPECS do
		voices[name], turn[name] = {}, 0
		for i = 1, spec.voices do
			local spot = Instance.new("Attachment")
			spot.Parent = rack
			local s = Instance.new("Sound")
			s.Name = name
			s.SoundId = "rbxassetid://" .. spec.ids[(i - 1) % #spec.ids + 1]
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMinDistance = 22
			s.RollOffMaxDistance = spec.far or 300
			s.SoundGroup = groups.effects
			s.Parent = spot
			voices[name][i] = { sound = s, spot = spot, turn = 0 }
			table.insert(all, s)
		end
	end
	for key, spec in MUSIC do
		local s = Instance.new("Sound")
		s.Name = "Night_" .. key
		s.SoundId = "rbxassetid://" .. spec.id
		s.Looped = true
		s.Volume = 0
		s.SoundGroup = groups.music
		s.Parent = SoundService
		music[key] = s
		table.insert(all, s)
	end
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, all)
	end)
end

return Sounds
