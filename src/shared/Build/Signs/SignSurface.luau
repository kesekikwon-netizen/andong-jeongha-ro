--!strict
-- 간판 SurfaceGui 비율 보정 · 한글 가중치 · 낮/밤 LightInfluence · 거리 컬링 후처리.
-- Builder.build() 말미에서 pcall 로 호출된다.
-- - Scene1CustomSign 속성을 가진 새 3D 간판은 자체 타이포·캔버스를 보존하고 거리 상한만 검증한다.
-- - 나머지 기존 간판(학교/아파트/표지판 등)은 종횡비 맞춤 CanvasSize, 낮 LightInfluence=0.88,
--   한글 UIStroke 가중치 보정, 벽 속 숨은 안쪽 면 제거, 엄격한 MaxDistance 를 일괄 적용한다.

local CollectionService = game:GetService("CollectionService")

local Scene1SignKit = require(script.Parent.Scene1SignKit)

local SignSurface = {}

local FIX_TAG = "SignSurfaceFixed"
local CUSTOM_ATTR = "Scene1CustomSign"

local BASE_SHORT = 112
local MAX_LONG = 1024
local MIN_SHORT = 32
local MIN_LONG = 48

-- 야간에 실제 발광해야 하는 상업·동명판만 SignSurfaceFixed 태그 대상(주소판·도로표지·방벽·포스터 제외).
local function isNightLitLegacyBoard(board: BasePart): boolean
	local nm = board.Name
	return string.sub(nm, 1, 8) == "ShopSign"
		or string.sub(nm, 1, 11) == "SubShopSign"
		or string.find(nm, "VerticalSign", 1, true) ~= nil
		or nm == "DongSign"
end

-- 간판 종류별 가시거리(stud). MaxDistance=0(무한)을 금지해 GPU SurfaceGui 아틀라스 오버플로를 막는다.
local function maxDistanceFor(board: BasePart): number
	local nm = board.Name
	if
		string.find(nm, "BrandSign", 1, true)
		or string.find(nm, "FacadeDong", 1, true)
		or string.find(nm, "SouthAnnexSign", 1, true)
		or string.find(nm, "GateSign", 1, true)
		or string.find(nm, "SchoolSign", 1, true)
	then
		return 600
	end
	if
		string.find(nm, "AddressPlate", 1, true)
		or string.find(nm, "GateAddr", 1, true)
		or string.find(nm, "ShopPoster", 1, true)
		or string.find(nm, "AStand", 1, true)
	then
		return 90
	end
	if string.find(nm, "WindowLettering", 1, true) or string.find(nm, "Banner", 1, true) then
		return 170
	end
	if string.find(nm, "Projecting", 1, true) or string.find(nm, "VerticalSign", 1, true) then
		return 260
	end
	if
		string.find(nm, "ShopSign", 1, true)
		or string.find(nm, "SubShopSign", 1, true)
		or string.find(nm, "Channel", 1, true)
		or string.find(nm, "Lightbox", 1, true)
		or string.find(nm, "BuildingNameplate", 1, true)
		or string.find(nm, "Nameplate", 1, true)
	then
		return 220
	end
	return 190
end

local function faceNormalWorld(board: BasePart, face: Enum.NormalId): Vector3
	local cf = board.CFrame
	if face == Enum.NormalId.Front then
		return cf.LookVector
	elseif face == Enum.NormalId.Back then
		return -cf.LookVector
	elseif face == Enum.NormalId.Right then
		return cf.RightVector
	elseif face == Enum.NormalId.Left then
		return -cf.RightVector
	elseif face == Enum.NormalId.Top then
		return cf.UpVector
	end
	return -cf.UpVector
end

-- 벽부착 상가·아파트 간판의 안쪽(벽 속을 향하는) 면 SurfaceGui 제거 여부
local function isInnerWallFace(board: BasePart, face: Enum.NormalId): boolean
	local nm = board.Name
	if
		not (
			string.find(nm, "ShopSign", 1, true)
			or string.find(nm, "SubShopSign", 1, true)
			or string.find(nm, "BuildingNameplate", 1, true)
			or string.find(nm, "AddressPlate", 1, true)
			or string.sub(nm, 1, 10) == "BrandSign_"
			or string.sub(nm, 1, 9) == "SideDong_"
			or string.sub(nm, 1, 11) == "FacadeDong_"
			or string.sub(nm, 1, 10) == "MottoSign_"
			or nm == "DongSign"
		)
	then
		return false
	end
	local parent = board.Parent
	local body = if parent then parent:FindFirstChild("Body") else nil
	if not (body and body:IsA("BasePart")) then
		return false
	end
	local toBoard = board.Position - body.Position
	local flat = Vector3.new(toBoard.X, 0, toBoard.Z)
	if flat.Magnitude < 1.0 then
		return false
	end
	return faceNormalWorld(board, face):Dot(flat) < 0
end

local function isFinitePos(n: number): boolean
	return n == n and n > 0 and n ~= math.huge
end

local function faceAspect(sizeStuds: Vector3, face: Enum.NormalId?): (number, number)
	local w: number
	local h: number
	if face == Enum.NormalId.Left or face == Enum.NormalId.Right then
		w, h = sizeStuds.Z, sizeStuds.Y
	elseif face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
		w, h = sizeStuds.X, sizeStuds.Z
	else
		w, h = sizeStuds.X, sizeStuds.Y
	end
	if not isFinitePos(w) or not isFinitePos(h) then
		return 320, 96
	end
	return w, h
end

function SignSurface.canvasFor(sizeStuds: Vector3, face: Enum.NormalId?): Vector2
	local w, h = faceAspect(sizeStuds, face)
	local aspect = w / h
	-- 1:1 종횡비 보존: 긴 변이 MAX_LONG(1024)을 넘으면 짧은 변을 비례 축소해 글자 찌그러짐 방지
	if aspect >= 1 then
		local rawW = BASE_SHORT * aspect
		if rawW <= MAX_LONG then
			return Vector2.new(math.max(MIN_LONG, math.floor(rawW + 0.5)), BASE_SHORT)
		end
		return Vector2.new(MAX_LONG, math.max(MIN_SHORT, math.floor(MAX_LONG / aspect + 0.5)))
	end
	local rawH = BASE_SHORT / aspect
	if rawH <= MAX_LONG then
		return Vector2.new(BASE_SHORT, math.max(MIN_LONG, math.floor(rawH + 0.5)))
	end
	return Vector2.new(math.max(MIN_SHORT, math.floor(MAX_LONG * aspect + 0.5)), MAX_LONG)
end

local function hasHangul(text: string): boolean
	for i = 1, #text do
		if string.byte(text, i) >= 128 then
			return true
		end
	end
	return false
end

-- 기존 TextLabel 에 한글 굵기(UIStroke) 및 해상도 독립 제약 보강
local function enhanceLegacyTypography(surface: SurfaceGui, canvas: Vector2): boolean
	local changed = false
	for _, d in surface:GetDescendants() do
		if d:IsA("TextLabel") then
			if hasHangul(d.Text) and d:FindFirstChildOfClass("UIStroke") == nil then
				local st = Instance.new("UIStroke")
				st.Color = d.TextColor3
				st.Thickness = 1.4
				st.Transparency = 0.15
				st.LineJoinMode = Enum.LineJoinMode.Round
				st.Parent = d
				d.TextStrokeTransparency = 1
				changed = true
			end
			if d:FindFirstChildOfClass("UITextSizeConstraint") == nil then
				local c = Instance.new("UITextSizeConstraint")
				c.MaxTextSize = math.max(16, math.floor(canvas.Y * 0.78))
				c.MinTextSize = 7
				c.Parent = d
				changed = true
			end
		end
	end
	return changed
end

local function fixSurface(surface: SurfaceGui, board: BasePart): boolean
	local isCustom = board:GetAttribute(CUSTOM_ATTR) == true
	local maxDist = maxDistanceFor(board)
	local changed = false

	-- Scene1CustomSign 은 자체 캔버스·타이포를 유지하고 MaxDistance 와 주간 LightInfluence 만 보증한다.
	if isCustom then
		if surface.MaxDistance <= 0 or surface.MaxDistance > maxDist then
			surface.MaxDistance = maxDist
			changed = true
		end
		if surface.LightInfluence < 0.75 then
			surface.LightInfluence = 0.88
			changed = true
		end
		return changed
	end

	local canvas = SignSurface.canvasFor(board.Size, surface.Face)
	if surface.SizingMode ~= Enum.SurfaceGuiSizingMode.FixedSize then
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		changed = true
	end
	if surface.CanvasSize ~= canvas then
		surface.CanvasSize = canvas
		changed = true
	end
	if surface.MaxDistance ~= maxDist then
		surface.MaxDistance = maxDist
		changed = true
	end
	-- 낮에 형광 스티커처럼 뜨지 않도록 자연광 영향을 0.88 로 올린다(밤엔 NightLights 가 0 으로 전환).
	if surface.LightInfluence < 0.8 then
		surface.LightInfluence = 0.88
		changed = true
	end
	if enhanceLegacyTypography(surface, canvas) then
		changed = true
	end
	return changed
end

function SignSurface.fixModelSigns(model: Instance): number
	local fixed = 0
	local school = model:FindFirstChild("안동강남초등학교")
	if school then
		fixed += Scene1SignKit.upgradeSchoolBoards(school)
	end
	local toDestroy: { SurfaceGui } = {}
	for _, d in model:GetDescendants() do
		if not d:IsA("SurfaceGui") then
			continue
		end
		local surface = d :: SurfaceGui
		local board = surface.Parent
		if not (board and board:IsA("BasePart")) then
			continue
		end
		local sgCount = 0
		for _, sib in board:GetChildren() do
			if sib:IsA("SurfaceGui") then
				sgCount += 1
			end
		end
		if sgCount >= 2 and isInnerWallFace(board, surface.Face) then
			table.insert(toDestroy, surface)
			continue
		end
		if CollectionService:HasTag(board, FIX_TAG) then
			if fixSurface(surface, board) then
				fixed += 1
			end
		else
			if fixSurface(surface, board) then
				fixed += 1
			end
			if board:GetAttribute(CUSTOM_ATTR) ~= true and isNightLitLegacyBoard(board) then
				CollectionService:AddTag(board, FIX_TAG)
			end
		end

		if string.find(board.Name, "VerticalSign", 1, true) then
			SignSurface.styleVertical(board)
		end
	end
	for _, s in toDestroy do
		s:Destroy()
		fixed += 1
	end
	return fixed
end

function SignSurface.styleVertical(board: BasePart): number
	local changed = 0
	for _, s in board:GetChildren() do
		if not s:IsA("SurfaceGui") then
			continue
		end
		for _, label in s:GetDescendants() do
			if label:IsA("TextLabel") and not label.TextWrapped then
				label.TextWrapped = true
				changed += 1
			end
		end
	end
	if not CollectionService:HasTag(board, "NightLens") then
		CollectionService:AddTag(board, "NightLens")
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = 90
		light.Range = 24
		light.Brightness = 1.2
		light.Color = Color3.fromRGB(255, 244, 214)
		light.Shadows = false
		light.Enabled = false
		light.Parent = board
		CollectionService:AddTag(light, "NightLight")
		changed += 1
	end
	return changed
end

function SignSurface.stats(model: Instance): { [string]: number }
	local counts: { [string]: number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("SurfaceGui") then
			local key = tostring(d.CanvasSize.X) .. "x" .. tostring(d.CanvasSize.Y)
			counts[key] = (counts[key] or 0) + 1
		end
	end
	return counts
end

-- SurfaceGui 예산/컬링 감사 요약 (REPORT.yaml 수치용)
function SignSurface.audit(model: Instance): { total: number, maxD0: number, custom: number }
	local total, maxD0, custom = 0, 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("SurfaceGui") then
			total += 1
			if d.MaxDistance <= 0 then
				maxD0 += 1
			end
			local p = d.Parent
			if p and p:GetAttribute(CUSTOM_ATTR) == true then
				custom += 1
			end
		end
	end
	return { total = total, maxD0 = maxD0, custom = custom }
end

export type TextVerifyReport = {
	passed: boolean,
	checked: number,
	failed: number,
	failures: { string },
}

-- 빌드 후 간판 텍스트 크기·스케일 자동 검증 게이트 (integ / Studio 사후 검증용).
-- 모든 주 TextLabel 의 TextScaled == true 및 TextBounds 가 캔버스 비율 기준을 만족하는지 검사한다.
function SignSurface.verifySignText(district: Instance): TextVerifyReport
	local checked = 0
	local failed = 0
	local failures: { string } = {}

	local function recordFail(path: string, reason: string)
		failed += 1
		if #failures < 30 then
			table.insert(failures, string.format("%s: %s", path, reason))
		end
	end

	for _, d in district:GetDescendants() do
		if not d:IsA("SurfaceGui") then
			continue
		end
		local surface = d :: SurfaceGui
		local board = surface.Parent
		if not (board and board:IsA("BasePart")) then
			continue
		end
		local isSignBoard = board:GetAttribute(CUSTOM_ATTR) == true
			or CollectionService:HasTag(board, FIX_TAG)
		if not isSignBoard then
			continue
		end
		local canvas = surface.CanvasSize
		for _, child in surface:GetDescendants() do
			if not child:IsA("TextLabel") then
				continue
			end
			local lbl = child :: TextLabel
			if lbl.Name == "Shadow" or lbl.Name == "SubText" or lbl.Text == "" then
				continue
			end
			checked += 1
			local path = board:GetFullName() .. "/" .. surface.Name .. "/" .. lbl.Name
			if not lbl.TextScaled then
				recordFail(path, "TextScaled=false")
				continue
			end
			local bounds = lbl.TextBounds
			local fillsH = bounds.Y >= canvas.Y * 0.45
			local fillsW = bounds.X >= canvas.X * 0.85
			if not (fillsH or fillsW) then
				recordFail(
					path,
					string.format(
						"TextBounds=%.0fx%.0f too small for Canvas=%.0fx%.0f (text=%s)",
						bounds.X,
						bounds.Y,
						canvas.X,
						canvas.Y,
						string.sub(lbl.Text, 1, 16)
					)
				)
			end
		end
	end

	return {
		passed = failed == 0,
		checked = checked,
		failed = failed,
		failures = failures,
	}
end

SignSurface.TAG = FIX_TAG

return SignSurface
