--!strict
-- 달리는 열차가 밖에서 들리는 소리(3D). 탄 사람의 소리는 Ride 가 따로 낸다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Audio.Catalog)

local TrainSound = {}

export type Rig = {
	rail: Sound,
	chain: Sound,
	hiss: Sound,
	scream: Sound,
	last: number,
	here: boolean,
}

local function sound(parent: Instance, key: string, reach: number): Sound
	local e = (Catalog.SOURCES :: any)[key]
	local s = Instance.new("Sound")
	s.Name = key
	s.SoundId = e.id
	s.Looped = e.looped
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 18
	s.RollOffMaxDistance = reach
	s.Parent = parent
	return s
end

function TrainSound.new(part: BasePart): Rig
	return {
		rail = sound(part, "coasterRail", 420),
		chain = sound(part, "coasterChain", 220),
		hiss = sound(part, "coasterHiss", 160),
		scream = sound(part, "coasterCrowdA", 420),
		last = 0,
		here = true,
	}
end

local function run(s: Sound, volume: number)
	s.Volume = volume
	if volume > 0.01 and not s.IsPlaying then
		s:Play()
	elseif volume <= 0.01 and s.IsPlaying and s.Looped then
		s:Stop()
	end
end

function TrainSound.update(
	r: Rig,
	speed: number,
	here: boolean,
	_clock: number,
	_dt: number,
	eye: Vector3
)
	local near = ((r.rail.Parent :: BasePart).Position - eye).Magnitude < 480
	run(r.rail, if near and not here then math.clamp(speed / 30, 0.08, 1) * 0.9 else 0)
	r.rail.PlaybackSpeed = 0.62 + speed / 48
	local lifting = not here and speed > 5.5 and speed < 6.8
	run(r.chain, if near and lifting then 0.5 else 0)
	if here and not r.here and near then
		r.hiss.Volume = 0.6
		r.hiss:Play()
	end
	if near and speed > 24 and r.last <= 24 then
		r.scream.Volume = 0.55
		r.scream:Play()
	end
	r.last, r.here = speed, here
end

return TrainSound
