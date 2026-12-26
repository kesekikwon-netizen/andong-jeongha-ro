--!strict
-- PlaygroundPose: 놀이기구 탑승 중 캐릭터 상체·다리 절차적(procedural) 자세.
-- 커스텀 애니메이션 자산이 아직 업로드되지 않았을 때 쓰는 Motor6D.C0 기반 폴백이다.
-- 서버에서 C0 를 바꾸면 모든 클라이언트에 복제되고, Animator 가 쓰는 Motor6D.Transform 과 충돌하지 않는다.
-- 해제 시 원래 C0 로 정확히 복원하며, 캐릭터가 사라져도 약한 키(weak table)로 누수가 없다.

local PlaygroundPose = {}

export type PoseName = "grip" | "zip" | "seesaw" | "spring" | "merry" | "slide"

type JointSnapshot = { [Motor6D]: CFrame }

local saved: { [Model]: JointSnapshot } = setmetatable({}, { __mode = "k" }) :: any

-- R15 관절 이름 → 부모 파트 이름
local ARM_JOINTS: { { part: string, joint: string } } = {
	{ part = "RightUpperArm", joint = "RightShoulder" },
	{ part = "LeftUpperArm", joint = "LeftShoulder" },
}

-- 자세별 어깨 회전(도, X축): 팔을 앞/위로 든다.
local POSE_ARM_PITCH_DEG: { [string]: number } = {
	grip = 50,
	zip = 165,
	seesaw = 70,
	spring = 72,
	merry = 60,
	slide = 40,
}

local function findMotor(character: Model, partName: string, jointName: string): Motor6D?
	local part = character:FindFirstChild(partName)
	if not part then
		return nil
	end
	local joint = part:FindFirstChild(jointName)
	if joint and joint:IsA("Motor6D") then
		return joint
	end
	return nil
end

function PlaygroundPose.clear(character: Model)
	local snap = saved[character]
	if not snap then
		return
	end
	saved[character] = nil
	for motor, c0 in snap do
		if motor.Parent then
			motor.C0 = c0
		end
	end
end

function PlaygroundPose.apply(character: Model, pose: PoseName)
	PlaygroundPose.clear(character)
	local pitchDeg = POSE_ARM_PITCH_DEG[pose]
	if not pitchDeg then
		return
	end
	local snap: JointSnapshot = {}
	for _, item in ARM_JOINTS do
		local motor = findMotor(character, item.part, item.joint)
		if motor then
			snap[motor] = motor.C0
			motor.C0 = motor.C0 * CFrame.Angles(math.rad(pitchDeg), 0, 0)
		end
	end
	if next(snap) ~= nil then
		saved[character] = snap
	end
end

function PlaygroundPose.isPosed(character: Model): boolean
	return saved[character] ~= nil
end

return PlaygroundPose
