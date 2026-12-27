--!strict
-- 정하 익스프레스: 놀이터 역에서 떠나 아파트 사이와 상가 위, 학교 운동장을 도는 롤러코스터.
-- 실제 정하동에는 없는, 놀이터를 위해 지어낸 탈것이다. 선로 모양은 scripts/coaster_path.py 에서 정한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Track = require(script.Parent.Parent.Parent.Coaster.Track)

local CoasterBuild = {}
CoasterBuild.NAME = "JeonghaExpress"

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB

local SPINE = rgb(20, 168, 176)
local RAIL = rgb(255, 196, 28)
local TIE = rgb(236, 240, 242)
local POST = rgb(244, 246, 247)
local DARK = rgb(38, 42, 50)
local DECK = rgb(214, 218, 222)
local NEON = { rgb(255, 60, 110), rgb(40, 220, 255), rgb(255, 210, 60) }
local TRAINS = {
	{ body = rgb(226, 38, 52), trim = rgb(255, 208, 40) },
	{ body = rgb(28, 92, 214), trim = rgb(120, 240, 255) },
	{ body = rgb(124, 48, 188), trim = rgb(255, 120, 200) },
}

local STATION_MID = 17 -- m, 승강장 가운데
local STATION_LEN = 27
local FLOOR = 0.36 -- 선로 가운데에서 승강장 바닥까지

-- 기둥을 세우면 안 되는 바닥
local ROADLIKE = {
	"Asphalt",
	"Road",
	"Drive",
	"Lane",
	"Cross",
	"Stripe",
	"Line",
	"Mark",
	"Track",
	"Pave$",
	"Pavement",
	"Field",
	"Kerb",
	"Curb",
	"Parking",
	"Apron",
	"Stall",
}

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size * SPM
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p:SetAttribute("Role", "Coaster")
	p.Parent = parent
	return p
end

-- 두 점(studs)을 잇는 원기둥. 굵기는 m
local function rod(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	thick: number,
	color: Color3
): Part
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
	local p = block(parent, name, V(len / SPM, thick, thick), cf, color)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function off(x: number, y: number, z: number): CFrame
	return CFrame.new(x * SPM, y * SPM, z * SPM)
end

local function layTrack(model: Model): number
	local folder = Instance.new("Folder")
	folder.Name = "Track"
	folder.Parent = model
	local n = 0
	local s = 0
	local lift0, lift1 = Track.mark("lift"), Track.mark("crest")
	while s < Track.LENGTH - 0.01 do
		-- 굽은 곳은 짧게, 곧은 곳은 길게
		local a = Track.at(s)
		local len = 5
		while len > 1.05 do
			local far = Track.at(s + len)
			local bend = math.acos(math.clamp(a.LookVector:Dot(far.LookVector), -1, 1))
			local twist = math.acos(math.clamp(a.UpVector:Dot(far.UpVector), -1, 1))
			if bend < math.rad(5.5) and twist < math.rad(9) then
				break
			end
			len -= 0.5
		end
		local to = math.min(s + len, Track.LENGTH)
		local b = Track.at(to)
		local up = (a.UpVector + b.UpVector).Unit
		local function bar(x: number, y: number): (CFrame, number)
			local pa, pb = (a * off(x, y, 0)).Position, (b * off(x, y, 0)).Position
			return CFrame.lookAt((pa + pb) / 2, pb, up), (pb - pa).Magnitude / SPM + 0.05
		end
		for _, x in { -0.55, 0.55 } do
			local cf, l = bar(x, 0)
			block(folder, "Rail", V(0.13, 0.13, l), cf, RAIL, Enum.Material.Metal)
		end
		local cf, l = bar(0, -0.44)
		local spine = block(
			folder,
			"Spine",
			V(l, 0.46, 0.46),
			cf * CFrame.Angles(0, math.pi / 2, 0),
			SPINE,
			Enum.Material.Metal
		)
		spine.Shape = Enum.PartType.Cylinder
		n += 3
		if s >= lift0 and s < lift1 then
			local c, cl = bar(0, -0.12)
			block(folder, "LiftChain", V(0.14, 0.08, cl), c, DARK, Enum.Material.DiamondPlate)
			n += 1
		end
		s = to
	end
	for i = 0, math.floor(Track.LENGTH / 1.9) - 1 do
		local cf = Track.at(i * 1.9) * off(0, -0.13, 0)
		block(folder, "Tie", V(1.1, 0.12, 0.2), cf, TIE, Enum.Material.Metal).CastShadow = false
		n += 1
	end
	-- 도는 고리 안쪽에 네온 줄
	for i, l in Track.loops do
		local at = l[1]
		while at < l[2] do
			local to = math.min(at + 1.4, l[2])
			local a, b = Track.at(at) * off(0, -0.74, 0), Track.at(to) * off(0, -0.74, 0)
			rod(folder, "LoopNeon", a.Position, b.Position, 0.14, NEON[i]).Material =
				Enum.Material.Neon
			at = to
			n += 1
		end
	end
	return n
end

local function raise(model: Model): (number, number)
	local folder = Instance.new("Folder")
	folder.Name = "Supports"
	folder.Parent = model
	local line: { Vector3 } = {}
	for s = 0, Track.LENGTH, 2 do
		table.insert(line, Track.at(s).Position)
	end
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances = { model }
	ray.RespectCanCollide = false

	-- 기둥이 선로의 다른 부분을 뚫고 지나가지 않는지
	local function free(a: Vector3, b: Vector3, own: number): boolean
		local d = b - a
		local len2 = d:Dot(d)
		for i, p in line do
			local s = (i - 1) * 2
			local near = math.abs(s - own)
			if math.min(near, Track.LENGTH - near) > 7 then
				local t = math.clamp((p - a):Dot(d) / len2, 0, 1)
				if (a + d * t - p).Magnitude < 2.3 * SPM then
					return false
				end
			end
		end
		return true
	end
	local function foot(top: Vector3, side: Vector3, away: number, own: number): Vector3?
		local h = top.Y
		local aim = V(top.X, 0, top.Z) + side * away * SPM
		local dir = (aim - top).Unit
		local hit = workspace:Raycast(top + dir * 1.5, dir * (h * 1.6 + 20), ray)
		if not hit or hit.Normal.Y < 0.95 then
			return nil
		end
		local on = hit.Instance
		if hit.Position.Y > 1.2 * SPM and math.min(on.Size.X, on.Size.Z) < 2.4 * SPM then
			return nil
		end
		for _, word in ROADLIKE do
			if string.find(on.Name, word) then
				return nil
			end
		end
		return if free(top, hit.Position, own) then hit.Position else nil
	end

	local made, missed = 0, 0
	local s = 38
	while s < Track.LENGTH - 6 do
		local cf = Track.at(s)
		if cf.UpVector.Y > 0.45 and math.abs(cf.LookVector.Y) < 0.9 then
			local top = (cf * off(0, -0.62, 0)).Position
			local side = (cf.RightVector * V(1, 0, 1)).Unit
			local h = top.Y / SPM
			local feet: { Vector3 } = {}
			if h > 26 then
				-- 높은 곳은 두 다리로 벌려 세운다
				for _, sign in { -1, 1 } do
					for _, w in { 0.12, 0.2, 0.3, 0.06 } do
						local f = foot(top, side, sign * h * w, s)
						if f then
							table.insert(feet, f)
							break
						end
					end
				end
			end
			if #feet == 0 then
				for _, away in { 0, 4, -4, 7, -7, 10, -10, 13, -13 } do
					local f = foot(top, side, away * math.clamp(h / 12, 0.4, 1.4), s)
					if f then
						table.insert(feet, f)
						break
					end
				end
			end
			local thick = 0.42 + h * 0.006
			for _, f in feet do
				rod(folder, "SupportLeg", top, f, thick, POST).CanCollide = true
				local base = block(
					folder,
					"SupportBase",
					V(0.3, thick * 2.4, thick * 2.4),
					CFrame.new(f) * CFrame.Angles(0, 0, math.pi / 2),
					rgb(150, 154, 156),
					Enum.Material.Concrete
				)
				base.Shape = Enum.PartType.Cylinder
			end
			if #feet == 2 then
				for _, t in { 0.35, 0.68 } do
					rod(
						folder,
						"SupportBrace",
						top:Lerp(feet[1], t),
						top:Lerp(feet[2], t),
						thick * 0.6,
						POST
					)
				end
			end
			if #feet > 0 then
				made += 1
				s += 15
				continue
			end
			missed += 1
		end
		s += 3
	end
	return made, missed
end

local function sign(part: Part, face: Enum.NormalId, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "CoasterSign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 9 -- 글자 한계(100px) 때문에 낮게 잡아 크게 보이게 한다
	gui.LightInfluence = 0.25
	gui.Brightness = 1.6
	gui.Parent = part
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(0.94, 0.86)
	t.Position = UDim2.fromScale(0.03, 0.07)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.FontFace = Font.new(
		"rbxasset://fonts/families/NotoSansKR.json",
		Enum.FontWeight.Heavy,
		Enum.FontStyle.Normal
	)
	t.Parent = gui
end

local function station(model: Model): CFrame
	local folder = Instance.new("Folder")
	folder.Name = "Station"
	folder.Parent = model
	local mid = Track.at(STATION_MID)
	-- -Z 가 출발하는 쪽(남), -X 가 놀이터 쪽(동)
	local f = CFrame.lookAlong(mid.Position, (mid.LookVector * V(1, 0, 1)).Unit)
	local half = STATION_LEN / 2
	local high = mid.Position.Y / SPM + FLOOR
	local function put(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		c: Color3,
		m: Enum.Material?
	)
		local p = block(folder, name, V(w, h, d), f * off(x, y, z), c, m)
		p.CanQuery = true
		return p
	end
	put("PlatformDeck", 3.5, 0.24, STATION_LEN, -3.1, FLOOR - 0.12, 0, DECK, Enum.Material.Concrete).CanCollide =
		true
	put("PlatformEdge", 0.35, 0.02, STATION_LEN, -1.6, FLOOR + 0.01, 0, rgb(255, 210, 30))
	put(
		"ServiceDeck",
		1.1,
		0.2,
		STATION_LEN,
		1.95,
		FLOOR - 0.1,
		0,
		rgb(120, 126, 132),
		Enum.Material.DiamondPlate
	).CanCollide =
		true
	-- 받치는 기둥과 가로보
	for i = 0, 4 do
		local z = -half + 1 + i * (STATION_LEN - 2) / 4
		put("StationBeam", 7.4, 0.3, 0.35, -1.1, FLOOR - 0.95, z, SPINE, Enum.Material.Metal)
		for _, x in { -4.4, 2.2 } do
			local top = (f * off(x, FLOOR - 0.9, z)).Position
			rod(folder, "StationColumn", top, V(top.X, 0.05, top.Z), 0.42, POST).CanCollide = true
			rod(
				folder,
				"RoofPost",
				(f * off(x, FLOOR, z)).Position,
				(f * off(x, 4.55, z)).Position,
				0.16,
				POST
			).CanCollide =
				true
		end
	end
	-- 줄무늬 지붕과 네온 테두리
	for i = 0, 8 do
		local d = (STATION_LEN + 2) / 9
		local z = -half - 1 + d * (i + 0.5)
		local c = if i % 2 == 0 then rgb(226, 38, 52) else rgb(250, 250, 248)
		for _, side in { -1, 1 } do
			local p = put("StationRoof", 4.45, 0.12, d, -1.1 + side * 2.12, 4.95, z, c)
			p.CFrame *= CFrame.Angles(0, 0, side * -math.rad(16))
		end
	end
	for _, x in { -5.3, 3.1 } do
		put("RoofNeon", 0.12, 0.12, STATION_LEN + 2, x, 4.32, 0, NEON[2], Enum.Material.Neon)
	end
	-- 간판: 놀이터 쪽 옆면과 앞뒤 문
	local board = put("StationSign", 0.25, 2.6, 15, -5.35, 6.4, 0, rgb(24, 30, 62))
	sign(board, Enum.NormalId.Left, "정하 익스프레스", rgb(255, 214, 60))
	for _, y in { 5.02, 7.78 } do
		put("SignNeon", 0.3, 0.12, 15.2, -5.36, y, 0, NEON[1], Enum.Material.Neon)
	end
	for _, x in { -5, 2.6 } do
		put("SignPost", 0.18, 2.4, 0.18, x, 5.5, -half - 0.6, POST)
		put("SignPost", 0.18, 2.4, 0.18, x, 5.5, half + 0.6, POST)
	end
	for _, side in { -1, 1 } do
		local z = side * (half + 0.7)
		local gate = put("GateSign", 7.6, 1.7, 0.22, -1.2, 5.9, z, rgb(24, 30, 62))
		sign(
			gate,
			if side < 0 then Enum.NormalId.Front else Enum.NormalId.Back,
			"정하 익스프레스",
			rgb(120, 240, 255)
		)
		put("GateNeon", 7.8, 0.1, 0.26, -1.2, 5.0, z, NEON[3], Enum.Material.Neon)
	end
	-- 놀이터 쪽 난간. 계단 자리만 비운다
	local stairZ = 9.4
	local function fence(z0: number, z1: number, x: number)
		local len = math.abs(z1 - z0)
		for _, y in { 0.45, 0.8, 1.12 } do
			put(
				"PlatformRail",
				0.06,
				0.06,
				len,
				x,
				FLOOR + y,
				(z0 + z1) / 2,
				RAIL,
				Enum.Material.Metal
			)
		end
		local wall = put("PlatformGuard", 0.08, 1.2, len, x, FLOOR + 0.6, (z0 + z1) / 2, POST)
		wall.Transparency = 1
		wall.CanCollide = true
		wall.CanQuery = false
	end
	fence(-half, stairZ - 1.1, -4.78)
	fence(stairZ + 1.1, half, -4.78)
	fence(-half, half, 2.46)
	for _, z in { -half, half } do
		local p = put(
			"PlatformRail",
			3.5,
			1.1,
			0.06,
			-3.1,
			FLOOR + 0.55,
			z,
			rgb(150, 220, 240),
			Enum.Material.Glass
		)
		p.Transparency = 0.5
		p.CanCollide = true
	end
	-- 놀이터로 내려가는 계단(동쪽으로 곧게)
	local rise = high - 0.12
	local steps = math.ceil(rise / 0.18)
	local run = 0.3
	for i = 1, steps do
		local y = FLOOR - i * rise / steps
		local p = put(
			"StairStep",
			run + 0.04,
			0.1,
			2,
			-4.85 - (i - 0.5) * run,
			y,
			stairZ,
			if i % 2 == 0 then DECK else rgb(255, 214, 90),
			Enum.Material.Concrete
		)
		p.CanCollide = true
	end
	local x1 = -4.85 - steps * run
	for _, dz in { -1.05, 1.05 } do
		local a, b = f * off(-4.85, FLOOR, stairZ + dz), f * off(x1, FLOOR - rise, stairZ + dz)
		rod(
			folder,
			"StairBeam",
			(a * off(0, -0.15, 0)).Position,
			(b * off(0, -0.05, 0)).Position,
			0.2,
			SPINE
		)
		rod(
			folder,
			"StairRail",
			(a * off(0, 1, 0)).Position,
			(b * off(0, 1, 0)).Position,
			0.07,
			RAIL
		)
		local guard = block(
			folder,
			"StairGuard",
			V(0.08, 1.1, (a.Position - b.Position).Magnitude / SPM),
			CFrame.lookAt((a.Position + b.Position) / 2, b.Position) * off(0, 0.55, 0),
			POST
		)
		guard.Transparency = 1
		guard.CanCollide = true
		for t = 0, 1, 0.2 do
			local low = a.Position:Lerp(b.Position, t)
			rod(folder, "StairPost", low, low + V(0, SPM, 0), 0.06, POST)
		end
	end
	for _, t in { 0.33, 0.66 } do
		local at = (f * off(-4.85 + (x1 + 4.85) * t, FLOOR - rise * t - 0.2, stairZ)).Position
		rod(folder, "StairColumn", at, V(at.X, 0.05, at.Z), 0.3, POST).CanCollide = true
	end
	-- 놀이터에서 보이는 입구 문
	for _, dz in { -1.4, 1.4 } do
		put("EntranceColumn", 0.4, 3.6, 0.4, x1 - 0.5, FLOOR - rise + 1.8, stairZ + dz, NEON[1]).CanCollide =
			true
	end
	local arch =
		put("EntranceArch", 0.4, 0.9, 3.6, x1 - 0.5, FLOOR - rise + 3.7, stairZ, rgb(24, 30, 62))
	sign(arch, Enum.NormalId.Left, "타는 곳", rgb(255, 255, 255))
	-- 다음 열차 안내판. 글은 클라이언트가 바꾼다
	local info = put("NextTrain", 0.12, 0.7, 2.6, -4.6, FLOOR + 2.6, 3.5, rgb(14, 16, 22))
	sign(info, Enum.NormalId.Right, "다음 열차", rgb(255, 190, 60))
	-- 조종석
	put("ControlDesk", 0.7, 1, 1.2, 2, FLOOR + 0.5, 6, rgb(60, 70, 84), Enum.Material.Metal)
	put("ControlPanel", 0.6, 0.06, 1.1, 1.95, FLOOR + 1.04, 6, NEON[2], Enum.Material.Neon)
	-- 차마다 타는 자리
	for i = 1, Track.CARS do
		local at = Track.at(Track.DOCK - (i - 1) * Track.CAR_PITCH)
		local p = block(
			folder,
			"Board_" .. i,
			V(0.6, 0.6, 0.6),
			CFrame.new((at * off(-2.1, 0, 0)).Position + V(0, (FLOOR + 1) * SPM, 0)),
			POST
		)
		p.Transparency = 1
		p:SetAttribute("Car", i)
		local gate = Instance.new("Attachment")
		gate.Name = "ExitSpot"
		gate.CFrame = CFrame.new(-1.6 * SPM, 0, 0)
		gate.Parent = p
	end
	return f
end

local function car(
	parent: Instance,
	index: number,
	first: boolean,
	look: { body: Color3, trim: Color3 }
)
	local m = Instance.new("Model")
	m.Name = "Car_" .. index
	local at = Track.at(Track.DOCK - (index - 1) * Track.CAR_PITCH)
	local function put(
		name: string,
		w: number,
		h: number,
		d: number,
		x: number,
		y: number,
		z: number,
		c: Color3,
		mat: Enum.Material?
	)
		return block(m, name, V(w, h, d), at * off(x, y, z), c, mat)
	end
	m.PrimaryPart = put("CarFloor", 2.2, 0.14, 2.95, 0, FLOOR, 0, DARK, Enum.Material.Metal)
	for _, x in { -1.12, 1.12 } do
		put("CarSide", 0.1, 0.52, 2.95, x, FLOOR + 0.3, 0, look.body)
		put("CarStripe", 0.03, 0.09, 2.95, x * 1.05, FLOOR + 0.42, 0, look.trim, Enum.Material.Neon)
		for _, z in { -1, 1 } do
			put("CarWheel", 0.2, 0.34, 0.62, x * 0.58, 0.1, z, DARK, Enum.Material.Metal)
		end
	end
	put("CarBack", 2.3, 0.62, 0.12, 0, FLOOR + 0.36, 1.42, look.body)
	if first then
		local nose = Instance.new("WedgePart")
		nose.Name = "CarNose"
		nose.Size = V(2.2, 0.72, 1.3) * SPM
		nose.CFrame = at * off(0, FLOOR + 0.3, -2.05)
		nose.Color = look.body
		nose.Material = Enum.Material.SmoothPlastic
		nose.Anchored, nose.CanCollide, nose.CanTouch, nose.CanQuery = true, false, false, false
		nose:SetAttribute("Role", "Coaster")
		nose.Parent = m
		put("NoseLip", 2.24, 0.14, 1.34, 0, FLOOR - 0.06, -2.06, look.trim)
		for _, x in { -0.75, 0.75 } do
			put(
				"HeadLight",
				0.36,
				0.12,
				0.1,
				x,
				FLOOR + 0.08,
				-2.72,
				rgb(255, 250, 225),
				Enum.Material.Neon
			)
		end
	else
		put("CarFront", 2.3, 0.5, 0.12, 0, FLOOR + 0.3, -1.42, look.trim)
	end
	local n = 0
	for _, z in { -0.5, 0.88 } do
		put("SeatBench", 2, 0.2, 0.55, 0, FLOOR + 0.24, z, DARK)
		for _, x in { -0.54, 0.54 } do
			n += 1
			put("SeatBack", 0.92, 1.05, 0.14, x, FLOOR + 0.86, z + 0.34, look.body)
			put("SeatPad", 0.6, 0.8, 0.05, x, FLOOR + 0.8, z + 0.25, DARK, Enum.Material.Fabric)
			local bar = put(
				"LapBar",
				0.8,
				0.08,
				0.08,
				x,
				FLOOR + 0.78,
				z - 0.34,
				look.trim,
				Enum.Material.Metal
			)
			bar:SetAttribute("Seat", n)
			local seat = Instance.new("Seat")
			seat.Name = "Seat_" .. n
			seat.Size = V(0.7, 0.1, 0.5) * SPM
			seat.CFrame = at * off(x, FLOOR + 0.36, z)
			seat.Transparency = 1
			seat.Anchored, seat.CanCollide, seat.CanTouch, seat.CanQuery = true, false, false, false
			seat:SetAttribute("Role", "Coaster")
			seat:SetAttribute("CoasterSeat", n)
			seat.Parent = m
		end
	end
	m.Parent = parent
end

function CoasterBuild.build(district: Instance): (number, string)
	local old = district:FindFirstChild(CoasterBuild.NAME)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = CoasterBuild.NAME
	model.Parent = district
	station(model)
	local pieces = layTrack(model)
	local supports, missed = raise(model)
	for k = 1, Track.TRAINS do
		local train = Instance.new("Model")
		train.Name = "Train_" .. k
		train:SetAttribute("Train", k)
		for i = 1, Track.CARS do
			car(train, i, i == 1, TRAINS[k])
		end
		train.Parent = model
	end
	local parts = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	model:SetAttribute("PartCount", parts)
	return parts,
		string.format("track pieces %d, supports %d (skipped %d spots)", pieces, supports, missed)
end

return CoasterBuild
