--!strict
-- 실내 키트: 교실 + 아파트 공용부(현관 홀/코어).
-- buildClassroom params: width(기본 9), depth(기본 7.2), deskRows(기본 5, 1~8),
--   deskCols(기본 6, 1~8), teacherDesk(기본 true),
--   blackboardWall("north"|"south"|"east"|"west", 기본 "north"), lockerRow(기본 true).
--   책상 1개 = 상판 + 다리 1개 + 의자 1개 = 3파트. 기본 30개 책상 기준 총 108파트.
-- buildAptCore params: width(기본 18), depth(기본 8), floors(기본 5, 1~15),
--   floorHeight(기본 3.0), elevators(기본 2, 1~4), stairs(기본 true), unitsPerFloor(기본 4, 1~8).
-- 단위 m. 전면 개방형(돌하우스) 구조. 파트는 Geometry.box/sign만 사용.
-- furnishShop: 상가 1층 실내(업종 13종 · 배치 9종). 업종 판정은 resolveShopKind (아래 상가 절 참고).

local Geometry = require(script.Parent.Parent.Geometry)
local ShopInteriorRules = require(script.Parent.Parent.Parent.Data.ShopInteriorRules)

local Interior = {}

local COLORS = {
	floor = Color3.fromRGB(206, 198, 180),
	wall = Color3.fromRGB(232, 228, 216),
	board = Color3.fromRGB(44, 110, 73),
	deskTop = Color3.fromRGB(196, 158, 112),
	deskLeg = Color3.fromRGB(120, 124, 130),
	chair = Color3.fromRGB(90, 140, 190),
	locker = Color3.fromRGB(150, 160, 170),
	teacher = Color3.fromRGB(140, 100, 70),
	window = Color3.fromRGB(126, 158, 172),
	body = Color3.fromRGB(214, 206, 188),
	trim = Color3.fromRGB(178, 170, 152),
	elevatorA = Color3.fromRGB(180, 184, 190),
	elevatorB = Color3.fromRGB(150, 120, 80),
	door = Color3.fromRGB(120, 90, 60),
}

local ROOM_H = 3.0
local WALL_T = 0.2

-- 바닥 1 + 벽 4
local function roomShell(parent: Instance, width: number, depth: number)
	Geometry.box({
		name = "Floor",
		size = Vector3.new(width, 0.2, depth),
		position = Vector3.new(0, -0.1, 0),
		color = COLORS.floor,
		parent = parent,
		material = Enum.Material.Concrete,
	})
	local hw = width / 2
	local hd = depth / 2
	local walls = {
		{
			name = "Wall_N",
			size = Vector3.new(width, ROOM_H, WALL_T),
			pos = Vector3.new(0, ROOM_H / 2, -hd),
		},
		{
			name = "Wall_S",
			size = Vector3.new(width, ROOM_H, WALL_T),
			pos = Vector3.new(0, ROOM_H / 2, hd),
		},
		{
			name = "Wall_E",
			size = Vector3.new(WALL_T, ROOM_H, depth),
			pos = Vector3.new(hw, ROOM_H / 2, 0),
		},
		{
			name = "Wall_W",
			size = Vector3.new(WALL_T, ROOM_H, depth),
			pos = Vector3.new(-hw, ROOM_H / 2, 0),
		},
	}
	for _, w in walls do
		Geometry.box({
			name = w.name,
			size = w.size,
			position = w.pos,
			color = COLORS.wall,
			parent = parent,
			material = Enum.Material.Concrete,
		})
	end
end

-- 책상 1세트 = 상판 + 다리 1개 + 의자 1개 (3파트)
local function addDeskSet(
	parent: Instance,
	name: string,
	cx: number,
	cz: number,
	topSize: Vector3,
	chairOff: Vector3
)
	Geometry.box({
		name = name .. "_Top",
		size = topSize,
		position = Vector3.new(cx, 0.72, cz),
		color = COLORS.deskTop,
		parent = parent,
		material = Enum.Material.Wood,
		canCollide = false,
	})
	Geometry.box({
		name = name .. "_Leg",
		size = Vector3.new(math.min(topSize.X, 0.5), 0.69, math.min(topSize.Z, 0.32)),
		position = Vector3.new(cx, 0.345, cz),
		color = COLORS.deskLeg,
		parent = parent,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	Geometry.box({
		name = name .. "_Chair",
		size = Vector3.new(0.42, 0.45, 0.42),
		position = Vector3.new(cx, 0.225, cz) + chairOff,
		color = COLORS.chair,
		parent = parent,
		material = Enum.Material.Plastic,
		canCollide = false,
	})
end

function Interior.buildClassroom(record: any): Model
	local params = record.params
	local width: number = params.width or 9
	local depth: number = params.depth or 7.2
	local rows: number = math.clamp(params.deskRows or 5, 1, 8)
	local cols: number = math.clamp(params.deskCols or 6, 1, 8)
	local doTeacher: boolean = if params.teacherDesk == nil then true else params.teacherDesk
	local doLockers: boolean = if params.lockerRow == nil then true else params.lockerRow
	local wall: string = params.blackboardWall or "north"
	if wall ~= "north" and wall ~= "south" and wall ~= "east" and wall ~= "west" then
		wall = "north"
	end

	local model = Instance.new("Model")
	model.Name = params.name or record.name or "Classroom"

	roomShell(model, width, depth)

	local hw = width / 2
	local hd = depth / 2
	local alongX = wall == "north" or wall == "south"
	-- 칠판 벽에서 실내 쪽 방향(+1/-1)
	local toward: number = if wall == "north" or wall == "west" then 1 else -1
	local front = 0
	if wall == "north" then
		front = -hd
	elseif wall == "south" then
		front = hd
	elseif wall == "west" then
		front = -hw
	else
		front = hw
	end
	local back = -front

	-- 칠판
	if alongX then
		Geometry.box({
			name = "Blackboard",
			size = Vector3.new(4.0, 1.2, 0.1),
			position = Vector3.new(0, 1.6, front + toward * 0.25),
			color = COLORS.board,
			parent = model,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
		})
	else
		Geometry.box({
			name = "Blackboard",
			size = Vector3.new(0.1, 1.2, 4.0),
			position = Vector3.new(front + toward * 0.25, 1.6, 0),
			color = COLORS.board,
			parent = model,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
		})
	end

	-- 교탁 (상판 + 다리)
	if doTeacher then
		local tx = if alongX then 0 else front + toward * 1.6
		local tz = if alongX then front + toward * 1.6 else 0
		Geometry.box({
			name = "TeacherDesk_Top",
			size = Vector3.new(1.2, 0.08, 0.6),
			position = Vector3.new(tx, 0.74, tz),
			color = COLORS.teacher,
			parent = model,
			material = Enum.Material.Wood,
			canCollide = false,
		})
		Geometry.box({
			name = "TeacherDesk_Leg",
			size = Vector3.new(1.0, 0.7, 0.4),
			position = Vector3.new(tx, 0.35, tz),
			color = COLORS.deskLeg,
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
	end

	-- 학생 책상 그리드 (칠판을 바라보도록 배치)
	if alongX then
		local zStart = front + toward * 2.6
		local zEnd = back - toward * 1.2
		local usableX = width - 2.0
		for r = 1, rows do
			local z = if rows == 1
				then (zStart + zEnd) / 2
				else zStart + (zEnd - zStart) * (r - 1) / (rows - 1)
			for c = 1, cols do
				local x = -usableX / 2 + usableX * (c - 0.5) / cols
				addDeskSet(
					model,
					string.format("Desk_R%d_C%d", r, c),
					x,
					z,
					Vector3.new(0.6, 0.06, 0.45),
					Vector3.new(0, 0, -toward * 0.6)
				)
			end
		end
	else
		local xStart = front + toward * 2.6
		local xEnd = back - toward * 1.2
		local usableZ = depth - 2.0
		for r = 1, rows do
			local x = if rows == 1
				then (xStart + xEnd) / 2
				else xStart + (xEnd - xStart) * (r - 1) / (rows - 1)
			for c = 1, cols do
				local z = -usableZ / 2 + usableZ * (c - 0.5) / cols
				addDeskSet(
					model,
					string.format("Desk_R%d_C%d", r, c),
					x,
					z,
					Vector3.new(0.45, 0.06, 0.6),
					Vector3.new(-toward * 0.6, 0, 0)
				)
			end
		end
	end

	-- 뒷벽 사물함 1열
	if doLockers then
		if alongX then
			local usableX = width - 2.0
			for i = 1, cols do
				local x = -usableX / 2 + usableX * (i - 0.5) / cols
				Geometry.box({
					name = string.format("Locker_%d", i),
					size = Vector3.new(0.6, 1.8, 0.4),
					position = Vector3.new(x, 0.9, back - toward * 0.35),
					color = COLORS.locker,
					parent = model,
					material = Enum.Material.Metal,
					canCollide = false,
				})
			end
		else
			local usableZ = depth - 2.0
			for i = 1, cols do
				local z = -usableZ / 2 + usableZ * (i - 0.5) / cols
				Geometry.box({
					name = string.format("Locker_%d", i),
					size = Vector3.new(0.4, 1.8, 0.6),
					position = Vector3.new(back - toward * 0.35, 0.9, z),
					color = COLORS.locker,
					parent = model,
					material = Enum.Material.Metal,
					canCollide = false,
				})
			end
		end
	end

	-- 창호 (칠판 반대편 벽)
	local winFacing: "south" | "north" = if wall == "south" then "north" else "south"
	Geometry.windowGrid(model, {
		name = "Win",
		centerX = 0,
		fz = if winFacing == "south" then hd else -hd,
		facing = winFacing,
		width = width,
		floors = 1,
		floorHeight = ROOM_H,
		baseY = 0,
		columns = 4,
		windowWidth = 1.4,
		windowHeight = 1.2,
		color = COLORS.window,
	})

	model:SetAttribute("blockId", record.id)
	model:SetAttribute("verified", record.verified == true)

	return model
end

function Interior.buildAptCore(record: any): Model
	local params = record.params
	local width: number = params.width or 18
	local depth: number = params.depth or 8
	local floors: number = math.clamp(params.floors or 5, 1, 15)
	local floorHeight: number = params.floorHeight or 3.0
	local elevators: number = math.clamp(params.elevators or 2, 1, 4)
	local doStairs: boolean = if params.stairs == nil then true else params.stairs
	local units: number = math.clamp(params.unitsPerFloor or 4, 1, 8)

	local height = floors * floorHeight
	local model = Instance.new("Model")
	model.Name = params.name or record.name or "AptCore"

	local hw = width / 2
	local hd = depth / 2

	-- 뒷벽 + 측벽 + 지붕 (전면 개방)
	Geometry.box({
		name = "BackWall",
		size = Vector3.new(width, height, 0.25),
		position = Vector3.new(0, height / 2, -hd),
		color = COLORS.body,
		parent = model,
		material = Enum.Material.Concrete,
	})
	for _, sx in { 1, -1 } do
		Geometry.box({
			name = "SideWall",
			size = Vector3.new(0.25, height, depth),
			position = Vector3.new(sx * (hw - 0.125), height / 2, 0),
			color = COLORS.body,
			parent = model,
			material = Enum.Material.Concrete,
		})
	end
	Geometry.box({
		name = "Roof",
		size = Vector3.new(width, 0.2, depth),
		position = Vector3.new(0, height + 0.1, 0),
		color = COLORS.trim,
		parent = model,
		material = Enum.Material.Concrete,
	})

	-- 엘리베이터 샤프트 + 문(색 구분)
	for i = 1, elevators do
		local x = -hw + 1.5 + (i - 1) * 2.4
		Geometry.box({
			name = string.format("Elevator_%d", i),
			size = Vector3.new(2.0, height, 2.0),
			position = Vector3.new(x, height / 2, -hd + 1.25),
			color = COLORS.trim,
			parent = model,
			material = Enum.Material.Concrete,
		})
		Geometry.box({
			name = string.format("ElevatorDoor_%d", i),
			size = Vector3.new(1.4, 2.2, 0.12),
			position = Vector3.new(x, 1.1, -hd + 2.31),
			color = if i % 2 == 1 then COLORS.elevatorA else COLORS.elevatorB,
			parent = model,
			material = Enum.Material.Metal,
		})
	end

	-- 층별 구조 + 복도 + 현관문
	for f = 1, floors do
		local y = (f - 1) * floorHeight
		Geometry.box({
			name = string.format("Slab_%d", f),
			size = Vector3.new(width, 0.2, depth),
			position = Vector3.new(0, y - 0.1, 0),
			color = COLORS.floor,
			parent = model,
			material = Enum.Material.Concrete,
		})
		-- 계단참 (단순 박스)
		if doStairs then
			Geometry.box({
				name = string.format("Stair_%d", f),
				size = Vector3.new(3.0, 0.15, 2.0),
				position = Vector3.new(hw - 2.0, y + 0.075, -hd + 1.25),
				color = COLORS.trim,
				parent = model,
				material = Enum.Material.Concrete,
			})
		end
		-- 복도 칸막이벽 + 바닥 마감
		Geometry.box({
			name = string.format("CorridorWall_%d", f),
			size = Vector3.new(width - 1.0, 2.6, 0.15),
			position = Vector3.new(0, y + 1.3, hd - 2.05),
			color = COLORS.wall,
			parent = model,
			material = Enum.Material.Concrete,
		})
		Geometry.box({
			name = string.format("Corridor_%d", f),
			size = Vector3.new(width - 1.0, 0.06, 1.6),
			position = Vector3.new(0, y + 0.03, hd - 1.0),
			color = COLORS.trim,
			parent = model,
			material = Enum.Material.Concrete,
		})
		-- 현관문 (얇은 박스)
		local spanX = math.max(width - 8.0, units * 1.5)
		for u = 1, units do
			local x = -spanX / 2 + spanX * (u - 0.5) / units
			Geometry.box({
				name = string.format("Door_%d_%d", f, u),
				size = Vector3.new(1.0, 2.1, 0.12),
				position = Vector3.new(x, y + 1.05, hd - 1.9),
				color = COLORS.door,
				parent = model,
				material = Enum.Material.Wood,
			})
		end
	end

	-- 1층 안내데스크 + 층 표시 간판 1개
	Geometry.box({
		name = "LobbyDesk",
		size = Vector3.new(2.0, 1.0, 0.7),
		position = Vector3.new(0, 0.5, 0.5),
		color = COLORS.trim,
		parent = model,
		material = Enum.Material.Wood,
		canCollide = false,
	})
	Geometry.sign(model, {
		name = "FloorSign",
		size = Vector3.new(3.0, 1.0, 0.2),
		position = Vector3.new(0, 2.0, -hd + 0.35),
		text = "1F LOBBY",
		textColor = Color3.fromRGB(255, 255, 255),
		backgroundColor = Color3.fromRGB(46, 74, 110),
	})

	model:SetAttribute("blockId", record.id)
	model:SetAttribute("verified", record.verified == true)

	return model
end

-- ── 상가 1층 실내 (Shophouse) ─────────────────────────────────────────────
-- 업종은 resolveShopKind 가 정한다: 로드뷰 팩트(params.interior) → 간판 문구 키워드(Data/ShopInteriorRules).
-- 맞는 규칙이 없으면 nil(실내 없음) — 모르는 업종을 지어내지 않는다.
-- 유리 너머로 관측된 요소(강남분식 노란 메뉴 포스터 등)는 관측대로, 보이지 않는 안쪽은 업종 표준 배치로 채운다.
-- 문구·로고 이미지는 넣지 않는다.
-- 파트 예산(상가당): 공통 6(바닥·내벽 3·천장·조명) + 업종 가구 6~22.
-- 실내 파트는 그림자를 끈다(해 그림자가 거의 안 들고, 조명은 그림자 없는 SurfaceLight 하나).
-- 좌표: u = 정면 폭 방향(ox 기준), v = 정면 안쪽 벽면에서 안쪽으로의 거리, y = 바닥에서 높이. 단위 m.

local SHOP_KINDS: { [string]: boolean } = {
	snack = true,
	restaurant = true,
	cafe = true,
	mart = true,
	pharmacy = true,
	boutique = true,
	salon = true,
	laundry = true,
	office = true,
	clinic = true,
	academy = true,
	music = true,
	gym = true,
}
Interior.SHOP_KINDS = SHOP_KINDS

local function classifyShopText(text: string): string?
	local lower = string.lower(text)
	for _, rule in ShopInteriorRules do
		for _, keyword in rule.keywords do
			if string.find(lower, keyword, 1, true) then
				return rule.kind
			end
		end
	end
	return nil
end

-- explicit: 로드뷰 팩트 interior(업종 이름, 또는 "none" = 실내 없음). 있으면 키워드 판정보다 우선한다.
-- 그다음 대표 간판(signText) → 1층 다중 점포 간판(shopSigns) 순으로 판정한다.
-- 대표 간판이 건물명·학교 등("none")이면 실내를 만들지 않고, 다른 간판의 "none" 은 건너뛴다.
function Interior.resolveShopKind(explicit: any, signText: string?, shopSigns: any): string?
	if type(explicit) == "string" then
		return if SHOP_KINDS[explicit] then explicit else nil
	end
	local texts: { string } = {}
	if type(signText) == "string" and signText ~= "" then
		table.insert(texts, signText)
	end
	if type(shopSigns) == "table" then
		for _, s in shopSigns do
			if type(s) == "string" and s ~= "" and s ~= signText then
				table.insert(texts, s)
			end
		end
	end
	for i, text in texts do
		local kind = classifyShopText(text)
		if kind == "none" then
			if i == 1 then
				return nil
			end
		elseif kind ~= nil then
			return kind
		end
	end
	return nil
end

export type ShopInteriorOpts = {
	kind: string,
	ox: number,
	oz: number,
	width: number,
	depth: number,
	height: number, -- 1층 바닥~천장
	dir: number, -- 정면이 +Z(남)면 1, -Z(북)면 -1
	wallT: number,
	doorU: number, -- 출입문 중심 u
	doorW: number,
}

type ShopPalette = {
	wall: Color3,
	floor: Color3,
	floorMat: Enum.Material,
	counter: Color3,
	table: Color3,
	seat: Color3,
	goods: Color3,
	light: Color3,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local SHOP_PALETTE: { [string]: ShopPalette } = {
	snack = {
		wall = rgb(238, 230, 212),
		floor = rgb(150, 148, 142),
		floorMat = Enum.Material.Slate,
		counter = rgb(196, 200, 204),
		table = rgb(226, 222, 214),
		seat = rgb(196, 52, 46),
		goods = rgb(236, 206, 64),
		light = rgb(255, 246, 228),
	},
	restaurant = {
		wall = rgb(232, 222, 204),
		floor = rgb(128, 104, 82),
		floorMat = Enum.Material.WoodPlanks,
		counter = rgb(176, 180, 184),
		table = rgb(120, 86, 58),
		seat = rgb(70, 52, 40),
		goods = rgb(210, 120, 60),
		light = rgb(255, 232, 196),
	},
	cafe = {
		wall = rgb(244, 243, 240),
		floor = rgb(164, 128, 92),
		floorMat = Enum.Material.WoodPlanks,
		counter = rgb(236, 236, 232),
		table = rgb(150, 112, 78),
		seat = rgb(62, 64, 68),
		goods = rgb(200, 150, 100),
		light = rgb(255, 226, 180),
	},
	mart = {
		wall = rgb(242, 244, 246),
		floor = rgb(214, 214, 210),
		floorMat = Enum.Material.Marble,
		counter = rgb(70, 110, 170),
		table = rgb(200, 204, 210),
		seat = rgb(90, 94, 100),
		goods = rgb(214, 96, 64),
		light = rgb(240, 248, 255),
	},
	pharmacy = {
		wall = rgb(246, 248, 246),
		floor = rgb(220, 222, 218),
		floorMat = Enum.Material.Marble,
		counter = rgb(60, 150, 110),
		table = rgb(232, 236, 234),
		seat = rgb(120, 124, 128),
		goods = rgb(120, 180, 150),
		light = rgb(244, 250, 255),
	},
	boutique = {
		wall = rgb(240, 236, 230),
		floor = rgb(190, 180, 166),
		floorMat = Enum.Material.WoodPlanks,
		counter = rgb(60, 60, 64),
		table = rgb(226, 220, 210),
		seat = rgb(60, 60, 64),
		goods = rgb(170, 120, 150),
		light = rgb(255, 240, 220),
	},
	salon = {
		wall = rgb(246, 242, 240),
		floor = rgb(52, 52, 56),
		floorMat = Enum.Material.Marble,
		counter = rgb(236, 232, 228),
		table = rgb(200, 196, 192),
		seat = rgb(36, 36, 40),
		goods = rgb(220, 180, 190),
		light = rgb(255, 244, 236),
	},
	laundry = {
		wall = rgb(236, 240, 244),
		floor = rgb(176, 180, 184),
		floorMat = Enum.Material.Slate,
		counter = rgb(90, 120, 150),
		table = rgb(230, 232, 236),
		seat = rgb(200, 204, 210),
		goods = rgb(226, 230, 236),
		light = rgb(240, 246, 255),
	},
	office = {
		wall = rgb(238, 238, 234),
		floor = rgb(132, 132, 136),
		floorMat = Enum.Material.Fabric,
		counter = rgb(110, 90, 70),
		table = rgb(200, 190, 176),
		seat = rgb(50, 54, 60),
		goods = rgb(232, 232, 228),
		light = rgb(246, 248, 255),
	},
	clinic = {
		wall = rgb(244, 248, 250),
		floor = rgb(214, 220, 222),
		floorMat = Enum.Material.Marble,
		counter = rgb(120, 170, 200),
		table = rgb(236, 240, 242),
		seat = rgb(90, 150, 180),
		goods = rgb(236, 240, 242),
		light = rgb(244, 250, 255),
	},
	academy = {
		wall = rgb(240, 242, 236),
		floor = rgb(176, 150, 116),
		floorMat = Enum.Material.WoodPlanks,
		counter = rgb(140, 100, 70),
		table = rgb(214, 196, 160),
		seat = rgb(70, 110, 160),
		goods = rgb(244, 246, 246),
		light = rgb(246, 250, 255),
	},
	music = {
		wall = rgb(244, 240, 232),
		floor = rgb(150, 112, 80),
		floorMat = Enum.Material.WoodPlanks,
		counter = rgb(24, 24, 26),
		table = rgb(236, 232, 224),
		seat = rgb(30, 30, 32),
		goods = rgb(240, 240, 236),
		light = rgb(255, 240, 214),
	},
	gym = {
		wall = rgb(236, 236, 232),
		floor = rgb(150, 130, 100),
		floorMat = Enum.Material.WoodPlanks,
		counter = rgb(36, 82, 160),
		table = rgb(196, 44, 44),
		seat = rgb(120, 90, 64),
		goods = rgb(236, 236, 230),
		light = rgb(246, 250, 255),
	},
}

-- 가구·진열은 외관(Landmarks)이 끝난 뒤 Build/Interior/ShopFit 이 실제 출입문 자리에 맞춰 넣는다.
function Interior.furnishShop(parent: Instance, o: ShopInteriorOpts): number
	local pal = SHOP_PALETTE[o.kind] or SHOP_PALETTE.snack
	local W = o.width - 2 * o.wallT
	local D = o.depth - 2 * o.wallT
	local H = o.height
	local frontInnerZ = o.oz + o.dir * (o.depth / 2 - o.wallT)
	local count = 0

	local function put(
		name: string,
		size: Vector3,
		u: number,
		y: number,
		v: number,
		color: Color3,
		material: Enum.Material?,
		collide: boolean?
	): Part
		count += 1
		return Geometry.box({
			name = name,
			size = size,
			position = Vector3.new(o.ox + u, y, frontInnerZ - o.dir * v),
			color = color,
			parent = parent,
			material = material,
			canCollide = if collide == nil then true else collide,
			castShadow = false,
		})
	end

	-- 공통: 바닥 마감 + 내벽 라이닝(외벽 재질이 실내에 그대로 보이지 않도록) + 천장 + 조명 1
	local plastic = Enum.Material.SmoothPlastic
	put("ShopFloor", Vector3.new(W, 0.04, D), 0, 0.02, D / 2, pal.floor, pal.floorMat)
	put("ShopLiningBack", Vector3.new(W, H, 0.03), 0, H / 2, D - 0.015, pal.wall, plastic, false)
	for _, s in { -1, 1 } do
		local liningName = if s < 0 then "ShopLiningL" else "ShopLiningR"
		put(
			liningName,
			Vector3.new(0.03, H, D),
			s * (W / 2 - 0.015),
			H / 2,
			D / 2,
			pal.wall,
			plastic,
			false
		)
	end
	put("ShopCeiling", Vector3.new(W, 0.03, D), 0, H - 0.015, D / 2, pal.wall, plastic, false)
	local panel = put(
		"CeilingLight",
		Vector3.new(math.clamp(W * 0.5, 0.8, 3.0), 0.05, 0.4),
		0,
		H - 0.04,
		D * 0.45,
		pal.light,
		Enum.Material.Neon,
		false
	)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Color = pal.light
	light.Brightness = 1.5
	light.Range = math.clamp(math.max(W, D) * 2.8, 12, 40) -- 스터드
	light.Angle = 120
	light.Shadows = false
	light.Parent = panel
	return count
end

return Interior
