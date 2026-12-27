--!strict
-- 가게 안 배치: 업종마다 실제 한국 가게의 동선대로 ShopProps 를 놓는다.
--
-- - 외관(Landmarks)이 끝난 뒤에 돌린다. 방 크기는 ShopFloor, 출입문은 ShopPlan.resolveDoor 로 읽는다.
-- - 방 좌표: u = 가로(가운데 0), v = 정면에서 안쪽으로, 단위 m. yaw 0 이면 물건 정면이 출입문 쪽을 본다.
-- - 미션이 쓰는 자리는 Station 속성을 가진 보이지 않는 파트로 남긴다.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local ShopPlan = require(script.Parent.ShopPlan)
local SchoolRooms = require(script.Parent.SchoolRooms)
local ShopProps = require(script.Parent.ShopProps)

local ShopFit = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB
local PI = math.pi

type Line = { text: string, color: Color3?, y: number, h: number, x: number?, w: number? }
type Room = {
	W: number,
	D: number,
	H: number,
	door: number, -- 출입문 중심 u
	s: number, -- 출입문에서 먼 쪽(+1 / -1)
	far: number, -- 먼 쪽 벽 u
	near: number, -- 출입문 쪽 벽 u
	words: string, -- 간판 글자 전부
	folder: Folder,
	put: (string, number, number, number?) -> (),
	car: (Vehicles.VehicleKind, number, number, number) -> (),
	board: (number, number, number, number, number, number, Color3, { Line }) -> Part,
	hang: (number, number, number) -> (),
	part: (string, Vector3, number, number, number, number, Color3) -> Part,
	putAt: (string, number, number, number, number?) -> (),
	wall: (number, number, number, number, number, Color3) -> Part,
	station: (string, number, number, number, string?) -> Part,
	-- 사람이 설(clerk·stand) 또는 앉을(sit) 자리. 손님·점원은 클라이언트가 가까운 가게에만 세운다
	person: (string, number, number, number, string?) -> (),
}

-- 물건 정면(-Z)이 u 의 dir 쪽을 보게 하는 각도
local function faceU(dir: number): number
	return -dir * PI / 2
end

local WHITE, INK = rgb(248, 248, 244), rgb(36, 38, 42)

-- ── 차림표 ─────────────────────────────────────────────────

local MENUS: { { any } } = {
	{
		{
			"갈비",
			"고기",
			"구이",
			"삼겹",
			"푸줏간",
			"한우",
			"막창",
			"곱창",
			"숯불",
			"정육",
		},
		{
			"삼겹살",
			"목살",
			"한우 등심",
			"돼지갈비",
			"된장찌개",
			"비빔냉면",
			"공기밥",
		},
		"setGrill",
	},
	{
		{ "횟집", "회", "초밥", "수산", "해물", "아구", "복어" },
		{ "모둠회", "광어회", "물회", "매운탕", "회덮밥", "해물탕", "공기밥" },
		"setMeal",
	},
	{
		{ "치킨", "통닭", "닭강정" },
		{
			"후라이드",
			"양념치킨",
			"간장치킨",
			"반반",
			"똥집튀김",
			"감자튀김",
			"치킨무",
		},
		"setSnack",
	},
	{
		{ "중국", "반점", "짜장", "짬뽕", "마라" },
		{ "짜장면", "짬뽕", "탕수육", "볶음밥", "군만두", "잡채밥", "깐풍기" },
		"setMeal",
	},
	{
		{ "국밥", "해장", "순대", "곰탕", "설렁", "찌개", "부대" },
		{
			"돼지국밥",
			"순대국밥",
			"내장탕",
			"수육",
			"부대찌개",
			"김치찌개",
			"공기밥",
		},
		"setMeal",
	},
	{
		{ "닭", "백숙", "찜닭", "오리" },
		{
			"안동찜닭",
			"오리백숙",
			"닭볶음탕",
			"삼계탕",
			"오리불고기",
			"도토리묵",
			"공기밥",
		},
		"setMeal",
	},
	{
		{ "피자", "파스타", "레스토랑", "돈까스" },
		{
			"페퍼로니 피자",
			"고구마 피자",
			"크림 파스타",
			"돈까스",
			"샐러드",
			"오븐 스파게티",
			"탄산음료",
		},
		"setMeal",
	},
	{
		{ "국수", "칼국수", "냉면", "면옥", "손만두" },
		{
			"잔치국수",
			"비빔국수",
			"손칼국수",
			"물냉면",
			"왕만두",
			"수육",
			"콩국수",
		},
		"setMeal",
	},
}
local HOME = {
	"된장찌개",
	"김치찌개",
	"제육볶음",
	"고등어구이",
	"비빔밥",
	"안동간고등어",
	"계란말이",
}
local SNACK = { "떡볶이", "순대", "모둠튀김", "어묵", "김밥", "라면", "쫄면" }
local COFFEE = {
	"아메리카노",
	"카페라떼",
	"바닐라라떼",
	"카푸치노",
	"카페모카",
	"자몽에이드",
	"레몬차",
}

local function menuFor(words: string): ({ string }, string)
	for _, m in MENUS do
		for _, w in m[1] do
			if string.find(words, w, 1, true) then
				return m[2], m[3]
			end
		end
	end
	return HOME, "setMeal"
end

local function menuBoard(
	c: Room,
	title: string,
	items: { string },
	u: number,
	v: number,
	yaw: number,
	y: number,
	dark: boolean
)
	local bg = if dark then rgb(34, 36, 38) else rgb(250, 246, 232)
	local ink = if dark then WHITE else rgb(70, 40, 24)
	local lines: { Line } = {
		{
			text = title,
			color = if dark then rgb(240, 200, 110) else rgb(176, 40, 32),
			y = 0.13,
			h = 0.2,
		},
	}
	for i, t in items do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		table.insert(lines, {
			text = t,
			color = ink,
			y = 0.36 + row * 0.175,
			h = 0.165,
			x = 0.27 + col * 0.46,
			w = 0.42,
		})
	end
	c.board(u, y, v, yaw, 2.2, 1.0, bg, lines)
end

-- ── 업종별 배치 ────────────────────────────────────────────

local AISLES = {
	"과자 · 라면",
	"음료 · 커피",
	"생활용품",
	"조미료 · 통조림",
	"빵 · 간식",
}

local function mart(c: Room)
	local n = math.floor((c.W - 0.2) / 0.82)
	for i = 1, n do
		c.put("cooler" .. (i % 3 + 1), (i - (n + 1) / 2) * 0.82, c.D - 0.42)
	end
	c.station("cooler", 0, 1.1, c.D - 1.0, "Fridge")
	c.person("stand", 1.2, c.D - 1.35, PI, "pupil")
	local span = math.abs(c.far - c.door)
	-- 계산대: 점원이 창을 등지고 가게 안을 본다
	local counterU = c.door + c.s * 2.35
	if span > 3.9 then
		c.put("martCounter", counterU, 1.5, PI)
		c.station("counter", counterU, 1.1, 1.5, "Checkout")
		c.person("clerk", counterU, 0.85, PI, "shopkeeper")
	else
		c.put("cashier", c.far - c.s * 0.8, 1.9, faceU(-c.s))
		c.station("counter", c.far - c.s * 0.8, 1.1, 1.9, "Checkout")
		c.person("clerk", c.far - c.s * 0.3, 1.9, faceU(-c.s), "shopkeeper")
	end
	if span > 7 then
		c.put("ramenBar", c.far - c.s * 1.1, 0.42, PI)
		c.put("iceChest", c.far - c.s * 2.8, 0.5, PI)
	end
	-- 옆벽: 문 쪽은 도시락 진열장과 벽 선반, 먼 쪽은 벽 선반
	local nearGap = math.abs(c.door - c.near)
	local v = 3.2
	while v < c.D - 1.5 do
		if v < 4.6 and c.D > 6 then
			c.put("openCase", c.near + c.s * 0.4, v + 0.15, faceU(c.s))
			v += 1.6
		else
			c.put("wallShelf", c.near + c.s * 0.24, v, faceU(c.s))
			v += 1.22
		end
	end
	v = if span > 5 then 3.9 else 3.2
	while v < c.D - 1.4 do
		c.put("wallShelf", c.far - c.s * 0.24, v, faceU(-c.s))
		v += 1.22
	end
	if nearGap > 2 and c.D > 6 then
		c.put("produce", c.near + c.s * 0.48, 1.6, faceU(c.s))
		c.put("basketStack", c.near + c.s * 0.35, 0.4, faceU(c.s))
	elseif nearGap > 1.3 then
		c.put("basketStack", c.near + c.s * 0.35, 0.8, faceU(c.s))
	end
	-- 가운데 진열대: 앞뒤로 긴 줄
	local v0, v1 = 4.1, c.D - 1.9
	local per = math.floor((v1 - v0) / 1.2)
	local a, b = c.near + c.s * 1.95, c.far - c.s * 1.5
	local rows = math.floor(math.abs(b - a) / 1.7) + 1
	local id = 0
	if per >= 1 and (b - a) * c.s > -0.2 then
		for r = 0, rows - 1 do
			local u = if rows == 1 then (a + b) / 2 else a + (b - a) * r / (rows - 1)
			for i = 0, per - 1 do
				c.put("gondola" .. ((r + i) % 3 + 1), u, v0 + 0.6 + i * 1.2, faceU(1))
			end
			c.put("endCap" .. (r % 3 + 1), u, v0 - 0.2)
			if per >= 2 then
				local sign = AISLES[r % #AISLES + 1]
				c.board(u, c.H - 0.75, v0 + 0.9, 0, 1.1, 0.36, rgb(36, 96, 66), {
					{
						text = tostring(r + 1),
						color = rgb(248, 214, 92),
						x = 0.13,
						w = 0.2,
						y = 0.5,
						h = 0.8,
					},
					{ text = sign, color = WHITE, x = 0.6, w = 0.7, y = 0.5, h = 0.6 },
				})
				for _, du in { -0.45, 0.45 } do
					c.hang(u + du, v0 + 0.9, c.H - 0.4)
				end
			end
			id += 1
			if id <= 4 then
				c.station("shelf" .. id, u + 0.6, 0.9, v0 + 0.6)
				if id <= 2 and rows > 1 then
					c.person(
						"stand",
						u + 0.72,
						v0 + 1.5,
						faceU(-1),
						if id == 1 then "parent" else "elder"
					)
				end
			end
		end
	end
	c.put("boxStack", c.far - c.s * 0.75, 3.1, faceU(-c.s))
	c.station("stock", c.far - c.s * 0.75, 0.6, 3.1)
	c.board(counterU, 2.1, 0.75, PI, 1.8, 0.42, rgb(42, 92, 168), {
		{ text = "계 산 대", color = WHITE, y = 0.5, h = 0.66 },
	})
end

local function eatery(c: Room)
	local snack = c.words:find("분식", 1, true) ~= nil or c.words:find("김밥", 1, true) ~= nil
	local items, set = menuFor(c.words)
	if snack then
		items, set = SNACK, "setSnack"
	end
	local deep = c.D > 6
	local kv = c.D - (if deep then 2.55 else 2.1) -- 배식대 자리
	-- 주방: 뒷벽을 따라 냉장고·화구·조리대·개수대
	local u, stop = c.far - c.s * 0.75, c.near + c.s * 0.7
	local row = { { "steelFridge", 1.35 }, { "range", 1.6 }, { "prepTable", 1.5 }, { "sink", 1.3 } }
	if snack then
		row[3] = { "fryer", 1.9 }
	end
	local edge = c.far - c.s * 0.05
	for _, it in row do
		local w = it[2] :: number
		if (edge - c.s * w - stop) * c.s < 0 then
			break
		end
		u = edge - c.s * w / 2
		c.put(it[1] :: string, u, c.D - 0.42)
		if it[1] == "range" then
			c.put("kitchenHood", u, c.D - 0.5)
			c.station("stove", u, 1.0, c.D - 0.95)
			c.person("clerk", u, c.D - 1.15, PI, "shopkeeper")
		elseif it[1] == "sink" then
			c.station("sink", u, 0.9, c.D - 0.9)
		end
		edge -= c.s * w
	end
	-- 배식대는 먼 쪽 벽부터, 문 쪽은 주방 출입구로 비운다
	local n = math.clamp(math.floor((c.W - 1.4) / 2.46), 1, 3)
	for i = 1, n do
		c.put("passCounter", c.far - c.s * (1.25 + (i - 1) * 2.46), kv)
	end
	c.station("pass", c.far - c.s * 1.25, 1.1, kv)
	menuBoard(
		c,
		"차 림 표",
		items,
		c.far - c.s * (n * 2.46 / 2),
		kv - 0.09,
		0,
		math.min(2.1, c.H - 1.05),
		snack
	)
	c.wall(c.far, c.far - c.s * n * 2.46, kv, math.min(2.05, c.H - 1.1), c.H, rgb(150, 108, 72))
	-- 계산대, 정수기, 화분
	local span = math.abs(c.far - c.door)
	c.put("cashier", c.door + c.s * 1.75, 0.95, faceU(-c.s))
	c.station("counter", c.door + c.s * 1.75, 1.1, 0.95, "Counter")
	c.person("clerk", c.door + c.s * 2.45, 0.95, faceU(-c.s), "shopkeeper")
	if span > 4 then
		c.put("waterStation", c.far - c.s * 0.25, 0.75, faceU(-c.s))
	end
	if math.abs(c.door - c.near) > 1.3 then
		c.put("plant", c.near + c.s * 0.35, 0.4)
	end
	-- 식탁
	local cols = math.max(1, math.floor((c.W - 0.7) / 2.0))
	local v0, v1 = 2.75, kv - 1.55
	local rows = math.floor((v1 - v0) / 1.95) + 1
	local id = 0
	for r = 0, rows - 1 do
		for i = 1, cols do
			local tu = -c.W / 2 + 0.35 + (c.W - 0.7) * (i - 0.5) / cols
			local tv = if rows == 1 then (v0 + v1) / 2 else v0 + (v1 - v0) * r / (rows - 1)
			if math.abs(tu - c.door) > 1.5 or tv > 3.9 then
				c.put(set, tu, tv)
				if set == "setGrill" then
					c.put("hoodPipe", tu, tv)
				end
				id += 1
				if id <= 8 then
					c.station("table" .. id, tu, 0.95, tv)
				end
				if id <= 2 then
					c.station("seat", tu - 0.3, 0.45, tv + 0.56, "CafeChair")
				end
				if id % 2 == 0 and id <= 8 then
					local role = if id % 4 == 0 then "elder" else "parent"
					c.person("sit", tu + 0.3, tv + 0.56, 0, role)
					c.person("sit", tu + 0.3, tv - 0.56, PI, if snack then "pupil" else "parent")
				end
			end
		end
	end
	c.board(c.near + c.s * 0.03, 1.5, c.D * 0.45, faceU(c.s), 0.9, 0.5, rgb(250, 250, 246), {
		{ text = "물은 셀프입니다", color = rgb(30, 90, 140), y = 0.32, h = 0.26 },
		{ text = "수저는 식탁 서랍에 있습니다", y = 0.7, h = 0.17 },
	})
end

local function cafe(c: Room)
	local barU = c.far - c.s * 1.6
	c.put("cafeBack", barU, c.D - 0.32)
	c.put("cafeBar", barU, c.D - 1.75)
	c.station("counter", barU, 1.2, c.D - 1.75, "BarCounter")
	c.station("machine", barU, 1.2, c.D - 0.75)
	c.person("clerk", barU + c.s * 0.5, c.D - 1.05, 0, "shopkeeper")
	for i = -1, 1 do
		c.put("pendant", barU + i * 0.9, c.D - 1.75)
	end
	if c.W > 5.4 then
		menuBoard(c, "COFFEE & TEA", COFFEE, barU - c.s * 2.65, c.D - 0.06, 0, 1.45, true)
		c.put("bookcase", c.near + c.s * 0.2, c.D - 1.2, faceU(c.s))
	end
	c.put("plant", c.far - c.s * 0.4, 0.45)
	if math.abs(c.door - c.near) > 1.3 then
		c.put("plant", c.near + c.s * 0.35, 0.4)
	end
	local id = 0
	local v = 2.5
	while v < c.D - 3.2 do
		c.put("sofa", c.far - c.s * 0.45, v, faceU(-c.s))
		c.put("cafeTable", c.far - c.s * 1.25, v)
		v += 2.1
	end
	local cols = math.max(1, math.floor((c.W - 2.6) / 1.9))
	for r = 0, math.max(0, math.floor((c.D - 5.4) / 2.1)) do
		for i = 1, cols do
			local tu = c.near + c.s * (0.5 + (c.W - 2.6) * (i - 0.5) / cols)
			local tv = 2.1 + r * 2.1
			if math.abs(tu - c.door) > 1.1 or tv > 3.4 then
				c.put("setCafe", tu, tv)
				id += 1
				if id <= 6 then
					c.station("table" .. id, tu, 0.95, tv)
				end
				if id <= 2 then
					c.station("seat", tu, 0.45, tv + 0.62, "CafeChair")
				end
				if id % 2 == 0 and id <= 6 then
					c.person("sit", tu, tv + 0.62, 0)
					c.person("sit", tu, tv - 0.62, PI)
				end
			end
		end
	end
end

local function clinic(c: Room)
	local cv = math.max(3.4, c.D * 0.44)
	local mid = c.far - c.s * math.min(2.0, c.W * 0.3)
	c.put("reception", mid, cv)
	c.station("counter", mid, 1.1, cv, "ReceptionCounter")
	c.person("clerk", mid, cv + 0.62, 0, "shopkeeper")
	c.person("sit", mid + 0.55, 1.5, PI, "elder")
	c.board(mid, 2.15, cv + 0.75, 0, 1.6, 0.42, rgb(74, 146, 178), {
		{ text = "접수 · 수납", color = WHITE, y = 0.5, h = 0.6 },
	})
	local v = 1.5
	while v < cv - 1.3 do
		c.put("waitBench", mid, v, PI)
		v += 1.1
	end
	c.station("seat", mid, 0.45, 1.5, "WaitingSofa")
	if c.W > 8 then
		c.put("waitBench", mid - c.s * 2.2, 1.5, PI)
		c.put("wallShelf", c.near + c.s * 0.24, cv - 1.4, faceU(c.s))
	end
	c.put("waterStation", c.far - c.s * 0.25, 0.8, faceU(-c.s))
	c.put("heightScale", c.near + c.s * 0.4, math.min(3.6, cv), faceU(c.s))
	c.put("plant", c.far - c.s * 0.4, cv - 1.2)
	-- 진료실 칸막이(문 쪽 1.1m 는 통로)
	local pv = cv + 1.75
	if c.D - pv > 2.1 then
		c.wall(c.far, c.near + c.s * 1.25, pv, 0, c.H, rgb(238, 242, 242))
		c.board(c.near + c.s * 1.9, 2.0, pv - 0.06, 0, 0.8, 0.3, WHITE, {
			{ text = "진료실", color = rgb(40, 110, 140), y = 0.5, h = 0.62 },
		})
		local pu = (c.near + c.far) / 2
		c.board(pu, 1.1, pv - 0.07, 0, 1.2, 0.85, rgb(252, 252, 250), {
			{ text = "진료 안내", color = rgb(40, 110, 140), y = 0.14, h = 0.17 },
			{ text = "접수 후 이름을 부를 때까지", y = 0.42, h = 0.12 },
			{ text = "잠시 앉아 기다려 주세요", y = 0.6, h = 0.12 },
			{ text = "손 소독을 해 주세요", y = 0.82, h = 0.12 },
		})
		c.wall(c.far, c.near + c.s * 1.25, pv - 0.06, 0.9, 0.96, rgb(74, 146, 178)).CanCollide =
			false
		c.put("plant", pu - c.s * 1.3, pv - 0.4)
		c.put("examBed", c.far - c.s * 1.15, c.D - 0.45)
		c.put("doctorDesk", c.near + c.s * 2.4, c.D - 1.35)
		c.put("officeChair", c.near + c.s * 2.4, c.D - 0.7)
		c.put("lightBox", c.near + c.s * 1.0, c.D - 0.02)
		c.put("binders", c.near + c.s * 0.25, pv + 0.7, faceU(c.s))
		c.station("doctor", c.near + c.s * 2.4, 0.9, c.D - 1.8)
		c.person("sit", c.near + c.s * 2.4, c.D - 0.72, 0, "shopkeeper")
	end
	c.board(c.far - c.s * 0.03, 1.5, cv * 0.55, faceU(-c.s), 1.0, 0.7, rgb(252, 252, 250), {
		{ text = "시력 검사표", color = rgb(40, 110, 140), y = 0.12, h = 0.12 },
		{ text = "4  7  3", y = 0.36, h = 0.22 },
		{ text = "2  6  5  9", y = 0.6, h = 0.15 },
		{ text = "8  3  7  4  2", y = 0.8, h = 0.1 },
	})
end

local function pharmacy(c: Room)
	local n = math.clamp(math.floor((c.W - 0.4) / 1.62), 1, 5)
	for i = 1, n do
		c.put("pillDrawers", (i - (n + 1) / 2) * 1.62, c.D - 0.24)
	end
	local cu = c.far - c.s * math.min(1.6, c.W / 2)
	c.put("pharmacyCounter", cu, c.D - 1.9)
	c.station("counter", cu, 1.1, c.D - 1.9, "PharmacyCounter")
	c.person("clerk", cu, c.D - 1.1, 0, "shopkeeper")
	local v = 1.2
	while v < c.D - 2.8 do
		c.put("drugShelf", c.far - c.s * 0.24, v, faceU(-c.s))
		if v > 2.4 then
			c.put("drugShelf", c.near + c.s * 0.24, v, faceU(c.s))
		end
		v += 1.22
	end
	if c.W > 6 and c.D > 7 then
		c.put("gondola3", c.far - c.s * 2.6, 3.4, faceU(1))
		c.put("gondola3", c.far - c.s * 2.6, 4.6, faceU(1))
		c.put("waitBench", c.far - c.s * 2.2, 0.55, PI)
	end
	c.board(cu, 2.2, c.D - 1.2, 0, 1.8, 0.42, rgb(52, 148, 108), {
		{ text = "처방전 받는 곳", color = WHITE, y = 0.5, h = 0.6 },
	})
end

local function office(c: Room)
	c.put("cashier", c.door + c.s * 1.9, 2.0, faceU(-c.s))
	c.station("counter", c.door + c.s * 1.9, 1.1, 2.0, "ReceptionCounter")
	c.person("clerk", c.door + c.s * 2.6, 2.0, faceU(-c.s), "shopkeeper")
	c.put("sofa", c.far - c.s * 1.3, 0.55, PI)
	c.put("cafeTable", c.far - c.s * 1.3, 1.55)
	c.put("plant", c.far - c.s * 0.4, 1.7)
	local cols = math.max(1, math.floor((c.W - 0.8) / 2.0))
	for _, v in { c.D * 0.45, c.D - 2.2 } do
		if v > 3.3 then
			for i = 1, cols do
				local u = -c.W / 2 + 0.4 + (c.W - 0.8) * (i - 0.5) / cols
				if math.abs(u - c.door) > 1.2 or v > c.D - 3 then
					c.put("officeDesk", u, v)
					c.put("officeChair", u, v + 0.75)
					if i % 2 == 1 then
						c.person("sit", u, v + 0.75, 0)
					end
				end
			end
		end
	end
	for i = 0, math.floor((c.W - 1.4) / 0.95) - 1 do
		c.put("binders", c.far - c.s * (0.5 + i * 0.95), c.D - 0.22)
	end
	c.put("copier", c.near + c.s * 0.4, c.D - 1.4, faceU(c.s))
	c.board(c.far - c.s * 0.03, 1.3, c.D * 0.42, faceU(-c.s), 2.0, 1.2, rgb(226, 236, 222), {
		{ text = "안동시 정하동 안내도", color = rgb(40, 80, 60), y = 0.1, h = 0.11 },
		{ text = "강남초등학교", y = 0.34, h = 0.08, x = 0.3, w = 0.4 },
		{ text = "드림파크", y = 0.52, h = 0.08, x = 0.62, w = 0.3 },
		{ text = "강남1길", color = rgb(170, 60, 40), y = 0.68, h = 0.08, x = 0.4, w = 0.4 },
		{ text = "정하로", color = rgb(170, 60, 40), y = 0.86, h = 0.08, x = 0.55, w = 0.4 },
	})
end

local function academy(c: Room)
	c.put("whiteboard", 0, c.D - 0.04)
	c.board(-0.7, 1.35, c.D - 0.1, 0, 1.4, 0.7, rgb(250, 251, 251), {
		{ text = "오늘의 수업", color = rgb(40, 70, 150), y = 0.2, h = 0.22 },
		{ text = "1. 어제 배운 것 복습", y = 0.5, h = 0.15 },
		{ text = "2. 숙제 확인", y = 0.75, h = 0.15 },
	})
	c.put("lectern", 0.9, c.D - 1.2)
	c.station("lectern", 0.9, 1.1, c.D - 1.2, "ReceptionCounter")
	c.person("clerk", 0.9, c.D - 0.65, 0, "shopkeeper")
	local pupils = 0
	local cols = math.max(1, math.floor((c.W - 1.5) / 1.05))
	local v = c.D - 2.7
	while v > 2.3 do
		for i = 1, cols do
			local u = -c.W / 2 + 0.75 + (c.W - 1.5) * (i - 0.5) / cols
			if math.abs(u - c.door) > 0.95 or v > 3.6 then
				c.put("setStudy", u, v, PI)
				if (i + math.floor(v * 2)) % 2 == 0 and pupils < 8 then
					pupils += 1
					c.person("sit", u, v - 0.45, PI, "pupil")
				end
			end
		end
		v -= 1.35
	end
	for i = 0, 2 do
		if 1.0 + i * 1.05 < c.D * 0.55 then
			c.put("bookcase", c.far - c.s * 0.2, 1.0 + i * 1.05, faceU(-c.s))
		end
	end
	if math.abs(c.door - c.near) > 1.3 then
		c.put("plant", c.near + c.s * 0.35, 0.4)
	end
end

local function music(c: Room)
	local n = math.clamp(math.floor((c.W - 0.5) / 1.9), 1, 5)
	for i = 1, n do
		local u = -c.W / 2 + 0.25 + (c.W - 0.5) * (i - 0.5) / n
		c.put("piano", u, c.D - 0.34)
		c.put("pianoStool", u, c.D - 1.1)
		if i < n then
			local x = -c.W / 2 + 0.25 + (c.W - 0.5) * i / n
			c.wall(x - 0.04, x + 0.04, c.D - 0.7, 0, 1.7, rgb(214, 190, 154)).Size = V(
				0.08,
				1.7,
				1.4
			) * SPM
		end
	end
	-- 가운데: 이론 수업 책상, 옆벽: 연습용 피아노
	local rows = math.floor((c.D - 5.4) / 1.5)
	for r = 0, rows - 1 do
		for i = -1, 1 do
			if math.abs(i) * 1.3 < c.W / 2 - 2.2 then
				c.put("setStudy", i * 1.3, 3.4 + r * 1.5)
			end
		end
	end
	if c.W > 7 then
		for v = 3.6, c.D - 3.0, 1.9 do
			c.put("piano", c.near + c.s * 0.34, v, faceU(c.s))
			c.put("pianoStool", c.near + c.s * 1.1, v, faceU(c.s))
		end
	end
	c.station("piano", 0, 0.9, c.D - 1.1)
	c.person("sit", 0, c.D - 1.1, PI, "pupil")
	c.person("stand", 0.75, c.D - 1.5, PI, "shopkeeper")
	c.put("cashier", c.door + c.s * 1.9, 1.4, faceU(-c.s))
	c.station("counter", c.door + c.s * 1.9, 1.1, 1.4, "ReceptionCounter")
	c.put("sofa", c.far - c.s * 1.2, 0.55, PI)
	c.put("bookcase", c.far - c.s * 0.2, 2.6, faceU(-c.s))
	c.put("plant", c.far - c.s * 0.4, 1.6)
	c.board(c.near + c.s * 0.03, 1.4, c.D * 0.5, faceU(c.s), 1.2, 0.8, rgb(250, 246, 236), {
		{ text = "이달의 연습곡", color = rgb(120, 70, 40), y = 0.18, h = 0.2 },
		{ text = "바이엘  ·  체르니", y = 0.5, h = 0.15 },
		{ text = "소나티네", y = 0.76, h = 0.15 },
	})
end

local function salon(c: Room)
	local v = 2.0
	local id = 0
	while v < c.D - 1.8 do
		c.put("salonStation", c.far - c.s * 0.2, v, faceU(-c.s))
		c.put("salonChair", c.far - c.s * 1.1, v, faceU(c.s))
		if v < 3.2 then
			c.person("sit", c.far - c.s * 1.1, v, faceU(c.s))
			c.person("clerk", c.far - c.s * 1.8, v, faceU(c.s), "shopkeeper")
		end
		id += 1
		c.station("chair" .. id, c.far - c.s * 1.1, 0.9, v)
		v += 1.45
	end
	if c.W > 8 then
		local iu = (c.near + c.far) / 2 + c.s * 0.4
		for i = 0, math.floor((c.D - 6) / 1.45) do
			local iv = 3.4 + i * 1.45
			c.put("salonStation", iu + 0.19, iv, faceU(1))
			c.put("salonStation", iu - 0.19, iv, faceU(-1))
			c.put("salonChair", iu + 1.1, iv, faceU(-1))
			c.put("salonChair", iu - 1.1, iv, faceU(1))
		end
	end
	for i = 0, math.min(1, math.floor((c.W - 3) / 1.1)) do
		c.put("shampooBed", c.near + c.s * (0.6 + i * 0.95), c.D - 0.95)
	end
	c.put("cashier", c.door + c.s * 1.7, 1.0, faceU(-c.s))
	c.station("counter", c.door + c.s * 1.7, 1.1, 1.0, "Reception")
	c.put("wallShelf", c.near + c.s * 0.24, c.D - 2.7, faceU(c.s))
	if c.D > 6 then
		c.put("sofa", c.near + c.s * 0.45, 3.6, faceU(c.s))
	end
	c.put("plant", c.far - c.s * 0.4, 0.45)
end

local function laundry(c: Room)
	local n = math.clamp(math.floor((c.W - 0.4) / 0.9), 1, 6)
	for i = 1, n do
		c.put("washer", (i - (n + 1) / 2) * 0.9, c.D - 0.5)
	end
	c.station("washer", 0, 1.0, c.D - 1.1)
	c.put("cashier", c.door + c.s * 1.8, 1.6, faceU(-c.s))
	c.station("counter", c.door + c.s * 1.8, 1.1, 1.6, "LaundryCounter")
	c.person("clerk", c.door + c.s * 2.5, 1.6, faceU(-c.s), "shopkeeper")
	local v = 2.6
	while v < c.D - 2.4 do
		c.put("laundryRail", c.far - c.s * 1.3, v)
		if c.W > 7 then
			c.put("laundryRail", c.far - c.s * 3.7, v)
		end
		v += 1.0
	end
	c.put("ironTable", c.near + c.s * 0.5, c.D - 2.4, faceU(c.s))
	c.put("boxStack", c.far - c.s * 0.6, 0.6, PI)
end

local function boutique(c: Room)
	c.put("mannequin", c.far - c.s * 0.8, 0.6)
	c.put("mannequin", c.far - c.s * 1.8, 0.6)
	c.put("cashier", c.far - c.s * 1.2, c.D - 1.5)
	c.station("counter", c.far - c.s * 1.2, 1.1, c.D - 1.5, "Counter")
	c.person("clerk", c.far - c.s * 1.2, c.D - 0.8, 0, "shopkeeper")
	c.person("stand", c.near + c.s * 1.4, 3.0, faceU(-c.s))
	local v = 1.6
	while v < c.D - 2.2 do
		c.put("clothesRack", c.far - c.s * 0.35, v, faceU(-c.s))
		if v > 2.5 then
			c.put("clothesRack", c.near + c.s * 0.35, v, faceU(c.s))
		end
		v += 1.55
	end
	v = 3.0
	while v < c.D - 2.4 do
		c.put("foldTable", (c.near + c.far) / 2, v)
		v += 1.7
	end
	c.put("bookcase", c.near + c.s * 0.7, c.D - 0.2)
	c.put("plant", c.near + c.s * 0.4, c.D - 1.1)
end

local function gym(c: Room)
	local cols, rows = math.floor((c.W - 0.6) / 2.0), math.floor((c.D - 2.6) / 2.0)
	for i = 1, cols do
		for r = 1, rows do
			c.put("mats", (i - (cols + 1) / 2) * 2.0, 1.7 + (r - 0.5) * 2.0)
		end
	end
	for i = 1, math.max(1, math.floor(c.W / 2.4)) do
		c.put("punchBag", c.far - c.s * (0.8 + (i - 1) * 1.3), c.D - 0.7)
	end
	c.put("trophyShelf", c.near + c.s * 0.25, 2.5, faceU(c.s))
	c.put("cashier", c.door + c.s * 1.7, 0.8, faceU(-c.s))
	c.station("counter", c.door + c.s * 1.7, 1.1, 0.8, "Reception")
	c.station("mat", 0, 0.6, c.D * 0.55)
	c.person("clerk", 0, c.D - 1.8, 0, "shopkeeper")
	for i = -1, 1 do
		c.person("stand", i * 1.4, c.D * 0.5, PI, "pupil")
	end
	c.board(0, 1.75, c.D - 0.06, 0, 2.4, 0.7, WHITE, {
		{ text = "예의 · 인내 · 극기", color = INK, y = 0.5, h = 0.5 },
	})
end

local function garage(c: Room)
	local mid, v = math.clamp(c.door, -c.W / 2 + 1.95, c.W / 2 - 1.95), math.min(3.6, c.D / 2)
	c.put("lift", mid, v)
	c.car("compact", mid, 1.29, v)
	c.station("wheel1", mid - 0.95, 1.2, v - 1.25)
	c.person("clerk", mid + 1.35, v - 1.3, faceU(-1), "shopkeeper")
	c.station("wheel2", mid - 0.95, 1.2, v + 1.25)
	-- 뒷벽: 공구함·작업대·공기 압축기
	local bv = c.D - 0.4
	c.put("toolChest", mid - 0.75, bv)
	c.put("workbench", mid + 0.8, bv)
	c.station("tools", mid - 0.75, 1.0, bv - 0.6)
	c.put("compressor", c.far - c.s * 0.8, bv)
	c.put("oilDrum", c.near + c.s * 0.8, bv)
	-- 옆벽: 타이어
	local side = c.far - c.s * 0.34
	local free = c.W / 2 - math.abs(mid)
	if math.abs(c.far - mid) > 2.6 then
		c.put("tyreRack", side, v - 0.9, faceU(-c.s))
		c.put("tyreRack", side, v + 1.2, faceU(-c.s))
		c.station("tyres", side - c.s * 0.5, 1.0, v - 0.9)
	else
		c.put("tyreStack", side - c.s * 0.05, 1.0)
		c.put("tyreStack", side - c.s * 0.05, 1.75)
		c.station("tyres", side - c.s * 0.35, 1.0, 1.4)
	end
	if math.abs(c.far - mid) > 3.6 then
		c.put("tyreChanger", mid + c.s * 2.6, bv - 1.6, PI)
		c.put("cashier", c.far - c.s * 1.5, 1.1, faceU(-c.s))
		c.station("counter", c.far - c.s * 1.5, 1.1, 1.1, "Counter")
		c.put("tyreStack", c.far - c.s * 0.45, 0.6)
	elseif free > 2.2 then
		c.put("tyreStack", c.near + c.s * 0.4, 1.2)
	end
	c.board(mid, 2.2, c.D - 0.1, 0, 2.4, 0.5, rgb(206, 52, 40), {
		{ text = "안 전 제 일", color = WHITE, y = 0.5, h = 0.66 },
	})
end

local LAYOUTS: { [string]: (Room) -> () } = {
	mart = mart,
	restaurant = eatery,
	snack = eatery,
	cafe = cafe,
	clinic = clinic,
	pharmacy = pharmacy,
	office = office,
	academy = academy,
	music = music,
	salon = salon,
	laundry = laundry,
	boutique = boutique,
	gym = gym,
	garage = garage,
}

-- 벽 아랫단·몰딩·등 빛깔
type Trim = {
	panel: Color3?,
	material: Enum.Material?,
	base: Color3,
	light: Color3,
	floor: { any }?,
}
local WARM, COOL = rgb(255, 238, 208), rgb(248, 250, 255)
local TRIM: { [string]: Trim } = {
	restaurant = {
		panel = rgb(134, 96, 64),
		material = Enum.Material.WoodPlanks,
		base = rgb(84, 58, 40),
		light = WARM,
	},
	snack = {
		panel = rgb(222, 88, 70),
		base = rgb(150, 44, 36),
		light = COOL,
		floor = { Enum.Material.CeramicTiles, "RoTileSmall", rgb(196, 188, 176) },
	},
	cafe = {
		panel = rgb(150, 84, 66),
		material = Enum.Material.Brick,
		base = rgb(60, 48, 40),
		light = WARM,
	},
	clinic = { panel = rgb(176, 212, 220), base = rgb(120, 160, 172), light = COOL },
	pharmacy = { base = rgb(110, 160, 140), light = COOL },
	mart = {
		base = rgb(90, 96, 104),
		light = COOL,
		floor = { Enum.Material.CeramicTiles, "RoTileSmall", rgb(214, 211, 206) },
	},
	office = { base = rgb(90, 90, 92), light = COOL },
	academy = { panel = rgb(196, 212, 176), base = rgb(120, 140, 100), light = COOL },
	music = {
		panel = rgb(178, 140, 100),
		material = Enum.Material.WoodPlanks,
		base = rgb(110, 80, 56),
		light = WARM,
	},
	salon = {
		panel = rgb(214, 190, 184),
		base = rgb(120, 96, 92),
		light = WARM,
		floor = { Enum.Material.WoodPlanks, "", rgb(186, 166, 142) },
	},
	laundry = {
		panel = rgb(176, 204, 224),
		base = rgb(100, 130, 156),
		light = COOL,
		floor = { Enum.Material.CeramicTiles, "RoTileSmall", rgb(196, 200, 202) },
	},
	boutique = { base = rgb(140, 116, 92), light = WARM },
	gym = { panel = rgb(206, 60, 52), base = rgb(40, 60, 110), light = COOL },
	garage = { panel = rgb(70, 104, 140), base = rgb(50, 54, 58), light = COOL },
}

-- ── 방 하나 ────────────────────────────────────────────────

for kind, layout in SchoolRooms.layouts do
	LAYOUTS[kind] = layout
end
for kind, trim in SchoolRooms.trims do
	TRIM[kind] = trim
end

local function fit(model: Model, kind: string): number
	local floor = model:FindFirstChild("ShopFloor", true)
	local layout = LAYOUTS[kind]
	if not (floor and floor:IsA("BasePart") and layout) then
		return 0
	end
	local old = model:FindFirstChild("ShopFit")
	if old then
		old:Destroy()
	end
	local W, D = floor.Size.X / SPM, floor.Size.Z / SPM
	if W < 2.6 or D < 3.4 then
		return 0
	end
	local doorLocal, back = ShopPlan.resolveDoor(model, floor)
	local frame = floor.CFrame
		* CFrame.new(0, floor.Size.Y / 2, 0)
		* CFrame.Angles(0, if back > 0 then 0 else PI, 0)
		* CFrame.new(0, 0, -floor.Size.Z / 2)
	local door = if doorLocal then doorLocal.X / SPM * back else 0
	door = math.clamp(door, -W / 2 + 0.5, W / 2 - 0.5)
	local ceiling = model:FindFirstChild("ShopCeiling", true)
	local H = if ceiling and ceiling:IsA("BasePart")
		then (ceiling.Position.Y - floor.Position.Y) / SPM
		else 3
	local words: { string } = { model.Name }
	for _, d in model:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(words, d.Text)
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShopFit"
	folder.Parent = model
	local count = 0
	local s = if door <= 0 then 1 else -1

	local function plain(
		name: string,
		size: Vector3,
		u: number,
		y: number,
		v: number,
		yaw: number,
		color: Color3
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = size * SPM
		p.CFrame = frame * CFrame.new(V(u, y, v) * SPM) * CFrame.Angles(0, yaw, 0)
		p.Parent = folder
		count += 1
		return p
	end

	local people = plain("ShopPeople", V(0.1, 0.1, 0.1), 0, 1, D / 2, 0, WHITE)
	people.Transparency = 1
	people.CanCollide = false
	people.CanQuery = false

	layout({
		W = W,
		D = D,
		H = H,
		door = door,
		s = s,
		far = s * W / 2,
		near = -s * W / 2,
		words = table.concat(words, " "),
		folder = folder,
		part = plain,
		putAt = function(key, u, y, v, yaw)
			count += #ShopProps.place(
				folder,
				key,
				frame * CFrame.new(V(u, y, v) * SPM) * CFrame.Angles(0, yaw or 0, 0)
			)
		end,
		put = function(key, u, v, yaw)
			count += #ShopProps.place(
				folder,
				key,
				frame * CFrame.new(V(u, 0, v) * SPM) * CFrame.Angles(0, yaw or 0, 0)
			)
		end,
		car = function(key, u, y, v)
			local at = frame * CFrame.new(V(u, y, v) * SPM)
			local car = Vehicles.parkedVehicle(key, #model.Name * 7, at, folder, 3)
			car.Name = "LiftedCar"
			car:SetAttribute("Role", "ShopCar")
		end,
		board = function(u, y, v, yaw, w, h, bg, lines)
			local p = plain("ShopBoard", V(w, h, 0.03), u, y + h / 2, v, yaw, bg)
			p.CanCollide = false
			local k = math.min(300, 700 / math.max(w, h))
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(math.floor(w * k), math.floor(h * k))
			gui.LightInfluence = 0.5
			gui.ZOffset = 0.05
			gui.MaxDistance = 90
			gui.Parent = p
			for _, l in lines do
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency = 1
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = UDim2.fromScale(l.x or 0.5, l.y)
				t.Size = UDim2.fromScale(l.w or 0.92, l.h)
				t.Text = l.text
				t.TextColor3 = l.color or INK
				t.TextScaled = true
				t.FontFace = Font.new(Geometry.KOREAN_FONT)
				t.Parent = gui
			end
			return p
		end,
		hang = function(u, v, y)
			plain("ShopWire", V(0.012, H - y, 0.012), u, (H + y) / 2, v, 0, WHITE).CanCollide =
				false
		end,
		wall = function(u0, u1, v, y0, y1, color)
			return plain(
				"ShopPartition",
				V(math.abs(u1 - u0), y1 - y0, 0.1),
				(u0 + u1) / 2,
				(y0 + y1) / 2,
				v,
				0,
				color
			)
		end,
		person = function(pose, u, v, yaw, role)
			local at = Instance.new("Attachment")
			at.Name = "Spot"
			at:SetAttribute("Pose", pose)
			at:SetAttribute("Role", role or "parent")
			at.Parent = people
			at.WorldCFrame = frame * CFrame.new(V(u, 0, v) * SPM) * CFrame.Angles(0, yaw, 0)
		end,
		station = function(name, u, y, v, partName)
			local p = plain(partName or "Station", V(0.4, 0.4, 0.4), u, y, v, 0, WHITE)
			p.Transparency = 1
			p.CanCollide = false
			p.CanQuery = false
			p:SetAttribute("Station", name)
			return p
		end,
	})
	-- 걸레받이·허리 몰딩·벽 아랫단, 천장 등과 에어컨
	local trim = TRIM[kind] or TRIM.office
	if trim.floor then
		floor.Material, floor.MaterialVariant, floor.Color =
			trim.floor[1], trim.floor[2], trim.floor[3]
	end
	for _, w in
		{
			{ 0, D - 0.03, 0, W },
			{ -W / 2 + 0.03, D / 2, PI / 2, D },
			{ W / 2 - 0.03, D / 2, PI / 2, D },
		}
	do
		if trim.panel then
			local p =
				plain("ShopWainscot", V(w[4], 0.95, 0.03), w[1], 0.475, w[2], w[3], trim.panel)
			p.Material = trim.material or Enum.Material.SmoothPlastic
			p.CanCollide = false
			plain("ShopRail", V(w[4], 0.05, 0.05), w[1], 0.97, w[2], w[3], trim.base).CanCollide =
				false
		end
		plain("ShopBase", V(w[4], 0.1, 0.045), w[1], 0.05, w[2], w[3], trim.base).CanCollide = false
	end
	local nu, nv = math.max(1, math.floor(W / 3.2)), math.max(1, math.floor(D / 3))
	for i = 1, nu do
		for r = 1, nv do
			local lamp = plain(
				"ShopLamp",
				V(1.2, 0.03, 0.28),
				(i - (nu + 1) / 2) * W / nu,
				H - 0.05,
				D * (r - 0.5) / nv,
				0,
				trim.light
			)
			lamp.Material = Enum.Material.Neon
			lamp.CanCollide = false
			local rim = plain(
				"ShopLampRim",
				V(1.28, 0.04, 0.36),
				(i - (nu + 1) / 2) * W / nu,
				H - 0.03,
				D * (r - 0.5) / nv,
				0,
				WHITE
			)
			rim.CanCollide = false
		end
	end
	local old1 = model:FindFirstChild("CeilingLight", true)
	if old1 and old1:IsA("BasePart") then
		old1.Transparency = 1
	end
	local bulb = plain("ShopGlow", V(0.1, 0.1, 0.1), 0, H - 0.7, D * 0.5, 0, WHITE)
	bulb.Transparency = 1
	bulb.CanCollide = false
	bulb.CanQuery = false
	local glow = Instance.new("PointLight")
	glow.Color = trim.light
	glow.Brightness = if trim.light == WARM then 0.7 else 0.4
	glow.Range = math.clamp(math.max(W, D) * SPM * 0.95, 14, 42)
	glow.Shadows = false
	glow.Parent = bulb
	if D > 6 then
		count += #ShopProps.place(
			folder,
			"ceilingAC",
			frame * CFrame.new(V(W / nu * (nu % 2) * 0.5, H, D * 0.5) * SPM)
		)
	end
	model:SetAttribute("shopFit", kind)
	return count
end

-- 반환: 꾸민 가게 수, 오류 목록
-- 가로수 가지가 가게 안으로 들어오면 가지치기하듯 줄이고, 그래도 닿으면 바깥으로 조금 옮긴다.
local function pruneTrees(district: Instance): number
	local floors: { BasePart } = {}
	for _, model in district:GetChildren() do
		local floor = if model:GetAttribute("shopFit")
			then model:FindFirstChild("ShopFloor", true)
			else nil
		if floor and floor:IsA("BasePart") then
			table.insert(floors, floor)
		end
	end
	local pruned = 0
	for _, tree in district:GetDescendants() do
		if not (tree:IsA("Model") and string.sub(tree.Name, 1, 5) == "Tree_") then
			continue
		end
		local radius = 0
		for _, p in tree:GetChildren() do
			if p:IsA("BasePart") then
				radius = math.max(radius, math.min(p.Size.X, p.Size.Z) / 2)
			end
		end
		local box, size = tree:GetBoundingBox()
		local base = box.Position - V(0, size.Y / 2, 0)
		for _, floor in floors do
			local q = floor.CFrame:PointToObjectSpace(base)
			local half = floor.Size / 2
			local near = V(math.clamp(q.X, -half.X, half.X), q.Y, math.clamp(q.Z, -half.Z, half.Z))
			local gap = (q - near).Magnitude
			if gap > 0.1 and gap < radius and math.abs(q.Y) < 2 * SPM then
				local k = math.clamp(gap / radius, 0.62, 1)
				tree:ScaleTo(tree:GetScale() * k)
				local now, nowSize = tree:GetBoundingBox()
				local push = math.max(radius * k - gap, 0)
				local away = floor.CFrame:VectorToWorldSpace((q - near).Unit)
					* math.min(push, 1.2 * SPM)
				local shift = base - (now.Position - V(0, nowSize.Y / 2, 0)) + away
				tree:PivotTo(tree:GetPivot() + shift)
				pruned += 1
				break
			end
		end
	end
	return pruned
end

function ShopFit.build(district: Instance): (number, { string })
	local errors = ShopProps.prepare()
	local shops, parts = 0, 0
	for _, model in district:GetChildren() do
		local kind = model:GetAttribute("interior")
		if model:IsA("Model") and type(kind) == "string" then
			local ok, n = pcall(fit, model, kind)
			if not ok then
				table.insert(errors, model.Name .. ": " .. tostring(n))
			elseif n > 0 then
				shops += 1
				parts += n
			end
		end
	end
	district:SetAttribute("shopFitParts", parts)
	district:SetAttribute("treesPruned", pruneTrees(district))
	return shops, errors
end

return ShopFit
