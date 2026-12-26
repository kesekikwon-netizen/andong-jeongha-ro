--!strict
-- DoorSet: 출입문 잎(leaf) 바인딩과 개폐 토글.
-- BuildingStream(서버)이 파트를 만든 뒤 bindDoor 로 묶는다. 문틀·바닥은 항상 통과 가능하고
-- DoorLeaf 부품(또는 fold 문의 구성 부품)만 CanCollide 와 CFrame 이 바뀐다.
--
-- 속성 계약:
--   DoorId    (string) — 고유 문 ID (예: "vw-001-000001:door", "school-main:gate")
--   DoorState (string) — "closed" | "open"
--   DoorKind  (string) — "hinge" | "fold"
--
-- kind:
--   hinge — 한 장 짜리 문잎. 힌지(문잎 왼쪽 끝 세로축) 기준 DoorOpenYaw 도 회전한다.
--           원래 CFrame 은 DoorHomeCF(CFrame 속성)에 보관한다.
--   fold  — 여러 부품(자바라 게이트). 각 부품의 DoorFoldT(0~1 축상 위치)·DoorHomeCF·
--           DoorHomeSize 속성을 읽어 접힌 길이 DoorFoldLen(stud)만큼 압축한다.
--           DoorFoldSpan=true 인 부품(_GATEBAR 같은 긴 몸통)은 길이 자체를 줄인다.
--
-- 서버에서 실행될 때는 ProximityPrompt(E 키)를 붙여 리모트 없이 열고 닫게 한다.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DoorSet = {}

export type DoorKind = "hinge" | "fold"

export type BindOptions = {
	kind: DoorKind?,
	openYaw: number?, -- hinge: 열림 각도(도, 기본 105)
	foldLen: number?, -- fold: 접힌 구간 길이(stud, 기본 24)
	startOpen: boolean?, -- 바인딩 직후 열어 둘지
	prompt: boolean?, -- ProximityPrompt 부착(기본 true)
	promptAnchor: BasePart?, -- 프롬프트를 붙일 부품(기본: 문잎/첫 BasePart)
}

local TAG = "RoDoor"
local FOLD_EPSILON = 0.05

local function num(v: unknown, fallback: number): number
	if typeof(v) == "number" then
		return v :: number
	end
	return fallback
end

-- ── hinge 문잎 ─────────────────────────────────────────────

local function hingeCFrame(leaf: BasePart, open: boolean): CFrame
	local home = leaf:GetAttribute("DoorHomeCF")
	local closedCF = if typeof(home) == "CFrame" then home :: CFrame else leaf.CFrame
	if not open then
		return closedCF
	end
	local yaw = math.rad(num(leaf:GetAttribute("DoorOpenYaw"), 105))
	-- 힌지 축: 문잎 로컬 -X 끝(왼쪽) 세로선. 문잎 폭의 절반만큼 옆에서 돌린다.
	local hingePivot = closedCF * CFrame.new(-leaf.Size.X / 2, 0, 0)
	return hingePivot * CFrame.Angles(0, yaw, 0) * hingePivot:Inverse() * closedCF
end

-- ── fold 문(자바라 게이트) ─────────────────────────────────

local function foldAxis(_part: BasePart, home: CFrame): Vector3
	-- 접히는 축: 부품 홈 자세의 로컬 Z축(게이트 폭 방향). 홈 기준으로 고정해야
	-- 부품 CFrame 이 이미 바뀐 뒤에도 축이 흔들리지 않는다.
	return home.ZVector.Unit
end

local function applyFold(parts: { BasePart }, open: boolean)
	if #parts == 0 then
		return
	end
	-- DoorHomeCF 기준으로 축상 범위를 다시 계산한다(부품 CFrame 이 바뀌어도 재현 가능).
	local axisPart = parts[1]
	local axisHome = axisPart:GetAttribute("DoorHomeCF")
	local axisHomeCF = if typeof(axisHome) == "CFrame" then axisHome :: CFrame else axisPart.CFrame
	local axis = foldAxis(axisPart, axisHomeCF)
	local origin = axisPart:GetAttribute("DoorHomeCF")
	local originCF = if typeof(origin) == "CFrame" then origin :: CFrame else axisPart.CFrame
	local anchor = originCF.Position

	local tMin, tMax = math.huge, -math.huge
	local entries: { { part: BasePart, t: number, home: CFrame, homeSize: Vector3 } } = {}
	for _, p in parts do
		local home = p:GetAttribute("DoorHomeCF")
		local homeCF = if typeof(home) == "CFrame" then home :: CFrame else p.CFrame
		local homeSizeAttr = p:GetAttribute("DoorHomeSize")
		local homeSize = if typeof(homeSizeAttr) == "Vector3"
			then homeSizeAttr :: Vector3
			else p.Size
		local tVec = homeCF.Position - anchor
		local t = tVec:Dot(axis)
		tMin = math.min(tMin, t)
		tMax = math.max(tMax, t)
		table.insert(entries, { part = p, t = t, home = homeCF, homeSize = homeSize })
	end
	local span = tMax - tMin
	if span <= FOLD_EPSILON then
		return
	end

	local foldLen = num(axisPart:GetAttribute("DoorFoldLen"), 24)
	foldLen = math.clamp(foldLen, 0.5, span)
	-- 접힌 몸통은 축상 tMin 쪽(게이트 기둥 쪽)에 모은다.
	for _, e in entries do
		local target: CFrame
		local size = e.homeSize
		if e.part:GetAttribute("DoorFoldSpan") == true then
			-- 긴 몸통(GateBar): 접힌 구간을 덮도록 길이를 줄이고 중심을 옮긴다.
			local newLen = if open then foldLen else span
			local axisSizeIdx = 3 -- 로컬 Z
			local sizes = { e.homeSize.X, e.homeSize.Y, e.homeSize.Z }
			sizes[axisSizeIdx] = newLen
			size = Vector3.new(sizes[1], sizes[2], sizes[3])
			local rel = e.home.Position - anchor
			local along = rel:Dot(axis)
			local centerAlong = tMin + newLen / 2
			local shift = axis * (centerAlong - along)
			target = if open then e.home + shift else e.home
		else
			local t01 = (e.t - tMin) / span
			local newAlong = tMin + t01 * (if open then foldLen else span)
			local rel = e.home.Position - anchor
			local along = rel:Dot(axis)
			local shift = axis * (newAlong - along)
			target = if open then e.home + shift else e.home
		end
		e.part.CFrame = target
		e.part.Size = size
	end
end

local function collectFoldParts(door: Instance): { BasePart }
	local parts: { BasePart } = {}
	if door:IsA("BasePart") then
		table.insert(parts, door)
	end
	for _, d in door:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("DoorFoldT") ~= nil then
			table.insert(parts, d)
		end
	end
	-- DoorFoldSpan 몸통을 맨 앞에 둔다(축·원점 계산 기준).
	table.sort(parts, function(a, b)
		local sa = a:GetAttribute("DoorFoldSpan") == true
		local sb = b:GetAttribute("DoorFoldSpan") == true
		if sa ~= sb then
			return sa
		end
		return a.Name < b.Name
	end)
	return parts
end

-- ── 공개 API ───────────────────────────────────────────────

-- doorPartOrModel 에 DoorState/DoorId 속성을 부여하고 개폐 가능 상태로 만든다.
-- 이미 바인딩된 문이면 아무 것도 하지 않고 false 를 돌려준다(멱등).
function DoorSet.bindDoor(doorPartOrModel: Instance, doorId: string, opts: BindOptions?): boolean
	if doorPartOrModel:GetAttribute("DoorId") ~= nil then
		return false
	end
	local o = opts or {}
	local kind: DoorKind = if o.kind == "fold" then "fold" else "hinge"

	doorPartOrModel:SetAttribute("DoorId", doorId)
	doorPartOrModel:SetAttribute("DoorState", "closed")
	doorPartOrModel:SetAttribute("DoorKind", kind)
	CollectionService:AddTag(doorPartOrModel, TAG)

	if kind == "hinge" then
		local leaf = if doorPartOrModel:IsA("BasePart")
			then doorPartOrModel
			else doorPartOrModel:FindFirstChild("DoorLeaf")
		if leaf and leaf:IsA("BasePart") then
			leaf:SetAttribute("DoorHomeCF", leaf.CFrame)
			leaf:SetAttribute("DoorOpenYaw", num(o.openYaw, 105))
		end
	else
		local foldLen = if o.foldLen ~= nil then o.foldLen else 24
		for _, p in collectFoldParts(doorPartOrModel) do
			p:SetAttribute("DoorHomeCF", p.CFrame)
			p:SetAttribute("DoorHomeSize", p.Size)
			p:SetAttribute("DoorFoldLen", foldLen)
			if p:GetAttribute("DoorFoldT") == nil then
				p:SetAttribute("DoorFoldT", 0.5)
			end
		end
	end

	if o.startOpen then
		DoorSet.setState(doorPartOrModel, "open")
	end

	-- 서버에서만 E 키 프롬프트를 붙인다(빌드 시점 호출도 서버이므로 동작한다).
	if RunService:IsServer() and (o.prompt ~= false) then
		local anchor = o.promptAnchor
		if not anchor then
			anchor = if doorPartOrModel:IsA("BasePart")
				then doorPartOrModel
				else doorPartOrModel:FindFirstChildWhichIsA("BasePart", true)
		end
		if anchor then
			local pr = Instance.new("ProximityPrompt")
			pr.Name = "DoorPrompt"
			pr.ActionText = "문 열기/닫기"
			pr.ObjectText = "출입문"
			pr.KeyboardKeyCode = Enum.KeyCode.E
			pr.HoldDuration = 0
			pr.MaxActivationDistance = 8
			pr.RequiresLineOfSight = false
			pr.Parent = anchor
			pr.Triggered:Connect(function()
				local state = doorPartOrModel:GetAttribute("DoorState")
				DoorSet.setState(doorPartOrModel, if state == "open" then "closed" else "open")
			end)
		end
	end

	return true
end

-- 문 상태를 바꾼다. 문틀·바닥은 건드리지 않고 잎(또는 fold 부품)만 움직인다.
function DoorSet.setState(doorModel: Instance, state: string)
	if state ~= "open" and state ~= "closed" then
		return
	end
	if doorModel:GetAttribute("DoorId") == nil then
		return
	end
	local kind = doorModel:GetAttribute("DoorKind")
	local open = state == "open"
	if kind == "fold" then
		applyFold(collectFoldParts(doorModel), open)
	else
		local leaf = if doorModel:IsA("BasePart")
			then doorModel
			else doorModel:FindFirstChild("DoorLeaf")
		if leaf and leaf:IsA("BasePart") then
			leaf.CFrame = hingeCFrame(leaf, open)
		end
	end
	doorModel:SetAttribute("DoorState", state)
end

function DoorSet.getTag(): string
	return TAG
end

return DoorSet
