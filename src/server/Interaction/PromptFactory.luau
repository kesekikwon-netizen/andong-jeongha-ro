--!strict
-- 멱등 ProximityPrompt 생성·부착. 같은 대상 파트에 같은 id 로 두 번 부착해도
-- 프롬프트는 정확히 1개만 남는다(재실행 중복 0).
-- 판정 기준: 대상 파트의 "InteractionId" 속성이 같고, 프롬프트 이름이 "RoPrompt" 인
-- 기존 프롬프트가 있으면 속성만 갱신하고 재사용한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ids = require(ReplicatedStorage.Shared.Interaction.Ids)

local PromptFactory = {}

local PROMPT_NAME = "RoPrompt"
local MAX_HOLD_DURATION = 10
local MIN_ACTIVATION_DISTANCE = 1
local MAX_ACTIVATION_DISTANCE = 64
local DEFAULT_ACTIVATION_DISTANCE = 6

export type AttachOptions = {
	id: string, -- InteractionId ("구역_건물_객체_기능")
	kind: string, -- Definitions Kind 이름
	objectText: string,
	actionText: string?,
	keyboardKeyCode: Enum.KeyCode?,
	holdDuration: number?,
	maxActivationDistance: number?,
	requiresLineOfSight: boolean?,
	parent: Instance, -- 프롬프트를 붙일 파트(또는 모델 내 대표 파트)
	offset: Vector3?, -- 프롬프트 UI 위치 오프셋
	style: Enum.ProximityPromptStyle?, -- RoPromptStyle 로 클라이언트가 다시 그린다
}

local function sanitizeHoldDuration(v: number?): number
	if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge or v < 0 then
		return 0
	end
	return math.clamp(v, 0, MAX_HOLD_DURATION)
end

local function sanitizeActivationDistance(v: number?): number
	if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge or v <= 0 then
		return DEFAULT_ACTIVATION_DISTANCE
	end
	return math.clamp(v, MIN_ACTIVATION_DISTANCE, MAX_ACTIVATION_DISTANCE)
end

-- 대상 파트에 프롬프트 부착(멱등). 성공하면 프롬프트, 대상이 이미 다른 id 로
-- 점유됐으면 nil 을 돌려준다.
function PromptFactory.attach(opts: AttachOptions): ProximityPrompt?
	local target = opts.parent
	if not target:IsA("BasePart") and not target:IsA("Model") and not target:IsA("Attachment") then
		return nil
	end
	if not Ids.isValid(opts.id) then
		return nil
	end

	local existingId = target:GetAttribute("InteractionId")
	if existingId ~= nil and existingId ~= opts.id then
		return nil -- 이미 다른 상호작용이 점유한 대상
	end

	local prompt = target:FindFirstChild(PROMPT_NAME)
	if prompt and not prompt:IsA("ProximityPrompt") then
		return nil
	end
	local p = prompt :: ProximityPrompt?
	if not p then
		p = Instance.new("ProximityPrompt")
		p.Name = PROMPT_NAME
		p.Parent = target
	end

	target:SetAttribute("InteractionId", opts.id)
	target:SetAttribute("InteractionKind", opts.kind)
	p.ActionText = if type(opts.actionText) == "string" then opts.actionText else ""
	p.ObjectText = if type(opts.objectText) == "string" then opts.objectText else ""
	p.KeyboardKeyCode = opts.keyboardKeyCode or Enum.KeyCode.E
	p.HoldDuration = sanitizeHoldDuration(opts.holdDuration)
	p.MaxActivationDistance = sanitizeActivationDistance(opts.maxActivationDistance)
	p.RequiresLineOfSight = if opts.requiresLineOfSight ~= nil
		then opts.requiresLineOfSight
		else false
	p.Style = opts.style or Enum.ProximityPromptStyle.Default
	p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	p.Enabled = true
	return p
end

-- 대상에서 프롬프트 제거(속성 정리 포함). 테스트·재구성용.
function PromptFactory.detach(target: Instance): boolean
	local prompt = target:FindFirstChild(PROMPT_NAME)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt:Destroy()
		if target:GetAttribute("InteractionId") ~= nil then
			target:SetAttribute("InteractionId", nil)
			target:SetAttribute("InteractionKind", nil)
		end
		return true
	end
	return false
end

-- 지구 폴더 전체에서 id 로 프롬프트를 찾는다(서버 요청 검증용).
-- 프롬프트는 대상 파트의 자식이고, 대상 파트가 "InteractionId" 속성을 가진다.
function PromptFactory.findById(districtFolder: Instance, id: string): (ProximityPrompt?, Instance?)
	for _, d in districtFolder:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("InteractionId") == id then
			local prompt = d:FindFirstChild(PROMPT_NAME)
			if prompt and prompt:IsA("ProximityPrompt") then
				return prompt, d
			end
			return nil, d
		end
	end
	return nil, nil
end

return PromptFactory
