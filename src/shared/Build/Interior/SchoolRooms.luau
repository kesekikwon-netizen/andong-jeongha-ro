--!strict
-- 학교 방 배치: 교실·도서실·과학실·보건실·교무실·음악실·현관·급식실·강당 겸 체육관.
-- ShopFit 이 방마다 부른다(c = 방 좌표계: u 가로, v 복도에서 안쪽, 단위 m).
-- 교실은 문 쪽 벽(near)에 칠판이 있고 아이들은 그쪽을 본다. 안쪽(v = D)은 창이다.

local Config = require(script.Parent.Parent.Parent.Config)

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB
local PI = math.pi

local WHITE, INK = rgb(248, 248, 244), rgb(36, 38, 42)
local CHALK, CHALK_Y = rgb(236, 240, 232), rgb(246, 222, 120)

local function faceU(dir: number): number
	return -dir * PI / 2
end

-- 뒷벽 게시판: 색종이 작품 여덟
local ART = {
	rgb(236, 120, 96),
	rgb(246, 200, 92),
	rgb(120, 180, 120),
	rgb(104, 164, 210),
	rgb(190, 150, 206),
	rgb(240, 160, 180),
}
local function gallery(c: any, u: number, v: number, yaw: number, title: string)
	c.board(u, 1.25, v, yaw, 4.2, 1.2, rgb(196, 168, 128), {
		{ text = title, color = rgb(70, 90, 60), y = 0.14, h = 0.18 },
	})
	local side = CFrame.Angles(0, yaw, 0)
	for i = 0, 7 do
		local at = side * V(-1.75 + i * 0.5, 0, -0.03)
		c.part(
			"ArtSheet",
			V(0.36, 0.5, 0.012),
			u + at.X,
			1.62 + (i % 2) * 0.12,
			v + at.Z,
			yaw,
			ART[i % #ART + 1]
		).CanCollide =
			false
	end
end

local function classroom(c: any)
	local s = c.s
	local mid = c.D / 2
	c.put("chalkboard", c.near + s * 0.02, mid, faceU(s))
	c.board(c.near + s * 0.1, 1.0, mid + 0.95, faceU(s), 1.5, 0.95, rgb(38, 84, 62), {
		{ text = "오늘 할 일", color = CHALK_Y, y = 0.2, h = 0.2 },
		{ text = "아침 독서", color = CHALK, y = 0.48, h = 0.15 },
		{ text = "교실 청소", color = CHALK, y = 0.72, h = 0.15 },
	})
	c.station("board", c.near + s * 0.75, 1.2, mid - 0.6)
	c.put("lectern", c.near + s * 1.35, mid - 1.9, faceU(-s))
	c.station("counter", c.near + s * 1.35, 1.1, mid - 1.9)
	c.person("clerk", c.near + s * 0.75, mid + 0.6, faceU(s), "parent")
	-- 책상 네 줄씩, 칠판을 본다
	local cols = math.floor((c.W - 4.3) / 1.25)
	local pupils, id = 0, 0
	for i = 0, cols - 1 do
		for r = 0, 4 do
			local u = c.near + s * (2.95 + i * 1.25)
			local v = 1.55 + r * (c.D - 2.7) / 4
			c.put("setStudy", u, v, faceU(-s))
			if (i * 2 + r) % 3 == 0 and pupils < 6 then
				pupils += 1
				c.person("sit", u + s * 0.45, v, faceU(-s), "pupil")
			elseif i % 2 == 1 and r % 2 == 0 and id < 3 then
				id += 1
				c.station("desk" .. id, u, 0.9, v)
			end
		end
	end
	-- 뒤: 사물함, 게시판, 청소 도구함
	for i = 0, 2 do
		c.put("lockers", c.far - s * 0.24, 3.1 + i * 1.66, faceU(-s))
	end
	c.put("broomLocker", c.far - s * 0.27, 1.75, faceU(-s))
	c.station("broom", c.far - s * 0.75, 1.0, 1.75)
	c.put("trashBins", c.far - s * 0.3, c.D - 0.8, faceU(-s))
	c.station("bin", c.far - s * 0.7, 0.7, c.D - 0.8)
	gallery(c, c.far - s * 0.04, 4.8, faceU(-s), "우리들 솜씨")
	c.put("plant", c.near + s * 0.4, c.D - 0.45)
end

local function library(c: any)
	local s = c.s
	c.put("reception", c.door + s * 2.4, 1.5, PI)
	c.station("counter", c.door + s * 2.4, 1.1, 1.5)
	c.person("clerk", c.door + s * 2.4, 0.75, PI, "parent")
	c.put("bookCart", c.door + s * 4.4, 1.2)
	c.station("returns", c.door + s * 4.4, 1.1, 1.2)
	local n = math.floor((c.D - 2.6) / 1.05)
	for i = 0, n - 1 do
		c.put("bookcase", c.far - s * 0.18, 2.4 + i * 1.05, faceU(-s))
		c.put("bookcase", c.near + s * 0.18, 2.4 + i * 1.05, faceU(s))
	end
	for i = 0, 2 do -- 가운데 양면 서가
		local u = c.near + s * (2.2 + i * 1.0)
		for _, dv in { -0.16, 0.16 } do
			c.put("bookcase", u, 4.2 + dv, if dv > 0 then PI else 0)
		end
	end
	c.station("shelf1", c.near + s * 0.7, 1.2, 3.6)
	c.station("shelf2", c.near + s * 3.2, 1.2, 4.8)
	c.station("shelf3", c.far - s * 0.7, 1.2, c.D - 2.4)
	for i = 0, 1 do
		for r = 0, 1 do
			local u, v = c.near + s * (2.4 + i * 2.6), c.D - 1.3 - r * 1.95
			c.put("readTable", u, v)
			if i == r then
				c.person("sit", u - 0.42, v + 0.72, 0, "pupil")
				c.person("sit", u + 0.42, v - 0.72, PI, "pupil")
			end
		end
	end
	c.put("sofa", c.far - s * 1.7, 3.0, 0)
	c.board(c.near + s * 0.04, 2.1, c.D * 0.5, faceU(s), 2.6, 0.5, rgb(70, 110, 90), {
		{ text = "책과 함께 자라는 우리", color = WHITE, y = 0.5, h = 0.5 },
	})
end

local function science(c: any)
	local s = c.s
	c.put("chalkboard", c.near + s * 0.02, c.D / 2, faceU(s))
	c.put("lectern", c.near + s * 1.35, c.D / 2 - 1.6, faceU(-s))
	c.station("counter", c.near + s * 1.35, 1.1, c.D / 2 - 1.6)
	c.person("clerk", c.near + s * 0.75, c.D / 2 - 0.4, faceU(s), "parent")
	local id = 0
	for i = 0, 1 do
		for r = 0, 2 do
			id += 1
			local u, v = c.near + s * (3.5 + i * 2.6), 1.9 + r * (c.D - 3.2) / 2
			c.put("labBench", u, v, faceU(s))
			c.station("bench" .. id, u, 1.0, v)
			if id % 2 == 1 then
				c.person("sit", u + 0.68, v + 0.35, faceU(-1), "pupil")
			end
		end
	end
	for i = 0, 2 do
		c.put("labCabinet", c.far - s * 0.03, 3.4 + i * 1.3, faceU(-s))
	end
	c.station("cabinet", c.far - s * 0.75, 1.2, 4.7)
	c.put("skeleton", c.far - s * 0.45, 2.1, faceU(-s))
	c.board(c.far - s * 0.04, 2.05, 4.7, faceU(-s), 3.4, 0.42, rgb(52, 84, 130), {
		{ text = "실험 전에 보안경을 쓰세요", color = WHITE, y = 0.5, h = 0.56 },
	})
end

local function staff(c: any)
	local s = c.s
	local id = 0
	for i = 0, 2 do
		for r = 0, 1 do
			local u, v = c.near + s * (2.2 + i * 2.1), 3.4 + r * 2.9
			for _, flip in { false, true } do
				id += 1
				c.put("officeDesk", u, v + (if flip then 0.42 else -0.42), if flip then PI else 0)
				c.put("officeChair", u, v + (if flip then 1.1 else -1.1), if flip then PI else 0)
			end
			if (i + r) % 2 == 0 then
				c.person("sit", u, v - 1.1, PI, "parent")
			end
		end
	end
	c.put("reception", c.door + s * 2.3, 1.4)
	c.station("counter", c.door + s * 2.3, 1.1, 1.4)
	c.person("clerk", c.door + s * 2.3, 2.0, 0, "parent")
	c.put("copier", c.far - s * 0.5, 1.5, faceU(-s))
	c.station("copier", c.far - s * 1.0, 1.1, 1.5)
	for i = 0, 3 do
		c.put("binders", c.far - s * 0.2, 3.2 + i * 1.05, faceU(-s))
	end
	c.board(c.near + s * 0.04, 1.2, c.D * 0.55, faceU(s), 2.4, 1.2, rgb(250, 251, 251), {
		{ text = "이번 주 일정", color = rgb(40, 70, 150), y = 0.15, h = 0.18 },
		{ text = "월  아침 조회", y = 0.38, h = 0.12 },
		{ text = "수  안전 교육", y = 0.58, h = 0.12 },
		{ text = "금  학예회 연습", y = 0.78, h = 0.12 },
	})
end

local function nurse(c: any)
	local s = c.s
	c.put("doctorDesk", c.near + s * 1.1, 3.0, faceU(s))
	c.station("counter", c.near + s * 1.6, 1.1, 3.0)
	c.person("clerk", c.near + s * 0.6, 4.1, faceU(s), "parent")
	c.put("heightScale", c.near + s * 0.6, 1.9, faceU(s))
	for i = 0, 1 do
		c.put("examBed", c.far - s * (1.2 + i * 2.1), c.D - 1.1, 0)
		c.wall(
			c.far - s * (2.2 + i * 2.1) - 0.02,
			c.far - s * (2.2 + i * 2.1) + 0.02,
			c.D - 1.1,
			0.35,
			2.0,
			rgb(170, 214, 206)
		).Size = V(
			0.04,
			1.65,
			2.0
		) * SPM
	end
	c.put("drugShelf", c.far - s * 0.24, 2.4, faceU(-s))
	c.put("drugShelf", c.far - s * 0.24, 3.65, faceU(-s))
	c.station("cabinet", c.far - s * 0.8, 1.1, 3.0)
	c.put("waitBench", c.door + s * 2.2, 0.55, PI)
	c.person("sit", c.door + s * 2.2, 0.55, PI, "pupil")
	c.board(c.near + s * 0.04, 1.5, c.D * 0.62, faceU(s), 1.6, 0.9, rgb(238, 248, 244), {
		{ text = "손 씻기 30초", color = rgb(30, 120, 100), y = 0.26, h = 0.26 },
		{ text = "다치면 바로 알려 주세요", y = 0.66, h = 0.17 },
	})
end

local function schoolMusic(c: any)
	local s = c.s
	c.put("chalkboard", c.near + s * 0.02, c.D / 2, faceU(s))
	c.put("piano", c.near + s * 1.5, c.D - 0.9, PI)
	c.put("pianoStool", c.near + s * 1.5, c.D - 1.7, PI)
	c.station("piano", c.near + s * 1.5, 0.9, c.D - 1.9)
	c.put("lectern", c.near + s * 1.35, c.D / 2 - 1.8, faceU(-s))
	c.station("counter", c.near + s * 1.35, 1.1, c.D / 2 - 1.8)
	c.person("clerk", c.near + s * 0.8, c.D / 2, faceU(s), "parent")
	for i = 0, 3 do
		for r = 0, 1 do
			local u, v = c.near + s * (3.6 + i * 1.3), 2.9 + r * (c.D - 5.6)
			c.put("chairRow", u, v, faceU(-s))
			if (i + r) % 2 == 0 then
				c.person("sit", u, v + 0.56, faceU(-s), "pupil")
			end
		end
	end
	for i = 0, 3 do
		c.put("lockers", c.far - s * 0.24, 2.2 + i * 1.66, faceU(-s))
	end
	gallery(c, c.far - s * 0.04, c.D / 2, faceU(-s), "음악이 있는 교실")
end

local function lobby(c: any)
	for i = -1, 1, 2 do
		c.put("shoeRack", i * (c.W / 2 - 0.2), 2.2, faceU(-i))
		c.put("shoeRack", i * (c.W / 2 - 0.2), 4.3, faceU(-i))
		c.put("plant", i * (c.W / 2 - 0.5), c.D - 0.6)
	end
	c.put("trophyShelf", -1.6, c.D - 0.25)
	c.put("trophyShelf", 1.6, c.D - 0.25)
	c.put("waitBench", 0, c.D - 2.6)
	c.board(0, 2.2, c.D - 0.05, 0, 4.4, 0.8, rgb(250, 248, 240), {
		{ text = "안동강남초등학교", color = rgb(30, 80, 60), y = 0.5, h = 0.6 },
	})
end

local function cafeteria(c: any)
	local s = c.s
	local kv = c.D - 5.2 -- 배식 줄
	c.put("lectern", c.door + s * 2.2, 1.0, 0)
	c.station("counter", c.door + s * 2.2, 1.1, 1.0)
	c.person("clerk", c.door + s * 2.2, 1.7, 0, "parent")
	-- 배식대 다섯, 뒤는 조리실
	local w = 2.46
	for i = -2, 2 do
		c.put("serveLine", i * w, kv)
	end
	c.wall(-c.W / 2, -2.5 * w - 1.2, kv, 0, c.H, rgb(226, 230, 226))
	c.wall(2.5 * w + 1.2, c.W / 2, kv, 0, c.H, rgb(226, 230, 226))
	c.wall(-2.5 * w - 1.2, 2.5 * w + 1.2, kv, 2.35, c.H, rgb(74, 140, 110))
	c.board(0, 2.55, kv - 0.08, 0, 5.2, 0.72, rgb(74, 140, 110), {
		{ text = "골고루 먹고 튼튼하게", color = WHITE, y = 0.5, h = 0.62 },
	})
	c.station("line1", -w, 1.0, kv - 0.35)
	c.station("line2", w, 1.0, kv - 0.35)
	c.person("clerk", -w, kv + 0.75, 0, "shopkeeper")
	c.person("clerk", w, kv + 0.75, 0, "shopkeeper")
	local row = { "steelFridge", "range", "range", "prepTable", "prepTable", "sink" }
	for i, key in row do
		local u = (i - 3.5) * 1.9
		c.put(key, u, c.D - 0.42)
		if key == "range" then
			c.put("kitchenHood", u, c.D - 0.5)
		end
	end
	c.station("stove", -1.9, 1.0, c.D - 1.0)
	c.put("soupCart", -5.6, c.D - 2.3)
	c.station("soup", -5.6, 1.1, c.D - 2.3)
	c.person("clerk", -0.9, c.D - 1.2, PI, "shopkeeper")
	-- 우유 냉장 상자와 퇴식구
	c.put("milkCrates", c.far - s * 0.6, 2.4, faceU(-s))
	c.station("milk", c.far - s * 1.1, 1.0, 2.4)
	c.put("sink", c.near + s * 0.5, kv - 1.6, faceU(s))
	c.station("sink", c.near + s * 1.0, 1.0, kv - 1.6)
	-- 식탁
	local cols, rows = 6, math.floor((kv - 4.6) / 2.1)
	local id = 0
	for r = 0, rows - 1 do
		for i = 0, cols - 1 do
			local u = -c.W / 2 + 3.6 + i * (c.W - 7.2) / (cols - 1)
			local v = 3.4 + r * 2.1
			c.put("lunchSet", u, v)
			id += 1
			if id % 4 == 2 and id <= 32 then
				c.station("table" .. math.floor(id / 4) + 1, u, 0.95, v)
			elseif id % 5 == 0 then
				c.person("sit", u - 0.6, v + 0.62, 0, "pupil")
				c.person("sit", u, v - 0.62, PI, "pupil")
			end
		end
	end
end

-- 무대(먼 쪽) + 농구 코트. 문(계단)은 앞쪽에 있다.
local function gymhall(c: any)
	local W, D, H = c.W, c.D, c.H
	local stageV, stageH = D - 5.2, 0.9
	local line = rgb(244, 244, 238)
	-- 코트 선
	local cv, half, len = 9.6, 6.6, W / 2 - 1.6
	local function paint(u: number, v: number, su: number, sv: number, color: Color3?)
		local p = c.part("CourtLine", V(su, 0.012, sv), u, 0.006, v, 0, color or line)
		p.CanCollide = false
	end
	paint(0, cv, len * 2, half * 2, rgb(196, 146, 92))
	for _, e in { -1, 1 } do
		local function top(u: number, v: number, su: number, sv: number, color: Color3?)
			local p = c.part("CourtLine", V(su, 0.012, sv), u, 0.014, v, 0, color or line)
			p.CanCollide = false
		end
		top(0, cv + e * half, len * 2, 0.06)
		top(e * len, cv, 0.06, half * 2)
		top(e * (len - 2.6), cv, 5.2, 3.6, rgb(62, 112, 160))
		top(e * (len - 5.2), cv, 0.06, 3.6)
		if e == 1 then
			top(0, cv, 0.06, half * 2)
		end
		c.put("hoop", e * (W / 2 - 0.05), cv, faceU(-e))
	end
	c.station("throwLine", len - 4.6, 1.0, cv)
	local ring = c.part("HoopRing", V(0.3, 0.05, 0.3), W / 2 - 1.42, 2.6, cv, 0, WHITE)
	ring.Transparency = 1
	ring.CanCollide = false
	ring.CanQuery = false
	ring:SetAttribute("Station", "ring")
	-- 체육 용품
	c.put("lectern", -2.6, 1.0, PI)
	c.station("counter", -2.6, 1.1, 1.0)
	c.person("clerk", -2.6, 0.45, PI, "parent")
	c.put("ballCart", -4.4, 0.7)
	c.station("balls", -4.4, 0.9, 1.1)
	c.put("vault", -W / 2 + 0.9, 2.2, faceU(1))
	c.put("matStack", -W / 2 + 0.8, 4.6, faceU(1))
	c.station("mats", -W / 2 + 1.6, 0.6, 4.6)
	for i = 1, 3 do
		c.station("mark" .. i, -5 + i * 2.5, 0.35, cv + (if i % 2 == 0 then 3 else -3))
	end
	c.station("matSpot", -2, 0.3, cv)
	-- 무대
	local stage =
		c.part("Stage", V(W - 0.1, stageH, 5.1), 0, stageH / 2, D - 2.6, 0, rgb(168, 118, 72))
	stage.Material = Enum.Material.WoodPlanks
	c.part(
		"StageFace",
		V(W - 0.1, stageH - 0.06, 0.04),
		0,
		stageH / 2,
		stageV + 0.02,
		0,
		rgb(120, 78, 48)
	).Material =
		Enum.Material.Wood
	for _, e in { -1, 1 } do
		for i = 0, 3 do
			local h = stageH * (i + 1) / 5
			c.part(
				"StageStep",
				V(1.4, h, 0.3),
				e * (W / 2 - 1.4),
				h / 2,
				stageV - 1.05 + i * 0.3,
				0,
				rgb(150, 104, 64)
			).Material =
				Enum.Material.Wood
		end
		-- 무대 옆벽
		c.part(
			"StageWing",
			V(2.6, H - stageH, 0.16),
			e * (W / 2 - 1.35),
			(H + stageH) / 2,
			stageV + 0.7,
			0,
			rgb(226, 214, 194)
		)
	end
	c.part(
		"StageTop",
		V(W - 5.2, H - 5.2, 0.16),
		0,
		(H + 5.2) / 2,
		stageV + 0.7,
		0,
		rgb(226, 214, 194)
	)
	c.part(
		"StageBack",
		V(W - 0.3, H - stageH, 0.06),
		0,
		(H + stageH) / 2,
		D - 0.2,
		0,
		rgb(92, 34, 44)
	).Material =
		Enum.Material.Fabric
	-- 막: 닫힌 채로 시작하고 미션이 연다(MissionService 의 curtain 효과)
	local open = (W - 5.4) / 2
	for _, e in { -1, 1 } do
		local cur = c.part(
			"StageCurtain",
			V(open, 4.4, 0.14),
			e * open / 2,
			stageH + 2.2,
			stageV + 0.9,
			0,
			rgb(150, 26, 40)
		)
		cur.Material = Enum.Material.Fabric
		cur.CanCollide = false
		cur:SetAttribute("Side", e)
		local val = c.part(
			"StageValance",
			V(open, 0.6, 0.18),
			e * open / 2,
			5.0,
			stageV + 0.62,
			0,
			rgb(170, 34, 46)
		)
		val.Material = Enum.Material.Fabric
		val.CanCollide = false
	end
	for i = -1, 1 do
		local lamp = c.part("StageLamp", V(0.28, 0.24, 0.34), i * 3, H - 0.9, stageV - 1.2, 0, INK)
		lamp.CanCollide = false
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Back
		light.Angle = 60
		light.Range = 40
		light.Brightness = 5
		light.Color = ({ rgb(255, 210, 160), WHITE, rgb(180, 210, 255) })[i + 2]
		light.Enabled = false
		light.Shadows = false
		light.Parent = lamp
		lamp.CFrame *= CFrame.Angles(math.rad(50), 0, 0)
	end
	c.station("curtain", W / 2 - 3.2, stageH + 1.0, stageV + 0.35)
	c.putAt("micStand", 0, stageH, stageV + 0.4, 0)
	c.station("mic", 0, stageH + 1.0, stageV + 0.4)
	c.putAt("piano", -W / 2 + 3.6, stageH, stageV + 2.4, faceU(1))
	c.putAt("pianoStool", -W / 2 + 4.4, stageH, stageV + 2.4, faceU(1))
	c.station("piano", -W / 2 + 4.8, stageH + 0.9, stageV + 2.4)
	c.put("console", W / 2 - 0.8, stageV - 3.4, faceU(-1))
	c.station("console", W / 2 - 1.4, 1.0, stageV - 3.4)
	-- 객석 두 줄
	for r = 0, 1 do
		for i = -1, 1 do
			c.put("chairRow", i * 3.3, stageV - 2.2 - r * 1.1, PI)
		end
	end
	c.station("chairs1", -3.3, 0.8, stageV - 3.9)
	c.station("chairs2", 3.3, 0.8, stageV - 3.9)
	c.person("sit", 0, stageV - 2.2, PI, "pupil")
	c.person("sit", 0.56, stageV - 3.3, PI, "pupil")
	c.person("stand", 2, cv + 2.5, faceU(1), "pupil")
	c.person("stand", 3.5, cv - 2.2, faceU(1), "pupil")
	c.board(0, 5.45, stageV + 0.6, 0, 6.0, 0.9, rgb(250, 248, 240), {
		{ text = "학 예 회", color = rgb(150, 26, 40), y = 0.5, h = 0.7 },
	})
	-- 옆벽 안전 매트와 높은 창
	for _, e in { -1, 1 } do
		c.part(
			"WallPad",
			V(0.08, 1.9, half * 2),
			e * (W / 2 - 0.08),
			0.95,
			cv,
			0,
			rgb(70, 120, 150)
		).Material =
			Enum.Material.Fabric
		for i = 0, 4 do
			local v = 3.2 + i * 3.4
			c.part(
				"HighWindow",
				V(0.04, 1.6, 2.4),
				e * (W / 2 - 0.04),
				5.6,
				v,
				0,
				rgb(206, 226, 238)
			).Material =
				Enum.Material.Neon
			for _, d in { -1.2, 0, 1.2 } do
				c.part(
					"HighWindowBar",
					V(0.06, 1.7, 0.07),
					e * (W / 2 - 0.05),
					5.6,
					v + d,
					0,
					WHITE
				)
			end
		end
	end
	for r = 0, 2 do
		for _, e in { -1, 1 } do
			local bulb =
				c.part("GymLight", V(0.6, 0.12, 0.6), e * W / 4, H - 0.4, 4 + r * 7, 0, WHITE)
			bulb.Material = Enum.Material.Neon
			local l = Instance.new("PointLight")
			l.Range = 38
			l.Brightness = 0.7
			l.Shadows = false
			l.Parent = bulb
		end
	end
end

local WARM, COOL = rgb(255, 238, 208), rgb(248, 250, 255)
local WOOD = { Enum.Material.WoodPlanks, "", rgb(196, 160, 116) }
local TILE = { Enum.Material.CeramicTiles, "RoTileSmall", rgb(206, 208, 204) }

return {
	layouts = {
		classroom = classroom,
		library = library,
		science = science,
		staff = staff,
		nurse = nurse,
		schoolMusic = schoolMusic,
		lobby = lobby,
		cafeteria = cafeteria,
		gymhall = gymhall,
	} :: { [string]: (any) -> () },
	trims = {
		classroom = {
			panel = rgb(214, 226, 206),
			base = rgb(120, 146, 110),
			light = COOL,
			floor = WOOD,
		},
		library = {
			panel = rgb(206, 178, 138),
			base = rgb(130, 96, 62),
			light = WARM,
			floor = WOOD,
		},
		science = {
			panel = rgb(200, 212, 222),
			base = rgb(92, 112, 130),
			light = COOL,
			floor = TILE,
		},
		staff = { base = rgb(100, 104, 108), light = COOL, floor = TILE },
		nurse = {
			panel = rgb(196, 226, 220),
			base = rgb(110, 160, 150),
			light = COOL,
			floor = TILE,
		},
		schoolMusic = {
			panel = rgb(222, 206, 226),
			base = rgb(130, 104, 140),
			light = WARM,
			floor = WOOD,
		},
		lobby = { panel = rgb(196, 176, 146), base = rgb(110, 90, 66), light = WARM, floor = TILE },
		cafeteria = {
			panel = rgb(196, 220, 200),
			base = rgb(74, 140, 110),
			light = COOL,
			floor = TILE,
		},
		gymhall = {
			panel = rgb(176, 130, 84),
			material = Enum.Material.WoodPlanks,
			base = rgb(96, 66, 42),
			light = COOL,
			floor = { Enum.Material.WoodPlanks, "", rgb(214, 176, 124) },
		},
	} :: { [string]: any },
}
