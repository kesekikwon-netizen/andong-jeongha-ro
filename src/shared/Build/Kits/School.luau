--!strict
--!native
-- 학교 키트: ㄱ자 교사동(본관 북동+서관) / 병설유치원·체육관 / 운동장·스탠드 / 담장 / 서측 정문.
-- 좌표계: 원점 = 정문 인근(36.549777, 128.731262), +X = 동, +Z = 남, -Z = 북. 단위 m.
-- 실측 근거: VWorld 강남1길 78 폴리곤 6개 + gate_zoom19.png + 로드뷰(DinCYGB6-nThfrMXe6v1VQ).

local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local KitCommon = require(script.Parent.KitCommon)
local WindowKit = require(script.Parent.WindowKit)
local Config = require(script.Parent.Parent.Parent.Config)

local School = {}
local SPM = Config.StudsPerMeter

local COLORS = {
	concrete = Color3.fromRGB(214, 210, 199),
	concreteDark = Color3.fromRGB(168, 165, 158),
	window = Color3.fromRGB(116, 140, 160),
	classroomBack = Color3.fromRGB(130, 128, 120),
	roof = Color3.fromRGB(106, 110, 116),
	fenceBase = Color3.fromRGB(156, 154, 148),
	fence = Color3.fromRGB(238, 240, 238),
	fenceCap = Color3.fromRGB(58, 122, 74),
	sand = Color3.fromRGB(204, 184, 148),
	grass = Color3.fromRGB(88, 142, 78),
	line = Color3.fromRGB(244, 244, 240),
	gate = Color3.fromRGB(198, 202, 208),
	-- 자바라 게이트 리브: 실제는 밝은 은회색이지만 Metal 반사로 흰색으로 뜨므로 한 톤 낮춘다
	gateMetal = Color3.fromRGB(172, 176, 181),
	-- 2026-12-26 verdict_facade_2 실측(카카오 16_school_gate_shop, 18_school_east_gate_daycare):
	-- 정문 기둥은 적갈색 벽돌 조적(RGB 152,82,62) + 상단 밝은 회색 화강석 캡석(RGB 196,194,188)
	gateBrick = Color3.fromRGB(152, 82, 62),
	gateJoint = Color3.fromRGB(122, 68, 52),
	gateCapStone = Color3.fromRGB(196, 194, 188),
	signBg = Color3.fromRGB(24, 24, 26),
	-- 2026-12-26: 주간 로드뷰(14/15/16/17/18) 실측 깊은 테라코타 적벽돌 + 선명한 백색 띠
	brick = Color3.fromRGB(178, 90, 64),
	trimWhite = Color3.fromRGB(242, 240, 234),
	canopyRoof = Color3.fromRGB(228, 124, 46),
	canopyFrame = Color3.fromRGB(118, 56, 42),
	shelterRoof = Color3.fromRGB(48, 88, 138),
	guardBox = Color3.fromRGB(240, 214, 118),
	guardGreen = Color3.fromRGB(38, 82, 54),
	shadeTeal = Color3.fromRGB(98, 162, 152),
	shadeYellow = Color3.fromRGB(214, 188, 102),
	shadeMast = Color3.fromRGB(210, 214, 218),
	tentBlue = Color3.fromRGB(44, 114, 198),
	goalBlue = Color3.fromRGB(36, 88, 176),
	kinderYellow = Color3.fromRGB(238, 192, 58),
	kinderRed = Color3.fromRGB(218, 86, 72),
	annexLight = Color3.fromRGB(230, 232, 234),
	annexTerracotta = Color3.fromRGB(202, 98, 54),
	noticeBrown = Color3.fromRGB(76, 54, 46),
	solarDark = Color3.fromRGB(28, 38, 54),
	silverMetal = Color3.fromRGB(206, 210, 216),
}

type Building = {
	offsetX: number,
	offsetZ: number,
	width: number,
	depth: number,
	floors: number,
	floorHeight: number,
	columns: number,
	name: string,
	vertical: boolean?,
	brickTrim: boolean?,
	skipRoof: boolean?,
	yOffset: number?,
}

local function buildBody(parent: Instance, b: Building, color: Color3, windowColor: Color3)
	local height = b.floors * b.floorHeight
	local isVert = b.vertical == true
	local yOff = b.yOffset or 0

	local bodyPart = Geometry.box({
		name = b.name,
		size = Vector3.new(b.width, height, b.depth),
		position = Vector3.new(b.offsetX, height / 2, b.offsetZ),
		color = color,
		parent = parent,
		material = if b.brickTrim then Enum.Material.Brick else Enum.Material.Concrete,
	})
	bodyPart:SetAttribute("Cladding", if b.brickTrim then "brick_red" else "painted_concrete")

	-- 층간 백색 수평 띠 (로드뷰 14/15/16/18 실측: 적벽돌 교사동·기둥 위를 연속 가로지르는 선명한 백색 창대·슬래브 띠)
	if b.brickTrim then
		for f = 1, b.floors do
			local bandY = (f - 1) * b.floorHeight + 0.85 + yOff
			local band = Geometry.box({
				name = string.format("%s_band_%d", b.name, f),
				size = Vector3.new(b.width + 0.34, 0.34, b.depth + 0.34),
				position = Vector3.new(b.offsetX, bandY, b.offsetZ),
				color = COLORS.trimWhite,
				parent = parent,
				material = Enum.Material.Concrete,
			})
			band:SetAttribute("Cladding", "painted_concrete")
			-- 1층 띠는 사람이 다니는 방 안 1m 높이에 걸리므로, 북쪽으로 튀어나온 날개에서는 바깥 둘레에만 남긴다
			-- (남쪽은 본관과 맞닿아 있어 보이지 않는다)
			if f == 1 and string.find(b.name, "^NorthWing_") then
				local at, size = band.CFrame, band.Size
				local rim = 0.3 * SPM
				local reach = if size.Z > 8 * SPM then size.Z - 7.5 * SPM else size.Z
				for _, r in
					{
						{ 0, -size.Z / 2 + rim / 2, size.X, rim },
						{ -size.X / 2 + rim / 2, -size.Z / 2 + reach / 2, rim, reach },
						{ size.X / 2 - rim / 2, -size.Z / 2 + reach / 2, rim, reach },
					}
				do
					local strip = band:Clone()
					strip.Size = Vector3.new(r[3], size.Y, r[4])
					strip.CFrame = at * CFrame.new(r[1], 0, r[2])
					strip.Parent = band.Parent
				end
				band:Destroy()
			end
		end
	end

	-- 교사동 적벽돌 본관/서관: 한국 초등학교 정통 수평 리본 교실창 + 전층 벽돌/백색 수직 기둥
	-- (기존 280창 × 16파트 = 4,480파트 → ~240파트로 대폭 절감, 짙은 네이비 유리 제거)
	-- FacadeWinSchoolRibbon 단일 MeshPart 템플릿이 업로드되어 있으면 WindowKit 단일 메시로 자동 전환한다.
	if b.brickTrim and b.floors >= 2 then
		local hasMeshRibbon = MeshTemplates.has("FacadeWinSchoolRibbon")
		if hasMeshRibbon then
			local winStyle = {
				wallColor = color,
				wallMaterial = Enum.Material.Brick,
				frameColor = COLORS.trimWhite,
				glassColor = COLORS.window,
				sillColor = COLORS.trimWhite,
				weathering = 0.12,
			}
			local winSpec = {
				width = 2.5,
				height = 1.85,
				type = "school",
				mount = "surface" :: "surface",
				cols = 3,
				rows = 1,
				recess = 0.14,
				grille = false,
			}
			local sillH = 1.06
			if isVert then
				local usable = math.max(2.0, b.depth - (b.columns + 1) * 1.1)
				for _, facing in { "west", "east" } do
					local fx = if facing == "east"
						then b.offsetX + b.width / 2
						else b.offsetX - b.width / 2
					local face = KitCommon.wallFrame(Vector3.new(fx, 0, b.offsetZ), facing, 0)
					WindowKit.grid(parent, face, {
						width = usable,
						floors = b.floors,
						floorHeight = b.floorHeight,
						startFloor = 1,
						columns = b.columns,
						sillHeight = sillH,
						window = winSpec,
					}, winStyle, b.name .. "_" .. facing, "near", nil)
				end
			else
				local usable = math.max(2.0, b.width - (b.columns + 1) * 1.1)
				for _, facing in { "south", "north" } do
					local fz = if facing == "south"
						then b.offsetZ + b.depth / 2
						else b.offsetZ - b.depth / 2
					local face = KitCommon.wallFrame(Vector3.new(b.offsetX, 0, fz), facing, 0)
					WindowKit.grid(parent, face, {
						width = usable,
						floors = b.floors,
						floorHeight = b.floorHeight,
						startFloor = 1,
						columns = b.columns,
						sillHeight = sillH,
						window = winSpec,
					}, winStyle, b.name .. "_" .. facing, "near", nil)
				end
			end
		else
			local winH = 1.82
			local sillH = 1.04
			local spanLen = if isVert
				then math.max(2.0, b.depth - (b.columns + 1) * 1.1)
				else math.max(2.0, b.width - (b.columns + 1) * 1.1)
			local faces = if isVert then { "west", "east" } else { "south", "north" }
			local pitch = spanLen / math.max(1, b.columns)
			local pierW = math.clamp(pitch * 0.36, 0.55, 1.5)
			for _, facing in faces do
				local sign = if facing == "south" or facing == "east" then 1 else -1
				for f = 1, b.floors do
					local wy = (f - 1) * b.floorHeight + sillH + winH / 2
					local backTone = if f % 2 == 1
						then COLORS.classroomBack
						else Color3.fromRGB(94, 100, 106)
					local frameSize = if isVert
						then Vector3.new(0.08, winH + 0.14, spanLen + 0.14)
						else Vector3.new(spanLen + 0.14, winH + 0.14, 0.08)
					local backSize = if isVert
						then Vector3.new(0.02, winH - 0.06, spanLen)
						else Vector3.new(spanLen, winH - 0.06, 0.02)
					local glassSize = if isVert
						then Vector3.new(0.025, winH - 0.06, spanLen)
						else Vector3.new(spanLen, winH - 0.06, 0.025)
					local transomSize = if isVert
						then Vector3.new(0.024, 0.065, spanLen)
						else Vector3.new(spanLen, 0.065, 0.024)
					local basePos = if isVert
						then Vector3.new(b.offsetX + sign * (b.width / 2), wy, b.offsetZ)
						else Vector3.new(b.offsetX, wy, b.offsetZ + sign * (b.depth / 2))
					local norm = if isVert then Vector3.new(sign, 0, 0) else Vector3.new(0, 0, sign)
					Geometry.box({
						name = string.format("%s_WinFrame_%s_F%d", b.name, facing, f),
						size = frameSize,
						position = basePos + norm * 0.04,
						color = COLORS.trimWhite,
						parent = parent,
						material = Enum.Material.SmoothPlastic,
						castShadow = false,
						canCollide = false,
					})
					Geometry.box({
						name = string.format("%s_InteriorBacking_%s_F%d", b.name, facing, f),
						size = backSize,
						position = basePos + norm * 0.085,
						color = backTone,
						parent = parent,
						material = Enum.Material.SmoothPlastic,
						castShadow = false,
						canCollide = false,
					})
					local gl = Geometry.box({
						name = string.format("%s_WinGlass_%s_F%d", b.name, facing, f),
						size = glassSize,
						position = basePos + norm * 0.11,
						color = COLORS.window,
						parent = parent,
						material = Enum.Material.Glass,
						transparency = 0.34,
						castShadow = false,
						canCollide = false,
					})
					gl.Reflectance = 0.40
					gl:SetAttribute("FacadeExact", true)
					Geometry.box({
						name = string.format("%s_WinTransom_%s_F%d", b.name, facing, f),
						size = transomSize,
						position = basePos + norm * 0.122 + Vector3.new(0, winH * 0.22, 0),
						color = COLORS.trimWhite,
						parent = parent,
						material = Enum.Material.SmoothPlastic,
						castShadow = false,
						canCollide = false,
					})
					-- 창 아래쪽의 검은 난간대
					Geometry.box({
						name = string.format("%s_WinFrame_Rail_%s_F%d", b.name, facing, f),
						size = transomSize,
						position = basePos + norm * 0.128 + Vector3.new(0, -winH * 0.2, 0),
						color = Color3.fromRGB(46, 46, 50),
						parent = parent,
						material = Enum.Material.SmoothPlastic,
						castShadow = false,
						canCollide = false,
					})
					-- 창마다 흰 테두리(기둥 뒤로 조금 나온 판)와 창살 둘
					local function upright(name: string, along: number, w: number, out: number)
						Geometry.box({
							name = string.format("%s_WinFrame_%s_%s_F%d", b.name, name, facing, f),
							size = if isVert
								then Vector3.new(0.024, winH, w)
								else Vector3.new(w, winH, 0.024),
							position = basePos + norm * out + (if isVert
								then Vector3.new(0, 0, along)
								else Vector3.new(along, 0, 0)),
							color = COLORS.trimWhite,
							parent = parent,
							material = Enum.Material.SmoothPlastic,
							castShadow = false,
							canCollide = false,
						})
					end
					for c = 0, b.columns do
						local along = -spanLen / 2 + pitch * c
						upright("Edge" .. c, along, pierW + 0.16, 0.132)
						if c < b.columns then
							local half = (pitch - pierW) / 6
							for _, e in { -1, 1 } do
								local name = "Bar" .. c .. (if e < 0 then "a" else "b")
								upright(name, along + pitch / 2 + e * half, 0.07, 0.12)
							end
						end
					end
				end
				-- 전층 수직 적벽돌 기둥(전면 +0.150m: 트랜섬 +0.134m 보다 바깥, 백색 수평 띠 +0.170m 보다 안쪽)
				for c = 0, b.columns do
					local offsetAlong = -spanLen / 2 + pitch * c
					local pPos = if isVert
						then Vector3.new(
							b.offsetX + sign * (b.width / 2 + 0.075),
							height / 2,
							b.offsetZ + offsetAlong
						)
						else Vector3.new(
							b.offsetX + offsetAlong,
							height / 2,
							b.offsetZ + sign * (b.depth / 2 + 0.075)
						)
					local pSize = if isVert
						then Vector3.new(0.15, height - 0.1, pierW)
						else Vector3.new(pierW, height - 0.1, 0.15)
					local pier = Geometry.box({
						name = string.format("%s_WinPier_%s_%d", b.name, facing, c),
						size = pSize,
						position = pPos,
						color = color,
						parent = parent,
						material = Enum.Material.Brick,
						castShadow = false,
						canCollide = false,
					})
					pier:SetAttribute("Cladding", "brick_red")
				end
			end
		end
	elseif isVert then
		for _, facing in { "west", "east" } do
			local fx = if facing == "east" then b.offsetX + b.width / 2 else b.offsetX - b.width / 2
			Geometry.windowGrid(parent, {
				name = b.name .. "_" .. facing,
				centerX = b.offsetX,
				fz = b.offsetZ,
				centerZ = b.offsetZ,
				fx = fx,
				facing = facing :: any,
				width = b.depth,
				floors = b.floors,
				floorHeight = b.floorHeight,
				baseY = 0,
				columns = b.columns,
				windowWidth = 2.6,
				windowHeight = 1.8,
				color = windowColor,
			})
		end
	else
		for _, facing in { "south", "north" } do
			local fz = if facing == "south"
				then b.offsetZ + b.depth / 2
				else b.offsetZ - b.depth / 2
			Geometry.windowGrid(parent, {
				name = b.name .. "_" .. facing,
				centerX = b.offsetX,
				fz = fz,
				facing = facing :: any,
				width = b.width,
				floors = b.floors,
				floorHeight = b.floorHeight,
				baseY = 0,
				columns = b.columns,
				windowWidth = 2.6,
				windowHeight = 1.8,
				color = windowColor,
			})
		end
	end

	-- 옥상 파라펫 + 상단 백색 두겁석(coping) (SouthAnnex 는 상부 체육관 증축이 덮으므로 skipRoof=true)
	if not b.skipRoof then
		local top = height
		local parapet = 0.9
		local pt = 0.3
		for _, edge in
			{
				{
					size = Vector3.new(b.width, parapet, pt),
					off = Vector3.new(0, 0, b.depth / 2 - pt / 2),
				},
				{
					size = Vector3.new(b.width, parapet, pt),
					off = Vector3.new(0, 0, -b.depth / 2 + pt / 2),
				},
				{
					size = Vector3.new(pt, parapet, math.max(0.5, b.depth - 2 * pt)),
					off = Vector3.new(b.width / 2 - pt / 2, 0, 0),
				},
				{
					size = Vector3.new(pt, parapet, math.max(0.5, b.depth - 2 * pt)),
					off = Vector3.new(-b.width / 2 + pt / 2, 0, 0),
				},
			}
		do
			local pp = Geometry.box({
				name = b.name .. "_parapet",
				size = edge.size,
				position = Vector3.new(b.offsetX, top + parapet / 2, b.offsetZ) + edge.off,
				color = if b.brickTrim then color else COLORS.concreteDark,
				parent = parent,
				material = if b.brickTrim then Enum.Material.Brick else Enum.Material.Concrete,
			})
			pp:SetAttribute("Cladding", if b.brickTrim then "brick_red" else "painted_concrete")
			if b.brickTrim then
				local cap = Geometry.box({
					name = b.name .. "_parapet_cap",
					size = Vector3.new(edge.size.X + 0.08, 0.14, edge.size.Z + 0.08),
					position = Vector3.new(b.offsetX, top + parapet + 0.07, b.offsetZ) + edge.off,
					color = COLORS.trimWhite,
					parent = parent,
					material = Enum.Material.Concrete,
				})
				cap:SetAttribute("Cladding", "painted_concrete")
			end
		end

		-- 옥상 바닥 마감
		Geometry.box({
			name = b.name .. "_roofcap",
			size = Vector3.new(b.width - 0.04, 0.18, b.depth - 0.04),
			position = Vector3.new(b.offsetX, top + 0.09 + yOff, b.offsetZ),
			color = COLORS.roof,
			parent = parent,
			material = Enum.Material.Concrete,
		})

		if b.floors >= 2 then
			local sh = Geometry.box({
				name = b.name .. "_stairhouse",
				size = Vector3.new(5.5, 2.6, 4.5),
				position = Vector3.new(b.offsetX, top + 1.3, b.offsetZ),
				color = COLORS.trimWhite,
				parent = parent,
				material = Enum.Material.Concrete,
			})
			sh:SetAttribute("Cladding", "painted_concrete")
		end
	end
end

-- 담장: 동측(x = ox + halfW, 강남1길 방향)의 gateZ 중심으로 gateSpan만큼 정문 개구부 생성
local function buildFence(
	parent: Instance,
	site: { width: number, depth: number },
	gateZ: number,
	gateSpan: number,
	ox: number,
	oz: number
)
	local baseH = 0.55
	local fenceH = 1.15
	local totalH = baseH + fenceH
	local t = 0.25
	local halfW = site.width / 2
	local halfD = site.depth / 2
	local westX = ox - halfW
	local eastX = ox + halfW
	local northZ = oz - halfD
	local southZ = oz + halfD

	local gMinZ = gateZ - gateSpan / 2
	local gMaxZ = gateZ + gateSpan / 2

	local segments = {
		-- 동측(강남1길 정문 방향): 정문 북측 구간 + 정문 남측 구간
		{
			size = Vector3.new(t, 1, math.max(1, gMinZ - northZ)),
			pos = Vector3.new(eastX, 0, (northZ + gMinZ) / 2),
		},
		{
			size = Vector3.new(t, 1, math.max(1, southZ - gMaxZ)),
			pos = Vector3.new(eastX, 0, (gMaxZ + southZ) / 2),
		},
		-- 남측 / 북측 / 서측
		{ size = Vector3.new(site.width, 1, t), pos = Vector3.new(ox, 0, southZ) },
		{ size = Vector3.new(site.width, 1, t), pos = Vector3.new(ox, 0, northZ) },
		{ size = Vector3.new(t, 1, site.depth), pos = Vector3.new(westX, 0, oz) },
	}

	for _, seg in ipairs(segments) do
		local alongZ = seg.size.Z > seg.size.X
		local length = if alongZ then seg.size.Z else seg.size.X

		-- 하부 화강석/콘크리트 낮은 옹벽(0.55m) + 코핑 캡
		Geometry.box({
			name = "FenceBase",
			size = Vector3.new(seg.size.X + 0.08, baseH, seg.size.Z + 0.08),
			position = Vector3.new(seg.pos.X, baseH / 2, seg.pos.Z),
			color = COLORS.fenceBase,
			parent = parent,
			material = Enum.Material.Granite,
		})
		Geometry.box({
			name = "FenceBaseCap",
			size = Vector3.new(seg.size.X + 0.14, 0.07, seg.size.Z + 0.14),
			position = Vector3.new(seg.pos.X, baseH + 0.02, seg.pos.Z),
			color = COLORS.concreteDark,
			parent = parent,
			material = Enum.Material.Concrete,
			castShadow = false,
			canCollide = false,
		})

		-- 전 구간 실제 로드뷰 기준 개방형 흰색 수직 스틸 피켓 펜스.
		-- 기존 벽은 투명 충돌 프록시로 유지하고 보이는 레일/기둥/살대를 세운다.
		Geometry.box({
			name = "Fence",
			size = Vector3.new(seg.size.X, fenceH, seg.size.Z),
			position = Vector3.new(seg.pos.X, baseH + fenceH / 2, seg.pos.Z),
			color = COLORS.fence,
			transparency = 1,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
		-- 가로 레일 2단
		for _, railY in { baseH + 0.16, totalH - 0.18 } do
			Geometry.box({
				name = "FenceRail",
				size = if alongZ
					then Vector3.new(0.06, 0.06, length)
					else Vector3.new(length, 0.06, 0.06),
				position = Vector3.new(seg.pos.X, railY, seg.pos.Z),
				color = COLORS.fence,
				parent = parent,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
		end
		-- 상단 얇은 녹색/흰색 포인트 캡
		Geometry.box({
			name = "FenceCap",
			size = if alongZ
				then Vector3.new(0.08, 0.06, length)
				else Vector3.new(length, 0.06, 0.08),
			position = Vector3.new(seg.pos.X, totalH + 0.03, seg.pos.Z),
			color = COLORS.fenceCap,
			parent = parent,
			material = Enum.Material.Metal,
			castShadow = false,
			canCollide = false,
		})
		-- 수직 주 기둥 (2.6m 간격)
		local postCount = math.max(2, math.floor(length / 2.6) + 1)
		for qi = 0, postCount - 1 do
			local offset = -length / 2 + (length * qi) / (postCount - 1)
			local px = if alongZ then seg.pos.X else seg.pos.X + offset
			local pz = if alongZ then seg.pos.Z + offset else seg.pos.Z
			Geometry.box({
				name = "FencePost",
				size = Vector3.new(0.09, fenceH + 0.04, 0.09),
				position = Vector3.new(px, baseH + fenceH / 2 + 0.02, pz),
				color = COLORS.fence,
				parent = parent,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
		end
		-- 수직 흰색 스틸 피켓 살대 (동측 정문 도로변 0.42m, 기타 3면 0.56m 로 파트 절감)
		local isEastFront = alongZ and math.abs(seg.pos.X - eastX) < 0.5
		local pitch = if isEastFront then 0.42 else 0.56
		local count = math.max(1, math.floor(length / pitch))
		for pi = 0, count - 1 do
			local offset = -length / 2 + (pi + 0.5) * (length / count)
			local px = if alongZ then seg.pos.X else seg.pos.X + offset
			local pz = if alongZ then seg.pos.Z + offset else seg.pos.Z
			Geometry.box({
				name = "FencePicket",
				size = Vector3.new(0.055, fenceH - 0.06, 0.055),
				position = Vector3.new(px, baseH + (fenceH - 0.06) / 2, pz),
				color = COLORS.fence,
				parent = parent,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
		end
	end
end

-- 동측 정문 (강남1길 방향, X = gateX, Z = gateZ 중심, +X 동쪽 도로를 향함)
-- 로드뷰(DinCYGB6-nThfrMXe6v1VQ)에서 서쪽(-X)으로 바라볼 때:
--   화면 우측 = 북쪽(sz=-1, "안동강남초등학교 / 병설유치원" 현판 + 배움터 지킴이실 + 주황·갈색 아치 캐노피)
--   화면 좌측 = 남쪽(sz=+1, 도로명주소 "78" + "안동강남초등학교" 현판 + 태양광 트러스 2기 + 갈색 유리 게시판)
local function buildEastGate(
	parent: Instance,
	gateX: number,
	gateZ: number,
	gateWidth: number,
	main: Building
)
	local postXSize = 1.1 -- 동서 두께
	local postH = 2.6
	local postZSize = 2.8 -- 남북 폭

	for _, sz in { -1, 1 } do
		local pz = gateZ + sz * (gateWidth / 2 + postZSize / 2)
		local post = Geometry.box({
			name = "GatePost",
			size = Vector3.new(postXSize, postH, postZSize),
			position = Vector3.new(gateX, postH / 2, pz),
			color = COLORS.gateBrick,
			parent = parent,
			material = Enum.Material.Brick,
		})
		post:SetAttribute("Cladding", "brick_red")
		-- 적갈색 벽돌 수평 줄눈 (4단) — 동측(+X) 노출면에 얇게 새긴다
		for course = 1, 4 do
			local jointY = (postH / 5) * course
			Geometry.box({
				name = "GatePostJoint",
				size = Vector3.new(0.03, 0.04, postZSize - 0.06),
				position = Vector3.new(gateX + postXSize / 2 + 0.005, jointY, pz),
				color = COLORS.gateJoint,
				parent = parent,
				material = Enum.Material.Concrete,
				castShadow = false,
				canCollide = false,
			})
		end
		-- 기둥 상단 밝은 회색 화강석 몰딩 및 캡석
		local cornice = Geometry.box({
			name = "GatePostCornice",
			size = Vector3.new(postXSize + 0.12, 0.14, postZSize + 0.12),
			position = Vector3.new(gateX, postH - 0.05, pz),
			color = COLORS.gateCapStone,
			parent = parent,
			material = Enum.Material.Concrete,
		})
		cornice:SetAttribute("Cladding", "painted_concrete")
		local cap = Geometry.box({
			name = "GatePostCap",
			size = Vector3.new(postXSize + 0.24, 0.22, postZSize + 0.24),
			position = Vector3.new(gateX, postH + 0.11, pz),
			color = COLORS.gateCapStone,
			parent = parent,
			material = Enum.Material.Concrete,
		})
		cap:SetAttribute("Cladding", "painted_concrete")
	end

	-- 우측(북측, sz=-1) 기둥 동측(+X) 정면: 검은 대리석 교명판 "안동강남초등학교\n병설유치원"
	local rightPostZ = gateZ - (gateWidth / 2 + postZSize / 2)
	Geometry.sign(parent, {
		name = "GateSignRight",
		size = Vector3.new(2.1, 0.75, 0.12),
		position = Vector3.new(gateX + postXSize / 2 + 0.06, 1.55, rightPostZ),
		text = "안동강남초등학교\n병설유치원",
		textColor = Color3.fromRGB(255, 255, 255),
		backgroundColor = COLORS.signBg,
		rotationY = 90,
	})

	-- 좌측(남측, sz=+1) 기둥 동측(+X) 정면:
	-- 상단 중앙 청색 도로명주소판 "78", 중앙 검은 교명판 "안동강남초등학교",
	-- 우측(북측) 적색 "에스원" 표지 + 황색 안내판, 좌측(남측) 백색 안내판
	local leftPostZ = gateZ + (gateWidth / 2 + postZSize / 2)
	local eastFaceX = gateX + postXSize / 2
	Geometry.sign(parent, {
		name = "GateAddr78",
		size = Vector3.new(0.38, 0.40, 0.08),
		position = Vector3.new(eastFaceX + 0.05, postH - 0.36, leftPostZ),
		text = "78",
		textColor = Color3.fromRGB(255, 255, 255),
		backgroundColor = Color3.fromRGB(28, 72, 150),
		rotationY = 90,
	})
	Geometry.sign(parent, {
		name = "GateSignLeft",
		size = Vector3.new(1.45, 0.52, 0.12),
		position = Vector3.new(eastFaceX + 0.06, 1.38, leftPostZ),
		text = "안동강남초등학교",
		textColor = Color3.fromRGB(255, 255, 255),
		backgroundColor = COLORS.signBg,
		rotationY = 90,
	})
	Geometry.box({
		name = "GateNoticeS1Header",
		size = Vector3.new(0.08, 0.16, 0.38),
		position = Vector3.new(eastFaceX + 0.05, 1.84, leftPostZ - 1.02),
		color = COLORS.trimWhite,
		parent = parent,
	})
	Geometry.sign(parent, {
		name = "GateNoticeRed",
		size = Vector3.new(0.38, 0.28, 0.08),
		position = Vector3.new(eastFaceX + 0.05, 1.62, leftPostZ - 1.02),
		text = "에스원",
		textColor = Color3.fromRGB(255, 255, 255),
		backgroundColor = Color3.fromRGB(206, 36, 44),
		rotationY = 90,
	})
	Geometry.box({
		name = "GateNoticeYellow",
		size = Vector3.new(0.08, 0.48, 0.38),
		position = Vector3.new(eastFaceX + 0.05, 1.18, leftPostZ - 1.02),
		color = Color3.fromRGB(238, 198, 42),
		parent = parent,
	})
	Geometry.box({
		name = "GateNoticeWhite",
		size = Vector3.new(0.08, 0.56, 0.48),
		position = Vector3.new(eastFaceX + 0.05, 1.48, leftPostZ + 1.02),
		color = COLORS.trimWhite,
		parent = parent,
	})
	Geometry.box({
		name = "GateNoticeWhiteSub",
		size = Vector3.new(0.08, 0.24, 0.48),
		position = Vector3.new(eastFaceX + 0.05, 0.98, leftPostZ + 1.02),
		color = COLORS.trimWhite,
		parent = parent,
	})

	-- 남측 교문 기둥 상단: verdict_facade_4 로 허공 부유 태양광 트러스·패널·흑색 박스 전면 제거

	-- 남측 교문 기둥 바로 남쪽(leftPostZ + 2.4): 갈색 프레임 유리 게시판 (NoticeBoardFrame, NoticeBoardGlass, NoticeBoardRoof)
	local nbX = gateX + 0.15
	local nbZ = leftPostZ + 2.4
	Geometry.box({
		name = "NoticeBoardFrame",
		size = Vector3.new(0.24, 2.35, 1.85),
		position = Vector3.new(nbX, 1.18, nbZ),
		color = COLORS.noticeBrown,
		parent = parent,
		material = Enum.Material.Metal,
	})
	Geometry.box({
		name = "NoticeBoardBacking",
		size = Vector3.new(0.14, 1.55, 1.62),
		position = Vector3.new(nbX + 0.04, 1.42, nbZ),
		color = Color3.fromRGB(224, 232, 222),
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	Geometry.box({
		name = "NoticeBoardGlass",
		size = Vector3.new(0.08, 1.62, 1.68),
		position = Vector3.new(nbX + 0.12, 1.42, nbZ),
		color = COLORS.window,
		parent = parent,
		material = Enum.Material.Glass,
		transparency = 0.25,
		canCollide = false,
	})
	Geometry.box({
		name = "NoticeBoardRoof",
		size = Vector3.new(0.68, 0.24, 2.15),
		position = Vector3.new(nbX + 0.05, 2.44, nbZ),
		color = COLORS.noticeBrown,
		parent = parent,
		material = Enum.Material.Metal,
	})

	-- 은색 접이식(아코디언) 자바라 게이트 (상단 원형/아치 캡 포함)
	Geometry.box({
		name = "GateBar",
		size = Vector3.new(0.16, 1.32, gateWidth - 0.3),
		position = Vector3.new(gateX, 0.72, gateZ),
		color = COLORS.gateMetal,
		parent = parent,
		material = Enum.Material.Metal,
		transparency = 0.45,
	})
	local numRibs = 15
	for i = 0, numRibs - 1 do
		local rz = gateZ - (gateWidth - 0.6) / 2 + i * ((gateWidth - 0.6) / (numRibs - 1))
		Geometry.box({
			name = "GateRib",
			size = Vector3.new(0.20, 1.48, 0.07),
			position = Vector3.new(gateX, 0.78, rz),
			color = COLORS.gateMetal,
			parent = parent,
			material = Enum.Material.Metal,
		})
		Geometry.box({
			name = "GateArchCap",
			size = Vector3.new(0.22, 0.20, 0.26),
			position = Vector3.new(gateX, 1.56, rz),
			color = COLORS.gateMetal,
			parent = parent,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
		})
	end

	-- 우측(북측) 정문 안쪽 배움터 지킴이실 부스 (GuardBox)
	local guardX = gateX - 3.2
	local guardZ = rightPostZ + 1.4
	Geometry.box({
		name = "GuardBox",
		size = Vector3.new(2.4, 2.5, 2.6),
		position = Vector3.new(guardX, 1.25, guardZ),
		color = COLORS.guardBox,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	Geometry.box({
		name = "GuardBoxRoof",
		size = Vector3.new(2.7, 0.22, 2.9),
		position = Vector3.new(guardX, 2.61, guardZ),
		color = COLORS.canopyFrame,
		parent = parent,
		material = Enum.Material.Metal,
	})
	Geometry.box({
		name = "GuardBoxWindowFrame",
		size = Vector3.new(0.14, 1.12, 1.72),
		position = Vector3.new(guardX + 1.18, 1.45, guardZ),
		color = COLORS.trimWhite,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	Geometry.box({
		name = "GuardBoxWindow",
		size = Vector3.new(0.16, 0.96, 1.54),
		position = Vector3.new(guardX + 1.19, 1.45, guardZ),
		color = COLORS.window,
		parent = parent,
		material = Enum.Material.Glass,
		transparency = 0.22,
		canCollide = false,
	})
	Geometry.box({
		name = "GuardSignBannerTop",
		size = Vector3.new(0.14, 0.36, 2.55),
		position = Vector3.new(guardX + 1.22, 2.52, guardZ),
		color = COLORS.guardBox,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	Geometry.sign(parent, {
		name = "GuardSign",
		size = Vector3.new(2.55, 0.62, 0.14),
		position = Vector3.new(guardX + 1.24, 2.34, guardZ),
		text = "안동강남초등학교\n배움터 지킴이실",
		textColor = Color3.fromRGB(28, 44, 32),
		backgroundColor = Color3.fromRGB(232, 192, 58),
		rotationY = 90,
	})

	-- 좌측(남측) 기둥 남서쪽 후방: 청색 지붕 등하교 대기소 (ShelterRoof, ShelterBack)
	local shelterX = gateX - 2.6
	local shelterZ = leftPostZ + 7.2
	Geometry.box({
		name = "ShelterRoof",
		size = Vector3.new(2.2, 0.24, 8.5),
		position = Vector3.new(shelterX, 2.6, shelterZ),
		color = COLORS.shelterRoof,
		parent = parent,
		material = Enum.Material.Metal,
	})
	Geometry.box({
		name = "ShelterBack",
		size = Vector3.new(0.16, 1.9, 8.0),
		position = Vector3.new(shelterX - 0.8, 1.4, shelterZ),
		color = COLORS.window,
		parent = parent,
		material = Enum.Material.Glass,
		transparency = 0.25,
	})
	for _, dz in { -3.6, -1.2, 1.2, 3.6 } do
		Geometry.box({
			name = "ShelterPost",
			size = Vector3.new(0.16, 2.5, 0.16),
			position = Vector3.new(shelterX + 0.7, 1.25, shelterZ + dz),
			color = COLORS.gate,
			parent = parent,
			material = Enum.Material.Metal,
		})
	end

	-- 우측(북측) 보행로: 주황·갈색 곡면/계단형 폴리카보네이트 아치 캐노피 통로 (EntranceCanopyRoof)
	local canopyCenterX = gateX - 2.8
	local canopyStartZ = rightPostZ
	local canopyEndZ = main.offsetZ + main.depth / 2
	local canopyLen = math.max(8.0, canopyStartZ - canopyEndZ)
	local canopyMidZ = (canopyStartZ + canopyEndZ) / 2
	local canopyW = 3.2
	local canopyBaseH = 3.25

	-- 아치 상단 중앙 주황 반투명 지붕 (대표 파트명 EntranceCanopyRoof 유지)
	Geometry.box({
		name = "EntranceCanopyRoof",
		size = Vector3.new(1.4, 0.18, canopyLen),
		position = Vector3.new(canopyCenterX, canopyBaseH + 0.52, canopyMidZ),
		color = COLORS.canopyRoof,
		parent = parent,
		material = Enum.Material.Glass,
		transparency = 0.18,
	})
	-- 아치 좌우 경사 단 (주황 폴리카보네이트 곡면 표현)
	for _, sx in { -1, 1 } do
		local sideStrip = Geometry.box({
			name = "EntranceCanopyArchSide",
			size = Vector3.new(1.15, 0.14, canopyLen),
			position = Vector3.new(canopyCenterX + sx * 1.05, canopyBaseH + 0.30, canopyMidZ),
			color = COLORS.canopyRoof,
			parent = parent,
			material = Enum.Material.Glass,
			transparency = 0.2,
		})
		sideStrip.CFrame = sideStrip.CFrame * CFrame.Angles(0, 0, math.rad(-sx * 20))

		Geometry.box({
			name = "CanopyLongBeam",
			size = Vector3.new(0.18, 0.24, canopyLen),
			position = Vector3.new(canopyCenterX + sx * (canopyW / 2), canopyBaseH, canopyMidZ),
			color = COLORS.canopyFrame,
			parent = parent,
			material = Enum.Material.Metal,
		})
	end

	-- 정문 입구 연결 아치 캐노피 (EastGateEntryCanopy)
	Geometry.box({
		name = "EastGateEntryCanopy",
		size = Vector3.new(3.2, 0.18, 3.2),
		position = Vector3.new(canopyCenterX, canopyBaseH + 0.38, rightPostZ + 0.4),
		color = COLORS.canopyRoof,
		parent = parent,
		material = Enum.Material.Glass,
		transparency = 0.18,
	})

	-- 동측(+X) 상단 프리즈 보드 및 "안동강남유치원" 배너 현판
	Geometry.sign(parent, {
		name = "CanopyKinderSign",
		size = Vector3.new(5.2, 0.48, 0.12),
		position = Vector3.new(
			canopyCenterX + canopyW / 2 + 0.08,
			canopyBaseH + 0.18,
			rightPostZ - 3.8
		),
		text = "안동강남유치원",
		textColor = Color3.fromRGB(255, 238, 196),
		backgroundColor = COLORS.canopyFrame,
		rotationY = 90,
	})

	-- 적갈색 기둥 및 아치 가로보
	local numSpans = math.max(5, math.floor(canopyLen / 6.0))
	for i = 0, numSpans do
		local pz = canopyStartZ - i * (canopyLen / numSpans)
		for _, sx in { -1, 1 } do
			Geometry.box({
				name = "CanopyPillar",
				size = Vector3.new(0.20, canopyBaseH, 0.20),
				position = Vector3.new(canopyCenterX + sx * (canopyW / 2), canopyBaseH / 2, pz),
				color = COLORS.canopyFrame,
				parent = parent,
				material = Enum.Material.Metal,
			})
		end
		Geometry.box({
			name = "CanopyArchRib",
			size = Vector3.new(canopyW + 0.2, 0.18, 0.18),
			position = Vector3.new(canopyCenterX, canopyBaseH + 0.12, pz),
			color = COLORS.canopyFrame,
			parent = parent,
			material = Enum.Material.Metal,
		})
	end
end

-- 북관(MainBuilding) 세부: 중앙 계단실 돌출코어, 동단 날개동, 남측 중앙 현관 캐노피
local function buildNorthWingDetails(parent: Instance, main: Building)
	local stairW = 8.0
	local stairD = 5.0
	buildBody(parent, {
		name = "NorthWing_CenterStairCore",
		offsetX = main.offsetX,
		offsetZ = main.offsetZ - main.depth / 2 - 2.5,
		width = stairW,
		depth = stairD,
		floors = main.floors,
		floorHeight = main.floorHeight,
		columns = 2,
		brickTrim = true,
	}, COLORS.brick, COLORS.window)

	-- 본관 동측 끝면(X = main.offsetX + main.width/2) 북측 계단실만 1.2m 돌출.
	-- 남측은 본관(main)과 면을 맞춰 Landmarks/SchoolCampus 의 올리브그린+갈색기둥 동측 날개와 겹치지 않게 한다.
	local eastW = 13.8
	local eastD = main.depth + 1.2
	buildBody(parent, {
		name = "NorthWing_EastEndWing",
		offsetX = main.offsetX + main.width / 2 - 7.0,
		offsetZ = main.offsetZ - 0.6,
		width = eastW,
		depth = eastD,
		floors = main.floors,
		floorHeight = main.floorHeight,
		columns = 3,
		brickTrim = true,
		yOffset = -0.02,
	}, COLORS.brick, COLORS.window)

	local porchW = 9.2
	local porchD = 3.2
	local porchH = 4.2
	local porchX = main.offsetX - 2.0
	local porchZ = main.offsetZ + main.depth / 2 + 1.6
	Geometry.box({
		name = "MainEntrancePorch",
		size = Vector3.new(porchW, 0.42, porchD),
		position = Vector3.new(porchX, porchH, porchZ),
		color = COLORS.trimWhite,
		parent = parent,
		material = Enum.Material.Concrete,
	})
	for _, sx in { -1, 1 } do
		Geometry.box({
			name = "MainEntrancePorchPillar",
			size = Vector3.new(0.45, porchH, 0.45),
			position = Vector3.new(
				porchX + sx * (porchW / 2 - 0.6),
				porchH / 2,
				porchZ + porchD / 2 - 0.35
			),
			color = COLORS.trimWhite,
			parent = parent,
			material = Enum.Material.Concrete,
		})
	end
end

-- 남서측 체육관·병설유치원(SouthAnnex, "강남마루") 세부:
-- 상부 백색/밝은회색 체육관 외벽 + 주황/테라코타 포인트 패널 + 동측 상단 "강남마루" 사인 + 유치원 캐노피 + 청색 천막 2동
local function buildSouthAnnexDetails(parent: Instance, annex: Building)
	local baseH = annex.floors * annex.floorHeight
	local gymAddH = 4.2
	local totalH = baseH + gymAddH
	local eastFaceX = annex.offsetX + annex.width / 2

	-- 2층 체육관(강남마루) 상부 증축 매스 (밝은 회백색 외장 + 진회색 지붕 처마 띠)
	Geometry.box({
		name = "SouthAnnexUpperGym",
		size = Vector3.new(annex.width + 0.16, gymAddH, annex.depth + 0.16),
		position = Vector3.new(annex.offsetX, baseH + gymAddH / 2, annex.offsetZ),
		color = COLORS.annexLight,
		parent = parent,
		material = Enum.Material.Concrete,
	})
	Geometry.box({
		name = "SouthAnnexRoofFascia",
		size = Vector3.new(annex.width + 0.6, 0.55, annex.depth + 0.6),
		position = Vector3.new(annex.offsetX, totalH + 0.25, annex.offsetZ),
		color = Color3.fromRGB(76, 80, 88),
		parent = parent,
		material = Enum.Material.Metal,
	})

	-- 동측(+X) 정면 주황/테라코타 포인트 패널 및 체육관 고창
	Geometry.box({
		name = "SouthAnnexAccentPanel",
		size = Vector3.new(0.22, 4.6, 11.5),
		position = Vector3.new(eastFaceX + 0.12, baseH + 1.1, annex.offsetZ - 1.5),
		color = COLORS.annexTerracotta,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	for i = -2, 2 do
		local gymWin = Geometry.box({
			name = string.format("SouthAnnexGymWindow_%d", i + 3),
			size = Vector3.new(0.26, 2.6, 1.45),
			position = Vector3.new(eastFaceX + 0.14, baseH + 0.8, annex.offsetZ - 1.5 + i * 2.0),
			color = COLORS.window,
			parent = parent,
			material = Enum.Material.Glass,
			transparency = 0.34,
			canCollide = false,
		})
		gymWin.Reflectance = 0.50
		gymWin:SetAttribute("FacadeExact", true)
	end

	-- 동측(+X) 상단 "강남마루" 현판 (rotationY = 90)
	Geometry.sign(parent, {
		name = "SouthAnnexSign",
		size = Vector3.new(4.8, 1.05, 0.16),
		position = Vector3.new(eastFaceX + 0.18, totalH - 1.25, annex.offsetZ - 10.2),
		text = "강남마루",
		textColor = Color3.fromRGB(54, 58, 64),
		backgroundColor = COLORS.annexLight,
		rotationY = 90,
	})

	local canopyW = 3.2
	local canopyD = 8.0
	local canopyX = eastFaceX + 1.8
	local canopyZ = annex.offsetZ - 6.0
	Geometry.box({
		name = "KindergartenCanopy",
		size = Vector3.new(canopyW, 0.28, canopyD),
		position = Vector3.new(canopyX, 3.2, canopyZ),
		color = COLORS.kinderYellow,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	Geometry.box({
		name = "KindergartenCanopyTrim",
		size = Vector3.new(canopyW + 0.1, 0.16, canopyD + 0.1),
		position = Vector3.new(canopyX, 3.42, canopyZ),
		color = COLORS.kinderRed,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	for _, sz in { -1, 1 } do
		Geometry.box({
			name = "KindergartenCanopyPillar",
			size = Vector3.new(0.24, 3.2, 0.24),
			position = Vector3.new(
				canopyX + canopyW / 2 - 0.3,
				1.6,
				canopyZ + sz * (canopyD / 2 - 0.5)
			),
			color = COLORS.tentBlue,
			parent = parent,
			material = Enum.Material.Metal,
		})
	end

	local tentW = 3.4
	local tentD = 8.0
	local tentX = eastFaceX + 2.2
	local tentZ = annex.offsetZ + 4.0
	Geometry.box({
		name = "SouthWestBlueCanopies",
		size = Vector3.new(tentW, 0.26, tentD),
		position = Vector3.new(tentX, 3.0, tentZ),
		color = COLORS.tentBlue,
		parent = parent,
		material = Enum.Material.Fabric,
	})
	for idx, dz in { -2.0, 2.0 } do
		Geometry.box({
			name = if idx == 1 then "SWBlueTentNorth" else "SWBlueTentSouth",
			size = Vector3.new(tentW - 0.2, 0.32, 3.4),
			position = Vector3.new(tentX, 3.25, tentZ + dz),
			color = COLORS.tentBlue,
			parent = parent,
			material = Enum.Material.Fabric,
		})
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				Geometry.box({
					name = "SWBlueTentLeg",
					size = Vector3.new(0.14, 3.0, 0.14),
					position = Vector3.new(tentX + sx * 1.5, 1.5, tentZ + dz + sz * 1.6),
					color = COLORS.gate,
					parent = parent,
					material = Enum.Material.Metal,
				})
			end
		end
	end
end

-- 축구 골대 (서측 GoalWest / 동측 GoalEast: 선명한 백색 포스트/크로스바 + 하단 청색 스트라이프)
local function buildSoccerGoal(
	parent: Instance,
	name: string,
	gx: number,
	gz: number,
	openTowardX: number
)
	local goalW = 1.3
	local goalD = 5.4
	local goalH = 2.35
	local frontX = gx + openTowardX * (goalW / 2 - 0.08)
	local backX = gx - openTowardX * (goalW / 2 - 0.08)

	-- 전면 상단 백색 크로스바 (대표 파트명 GoalWest / GoalEast 유지)
	Geometry.box({
		name = name,
		size = Vector3.new(0.16, 0.16, goalD),
		position = Vector3.new(frontX, goalH, gz),
		color = COLORS.line,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	-- 후면 하단 바
	Geometry.box({
		name = name .. "BackBar",
		size = Vector3.new(0.12, 0.12, goalD),
		position = Vector3.new(backX, 0.12, gz),
		color = COLORS.line,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
	})
	for _, sz in { -1, 1 } do
		local pz = gz + sz * (goalD / 2 - 0.08)
		-- 전면 백색 포스트
		Geometry.box({
			name = name .. "Post",
			size = Vector3.new(0.16, goalH, 0.16),
			position = Vector3.new(frontX, goalH / 2, pz),
			color = COLORS.line,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
		})
		-- 포스트 하단 청색 스트라이프 슬리브 (로드뷰 관측)
		Geometry.box({
			name = name .. "PostBlueStripe",
			size = Vector3.new(0.18, 0.85, 0.18),
			position = Vector3.new(frontX, 0.45, pz),
			color = COLORS.goalBlue,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
		})
		-- 상단 측면 지지바 및 후면 지지 포스트
		Geometry.box({
			name = name .. "TopSideBar",
			size = Vector3.new(goalW, 0.12, 0.12),
			position = Vector3.new(gx, goalH, pz),
			color = COLORS.line,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
		})
		Geometry.box({
			name = name .. "BottomSideBar",
			size = Vector3.new(goalW, 0.12, 0.12),
			position = Vector3.new(gx, 0.12, pz),
			color = COLORS.line,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
		})
		Geometry.box({
			name = name .. "BackPost",
			size = Vector3.new(0.12, goalH, 0.12),
			position = Vector3.new(backX, goalH / 2, pz),
			color = COLORS.line,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
		})
	end
end

-- 운동장 + 트랙 + 축구골대 + 북측 조회대/차양막 + 남측 장대 차양막
local function buildPlayground(
	parent: Instance,
	field: { width: number, depth: number, offsetX: number, offsetZ: number }
)
	local fx = field.offsetX
	local fz = field.offsetZ
	local fw = field.width
	local fd = field.depth

	-- 외곽 잔디 띠
	Geometry.box({
		name = "FieldBorder",
		size = Vector3.new(fw + 8, 0.08, fd + 8),
		position = Vector3.new(fx, 0.04, fz),
		color = COLORS.grass,
		parent = parent,
		material = Enum.Material.Grass,
	})
	-- 마사토(모래) 운동장
	Geometry.box({
		name = "Field",
		size = Vector3.new(fw, 0.12, fd),
		position = Vector3.new(fx, 0.06, fz),
		color = COLORS.sand,
		parent = parent,
		material = Enum.Material.Sand,
	})
	-- 트랙 백선 (외곽 직사각 + 내부 타원/트랙 레인 + 중앙선)
	local tw = fw - 12
	local td = fd - 18
	for _, inset in { 0, 2.5 } do
		local w = tw - inset * 2
		local d = td - inset * 2
		for _, s in { -1, 1 } do
			Geometry.box({
				name = "TrackLineEW",
				size = Vector3.new(w, 0.02, 0.22),
				position = Vector3.new(fx, 0.13, fz + s * d / 2),
				color = COLORS.line,
				parent = parent,
				canCollide = false,
			})
			Geometry.box({
				name = "TrackLineNS",
				size = Vector3.new(0.22, 0.02, d),
				position = Vector3.new(fx + s * w / 2, 0.13, fz),
				color = COLORS.line,
				parent = parent,
				canCollide = false,
			})
		end
	end
	Geometry.box({
		name = "PitchCenterLine",
		size = Vector3.new(0.2, 0.02, td - 5),
		position = Vector3.new(fx, 0.13, fz),
		color = COLORS.line,
		parent = parent,
		canCollide = false,
	})

	-- 서측·동측 축구 골대 (GoalWest, GoalEast)
	local goalOffset = (tw - 6) / 2
	buildSoccerGoal(parent, "GoalWest", fx - goalOffset, fz, 1)
	buildSoccerGoal(parent, "GoalEast", fx + goalOffset, fz, -1)

	-- 북측 조회대 + 곡면 백색 관람석 차양막 (Podium, SpectatorCanopy)
	local standZ = fz - fd / 2 - 4.5
	Geometry.box({
		name = "Podium",
		size = Vector3.new(7.6, 0.9, 4.8),
		position = Vector3.new(fx, 0.45, standZ),
		color = COLORS.concrete,
		parent = parent,
		material = Enum.Material.Concrete,
	})
	Geometry.box({
		name = "SpectatorCanopy",
		size = Vector3.new(44, 0.25, 4.8),
		position = Vector3.new(fx, 3.6, standZ),
		color = COLORS.trimWhite,
		parent = parent,
		material = Enum.Material.Fabric,
	})
	Geometry.box({
		name = "NorthPodiumCanopyArch",
		size = Vector3.new(8.4, 0.35, 5.2),
		position = Vector3.new(fx, 3.9, standZ),
		color = COLORS.trimWhite,
		parent = parent,
		material = Enum.Material.Fabric,
	})
	for i = -3, 3 do
		Geometry.box({
			name = "SpectatorCanopyPillar",
			size = Vector3.new(0.2, 3.6, 0.2),
			position = Vector3.new(fx + i * 6.5, 1.8, standZ - 1.8),
			color = COLORS.gate,
			parent = parent,
			material = Enum.Material.Metal,
		})
	end

	-- 남측 장대형 청록·겨자 곡면 차양막 + 은색 마스트·사선 버팀대 (네이버 거리뷰 yDqQ_Cx5cX·zn1ZhoKTfU 실측)
	local southCanopyW = fw - 6.0
	local southCanopyD = 4.6
	local southCanopyX = fx + 4.0
	local southCanopyZ = fz + fd / 2 + 3.2
	local springY = 3.05
	Geometry.box({
		name = "SouthLongShadeCanopy",
		size = Vector3.new(southCanopyW, 0.14, 0.24),
		position = Vector3.new(southCanopyX, springY + 0.52, southCanopyZ),
		color = COLORS.shadeMast,
		parent = parent,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	local bays = 14
	local bayW = southCanopyW / bays
	local startX = southCanopyX - southCanopyW / 2
	for b = 1, bays do
		local bx = startX + (b - 0.5) * bayW
		local bayCol = if b % 3 == 0 then COLORS.shadeYellow else COLORS.shadeTeal
		-- 3단 곡면 아치 막(북·중앙·남)
		Geometry.box({
			name = "SouthLongShadeCanopyBay",
			size = Vector3.new(bayW - 0.1, 0.10, southCanopyD * 0.38),
			position = Vector3.new(bx, springY + 0.56, southCanopyZ),
			color = bayCol,
			parent = parent,
			material = Enum.Material.Fabric,
			canCollide = false,
		})
		for _, sz in { -1, 1 } do
			local slope = Geometry.box({
				name = "SouthLongShadeCanopyBay",
				size = Vector3.new(bayW - 0.1, 0.09, southCanopyD * 0.36),
				position = Vector3.new(bx, springY + 0.30, southCanopyZ + sz * southCanopyD * 0.32),
				color = bayCol,
				parent = parent,
				material = Enum.Material.Fabric,
				canCollide = false,
			})
			slope.CFrame *= CFrame.Angles(math.rad(-sz * 22), 0, 0)
		end
		if b % 2 == 1 then
			Geometry.box({
				name = "SouthLongShadeCanopyPost",
				size = Vector3.new(0.16, springY, 0.16),
				position = Vector3.new(bx, springY / 2, southCanopyZ + southCanopyD / 2 - 0.28),
				color = COLORS.shadeMast,
				parent = parent,
				material = Enum.Material.Metal,
			})
		end
	end
	-- 지붕 위로 솟은 은색 강관 마스트 5기 + 양측 사선 인장 버팀대
	for m = 0, 4 do
		local mx = startX + 4.5 + m * ((southCanopyW - 9.0) / 4)
		local mast = Geometry.box({
			name = "SouthShadeMast",
			size = Vector3.new(6.1, 0.24, 0.24),
			position = Vector3.new(mx, 3.05, southCanopyZ),
			color = COLORS.shadeMast,
			parent = parent,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
		})
		mast.CFrame = CFrame.new(mast.Position) * CFrame.Angles(0, 0, math.pi / 2)
		for _, sx in { -1, 1 } do
			local strut = Geometry.box({
				name = "SouthShadeStrut",
				size = Vector3.new(0.09, 3.3, 0.09),
				position = Vector3.new(mx + sx * 1.15, springY + 1.48, southCanopyZ + 0.75),
				color = COLORS.shadeMast,
				parent = parent,
				material = Enum.Material.Metal,
				canCollide = false,
			})
			strut.CFrame *= CFrame.Angles(math.rad(-18), 0, math.rad(sx * 36))
		end
	end
end

function School.build(record: any): Model
	local params = record.params
	local model = Instance.new("Model")
	model.Name = record.name or "School"

	local siteCX = params.site.offsetX or 51
	local siteCZ = params.site.offsetZ or -1
	Geometry.box({
		name = "Site",
		size = Vector3.new(params.site.width, 0.4, params.site.depth),
		position = Vector3.new(siteCX, -0.2, siteCZ),
		color = Color3.fromRGB(190, 188, 182),
		parent = model,
		material = Enum.Material.Concrete,
	})

	buildPlayground(model, params.field)

	-- 본관 북측 동서동 (4층 적벽돌 + 백색 띠 + 북측 계단코어/동단 날개/남측 현관 캐노피)
	local mainBuilding: Building = {
		name = "MainBuilding",
		offsetX = params.main.offsetX,
		offsetZ = params.main.offsetZ,
		width = params.main.width,
		depth = params.main.depth,
		floors = params.main.floors,
		floorHeight = params.main.floorHeight,
		columns = params.main.columns,
		brickTrim = true,
	}
	buildBody(model, mainBuilding, COLORS.brick, COLORS.window)
	buildNorthWingDetails(model, mainBuilding)

	-- 본관 서측 남북동 (4층 적벽돌 + 백색 띠, 정문 좌측 건물)
	if params.westWing then
		buildBody(model, {
			name = "WestWing",
			offsetX = params.westWing.offsetX,
			offsetZ = params.westWing.offsetZ,
			width = params.westWing.width,
			depth = params.westWing.depth,
			floors = params.westWing.floors,
			floorHeight = params.westWing.floorHeight,
			columns = params.westWing.columns,
			vertical = true,
			brickTrim = true,
		}, COLORS.brick, COLORS.window)
	end

	-- 남서측 병설유치원 / 체육관·급식동 + 유치원 캐노피 및 청색 천막
	if params.annex then
		local annexBuilding: Building = {
			name = "SouthAnnex",
			offsetX = params.annex.offsetX,
			offsetZ = params.annex.offsetZ,
			width = params.annex.width,
			depth = params.annex.depth,
			floors = params.annex.floors,
			floorHeight = params.annex.floorHeight,
			columns = params.annex.columns,
			vertical = params.annex.vertical == true,
			skipRoof = true,
		}
		buildBody(model, annexBuilding, COLORS.annexLight, COLORS.window)
		buildSouthAnnexDetails(model, annexBuilding)
	end

	-- 추가 부속동 (배움터지킴이실, 북측 창고 등 VWorld 실측; 본관과 Z가 겹치면 북쪽으로 클램프)
	if params.extra then
		local mainNorthEdge = mainBuilding.offsetZ - mainBuilding.depth / 2
		local mainSouthEdge = mainBuilding.offsetZ + mainBuilding.depth / 2
		for _, b in params.extra do
			local extraZ = b.offsetZ
			local overlapsMainX = math.abs(b.offsetX - mainBuilding.offsetX)
				< (b.width + mainBuilding.width) / 2
			local overlapsMainZ = (extraZ + b.depth / 2 > mainNorthEdge - 0.8)
				and (extraZ - b.depth / 2 < mainSouthEdge + 0.8)
			if overlapsMainX and overlapsMainZ then
				extraZ = math.min(extraZ, mainNorthEdge - b.depth / 2 - 0.8)
			end
			buildBody(model, {
				name = b.name or "Extra",
				offsetX = b.offsetX,
				offsetZ = extraZ,
				width = b.width,
				depth = b.depth,
				floors = b.floors,
				floorHeight = b.floorHeight,
				columns = b.columns,
				vertical = b.vertical == true,
			}, COLORS.concrete, COLORS.window)
		end
	end

	local gateX = siteCX + params.site.width / 2
	local gateZ = if params.gate and params.gate.offsetZ then params.gate.offsetZ else 7.5
	local gateW = if params.gate and params.gate.width then params.gate.width else 8
	buildFence(model, params.site, gateZ, gateW + 5.6, siteCX, siteCZ)
	buildEastGate(model, gateX, gateZ, gateW, mainBuilding)

	-- 담장 안쪽 학교 소나무/활엽수 조경 (19_east_side_shops.jpg 실측)
	if MeshTemplates.has("Tree_Pine") and MeshTemplates.has("Tree_Deciduous") then
		local halfW = params.site.width / 2
		local halfD = params.site.depth / 2
		local southInsideZ = siteCZ + halfD - 2.4
		local eastInsideX = siteCX + halfW - 2.4
		local idx = 0
		local tx = siteCX - halfW + 8
		while tx <= siteCX + halfW - 8 do
			idx += 1
			local tmpl = if idx % 2 == 1 then "Tree_Pine" else "Tree_Deciduous"
			MeshTemplates.place(tmpl, model, {
				positionM = Vector3.new(tx, 0.0, southInsideZ),
				targetHeightM = if tmpl == "Tree_Pine" then 6.8 else 7.2,
				yawRad = idx * 1.1,
				role = "SchoolYardTree",
				partName = "SchoolYardTree",
				canCollide = false,
				castShadow = true,
			})
			tx += 12.5
		end
		local mainSouthZ = mainBuilding.offsetZ + mainBuilding.depth / 2
		local tz = siteCZ - halfD + 12
		while tz <= siteCZ + halfD - 10 do
			-- 본관 벽면(관통 방지) 및 정문 개구부(동선 확보) 제외
			if tz > mainSouthZ + 5.5 and math.abs(tz - gateZ) > gateW * 0.5 + 7.5 then
				idx += 1
				local tmpl = if idx % 2 == 0 then "Tree_Pine" else "Tree_Deciduous"
				MeshTemplates.place(tmpl, model, {
					positionM = Vector3.new(eastInsideX, 0.0, tz),
					targetHeightM = if tmpl == "Tree_Pine" then 6.4 else 7.0,
					yawRad = idx * 1.4,
					role = "SchoolYardTree",
					partName = "SchoolYardTree",
					canCollide = false,
					castShadow = true,
				})
			end
			tz += 12.5
		end
	end

	model:SetAttribute("blockId", record.id)
	model:SetAttribute("verified", record.verified == true)
	model:SetAttribute("source", record.source or "unknown")
	-- 학교 외장은 적벽돌 파사드(ExteriorPbr 후처리가 읽는 스타일 힌트).
	model:SetAttribute("style", "red_brick")

	return model
end

return School
