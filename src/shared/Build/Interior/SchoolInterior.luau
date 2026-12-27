--!strict
-- SchoolInterior: 강남초등학교 본관·서관 1층, 강남마루(1층 급식실, 2층 강당 겸 체육관)의 벽·창·문·계단.
--
-- - School.luau 는 건물을 통짜 상자로 짓는다. 여기서 1층(강남마루는 전 층)을 비우고 벽을 다시 세운다.
-- - 방마다 Model 을 District 아래에 하나씩 두고(ShopFloor + interior 속성) 가구는 ShopFit·SchoolRooms 가 놓는다.
--   미션·사람도 가게와 같은 방식으로 이 방들을 찾는다.
-- - 동(棟) 좌표: a = 복도 방향, b = 바깥벽(복도 쪽)에서 안쪽, y = 높이. 단위 m.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local RoomShell = require(script.Parent.RoomShell)

local SchoolInterior = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB

local WALL = rgb(236, 232, 220)
local FLOOR = rgb(200, 194, 180)
local FRAME = rgb(242, 242, 238)
local DOORC = rgb(150, 112, 74)

local OUT_T, IN_T, LINING = 0.22, 0.12, 0.04
local FH = 3.8 -- 학교 층고(Blocks.luau)
local FLOOR_Y = 0.12
local CORRIDOR = 2.9 -- 복도 벽 중심까지
local SILL, HEAD = 1.1, 2.86 -- 외관 창(School.luau) 높이

type Hole = { a: number, w: number, y0: number, y1: number, glass: boolean? }
type RoomSpec = { a0: number, a1: number, kind: string, name: string }

local function part(
	parent: Instance,
	name: string,
	frame: CFrame,
	size: Vector3,
	at: Vector3,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size * SPM
	p.CFrame = frame * CFrame.new(at * SPM)
	p.CanCollide = collide ~= false
	p.CanTouch = false
	p.Parent = parent
	return p
end

-- a 방향 벽(b 고정)에 구멍을 뚫어 세운다. glass 구멍에는 창틀과 유리를 끼운다.
local function wall(
	parent: Instance,
	name: string,
	frame: CFrame,
	a0: number,
	a1: number,
	b: number,
	y0: number,
	y1: number,
	t: number,
	holes: { Hole },
	look: { color: Color3, material: Enum.Material?, variant: string? },
	thin: boolean? -- 안감: 창틀을 다시 끼우지 않고 부딪히지 않는다
)
	local function slab(from: number, to: number, low: number, high: number)
		if to - from > 0.03 and high - low > 0.03 then
			local p = part(
				parent,
				name,
				frame,
				V(to - from, high - low, t),
				V((from + to) / 2, (low + high) / 2, b),
				look.color,
				look.material,
				not thin
			)
			p.MaterialVariant = look.variant or ""
		end
	end
	local list = table.clone(holes)
	table.sort(list, function(p, q)
		return p.a < q.a
	end)
	local from = a0
	for _, h in list do
		local h0, h1 = math.max(h.a - h.w / 2, a0), math.min(h.a + h.w / 2, a1)
		if h1 - h0 > 0.1 then
			slab(from, h0, y0, y1)
			slab(h0, h1, y0, h.y0)
			slab(h0, h1, h.y1, y1)
			from = h1
			if h.glass and not thin then
				local w, hh = h1 - h0, h.y1 - h.y0
				local ca, cy = (h0 + h1) / 2, (h.y0 + h.y1) / 2
				local pane = part(
					parent,
					"SchoolPane",
					frame,
					V(w, hh, 0.03),
					V(ca, cy, b),
					rgb(196, 216, 224),
					Enum.Material.Glass
				)
				pane.Transparency = 0.72
				pane.Reflectance = 0.06
				for _, y in { h.y0 + 0.03, h.y1 - 0.03 } do
					part(
						parent,
						"SchoolSash",
						frame,
						V(w, 0.06, 0.1),
						V(ca, y, b),
						FRAME,
						nil,
						false
					)
				end
				local n = math.max(1, math.floor(w / 1.3 + 0.5))
				for i = 0, n do
					local x = math.clamp(h0 + w * i / n, h0 + 0.03, h1 - 0.03)
					part(
						parent,
						"SchoolSash",
						frame,
						V(0.06, hh, 0.1),
						V(x, cy, b),
						FRAME,
						nil,
						false
					)
				end
			end
		end
	end
	slab(from, a1, y0, y1)
end

-- 복도에 직각으로 서는 벽
local function cross(
	parent: Instance,
	frame: CFrame,
	a: number,
	b0: number,
	b1: number,
	y0: number,
	y1: number
)
	part(
		parent,
		"SchoolWall",
		frame,
		V(IN_T, y1 - y0, b1 - b0),
		V(a, (y0 + y1) / 2, (b0 + b1) / 2),
		WALL
	)
end

-- 방 이름표(복도 쪽으로 튀어나온 양면 표지)
local function plate(parent: Instance, frame: CFrame, a: number, b: number, words: string)
	local p = part(
		parent,
		"RoomPlate",
		frame,
		V(0.03, 0.24, 0.62),
		V(a, 2.45, b - 0.38),
		rgb(46, 104, 84),
		nil,
		false
	)
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(310, 120)
		gui.LightInfluence = 0.5
		gui.MaxDistance = 60
		gui.Parent = p
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.06, 0.16)
		t.Size = UDim2.fromScale(0.88, 0.68)
		t.Text = words
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextScaled = true
		t.FontFace = Font.new(Geometry.KOREAN_FONT)
		t.Parent = gui
	end
end

-- 방 모델: ShopFit 이 읽는 바닥·천장·출입문. frame 의 b = 0 이 문이 있는 벽이다.
local function room(
	district: Instance,
	frame: CFrame,
	spec: RoomSpec,
	depth: number,
	y: number,
	h: number,
	doorA: number,
	slabT: number?
): Model
	local model = Instance.new("Model")
	model.Name = "강남초 " .. spec.name
	local w = spec.a1 - spec.a0
	local mid = (spec.a0 + spec.a1) / 2
	local t = slabT or 0.06
	part(model, "ShopFloor", frame, V(w, t, depth), V(mid, y - t / 2, depth / 2), FLOOR)
	part(
		model,
		"ShopCeiling",
		frame,
		V(w, 0.05, depth),
		V(mid, y + h + 0.03, depth / 2),
		rgb(240, 240, 236)
	)
	model:SetAttribute("interior", spec.kind)
	model:SetAttribute("shopEnriched", true)
	model:SetAttribute("schoolRoom", true)
	model:SetAttribute("openingWorldCF", frame * CFrame.new(V(doorA, y + 1.1, 0) * SPM))
	model.Parent = district
	return model
end

-- 통짜 몸통에서 아래를 비운다. 되풀이해도 한 번만 줄인다.
local function raise(body: BasePart, bottom: number)
	if body:GetAttribute("hollowed") then
		return
	end
	body:SetAttribute("hollowed", true)
	local top = body.Position.Y + body.Size.Y / 2
	local low = bottom * SPM
	if top - low < 0.5 then
		body.Transparency = 1
		body.CanCollide = false
		body.CanQuery = false
		body.CastShadow = false
		return
	end
	body.Size = V(body.Size.X, top - low, body.Size.Z)
	body.Position = V(body.Position.X, low + (top - low) / 2, body.Position.Z)
end

-- 문·창 앞을 지나는 외관 장식(기둥·창살)을 문 위로 줄인다
local function clearDoors(school: Instance, prefix: string, frame: CFrame, doors: { Hole })
	for _, d in school:GetDescendants() do
		if
			d:IsA("BasePart")
			and string.sub(d.Name, 1, #prefix) == prefix
			and (string.find(d.Name, "_WinMullion_") or string.find(d.Name, "_WinPier_"))
		then
			local at = frame:PointToObjectSpace(d.Position) / SPM
			if math.abs(at.Z) < 0.6 then
				for _, h in doors do
					if math.abs(at.X - h.a) < h.w / 2 + 0.3 then
						local top, low = d.Position.Y + d.Size.Y / 2, (h.y1 + 0.1) * SPM
						d.Size = V(d.Size.X, top - low, d.Size.Z)
						d.Position = V(d.Position.X, (top + low) / 2, d.Position.Z)
						break
					end
				end
			end
		end
	end
end

-- 복도식 1층. outer = 복도 쪽 바깥벽의 문, win = 바깥벽 창 범위
local function wing(
	district: Instance,
	school: Instance,
	shell: Instance,
	prefix: string,
	frame: CFrame,
	len: number,
	depth: number,
	brick: { color: Color3, material: Enum.Material?, variant: string? },
	outer: { Hole },
	win: { { number } },
	rooms: { RoomSpec },
	ends: { Hole } -- a = 0 쪽 끝벽의 문(a 자리에 b 를 넣는다)
)
	local plain = { color = WALL }
	-- 옛 1층 창(통짜 유리 띠)과 허리띠를 걷는다
	for _, d in school:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, 1, #prefix) == prefix then
			local n = d.Name
			local strip = string.find(n, "_WinFrame_")
				or string.find(n, "_InteriorBacking_")
				or string.find(n, "_WinGlass_")
				or string.find(n, "_WinTransom_")
			if (strip and string.find(n, "_F1$")) or n == prefix .. "_band_1" then
				d:Destroy()
			end
		end
	end
	clearDoors(school, prefix, frame, outer)

	part(
		shell,
		"SchoolFloor",
		frame,
		V(len, FLOOR_Y, depth),
		V(len / 2, FLOOR_Y / 2, depth / 2),
		FLOOR
	).MaterialVariant =
		""
	part(
		shell,
		"SchoolCeiling",
		frame,
		V(len, 0.12, depth - 0.1),
		V(len / 2, FH - 0.06, depth / 2),
		rgb(240, 240, 236)
	)
	-- 복도 쪽 바깥벽: 문과 창
	local front = table.clone(outer)
	for _, w in win do
		table.insert(front, {
			a = (w[1] + w[2]) / 2,
			w = w[2] - w[1],
			y0 = SILL,
			y1 = HEAD,
			glass = true,
		})
	end
	wall(shell, "SchoolOuter", frame, 0, len, OUT_T / 2, 0, FH, OUT_T, front, brick)
	wall(
		shell,
		"SchoolLining",
		frame,
		0,
		len,
		OUT_T + LINING / 2,
		0,
		FH - 0.1,
		LINING,
		front,
		plain,
		true
	)
	-- 허리띠
	local belt: { Hole } = {}
	for _, h in outer do
		table.insert(belt, { a = h.a, w = h.w + 0.2, y0 = 0, y1 = 3 })
	end
	wall(shell, "SchoolBelt", frame, 0, len, -0.06, 0.76, 1.06, 0.12, belt, { color = FRAME }, true)
	-- 방 쪽 바깥벽
	local back: { Hole } = {}
	for _, r in rooms do
		if r.kind ~= "lobby" then
			table.insert(back, {
				a = (r.a0 + r.a1) / 2,
				w = r.a1 - r.a0 - 0.9,
				y0 = SILL,
				y1 = HEAD,
				glass = true,
			})
		end
	end
	wall(shell, "SchoolOuter", frame, 0, len, depth - OUT_T / 2, 0, FH, OUT_T, back, brick)
	wall(
		shell,
		"SchoolLining",
		frame,
		0,
		len,
		depth - OUT_T - LINING / 2,
		0,
		FH - 0.1,
		LINING,
		back,
		plain,
		true
	)
	wall(
		shell,
		"SchoolBelt",
		frame,
		0,
		len,
		depth + 0.06,
		0.76,
		1.06,
		0.12,
		{},
		{ color = FRAME },
		true
	)
	-- 양 끝벽
	local turn = CFrame.Angles(0, -math.pi / 2, 0) -- a → b 방향
	local endFrame = frame * turn
	wall(shell, "SchoolOuter", endFrame, 0, depth, -OUT_T / 2, 0, FH, OUT_T, ends, brick)
	wall(shell, "SchoolOuter", endFrame, 0, depth, -len + OUT_T / 2, 0, FH, OUT_T, {}, brick)

	-- 복도 벽: 방마다 미닫이문 둘, 가운데 창. 현관은 트고 방이 없는 끝은 막는다.
	local holes: { Hole } = {}
	local doorTop = 2.15 + FLOOR_Y
	for _, r in rooms do
		if r.kind == "lobby" then
			table.insert(holes, { a = (r.a0 + r.a1) / 2, w = r.a1 - r.a0 - 0.3, y0 = 0, y1 = 3.2 })
			continue
		end
		for i, a in { r.a0 + 0.95, r.a1 - 0.95 } do
			table.insert(holes, { a = a, w = 1.1, y0 = 0, y1 = doorTop })
			-- 열어 둔 미닫이 문짝
			local side = if i == 1 then 1 else -1
			local leaf = part(
				shell,
				"SlidingDoor",
				frame,
				V(1.1, 2.12, 0.05),
				V(a + side * 1.02, FLOOR_Y + 1.06, CORRIDOR + 0.12),
				DOORC,
				Enum.Material.Wood,
				false
			)
			part(
				shell,
				"SlidingDoorPane",
				leaf.CFrame,
				V(0.7, 0.8, 0.06),
				V(0, 0.4, 0),
				rgb(214, 228, 232),
				Enum.Material.SmoothPlastic,
				false
			)
		end
		local w0, w1 = r.a0 + 2.2, r.a1 - 2.2
		if w1 - w0 > 1 then
			table.insert(holes, {
				a = (w0 + w1) / 2,
				w = w1 - w0,
				y0 = 1.1,
				y1 = 2.3,
				glass = true,
			})
		end
		plate(shell, frame, r.a0 + 0.25, CORRIDOR - 0.06, r.name)
	end
	wall(shell, "SchoolWall", frame, 0, len, CORRIDOR, 0, FH - 0.1, IN_T, holes, plain)
	-- 방 사이 벽
	local edges: { number } = {}
	for i, r in rooms do
		if i == 1 or rooms[i - 1].a1 < r.a0 - 0.05 then
			table.insert(edges, r.a0)
		end
		table.insert(edges, r.a1)
	end
	for _, a in edges do
		cross(shell, frame, a, CORRIDOR, depth - OUT_T, 0, FH - 0.1)
	end
	-- 방
	local inner = frame * CFrame.new(V(0, 0, CORRIDOR + IN_T / 2) * SPM)
	for _, r in rooms do
		local spec = { a0 = r.a0 + IN_T / 2, a1 = r.a1 - IN_T / 2, kind = r.kind, name = r.name }
		local door = if r.kind == "lobby" then (r.a0 + r.a1) / 2 else r.a0 + 0.95
		room(
			district,
			inner,
			spec,
			depth - CORRIDOR - IN_T / 2 - OUT_T - LINING,
			FLOOR_Y + 0.03,
			3.3,
			door
		)
	end
	-- 복도 천장 등
	for a = 3, len - 2, 5 do
		local lamp = part(
			shell,
			"CorridorLamp",
			frame,
			V(1.2, 0.04, 0.24),
			V(a, FH - 0.15, 1.5),
			rgb(250, 250, 246),
			Enum.Material.Neon,
			false
		)
		if math.floor(a / 5) % 2 == 0 then
			local l = Instance.new("PointLight")
			l.Range = 24
			l.Brightness = 0.5
			l.Shadows = false
			l.Parent = lamp
		end
	end
end

-- 강남마루: 1층 급식실, 북쪽 계단, 2층 강당 겸 체육관
local function hall(
	district: Instance,
	school: Instance,
	shell: Instance,
	frame: CFrame, -- a = 남쪽, b = 서쪽, 원점 = 북동 모서리
	len: number,
	depth: number,
	low: BasePart,
	up: BasePart
)
	local plain = { color = WALL }
	local function look(p: BasePart): any
		return { color = p.Color, material = p.Material, variant = p.MaterialVariant }
	end
	local lowTop = (low.Position.Y + low.Size.Y / 2) / SPM
	local upTop = (up.Position.Y + up.Size.Y / 2) / SPM
	local doors: { Hole } = {
		{ a = 1.25, w = 1.5, y0 = 0, y1 = 2.4 },
		{ a = 11.75, w = 2.4, y0 = 0, y1 = 2.6 },
	}
	for _, d in school:GetDescendants() do
		if d:IsA("BasePart") and string.find(d.Name, "^SouthAnnex_") then
			local at = frame:PointToObjectSpace(d.Position) / SPM
			local size = d.Size / SPM
			if string.find(d.Name, "_band_") or string.find(d.Name, "_roofcap") then
				d:Destroy() -- 통짜 띠: 비운 실내를 가로지른다
			elseif math.abs(at.Z) < 0.5 and at.Y < 2.9 then
				for _, h in doors do
					if math.abs(at.X - h.a) < (h.w + math.max(size.X, size.Z)) / 2 then
						d:Destroy()
						break
					end
				end
			end
		end
	end
	raise(low, 100)
	raise(up, 100)
	local endFrame = frame * CFrame.Angles(0, -math.pi / 2, 0)
	for _, level in { { 0, lowTop, look(low), doors }, { lowTop, upTop, look(up), {} } } :: { any } do
		local y0, y1, skin, holes = level[1], level[2], level[3], level[4]
		wall(shell, "SchoolOuter", frame, 0, len, OUT_T / 2, y0, y1, OUT_T, holes, skin)
		wall(shell, "SchoolOuter", frame, 0, len, depth - OUT_T / 2, y0, y1, OUT_T, {}, skin)
		wall(shell, "SchoolOuter", endFrame, 0, depth, -OUT_T / 2, y0, y1, OUT_T, {}, skin)
		wall(shell, "SchoolOuter", endFrame, 0, depth, -len + OUT_T / 2, y0, y1, OUT_T, {}, skin)
		wall(
			shell,
			"SchoolLining",
			frame,
			0,
			len,
			OUT_T + LINING / 2,
			y0,
			y1,
			LINING,
			holes,
			plain,
			true
		)
		wall(
			shell,
			"SchoolLining",
			frame,
			0,
			len,
			depth - OUT_T - LINING / 2,
			y0,
			y1,
			LINING,
			{},
			plain,
			true
		)
		wall(
			shell,
			"SchoolLining",
			endFrame,
			0,
			depth,
			-OUT_T - LINING / 2,
			y0,
			y1,
			LINING,
			{},
			plain,
			true
		)
		wall(
			shell,
			"SchoolLining",
			endFrame,
			0,
			depth,
			-len + OUT_T + LINING / 2,
			y0,
			y1,
			LINING,
			{},
			plain,
			true
		)
	end
	part(
		shell,
		"SchoolFloor",
		frame,
		V(len, FLOOR_Y, depth),
		V(len / 2, FLOOR_Y / 2, depth / 2),
		FLOOR
	)
	-- 문틀
	for _, h in doors do
		for _, e in { -1, 1 } do
			part(
				shell,
				"HallDoorFrame",
				frame,
				V(0.08, h.y1, 0.32),
				V(h.a + e * (h.w / 2 - 0.04), h.y1 / 2, 0.1),
				rgb(70, 74, 80),
				Enum.Material.Metal,
				false
			)
		end
		part(
			shell,
			"HallDoorFrame",
			frame,
			V(h.w, 0.1, 0.32),
			V(h.a, h.y1 - 0.05, 0.1),
			rgb(70, 74, 80),
			Enum.Material.Metal,
			false
		)
	end
	-- 계단실
	local HALL = 2.3 -- 계단실 벽 a
	local TOP = FH + FLOOR_Y
	wall(shell, "SchoolWall", endFrame, OUT_T, depth - OUT_T, -HALL, 0, FH - 0.2, IN_T, {
		{ a = 1.3, w = 1.5, y0 = 0, y1 = 2.4 },
	}, plain)
	local steps = 24
	local b0, run = 2.3, 0.29
	for i = 1, steps do
		local h = (TOP - FLOOR_Y) * i / steps
		part(
			shell,
			"SchoolStep",
			frame,
			V(HALL - OUT_T - 0.1, 0.17, run + 0.02),
			V((HALL + OUT_T) / 2, FLOOR_Y + h - 0.085, b0 + (i - 0.5) * run),
			if i % 2 == 0 then rgb(186, 182, 172) else rgb(178, 174, 164),
			Enum.Material.Concrete
		)
	end
	local bTop = b0 + steps * run
	-- 2층 바닥: 계단 북쪽 띠의 도착 자리
	part(
		shell,
		"SchoolFloor",
		frame,
		V(HALL - OUT_T, 0.3, depth - OUT_T - bTop),
		V((HALL + OUT_T) / 2, TOP - 0.15, (bTop + depth - OUT_T) / 2),
		FLOOR
	)
	-- 난간
	local rail = rgb(96, 100, 106)
	for _, y in { 0.35, 0.7, 1.05 } do
		part(
			shell,
			"SchoolRail",
			frame,
			V(0.05, 0.05, bTop - OUT_T),
			V(HALL + 0.02, TOP + y, (bTop + OUT_T) / 2),
			rail,
			Enum.Material.Metal,
			false
		)
	end
	local guard = part(
		shell,
		"SchoolRailGuard",
		frame,
		V(0.06, 1.1, bTop - OUT_T),
		V(HALL + 0.02, TOP + 0.55, (bTop + OUT_T) / 2),
		WALL
	)
	guard.Transparency = 1
	guard.CanQuery = false
	plate(shell, frame, 2.2, 0.06, "강당 · 체육관")
	plate(shell, frame, 13.3, 0.06, "급식실")

	local cafe = {
		a0 = HALL + IN_T / 2,
		a1 = len - OUT_T - LINING,
		kind = "cafeteria",
		name = "급식실",
	}
	local inner = frame * CFrame.new(V(0, 0, OUT_T + LINING) * SPM)
	room(district, inner, cafe, depth - 2 * (OUT_T + LINING), FLOOR_Y + 0.03, 3.3, 11.75)
	-- 체육관은 북쪽(계단 쪽)을 앞으로 본다: a = 동쪽, b = 남쪽
	local gym = {
		a0 = -(depth - OUT_T - LINING),
		a1 = -(OUT_T + LINING),
		kind = "gymhall",
		name = "강당 · 체육관",
	}
	local gymFrame = frame * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(V(0, 0, 0))
	-- 회전 뒤: 새 x = -b, 새 z = a
	room(
		district,
		gymFrame * CFrame.new(V(0, 0, HALL) * SPM),
		gym,
		len - HALL - OUT_T - LINING,
		TOP,
		upTop - TOP - 0.06,
		-(bTop + 0.6),
		0.3
	)
end

-- 운동장 달리기: 출발선과 반환 깃발 넷. 가게가 아니라 자리만 가진 모델이다.
local function field(district: Instance, pl: any, params: any)
	local f = params.field
	if not f then
		return
	end
	local model = Instance.new("Model")
	model.Name = "강남초 운동장"
	local folder = Instance.new("Folder")
	folder.Name = "ShopFit"
	folder.Parent = model
	local frame: CFrame = pl.toWorldCF(CFrame.new(V(f.offsetX, 0, f.offsetZ) * SPM))
	local hw, hd = f.width / 2 - 5, f.depth / 2 - 5
	local function station(name: string, u: number, v: number)
		local p = part(folder, "Station", frame, V(0.4, 0.4, 0.4), V(u, 0.9, v), WALL, nil, false)
		p.Transparency = 1
		p.CanQuery = false
		p:SetAttribute("Station", name)
	end
	station("counter", 6, -hd - 2)
	station("start", 0, -hd)
	station("flag1", hw, -hd)
	station("flag2", hw, hd)
	station("flag3", -hw, hd)
	station("flag4", -hw, -hd)
	for _, at in { { hw, -hd }, { hw, hd }, { -hw, hd }, { -hw, -hd } } do
		part(
			folder,
			"FieldPole",
			frame,
			V(0.04, 2, 0.04),
			V(at[1] + 0.8, 1, at[2]),
			FRAME,
			nil,
			false
		)
		part(
			folder,
			"FieldFlag",
			frame,
			V(0.5, 0.34, 0.02),
			V(at[1] + 1.07, 1.8, at[2]),
			rgb(206, 48, 44),
			Enum.Material.Fabric,
			false
		)
	end
	part(folder, "StartLine", frame, V(0.1, 0.02, 4), V(0, 0.1, -hd), FRAME, nil, false)
	model:SetAttribute("shopFit", "field")
	model:SetAttribute("schoolRoom", true)
	model.Parent = district
end

-- 학교 모델에 실내를 짓는다(한 번만).
function SchoolInterior.build(schoolModel: Model, record: any): boolean
	if schoolModel:GetAttribute("interiorsBuilt") == true then
		return false
	end
	local district = schoolModel.Parent
	local params = (record :: any).params or {}
	if not district or not (params.main and params.westWing and params.annex) then
		return false
	end
	local pl = RoomShell.placerFor(record)
	local shell = Instance.new("Folder")
	shell.Name = "SchoolInteriorShell"
	shell.Parent = schoolModel

	local function body(name: string): BasePart?
		local b = schoolModel:FindFirstChild(name, true)
		return if b and b:IsA("BasePart") then b else nil
	end
	local function look(b: BasePart): any
		return { color = b.Color, material = b.Material, variant = b.MaterialVariant }
	end
	local main, west, annex = params.main, params.westWing, params.annex

	-- 본관: 복도는 남쪽(운동장). a 는 동쪽 끝에서 서쪽으로.
	local mainBody = body("MainBuilding")
	if mainBody then
		raise(mainBody, FH)
		local east = main.offsetX + main.width / 2
		local frame = pl.toWorldCF(
			CFrame.new(V(east, 0, main.offsetZ + main.depth / 2) * SPM)
				* CFrame.Angles(0, math.pi, 0)
		)
		local function span(kind: string, name: string, u0: number, u1: number): RoomSpec
			return { a0 = east - u1, a1 = east - u0, kind = kind, name = name }
		end
		local function door(u: number, w: number, h: number): Hole
			return { a = east - u, w = w, y0 = 0, y1 = h }
		end
		wing(
			district,
			schoolModel,
			shell,
			"MainBuilding",
			frame,
			main.width,
			main.depth,
			look(mainBody),
			{
				door(69.5, 1.4, 2.4),
				door(51.5, 3.0, 2.6),
				door(35.5, 1.4, 2.4),
				door(11.8, 1.8, 2.4),
			},
			{
				{ east - 63.6, east - 53.6 },
				{ east - 49.4, east - 36.6 },
				{ east - 34.4, east - 14.6 },
			},
			{
				span("classroom", "4학년 교실", 84.2, 92.8),
				span("science", "과학실", 75.2, 84.2),
				span("classroom", "3학년 교실", 66.2, 75.2),
				span("staff", "교무실", 57.2, 66.2),
				span("lobby", "현관", 49.0, 57.2),
				span("nurse", "보건실", 41.4, 49.0),
				span("library", "도서실", 32.4, 41.4),
				span("classroom", "2학년 교실", 23.4, 32.4),
				span("classroom", "1학년 교실", 14.4, 23.4),
			},
			{}
		)
	end

	-- 서관: 복도는 동쪽(운동장). a 는 북쪽 끝(본관)에서 남쪽으로.
	local westBody = body("WestWing")
	if westBody then
		raise(westBody, FH)
		local east = west.offsetX + west.width / 2
		local north = west.offsetZ - west.depth / 2
		local frame =
			pl.toWorldCF(CFrame.new(V(east, 0, north) * SPM) * CFrame.Angles(0, -math.pi / 2, 0))
		wing(
			district,
			schoolModel,
			shell,
			"WestWing",
			frame,
			west.depth,
			west.width,
			look(westBody),
			{ { a = 16.6, w = 1.4, y0 = 0, y1 = 2.4 }, { a = 28.6, w = 1.4, y0 = 0, y1 = 2.4 } },
			{ { 6.3, 15.5 }, { 17.7, 27.5 }, { 29.7, 39.0 } },
			{
				{ a0 = 6.1, a1 = 17.1, kind = "schoolMusic", name = "음악실" },
				{ a0 = 17.1, a1 = 28.1, kind = "classroom", name = "5학년 교실" },
				{ a0 = 28.1, a1 = 39.1, kind = "classroom", name = "6학년 교실" },
			},
			{ { a = east - 11.8, w = 1.8, y0 = 0, y1 = 2.4 } }
		)
	end

	local low, up = body("SouthAnnex"), body("SouthAnnexUpperGym")
	if low and up then
		local frame = pl.toWorldCF(
			CFrame.new(V(annex.offsetX + annex.width / 2, 0, annex.offsetZ - annex.depth / 2) * SPM)
				* CFrame.Angles(0, -math.pi / 2, 0)
		)
		hall(district, schoolModel, shell, frame, annex.depth, annex.width, low, up)
	end
	field(district, pl, params)

	schoolModel:SetAttribute("gymKind", "GangnamMaru")
	schoolModel:SetAttribute("interiorsBuilt", true)
	return true
end

return SchoolInterior
