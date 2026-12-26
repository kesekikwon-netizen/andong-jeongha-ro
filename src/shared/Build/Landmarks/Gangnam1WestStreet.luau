--!strict
-- 강남1길 98-x 구간 도로·보도·상가 앞마당·맞은편 녹지/공원 전면 소나무숲·버스승강장·기와 담장.
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   8_KJij7FoS·VHmreWk2n-·2GW9abIQ4N·Rij2cWDn42·22q12Us2S2·NUzcnzak0i·gejxTprBCA·
--   M42_EaujaI·taAruVMXFk·4vEJuplKRc.
-- 보행자 단차 규칙(0.45m): 보도는 낮추지 않는다. ParkGround·SouthJunctionStreet·SchoolWestStreet 와 겹치지 않는다.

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
local BRICK = Enum.Material.Brick
local WHITE = rgb(236, 236, 232)
local YELLOW = rgb(222, 174, 46)
local INK = rgb(32, 34, 38)

-- SouthLane 로컬 좌표 구간(u = 동쪽+, b = 남쪽+): u=-112(98-24 서쪽) .. u=-9(96 서쪽, SouthJunctionStreet 서단 바깥)
local U_WEST, U_EAST = -112.0, -9.0

local FURN_OUT = {
	"^Signal",
	"^PedSignal",
	"^TrashBin",
	"^BusStop",
	"^Shelter",
	"^Bollard",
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
		if st.name == "SouthLane" then
			f = CFrame.new(st.xCenter * SPM, 0, st.z * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	if not f then
		return 0
	end
	local base = f
	local out = Instance.new("Folder")
	out.Name = "Gangnam1WestStreet"
	out.Parent = district

	-- (u, b): u = SouthLane 중심에서 동쪽(+), b = 남쪽(+), top = 윗면 높이(m)
	local function box(
		name: string,
		u: number,
		b: number,
		top: number,
		size: Vector3,
		color: Color3,
		material: Enum.Material?,
		variant: string?,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = if solid ~= nil then solid else true
		p.CanTouch = false
		p.Size = size * SPM
		p.CFrame = base * CFrame.new(V(u, top - size.Y / 2, b) * SPM)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.35
		p.Parent = out
		return p
	end
	local function flat(p: Part): Part
		p.CanCollide = false
		p.CastShadow = false
		return p
	end
	local function face(u: number, b: number, yaw: number): Dress.Face
		return {
			cf = base * CFrame.new(V(u, 0, b) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 1,
			parent = out,
		}
	end
	local function placeTree(kind: string, u: number, b: number, y: number, h: number, yaw: number)
		local w = base * (V(u, 0, b) * SPM) / SPM
		MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(w.X, y, w.Z),
				targetHeightM = h,
				yawRad = yaw,
				role = "Gangnam1WestTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	-- 0) 중복 가구·불일치 보도 톤·서단 횡단보도 침범 노면표시 정리(보도 높이 0.45m 는 유지, 놀이터·이웃 랜드마크 비침범) ---
	local removed = 0
	local gone: { Instance } = {}
	local centerSplits: { { part: BasePart, u0: number, u1: number, relY: number, relZ: number } } =
		{}
	local ZEBRA_CUT0, ZEBRA_CUT1 = -110.2, -105.8
	for _, desc in district:GetDescendants() do
		if not desc:IsA("BasePart") or desc:IsDescendantOf(out) then
			continue
		end
		local rel = base:PointToObjectSpace(desc.Position) / SPM
		if rel.X < U_WEST - 2 or rel.X > U_EAST + 2 or math.abs(rel.Z) > 10 then
			-- 긴 중앙선(CenterLine)은 중심이 구간 밖에 있어도 서단 횡단보도를 가로지를 수 있으므로 별도 검사
			if
				desc.Name == "CenterLine"
				and math.abs(rel.Z) < 0.6
				and desc.Parent
				and (
					(desc.Parent :: Instance).Name == "SouthLane"
					or string.find((desc.Parent :: Instance).Name, "SouthLane$")
				)
			then
				local relCf = base:ToObjectSpace(desc.CFrame)
				local sx, sz = desc.Size.X / (2 * SPM), desc.Size.Z / (2 * SPM)
				local hu = math.abs(relCf.XVector.X) * sx + math.abs(relCf.ZVector.X) * sz
				local u0, u1 = rel.X - hu, rel.X + hu
				if u0 < ZEBRA_CUT1 and u1 > ZEBRA_CUT0 then
					table.insert(centerSplits, {
						part = desc,
						u0 = u0,
						u1 = u1,
						relY = rel.Y,
						relZ = rel.Z,
					})
				end
			end
			continue
		end
		local owner = (desc.Parent :: Instance).Name
		if
			(owner == "StreetFurniture_SouthLane" and hit(desc.Name, FURN_OUT))
			or (owner == "Roadside" and hit(desc.Name, { "^Bollard", "^BusStop" }))
			or (
								-- 서단 횡단보도(u=-109.7..-106.3)·정지선(-104.0)과 겹치는 노면 표시(ParkingBanDash_2 등) 정리
rel.X >= -112.0
				and rel.X <= -103.0
				and math.abs(rel.Z) < 4.5
				and hit(desc.Name, {
					"^ParkingBanDash",
					"^Crosswalk",
					"^StopLine",
					"^RoadText",
					"^Speed30",
					"^LaneDash",
					"^EdgeLineYellow",
				})
			)
		then
			table.insert(gone, desc)
		elseif
			desc.Name == "CenterLine"
			and math.abs(rel.Z) < 0.6
			and (owner == "SouthLane" or string.find(owner, "SouthLane$"))
		then
			local relCf = base:ToObjectSpace(desc.CFrame)
			local sx, sz = desc.Size.X / (2 * SPM), desc.Size.Z / (2 * SPM)
			local hu = math.abs(relCf.XVector.X) * sx + math.abs(relCf.ZVector.X) * sz
			local u0, u1 = rel.X - hu, rel.X + hu
			if u0 < ZEBRA_CUT1 and u1 > ZEBRA_CUT0 then
				table.insert(centerSplits, {
					part = desc,
					u0 = u0,
					u1 = u1,
					relY = rel.Y,
					relZ = rel.Z,
				})
			end
		elseif
			(owner == "SouthLane" or string.find(owner, "SouthLane$"))
			and desc.Name == "Sidewalk"
		then
			desc.Color = rgb(138, 140, 144)
			desc.Material = Enum.Material.Pavement
			desc.MaterialVariant = "RoPavingBlock"
		end
	end
	for _, sp in centerSplits do
		local p = sp.part
		local parent = p.Parent
		if parent then
			if sp.u0 < ZEBRA_CUT0 - 0.3 then
				local c = p:Clone()
				c.Size = V((ZEBRA_CUT0 - sp.u0) * SPM, p.Size.Y, p.Size.Z)
				c.CFrame = base * CFrame.new(V((sp.u0 + ZEBRA_CUT0) / 2, sp.relY, sp.relZ) * SPM)
				c.Parent = parent
			end
			if sp.u1 > ZEBRA_CUT1 + 0.3 then
				local c = p:Clone()
				c.Size = V((sp.u1 - ZEBRA_CUT1) * SPM, p.Size.Y, p.Size.Z)
				c.CFrame = base * CFrame.new(V((ZEBRA_CUT1 + sp.u1) / 2, sp.relY, sp.relZ) * SPM)
				c.Parent = parent
			end
			p:Destroy()
			removed += 1
		end
	end
	for _, d in gone do
		if d.Parent then
			d:Destroy()
			removed += 1
		end
	end

	-- 1) 북측(98-x 상가열) 보도~상가 앞 포장 앞마당(건물별 정면·데크 이격 실측, 실내·데크 침범 0건) ---
	local apronSpans = {
		{ -27.0, -14.6, -9.36 }, -- 98-6(BrickApron 앞)
		{ -41.0, -27.1, -11.92 }, -- 98-10 앞마당
		{ -51.3, -41.1, -8.20 }, -- 98-12 앞(남벽 b=-8.24 바깥)
		{ -63.2, -51.4, -10.70 }, -- 98-14 앞마당(98-16 데크 u=-63.32 바깥)
		{ -75.0, -63.3, -7.90 }, -- 98-16(FrontDeck b=-7.92 바깥)
		{ -83.8, -75.1, -11.90 }, -- 98-18 NOAH 앞마당
		{ -88.6, -83.8, -10.30 }, -- 98-18 좌측 계단 데크(b=-10.34 바깥)
		{ -101.5, -88.7, -8.70 }, -- 98-22 앞(남벽 b=-8.74 바깥)
		{ -112.0, -101.6, -8.72 }, -- 98-24 앞(남벽 b=-8.77 바깥)
	}
	for _, sp in apronSpans do
		local bEdge = sp[3]
		local depth = -7.45 - bEdge
		box(
			"ShopApron",
			(sp[1] + sp[2]) / 2,
			(bEdge + -7.45) / 2,
			0.14,
			V(sp[2] - sp[1], 0.12, depth),
			rgb(148, 148, 146),
			Enum.Material.Pavement,
			"RoPavingBlock",
			true
		)
	end

	-- 2) 노면 표시: 서단(98-24 앞) 흰 횡단보도 + 정지선 + '40' 과속단속/점멸등 문형 지주 ---------------
	for i = 0, 7 do
		flat(box("WestZebra", -108.0, -3.5 + i * 1.0, 0.226, V(3.4, 0.012, 0.48), WHITE, CONCRETE))
	end
	flat(box("WestStopLine", -104.0, 2.15, 0.226, V(0.42, 0.012, 3.5), WHITE, CONCRETE))
	flat(box("EastStopLine", -12.5, -2.15, 0.226, V(0.42, 0.012, 3.5), WHITE, CONCRETE))
	-- 서단 40 제한속도 공중 횡단 지주(4vEJuplKRc9DwUOWsk2-jg:82 사진 실측: 상단 가로바 아래로 점멸등·40 원판 깔끔히 매달림)
	local gantryU = -104.5
	local poleSteel = rgb(162, 166, 172)
	local gPost = box("GantryPost", gantryU, 5.65, 3.15, V(5.6, 0.2, 0.2), poleSteel, METAL)
	gPost.Shape = Enum.PartType.Cylinder
	gPost.CFrame = base
		* CFrame.new(V(gantryU, 3.15, 5.65) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	local gArm =
		box("GantryArm", gantryU, 1.3, 5.72, V(0.16, 0.16, 9.2), poleSteel, METAL, nil, false)
	gArm.CastShadow = true
	for _, sb in { -1.8, 1.8 } do
		box("SignalBox", gantryU, sb, 5.56, V(0.32, 0.44, 0.92), INK, METAL, nil, false)
		for _, sx in { -0.17, 0.17 } do
			for _, dl in { -0.22, 0.22 } do
				local lens = box(
					"SignalLens",
					gantryU + sx,
					sb + dl,
					5.45,
					V(0.04, 0.22, 0.22),
					rgb(236, 162, 38),
					Enum.Material.Neon,
					nil,
					false
				)
				lens.Shape = Enum.PartType.Cylinder
			end
		end
	end
	-- '40' 원판: 상단 가로바(y=5.56..5.72) 아래(y=4.72..5.46)에 지지 브래킷으로 매달아 겹침·잘림 0건
	box("Speed40Bracket", gantryU, 0.0, 5.56, V(0.06, 0.14, 0.08), poleSteel, METAL, nil, false)
	local ring40 = box(
		"Speed40Ring",
		gantryU,
		0.0,
		5.46,
		V(0.08, 0.74, 0.74),
		rgb(206, 38, 42),
		METAL,
		nil,
		false
	)
	ring40.Shape = Enum.PartType.Cylinder
	local disc40 =
		box("Speed40Disc", gantryU, 0.0, 5.40, V(0.10, 0.62, 0.62), WHITE, METAL, nil, false)
	disc40.Shape = Enum.PartType.Cylinder
	for _, yaw in { -math.pi / 2, math.pi / 2 } do
		Dress.sign(face(gantryU, 0.0, yaw), 0, 5.09, 0.065, 0.50, 0.50, nil, {
			{ text = "40", color = INK, sy = 0.78, thick = 0.03 },
		}, { lit = false })
	end

	-- 양측 차도 가장자리 주황 시선유도봉 + 모서리 검은 볼라드
	for _, bSide in { -4.35, 4.35 } do
		for _, ou in { -103.5, -99.0, -23.0, -18.5, -14.0 } do
			local post = box(
				"OrangePost",
				ou,
				bSide,
				0.58,
				V(0.72, 0.09, 0.09),
				rgb(224, 66, 36),
				nil,
				nil,
				false
			)
			post.Shape = Enum.PartType.Cylinder
			post.CFrame = base
				* CFrame.new(V(ou, 0.58, bSide) * SPM)
				* CFrame.Angles(0, 0, math.pi / 2)
			flat(box("OrangeBase", ou, bSide, 0.24, V(0.22, 0.05, 0.22), rgb(224, 66, 36)))
			flat(box("OrangeBand", ou, bSide, 0.78, V(0.1, 0.07, 0.1), WHITE))
		end
	end
	for _, at in { { -111.0, -5.2 }, { -52.5, 6.2 }, { -11.4, 5.4 }, { -9.6, 5.4 } } do
		local bol =
			box("BlackBollard", at[1], at[2], 0.85, V(0.82, 0.16, 0.16), rgb(34, 36, 40), METAL)
		bol.Shape = Enum.PartType.Cylinder
		bol.CFrame = base
			* CFrame.new(V(at[1], 0.85, at[2]) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		flat(box("BollardBand", at[1], at[2], 1.12, V(0.17, 0.05, 0.17), WHITE))
	end

	-- 3) 양측 보도 가로수(5월 녹음, 보도 높이 0.45m 위 네모 수목보호판) -------------------------------
	local streetTrees: { { number } } = {
		-- 북측 보도(98-x 앞)
		{ -28.0, -5.1, 5.6 },
		{ -47.5, -5.1, 6.0 },
		{ -71.5, -5.1, 5.4 },
		{ -86.5, -5.1, 5.8 },
		{ -99.5, -5.1, 5.8 },
		{ -107.2, -5.1, 5.6 },
		-- 남측 보도(공원·현진3차 상가 앞)
		{ -12.6, 5.1, 5.8 },
		{ -44.2, 5.1, 5.5 },
		{ -62.5, 5.1, 5.6 },
		{ -91.5, 5.1, 6.0 },
	}
	for i, tr in streetTrees do
		flat(
			box(
				"TreePit",
				tr[1],
				tr[2],
				0.456,
				V(1.15, 0.014, 1.15),
				rgb(98, 84, 64),
				Enum.Material.Ground
			)
		)
		placeTree(
			if i % 2 == 0 then "Tree_Deciduous" else "Tree_Ginkgo__2",
			tr[1],
			tr[2],
			0.45,
			tr[3],
			i * 1.7
		)
	end

	-- 4) 맞은편 녹지/어린이공원 북측 전면("the green yard opposite", u = -50.5..-10, b >= 7.5) -------
	-- ParkGround(울타리 b≈8.55, 출입구 u≈-29.8, 안내판 u≈-34.5, 짚라인 b>=13.5) 와 0겹침 유지.
	-- 4a. 보도~공원 경계 화강석 연석(북측 출입구 u=-31.8..-27.8 완전 개방)
	for _, sp in { { -50.4, -31.8 }, { -27.8, -16.8 } } do
		box(
			"ParkBorderCurb",
			(sp[1] + sp[2]) / 2,
			7.62,
			0.5,
			V(sp[2] - sp[1], 0.24, 0.26),
			rgb(164, 162, 158),
			CONCRETE
		)
	end
	-- 4b. 맞은편 녹지 전면 소나무 열(b=10.3..11.2, 5월 짙은 녹음 소나무 7그루) + 용접 풀포기
	local yardPines: { { number } } = {
		{ -46.2, 10.6, 8.2 },
		{ -42.5, 10.4, 8.8 },
		{ -38.8, 10.8, 7.9 },
		{ -25.2, 10.5, 8.6 },
		{ -21.8, 10.9, 9.1 },
		{ -18.4, 10.4, 8.3 },
		{ -15.2, 10.8, 7.8 },
	}
	for i, yp in yardPines do
		placeTree("Tree_Pine", yp[1], yp[2], 0.06, yp[3], i * 2.1)
	end
	-- 용접된 5월 풀포기(공 모양 금지, 4잎 교차 Union)
	local tPieces: { BasePart } = {}
	for k = 0, 3 do
		local yaw = k * math.pi * 0.5 + 0.2
		local blade = Instance.new("Part")
		blade.Anchored = true
		blade.Size = V(0.12, 0.34, 0.035) * SPM
		blade.CFrame = CFrame.new(V(math.cos(yaw) * 0.08, 0.16, math.sin(yaw) * 0.08) * SPM)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(0.32, 0, 0)
		blade.Parent = out
		table.insert(tPieces, blade)
	end
	local tuftMesh, tuftCenter = Dress.weld(tPieces, "YardGrassTuft", {
		color = rgb(78, 118, 52),
		material = Enum.Material.Grass,
	})
	tuftMesh.CanCollide = false
	for i, tu in { -48, -44, -40, -37, -26, -23, -20, -17, -14 } do
		local c = tuftMesh:Clone()
		c.CFrame = base
			* CFrame.new(V(tu, 0.06, 9.6 + (i % 2) * 1.1) * SPM)
			* CFrame.Angles(0, i * 1.1, 0)
			* tuftCenter
		c.Parent = out
	end
	tuftMesh:Destroy()

	-- 4c. 남측 보도 동편 파란 아치 지붕 버스승강장 + 안동시 안내주 + 노란 제설함 2개 + 변압기함 -------
	-- (VHmreWk2n-4mZaZFNnBRSA:173 · 8_KJij7FoS6VvEVm-OBGMg:173/263 실측)
	local bs = face(-14.6, 6.45, math.pi) -- 북쪽(도로)을 바라봄
	local darkSteel: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local blueRoof: Dress.Look = { color = rgb(44, 108, 186), material = METAL }
	for _, px in { -1.95, 0, 1.95 } do
		Dress.box(bs, "BusPostB", px, 1.62, -0.58, 0.09, 2.35, 0.09, darkSteel, true)
	end
	for _, px in { -1.95, 1.95 } do
		Dress.box(bs, "BusPostF", px, 1.62, 0.58, 0.08, 2.35, 0.08, darkSteel, true)
	end
	Dress.box(bs, "BusBackGlass", 0, 1.62, -0.56, 3.82, 1.85, 0.04, {
		color = rgb(92, 134, 152),
		material = Enum.Material.Glass,
		reflect = 0.2,
	}).Transparency =
		0.45
	Dress.box(bs, "BusBackBase", 0, 0.62, -0.56, 3.86, 0.36, 0.08, {
		color = rgb(146, 114, 78),
		material = METAL,
	})
	-- 3분할 곡면 파란 아치 지붕
	for s = -1, 1 do
		local roofSeg = Dress.box(
			bs,
			"BusRoof",
			0,
			2.86 - math.abs(s) * 0.08,
			s * 0.54,
			4.25,
			0.08,
			0.62,
			blueRoof
		)
		roofSeg.CFrame *= CFrame.Angles(s * 0.24, 0, 0)
	end
	Dress.sign(bs, 0, 2.52, -0.5, 3.4, 0.34, rgb(42, 74, 104), {
		{ text = "한국정신문화의 수도 안동", color = rgb(236, 224, 146), sy = 0.72 },
	}, { lit = false })
	-- 승강장 안 벤치 + 다리
	Dress.box(bs, "BusBench", 0, 0.92, -0.24, 2.6, 0.08, 0.42, {
		color = rgb(138, 96, 62),
		material = Enum.Material.WoodPlanks,
	}, true)
	for _, bx in { -1.05, 1.05 } do
		Dress.box(bs, "BusBenchLeg", bx, 0.67, -0.24, 0.08, 0.44, 0.36, darkSteel, true)
	end

	-- 승강장 서쪽 노란 뚜껑 제설함 2개(u = -18.4, b = 6.5)
	for i = 0, 1 do
		local su = -17.9 - i * 1.05
		box("SandBin", su, 6.5, 1.12, V(0.92, 0.68, 0.62), rgb(52, 54, 58), nil, nil, true)
		box("SandBinLid", su, 6.5, 1.24, V(0.96, 0.14, 0.66), rgb(228, 190, 44), nil, nil, true)
	end
	-- 승강장 동쪽 '안동시' 초록 지붕 버스 안내 기둥 + 갈색 변압기함
	local kiosk = face(-10.5, 6.3, math.pi)
	Dress.box(kiosk, "BusTotem", 0, 1.5, 0, 0.42, 2.1, 0.22, darkSteel, true)
	Dress.box(kiosk, "BusTotemCap", 0, 2.62, 0.12, 0.88, 0.18, 0.56, {
		color = rgb(62, 118, 68),
		material = METAL,
	})
	Dress.sign(kiosk, 0, 2.52, 0.14, 0.78, 0.24, rgb(34, 42, 46), {
		{ text = "안동시", color = WHITE, sy = 0.82 },
	}, { lit = false })
	-- 동쪽 보행로 입구 갈색 변압기함(노란/검은 기단 위)
	box("TransBase", -8.2, 6.55, 0.76, V(1.15, 0.34, 0.92), rgb(44, 44, 46), CONCRETE)
	flat(box("TransStripe", -8.2, 6.08, 0.62, V(1.16, 0.14, 0.02), YELLOW))
	box("TransBox", -8.2, 6.55, 1.88, V(0.92, 1.12, 0.72), rgb(74, 54, 46), METAL)

	-- 4d. 서쪽 공원~현진3차 상가 사이 기와 얹은 벽돌 담장과 문주(NUzcnzak0i:173 실측) ----------------
	-- u = -51.6(ParkParcel 서변 u=-50.6 바깥, 라임 동변 u=-54.0 동쪽), b = 8.4 .. 17.4
	local wallLook: Dress.Look = { color = rgb(134, 88, 72), material = BRICK }
	local tileRoof: Dress.Look = { color = rgb(78, 82, 86), material = Enum.Material.Slate }
	local wf = face(-51.6, 12.9, math.pi / 2)
	Dress.box(wf, "TileGardenWall", 0, 0.88, 0, 9.0, 1.56, 0.36, wallLook, true)
	for _, s in { -1, 1 } do
		local slope = Dress.box(wf, "WallTile", 0, 1.78, s * 0.16, 9.2, 0.12, 0.42, tileRoof)
		slope.CFrame *= CFrame.Angles(s * 0.42, 0, 0)
	end
	Dress.box(wf, "WallRidge", 0, 1.9, 0, 9.2, 0.12, 0.14, tileRoof)
	-- 도로 쪽 끝 문주 + 둥근 화단 관목
	Dress.box(wf, "WallPillar", 4.65, 1.05, 0, 0.68, 1.9, 0.68, wallLook, true)
	Dress.box(wf, "WallPillarCap", 4.65, 2.08, 0, 0.92, 0.2, 0.92, tileRoof)
	Dress.box(wf, "CornerPlanter", 5.25, 0.32, 0, 0.72, 0.48, 0.72, wallLook, true)
	Dress.box(wf, "CornerShrub", 5.25, 0.85, 0, 0.68, 0.68, 0.68, {
		color = rgb(62, 104, 46),
		material = Enum.Material.LeafyGrass,
	})
	-- 보행로 진입 포장(라임과 기와 담장 사이)
	box(
		"ParkWestWalk",
		-52.9,
		10.5,
		0.14,
		V(2.2, 0.12, 6.2),
		rgb(154, 152, 148),
		Enum.Material.Pavement,
		"RoPavingBlock",
		true
	)

	-- 5) 노변 주차 차량 3대(메시 템플릿 확인, 상가 출입문·횡단보도 비침범) -----------------------------
	local carKinds: { Vehicles.VehicleKind } = { "sedan", "suv", "compact" }
	local carSpots: { { number } } = {
		{ -23.0, -3.3, -1 }, -- 98-6/98-10 사이 북변
		{ -56.0, -3.3, -1 }, -- 98-14 앞 북변
		{ -85.0, -3.3, -1 }, -- 98-18 앞 북변
	}
	for i, sp in carSpots do
		local kind = carKinds[i]
		if Vehicles.templateNameFor(kind, 3) ~= nil then
			local pos = base * (V(sp[1], 0.22, sp[2]) * SPM)
			local dir = base:VectorToWorldSpace(V(sp[3], 0, 0))
			Vehicles.parkedVehicle(kind, 311 + i * 23, CFrame.lookAt(pos, pos + dir), out, 3)
		end
	end

	return #out:GetChildren() + removed
end
