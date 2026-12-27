--!strict
-- 남광빌딩(강남5길·충효로 모서리): 5층 금속 패널 상가. 1층 안동농협 365코너와 하나로마트.
-- 근거(거리뷰 2026): TNDqt8Bw8OVnBM8mbW7Wbw·nSPqmUaUfwnM1_33yJ5nSQ·r3gzLkJByhxhQmRPC6t74A·j9kBvHn5GiRiqtA0ohcvqQ(남),
--   f0UmJG3X99fGHkERfoXJWw·0Ix0RoC6OLlFkkW65XQKlA(서), Uuh1yp2RZozaOGfeANAaVg·-nqGtBu1Y9MiKQMUa0KTqg(동),
--   I1w6x8Fl_ZdX35tPYvtpLg(북 현관), DfYC4G_06kxZOqwvT7uBPw(높이·모서리).
-- 짜임: 어두운 유리 덩어리 위에 패널 띠와 기둥을 0.22m 내밀어 창이 안으로 들어가 보인다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local V = Vector3.new
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local METAL = Enum.Material.Metal

local CENTER, ROT = V(395.4, 0, -135.7), math.rad(6.8)
local W, D, CUT = 78.1, 29.2, 6.5 -- 폭, 깊이, 모서리 깎임
local TOP = 21.6
local OUT = 0.22

local PANEL: Dress.Look = { color = rgb(186, 192, 208), material = Enum.Material.SmoothPlastic }
local PIER: Dress.Look = { color = rgb(202, 207, 220), material = Enum.Material.SmoothPlastic }
local GLASS: Dress.Look =
	{ color = rgb(48, 78, 80), material = Enum.Material.Glass, reflect = 0.16 }
local JOINT: Dress.Look = { color = rgb(124, 130, 146) }
local SASH: Dress.Look = { color = rgb(44, 50, 54), material = METAL }
local STONE: Dress.Look = { color = rgb(188, 170, 160), family = "granite_panel" }
local YELLOW: Dress.Look = { color = rgb(206, 166, 66) }
local DARK: Dress.Look = { color = rgb(40, 42, 48), material = METAL }
local STEEL: Dress.Look = { color = rgb(170, 174, 178), material = METAL }
local WHITE, INK, GOLD = rgb(246, 246, 244), rgb(30, 32, 38), rgb(196, 160, 70)
local NH_BLUE, NH_GREEN, MART = rgb(20, 96, 170), rgb(0, 140, 128), rgb(120, 180, 60)

local ROWS = { { 6.6, 8.7 }, { 10.3, 12.4 }, { 14.1, 16.2 }, { 17.9, 20.0 } }
local BANDS = { { 5.5, 6.6 }, { 8.7, 10.3 }, { 12.4, 14.1 }, { 16.2, 17.9 }, { 20.0, TOP } }

local function build(district: Instance): number
	local model = district:FindFirstChild("남광빌딩")
	if not model then
		return 0
	end
	model:ClearAllChildren()
	local folder = Instance.new("Folder")
	folder.Name = "Landmark"
	folder.Parent = model

	local base = CFrame.new(CENTER * SPM) * CFrame.Angles(0, ROT, 0)
	-- 건물 좌표(x 동, z 남)의 한 점에서 바깥 방향 n 을 보는 면
	local function face(x: number, z: number, n: Vector3, width: number): Dress.Face
		local cf = CFrame.fromMatrix(V(x, 0, z) * SPM, UP:Cross(n), UP, n)
		return { cf = base * cf, width = width, parent = folder }
	end
	local h, d = W / 2, D / 2
	local q = CUT / 2
	local k = math.sqrt(0.5)
	local flat = W - CUT * 2
	local slant = CUT * math.sqrt(2)
	local S = face(0, d, V(0, 0, 1), flat)
	local SW = face(-h + q, d - q, V(-k, 0, k), slant)
	local SE = face(h - q, d - q, V(k, 0, k), slant)
	local Wt = face(-h, -q, V(-1, 0, 0), D - CUT)
	local E = face(h, -q, V(1, 0, 0), D - CUT)
	local N = face(0, -d, V(0, 0, -1), W)

	-- 덩어리(유리 바탕). 좌표는 남쪽 면 기준: u 동쪽, 깊이는 북쪽으로.
	local mart = { u0 = -15, u1 = 5, depth = 13, top = 5.0 } -- 하나로마트 실내
	local hall = { u0 = -13.6, u1 = -5.8, depth = 7, top = 6.8 } -- 북쪽 현관
	local function mass(u0: number, u1: number, v0: number, v1: number, d0: number, d1: number)
		if u1 - u0 > 0.05 and d1 - d0 > 0.05 then
			local p = Dress.mass(S, "Core", u0, u1, v0, v1, d0, d1, GLASS)
			p.CanCollide = true
		end
	end
	local f = flat / 2
	mass(-f, f, hall.top, TOP, 0, D)
	mass(-h, -f, 0, TOP, CUT, D)
	mass(f, h, 0, TOP, CUT, D)
	mass(-f, mart.u0, 0, hall.top, 0, D)
	mass(mart.u1, f, 0, hall.top, 0, D)
	mass(mart.u0, mart.u1, mart.top, hall.top, 0, mart.depth)
	mass(mart.u0, mart.u1, 0, hall.top, mart.depth, D - hall.depth)
	mass(mart.u0, hall.u0, 0, hall.top, D - hall.depth, D)
	mass(hall.u1, mart.u1, 0, hall.top, D - hall.depth, D)
	for _, side in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name = "Core"
		w.Anchored = true
		w.Size = V(TOP, CUT, CUT) * SPM
		local toOut, toSouth = V(side, 0, 0), V(0, 0, 1)
		local mid = V(side * (f + q), TOP / 2, d - q)
		w.CFrame = base * CFrame.fromMatrix(mid * SPM, toOut:Cross(-toSouth), toOut, -toSouth)
		w.Color, w.Material, w.Reflectance = GLASS.color, Enum.Material.Glass, 0.16
		w.Parent = folder
	end

	-- 면 하나의 외피: 패널 띠·기둥 + 칸마다 복제하는 창틀과 줄눈
	local function skin(fc: Dress.Face, bays: number, skipBase: boolean?)
		local w = fc.width
		local bay = w / bays
		for _, b in BANDS do
			Dress.box(fc, "Panel", 0, (b[1] + b[2]) / 2, OUT / 2, w, b[2] - b[1], OUT, PANEL)
			Dress.box(fc, "PanelJoint", 0, (b[1] + b[2]) / 2, OUT, w, 0.025, 0.012, JOINT)
		end
		for i = 0, bays do
			local u = math.clamp(-w / 2 + i * bay, -w / 2 + 0.3, w / 2 - 0.3)
			Dress.box(
				fc,
				"Pier",
				u,
				(5.5 + TOP) / 2,
				(OUT + 0.1) / 2,
				if i == 0 or i == bays then 0.6 else 0.85,
				TOP - 5.5,
				OUT + 0.1,
				PIER
			)
		end
		local open = bay - 0.8
		local frames: { BasePart }, lines: { BasePart } = {}, {}
		local mid = -w / 2 + bay / 2
		for _, r in ROWS do
			local vm, rh = (r[1] + r[2]) / 2, r[2] - r[1]
			for _, v in { r[1] + 0.04, r[2] - 0.04 } do
				table.insert(frames, Dress.box(fc, "Sash", mid, v, 0.05, open, 0.08, 0.1, SASH))
			end
			local n = math.max(2, math.floor(open / 1.5 + 0.5))
			for i = 0, n do
				local u = mid - open / 2 + open * i / n
				table.insert(frames, Dress.box(fc, "Sash", u, vm, 0.05, 0.06, rh, 0.1, SASH))
			end
			-- 여닫이창은 칸 하나 걸러 아래쪽에
			for i = 1, n, 2 do
				local u = mid - open / 2 + open * (i - 0.5) / n
				local v = r[1] + rh * 0.38
				table.insert(frames, Dress.box(fc, "Sash", u, v, 0.05, open / n, 0.06, 0.1, SASH))
			end
		end
		for _, b in BANDS do
			for i = 1, 3 do
				local u = mid - bay / 2 + bay * i / 4
				table.insert(
					lines,
					Dress.box(
						fc,
						"PanelJoint",
						u,
						(b[1] + b[2]) / 2,
						OUT,
						0.022,
						b[2] - b[1],
						0.012,
						JOINT
					)
				)
			end
		end
		for name, set in { WindowFrames = { frames, SASH }, PanelJoints = { lines, JOINT } } :: any do
			local one = Dress.weld(set[1], name, set[2])
			one.Parent = folder
			one.CanCollide = false
			for i = 1, bays - 1 do
				local c = one:Clone()
				c.CFrame = one.CFrame + fc.cf.RightVector * (bay * i * SPM)
				c.Parent = folder
			end
		end
		if not skipBase then
			-- 화강석 기단 + 1층 패널 + 높은 가로창
			Dress.box(fc, "Plinth", 0, 0.6, 0.14, w, 1.2, 0.28, STONE)
			Dress.box(fc, "PlinthCap", 0, 1.24, 0.17, w, 0.12, 0.34, STONE)
			Dress.box(fc, "Panel", 0, 2.75, OUT / 2, w, 2.9, OUT, PANEL)
			for _, v in { 2.1, 3.0 } do
				Dress.box(fc, "PanelJoint", 0, v, OUT, w, 0.025, 0.012, JOINT)
			end
			for i = 1, math.floor(w / 1.8) do
				Dress.box(fc, "PanelJoint", -w / 2 + i * 1.8, 2.75, OUT, 0.022, 2.9, 0.012, JOINT)
			end
			for i = 0, math.floor(w / 1.8) do
				Dress.box(fc, "Sash", -w / 2 + i * 1.8, 4.85, 0.05, 0.07, 1.3, 0.1, SASH)
			end
			Dress.box(fc, "Sash", 0, 4.22, 0.06, w, 0.06, 0.12, SASH)
		end
	end
	-- 남쪽은 1층이 자리마다 달라 기단을 조각으로 짓는다
	skin(S, 9, true)
	skin(SW, 1, true)
	skin(SE, 1)
	skin(Wt, 3, true)
	skin(E, 3, true)
	skin(N, 10, true)

	-- 옥상: 뚫린 틀 위의 얇은 처마
	local roof: Dress.Look = { color = rgb(120, 122, 124), material = Enum.Material.Concrete }
	Dress.mass(S, "RoofDeck", -h + 0.3, h - 0.3, TOP, TOP + 0.05, CUT, D - 0.3, roof)
	for _, fc in { S, SW, SE, Wt, E, N } do
		local w = fc.width
		Dress.box(fc, "RoofBeam", 0, TOP + 0.35, -0.15, w, 0.7, 0.3, PANEL, true)
		Dress.box(fc, "RoofEave", 0, 24.0, -0.35, w + 0.5, 0.22, 1.7, PIER)
		Dress.box(fc, "RoofEaveEdge", 0, 24.0, 0.52, w + 0.6, 0.28, 0.06, DARK)
		local n = math.max(2, math.floor(w / 3.6))
		for i = 0, n do
			local u = -w / 2 + 0.25 + (w - 0.5) * i / n
			Dress.box(fc, "RoofPost", u, 22.8, -0.15, 0.32, 2.2, 0.32, PIER)
		end
	end
	-- 옥탑과 물탱크
	Dress.mass(S, "StairHead", -20, -10, TOP, 25.4, 11, 18, PANEL)
	Dress.mass(S, "StairHead", 14, 20, TOP, 24.6, 12, 18, PANEL)
	for _, u in { 4, 7.4 } do
		Dress.mass(S, "WaterTank", u - 1.4, u + 1.4, TOP + 0.3, TOP + 2.6, 13, 16, {
			color = rgb(214, 220, 222),
			material = METAL,
		})
	end
	for i = 0, 5 do
		Dress.mass(S, "RoofUnit", 22 + i * 1.7, 23.2 + i * 1.7, TOP, TOP + 1.5, 13, 14, {
			color = rgb(226, 226, 222),
			material = METAL,
		})
	end

	-- 실외기: 흰 상자 + 어두운 팬
	local function acUnit(fc: Dress.Face, u: number, v: number, two: boolean?)
		for i = 0, if two then 1 else 0 do
			local y = v + i * 0.66
			Dress.box(fc, "ACUnit", u, y, 0.52, 0.9, 0.62, 0.34, { color = rgb(230, 230, 226) })
			local fan = Dress.box(fc, "ACFan", u - 0.12, y, 0.7, 0.02, 0.48, 0.48, DARK)
			fan.Shape = Enum.PartType.Cylinder
			fan.CFrame *= CFrame.Angles(0, math.rad(90), 0)
			Dress.box(fc, "ACBracket", u, y - 0.34, 0.48, 0.84, 0.04, 0.4, STEEL)
		end
		Dress.box(fc, "ACPipe", u + 0.55, v + 1.0, OUT + 0.05, 0.06, 1.9, 0.06, PIER)
	end

	-- 남쪽 1층: 서쪽부터 게시대, 고기 광고, 하나로마트, 병원 아래 벽, 동쪽 뒷문
	local function low(u0: number, u1: number, upperGlass: boolean)
		local u, w = (u0 + u1) / 2, u1 - u0
		Dress.box(S, "Plinth", u, 0.5, 0.14, w, 1.0, 0.28, STONE)
		Dress.box(S, "PlinthCap", u, 1.04, 0.17, w, 0.12, 0.34, STONE)
		local wallTop = if upperGlass then 4.2 else 5.5
		Dress.box(S, "Panel", u, (1.1 + wallTop) / 2, OUT / 2, w, wallTop - 1.1, OUT, PANEL)
		for v = 1.9, wallTop - 0.2, 0.8 do
			Dress.box(S, "PanelJoint", u, v, OUT, w, 0.025, 0.012, JOINT)
		end
		local n = math.max(1, math.floor(w / 1.8 + 0.5))
		for i = 0, n do
			local x = u0 + w * i / n
			Dress.box(
				S,
				"PanelJoint",
				x,
				(1.1 + wallTop) / 2,
				OUT,
				0.022,
				wallTop - 1.1,
				0.012,
				JOINT
			)
			if upperGlass then
				Dress.box(S, "Sash", x, 4.85, 0.05, 0.07, 1.3, 0.1, SASH)
			end
		end
		if upperGlass then
			Dress.box(S, "Sash", u, 4.24, 0.06, w, 0.07, 0.12, SASH)
		end
	end
	local e0, e1 = -9.8, -2.2 -- 마트 출입구
	low(-f, -19.4, false)
	low(-19.4, e0 - 0.5, true)
	low(e1 + 0.5, f, true)
	-- 창고 앞 초록 천막과 노점 바구니(가게 앞 상자)
	Dress.box(S, "GreenStall", -13.6, 1.3, 0.72, 5.6, 2.3, 1.2, {
		color = rgb(24, 92, 78),
		material = Enum.Material.Fabric,
	}, true)
	Dress.box(S, "GreenStallRoof", -13.6, 2.55, 0.85, 5.8, 0.08, 1.6, DARK)
	local goods = {
		rgb(232, 232, 228),
		rgb(86, 142, 70),
		rgb(206, 60, 52),
		rgb(232, 170, 60),
		rgb(238, 236, 230),
		rgb(116, 76, 140),
	}
	for i, c in goods do
		local u = -15.8 + i * 0.75
		Dress.box(S, "StallCrate", u, 0.47, 1.9, 0.58, 0.28, 0.42, { color = rgb(236, 238, 236) })
		Dress.box(S, "StallGoods", u, 0.64, 1.9, 0.48, 0.12, 0.34, {
			color = c,
			material = Enum.Material.Grass,
		})
	end
	-- 게시대: 철제 틀 + 현수막 넷
	for _, u in { -25.6, -19.8 } do
		Dress.box(S, "BoardPost", u, 2.7, 0.75, 0.1, 5.4, 0.1, STEEL, true)
	end
	for _, v in { 1.2, 5.35 } do
		Dress.box(S, "BoardRail", -22.7, v, 0.75, 5.9, 0.07, 0.07, STEEL)
	end
	Dress.sign(S, -22.7, 4.85, 0.8, 5.6, 0.85, rgb(238, 178, 112), {
		{
			text = "PT / 다이어트 / 근력증가 / 바디프로필",
			color = rgb(92, 56, 34),
			sy = 0.5,
		},
	})
	Dress.sign(S, -22.7, 3.85, 0.8, 5.6, 0.85, rgb(34, 32, 60), {
		{ text = "SIZAK", color = GOLD, x = 0.17, sx = 0.28, sy = 0.6 },
		{ text = "시작스터디카페 정하점", color = WHITE, x = 0.65, sx = 0.64, sy = 0.55 },
	})
	Dress.sign(S, -22.7, 2.88, 0.8, 5.6, 0.85, rgb(238, 244, 250), {
		{ text = "안동농협 특판적금대출 안내", color = NH_BLUE, sy = 0.55 },
	})
	Dress.sign(S, -22.7, 1.92, 0.8, 5.6, 0.85, rgb(250, 226, 120), {
		{ text = "안동농협 하나로마트", color = rgb(150, 40, 60), sy = 0.55 },
	})
	-- 3·4층 비상 사다리와 발코니
	for _, v in { 6.35, 10.05 } do
		Dress.box(S, "EscapeDeck", -21.4, v, 0.75, 2.8, 0.08, 1.0, STEEL)
		for _, y in { 0.35, 0.7, 1.05 } do
			Dress.box(S, "EscapeRail", -21.4, v + y, 1.22, 2.8, 0.04, 0.04, STEEL)
		end
		for i = 0, 7 do
			Dress.box(S, "EscapeRail", -22.8 + i * 0.4, v + 0.52, 1.22, 0.03, 1.05, 0.03, STEEL)
		end
	end
	for _, u in { -21.9, -21.4 } do
		Dress.box(S, "EscapeLadder", u, 8.2, 0.6, 0.05, 3.7, 0.05, STEEL)
	end
	for v = 6.6, 9.9, 0.35 do
		Dress.box(S, "EscapeLadder", -21.65, v, 0.6, 0.5, 0.035, 0.035, STEEL)
	end

	-- 하나로마트 정면
	Dress.sign(S, -6.2, 5.2, 0.35, 9.6, 1.35, MART, {
		{ text = "하나로마트", color = WHITE, x = 0.6, sx = 0.44, sy = 0.78 },
		{ text = "안동농협", color = WHITE, x = 0.9, sx = 0.13, sy = 0.3 },
	})
	Dress.sign(S, -9.9, 5.2, 0.42, 2.2, 1.35, NH_BLUE, {
		{ text = "NH", color = WHITE, x = 0.3, sx = 0.5, sy = 0.56 },
		{ text = "NongHyup", color = WHITE, x = 0.76, sx = 0.42, sy = 0.24 },
	})
	local stoneDark: Dress.Look = { color = rgb(74, 70, 70), family = "granite_panel" }
	for _, u in { e0 - 0.25, e1 + 0.25 } do
		Dress.box(S, "MartPier", u, 2.25, 0.2, 0.5, 4.5, 0.4, stoneDark, true)
	end
	Dress.box(S, "MartLintel", (e0 + e1) / 2, 4.2, 0.18, e1 - e0, 0.6, 0.36, stoneDark, true)
	local doorU = (e0 + e1) / 2
	local clear: Dress.Look = { color = rgb(150, 180, 178) }
	for _, s in { -1, 1 } do
		-- 가운데 2.4m 는 열린 자동문
		local g0, g1 = 1.2, (e1 - e0) / 2
		Dress.pane(S, doorU + s * (g0 + g1) / 2, 1.95, g1 - g0, 3.8, clear.color, 0.55)
		for i = 0, 2 do
			local u = doorU + s * (g0 + (g1 - g0) * i / 2)
			Dress.box(S, "MartMullion", u, 1.95, 0.08, 0.07, 3.8, 0.1, STEEL)
		end
		Dress.box(S, "MartMullion", doorU + s * (g0 + g1) / 2, 1.3, 0.09, g1 - g0, 0.12, 0.1, {
			color = rgb(70, 160, 70),
		})
		Dress.box(S, "MartPoster", doorU + s * 1.7, 1.3, 0.2, 0.7, 1.8, 0.04, {
			color = if s < 0 then rgb(98, 70, 140) else rgb(38, 66, 120),
		})
	end
	Dress.box(S, "MartTransom", doorU, 2.75, 0.08, e1 - e0, 0.08, 0.1, STEEL)
	Dress.sign(S, e0 - 0.25, 2.5, 0.42, 0.42, 2.3, rgb(196, 34, 40), {
		{ text = "하\n나\n로\n약\n국", color = WHITE, sy = 0.92 },
	})

	-- 마트 실내
	local tile: Dress.Look = { color = rgb(222, 220, 212), family = nil }
	Dress.mass(S, "ShopFloor", mart.u0, mart.u1, 0, 0.32, 0, mart.depth, tile).CanCollide = true
	Dress.mass(S, "ShopCeiling", mart.u0, mart.u1, 4.9, 4.98, 0, mart.depth, { color = WHITE })
	local wall: Dress.Look = { color = rgb(236, 236, 230) }
	Dress.mass(S, "ShopWall", mart.u0, mart.u0 + 0.1, 0.3, 4.9, 0.1, mart.depth, wall)
	Dress.mass(S, "ShopWall", mart.u1 - 0.1, mart.u1, 0.3, 4.9, 0.1, mart.depth, wall)
	Dress.mass(S, "ShopLiningBack", mart.u0, mart.u1, 0.3, 4.9, mart.depth - 0.1, mart.depth, wall)
	Dress.mass(S, "ShopWall", mart.u0, e0, 0.3, 4.9, 0.05, 0.15, wall)
	Dress.mass(S, "ShopWall", e1, mart.u1, 0.3, 4.9, 0.05, 0.15, wall)
	for row = 0, 2 do
		local lamp = Dress.mass(
			S,
			"ShopLamp",
			mart.u0 + 1.5,
			mart.u1 - 1.5,
			4.8,
			4.88,
			3 + row * 4,
			3.18 + row * 4,
			{ color = rgb(255, 252, 240), material = Enum.Material.Neon }
		)
		if row < 2 then
			local glow = Instance.new("PointLight")
			glow.Range, glow.Brightness = 34, 0.7
			glow.Color = rgb(255, 246, 226)
			glow.Parent = lamp
		end
	end
	-- 진열과 계산대는 다른 가게처럼 ShopFit 이 놓는다
	model:SetAttribute("interior", "mart")
	model:SetAttribute("openingWorldCF", S.cf * CFrame.new(doorU * SPM, 0, 0))

	-- 남쪽 2·3층 간판과 광고판
	Dress.sign(S, -14.4, 5.95, 0.36, 5.4, 2.0, rgb(232, 170, 158), {
		{
			text = "100% 소, 우리한우만\n취급합니다",
			color = rgb(70, 34, 30),
			x = 0.3,
			sx = 0.52,
			sy = 0.36,
		},
	})
	Dress.box(S, "MeatPhoto", -12.9, 5.95, 0.43, 1.7, 1.5, 0.02, { color = rgb(48, 32, 32) })
	for i = 0, 5 do
		Dress.box(
			S,
			"MeatPhoto",
			-13.45 + (i % 3) * 0.55,
			5.62 + math.floor(i / 3) * 0.66,
			0.45,
			0.44,
			0.54,
			0.02,
			{ color = rgb(196, 64, 72) }
		)
	end
	Dress.sign(S, -7.4, 9.75, 0.45, 8.8, 1.75, INK, {
		{ text = "에뜨 앤 파티", color = WHITE, x = 0.4, sx = 0.66, sy = 0.72, thick = 0.03 },
		{
			text = "스튜디오/한복대여\n백일·돌잔치",
			color = rgb(236, 214, 120),
			x = 0.87,
			sx = 0.22,
			sy = 0.5,
		},
	})
	Dress.sign(S, -9.9, 7.65, 0.38, 3.6, 2.1, INK, {
		{ text = "평일 점심", color = WHITE, y = 0.24, sy = 0.32 },
		{ text = "한식 뷔페", color = rgb(236, 226, 90), y = 0.56, sy = 0.32 },
		{ text = "-2층 에뜨앤파티-", color = WHITE, y = 0.86, sy = 0.16 },
	})
	Dress.sign(S, -5.5, 7.65, 0.38, 5.0, 2.1, INK, {
		{
			text = "선수단·동창회·단체모임",
			color = WHITE,
			y = 0.3,
			sx = 0.94,
			sy = 0.3,
		},
		{
			text = "칠순·팔순 행사전문 예약",
			color = WHITE,
			y = 0.68,
			sx = 0.94,
			sy = 0.3,
		},
	})
	Dress.sign(S, 5.2, 10.5, 0.45, 14.0, 2.1, rgb(36, 40, 108), {
		{
			text = "우리",
			color = rgb(240, 214, 130),
			x = 0.37,
			sx = 0.18,
			sy = 0.62,
			thick = 0.03,
		},
		{ text = "통증의학과", color = WHITE, x = 0.53, sx = 0.12, sy = 0.32 },
		{
			text = "의원",
			color = rgb(240, 214, 130),
			x = 0.68,
			sx = 0.17,
			sy = 0.62,
			thick = 0.03,
		},
		{ text = "WOORI PAIN CLINIC", color = WHITE, x = 0.14, y = 0.84, sx = 0.2, sy = 0.16 },
	})
	local care = {
		"통증의학과",
		"내 과",
		"통증치료실",
		"재활치료과",
		"피부·비뇨기과",
		"물리치료실",
		"정형외과",
		"소 아 과",
		"X-ray 촬영",
	}
	for i, t in care do
		local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
		Dress.sign(S, 0.2 + c * 2.0, 8.95 - r * 0.72, 0.3, 1.88, 0.66, WHITE, {
			{ text = t, color = INK, sx = 0.86, sy = 0.5 },
		})
	end
	Dress.sign(S, 1.9, 6.1, 0.36, 5.2, 1.6, rgb(240, 228, 196), {
		{
			text = "우리가족 먹거리!!",
			color = rgb(110, 76, 44),
			x = 0.36,
			y = 0.26,
			sx = 0.56,
			sy = 0.24,
		},
		{
			text = "365일 안전하고 싱싱한",
			color = rgb(70, 60, 44),
			x = 0.36,
			y = 0.54,
			sx = 0.6,
			sy = 0.22,
		},
	})
	for i = 0, 6 do
		local ball = Dress.box(
			S,
			"FruitPhoto",
			3.0 + (i % 4) * 0.42,
			5.7 + math.floor(i / 4) * 0.5,
			0.42,
			0.02,
			0.5,
			0.5,
			{ color = goods[i % 5 + 2] or goods[2] }
		)
		ball.Shape = Enum.PartType.Cylinder
		ball.CFrame *= CFrame.Angles(0, math.rad(90), 0)
	end
	for i = 0, 5 do
		Dress.sign(S, 1.2 + i * 1.7, 12.95, 0.3, 1.5, 0.9, rgb(30, 116, 66), {
			{ text = "Park", color = WHITE, sy = 0.6 },
		})
	end
	-- 동쪽 노란 틀(2~3층, 두 칸)
	local y0, y1 = 12.1, 29.0
	for _, v in { { 6.75, 7.35 }, { 9.3, 10.9 }, { 12.9, 13.9 } } do
		Dress.box(
			S,
			"YellowBand",
			(y0 + y1) / 2,
			(v[1] + v[2]) / 2,
			0.24,
			y1 - y0,
			v[2] - v[1],
			0.48,
			YELLOW
		)
	end
	for i = 0, 2 do
		local u = y0 + 0.4 + (y1 - y0 - 0.8) * i / 2
		Dress.box(S, "YellowPier", u, 10.3, 0.25, 0.85, 7.2, 0.5, YELLOW)
	end
	for i = 1, 10 do
		Dress.box(S, "PanelJoint", y0 + i * 1.55, 10.1, 0.485, 0.02, 1.6, 0.012, {
			color = rgb(150, 116, 40),
		})
	end
	-- 온천 간판(옥상까지 올라간 갈색 금속 살)
	for i = 0, 29 do
		Dress.box(
			S,
			"SpaLouver",
			-18.4,
			13.2 + i * 0.4,
			0.75 + 0.35 * math.sin(math.pi * i / 29),
			6.0,
			0.26,
			0.1,
			{ color = rgb(118, 74, 58), material = METAL }
		)
	end
	for _, u in { -21.2, -15.6 } do
		Dress.box(S, "SpaPost", u, 19.1, 0.55, 0.14, 12.2, 0.14, DARK)
	end
	Dress.sign(S, -18.4, 23.4, 1.02, 4.4, 1.6, nil, {
		{ text = "온 천", color = WHITE, sy = 0.86, thick = 0.03 },
	})
	local sun = Dress.box(S, "SpaSun", -18.4, 21.4, 1.12, 0.06, 1.7, 1.7, {
		color = rgb(236, 140, 50),
		material = Enum.Material.Neon,
	})
	sun.Shape = Enum.PartType.Cylinder
	sun.CFrame *= CFrame.Angles(0, math.rad(90), 0)
	-- 동쪽 뒷문, 돌계단, 실외기
	Dress.box(S, "BackDoor", 30.0, 3.4, 0.26, 1.2, 2.2, 0.06, { color = rgb(214, 214, 200) })
	for i = 0, 6 do
		Dress.box(
			S,
			"BackStep",
			28.9 - i * 0.32,
			1.1 - i * 0.16,
			0.95,
			0.34,
			2.2 - i * 0.32,
			1.3,
			STONE,
			true
		)
	end
	Dress.box(S, "BackLanding", 30.0, 1.1, 0.95, 1.9, 2.2, 1.3, STONE, true)
	acUnit(S, 31.7, 2.9)
	acUnit(S, 9.3, 3.0, true)
	for i = 0, 3 do
		Dress.box(S, "Styrofoam", 24.4 + i * 0.7, 0.55, 0.9, 0.62, 0.44, 0.5, {
			color = if i % 2 == 0 then rgb(244, 244, 242) else rgb(224, 214, 90),
		})
	end

	-- 서남 모서리: 농협 365코너
	local glassDark = rgb(40, 66, 70)
	Dress.box(SW, "BankGlass", 0, 2.0, 0.05, slant - 0.6, 3.6, 0.06, {
		color = glassDark,
		material = Enum.Material.Glass,
		reflect = 0.18,
	})
	Dress.box(SW, "Plinth", 0, 0.16, 0.16, slant, 0.32, 0.32, STONE)
	for i = 0, 8 do
		local u = -slant / 2 + 0.3 + (slant - 0.6) * i / 8
		Dress.box(SW, "Sash", u, 2.0, 0.12, 0.07, 3.6, 0.1, DARK)
	end
	Dress.box(SW, "Sash", 0, 2.75, 0.12, slant - 0.6, 0.08, 0.1, DARK)
	Dress.box(SW, "BankStripe", 0, 1.25, 0.14, slant - 0.8, 0.14, 0.02, { color = NH_GREEN })
	for i = 1, 3 do
		Dress.box(SW, "DoorHandle", -2.4 + i * 1.2, 1.25, 0.24, 0.05, 1.0, 0.05, STEEL)
	end
	Dress.box(SW, "Panel", 0, 4.6, 0.11, slant, 1.8, 0.22, PANEL)
	Dress.sign(SW, -2.35, 4.65, 0.6, slant / 2 + 0.3, 1.5, NH_BLUE, {
		{ text = "NH", color = WHITE, x = 0.27, sx = 0.32, sy = 0.62, thick = 0.03 },
		{ text = "NongHyup", color = WHITE, x = 0.7, sx = 0.42, sy = 0.28 },
	})
	Dress.sign(SW, 2.55, 4.65, 0.6, slant / 2, 1.5, NH_GREEN, {
		{ text = "안동농협", color = WHITE, x = 0.38, sx = 0.62, sy = 0.5, thick = 0.025 },
		{ text = "365", color = WHITE, x = 0.86, sx = 0.24, sy = 0.46 },
	})
	Dress.box(SW, "SignCanopy", 0, 3.85, 0.45, slant + 0.2, 0.08, 0.9, DARK)
	Dress.awning(SW, 1.4, 6.55, 4.2, 0.9, 0.7, rgb(36, 36, 40))
	local red: Dress.Look = { color = rgb(120, 26, 30), material = METAL }
	Dress.box(SW, "NolbuBar", 0, 9.45, 0.36, slant - 0.4, 0.34, 0.16, red)
	Dress.sign(SW, 0, 9.65, 0.52, slant - 0.8, 0.85, nil, {
		{
			text = "놀부보쌈  놀부부대찌개",
			color = rgb(244, 236, 214),
			sy = 0.8,
			thick = 0.03,
			stroke = rgb(80, 30, 20),
		},
	})
	Dress.sign(SW, 0, 13.25, 0.42, slant - 0.6, 1.1, nil, {
		{
			text = "SIZAK 스터디카페",
			color = rgb(244, 206, 90),
			sy = 0.84,
			thick = 0.03,
			stroke = INK,
		},
	})
	Dress.blade(S, -f + 0.2, 8.2, 0.9, 4.0, NH_GREEN, {
		{ text = "NH", color = WHITE, y = 0.1, sy = 0.12 },
		{ text = "안\n동\n농\n협", color = WHITE, y = 0.5, sy = 0.58 },
		{ text = "365", color = WHITE, y = 0.9, sy = 0.12 },
	})
	Dress.blade(S, -f + 0.2, 12.3, 0.8, 3.4, INK, {
		{ text = "시\n작\n스\n터\n디\n카\n페", color = WHITE, sy = 0.92 },
	})

	-- 서쪽 면: 1층 초록 창 + 놀부 간판 + 실외기 무리
	local wl = Wt.width
	Dress.box(Wt, "Plinth", 0, 0.4, 0.12, wl, 0.8, 0.24, STONE)
	Dress.box(Wt, "Panel", 0, 1.25, OUT / 2, wl, 0.9, OUT, PANEL)
	Dress.box(Wt, "Panel", 0, 4.6, OUT / 2, wl, 1.8, OUT, PANEL)
	Dress.box(Wt, "BankBlind", 0, 2.95, 0.02, wl, 1.3, 0.03, { color = rgb(74, 156, 142) })
	for i = 0, 3 do
		Dress.box(Wt, "Panel", -wl / 2 + 0.4 + (wl - 0.8) * i / 3, 2.7, 0.16, 0.8, 2.1, 0.32, PIER)
	end
	for i = 1, 14 do
		Dress.box(Wt, "Sash", -wl / 2 + wl * i / 15, 2.7, 0.06, 0.06, 2.0, 0.1, SASH)
	end
	Dress.box(Wt, "NolbuBar", -1, 9.45, 0.36, 15.5, 0.34, 0.16, red)
	Dress.sign(Wt, -1, 9.65, 0.52, 14.6, 0.85, nil, {
		{
			text = "놀부보쌈    놀부부대찌개",
			color = rgb(244, 236, 214),
			sy = 0.8,
			thick = 0.03,
			stroke = rgb(80, 30, 20),
		},
	})
	Dress.sign(Wt, 5.6, 7.6, 0.3, 4.6, 1.8, rgb(206, 224, 224), {
		{ text = "냉면 · 보쌈 · 부대찌개", color = rgb(60, 60, 56), y = 0.2, sy = 0.22 },
	})
	for i = 0, 4 do
		local bowl = Dress.box(Wt, "MenuPhoto", 4.1 + i * 0.75, 7.35, 0.36, 0.02, 0.55, 0.55, {
			color = if i % 2 == 0 then rgb(186, 74, 44) else rgb(222, 206, 170),
		})
		bowl.Shape = Enum.PartType.Cylinder
		bowl.CFrame *= CFrame.Angles(0, math.rad(90), 0)
	end
	Dress.sign(Wt, wl / 2 - 0.9, 4.65, 0.42, 1.8, 1.5, NH_GREEN, {
		{ text = "NH", color = WHITE, y = 0.22, sy = 0.24 },
		{ text = "365", color = WHITE, y = 0.6, sy = 0.4 },
	})
	for i = 0, 2 do
		acUnit(Wt, -9.6 + i * 1.3, 0.95, i ~= 2)
	end
	acUnit(Wt, -3.2, 0.75, true)

	-- 동남 모서리: 전경희 스킨케어, 대형 화장품 광고
	Dress.sign(SE, 0, 9.55, 0.45, slant - 0.4, 1.7, rgb(232, 230, 220), {
		{ text = "전경희", color = INK, x = 0.24, sx = 0.36, sy = 0.66, thick = 0.02 },
		{ text = "스킨케어", color = rgb(196, 132, 110), x = 0.58, sx = 0.28, sy = 0.48 },
		{ text = "SHOP", color = INK, x = 0.84, sx = 0.18, sy = 0.4 },
	})
	Dress.box(SE, "AdBoard", 0, 3.6, 0.34, slant - 1.2, 3.4, 0.16, { color = rgb(196, 170, 196) })
	Dress.box(SE, "AdBoard", 1.9, 3.6, 0.43, 4.0, 3.2, 0.02, { color = rgb(142, 84, 112) })
	for i, b in { { -2.6, 1.9, 0.5 }, { -1.0, 1.0, 0.9 }, { 0.1, 1.2, 0.8 }, { 2.0, 1.9, 0.6 } } do
		Dress.box(SE, "AdBottle", b[1], 2.6 + b[2] / 2, 0.47, b[3], b[2], 0.03, {
			color = if i == 1 then rgb(60, 50, 58) else rgb(240, 226, 224),
		})
	end
	Dress.blade(S, f - 0.2, 8.0, 0.9, 4.2, rgb(36, 40, 108), {
		{ text = "우\n리\n의\n원", color = rgb(240, 214, 130), sy = 0.86 },
	})

	-- 동쪽 면: 화강석 1층, 주차장 출구, 세로 하나로마트 간판
	local el = E.width
	local bayE = el / 3
	Dress.box(E, "Plinth", 0, 3.45, 0.14, el, 0.7, 0.28, STONE)
	Dress.box(E, "Panel", 0, 4.65, OUT / 2, el, 1.7, OUT, PANEL)
	for i = 0, 3 do
		local u = math.clamp(-el / 2 + i * bayE, -el / 2 + 0.4, el / 2 - 0.4)
		Dress.box(E, "Plinth", u, 1.6, 0.14, 0.8, 3.2, 0.28, STONE)
	end
	Dress.box(E, "GarageDark", 0, 1.55, 0.03, bayE - 0.8, 3.1, 0.04, { color = rgb(18, 19, 22) })
	Dress.box(E, "GarageHead", 0, 2.95, 0.12, bayE - 0.8, 0.3, 0.12, {
		color = rgb(230, 190, 40),
	})
	Dress.sign(E, 0, 3.45, 0.34, 2.6, 0.46, NH_BLUE, {
		{ text = "주차장 출구", color = WHITE, sy = 0.76 },
	})
	for i = 0, 5 do
		Dress.box(
			E,
			"Sash",
			-bayE - bayE / 2 + 0.5 + i * (bayE - 1) / 5,
			1.55,
			0.08,
			0.06,
			3.1,
			0.1,
			SASH
		)
	end
	Dress.box(E, "Panel", bayE, 1.55, 0.1, bayE - 0.8, 3.1, 0.2, PANEL)
	Dress.blade(E, el / 2 - 0.4, 8.4, 1.1, 6.6, MART, {
		{ text = "NH", color = WHITE, y = 0.08, sy = 0.09 },
		{ text = "하\n나\n로\n마\n트", color = WHITE, y = 0.56, sy = 0.76 },
	})

	-- 북쪽 면: 南光빌딩 현관. 보는 사람의 오른쪽이 서쪽이라 u 의 부호가 남쪽과 반대다.
	local h0, h1 = -hall.u1, -hall.u0
	local hm, hw = (h0 + h1) / 2, h1 - h0
	local function northLow(u0: number, u1: number)
		local u, w = (u0 + u1) / 2, u1 - u0
		Dress.box(N, "Plinth", u, 0.7, 0.14, w, 1.4, 0.28, STONE)
		Dress.box(N, "Panel", u, 2.1, OUT / 2, w, 1.4, OUT, PANEL)
		Dress.box(N, "Panel", u, 5.2, OUT / 2, w, 0.6, OUT, PANEL)
		local n = math.max(1, math.floor(w / 2.2))
		for i = 0, n do
			Dress.box(N, "Sash", u0 + w * i / n, 3.85, 0.06, 0.07, 2.1, 0.1, SASH)
		end
	end
	northLow(-h, h0 - 0.6)
	northLow(h1 + 0.6, h)
	for _, u in { h0 - 0.3, h1 + 0.3 } do
		Dress.box(N, "HallPier", u, 4.3, 0.35, 0.7, 8.6, 0.7, STEEL, true)
	end
	Dress.box(N, "HallSignBoard", hm, 7.7, 0.45, hw, 1.8, 0.5, PIER)
	Dress.sign(N, hm, 7.7, 0.74, 4.2, 1.1, nil, {
		{
			text = "南光빌딩",
			color = GOLD,
			sy = 0.86,
			thick = 0.035,
			stroke = rgb(120, 92, 30),
		},
	})
	local hallWall: Dress.Look = { color = rgb(86, 78, 72), family = "granite_panel" }
	local function hallBox(
		name: string,
		u: number,
		v: number,
		dn: number,
		su: number,
		sv: number,
		sd: number,
		look: Dress.Look
	)
		Dress.box(N, name, u, v, -dn, su, sv, sd, look, true)
	end
	for _, u in { h0 + 0.06, h1 - 0.06 } do
		hallBox("HallWall", u, 3.4, 3.5, 0.12, 6.8, 7, hallWall)
	end
	hallBox("HallWall", hm, 3.4, 6.94, hw, 6.8, 0.12, hallWall)
	hallBox("HallCeiling", hm, 6.75, 3.5, hw, 0.1, 7, { color = rgb(214, 210, 200) })
	-- 화강석 계단 8단 + 난간
	for i = 0, 7 do
		hallBox(
			"HallStep",
			hm,
			0.09 + i * 0.09,
			0.3 + i * 0.32,
			hw - 0.3,
			0.18 + i * 0.18,
			0.34,
			STONE
		)
	end
	hallBox("HallFloor", hm, 0.72, 4.9, hw - 0.2, 1.44, 4.1, STONE)
	for _, u in { hm - 1.6, hm + 1.6 } do
		for i = 0, 3 do
			local v = 0.18 + i * 0.4
			Dress.box(N, "HallRail", u, v + 0.45, -(0.3 + i * 0.7), 0.05, 0.9, 0.05, STEEL)
		end
		local rail = Dress.box(N, "HallRail", u, 1.68, -1.35, 0.06, 0.06, 2.6, STEEL)
		rail.CFrame *= CFrame.Angles(math.rad(29.4), 0, 0)
	end
	Dress.sign(N, hm - 1.2, 3.6, -6.8, 3.0, 1.8, rgb(238, 236, 228), {
		{ text = "층별 안내", color = INK, y = 0.12, sy = 0.14 },
		{
			text = "3F 스터디카페\n2F 에뜨앤파티 · 우리의원\n1F 안동농협 · 하나로마트",
			color = rgb(60, 60, 66),
			y = 0.58,
			sy = 0.62,
		},
	})
	Dress.box(N, "HallDoor", hm + 1.9, 2.7, -6.84, 1.8, 2.5, 0.06, {
		color = glassDark,
		material = Enum.Material.Glass,
		reflect = 0.15,
	})
	local lamp = Dress.box(N, "HallLamp", hm, 6.68, -3.5, 3.0, 0.06, 0.4, {
		color = rgb(255, 246, 224),
		material = Enum.Material.Neon,
	})
	local glow = Instance.new("PointLight")
	glow.Range, glow.Brightness, glow.Color = 26, 0.6, rgb(255, 238, 206)
	glow.Parent = lamp
	-- 현관 옆 파란 거울유리와 붉은 틀, 병원 안내판
	Dress.box(N, "BlueCurtain", h0 - 5.0, 5.6, 0.38, 7.4, 5.4, 0.2, {
		color = rgb(52, 122, 186),
		material = Enum.Material.Glass,
		reflect = 0.3,
	})
	for i = 0, 2 do
		Dress.box(N, "BlueMullion", h0 - 8.6 + i * 3.6, 5.6, 0.5, 0.06, 5.4, 0.06, SASH)
	end
	Dress.box(N, "BlueMullion", h0 - 5.0, 5.9, 0.5, 7.4, 0.06, 0.06, SASH)
	for _, u in { h0 - 9.4, h1 + 3.4 } do
		Dress.box(
			N,
			"RedFrame",
			u,
			4.6,
			0.5,
			1.2,
			4.2,
			0.6,
			{ color = rgb(142, 26, 40), material = METAL }
		)
	end
	Dress.sign(N, h0 - 5.0, 1.75, 0.42, 7.2, 1.7, rgb(36, 40, 70), {
		{ text = "우리", color = WHITE, x = 0.28, y = 0.3, sx = 0.2, sy = 0.42 },
		{
			text = "통증의학과",
			color = rgb(120, 220, 190),
			x = 0.46,
			y = 0.3,
			sx = 0.14,
			sy = 0.26,
		},
		{ text = "의원", color = WHITE, x = 0.64, y = 0.3, sx = 0.2, sy = 0.42 },
		{
			text = "물리치료 · 도수치료 · 영양주사 · X-ray",
			color = rgb(230, 230, 220),
			y = 0.78,
			sx = 0.9,
			sy = 0.24,
		},
	})
	Dress.sign(N, h1 + 3.4, 3.0, 0.84, 2.4, 0.5, INK, {
		{ text = "주차장입구", color = WHITE, sy = 0.7 },
	})
	return 1
end

return build
