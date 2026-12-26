--!strict
--!native
-- Apartment kit (2026-12-26 owner_review_1 개편):
--   정하동 방벽 내부 전 아파트 단지(석미한아름·현진에버빌 1/2/3차·화성드림파크) 및
--   대형 비아파트 건물(성희여고·남광빌딩·힐스타)을 단지별 실제 건축 양식으로 생성한다.
--   * 단지별 고유 도장 색·그래픽 패턴·1~3층 화강석 기단·동 번호·브랜드 사인
--   * 남측(+Z) 발코니 파사드(BalconyKit.stack 연동) / 북측(-Z) 다중 계단·엘리베이터 코어(2세대당 1코어) + 1층 현관 로비 포털
--   * 단지별 고유 지붕 실루엣(삼각 페디먼트 / 쐐기 경사 슬레이트 / 테라코타 경사 / 모던 단차 크라운)
--   * Origin = school gate, +X east, +Z south. Units in meters.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local FlatModules = require(script.Parent.FlatModules)
local KitCommon = require(script.Parent.KitCommon)
local ApartmentComplexes = require(script.Parent.Parent.Parent.Data.ApartmentComplexes)
local FacadeTypes = require(script.Parent.Parent.Parent.Data.FacadeTypes)

local Apartment = {}

local SPM = Config.StudsPerMeter
local SKY_GLASS = Color3.fromRGB(124, 148, 168)
local DAYLIGHT_INTERIOR = Color3.fromRGB(112, 116, 122)

local function daylightGlass(tint: Color3): Color3
	local _, _, v = tint:ToHSV()
	if v < 0.45 or v > 0.72 then
		return tint:Lerp(SKY_GLASS, 0.72)
	end
	return tint:Lerp(SKY_GLASS, 0.35)
end

local function findTemplate(name: string): Instance?
	for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
		local rf = ReplicatedStorage:FindFirstChild(folderName)
		local found = if rf then rf:FindFirstChild(name) else nil
		if found and (found:IsA("Model") or found:IsA("BasePart")) then
			return found
		end
	end
	local okS, serverStorage = pcall(function()
		return game:GetService("ServerStorage")
	end)
	if okS and serverStorage then
		for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
			local sf = serverStorage:FindFirstChild(folderName)
			local found = if sf then sf:FindFirstChild(name) else nil
			if found and (found:IsA("Model") or found:IsA("BasePart")) then
				return found
			end
		end
	end
	return nil
end

local function placeCanopyTemplate(
	parent: Instance,
	posM: Vector3,
	targetW: number,
	yawDeg: number
): boolean
	local tpl = findTemplate("FacadeAptEntranceCanopy")
	if not tpl then
		return false
	end
	local clone = tpl:Clone()
	clone.Name = "FacadeAptEntranceCanopy"
	local targetCF = CFrame.new(posM * SPM) * CFrame.Angles(0, math.rad(yawDeg), 0)
	if clone:IsA("Model") then
		local _, bb = clone:GetBoundingBox()
		if bb.X > 0.05 then
			local scale = math.clamp((targetW * SPM) / bb.X, 0.2, 10)
			clone:ScaleTo(clone:GetScale() * scale)
		end
		local newCF, newSize = clone:GetBoundingBox()
		clone.WorldPivot = CFrame.new(newCF.Position - Vector3.new(0, newSize.Y / 2, 0))
		clone:PivotTo(targetCF)
		clone.Parent = parent
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d:SetAttribute("Role", "Canopy")
			end
		end
		return true
	elseif clone:IsA("BasePart") then
		clone.CFrame = targetCF
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone:SetAttribute("Role", "Canopy")
		clone.Parent = parent
		return true
	end
	clone:Destroy()
	return false
end

local function hashKey(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end

local function parapetHeightFor(complex: FacadeTypes.ApartmentComplexProfile): number
	if complex.buildingType ~= "apartment" then
		return 1.65
	end
	if complex.roofStyle == "flat_parapet" then
		return 2.20
	end
	if complex.roofStyle == "pitched_warm" or complex.roofStyle == "pitched_slate" then
		return 2.15
	end
	return 2.35
end

-- 월드 기준 벽 방향("east"|"west"|"north"|"south")을 Builder.applyRotation 적용 전 모델 로컬 벽 방향으로 변환.
-- 예: vw-214-049317(106동)은 rotationY=-85.5° 이므로 월드 남/북 박공이 로컬 동/서 박공에 대응한다.
local function worldWallToLocal(
	wall: FacadeTypes.ApartmentWall,
	rotYDeg: number
): FacadeTypes.ApartmentWall
	local a = ((rotYDeg % 360) + 360) % 360
	if a >= 45 and a < 135 then
		-- +90° CCW: local +X->world -Z(north), -X->+Z(south), +Z->+X(east), -Z->-X(west)
		if wall == "north" then
			return "east"
		elseif wall == "south" then
			return "west"
		elseif wall == "east" then
			return "south"
		else
			return "north"
		end
	elseif a >= 135 and a < 225 then
		if wall == "east" then
			return "west"
		elseif wall == "west" then
			return "east"
		elseif wall == "north" then
			return "south"
		else
			return "north"
		end
	elseif a >= 225 and a < 315 then
		-- -90° CW: local +X->world +Z(south), -X->-Z(north), +Z->-X(west), -Z->+X(east)
		if wall == "south" then
			return "east"
		elseif wall == "north" then
			return "west"
		elseif wall == "west" then
			return "south"
		else
			return "north"
		end
	end
	return wall
end

-- 벽면 직접 도장 문자(불투명 간판판 0건: Transparency=1 투명 캐리어 + BackgroundTransparency=1 SurfaceGui).
-- 이름은 BrandSign_ 또는 FacadeDong_ 접두사를 사용해 SignSurface.fixModelSigns 가 원거리 가시거리를 유지한다.
-- 화성드림파크 코어 쪽 벽: 창 줄을 따라 3층씩 바뀌는 황토·연분홍 판(2026 거리뷰)
local DREAM_PANELS = { Color3.fromRGB(206, 180, 106), Color3.fromRGB(228, 190, 174) }
-- 석미한아름 동별 고유 색(2026-04 거리뷰: 101 토프 / 102 로즈핑크 / 103 스틸블루)
local SEOKMI_ACCENTS: {
	[string]: {
		podium: Color3,
		band: Color3,
		header: Color3,
		corridorBands: boolean,
		folkPanel: boolean,
	},
} =
	{
		["vw-222-014318"] = {
			podium = Color3.fromRGB(168, 134, 128),
			band = Color3.fromRGB(154, 122, 118),
			header = Color3.fromRGB(58, 56, 58),
			corridorBands = false,
			folkPanel = true,
		},
		["vw-220-047325"] = {
			podium = Color3.fromRGB(214, 116, 152),
			band = Color3.fromRGB(230, 156, 184),
			header = Color3.fromRGB(54, 56, 62),
			corridorBands = true,
			folkPanel = false,
		},
		["vw-223-047324"] = {
			podium = Color3.fromRGB(116, 154, 196),
			band = Color3.fromRGB(158, 190, 224),
			header = Color3.fromRGB(50, 56, 64),
			corridorBands = true,
			folkPanel = false,
		},
	}
local CORRIDOR_OUT = 1.2 -- 복도식 동의 복도 폭(코어보다 안쪽)
local FONT_LATIN = "rbxasset://fonts/families/BuilderSans.json"

local function isAsciiText(text: string): boolean
	for i = 1, #text do
		if string.byte(text, i) >= 128 then
			return false
		end
	end
	return true
end

local function paintWallText(
	parent: Instance,
	opts: {
		name: string,
		size: Vector3,
		cf: CFrame,
		text: string,
		textColor: Color3,
		doubleSided: boolean?,
	}
): Part
	local p = Instance.new("Part")
	p.Name = opts.name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = opts.size * SPM
	p.CFrame = CFrame.new(opts.cf.Position * SPM) * opts.cf.Rotation
	p:SetAttribute("FacadeExact", true)
	p:SetAttribute("Scene1CustomSign", true)
	p.Parent = parent

	local aspect = if opts.size.Y > 0.01 then opts.size.X / opts.size.Y else 3
	local cw: number, ch: number
	if aspect >= 1 then
		ch = 104
		cw = math.clamp(math.floor(104 * aspect), 96, 1024)
	else
		cw = 160
		ch = math.clamp(math.floor(160 / math.max(aspect, 0.1)), 96, 1024)
	end

	local lum = 0.299 * opts.textColor.R + 0.587 * opts.textColor.G + 0.114 * opts.textColor.B
	local ascii = isAsciiText(opts.text)
	local fontFace = if ascii
		then Font.new(FONT_LATIN, Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal)
		else Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)

	local faces: { Enum.NormalId } = if opts.doubleSided == true
		then { Enum.NormalId.Back, Enum.NormalId.Front }
		else { Enum.NormalId.Back }

	for idx, face in faces do
		local sg = Instance.new("SurfaceGui")
		sg.Name = if idx == 1 then "WallPaint" else "WallPaintBack"
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.CanvasSize = Vector2.new(cw, ch)
		sg.MaxDistance = 2500
		sg.LightInfluence = 0.35
		sg.ZOffset = 0.05
		sg.Parent = p

		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(0.96, 0.94)
		label.Position = UDim2.fromScale(0.02, 0.03)
		label.BackgroundTransparency = 1
		label.Text = opts.text
		label.TextScaled = true
		label.TextColor3 = opts.textColor
		label.TextStrokeTransparency = 1
		label.FontFace = fontFace
		label.Parent = sg

		local stroke = Instance.new("UIStroke")
		stroke.Color = if lum > 0.65 then Color3.fromRGB(28, 32, 36) else opts.textColor
		stroke.Thickness = if lum > 0.65 then 1.5 elseif ascii then 1.8 else 2.0
		stroke.Transparency = if lum > 0.65 then 0.55 else 0.12
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
	end
	return p
end

-- 단지 주출입구 석재 문주/표지석 (Builder.applyRotation 역회전을 선적용해 정확한 월드 좌표·방향에 착지)
local function buildEntranceMonument(
	model: Model,
	entrance: FacadeTypes.ApartmentEntranceMonument,
	anchorOx: number,
	anchorOz: number,
	anchorRotYDeg: number
)
	local pivot = CFrame.new(anchorOx, 0, anchorOz)
	local invR = CFrame.Angles(0, -math.rad(anchorRotYDeg), 0)
	local baseWorldCF = CFrame.new(entrance.monumentX, 0, entrance.monumentZ)
		* CFrame.Angles(0, math.rad(entrance.monumentYawDeg), 0)
	local function toPreRot(localOffset: CFrame): CFrame
		local worldCF = baseWorldCF * localOffset
		return pivot * invR * (pivot:Inverse() * worldCF)
	end
	local function placeStone(
		name: string,
		size: Vector3,
		localCF: CFrame,
		color: Color3,
		mat: Enum.Material,
		cladding: string
	)
		local cf = toPreRot(localCF)
		local part = Geometry.box({
			name = name,
			size = size,
			position = cf.Position,
			color = color,
			parent = model,
			material = mat,
		})
		part.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		part:SetAttribute("Cladding", cladding)
	end

	-- 1) 화강석 기단 2) 주석재 표지석 몸체 3) 상단 진회색 캡석
	placeStone(
		"AptEntranceBase_" .. entrance.gateName,
		Vector3.new(4.0, 0.36, 0.96),
		CFrame.new(0, 0.18, 0),
		Color3.fromRGB(132, 130, 126),
		Enum.Material.Limestone,
		"granite_panel"
	)
	placeStone(
		"AptEntranceStone_" .. entrance.gateName,
		Vector3.new(3.5, 1.70, 0.46),
		CFrame.new(0, 0.36 + 0.85, 0),
		entrance.stoneColour,
		Enum.Material.Limestone,
		"granite_panel"
	)
	placeStone(
		"AptEntranceCap_" .. entrance.gateName,
		Vector3.new(3.64, 0.10, 0.54),
		CFrame.new(0, 0.36 + 1.70 + 0.05, 0),
		Color3.fromRGB(76, 80, 86),
		Enum.Material.Slate,
		"slate_stone"
	)
	-- 4) 양면 직접 음각 문자 (AptGateSign_ 접두사: Scene1SignKit 하이재킹 차단 + SignSurface GateSign 750stud 매칭)
	for _, side in { { s = 1, rot = 0, tag = "F" }, { s = -1, rot = 180, tag = "B" } } do
		paintWallText(model, {
			name = "AptGateSign_" .. entrance.gateName .. "_" .. side.tag,
			size = Vector3.new(3.2, 0.72, 0.02),
			cf = toPreRot(
				CFrame.new(0, 1.44, side.s * 0.25) * CFrame.Angles(0, math.rad(side.rot), 0)
			),
			text = entrance.text,
			textColor = entrance.textColour,
		})
		if entrance.subText ~= "" then
			paintWallText(model, {
				name = "AptGateSignSub_" .. entrance.gateName .. "_" .. side.tag,
				size = Vector3.new(2.8, 0.34, 0.02),
				cf = toPreRot(
					CFrame.new(0, 0.82, side.s * 0.25) * CFrame.Angles(0, math.rad(side.rot), 0)
				),
				text = entrance.subText,
				textColor = entrance.textColour,
			})
		end
	end
end

local function buildRoofSilhouette(
	model: Model,
	complex: FacadeTypes.ApartmentComplexProfile,
	ox: number,
	oz: number,
	width: number,
	depth: number,
	height: number,
	coreCount: number
)
	local parapet = parapetHeightFor(complex)
	local pt = 0.30
	-- 파라펫을 몸통 폭×깊이 안에 정확히 정렬하고 동·서 변을 inset 해 4개 모서리 Z-fighting 방지
	local edges = {
		{ size = Vector3.new(width, parapet, pt), off = Vector3.new(0, 0, depth / 2 - pt / 2) },
		{ size = Vector3.new(width, parapet, pt), off = Vector3.new(0, 0, -depth / 2 + pt / 2) },
		{
			size = Vector3.new(pt, parapet, math.max(0.5, depth - 2 * pt)),
			off = Vector3.new(width / 2 - pt / 2, 0, 0),
		},
		{
			size = Vector3.new(pt, parapet, math.max(0.5, depth - 2 * pt)),
			off = Vector3.new(-width / 2 + pt / 2, 0, 0),
		},
	}
	for _, edge in edges do
		local pp = Geometry.box({
			name = "Parapet",
			size = edge.size,
			position = Vector3.new(ox, height + parapet / 2, oz) + edge.off,
			color = complex.bodyColor,
			parent = model,
			material = Enum.Material.Plaster,
		})
		pp:SetAttribute("Cladding", "dryvit")
	end

	-- 옥상 상단 크라운/코핑 띠 (flat_parapet: 실측 0.14m 얇은 진회색 코핑 라인, 두꺼운 컬러 크라운 제거)
	local isFlatParapet = complex.roofStyle == "flat_parapet"
	local crownH = if isFlatParapet then 0.14 else 0.28
	local crownColor = if isFlatParapet
		then (complex.copingColor or Color3.fromRGB(76, 80, 84))
		else complex.accentBandColor
	local crownPad = if isFlatParapet then 0.12 else 0.32
	local crown = Geometry.box({
		name = if isFlatParapet then "RoofCoping" else "RoofCrown",
		size = Vector3.new(width + crownPad, crownH, depth + crownPad),
		position = Vector3.new(ox, height + parapet + crownH / 2, oz),
		color = crownColor,
		parent = model,
		material = if isFlatParapet then Enum.Material.Slate else Enum.Material.Concrete,
	})
	crown:SetAttribute("Cladding", if isFlatParapet then "slate_stone" else "painted_concrete")

	-- 선택적 최상단 파라펫 포인트 띠 (화성드림파크 등 얇은 테라코타 상단 트림)
	if isFlatParapet and complex.parapetAccentBand then
		local trimH = 0.42
		local trim = Geometry.box({
			name = "RoofParapetAccent",
			size = Vector3.new(width + 0.08, trimH, depth + 0.08),
			position = Vector3.new(ox, height + parapet - trimH / 2 - 0.10, oz),
			color = complex.parapetAccentBand,
			parent = model,
			material = Enum.Material.Plaster,
		})
		trim:SetAttribute("Cladding", "dryvit")
	end

	-- 옥상 방수 바닥
	Geometry.box({
		name = "RoofDeck",
		size = Vector3.new(
			math.max(1, width - 2 * pt - 0.04),
			0.14,
			math.max(1, depth - 2 * pt - 0.04)
		),
		position = Vector3.new(ox, height + 0.07, oz),
		color = Color3.fromRGB(118, 134, 120),
		parent = model,
		material = Enum.Material.Concrete,
	})

	local roofBaseY = height + parapet + crownH
	local pitchedRise = 0
	if complex.roofStyle == "pitched_slate" or complex.roofStyle == "pitched_warm" then
		-- 진짜 삼각 쐐기(Wedge) 경사 지붕 크라운 (앞·뒤 대칭 경사)
		local rise = math.clamp(depth * 0.16, 1.5, 2.4)
		pitchedRise = rise
		local halfD = depth * 0.46
		local wSpan = width - 0.4
		local isWarm = complex.roofStyle == "pitched_warm"
		local slopeMat = if isWarm then Enum.Material.ClayRoofTiles else Enum.Material.Slate
		local slopeRole = if isWarm then "RoofTile" else "WallSlateStone"
		local frontSlope = Geometry.box({
			name = "RoofSlopeFront",
			size = Vector3.new(wSpan, rise, halfD),
			position = Vector3.new(ox, roofBaseY + rise / 2, oz + halfD / 2),
			color = complex.roofColor,
			parent = model,
			material = slopeMat,
			shape = Enum.PartType.Wedge,
			rotationY = 180,
		})
		frontSlope:SetAttribute("Role", slopeRole)
		local backSlope = Geometry.box({
			name = "RoofSlopeBack",
			size = Vector3.new(wSpan, rise, halfD),
			position = Vector3.new(ox, roofBaseY + rise / 2, oz - halfD / 2),
			color = complex.roofColor,
			parent = model,
			material = slopeMat,
			shape = Enum.PartType.Wedge,
		})
		backSlope:SetAttribute("Role", slopeRole)
	elseif complex.roofStyle == "gable_pediment" then
		-- 석미한아름 실측(샷 15/16/18): 삼각 모자 지붕 없이 깔끔한 평지붕 단차 파라펫 + 코어 상부 파스텔 포인트
		for c = 1, coreCount do
			local cx = ox - width / 2 + width * (c - 0.5) / coreCount
			local pedW = math.min(6.4, width / coreCount * 0.48)
			for _, side in { { 1, 180 }, { -1, 0 } } do
				local ped = Geometry.box({
					name = string.format("RoofPediment_%d_%d", c, side[1]),
					size = Vector3.new(pedW, 1.35, 0.36),
					position = Vector3.new(
						cx,
						roofBaseY + 0.675,
						oz + side[1] * (depth / 2 - 0.18)
					),
					color = complex.secondaryAccentColor,
					parent = model,
					material = Enum.Material.Plaster,
				})
				ped:SetAttribute("Cladding", "dryvit")
				local cap = Geometry.box({
					name = string.format("RoofPedimentCap_%d_%d", c, side[1]),
					size = Vector3.new(pedW + 0.24, 0.14, 0.46),
					position = Vector3.new(cx, roofBaseY + 1.42, oz + side[1] * (depth / 2 - 0.18)),
					color = complex.accentBandColor,
					parent = model,
					material = Enum.Material.Concrete,
				})
				cap:SetAttribute("Cladding", "painted_concrete")
			end
		end
	elseif complex.roofStyle == "stepped_crown" then
		-- 현진에버빌 3차·오피스텔: 모던 단차 옥상 크라운 프레임
		local crownW = width * 0.62
		local crownH2 = 1.65
		for _, sz in { -1, 1 } do
			local bar = Geometry.box({
				name = if sz > 0 then "SteppedCrownSouth" else "SteppedCrownNorth",
				size = Vector3.new(crownW, crownH2, 0.34),
				position = Vector3.new(ox, roofBaseY + crownH2 / 2, oz + sz * (depth / 2 - 0.18)),
				color = complex.bodyColor,
				parent = model,
				material = Enum.Material.Plaster,
			})
			bar:SetAttribute("Cladding", "dryvit")
			local cap = Geometry.box({
				name = "SteppedCrownCap",
				size = Vector3.new(crownW + 0.3, 0.16, 0.48),
				position = Vector3.new(
					ox,
					roofBaseY + crownH2 + 0.08,
					oz + sz * (depth / 2 - 0.18)
				),
				color = complex.accentBandColor,
				parent = model,
				material = Enum.Material.Metal,
			})
			cap:SetAttribute("FacadeExact", true)
		end
	end

	-- 코어별 엘리베이터 기계실 (flat_parapet 는 북측 계단/승강기 코어 자체가 옥상 위로 +3.2m 돌출하므로 중복 기계실 생략)
	if not isFlatParapet then
		local mrH = math.max(2.3, pitchedRise + 0.95)
		for c = 1, coreCount do
			local cx = ox - width / 2 + width * (c - 0.5) / coreCount
			local mr = Geometry.box({
				name = string.format("MachineRoom_%d", c),
				size = Vector3.new(3.4, mrH, 3.0),
				position = Vector3.new(cx, roofBaseY + mrH / 2, oz - depth * 0.14),
				color = complex.bodyColor,
				parent = model,
				material = Enum.Material.Plaster,
			})
			mr:SetAttribute("Cladding", "dryvit")
			Geometry.box({
				name = string.format("MachineRoomCap_%d", c),
				size = Vector3.new(3.6, 0.14, 3.2),
				position = Vector3.new(cx, roofBaseY + mrH + 0.07, oz - depth * 0.14),
				color = complex.trimColor,
				parent = model,
				material = Enum.Material.Concrete,
			})
		end
	end
end

-- 비아파트 대형 건물 (성희여자고등학교 · 남광빌딩 · 힐스타)
local function buildInstitutionalOrCommercial(
	model: Model,
	complex: FacadeTypes.ApartmentComplexProfile,
	_rawName: string,
	ox: number,
	oz: number,
	width: number,
	depth: number,
	floors: number,
	floorHeight: number,
	southDoorX: number
)
	local height = floors * floorHeight
	local isSchool = complex.buildingType == "school"
	local podiumFloors = math.min(math.max(1, complex.podiumFloors), floors)
	local podiumH = podiumFloors * floorHeight
	local upperH = math.max(0, height - podiumH)

	-- 1층 기단부는 외곽 얇은 껍데기(PodiumBase1F_*)로 짓고 남측 로비 출입구(southDoorX)와
	-- 북측 중앙 출입구(ox)를 열어 ApartmentInterior / TraversalProbe 통과를 100% 보장한다.
	local podPad = 0.04
	local podWallT = 0.10
	local podX0 = ox - width / 2 - podPad
	local podX1 = ox + width / 2 + podPad
	local podZ0 = oz - depth / 2 - podPad
	local podZ1 = oz + depth / 2 + podPad
	local podD = depth + podPad * 2
	local doorH = math.min(2.50, floorHeight - 0.12)

	if podiumH > floorHeight + 0.15 then
		local podUpperH = podiumH - floorHeight
		local pod = Geometry.box({
			name = "PodiumBase",
			size = Vector3.new(width + podPad * 2, podUpperH, podD),
			position = Vector3.new(ox, floorHeight + podUpperH / 2, oz),
			color = complex.podiumColor,
			parent = model,
			material = Enum.Material.Limestone,
		})
		pod:SetAttribute("Cladding", "granite_panel")
	end

	local function addInstPod1F(name: string, size: Vector3, pos: Vector3)
		local p = Geometry.box({
			name = name,
			size = size,
			position = pos,
			color = complex.podiumColor,
			parent = model,
			material = Enum.Material.Limestone,
		})
		p:SetAttribute("Cladding", "granite_panel")
	end
	addInstPod1F(
		"PodiumBase1F_E",
		Vector3.new(podWallT, floorHeight, podD),
		Vector3.new(podX1 - podWallT / 2, floorHeight / 2, oz)
	)
	addInstPod1F(
		"PodiumBase1F_W",
		Vector3.new(podWallT, floorHeight, podD),
		Vector3.new(podX0 + podWallT / 2, floorHeight / 2, oz)
	)
	local function addInstDoorWall(tag: string, wallZ: number, doorCenter: number, doorHalf: number)
		local leftEnd = math.max(podX0 + podWallT, doorCenter - doorHalf)
		local rightStart = math.min(podX1 - podWallT, doorCenter + doorHalf)
		if leftEnd - (podX0 + podWallT) > 0.08 then
			addInstPod1F(
				"PodiumBase1F_" .. tag .. "_L",
				Vector3.new(leftEnd - (podX0 + podWallT), floorHeight, podWallT),
				Vector3.new((podX0 + podWallT + leftEnd) / 2, floorHeight / 2, wallZ)
			)
		end
		if (podX1 - podWallT) - rightStart > 0.08 then
			addInstPod1F(
				"PodiumBase1F_" .. tag .. "_R",
				Vector3.new((podX1 - podWallT) - rightStart, floorHeight, podWallT),
				Vector3.new((rightStart + podX1 - podWallT) / 2, floorHeight / 2, wallZ)
			)
		end
		if rightStart > leftEnd and floorHeight - doorH > 0.08 then
			addInstPod1F(
				"PodiumBase1F_" .. tag .. "_Header",
				Vector3.new(rightStart - leftEnd, floorHeight - doorH, podWallT),
				Vector3.new((leftEnd + rightStart) / 2, (doorH + floorHeight) / 2, wallZ)
			)
		end
	end
	addInstDoorWall("S", podZ1 - podWallT / 2, southDoorX, 1.20)
	addInstDoorWall("N", podZ0 + podWallT / 2, ox, 1.15)

	if upperH > 0.2 then
		local body = Geometry.box({
			name = "Body",
			size = Vector3.new(width, upperH, depth),
			position = Vector3.new(ox, podiumH + upperH / 2, oz),
			color = complex.bodyColor,
			parent = model,
			material = if isSchool then Enum.Material.Plaster else Enum.Material.Limestone,
		})
		body:SetAttribute("Cladding", if isSchool then "dryvit" else "granite_panel")
	end

	-- 층간 띠 + 연속 주간 리본 창호 + 전층 수직 기둥 (성희여고 540파트 → ~70파트 절감, 짙은 네이비 유리 제거)
	local cols = math.clamp(math.floor(width / 4.8), 3, 14)
	local usable = math.max(2.0, width - 2.4)
	local winH = math.clamp(floorHeight * 0.56, 1.4, 2.0)
	local glassCol = daylightGlass(complex.glassColor)

	for f = 1, floors do
		local fy = (f - 1) * floorHeight
		if f > 1 then
			local band = Geometry.box({
				name = string.format("FloorBand_%d", f),
				size = Vector3.new(width + 0.16, 0.24, depth + 0.16),
				position = Vector3.new(ox, fy, oz),
				color = if isSchool then complex.accentBandColor else complex.trimColor,
				parent = model,
				material = Enum.Material.Concrete,
			})
			band:SetAttribute("Cladding", "painted_concrete")
		end
		local wy = fy + floorHeight * 0.54
		local podOff = if f <= complex.podiumFloors then 0.04 else 0
		for _, sz in { 1, -1 } do
			local fz = oz + sz * (depth / 2 + podOff)
			Geometry.box({
				name = string.format("InteriorBacking_F%d_%d", f, sz),
				size = Vector3.new(usable, winH, 0.025),
				position = Vector3.new(ox, wy, fz + sz * 0.02),
				color = DAYLIGHT_INTERIOR,
				parent = model,
				material = Enum.Material.SmoothPlastic,
				castShadow = false,
				canCollide = false,
			})
			local gl = Geometry.box({
				name = string.format("WindowRibbon_F%d_%d", f, sz),
				size = Vector3.new(usable, winH, 0.04),
				position = Vector3.new(ox, wy, fz + sz * 0.055),
				color = glassCol,
				parent = model,
				material = Enum.Material.Glass,
				transparency = 0.38,
				castShadow = false,
				canCollide = false,
			})
			gl.Reflectance = 0.42
			gl:SetAttribute("FacadeExact", true)
			local sill = Geometry.box({
				name = string.format("WindowSill_F%d_%d", f, sz),
				size = Vector3.new(usable + 0.16, 0.08, 0.14),
				position = Vector3.new(ox, wy - winH / 2 - 0.04, fz + sz * 0.07),
				color = complex.sashColor,
				parent = model,
				material = Enum.Material.Concrete,
				castShadow = false,
				canCollide = false,
			})
			sill:SetAttribute("Role", "WindowSill")
		end
	end
	-- 전층 수직 프레임 기둥 (연속 리본 창을 교실/오피스 베이로 분절)
	local pitch = usable / cols
	for _, sz in { 1, -1 } do
		local fz = oz + sz * (depth / 2 + 0.09)
		for c = 0, cols do
			local mx = ox - usable / 2 + pitch * c
			local mull = Geometry.box({
				name = string.format("FacadePier_%d_%d", sz, c),
				size = Vector3.new(0.42, height - 0.2, 0.12),
				position = Vector3.new(mx, height / 2, fz),
				color = complex.bodyColor,
				parent = model,
				material = if isSchool then Enum.Material.Plaster else Enum.Material.Limestone,
				castShadow = false,
				canCollide = false,
			})
			mull:SetAttribute("Cladding", if isSchool then "dryvit" else "granite_panel")
		end
	end

	-- 중앙 현관 캐노피 (비충돌)
	Geometry.box({
		name = "EntranceCanopy",
		size = Vector3.new(math.min(8.0, width * 0.25), 0.34, 2.6),
		position = Vector3.new(ox, 3.2, oz + depth / 2 + 1.3),
		color = complex.trimColor,
		parent = model,
		material = Enum.Material.Concrete,
		canCollide = false,
	})
	if complex.brandText ~= "" then
		local instPara = parapetHeightFor(complex)
		paintWallText(model, {
			name = "AptBrandSign_Inst",
			size = Vector3.new(math.min(width * 0.48, 12.0), math.min(2.0, instPara + 0.2), 0.02),
			cf = CFrame.new(ox, height + instPara * 0.5, oz + depth / 2 + 0.04),
			text = complex.brandText,
			textColor = complex.brandColor,
		})
	end

	buildRoofSilhouette(model, complex, ox, oz, width, depth, height, 1)
	model:SetAttribute("buildingType", complex.buildingType)
	model:SetAttribute("complexKey", complex.key)
end

function Apartment.build(record: any): Model
	local params = record.params
	local rawName: string = tostring(params.name or record.name or "Apartment")
	local seedKey = tostring(record.id or "") .. ":" .. rawName
	local h = hashKey(seedKey)

	local complex, dongOv = ApartmentComplexes.resolve(tostring(record.id or ""), rawName)

	local offsetX: number = params.offsetX or 0
	local offsetZ: number = params.offsetZ or 0
	local width: number = params.width or 24
	local depth: number = params.depth or 12
	local floorHeight: number = params.floorHeight or 2.95
	local rawFloors: number = (dongOv and dongOv.floors) or params.floors or 12
	local floors: number = if complex.buildingType == "apartment"
		then math.clamp(rawFloors, 3, 20)
		else math.clamp(rawFloors, 1, 15)
	local unitsPerFloor: number = (dongOv and dongOv.units)
		or params.unitsPerFloor
		or math.max(2, math.floor(width / 13 + 0.5))

	local model = Instance.new("Model")
	model.Name = rawName
	model:SetAttribute("style", complex.key)
	model:SetAttribute("buildingType", complex.buildingType)
	model:SetAttribute("complexKey", complex.key)
	model:SetAttribute("blockId", record.id)
	model:SetAttribute("floors", floors)
	model:SetAttribute("floorHeight", floorHeight)
	model:SetAttribute("verified", (dongOv and dongOv.verified) or record.verified == true)

	-- 비아파트 대형 건물(성희여자고등학교·남광빌딩·힐스타 등) 분기
	if complex.buildingType ~= "apartment" then
		local instDoorX = if params.corePosition == "side"
			then offsetX + width / 2 - 2.0
			else offsetX
		buildInstitutionalOrCommercial(
			model,
			complex,
			rawName,
			offsetX,
			offsetZ,
			width,
			depth,
			floors,
			floorHeight,
			instDoorX
		)
		model:SetAttribute("blockId", record.id)
		return model
	end

	local parsedDong = string.match(rawName, "(%d+)동")
	local numberText: string = if dongOv and dongOv.dongNumber ~= ""
		then dongOv.dongNumber
		elseif params.surveyedDong then tostring(params.surveyedDong)
		elseif parsedDong then parsedDong
		elseif params.number and record.source ~= "vworld" then tostring(params.number)
		else tostring(101 + (h % 5))

	local doBalcony: boolean = if params.balcony == nil then true else params.balcony
	local height = floors * floorHeight
	local podiumFloors = math.min(complex.podiumFloors, math.max(1, floors - 2))
	local podiumH = podiumFloors * floorHeight
	local upperH = height - podiumH
	local coreCount = math.clamp(math.ceil(unitsPerFloor / 2), 1, 4)
	local coreXs: { number } = {}
	for c = 1, coreCount do
		coreXs[c] = offsetX - width / 2 + width * (c - 0.5) / coreCount
	end
	local southDoorX = if params.corePosition == "side" then offsetX + width / 2 - 2.0 else offsetX

	-- 1) 1~podiumFloors 기단부 + 상층 밝은 도장 몸통.
	--    1층(y=0..floorHeight)은 외곽 얇은 껍데기(PodiumBase1F_*)로 짓고 남측 로비 출입구(southDoorX)와
	--    북측 모든 코어 현관(coreXs)을 비워 ApartmentInterior / TraversalProbe 통과를 100% 보장한다.
	local isSeokmi = complex.key == "seokmi"
	local seokmiAccent = if isSeokmi then SEOKMI_ACCENTS[tostring(record.id or "")] else nil
	local blockPodiumColor = if seokmiAccent then seokmiAccent.podium else complex.podiumColor
	local useGranitePodium = complex.lowerBaseStyle == "granite_panel"
	local southPad = if doBalcony then 0.02 else 0.05
	local podPad = if useGranitePodium then 0.07 else 0.04
	local podD = depth + podPad + southPad
	local podZ = offsetZ - (podPad - southPad) / 2
	local podMat = if useGranitePodium then Enum.Material.Limestone else Enum.Material.Plaster
	local podClad = if useGranitePodium then "granite_panel" else "dryvit"
	local northZ = offsetZ - depth / 2
	local southZ = offsetZ + depth / 2

	if podiumFloors >= 2 then
		local podUpperH = podiumH - floorHeight
		local podium = Geometry.box({
			name = "PodiumBase",
			size = Vector3.new(width + podPad * 2, podUpperH, podD),
			position = Vector3.new(offsetX, floorHeight + podUpperH / 2, podZ),
			color = blockPodiumColor,
			parent = model,
			material = podMat,
		})
		podium:SetAttribute("Cladding", podClad)
	end

	local function addPod1F(name: string, size: Vector3, pos: Vector3)
		local p = Geometry.box({
			name = name,
			size = size,
			position = pos,
			color = blockPodiumColor,
			parent = model,
			material = podMat,
		})
		p:SetAttribute("Cladding", podClad)
	end
	local podWallT = 0.10
	local podX0 = offsetX - width / 2 - podPad
	local podX1 = offsetX + width / 2 + podPad
	addPod1F(
		"PodiumBase1F_E",
		Vector3.new(podWallT, floorHeight, podD),
		Vector3.new(podX1 - podWallT / 2, floorHeight / 2, podZ)
	)
	addPod1F(
		"PodiumBase1F_W",
		Vector3.new(podWallT, floorHeight, podD),
		Vector3.new(podX0 + podWallT / 2, floorHeight / 2, podZ)
	)
	-- 남측 1층 외피: southDoorX ±1.15m × 2.50m 개방
	local sWallZ = southZ + southPad - podWallT / 2
	local sDoorHalf = 1.15
	local sDoorH = math.min(2.50, floorHeight - 0.12)
	local sLeftEnd = math.max(podX0 + podWallT, southDoorX - sDoorHalf)
	local sRightStart = math.min(podX1 - podWallT, southDoorX + sDoorHalf)
	if sLeftEnd - (podX0 + podWallT) > 0.08 then
		addPod1F(
			"PodiumBase1F_S_L",
			Vector3.new(sLeftEnd - (podX0 + podWallT), floorHeight, podWallT),
			Vector3.new((podX0 + podWallT + sLeftEnd) / 2, floorHeight / 2, sWallZ)
		)
	end
	if (podX1 - podWallT) - sRightStart > 0.08 then
		addPod1F(
			"PodiumBase1F_S_R",
			Vector3.new((podX1 - podWallT) - sRightStart, floorHeight, podWallT),
			Vector3.new((sRightStart + podX1 - podWallT) / 2, floorHeight / 2, sWallZ)
		)
	end
	if floorHeight - sDoorH > 0.08 then
		addPod1F(
			"PodiumBase1F_S_Header",
			Vector3.new(sRightStart - sLeftEnd, floorHeight - sDoorH, podWallT),
			Vector3.new((sLeftEnd + sRightStart) / 2, (sDoorH + floorHeight) / 2, sWallZ)
		)
	end
	-- 북측 1층 외피: 모든 코어 현관(coreXs ±1.20m × 2.50m) 개방
	local nWallZ = northZ - podPad + podWallT / 2
	local nDoorHalf = 1.20
	local nCursor = podX0 + podWallT
	for c = 1, coreCount do
		local cL = math.max(nCursor, coreXs[c] - nDoorHalf)
		local cR = math.min(podX1 - podWallT, coreXs[c] + nDoorHalf)
		if cL - nCursor > 0.08 then
			addPod1F(
				string.format("PodiumBase1F_N_%d", c),
				Vector3.new(cL - nCursor, floorHeight, podWallT),
				Vector3.new((nCursor + cL) / 2, floorHeight / 2, nWallZ)
			)
		end
		if cR > cL and floorHeight - sDoorH > 0.08 then
			addPod1F(
				string.format("PodiumBase1F_N_Header_%d", c),
				Vector3.new(cR - cL, floorHeight - sDoorH, podWallT),
				Vector3.new((cL + cR) / 2, (sDoorH + floorHeight) / 2, nWallZ)
			)
		end
		nCursor = math.max(nCursor, cR)
	end
	if (podX1 - podWallT) - nCursor > 0.08 then
		addPod1F(
			string.format("PodiumBase1F_N_%d", coreCount + 1),
			Vector3.new((podX1 - podWallT) - nCursor, floorHeight, podWallT),
			Vector3.new((nCursor + podX1 - podWallT) / 2, floorHeight / 2, nWallZ)
		)
	end

	local body = Geometry.box({
		name = "Body",
		size = Vector3.new(width, upperH, depth),
		position = Vector3.new(offsetX, podiumH + upperH / 2, offsetZ),
		color = complex.bodyColor,
		parent = model,
		material = Enum.Material.Plaster,
	})
	body:SetAttribute("Cladding", "dryvit")

	-- 기단 상단 코니스(석재 기단 또는 2층 이상 저층 도장 경계선)
	if useGranitePodium or podiumFloors >= 2 then
		local corSouthPad = if doBalcony then 0 else 0.08
		local corPad = if useGranitePodium then 0.16 else 0.06
		local corD = depth + corPad + corSouthPad
		local corZ = offsetZ - (corPad - corSouthPad) / 2
		local podCap = Geometry.box({
			name = "PodiumCornice",
			size = Vector3.new(width + corPad * 2, if useGranitePodium then 0.22 else 0.10, corD),
			position = Vector3.new(offsetX, podiumH, corZ),
			color = complex.trimColor,
			parent = model,
			material = Enum.Material.Concrete,
		})
		podCap:SetAttribute("Cladding", "painted_concrete")
	end

	-- 2) 수평 그래픽 액센트 띠 (실측에서 명시적으로 hasFrontAccentBands == true 인 경우에만 생성; 가짜 녹색 띠 금지)
	if complex.hasFrontAccentBands == true then
		local bandSouthPad = if doBalcony then 0 else 0.08
		local bandD = depth + 0.08 + bandSouthPad
		local bandZ = offsetZ - (0.08 - bandSouthPad) / 2
		local accentFloors = { podiumFloors + 1, math.floor(floors * 0.62), floors - 1 }
		for _, af in accentFloors do
			if af >= 2 and af < floors then
				local band = Geometry.box({
					name = string.format("ComplexAccentBand_F%d", af),
					size = Vector3.new(width + 0.10, 0.36, bandD),
					position = Vector3.new(offsetX, af * floorHeight, bandZ),
					color = if af == floors - 1
						then complex.secondaryAccentColor
						else complex.accentBandColor,
					parent = model,
					material = Enum.Material.Plaster,
				})
				band:SetAttribute("Cladding", "dryvit")
			end
		end
	end

	-- 3) 동·서 박공벽 마감 (outer_corner_strip: 석미 14% 외곽 파스텔 세로띠만, plain: 무지 백색+미세 층간 줄눈)
	local gableStyle = complex.gableStyle or "legacy_stripe"
	local themes = complex.gableThemes
	local themeIdx = if dongOv and dongOv.gableThemeIdx
		then dongOv.gableThemeIdx
		else ((h % math.max(1, #themes)) + 1)
	local gableTheme = themes[themeIdx] or themes[1]
	if gableStyle == "outer_corner_strip" and gableTheme then
		-- 석미한아름 실측: 남측 외곽 모서리 14% 폭만 얇은 파스텔 수직 띠 + 미세 층간 줄눈
		local stripW = depth * 0.14
		local stripZ = offsetZ + depth * 0.5 - stripW * 0.5 - 0.18
		for _, side in { { name = "East", dir = 1 }, { name = "West", dir = -1 } } do
			local sx = offsetX + side.dir * (width / 2 + 0.025)
			local sp = Geometry.box({
				name = "SideCornerStripe_" .. side.name,
				size = Vector3.new(0.05, upperH + parapetHeightFor(complex), stripW),
				position = Vector3.new(
					sx,
					podiumH + (upperH + parapetHeightFor(complex)) / 2,
					stripZ
				),
				color = gableTheme.stripe,
				parent = model,
				material = Enum.Material.Plaster,
				castShadow = false,
				canCollide = false,
			})
			sp:SetAttribute("Cladding", "dryvit")
		end
		-- 미세 콘크리트 층간 줄눈 (3층 간격으로 가볍게)
		local seamCol = Color3.fromRGB(230, 229, 226)
		for f = podiumFloors + 3, floors - 1, 3 do
			local sy = f * floorHeight
			for _, side in { { name = "East", dir = 1 }, { name = "West", dir = -1 } } do
				Geometry.box({
					name = string.format("GableSeam_%s_%d", side.name, f),
					size = Vector3.new(0.02, 0.05, depth - 0.2),
					position = Vector3.new(offsetX + side.dir * (width / 2 + 0.012), sy, offsetZ),
					color = seamCol,
					parent = model,
					material = Enum.Material.SmoothPlastic,
					castShadow = false,
					canCollide = false,
				})
			end
		end
	elseif gableStyle == "plain" then
		-- 현진에버빌 3차 등: 넓은 녹색/베이지 수직 띠 0건, 미세 층간 줄눈만
		local seamCol = Color3.fromRGB(226, 224, 220)
		for f = podiumFloors + 3, floors - 1, 3 do
			local sy = f * floorHeight
			for _, side in { { name = "East", dir = 1 }, { name = "West", dir = -1 } } do
				Geometry.box({
					name = string.format("GableSeam_%s_%d", side.name, f),
					size = Vector3.new(0.02, 0.05, depth - 0.2),
					position = Vector3.new(offsetX + side.dir * (width / 2 + 0.012), sy, offsetZ),
					color = seamCol,
					parent = model,
					material = Enum.Material.SmoothPlastic,
					castShadow = false,
					canCollide = false,
				})
			end
		end
	elseif gableStyle == "legacy_stripe" and gableTheme then
		local stripeDepth = depth * 0.44
		local stripeZ = offsetZ - depth * 0.16
		for _, side in { { name = "East", dir = 1 }, { name = "West", dir = -1 } } do
			local sx = offsetX + side.dir * (width / 2 + 0.06)
			local sp = Geometry.box({
				name = "SideAccent_" .. side.name,
				size = Vector3.new(0.12, upperH, stripeDepth),
				position = Vector3.new(sx, podiumH + upperH / 2, stripeZ),
				color = gableTheme.stripe,
				parent = model,
				material = Enum.Material.Plaster,
			})
			sp:SetAttribute("Cladding", "dryvit")
			if gableTheme.edgeAccent then
				local edge = Geometry.box({
					name = "SideEdgeAccent_" .. side.name,
					size = Vector3.new(0.13, upperH, depth * 0.14),
					position = Vector3.new(sx, podiumH + upperH / 2, offsetZ + depth * 0.24),
					color = gableTheme.edgeAccent,
					parent = model,
					material = Enum.Material.Plaster,
				})
				edge:SetAttribute("Cladding", "dryvit")
			end
		end
	end

	-- 4) 남측(+Z) 기본 발코니(KitFacade 가 근경·중경에서 BalconyKit.stack 으로 정밀 교체)
	if doBalcony then
		for f = 1, floors do
			local slabY = (f - 1) * floorHeight + 0.14
			Geometry.box({
				name = string.format("Balcony_%d", f),
				size = Vector3.new(width, 0.26, 1.35),
				position = Vector3.new(offsetX, slabY, offsetZ + depth / 2 + 0.68),
				color = if f <= podiumFloors then blockPodiumColor else complex.trimColor,
				parent = model,
				material = Enum.Material.Concrete,
			})
			Geometry.box({
				name = string.format("Rail_%d", f),
				size = Vector3.new(width, 0.95, 0.15),
				position = Vector3.new(offsetX, slabY + 0.60, offsetZ + depth / 2 + 1.28),
				color = if f <= podiumFloors then blockPodiumColor else complex.bodyColor,
				parent = model,
				material = Enum.Material.Plaster,
				canCollide = false,
			})
		end
	end

	-- 5) 북측(-Z) 다중 계단·엘리베이터 코어(2세대당 1코어) + 1층 실측 현관 로비 포털(개방형 통로)
	--    flat_parapet 단지는 코어 샤프트가 평지붕 파라펫 위로 돌출(ref/apartment_real.png)
	local isDream = complex.key == "hwaseong"
	local isEverville = complex.key == "hyunjin1"
		or complex.key == "hyunjin2"
		or complex.key == "hyunjin3"
	local coreW = if isDream then 4.4 else 3.4
	local hasCorridor = seokmiAccent ~= nil and seokmiAccent.corridorBands
	local coreD = if hasCorridor then 2.3 elseif isDream then 2.0 else 1.35
	local stripDx = if isDream then 1.2 else 0
	local aptGlass = daylightGlass(complex.glassColor)
	local parapetH = parapetHeightFor(complex)
	local isFlatRoof = complex.roofStyle == "flat_parapet"
	local shaftH = if isFlatRoof
		then (height + parapetH + (if isDream then 4.6 else 3.2))
		else height
	local copingCol = complex.copingColor or Color3.fromRGB(76, 80, 84)
	local shaftColor = if isDream
		then Color3.fromRGB(244, 244, 242)
		elseif seokmiAccent then seokmiAccent.podium
		else complex.bodyColor
	local towerFrontZ = northZ - coreD + 0.15

	-- 석미한아름 101동 박공 중앙 기하학 색띠(2026-04 거리뷰 U3XaIj8) & 102/103동 북측 복도 파라펫 색띠(DU-1Pdm/ia8USZL)
	if seokmiAccent and seokmiAccent.folkPanel then
		local blocks = {
			{ yF = 0.57, hF = 0.055, col = Color3.fromRGB(210, 148, 132) },
			{ yF = 0.51, hF = 0.045, col = Color3.fromRGB(186, 198, 170) },
			{ yF = 0.46, hF = 0.038, col = Color3.fromRGB(224, 196, 138) },
		}
		for _, side in { { tag = "E", dir = 1 }, { tag = "W", dir = -1 } } do
			local gx = offsetX + side.dir * (width / 2 + 0.05)
			for idx, blk in blocks do
				Geometry.box({
					name = string.format("SeokmiFolkBand_%s_%d", side.tag, idx),
					size = Vector3.new(0.04, blk.hF * height, depth * 0.78),
					position = Vector3.new(gx, blk.yF * height, offsetZ),
					color = blk.col,
					parent = model,
					material = Enum.Material.Plaster,
					castShadow = false,
					canCollide = false,
				})
			end
		end
	end
	-- 복도식: 층마다 복도 바닥판과 난간벽이 띠로 이어지고, 1층 복도만 유리로 막혀 있다(거리뷰 UmkctjbcMB·JEosG8tAX9)
	if hasCorridor and seokmiAccent then
		local frontZ = northZ - CORRIDOR_OUT
		local function strip(
			name: string,
			x: number,
			y: number,
			z: number,
			sz: Vector3,
			color: Color3,
			mat: Enum.Material?
		): BasePart
			return Geometry.box({
				name = name,
				size = sz,
				position = Vector3.new(x, y, z),
				color = color,
				parent = model,
				material = mat or Enum.Material.Plaster,
				canCollide = true,
			})
		end
		local midZ = northZ - CORRIDOR_OUT / 2
		for f = 2, floors do
			local y0 = (f - 1) * floorHeight
			local tone = if f <= podiumFloors then seokmiAccent.podium else seokmiAccent.band
			strip(
				"CorridorSlab",
				offsetX,
				y0 - 0.02,
				midZ,
				Vector3.new(width, 0.16, CORRIDOR_OUT),
				Color3.fromRGB(206, 204, 198)
			)
			strip(
				"CorridorParapet",
				offsetX,
				y0 + 0.5,
				frontZ + 0.06,
				Vector3.new(width, 1.24, 0.12),
				tone
			)
			for _, sx in { -1, 1 } do
				strip(
					"CorridorEnd",
					offsetX + sx * (width / 2 - 0.06),
					y0 + 0.5,
					midZ,
					Vector3.new(0.12, 1.24, CORRIDOR_OUT),
					tone
				)
			end
		end
		strip(
			"CorridorRoof",
			offsetX,
			height - 0.05,
			midZ,
			Vector3.new(width, 0.2, CORRIDOR_OUT),
			seokmiAccent.band
		)
		-- 1층: 현관 옆을 비우고 아래는 벽, 위는 흰 새시 유리
		local edges: { number } = { offsetX - width / 2 }
		for c = 1, coreCount do
			local cx = offsetX - width / 2 + width * (c - 0.5) / coreCount
			table.insert(edges, cx - 2.9)
			table.insert(edges, cx + 2.9)
		end
		table.insert(edges, offsetX + width / 2)
		for i = 1, #edges - 1, 2 do
			local x0, x1 = edges[i], edges[i + 1]
			local cx, len = (x0 + x1) / 2, x1 - x0
			strip(
				"CorridorBase",
				cx,
				0.8,
				frontZ + 0.06,
				Vector3.new(len, 1.6, 0.12),
				seokmiAccent.podium
			)
			local glass = strip(
				"CorridorGlass",
				cx,
				2.25,
				frontZ + 0.06,
				Vector3.new(len, 1.24, 0.04),
				Color3.fromRGB(150, 172, 178),
				Enum.Material.Glass
			)
			glass.Transparency = 0.35
			glass:SetAttribute("FacadeExact", true)
			local n = math.max(2, math.floor(len / 1.5))
			for k = 0, n do
				strip(
					"CorridorSash",
					x0 + len * k / n,
					2.25,
					frontZ + 0.05,
					Vector3.new(0.07, 1.24, 0.09),
					Color3.fromRGB(236, 238, 238)
				)
			end
			for _, y in { 1.64, 2.84 } do
				strip(
					"CorridorSash",
					cx,
					y,
					frontZ + 0.05,
					Vector3.new(len, 0.08, 0.1),
					Color3.fromRGB(236, 238, 238)
				)
			end
		end
	end

	-- 현진에버빌 3차 301동(동)·304동(서) 저층 회색 박공 목재 루버 장식 프레임(거리뷰 GlHJWVib9d·rurD7dHfEtn)
	if record.id == "vw-332-015851" or record.id == "vw-336-048493" then
		local dir = if record.id == "vw-332-015851" then 1 else -1
		local lx = offsetX + dir * (width / 2 + podPad + 0.04)
		local woodCol = Color3.fromRGB(136, 94, 62)
		for _, dz in { -2.8, 0, 2.8 } do
			Geometry.box({
				name = "GableWoodScreen",
				size = Vector3.new(0.06, 4.9, 1.9),
				position = Vector3.new(lx, 3.05, offsetZ + dz),
				color = woodCol,
				parent = model,
				material = Enum.Material.WoodPlanks,
				castShadow = false,
				canCollide = false,
			})
		end
		Geometry.box({
			name = "GableWoodCap",
			size = Vector3.new(0.10, 0.14, 7.9),
			position = Vector3.new(lx, 5.55, offsetZ),
			color = Color3.fromRGB(86, 62, 46),
			parent = model,
			material = Enum.Material.Wood,
			castShadow = false,
			canCollide = false,
		})
	end

	local function addPitchedWedge(
		name: string,
		pos: Vector3,
		size: Vector3,
		rotYRad: number,
		color: Color3,
		mat: Enum.Material
	)
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Anchored = true
		w.CanCollide = false
		w.CanTouch = false
		w.CastShadow = true
		w.Material = mat
		w.Color = color
		w.Size = size * SPM
		w.CFrame = CFrame.new(pos * SPM) * CFrame.Angles(0, rotYRad, 0)
		w.Parent = model
		return w
	end

	local function dreamUnitRange(c: number): string
		if coreCount == 2 then
			return if c == 1
				then ("2 - " .. numberText .. " - 1")
				else ("4 - " .. numberText .. " - 3")
		end
		if c == 1 then
			return "2 - " .. numberText .. " - 1"
		elseif c == 2 then
			return "5 - " .. numberText .. " - 3"
		end
		return "7 - " .. numberText .. " - 6"
	end

	for c = 1, coreCount do
		local coreX = coreXs[c]
		-- 코어 수직 돌출 샤프트(2층 이상만 솔리드, 1층은 개방형 워크인 현관 베스티블)
		local upperShaftH = math.max(1.0, shaftH - floorHeight)
		local shaft = Geometry.box({
			name = string.format("Core_%d", c),
			size = Vector3.new(coreW, upperShaftH, coreD),
			position = Vector3.new(coreX, floorHeight + upperShaftH / 2, northZ - coreD / 2 + 0.15),
			color = shaftColor,
			parent = model,
			material = Enum.Material.Plaster,
		})
		shaft:SetAttribute("Cladding", "dryvit")
		if isFlatRoof then
			local cap = Geometry.box({
				name = string.format("CoreCap_%d", c),
				size = Vector3.new(coreW + 0.14, 0.14, coreD + 0.14),
				position = Vector3.new(coreX, shaftH + 0.07, northZ - coreD / 2 + 0.15),
				color = copingCol,
				parent = model,
				material = Enum.Material.Slate,
			})
			cap:SetAttribute("Cladding", "slate_stone")
			if isEverville then
				-- 현진에버빌 1·2·3차 계단탑 최상단 짙은 갈색 삼각 박공 지붕 모자
				local capCol = Color3.fromRGB(92, 56, 44)
				local halfW = (coreW + 0.36) / 2
				local capRise = 0.72
				local capY = shaftH + 0.14 + capRise / 2
				local capZ = northZ - coreD / 2 + 0.15
				addPitchedWedge(
					string.format("CoreGableL_%d", c),
					Vector3.new(coreX - halfW / 2, capY, capZ),
					Vector3.new(coreD + 0.24, capRise, halfW),
					math.pi / 2,
					capCol,
					Enum.Material.Slate
				)
				addPitchedWedge(
					string.format("CoreGableR_%d", c),
					Vector3.new(coreX + halfW / 2, capY, capZ),
					Vector3.new(coreD + 0.24, capRise, halfW),
					-math.pi / 2,
					capCol,
					Enum.Material.Slate
				)
			end
		end

		-- 코어 수직 계단실 통유리 (Transparency=0.40 > 0.3: NightLights 오렌지 하이재킹 차단)
		local glassH = math.max(3.0, height - (if isDream then 1.4 else 4.4))
		local glassCy = 3.6 + glassH / 2
		Geometry.box({
			name = string.format("CoreBack_%d", c),
			size = Vector3.new(1.2, glassH, 0.04),
			position = Vector3.new(coreX + stripDx, glassCy, northZ - coreD + 0.14),
			color = if isDream then Color3.fromRGB(62, 66, 74) else Color3.fromRGB(76, 94, 102),
			parent = model,
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
			canCollide = false,
		})
		local cg = Geometry.box({
			name = string.format("CoreWindow_%d", c),
			size = Vector3.new(1.2, glassH, 0.05),
			position = Vector3.new(coreX + stripDx, glassCy, northZ - coreD + 0.09),
			color = if isDream then Color3.fromRGB(84, 92, 102) else aptGlass,
			parent = model,
			material = Enum.Material.Glass,
			transparency = 0.40,
			castShadow = false,
			canCollide = false,
		})
		cg.Reflectance = if isDream then 0.12 else 0.38
		cg:SetAttribute("FacadeExact", true)
		if isDream then
			for f = 2, floors do
				Geometry.box({
					name = "CoreRung",
					size = Vector3.new(1.3, 0.16, 0.08),
					position = Vector3.new(
						coreX + stripDx,
						(f - 0.5) * floorHeight,
						northZ - coreD + 0.05
					),
					color = Color3.fromRGB(196, 198, 200),
					parent = model,
					material = Enum.Material.SmoothPlastic,
					castShadow = false,
					canCollide = false,
				})
			end
		end

		-- 1층 개방형 현관 로비 포털(단지별 실측 형상: 중앙 통로 폭 ≥2.44m 완전 개방 + 연속 0.12m 바닥 슬래브 + 완만 진입 단차 + 비충돌 상부 헤더)
		if isDream then
			-- 화성드림파크 실측: 크림 석재 양옆 기둥 + 황토금 파시아 헤더("2 - 105 - 1" 등 호수 범위) + 자동문 유리 + 연속 바닥
			local pierOuter = coreW / 2 + 0.18
			local pierInner = 1.24
			local pierW = pierOuter - pierInner
			local pierD = coreD + 0.42
			local pierZ = northZ - pierD / 2
			local headerFrontZ = northZ - pierD - 0.16
			local headerDepth = northZ - headerFrontZ
			local creamStone = Color3.fromRGB(236, 228, 216)
			for _, side in { { tag = "L", s = -1 }, { tag = "R", s = 1 } } do
				local pier = Geometry.box({
					name = string.format("LobbyPier%s_%d", side.tag, c),
					size = Vector3.new(pierW, 2.58, pierD),
					position = Vector3.new(coreX + side.s * (pierInner + pierW / 2), 1.29, pierZ),
					color = creamStone,
					parent = model,
					material = Enum.Material.Limestone,
				})
				pier:SetAttribute("Cladding", "granite_panel")
			end
			local header = Geometry.box({
				name = string.format("LobbyHeader_%d", c),
				size = Vector3.new(coreW + 0.46, 0.72, headerDepth),
				position = Vector3.new(coreX, 2.94, (northZ + headerFrontZ) / 2),
				color = Color3.fromRGB(206, 178, 108),
				parent = model,
				material = Enum.Material.Plaster,
				canCollide = false,
			})
			header:SetAttribute("Cladding", "dryvit")
			local canopyFrontZ = headerFrontZ - 0.42
			Geometry.box({
				name = string.format("LobbyCanopy_%d", c),
				size = Vector3.new(coreW + 0.72, 0.14, northZ - canopyFrontZ),
				position = Vector3.new(coreX, 3.37, (northZ + canopyFrontZ) / 2),
				color = Color3.fromRGB(74, 70, 66),
				parent = model,
				material = Enum.Material.Metal,
				canCollide = false,
			})
			-- 개방 베스티블 연속 바닥(AptFloor 0.12m 와 평탄 직결) + 천장 조명 + 비충돌 자동문 유리 + 완만 진입 단차
			Geometry.box({
				name = string.format("LobbyFloor_%d", c),
				size = Vector3.new(pierInner * 2 + 0.16, 0.12, pierD + 0.50),
				position = Vector3.new(coreX, 0.06, northZ - pierD / 2 + 0.15),
				color = Color3.fromRGB(196, 192, 184),
				parent = model,
				material = Enum.Material.Granite,
			})
			Geometry.box({
				name = string.format("LobbySoffitLight_%d", c),
				size = Vector3.new(1.6, 0.04, 0.5),
				position = Vector3.new(coreX, 2.56, towerFrontZ + 0.45),
				color = Color3.fromRGB(252, 244, 224),
				parent = model,
				material = Enum.Material.SmoothPlastic,
				castShadow = false,
				canCollide = false,
			})
			local lg = Geometry.box({
				name = string.format("LobbyDoorGlass_%d", c),
				size = Vector3.new(2.20, 2.40, 0.05),
				position = Vector3.new(coreX, 1.32, towerFrontZ - 0.05),
				color = aptGlass,
				parent = model,
				material = Enum.Material.Glass,
				transparency = 0.52,
				castShadow = false,
				canCollide = false,
			})
			lg.Reflectance = 0.40
			lg:SetAttribute("FacadeExact", true)
			Geometry.box({
				name = string.format("LobbyDoorFrame_%d", c),
				size = Vector3.new(0.08, 2.40, 0.08),
				position = Vector3.new(coreX, 1.32, towerFrontZ - 0.06),
				color = Color3.fromRGB(56, 54, 52),
				parent = model,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
			Geometry.box({
				name = string.format("LobbyStep_%d", c),
				size = Vector3.new(coreW + 0.4, 0.08, 0.90),
				position = Vector3.new(coreX, 0.04, northZ - pierD - 0.45),
				color = Color3.fromRGB(186, 182, 174),
				parent = model,
				material = Enum.Material.Granite,
			})
			paintWallText(model, {
				name = string.format("DongSign_%d", c),
				size = Vector3.new(3.4, 0.56, 0.02),
				cf = CFrame.new(coreX, 2.94, headerFrontZ - 0.03) * CFrame.Angles(0, math.pi, 0),
				text = dreamUnitRange(c),
				textColor = Color3.fromRGB(44, 42, 42),
			})
		elseif isEverville then
			-- 현진에버빌 1·2·3차 실측: 크림 석재 기둥 + 짙은 갈색 삼각 박공 캐노피 + 차콜 트랜섬("EVERVILL 302") + 연속 바닥/완만 계단
			local pierOuter = coreW / 2 + 0.36
			local pierInner = 1.24
			local pierW = pierOuter - pierInner
			local pierD = coreD + 0.62
			local pierZ = northZ - pierD / 2
			local transomFrontZ = northZ - pierD - 0.18
			local transomDepth = northZ - transomFrontZ
			local creamStone = Color3.fromRGB(232, 228, 220)
			for _, side in { { tag = "L", s = -1 }, { tag = "R", s = 1 } } do
				local pier = Geometry.box({
					name = string.format("LobbyPier%s_%d", side.tag, c),
					size = Vector3.new(pierW, 2.58, pierD),
					position = Vector3.new(coreX + side.s * (pierInner + pierW / 2), 1.29, pierZ),
					color = creamStone,
					parent = model,
					material = Enum.Material.Limestone,
				})
				pier:SetAttribute("Cladding", "granite_panel")
			end
			local transom = Geometry.box({
				name = string.format("LobbyTransom_%d", c),
				size = Vector3.new(coreW + 0.72, 0.56, transomDepth),
				position = Vector3.new(coreX, 2.86, (northZ + transomFrontZ) / 2),
				color = Color3.fromRGB(52, 56, 62),
				parent = model,
				material = Enum.Material.Metal,
				canCollide = false,
			})
			transom:SetAttribute("Cladding", "metal_panel")
			-- 짙은 갈색 삼각 박공 지붕 캐노피 + 크림 삼각 페디먼트
			local gableHalfW = (coreW + 1.38) / 2
			local gableRise = 0.84
			local gableDepth = 1.90
			local gableZ = towerFrontZ - 0.85
			local brownRoof = Color3.fromRGB(92, 56, 44)
			addPitchedWedge(
				string.format("LobbyGableL_%d", c),
				Vector3.new(coreX - gableHalfW / 2, 3.14 + gableRise / 2, gableZ),
				Vector3.new(gableDepth, gableRise, gableHalfW),
				math.pi / 2,
				brownRoof,
				Enum.Material.Slate
			)
			addPitchedWedge(
				string.format("LobbyGableR_%d", c),
				Vector3.new(coreX + gableHalfW / 2, 3.14 + gableRise / 2, gableZ),
				Vector3.new(gableDepth, gableRise, gableHalfW),
				-math.pi / 2,
				brownRoof,
				Enum.Material.Slate
			)
			addPitchedWedge(
				string.format("LobbyPedimentL_%d", c),
				Vector3.new(
					coreX - (gableHalfW - 0.22) / 2,
					3.14 + (gableRise - 0.16) / 2,
					towerFrontZ - 1.68
				),
				Vector3.new(0.14, gableRise - 0.16, gableHalfW - 0.22),
				math.pi / 2,
				creamStone,
				Enum.Material.Plaster
			)
			addPitchedWedge(
				string.format("LobbyPedimentR_%d", c),
				Vector3.new(
					coreX + (gableHalfW - 0.22) / 2,
					3.14 + (gableRise - 0.16) / 2,
					towerFrontZ - 1.68
				),
				Vector3.new(0.14, gableRise - 0.16, gableHalfW - 0.22),
				-math.pi / 2,
				creamStone,
				Enum.Material.Plaster
			)
			-- 개방 베스티블 연속 바닥(AptFloor 0.12m 평탄 직결) + 조명 + 비충돌 자동문 유리 + 완만 2단 화강석 계단
			Geometry.box({
				name = string.format("LobbyFloor_%d", c),
				size = Vector3.new(pierInner * 2 + 0.16, 0.12, pierD + 0.50),
				position = Vector3.new(coreX, 0.06, northZ - pierD / 2 + 0.15),
				color = Color3.fromRGB(194, 192, 188),
				parent = model,
				material = Enum.Material.Granite,
			})
			Geometry.box({
				name = string.format("LobbySoffitLight_%d", c),
				size = Vector3.new(1.5, 0.04, 0.5),
				position = Vector3.new(coreX, 2.56, towerFrontZ + 0.30),
				color = Color3.fromRGB(252, 246, 232),
				parent = model,
				material = Enum.Material.SmoothPlastic,
				castShadow = false,
				canCollide = false,
			})
			local lg = Geometry.box({
				name = string.format("LobbyDoorGlass_%d", c),
				size = Vector3.new(2.20, 2.40, 0.05),
				position = Vector3.new(coreX, 1.32, towerFrontZ - 0.12),
				color = aptGlass,
				parent = model,
				material = Enum.Material.Glass,
				transparency = 0.52,
				castShadow = false,
				canCollide = false,
			})
			lg.Reflectance = 0.42
			lg:SetAttribute("FacadeExact", true)
			Geometry.box({
				name = string.format("LobbyDoorFrame_%d", c),
				size = Vector3.new(0.08, 2.40, 0.08),
				position = Vector3.new(coreX, 1.32, towerFrontZ - 0.13),
				color = Color3.fromRGB(58, 52, 48),
				parent = model,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
			Geometry.box({
				name = string.format("LobbyStep1_%d", c),
				size = Vector3.new(coreW + 0.4, 0.06, 1.08),
				position = Vector3.new(coreX, 0.03, northZ - pierD - 0.54),
				color = Color3.fromRGB(184, 182, 178),
				parent = model,
				material = Enum.Material.Granite,
			})
			Geometry.box({
				name = string.format("LobbyStep2_%d", c),
				size = Vector3.new(coreW + 0.2, 0.06, 0.58),
				position = Vector3.new(coreX, 0.09, northZ - pierD - 0.29),
				color = Color3.fromRGB(192, 190, 186),
				parent = model,
				material = Enum.Material.Granite,
			})
			paintWallText(model, {
				name = string.format("DongSign_%d", c),
				size = Vector3.new(3.6, 0.44, 0.02),
				cf = CFrame.new(coreX, 2.86, transomFrontZ - 0.03) * CFrame.Angles(0, math.pi, 0),
				text = "EVERVILL  " .. numberText,
				textColor = Color3.fromRGB(242, 244, 246),
			})
		elseif isSeokmi then
			-- 석미한아름 실측(2026-04 거리뷰): 동별 고유색 기둥 + 짙은 차콜 호수 헤더("8  101  1" 등) + 연속 바닥 + 개방 통로
			local pierOuter = coreW / 2 + 0.28
			local pierInner = 1.24
			local pierW = math.max(0.36, pierOuter - pierInner)
			local pierD = coreD + 0.48
			local pierZ = northZ - pierD / 2
			local headerFrontZ = northZ - pierD - 0.14
			local headerDepth = northZ - headerFrontZ
			local headerCol = if seokmiAccent
				then seokmiAccent.header
				else Color3.fromRGB(54, 56, 62)
			for _, side in { { tag = "L", s = -1 }, { tag = "R", s = 1 } } do
				local pier = Geometry.box({
					name = string.format("LobbyPier%s_%d", side.tag, c),
					size = Vector3.new(pierW, 2.58, pierD),
					position = Vector3.new(coreX + side.s * (pierInner + pierW / 2), 1.29, pierZ),
					color = blockPodiumColor,
					parent = model,
					material = podMat,
				})
				pier:SetAttribute("Cladding", podClad)
			end
			-- 코어 계단탑 세로 리브 장식(2026-04 거리뷰 DU-1Pdm/ia8USZL)
			for _, sx in { -1, 1 } do
				Geometry.box({
					name = string.format("CoreRib_%d_%d", c, sx),
					size = Vector3.new(0.26, upperShaftH, 0.18),
					position = Vector3.new(
						coreX + sx * (coreW / 2 - 0.24),
						floorHeight + upperShaftH / 2,
						northZ - coreD + 0.08
					),
					color = if seokmiAccent then seokmiAccent.band else blockPodiumColor,
					parent = model,
					material = Enum.Material.Plaster,
					castShadow = false,
					canCollide = false,
				})
			end
			local header = Geometry.box({
				name = string.format("LobbyHeader_%d", c),
				size = Vector3.new(coreW + 0.56, 0.62, headerDepth),
				position = Vector3.new(coreX, 2.89, (northZ + headerFrontZ) / 2),
				color = headerCol,
				parent = model,
				material = Enum.Material.Metal,
				canCollide = false,
			})
			header:SetAttribute("Cladding", "metal_panel")
			Geometry.box({
				name = string.format("LobbyCanopy_%d", c),
				size = Vector3.new(coreW + 0.84, 0.14, northZ - (headerFrontZ - 0.45)),
				position = Vector3.new(coreX, 3.27, (northZ + headerFrontZ - 0.45) / 2),
				color = Color3.fromRGB(68, 70, 74),
				parent = model,
				material = Enum.Material.Metal,
				canCollide = false,
			})
			Geometry.box({
				name = string.format("LobbyFloor_%d", c),
				size = Vector3.new(pierInner * 2 + 0.16, 0.12, pierD + 0.50),
				position = Vector3.new(coreX, 0.06, northZ - pierD / 2 + 0.15),
				color = Color3.fromRGB(190, 188, 184),
				parent = model,
				material = Enum.Material.Granite,
			})
			Geometry.box({
				name = string.format("LobbyStep_%d", c),
				size = Vector3.new(coreW + 0.36, 0.08, 0.84),
				position = Vector3.new(coreX, 0.04, northZ - pierD - 0.42),
				color = Color3.fromRGB(182, 180, 176),
				parent = model,
				material = Enum.Material.Granite,
			})
			local lg = Geometry.box({
				name = string.format("LobbyDoorGlass_%d", c),
				size = Vector3.new(2.18, 2.40, 0.05),
				position = Vector3.new(coreX, 1.32, towerFrontZ - 0.08),
				color = aptGlass,
				parent = model,
				material = Enum.Material.Glass,
				transparency = 0.52,
				castShadow = false,
				canCollide = false,
			})
			lg.Reflectance = 0.42
			lg:SetAttribute("FacadeExact", true)
			Geometry.box({
				name = string.format("LobbyDoorFrame_%d", c),
				size = Vector3.new(0.08, 2.40, 0.08),
				position = Vector3.new(coreX, 1.32, towerFrontZ - 0.09),
				color = Color3.fromRGB(54, 54, 58),
				parent = model,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
			paintWallText(model, {
				name = string.format("DongSign_%d", c),
				size = Vector3.new(3.4, 0.46, 0.02),
				cf = CFrame.new(coreX, 2.89, headerFrontZ - 0.03) * CFrame.Angles(0, math.pi, 0),
				text = "8  " .. numberText .. "  1",
				textColor = Color3.fromRGB(244, 244, 242),
			})
		else
			-- 기타 단지: 시각 실루엣은 유지하되 중앙 통로 2.44m 개방 + 연속 바닥 + 비충돌 상부 헤더
			local pierOuter = (coreW + 0.5) / 2
			local pierInner = 1.22
			local pierW = math.max(0.35, pierOuter - pierInner)
			local pierD = coreD + 0.45
			for _, side in { { tag = "L", s = -1 }, { tag = "R", s = 1 } } do
				local pier = Geometry.box({
					name = string.format("LobbyPortal%s_%d", side.tag, c),
					size = Vector3.new(pierW, 2.58, pierD),
					position = Vector3.new(
						coreX + side.s * (pierInner + pierW / 2),
						1.29,
						northZ - pierD / 2
					),
					color = blockPodiumColor,
					parent = model,
					material = podMat,
				})
				pier:SetAttribute("Cladding", podClad)
			end
			local header = Geometry.box({
				name = string.format("LobbyPortalHeader_%d", c),
				size = Vector3.new(coreW + 0.5, 0.68, 1.0),
				position = Vector3.new(coreX, 2.92, northZ - coreD - 0.35),
				color = blockPodiumColor,
				parent = model,
				material = podMat,
				canCollide = false,
			})
			header:SetAttribute("Cladding", podClad)
			Geometry.box({
				name = string.format("LobbyFloor_%d", c),
				size = Vector3.new(pierInner * 2 + 0.16, 0.12, pierD + 0.50),
				position = Vector3.new(coreX, 0.06, northZ - pierD / 2 + 0.15),
				color = Color3.fromRGB(190, 188, 184),
				parent = model,
				material = Enum.Material.Granite,
			})
			if
				not placeCanopyTemplate(
					model,
					Vector3.new(coreX, 3.18, northZ - coreD - 0.95),
					coreW + 1.4,
					180
				)
			then
				Geometry.box({
					name = string.format("LobbyCanopy_%d", c),
					size = Vector3.new(coreW + 1.4, 0.24, 2.1),
					position = Vector3.new(coreX, 3.30, northZ - coreD - 0.95),
					color = complex.brandColor,
					parent = model,
					material = Enum.Material.Metal,
					canCollide = false,
				})
			end
			local lg = Geometry.box({
				name = string.format("LobbyDoorGlass_%d", c),
				size = Vector3.new(2.1, 2.35, 0.04),
				position = Vector3.new(coreX, 1.28, northZ - coreD - 0.85),
				color = aptGlass,
				parent = model,
				material = Enum.Material.Glass,
				transparency = 0.52,
				castShadow = false,
				canCollide = false,
			})
			lg.Reflectance = 0.42
			lg:SetAttribute("FacadeExact", true)
			Geometry.sign(model, {
				name = string.format("DongSign_%d", c),
				size = Vector3.new(2.6, 0.64, 0.14),
				position = Vector3.new(coreX, 3.68, northZ - coreD - 1.96),
				text = numberText .. "동",
				textColor = Color3.fromRGB(252, 252, 248),
				backgroundColor = complex.brandColor,
				rotationY = 180,
			})
		end
	end

	-- 6) 북측(-Z) 창: 코어 사이 벽마다 방 창 + 작은 욕실 창 묶음(FlatModules)을 층마다 반복한다.
	local northRng = Random.new(h + 7919)
	local bayW = width / coreCount
	local openW = (bayW - coreW) / 2
	local groups = math.max(1, math.floor(openW / 4.4 + 0.5))
	local groupW = openW / groups
	local northScale = math.clamp(groupW / FlatModules.NORTH_W, 0.55, 1.1)
	local northModel = Instance.new("Model")
	northModel.Name = "NorthWindows"
	northModel.Parent = model
	for b = 1, coreCount do
		local bayX = offsetX - width / 2 + (b - 0.5) * bayW
		for _, side in { -1, 1 } do
			for g = 1, groups do
				local gx = bayX + side * (coreW / 2 + (g - 0.5) * groupW)
				for f = 2, floors do
					-- 저층 기단(podium)은 벽보다 podPad 만큼 나와 있다
					local wallZ = northZ - (if f <= podiumFloors then podPad else 0)
					local at =
						KitCommon.wallFrame(Vector3.new(gx, (f - 1) * floorHeight, wallZ), "north")
					local sy = floorHeight / FlatModules.FLOOR_H
					local panel: Color3? = nil
					if complex.key == "hwaseong" and f >= 5 then
						panel = DREAM_PANELS[(math.floor((floors - f) / 3) + g + b) % 2 + 1]
					end
					local variant = northRng:NextInteger(1, FlatModules.NORTH_VARIANTS)
					FlatModules.place(
						if hasCorridor
							then FlatModules.corridorFrame()
							else FlatModules.northFrame(panel),
						northModel,
						at,
						northScale,
						sy
					)
					FlatModules.place(
						if hasCorridor
							then FlatModules.corridorPanes(variant)
							else FlatModules.northPanes(variant),
						northModel,
						at,
						northScale,
						sy
					)
				end
			end
		end
	end

	-- 7) 벽면 직접 도장 브랜드명·동번호·검증 모토 (owner_apartment_names: 불투명 1.4m 간판판 전면 제거)
	--    150m 원거리 및 ref/owner_2150.png 가독성: 2.5~2.9m 브랜드, 3.5~3.8m 동번호, 모토는 검증된 석미한아름 3동만.
	local rotYDeg: number = record.rotationY or 0

	local function wallPaintFrame(
		worldWall: FacadeTypes.ApartmentWall,
		yFrac: number,
		carrierW: number,
		carrierH: number,
		align: ("left" | "center" | "right")?
	): (CFrame, number, number)
		local lw = worldWallToLocal(worldWall, rotYDeg)
		if lw == "east" or lw == "west" then
			local dir = if lw == "east" then 1 else -1
			local rot = if lw == "east" then 90 else -90
			local maxW = math.max(3.0, depth - 0.8)
			local w = math.min(carrierW, maxW)
			local rawY = yFrac * height
			local y = math.clamp(rawY, carrierH / 2 + 1.2, height + parapetH - carrierH / 2 - 0.15)
			-- 기단 코니스(width/2 + 0.17) 근처 하단 표시는 0.19m, 상단 박공은 0.145m(SideAccent 0.125 + 0.02)
			local xOff = if rawY < podiumH + 2.5 then 0.19 else 0.145
			return CFrame.new(offsetX + dir * (width / 2 + xOff), y, offsetZ) * CFrame.Angles(
				0,
				math.rad(rot),
				0
			),
				w,
				carrierH
		else
			-- 남/북 장변 상단: 2.15~2.35m 파라펫 띠 위에 직접 도장해 최상층 창호·코어·발코니와 비충돌
			local dir = if lw == "south" then 1 else -1
			local rot = if lw == "south" then 0 else 180
			local maxW = math.max(4.0, width - 1.6)
			local w = math.min(carrierW, maxW)
			local hClamped = math.min(carrierH, parapetH + 0.42)
			local y = if yFrac >= 0.85
				then height + parapetH * 0.50
				else math.clamp(yFrac * height, hClamped / 2 + 1.2, height - hClamped / 2)
			-- 정렬: 남쪽면(+Z) viewer-right=+X, 북쪽면(-Z) viewer-right=-X
			local xPos = offsetX
			if align == "right" then
				local shift = math.min(width * 0.36, width / 2 - w / 2 - 0.8)
				xPos = offsetX + dir * shift
			elseif align == "left" then
				local shift = math.min(width * 0.36, width / 2 - w / 2 - 0.8)
				xPos = offsetX - dir * shift
			end
			-- 파라펫 외벽면(depth/2)에서 0.03m 바깥(남측 발코니는 height 아래서 끝나므로 파라펫과 비충돌)
			local zOff = if y < height and lw == "south" and doBalcony then 1.44 else 0.035
			return CFrame.new(xPos, y, offsetZ + dir * (depth / 2 + zOff)) * CFrame.Angles(
				0,
				math.rad(rot),
				0
			),
				w,
				hClamped
		end
	end

	local panelsByWall: { [string]: { { yMin: number, yMax: number } } } = {}
	local function overPanel(worldWall: FacadeTypes.ApartmentWall, yPos: number): boolean
		local lw = worldWallToLocal(worldWall, rotYDeg)
		local list = panelsByWall[lw]
		if not list then
			return false
		end
		for _, r in list do
			if yPos >= r.yMin - 0.5 and yPos <= r.yMax + 0.5 then
				return true
			end
		end
		return false
	end

	local brandWalls = dongOv and dongOv.brandWalls
	if brandWalls then
		-- 1단계: 모든 배경 색판(AptGablePanel) 먼저 배치하고 y 범위 기록
		for _, bw in brandWalls do
			if bw.panel then
				local pf, pw, ph = wallPaintFrame(
					bw.wall,
					(bw.panel.fromFrac + bw.panel.toFrac) / 2,
					depth - 1,
					(bw.panel.toFrac - bw.panel.fromFrac) * height,
					"center"
				)
				local plate = Geometry.box({
					name = "AptGablePanel",
					size = Vector3.new(pw, ph, 0.05),
					position = pf.Position,
					color = bw.panel.colour,
					parent = model,
					material = Enum.Material.SmoothPlastic,
					castShadow = false,
					canCollide = false,
				})
				plate.CFrame = CFrame.new(plate.Position) * pf.Rotation
				local lw = worldWallToLocal(bw.wall, rotYDeg)
				local list = panelsByWall[lw]
				if not list then
					list = {}
					panelsByWall[lw] = list
				end
				table.insert(list, { yMin = pf.Position.Y - ph / 2, yMax = pf.Position.Y + ph / 2 })
			end
		end
		-- 2단계: 문자 도장(색판 위 문자 자동 +0.06m 앞으로 밀어 Z-fighting 차단)
		for idx, bw in brandWalls do
			local charCount = utf8.len(bw.text) or #bw.text
			local wantW = if bw.direction == "vertical"
				then bw.letterHeightM * 1.35
				elseif string.match(bw.text, "^%d+$") then bw.letterHeightM * 2.35
				else bw.letterHeightM * math.max(4.2, charCount * 1.08)
			local wantH = if bw.direction == "vertical"
				then bw.letterHeightM * math.max(3, charCount) * 1.05
				else bw.letterHeightM * 1.12
			local cf, w, hh = wallPaintFrame(bw.wall, bw.yFrac, wantW, wantH, "center")
			if overPanel(bw.wall, cf.Position.Y) then
				cf *= CFrame.new(0, 0, 0.06)
			end
			paintWallText(model, {
				name = string.format("AptBrandSign_%s_%d", bw.wall, idx),
				size = Vector3.new(w, hh, 0.02),
				cf = cf,
				text = bw.text,
				textColor = bw.textColour,
			})
		end
	elseif complex.brandText ~= "" then
		-- 미등록 아파트 폴백: 도로측 동/서 박공에 2.5m 직접 도장
		for _, wName in { "east" :: FacadeTypes.ApartmentWall, "west" :: FacadeTypes.ApartmentWall } do
			local cf, w, hh = wallPaintFrame(wName, 0.82, 11.5, 2.8, "center")
			paintWallText(model, {
				name = "AptBrandSign_" .. wName,
				size = Vector3.new(w, hh, 0.02),
				cf = cf,
				text = complex.brandText,
				textColor = complex.brandColor,
			})
		end
	end

	local dongMarks = dongOv and dongOv.dongMarks
	if dongMarks then
		for idx, dm in dongMarks do
			local wantW = dm.letterHeightM * 2.35
			local wantH = dm.letterHeightM * 1.08
			local cf, w, hh = wallPaintFrame(dm.wall, dm.yFrac, wantW, wantH, dm.align)
			if overPanel(dm.wall, cf.Position.Y) then
				cf *= CFrame.new(0, 0, 0.06)
			end
			paintWallText(model, {
				name = string.format("AptFacadeDong_%s_%d", dm.wall, idx),
				size = Vector3.new(w, hh, 0.02),
				cf = cf,
				text = dm.text,
				textColor = dm.textColour,
			})
		end
	else
		local cf, w, hh = wallPaintFrame("east", 0.91, 8.0, 3.8, "center")
		paintWallText(model, {
			name = "AptFacadeDong_east",
			size = Vector3.new(w, hh, 0.02),
			cf = cf,
			text = numberText,
			textColor = complex.brandColor,
		})
	end

	-- 모토는 apartment_names.json 에서 verified == true 인 동(석미한아름 101/102/103동)에만 도장
	local motto = dongOv and dongOv.motto
	if motto and motto.verified then
		local wantW = motto.letterHeightM * 4.8
		local wantH = motto.letterHeightM * 2.25
		local cf, w, hh = wallPaintFrame(motto.wall, motto.yFrac, wantW, wantH, "center")
		paintWallText(model, {
			name = "AptBrandSign_Motto_" .. motto.wall,
			size = Vector3.new(w, hh, 0.02),
			cf = cf,
			text = motto.text,
			textColor = motto.textColour,
		})
	end

	-- 8) 단지 주출입구 석재 문주/표지석 (단지별 지정 앵커 동 1개에서만 1회 생성)
	local entrance = complex.mainEntrance
	if entrance and entrance.anchorDongId == tostring(record.id) then
		buildEntranceMonument(model, entrance, offsetX, offsetZ, rotYDeg)
	end

	-- 9) 단지별 고유 지붕 실루엣 + 코어별 옥상 기계실
	buildRoofSilhouette(model, complex, offsetX, offsetZ, width, depth, height, coreCount)

	return model
end

return Apartment
