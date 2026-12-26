--!strict
-- 보행자 R15 Animation Graph + Animator 컨트롤러.
--
-- 기능:
--   1. Animation Graph 에셋(workspace 속성 PedestrianAnimGraphId 또는
--      ReplicatedStorage.AnimGraphs.PedestrianGraph)이 구성되어 있으면
--      Animator:LoadAnimation + AnimationTrack:SetParameter(파라미터 5개 <= 8)로 구동.
--   2. 미구성/오프라인 시 Roblox 공식 R15 기본 애니메이션 ID(walk/idle/wave/talk)를
--      Animator:LoadAnimation 전용으로 로드하고 상태 간 부드러운 페이드 블렌딩 수행.
--   3. 발 미끄러짐(foot sliding) 방지: speedRatio = actualSpeedMps / (BASE_WALK_MPS * heightScale)
--      로 보행 트랙 속도를 지상 이동 속도에 정확히 동기화.
--   4. 핫 패스(update) 테이블·클로저 할당 0건, epsilon 변경 감지, 명시적 pause/destroy 지원.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimGraph = {}

export type AnimState = "walk" | "wait" | "look_around" | "talk" | "wave" | "shop_idle"
export type Mode = "graph" | "r15"

-- 표준 R15 보행 주기(scale = 1.0) 기준 보행 속도(m/s)
local BASE_WALK_MPS = 1.42
local SPEED_EPS = 0.025
local YAW_EPS = 0.03
local MAX_LOOK_YAW = 0.85
local FADE_TIME = 0.22

AnimGraph.BASE_WALK_MPS = BASE_WALK_MPS

-- Animation Graph 파라미터 계약 (5개 <= 8개 제한)
AnimGraph.PARAMETERS = table.freeze({
	"speed", -- number (m/s, >= 0)
	"state", -- number (0..5: wait, walk, look_around, talk, wave, shop_idle)
	"lookYaw", -- number (rad, -0.85..0.85)
	"isTalking", -- boolean
	"isWaving", -- boolean
})

AnimGraph.STATE_INDEX = table.freeze({
	wait = 0,
	walk = 1,
	look_around = 2,
	talk = 3,
	wave = 4,
	shop_idle = 5,
})

-- Roblox 공식 기본 R15 애니메이션 ID (폴백용)
AnimGraph.R15_IDS = table.freeze({
	walk = "rbxassetid://10921269718",
	idle = "rbxassetid://10921258489",
	wave = "rbxassetid://507770239",
	talk = "rbxassetid://507770677",
})

export type Controller = {
	mode: Mode,
	update: (
		self: Controller,
		state: AnimState,
		speedMps: number,
		lookYaw: number,
		active: boolean
	) -> (),
	pause: (self: Controller) -> (),
	destroy: (self: Controller) -> (),
}

type ControllerImpl = {
	mode: Mode,
	_animator: Animator,
	_heightScale: number,
	_graphTrack: AnimationTrack?,
	_walkTrack: AnimationTrack?,
	_idleTrack: AnimationTrack?,
	_talkTrack: AnimationTrack?,
	_waveTrack: AnimationTrack?,
	_ownedAnims: { Animation },
	_neck: Motor6D?,
	_neckBaseC0: CFrame?,
	_paused: boolean,
	_destroyed: boolean,
	_lastState: AnimState?,
	_lastWalking: boolean?,
	_lastSpeedMps: number,
	_lastSpeedRatio: number,
	_lastLookYaw: number,
	_lastTalking: boolean?,
	_lastWaving: boolean?,
	update: (
		self: Controller,
		state: AnimState,
		speedMps: number,
		lookYaw: number,
		active: boolean
	) -> (),
	pause: (self: Controller) -> (),
	destroy: (self: Controller) -> (),
}

local function sanitizeNumber(v: number): number
	if v ~= v or math.abs(v) == math.huge then
		return 0
	end
	return v
end

local function normalizeAssetId(raw: unknown): string?
	if type(raw) == "string" then
		local trimmed = string.gsub(raw, "^%s*(.-)%s*$", "%1")
		if #trimmed == 0 then
			return nil
		end
		if string.sub(trimmed, 1, 13) == "rbxassetid://" then
			return trimmed
		end
		if string.match(trimmed, "^%d+$") then
			return "rbxassetid://" .. trimmed
		end
		return nil
	elseif type(raw) == "number" then
		local n = sanitizeNumber(raw)
		if n > 0 then
			return "rbxassetid://" .. tostring(math.floor(n))
		end
	end
	return nil
end

local function resolveGraphAssetId(): string?
	local attrId = normalizeAssetId(workspace:GetAttribute("PedestrianAnimGraphId"))
	if attrId then
		return attrId
	end
	local graphsFolder = ReplicatedStorage:FindFirstChild("AnimGraphs")
	if not graphsFolder then
		return nil
	end
	local graphInst = graphsFolder:FindFirstChild("PedestrianGraph")
	if not graphInst then
		return nil
	end
	if graphInst:IsA("Animation") then
		return normalizeAssetId(graphInst.AnimationId)
	elseif graphInst:IsA("StringValue") then
		return normalizeAssetId(graphInst.Value)
	end
	return nil
end

-- 핫 패스 클로저 할당을 피하기 위한 모듈 수준 호출 래퍼
local function loadTrackRaw(animator: Animator, anim: Animation): AnimationTrack
	return animator:LoadAnimation(anim)
end

local function setParamRaw(track: any, name: string, value: number | boolean)
	track:SetParameter(name, value)
end

local function stopTrackRaw(track: AnimationTrack, fadeTime: number)
	if track.IsPlaying then
		track:Stop(fadeTime)
	end
end

local function destroyTrackRaw(track: AnimationTrack)
	if track.IsPlaying then
		track:Stop(0)
	end
	track:Destroy()
end

local function safeLoadTrack(
	animator: Animator,
	ownedAnims: { Animation },
	name: string,
	assetId: string,
	priority: Enum.AnimationPriority,
	looped: boolean
): AnimationTrack?
	local anim = Instance.new("Animation")
	anim.Name = name
	anim.AnimationId = assetId
	table.insert(ownedAnims, anim)

	local ok, trackOrErr = pcall(loadTrackRaw, animator, anim)
	if not ok or not trackOrErr then
		return nil
	end
	local track = trackOrErr :: AnimationTrack
	track.Priority = priority
	track.Looped = looped
	return track
end

local function findNeckJoint(animator: Animator): (Motor6D?, CFrame?)
	local humanoid = animator.Parent
	local model = if humanoid then humanoid.Parent else nil
	local head = if model then model:FindFirstChild("Head") else nil
	local neck = if head then head:FindFirstChild("Neck") else nil
	if neck and neck:IsA("Motor6D") then
		return neck, neck.C0
	end
	return nil, nil
end

local function setGraphParam(track: AnimationTrack, name: string, value: number | boolean)
	pcall(setParamRaw, track :: any, name, value)
end

local function applyR15State(
	self: ControllerImpl,
	state: AnimState,
	isWalking: boolean,
	speedRatio: number
)
	local idleTrack = self._idleTrack
	local walkTrack = self._walkTrack
	local talkTrack = self._talkTrack
	local waveTrack = self._waveTrack

	if idleTrack then
		local idleWeight = if isWalking then 0.15 else 1.0
		if not idleTrack.IsPlaying then
			idleTrack:Play(FADE_TIME, idleWeight, 1.0)
		else
			idleTrack:AdjustWeight(idleWeight, FADE_TIME)
		end
	end

	if walkTrack then
		if isWalking then
			if not walkTrack.IsPlaying then
				walkTrack:Play(FADE_TIME, 1.0, speedRatio)
			else
				walkTrack:AdjustWeight(1.0, FADE_TIME)
				walkTrack:AdjustSpeed(speedRatio)
			end
		elseif walkTrack.IsPlaying then
			walkTrack:Stop(FADE_TIME)
		end
	end

	if talkTrack then
		if state == "talk" then
			-- 차분한 동네 대화 제스처가 되도록 낮은 가중치와 느린 속도로 블렌드
			if not talkTrack.IsPlaying then
				talkTrack:Play(FADE_TIME, 0.30, 0.55)
			else
				talkTrack:AdjustWeight(0.30, FADE_TIME)
				talkTrack:AdjustSpeed(0.55)
			end
		elseif talkTrack.IsPlaying then
			talkTrack:Stop(FADE_TIME)
		end
	end

	if waveTrack then
		if state == "wave" then
			if not waveTrack.IsPlaying then
				waveTrack:Play(0.18, 0.85, 0.95)
			else
				waveTrack:AdjustWeight(0.85, 0.18)
			end
		elseif waveTrack.IsPlaying then
			waveTrack:Stop(0.20)
		end
	end
end

local ControllerProto = {}
ControllerProto.__index = ControllerProto

function ControllerProto.pause(self: ControllerImpl)
	if self._destroyed or self._paused then
		return
	end
	self._paused = true
	self._lastState = nil
	self._lastWalking = nil
	self._lastSpeedRatio = -1
	self._lastSpeedMps = -1
	self._lastTalking = nil
	self._lastWaving = nil

	if self._graphTrack then
		pcall(stopTrackRaw, self._graphTrack, 0.1)
	end
	if self._walkTrack then
		pcall(stopTrackRaw, self._walkTrack, 0.1)
	end
	if self._idleTrack then
		pcall(stopTrackRaw, self._idleTrack, 0.1)
	end
	if self._talkTrack then
		pcall(stopTrackRaw, self._talkTrack, 0.1)
	end
	if self._waveTrack then
		pcall(stopTrackRaw, self._waveTrack, 0.1)
	end
end

function ControllerProto.update(
	self: ControllerImpl,
	state: AnimState,
	speedMps: number,
	lookYaw: number,
	active: boolean
)
	if self._destroyed then
		return
	end
	if not active then
		self:pause()
		return
	end

	local cleanSpeed = math.max(0, sanitizeNumber(speedMps))
	local cleanYaw = math.clamp(sanitizeNumber(lookYaw), -MAX_LOOK_YAW, MAX_LOOK_YAW)
	local isWalking = (state == "walk" and cleanSpeed > 0.12)
		or (state == "shop_idle" and cleanSpeed > 0.15)
	local isTalking = state == "talk"
	local isWaving = state == "wave"

	local graphTrack = self._graphTrack
	if graphTrack then
		local resumed = self._paused
		if resumed then
			self._paused = false
			if not graphTrack.IsPlaying then
				graphTrack:Play(FADE_TIME, 1.0, 1.0)
			end
		end

		if resumed or math.abs(cleanSpeed - self._lastSpeedMps) > SPEED_EPS then
			setGraphParam(graphTrack, "speed", cleanSpeed)
			self._lastSpeedMps = cleanSpeed
		end
		if resumed or state ~= self._lastState then
			local stateNum = AnimGraph.STATE_INDEX[state] or 0
			setGraphParam(graphTrack, "state", stateNum)
			self._lastState = state
		end
		if resumed or math.abs(cleanYaw - self._lastLookYaw) > YAW_EPS then
			setGraphParam(graphTrack, "lookYaw", cleanYaw)
			self._lastLookYaw = cleanYaw
		end
		if resumed or isTalking ~= self._lastTalking then
			setGraphParam(graphTrack, "isTalking", isTalking)
			self._lastTalking = isTalking
		end
		if resumed or isWaving ~= self._lastWaving then
			setGraphParam(graphTrack, "isWaving", isWaving)
			self._lastWaving = isWaving
		end
		return
	end

	-- R15 Animator 폴백 모드
	local effectiveBase = BASE_WALK_MPS * self._heightScale
	local speedRatio = if isWalking then math.clamp(cleanSpeed / effectiveBase, 0.2, 2.5) else 0

	if self._paused then
		self._paused = false
		self._lastState = nil
		self._lastWalking = nil
		self._lastSpeedRatio = -1
	end

	if state ~= self._lastState or isWalking ~= self._lastWalking then
		applyR15State(self, state, isWalking, speedRatio)
		self._lastState = state
		self._lastWalking = isWalking
		self._lastSpeedRatio = speedRatio
	elseif isWalking and math.abs(speedRatio - self._lastSpeedRatio) > SPEED_EPS then
		local walkTrack = self._walkTrack
		if walkTrack and walkTrack.IsPlaying then
			walkTrack:AdjustSpeed(speedRatio)
		end
		self._lastSpeedRatio = speedRatio
	end

	local neck = self._neck
	local neckBase = self._neckBaseC0
	if neck and neckBase and math.abs(cleanYaw - self._lastLookYaw) > YAW_EPS then
		neck.C0 = neckBase * CFrame.Angles(0, cleanYaw, 0)
		self._lastLookYaw = cleanYaw
	end
end

function ControllerProto.destroy(self: ControllerImpl)
	if self._destroyed then
		return
	end
	self._destroyed = true
	self._paused = true

	if self._graphTrack then
		pcall(destroyTrackRaw, self._graphTrack)
		self._graphTrack = nil
	end
	if self._walkTrack then
		pcall(destroyTrackRaw, self._walkTrack)
		self._walkTrack = nil
	end
	if self._idleTrack then
		pcall(destroyTrackRaw, self._idleTrack)
		self._idleTrack = nil
	end
	if self._talkTrack then
		pcall(destroyTrackRaw, self._talkTrack)
		self._talkTrack = nil
	end
	if self._waveTrack then
		pcall(destroyTrackRaw, self._waveTrack)
		self._waveTrack = nil
	end

	for _, anim in self._ownedAnims do
		anim:Destroy()
	end
	table.clear(self._ownedAnims)

	if self._neck and self._neckBaseC0 and self._neck.Parent then
		self._neck.C0 = self._neckBaseC0
	end
	self._neck = nil
	self._neckBaseC0 = nil
end

function AnimGraph.new(animator: Animator, heightScale: number): Controller
	local safeScale = math.clamp(sanitizeNumber(heightScale), 0.5, 1.5)
	local ownedAnims: { Animation } = {}
	local neck, neckBaseC0 = findNeckJoint(animator)

	local graphTrack: AnimationTrack? = nil
	local mode: Mode = "r15"
	local graphAssetId = resolveGraphAssetId()
	if graphAssetId then
		local loaded = safeLoadTrack(
			animator,
			ownedAnims,
			"PedestrianAnimGraph",
			graphAssetId,
			Enum.AnimationPriority.Core,
			true
		)
		if loaded then
			local okParam = pcall(setParamRaw, loaded :: any, "speed", 0)
			if okParam then
				graphTrack = loaded
				mode = "graph"
			else
				pcall(destroyTrackRaw, loaded)
			end
		end
	end

	local walkTrack: AnimationTrack? = nil
	local idleTrack: AnimationTrack? = nil
	local talkTrack: AnimationTrack? = nil
	local waveTrack: AnimationTrack? = nil

	if not graphTrack then
		idleTrack = safeLoadTrack(
			animator,
			ownedAnims,
			"PedIdle",
			AnimGraph.R15_IDS.idle,
			Enum.AnimationPriority.Core,
			true
		)
		walkTrack = safeLoadTrack(
			animator,
			ownedAnims,
			"PedWalk",
			AnimGraph.R15_IDS.walk,
			Enum.AnimationPriority.Movement,
			true
		)
		talkTrack = safeLoadTrack(
			animator,
			ownedAnims,
			"PedTalk",
			AnimGraph.R15_IDS.talk,
			Enum.AnimationPriority.Action,
			true
		)
		waveTrack = safeLoadTrack(
			animator,
			ownedAnims,
			"PedWave",
			AnimGraph.R15_IDS.wave,
			Enum.AnimationPriority.Action2,
			true
		)
	end

	local self: ControllerImpl = setmetatable({
		mode = mode,
		_animator = animator,
		_heightScale = safeScale,
		_graphTrack = graphTrack,
		_walkTrack = walkTrack,
		_idleTrack = idleTrack,
		_talkTrack = talkTrack,
		_waveTrack = waveTrack,
		_ownedAnims = ownedAnims,
		_neck = neck,
		_neckBaseC0 = neckBaseC0,
		_paused = true,
		_destroyed = false,
		_lastState = nil,
		_lastWalking = nil,
		_lastSpeedMps = -1,
		_lastSpeedRatio = -1,
		_lastLookYaw = 0,
		_lastTalking = nil,
		_lastWaving = nil,
	}, ControllerProto) :: any

	return self :: any
end

return AnimGraph
