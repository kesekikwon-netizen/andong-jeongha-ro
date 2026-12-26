--!strict
-- Roblox 최신 Audio API 배선 유틸리티 (AudioPlayer · AudioEmitter · AudioListener · AudioFader ·
-- AudioEqualizer · AudioReverb · AudioDeviceOutput · Wire).
-- 구식 Sound / SoundGroup / SoundEffect 는 전혀 사용하지 않는다.
-- 참고: https://create.roblox.com/docs/audio/objects.md

local SoundService = game:GetService("SoundService")

local SoundGraph = {}

export type Bus = {
	name: string,
	fader: AudioFader,
	eq: AudioEqualizer?,
	reverb: AudioReverb?,
}

export type SpatialNode = {
	anchor: BasePart,
	player: AudioPlayer,
	emitter: AudioEmitter,
	wire: Wire,
}

function SoundGraph.wire(source: Instance, target: Instance, parent: Instance?): Wire
	local w = Instance.new("Wire")
	w.SourceInstance = source
	w.TargetInstance = target
	w.Parent = parent or target
	return w
end

-- 3D 리스너 보장: 카메라 기준 기본 리스너(DefaultListenerLocation = Camera) 사용,
-- 미지원 환경이면 Camera 에 AudioListener + AudioDeviceOutput 을 직접 배선한다.
function SoundGraph.ensureListener(root: Instance): AudioDeviceOutput
	local okLoc = pcall(function()
		(SoundService :: any).DefaultListenerLocation = Enum.ListenerLocation.Camera
	end)
	local existingOut = SoundService:FindFirstChildOfClass("AudioDeviceOutput")
	if existingOut then
		return existingOut
	end
	local out = Instance.new("AudioDeviceOutput")
	out.Name = "RoAudioOutput"
	out.Parent = SoundService

	if not okLoc then
		local cam = workspace.CurrentCamera
		if cam and not cam:FindFirstChildOfClass("AudioListener") then
			local listener = Instance.new("AudioListener")
			listener.Name = "RoAudioListener"
			listener.Parent = cam
			SoundGraph.wire(listener, out, root)
		end
	end
	return out
end

-- 2D 버스 생성: [입력들] → AudioFader → (선택 AudioEqualizer) → (선택 AudioReverb) → target
function SoundGraph.createBus(
	parent: Instance,
	name: string,
	target: Instance,
	opts: { withEq: boolean?, withReverb: boolean?, volume: number? }?
): Bus
	local fader = Instance.new("AudioFader")
	fader.Name = name .. "_Fader"
	fader.Volume = if opts and opts.volume ~= nil then opts.volume else 1
	fader.Parent = parent

	local tail: Instance = fader
	local eq: AudioEqualizer? = nil
	local reverb: AudioReverb? = nil

	if opts and opts.withEq then
		local e = Instance.new("AudioEqualizer")
		e.Name = name .. "_EQ"
		e.LowGain = 0
		e.MidGain = 0
		e.HighGain = 0
		e.Parent = parent
		SoundGraph.wire(tail, e, parent)
		tail = e
		eq = e
	end

	if opts and opts.withReverb then
		local r = Instance.new("AudioReverb")
		r.Name = name .. "_Reverb"
		r.WetLevel = -80
		r.DryLevel = 0
		r.DecayTime = 0.8
		r.Parent = parent
		SoundGraph.wire(tail, r, parent)
		tail = r
		reverb = r
	end

	SoundGraph.wire(tail, target, parent)
	return {
		name = name,
		fader = fader,
		eq = eq,
		reverb = reverb,
	}
end

-- 2D AudioPlayer 생성 + 버스에 Wire 연결 (Asset 속성 사용, deprecated AssetId 미사용)
function SoundGraph.createPlayer2D(
	parent: Instance,
	name: string,
	asset: string,
	target: Instance,
	opts: { looping: boolean?, volume: number?, playbackSpeed: number? }?
): (AudioPlayer, Wire)
	local p = Instance.new("AudioPlayer")
	p.Name = name
	p.Asset = asset
	p.Looping = if opts and opts.looping ~= nil then opts.looping else false
	p.Volume = if opts and opts.volume ~= nil then opts.volume else 0
	p.PlaybackSpeed = if opts and opts.playbackSpeed ~= nil then opts.playbackSpeed else 1
	p.AutoLoad = true
	p.Parent = parent
	local w = SoundGraph.wire(p, target, p)
	return p, w
end

-- 3D 거리 감쇠 설정: DistanceAttenuationMode.InverseTapered + Bounds 우선, 미지원 시 Custom 커브 폴백
function SoundGraph.configureEmitterRange(emitter: AudioEmitter, minStuds: number, maxStuds: number)
	local okMode = pcall(function()
		emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
		emitter.DistanceAttenuationBounds = NumberRange.new(minStuds, maxStuds)
	end)
	if not okMode then
		local mid = minStuds + (maxStuds - minStuds) * 0.45
		pcall(function()
			emitter:SetDistanceAttenuation({
				[minStuds] = 1,
				[mid] = 0.35,
				[maxStuds] = 0,
			})
		end)
	end
end

-- 3D 공간 음원 노드 생성 (투명 앵커 파트 + AudioPlayer → Wire → AudioEmitter)
function SoundGraph.createSpatialNode(
	parent: Instance,
	name: string,
	positionStuds: Vector3,
	asset: string,
	minStuds: number,
	maxStuds: number,
	opts: {
		looping: boolean?,
		volume: number?,
		playbackSpeed: number?,
	}?
): SpatialNode
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = positionStuds
	anchor.Parent = parent

	local player = Instance.new("AudioPlayer")
	player.Name = "Player"
	player.Asset = asset
	player.Looping = if opts and opts.looping ~= nil then opts.looping else true
	player.Volume = if opts and opts.volume ~= nil then opts.volume else 0
	player.PlaybackSpeed = if opts and opts.playbackSpeed ~= nil then opts.playbackSpeed else 1
	player.AutoLoad = true
	player.Parent = anchor

	local emitter = Instance.new("AudioEmitter")
	emitter.Name = "Emitter"
	SoundGraph.configureEmitterRange(emitter, minStuds, maxStuds)
	emitter.Parent = anchor

	local wire = SoundGraph.wire(player, emitter, anchor)

	return {
		anchor = anchor,
		player = player,
		emitter = emitter,
		wire = wire,
	}
end

return SoundGraph
