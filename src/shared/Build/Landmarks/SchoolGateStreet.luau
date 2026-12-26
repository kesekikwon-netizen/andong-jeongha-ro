--!strict
-- 강남1길 학교 정문 앞 길. 근거: 네이버 거리뷰 2026-04-10 (2026-12-26 열람) 2RtXEmBuaS·zGy9evfvuW·6je_Y4hRJM·
-- wumDEtUx12·DinCYGB6·DlPs12G8z5·sDS3Ow·8GdGWgbvT7·LD1vScgY 의 동·서·남·북 화면을 보고 자리를 잰 것.
-- 신호등은 없고, 동쪽 정문은 회색 화강석 담과 자바라문이다. 북쪽으로 갈수록 돌 옹벽 위에 흰 말뚝 담이 선다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete

local YELLOW, WHITE = rgb(222, 172, 48), rgb(232, 232, 226)
local RED_ROAD = rgb(104, 46, 44)
local NORTH, SOUTH = -66, 36.4
local FENCE = -9.8

-- 문주 자리(길 방향): 북쪽 문주 -15.6..-12.8, 남쪽 문주 -6.2..-3.0
local GATE_N, GATE_S = -12.8, -6.2

-- 학교 쪽에서 걷어 낼 것(정문·담·차양·경비실·창고)
local SCHOOL_OUT = {
	"^Fence",
	"^Gate",
	"^Notice",
	"^Shelter",
	"^EastGate",
	"^EastBlueRoof",
	"^Canopy",
	"^EntranceCanopy",
	"^Guard",
}
local ROAD_OUT = {
	"^SchoolZone",
	"^Speed30",
	"^SpeedBump",
	"^StreetName",
	"^Delineator",
	"^StopLine",
	"^AsphaltPatch",
}

local function hit(name: string, list: { string }): boolean
	for _, p in list do
		if string.find(name, p) then
			return true
		end
	end
	return false
end

return function(district: Instance): number
	local f: CFrame? = nil
	for _, st in Streets :: { any } do
		if st.name == "SchoolEast" then
			f = CFrame.new(st.x * SPM, 0, st.zCenter * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	local street = district:FindFirstChild("SchoolEast", true)
	if not f or not street then
		return 0
	end
	local base = f
	local out = Instance.new("Folder")
	out.Name = "SchoolGateStreet"
	out.Parent = district

	-- (b, a): b = 길 가운데에서 동쪽으로, a = 남쪽으로. top = 윗면 높이
	local function box(
		name: string,
		b: number,
		a: number,
		top: number,
		size: Vector3,
		color: Color3,
		material: Enum.Material?,
		variant: string?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.Size = size * SPM
		p.CFrame = base * CFrame.new(V(b, top - size.Y / 2, a) * SPM)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		return p
	end
	local function flat(p: Part): Part
		p.CanCollide = false
		p.CastShadow = false
		return p
	end
	local function face(b: number, a: number, yaw: number): Dress.Face
		return {
			cf = base * CFrame.new(V(b, 0, a) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 1,
			parent = out,
		}
	end

	-- 0) 실물에 없는 것 걷기 --------------------------------------------------
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		local rel = base:PointToObjectSpace(d.Position) / SPM
		if rel.Z < -80 or rel.Z > SOUTH + 1 or rel.X < -20 or rel.X > 9 then
			continue
		end
		local parent = d.Parent :: Instance
		local owner = parent.Name
		local span = rel.Z > NORTH
		local atGate = rel.X < -4.4 and rel.Z > GATE_N - 0.6 and rel.Z < GATE_S + 0.6
		if owner == "StreetFurniture_SchoolEast" then
			if span and not hit(d.Name, { "^Scooter", "^StreetSign" }) then
				d:Destroy()
			end
		elseif owner == "SchoolEast" or string.find(owner, "SchoolEast$") then
			if
				(span and hit(d.Name, ROAD_OUT))
				or (atGate and hit(d.Name, { "^Sidewalk", "^Curb", "^Tactile" }))
			then
				d:Destroy()
			elseif span and d.Name == "Crosswalk" then
				d.Color = YELLOW
			elseif span and d.Name == "Sidewalk" then
				d.Color = rgb(64, 68, 78) -- 회색 보도블록
			end
		elseif owner == "안동강남초등학교" then
			if rel.X > -19 and rel.X < -8.5 and hit(d.Name, SCHOOL_OUT) then
				d:Destroy()
			end
		elseif owner == "SchoolLandscaping" or string.find(d.Name, "^Hedge") then
			if rel.X > -13 and rel.X < -8 then
				d:Destroy()
			end
		elseif span and math.abs(rel.X) < 8 and owner == "Roadside" then
			if hit(d.Name, { "^Bollard", "^Tree", "^TrunkCollider" }) then
				d:Destroy()
			elseif d.Name == "SafetyWrap_White" or d.Name == "SafetyWrap_Green" then
				d.Color = rgb(28, 98, 76) -- 전봇대 보호 띠는 초록 한 색
			end
		end
	end
	for _, d in district:GetDescendants() do
		if d:IsA("Model") and string.find(d.Name, "^Tree_") and not d:IsDescendantOf(out) then
			local rel = base:PointToObjectSpace(d:GetPivot().Position) / SPM
			if rel.Z > NORTH and rel.Z < SOUTH and math.abs(rel.X) < 9 then
				d:Destroy()
			end
		end
	end

	-- 1) 바닥 ------------------------------------------------------------------
	local asphalt = street:FindFirstChild("Asphalt")
	local av = if asphalt and asphalt:IsA("BasePart") then asphalt.MaterialVariant else ""
	-- 학교 담 앞 적갈색 아스콘 보도
	for _, r in { { -78, GATE_N - 2.8 }, { GATE_S + 3.2, SOUTH - 4 } } do
		box(
			"RedAsconWalk",
			-8.7,
			(r[1] + r[2]) / 2,
			0.44,
			V(2.3, 0.2, r[2] - r[1]),
			rgb(88, 64, 62),
			Enum.Material.Asphalt,
			av
		)
	end
	-- 정문 앞 진입로(턱 없음)
	box(
		"GateDriveway",
		-8.2,
		(GATE_N + GATE_S) / 2,
		0.205,
		V(7.6, 0.2, GATE_S - GATE_N + 1.2),
		rgb(74, 76, 82),
		Enum.Material.Asphalt,
		av
	)
	box(
		"GateApron",
		-13.5,
		(GATE_N + GATE_S) / 2,
		0.2,
		V(3.4, 0.2, GATE_S - GATE_N),
		rgb(74, 76, 82),
		Enum.Material.Asphalt,
		av
	)

	-- 2) 노면 표시 --------------------------------------------------------------
	local PAINT = Enum.Material.Concrete
	local function paintBox(
		name: string,
		b: number,
		a: number,
		w: number,
		l: number,
		color: Color3,
		top: number?
	): Part
		return flat(box(name, b, a, top or 0.224, V(w, 0.02, l), color, PAINT))
	end
	local function red(b0: number, b1: number, a0: number, a1: number)
		flat(
			box(
				"RedPave",
				(b0 + b1) / 2,
				(a0 + a1) / 2,
				0.214,
				V(b1 - b0, 0.02, a1 - a0),
				RED_ROAD,
				Enum.Material.Asphalt,
				"StreetSchoolZoneRed"
			)
		)
	end
	local function diamond(b: number, a: number)
		local hw, hl = 0.72, 2.0
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do
				local p = paintBox(
					"Diamond",
					b + s * hw / 2,
					a + t * hl / 2,
					0.16,
					math.sqrt(hw * hw + hl * hl) + 0.06,
					WHITE
				)
				p.CFrame *= CFrame.Angles(0, -s * t * math.atan2(hw, hl), 0)
			end
		end
	end
	-- 노면 글자. south = 남쪽으로 가는 차가 읽는 글자
	local function roadGui(
		name: string,
		b: number,
		a: number,
		w: number,
		l: number,
		south: boolean,
		build: (Frame) -> (),
		canvas: Vector2?
	)
		local p = paintBox(name, b, a, l, w, WHITE, 0.236)
		p.Transparency = 1
		p.CFrame *= CFrame.Angles(0, if south then -math.pi / 2 else math.pi / 2, 0)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Top
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = canvas or Vector2.new(400, 400)
		g.LightInfluence = 1
		g.MaxDistance = 260
		local root = Instance.new("Frame")
		root.Size = UDim2.fromScale(1, 1)
		root.BackgroundTransparency = 1
		root.Parent = g
		build(root)
		g.Parent = p
	end
	local function word(root: Frame, text: string)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Text = text
		t.TextScaled = true
		t.TextColor3 = WHITE
		t.Font = Enum.Font.GothamBlack
		t.Parent = root
	end
	local function speed30(b: number, a: number, south: boolean)
		roadGui("Speed30", b, a, 2.1, 3.0, south, function(root)
			local ring = Instance.new("Frame")
			ring.BackgroundTransparency = 1
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromScale(0.5, 0.5)
			ring.Size = UDim2.fromScale(0.88, 0.88)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = ring
			local s = Instance.new("UIStroke")
			s.Color = WHITE
			s.Thickness = 22
			s.Parent = ring
			ring.Parent = root
		end)
	end
	local function speedNumber(b: number, a: number, south: boolean)
		roadGui("Speed30Num", b, a, 1.25, 1.8, south, function(r)
			word(r, "30")
		end, Vector2.new(120, 96))
	end
	local function zoneText(b: number, a: number, south: boolean)
		local d = if south then 1 else -1
		roadGui("ZoneText", b, a + d * 1.5, 2.9, 2.4, south, function(r)
			word(r, "어린이")
		end, Vector2.new(250, 96))
		roadGui("ZoneText", b, a - d * 1.5, 3.1, 2.4, south, function(r)
			word(r, "보호구역")
		end, Vector2.new(330, 96))
	end
	-- 중앙 황색선(정문 앞과 강남6길 어귀는 끊긴다)
	for _, r in { { -78, -49.5 }, { -45, -36 }, { -30, -22.6 }, { -1.5, 30.4 } } do
		paintBox("CenterLine", 0, (r[1] + r[2]) / 2, 0.13, r[2] - r[1], YELLOW)
	end
	-- 붉은 포장
	red(0.1, 4.0, -58, -51)
	red(0.1, 4.0, -43, -37)
	red(0.1, 4.0, -30.5, -25.5)
	red(0.1, 4.0, -16.2, -11.6)
	red(0.1, 4.0, 0.6, 5.6)
	red(0.1, 4.0, 14.5, 30.4)
	red(-4.0, -0.1, -4.6, 7.6)
	red(-4.2, 4.0, 30.4, SOUTH)
	diamond(-2.1, -55)
	diamond(-2.1, -40)
	diamond(2.1, -23.6)
	diamond(2.1, 9)
	diamond(-2.1, 9.6)
	speed30(-2.1, -2.6, true)
	speedNumber(-2.1, -2.6, true)
	speedNumber(2.1, 28.2, false)
	zoneText(-2.1, 2.9, true)
	speed30(2.1, 28.2, false)
	zoneText(2.1, 21.4, false)
	paintBox("StopLine", 2.05, 0.2, 3.8, 0.42, WHITE)
	paintBox("StopLine", -2.05, 29.7, 3.8, 0.42, WHITE)
	paintBox("StopLine", 2.05, -31, 3.8, 0.42, WHITE)
	-- 직진·좌회전 화살표
	paintBox("Arrow", -2.1, 21.6, 0.2, 4.2, WHITE)
	paintBox("Arrow", -1.72, 20.9, 0.8, 0.2, WHITE)
	roadGui("ArrowHead", -2.1, 24.3, 1.1, 1.5, true, function(r)
		word(r, "▲")
	end)
	local left = paintBox("ArrowHead", -1.05, 20.9, 1.1, 0.8, WHITE, 0.236)
	left.Transparency = 1
	Dress.sign(
		{ cf = left.CFrame * CFrame.Angles(-math.pi / 2, 0, 0), width = 1, parent = out },
		0,
		0,
		0,
		1.0,
		0.8,
		nil,
		{
			{ text = "▶", color = WHITE, sx = 1, sy = 1 },
		}
	)
	left:Destroy()
	-- 횡단보도: 의원 앞(흰·황 번갈아), 고원식 교차로 북쪽(황색)
	for i = 0, 8 do
		local b = -3.75 + i * 0.93
		paintBox("Zebra", b, -46.8, 0.5, 3.6, if i % 2 == 0 then YELLOW else WHITE, 0.23)
		paintBox("Zebra", b, 33.2, 0.5, 4.2, YELLOW, 0.232)
	end
	for i = 0, 3 do
		paintBox("SlopeMark", -3.3 + i * 0.95 - 0.4, 30.75, 0.5, 0.5, WHITE).CFrame *= CFrame.Angles(
			0,
			math.pi / 4,
			0
		)
	end
	-- 중앙선 위 붉은 시선유도봉
	for _, a in { -60, -57.8, -55.6, -53.4, -51.2, -29.4, -27.2, -25 } do
		local post = box("LanePost", 0, a, 0.95, V(0.09, 0.72, 0.09), rgb(214, 58, 44))
		post.CanCollide = false
		box("LanePostBase", 0, a, 0.26, V(0.22, 0.05, 0.22), rgb(40, 40, 42)).CanCollide = false
		box("LanePostBand", 0, a, 0.84, V(0.1, 0.08, 0.1), rgb(240, 240, 238)).CanCollide = false
		box("LanePostBand", 0, a, 0.64, V(0.1, 0.08, 0.1), rgb(240, 240, 238)).CanCollide = false
	end
	-- 횡단보도 앞 노란 발자국
	for i = 0, 2 do
		for _, s in { -0.11, 0.11 } do
			flat(
				box(
					"FootMark",
					-5.35 - (i % 2) * 0.05,
					-18.4 - i * 0.55 + s,
					0.262,
					V(0.3, 0.01, 0.12),
					YELLOW
				)
			)
		end
	end

	-- 3) 정문 -------------------------------------------------------------------
	local GRANITE = rgb(196, 196, 192)
	local function gatePost(a0: number, a1: number)
		local a, l = (a0 + a1) / 2, a1 - a0
		box(
			"GateWall",
			FENCE - 0.1,
			a,
			2.6,
			V(1.1, 2.4, l),
			GRANITE,
			Enum.Material.Limestone,
			"RoGranitePanel"
		)
		box(
			"GateWallCap",
			FENCE - 0.1,
			a,
			2.82,
			V(1.36, 0.22, l + 0.26),
			rgb(206, 206, 202),
			Enum.Material.Limestone,
			"RoGranitePanel"
		)
		box(
			"GateWallCap",
			FENCE - 0.1,
			a,
			2.62,
			V(1.24, 0.08, l + 0.14),
			rgb(176, 176, 172),
			Enum.Material.Limestone,
			"RoGranitePanel"
		)
		for i = 1, 4 do
			box(
				"GateJoint",
				FENCE - 0.1,
				a,
				0.2 + i * 0.47,
				V(1.12, 0.022, l + 0.02),
				rgb(126, 126, 122)
			).CastShadow =
				false
		end
	end
	gatePost(GATE_N - 2.8, GATE_N)
	gatePost(GATE_S, GATE_S + 3.2)
	local east = math.pi / 2
	local nf = face(FENCE + 0.45, GATE_N - 1.4, east)
	Dress.sign(nf, -0.1, 1.62, 0.05, 1.5, 0.46, rgb(26, 26, 28), {
		{
			text = "안동강남초등학교\n병설유치원",
			color = rgb(228, 228, 224),
			sy = 0.84,
		},
	})
	local sf = face(FENCE + 0.45, GATE_S + 1.6, east)
	Dress.sign(
		sf,
		0.15,
		1.6,
		0.05,
		1.5,
		0.34,
		rgb(26, 26, 28),
		{ { text = "안동강남초등학교", color = rgb(228, 228, 224), sy = 0.7 } }
	)
	Dress.sign(
		sf,
		-1.15,
		1.75,
		0.04,
		0.36,
		0.42,
		rgb(238, 236, 230),
		{ { text = "배움터\n지킴이", color = rgb(196, 92, 40), sy = 0.7 } }
	)
	Dress.sign(
		sf,
		-1.15,
		1.22,
		0.04,
		0.44,
		0.44,
		rgb(238, 238, 236),
		{ { text = "학교 방문\n안내", color = rgb(40, 40, 44), sy = 0.6 } }
	)
	Dress.sign(
		sf,
		1.3,
		1.95,
		0.04,
		0.3,
		0.26,
		rgb(240, 240, 240),
		{ { text = "78", color = rgb(40, 60, 120) } }
	)
	Dress.sign(
		sf,
		1.3,
		1.62,
		0.04,
		0.36,
		0.3,
		rgb(206, 44, 44),
		{ { text = "금연\n구역", color = Color3.new(1, 1, 1), sy = 0.8 } }
	)
	Dress.sign(
		sf,
		1.3,
		1.2,
		0.04,
		0.36,
		0.44,
		rgb(236, 214, 40),
		{ { text = "불법\n주정차\n금지", color = rgb(40, 40, 40), sy = 0.8 } }
	)
	-- 자바라문: 스테인리스 아치. 남쪽 2.4m 는 열려 있다
	local steel: Dress.Look = { color = rgb(176, 180, 184), material = METAL, reflect = 0.12 }
	local pieces: { BasePart } = {}
	local function piece(size: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Parent = out
		table.insert(pieces, p)
	end
	for _, s in { -1, 1 } do
		piece(V(0.045, 1.3, 0.045), CFrame.new(s * 0.24, 0.65, 0))
	end
	for i = 0, 7 do
		local t = math.pi * (i + 0.5) / 8
		piece(
			V(0.045, 0.11, 0.045),
			CFrame.new(-math.cos(t) * 0.24, 1.3 + math.sin(t) * 0.24, 0) * CFrame.Angles(0, 0, -t)
		)
	end
	piece(V(0.5, 0.04, 0.04), CFrame.new(0, 0.32, 0))
	local arch, archCf = Dress.weld(pieces, "GateArch", steel)
	local n = 0
	for a = GATE_N + 0.18, GATE_S - 2.4, 0.27 do
		local c = arch:Clone()
		local skew = if n % 2 == 0 then 0.5 else -0.5
		c.CFrame = base
			* CFrame.new(V(FENCE - 0.1, 0.2 + (n % 2) * 0.1, a) * SPM)
			* CFrame.Angles(0, east + skew, 0)
			* archCf
		c.Parent = out
		n += 1
	end
	arch:Destroy()

	-- 4) 담: 북쪽은 돌 옹벽 위 말뚝 담, 남쪽은 낮은 턱 위 말뚝 담 ---------------------
	local panel, center = Dress.picketPanel(out)
	local L = Dress.PICKET_PANEL
	local function picket(a: number, y: number)
		local c = panel:Clone()
		c.CFrame = base * CFrame.new(V(FENCE, y, a) * SPM) * CFrame.Angles(0, east, 0) * center
		c.Parent = out
	end
	local a = GATE_N - 2.8 - L / 2
	while a > -80 do
		-- 옹벽 높이: 의원 맞은편이 가장 높다
		local h = if a < -51 then 1.05 else 0.55 + 1.6 * math.clamp((-16 - a) / 20, 0, 1)
		h = math.floor(h / 0.12 + 0.5) * 0.12
		box(
			"StoneWall",
			FENCE,
			a,
			0.2 + h,
			V(0.42, h + 0.1, L),
			rgb(172, 168, 158),
			Enum.Material.Cobblestone
		)
		box("StoneWallCap", FENCE, a, 0.2 + h + 0.09, V(0.5, 0.1, L), rgb(136, 134, 128), CONCRETE)
		-- 옹벽 판 이음새와 빗물 자국
		for i = 0, 2 do
			box(
				"WallSeam",
				FENCE + 0.212,
				a - L / 2 + i * 1.5,
				0.2 + h,
				V(0.012, h, 0.03),
				rgb(112, 108, 100),
				CONCRETE
			).CastShadow =
				false
		end
		for i = 0, 6 do
			local k = (i * 37 + math.floor(-a) * 13) % 10
			local streak = flat(
				box(
					"WallStain",
					FENCE + 0.216,
					a - L / 2 + 0.35 + i * 0.63,
					0.2 + h,
					V(0.01, h * (0.25 + k * 0.06), 0.08 + k * 0.025),
					rgb(84, 80, 74),
					CONCRETE
				)
			)
			streak.Transparency = 0.55
		end
		picket(a, 0.2 + h + 0.05)
		a -= L
	end
	a = GATE_S + 3.2 + L / 2
	while a < SOUTH - 5 do
		box("FenceKerb", FENCE, a, 0.42, V(0.24, 0.4, L), rgb(150, 148, 142), CONCRETE)
		picket(a, 0.38)
		a += L
	end
	panel:Destroy()
	-- 담에 걸린 안내판
	local wall = face(FENCE + 0.25, -20, east)
	Dress.box(
		wall,
		"BoardFrame",
		-2.6,
		1.72,
		0.08,
		3.1,
		1.25,
		0.16,
		{ color = rgb(196, 200, 202), material = METAL }
	)
	Dress.box(wall, "BoardGreen", -2.6, 1.7, 0.17, 2.9, 1.02, 0.02, { color = rgb(26, 62, 50) })
	Dress.sign(
		wall,
		-3.3,
		1.74,
		0.2,
		1.1,
		0.72,
		rgb(232, 236, 220),
		{ { text = "학교 소식", color = rgb(60, 110, 70), y = 0.3, sy = 0.3 } }
	)
	Dress.sign(
		wall,
		-2.15,
		1.74,
		0.2,
		0.7,
		0.8,
		rgb(238, 236, 230),
		{ { text = "급식 안내", color = rgb(80, 80, 84), y = 0.24, sy = 0.2 } }
	)
	Dress.sign(wall, 0.0, 1.95, 0.1, 1.25, 0.5, rgb(40, 104, 72), {
		{
			text = "학교 주변\n교육환경 보호구역",
			color = Color3.new(1, 1, 1),
			sy = 0.7,
		},
	})
	Dress.sign(wall, 1.7, 1.95, 0.1, 1.3, 0.62, rgb(232, 180, 44), {
		{
			text = "지진 옥외대피장소",
			color = rgb(30, 60, 44),
			x = 0.62,
			sx = 0.66,
			sy = 0.36,
		},
	})
	-- 갈색 안내판 세 칸
	local info = face(FENCE + 0.5, GATE_S + 5.6, east)
	for i = -1, 1 do
		Dress.box(
			info,
			"InfoFrame",
			i * 1.5,
			1.4,
			0,
			1.44,
			1.9,
			0.22,
			{ color = rgb(66, 50, 48), material = METAL }
		)
		Dress.sign(info, i * 1.5, 1.45, 0.13, 1.14, 1.4, rgb(150, 168, 156), {
			{
				text = if i == -1
					then "학교 안내도"
					elseif i == 0 then "통학로 안전지도"
					else "학교 폭력 예방",
				color = rgb(40, 60, 52),
				y = 0.16,
				sy = 0.12,
			},
			{ text = "▦", color = rgb(204, 214, 200), y = 0.58, sy = 0.5 },
		})
	end
	Dress.box(
		info,
		"InfoRoof",
		0,
		2.44,
		0.05,
		4.7,
		0.12,
		0.6,
		{ color = rgb(66, 50, 48), material = METAL }
	)
	-- 담에 건 현수막
	local ban = face(FENCE + 0.1, 17.5, east)
	Dress.sign(ban, 0, 0.95, 0.06, 4.4, 0.72, rgb(222, 240, 248), {
		{
			text = '<font color="#2470B8">안동학생</font><font color="#D8405A">상담자원봉사자</font> <font color="#2470B8">모집</font>',
			color = rgb(36, 112, 184),
			sy = 0.56,
			stroke = Color3.new(1, 1, 1),
		},
	})

	-- 5) 담 안쪽: 주황·회색 줄무늬 아치 지붕, 파란 지붕 창고, 파란 천막 ----------------
	local maroon = rgb(88, 40, 36)
	local function vault(b: number, a0: number, a1: number, r: number, rise: number, spring: number)
		local seg = 6
		local count = math.floor((a1 - a0) / 2.1 + 0.5)
		local step = (a1 - a0) / count
		for i = 0, count - 1 do
			for k = 0, seg - 1 do
				local t0, t1 = math.pi * k / seg, math.pi * (k + 1) / seg
				local x0, y0, x1, y1 =
					-math.cos(t0) * r, math.sin(t0) * rise, -math.cos(t1) * r, math.sin(t1) * rise
				local p = box(
					"CanopySheet",
					b + (x0 + x1) / 2,
					a0 + (i + 0.5) * step,
					spring,
					V(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.03, 0.04, step - 0.03),
					if i % 2 == 0 then rgb(226, 122, 62) else rgb(134, 128, 128)
				)
				p.CFrame = base
					* CFrame.new(
						V(b + (x0 + x1) / 2, spring + (y0 + y1) / 2, a0 + (i + 0.5) * step) * SPM
					)
					* CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0))
				p.Transparency = 0.18
				p.CanCollide = false
			end
			if i % 2 == 0 then
				for _, s in { -1, 1 } do
					box(
						"CanopyPost",
						b + s * (r - 0.1),
						a0 + i * step + 0.1,
						spring,
						V(0.12, spring, 0.12),
						maroon,
						METAL
					)
				end
			end
		end
		for _, s in { -1, 1 } do
			box(
				"CanopyBeam",
				b + s * (r - 0.05),
				(a0 + a1) / 2,
				spring + 0.08,
				V(0.1, 0.16, a1 - a0),
				maroon,
				METAL
			)
		end
	end
	vault(-13.0, -51, -36, 1.9, 0.8, 4.3)
	vault(-12.8, -35.4, -19.5, 1.7, 0.7, 3.2)
	vault(-13.6, -18.6, -10.6, 2.5, 1.5, 3.1)
	-- 파란 지붕 창고
	box("Shed", -14.6, 8, 2.9, V(4.6, 2.7, 13), rgb(172, 176, 186), METAL)
	for i = 0, 8 do
		box("ShedJoint", -12.29, 8, 0.45 + i * 0.29, V(0.02, 0.02, 13), rgb(140, 144, 154)).CastShadow =
			false
	end
	local roof = box("ShedRoof", -14.6, 8, 3.12, V(5.3, 0.16, 13.6), rgb(36, 84, 156), METAL)
	roof.CFrame *= CFrame.Angles(0, 0, 0.05)
	for _, z in { 4.4, 11.6 } do
		box("ShedWindow", -12.27, z, 2.3, V(0.05, 0.9, 1.1), rgb(44, 48, 54))
		for i = 0, 5 do
			box(
				"ShedBar",
				-12.22,
				z - 0.45 + i * 0.18,
				2.3,
				V(0.03, 0.9, 0.03),
				rgb(190, 192, 194),
				METAL
			)
		end
	end
	-- 콘크리트 덮개와 파란 골판
	box("RampSlab", -15, 21, 2.15, V(5.6, 0.45, 12), rgb(146, 144, 138), CONCRETE)
	box("RampWall", -15.4, 21, 1.75, V(4.6, 1.6, 11.4), rgb(188, 176, 152), CONCRETE)
	local tarp = box("BlueSheet", -11.6, 21, 1.1, V(2.8, 0.08, 11.6), rgb(48, 116, 206), METAL)
	tarp.CFrame *= CFrame.Angles(0, 0, 0.42)
	for i = 0, 19 do
		local rib = box(
			"BlueRib",
			-11.6,
			15.6 + i * 0.57,
			1.16,
			V(2.8, 0.05, 0.12),
			rgb(66, 134, 220),
			METAL
		)
		rib.CFrame *= CFrame.Angles(0, 0, 0.42)
	end
	-- 태양광 기둥 둘
	for _, z in { GATE_S + 1.2, GATE_S + 2.6 } do
		box("SolarPost", -11.3, z, 5.2, V(0.14, 5, 0.14), rgb(196, 200, 204), METAL)
		local p = box("SolarPanel", -11.3, z, 5.6, V(1.2, 0.06, 1.0), rgb(28, 36, 62), nil)
		p.CFrame *= CFrame.Angles(0.5, 0, 0.35)
	end

	-- 6) 어린이보호구역 난간: 한 칸 2m 를 색마다 한 파트로 ------------------------------
	local RAIL = 2.0
	local steelP: { BasePart } = {}
	local yellowP: { BasePart } = {}
	local greenP: { BasePart } = {}
	local function into(list: { BasePart }, size: Vector3, cf: CFrame)
		pieces = list
		piece(size, cf)
	end
	for _, s in { -1, 1 } do
		into(steelP, V(0.06, 1.0, 0.06), CFrame.new(s * 0.95, 0.5, 0))
	end
	into(steelP, V(1.9, 0.04, 0.04), CFrame.new(0, 0.72, 0))
	into(steelP, V(1.9, 0.04, 0.04), CFrame.new(0, 0.16, 0))
	for i = 0, 7 do
		local x0, x1 = -0.95 + i * 0.2375, -0.95 + (i + 1) * 0.2375
		local y0, y1 =
			0.88 + 0.16 * math.cos(x0 / 0.95 * math.pi / 2) ^ 2,
			0.88 + 0.16 * math.cos(x1 / 0.95 * math.pi / 2) ^ 2
		into(
			steelP,
			V(0.26, 0.05, 0.05),
			CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0)
				* CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0))
		)
	end
	for k = -1, 1 do
		for i = 0, 5 do
			local t = math.pi + math.pi * (i + 0.5) / 6
			into(
				yellowP,
				V(0.09, 0.05, 0.05),
				CFrame.new(k * 0.56 + math.cos(t) * 0.14, 0.7 + math.sin(t) * 0.14, 0.01)
					* CFrame.Angles(0, 0, t + math.pi / 2)
			)
			local g = math.pi * (i + 0.5) / 6
			into(
				greenP,
				V(0.1, 0.035, 0.035),
				CFrame.new(k * 0.56 + math.cos(g) * 0.17, 0.18 + math.sin(g) * 0.22, 0)
					* CFrame.Angles(0, 0, g + math.pi / 2)
			)
		end
		for _, s in { -1, 1 } do
			into(steelP, V(0.03, 0.56, 0.03), CFrame.new(k * 0.56 + s * 0.2, 0.44, 0))
		end
	end
	local parts = {
		{ Dress.weld(steelP, "ZoneRail", steel) },
		{ Dress.weld(yellowP, "ZoneRailYellow", { color = rgb(226, 186, 40) }) },
		{ Dress.weld(greenP, "ZoneRailGreen", { color = rgb(96, 168, 76) }) },
	}
	local function rail(b: number, z: number, i: number)
		-- 글자는 길 쪽(동쪽)을 본다
		local at = base * CFrame.new(V(b, 0.25, z) * SPM) * CFrame.Angles(0, east, 0)
		for k, set in parts do
			local c = (set[1] :: UnionOperation):Clone()
			c.CFrame = at * (set[2] :: CFrame)
			c.CanCollide = k == 1
			c.CastShadow = k == 1
			c.Parent = out
		end
		local rf: Dress.Face = { cf = at, width = RAIL, parent = out }
		Dress.sign(
			rf,
			0,
			0.88,
			0.03,
			0.62,
			0.15,
			rgb(214, 196, 104),
			{ { text = "어린이보호구역", color = rgb(36, 44, 60), sy = 0.8 } }
		)
		local disc = Dress.box(
			rf,
			"RailDisc",
			0,
			0.46,
			0.0,
			0.05,
			0.24,
			0.24,
			{ color = if i % 2 == 0 then rgb(206, 48, 48) else rgb(44, 96, 176) }
		)
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		Dress.sign(rf, 0, 0.46, 0.035, 0.17, 0.17, nil, {
			{
				text = if i % 2 == 0 then "30" else "▲",
				color = Color3.new(1, 1, 1),
				sx = 1,
				sy = 1,
			},
		})
	end
	local i = 0
	for _, r in { { NORTH + 1, -49.6 }, { -44, -22.6 }, { GATE_S + 5.4, 29.6 } } do
		for z = r[1] + RAIL / 2, r[2] - RAIL / 2, RAIL do
			rail(-4.95, z, i)
			i += 1
		end
	end
	for _, set in parts do
		(set[1] :: UnionOperation):Destroy()
	end

	-- 7) 가로수: 둥근 돌 테 구덩이 ---------------------------------------------------
	local rng = Random.new(411)
	local function tree(b: number, z: number)
		local ring =
			box("TreeRing", b, z, 0.3, V(0.1, 1.5, 1.5), rgb(150, 142, 128), Enum.Material.Granite)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = base * CFrame.new(V(b, 0.24, z) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		local soil = flat(
			box("TreeSoil", b, z, 0.3, V(0.1, 1.25, 1.25), rgb(116, 98, 72), Enum.Material.Ground)
		)
		soil.Shape = Enum.PartType.Cylinder
		soil.CFrame = base * CFrame.new(V(b, 0.25, z) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		local at = base * (V(b, 0, z) * SPM) / SPM
		MeshTemplates.place(
			"Tree_Ginkgo__2",
			out,
			{
				positionM = V(at.X, 0.25, at.Z),
				targetHeightM = rng:NextNumber(5.8, 6.8),
				yawRad = rng:NextNumber(0, 6.28),
				role = "StreetTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
		local trunk = box("TrunkCollider", b, z, 2.2, V(0.3, 2, 0.3), rgb(110, 100, 90))
		trunk.Transparency = 1
		trunk.CastShadow = false
	end
	for _, z in { -62.3, -54.2, -38, -31, -23.4, 9.1, 16.6, 24 } do
		tree(-5.75, z)
	end
	for _, z in { -54.5, -15.2, -7.9, 8.4, 16.9, 25.3 } do
		tree(5.7, z)
	end

	-- 8) 표지판과 81번지 앞에 세운 차 ---------------------------------------------------
	local function pole(b: number, z: number, h: number)
		local p = box("SignPole", b, z, h, V(0.07, h - 0.2, 0.07), rgb(150, 154, 158), METAL)
		p.CastShadow = true
	end
	pole(-5.2, -21.9, 3.2)
	for _, yaw in { 0, math.pi } do
		local s = face(-5.2, -21.9, yaw)
		Dress.sign(s, 0, 2.75, 0.05, 0.75, 0.75, rgb(30, 78, 170), {
			{ text = "▲", color = Color3.new(1, 1, 1), y = 0.42, sy = 0.7 },
			{ text = "횡단보도", color = Color3.new(1, 1, 1), y = 0.86, sy = 0.2 },
		})
	end
	pole(-5.2, 5.6, 3.4)
	local warn = face(-5.2, 5.6, math.pi)
	Dress.sign(warn, 0, 2.95, 0.05, 0.9, 0.8, nil, {
		{
			text = "▲",
			color = rgb(232, 176, 40),
			sx = 1,
			sy = 1,
			stroke = rgb(206, 60, 40),
			thick = 0.05,
		},
		{ text = "✚", color = rgb(30, 30, 30), y = 0.62, sy = 0.4 },
	})
	local cp = base * (V(8.9, 0.25, 6.6) * SPM)
	Vehicles.parkedVehicle(
		"suv",
		412,
		CFrame.lookAt(cp, cp + base:VectorToWorldSpace(V(0, 0, 1))),
		out,
		3
	)
	return #out:GetChildren()
end
