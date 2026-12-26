--!strict
-- SchoolInterior: 강남초등학교 본관/서관(WestWing)/강남마루(SouthAnnex)의 1층 실내.
-- School.luau는 건물을 솔리드 박스(buildBody)로 지었으므로 이 모듈이 몸통을 상층부만 남기고
-- 1층을 중공으로 바꾼 뒤 교실·복도·계단·교무실·급식실을 채운다.
-- 좌표는 학교 기록 좌표계(m)를 그대로 쓰고 RoomShell.placeBox가 +6.5° 회전까지 반영한다.
-- 파트 예산: 본관 ~180, 서관 ~70, 강남마루 ~30. 모든 실내 파트는 그림자를 끈다.

local Geometry = require(script.Parent.Parent.Geometry)
local RoomShell = require(script.Parent.RoomShell)
local DoorSet = require(script.Parent.DoorSet)

local SchoolInterior = {}

local WALL = Color3.fromRGB(232, 228, 216)
local FLOOR = Color3.fromRGB(206, 198, 180)
local DESK = Color3.fromRGB(196, 158, 112)
local CHAIR = Color3.fromRGB(90, 140, 190)
local BOARD = Color3.fromRGB(44, 110, 73)
local DOORC = Color3.fromRGB(120, 90, 60)
local LEGC = Color3.fromRGB(120, 124, 130)

local WALL_T = 0.2
local DOOR_W = 1.2
local DOOR_H = 2.2
local FH = 3.8 -- 학교 층고(Blocks.luau)
local CORRIDOR_D = 2.6 -- 남측 복도 폭(m)

-- ── 부품 헬퍼 ─────────────────────────────────────────────

local function box(
	pl: any,
	parent: Instance,
	name: string,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?
): Part
	return RoomShell.placeBox(pl, parent, {
		name = name,
		size = size,
		position = pos,
		color = color,
		material = material or Enum.Material.Concrete,
		canCollide = if canCollide ~= nil then canCollide else true,
		castShadow = false,
	})
end

-- 몸통(BasePart)을 상층부만 남긴다. 1층 몰딩 밴드는 중공 안에 뜨므로 보이지 않게 치운다.
local function shrinkToUpperFloors(body: BasePart, fh: number)
	local heightM = body.Size.Y / Geometry.m2s(1)
	local floors = math.max(1, math.floor(heightM / fh + 0.5))
	if floors < 2 then
		return
	end
	local upperH = (floors - 1) * fh
	body.Size = Vector3.new(body.Size.X, upperH * Geometry.m2s(1), body.Size.Z)
	body.CFrame = CFrame.new(body.Position.X, (fh + upperH / 2) * Geometry.m2s(1), body.Position.Z)
		* (body.CFrame - body.CFrame.Position)
	local parentModel = body.Parent
	if parentModel then
		local band1 = parentModel:FindFirstChild(body.Name .. "_band_1")
		if band1 and band1:IsA("BasePart") then
			band1.CanCollide = false
			band1.Transparency = 1
		end
	end
end

-- x축 방향 벽(fixed = 벽의 z 좌표)을 출입구 목록만 비우고 만든다.
local function wallWithOpenings(
	pl: any,
	parent: Instance,
	fixed: number,
	lo: number,
	hi: number,
	doors: { { x: number, w: number, h: number? } },
	namePrefix: string,
	color: Color3,
	fh: number,
	alongZ: boolean? -- 남북으로 뻗는 벽: fixed = x, lo..hi 와 문 자리 x = z
)
	-- 벽 길이 방향 좌표(along)를 실제 축에 놓는다
	local function at(along: number, y: number): Vector3
		return if alongZ then Vector3.new(fixed, y, along) else Vector3.new(along, y, fixed)
	end
	local function size(len: number, h: number): Vector3
		return if alongZ then Vector3.new(WALL_T, h, len) else Vector3.new(len, h, WALL_T)
	end
	local edges: { number } = { lo }
	for _, d in doors do
		table.insert(edges, d.x - d.w / 2)
		table.insert(edges, d.x + d.w / 2)
	end
	table.insert(edges, hi)
	table.sort(edges)
	-- 정렬된 경계에서 짝수번째 구간(시작-끝)은 벽, 개구부 상단에는 상인방을 얹는다.
	for i = 1, #edges - 1, 2 do
		local a, b = edges[i], edges[i + 1]
		if b - a >= 0.05 then
			box(
				pl,
				parent,
				string.format("%s_%d", namePrefix, i),
				size(b - a, fh),
				at((a + b) / 2, fh / 2),
				color
			)
		end
	end
	for _, d in doors do
		local h = d.h or DOOR_H
		if fh - h >= 0.05 then
			box(pl, parent, namePrefix .. "Header", size(d.w, fh - h), at(d.x, (h + fh) / 2), color)
		end
		-- 검증기용 개구부 위치 기록(첫 번째 출입구만 대표 기록)
		if not parent:GetAttribute("openingWorldCF") then
			local p0 = at(d.x, h / 2)
			local w0 = pl.toWorld(p0.X, p0.Y, p0.Z)
			parent:SetAttribute(
				"openingWorldCF",
				CFrame.new(w0) * CFrame.Angles(0, math.rad(pl.rotY + (if alongZ then 90 else 0)), 0)
			)
			parent:SetAttribute("openingDoorW", d.w)
			parent:SetAttribute("openingDoorH", h)
		end
	end
end

-- 교실 1칸: 칠판 + 교탁 + 책상 2줄 + 복도 쪽 문(hinge, 열림)
local function addClassroom(
	pl: any,
	model: Model,
	id: string,
	x0: number,
	x1: number,
	zBack: number,
	zCorr: number
)
	local w = x1 - x0
	if w < 3.0 then
		return
	end
	local cx = (x0 + x1) / 2
	local doorX = x0 + math.min(0.9, w / 2)
	local floorY = 0.06
	-- 칠판(뒷벽 쪽) + 교탁
	box(
		pl,
		model,
		id .. "Board",
		Vector3.new(math.min(w - 1.0, 4.0), 1.2, 0.1),
		Vector3.new(cx, 1.6, zBack + 0.16),
		BOARD,
		Enum.Material.SmoothPlastic,
		false
	)
	box(
		pl,
		model,
		id .. "TeacherTop",
		Vector3.new(1.2, 0.08, 0.6),
		Vector3.new(cx, 0.82 + floorY, zBack + 1.3),
		DESK,
		Enum.Material.Wood,
		false
	)
	box(
		pl,
		model,
		id .. "TeacherLeg",
		Vector3.new(1.0, 0.7, 0.4),
		Vector3.new(cx, 0.41 + floorY, zBack + 1.3),
		LEGC,
		Enum.Material.Metal,
		false
	)
	-- 책상 그리드(2줄, 복도를 바라봄)
	local cols = math.clamp(math.floor((w - 1.4) / 1.3), 1, 4)
	for r = 1, 2 do
		for c = 1, cols do
			local px = x0 + 0.9 + (w - 1.8) * (c - 0.5) / cols
			local pz = zBack + 2.7 + (zCorr - 0.4 - zBack - 2.7) * (r - 1)
			box(
				pl,
				model,
				string.format("%sDesk%d%d", id, r, c),
				Vector3.new(0.6, 0.06, 0.45),
				Vector3.new(px, 0.78 + floorY, pz),
				DESK,
				Enum.Material.Wood,
				false
			)
			box(
				pl,
				model,
				string.format("%sChair%d%d", id, r, c),
				Vector3.new(0.42, 0.45, 0.42),
				Vector3.new(px, 0.285 + floorY, pz + 0.55),
				CHAIR,
				Enum.Material.Plastic,
				false
			)
		end
	end
	-- 복도 쪽 문잎(hinge, 실제로 열림)
	local leaf = box(
		pl,
		model,
		id .. "DoorLeaf",
		Vector3.new(DOOR_W, DOOR_H, 0.08),
		Vector3.new(doorX, DOOR_H / 2 + floorY, zCorr),
		DOORC,
		Enum.Material.Wood
	)
	DoorSet.bindDoor(leaf, "school:" .. id .. "door", {
		kind = "hinge",
		openYaw = 95,
		startOpen = true,
		promptAnchor = leaf,
	})
end

-- 계단 1개(2층까지 6단)
local function addStairs(pl: any, model: Model, id: string, x: number, z0: number)
	for s = 1, 6 do
		box(
			pl,
			model,
			string.format("%sStep%d", id, s),
			Vector3.new(1.2, 0.3, 0.3),
			Vector3.new(x, 0.15 + 0.3 * (s - 1), z0 + 0.15 + 0.3 * (s - 1)),
			FLOOR
		)
	end
end

-- ── 공개 API ───────────────────────────────────────────────

-- 학교 모델(school-main)의 본관/서관/강남마루 1층에 실내를 짓는다(멱등).
function SchoolInterior.build(schoolModel: Model, record: any): boolean
	if schoolModel:GetAttribute("interiorsBuilt") == true then
		return false
	end
	local params = (record :: any).params or {}
	local pl = RoomShell.placerFor(record)
	local built = false

	local function findBody(name: string): BasePart?
		for _, d in schoolModel:GetDescendants() do
			if d:IsA("BasePart") and d.Name == name then
				return d :: BasePart
			end
		end
		return nil
	end

	-- ── 본관(MainBuilding) ──
	local main = params.main
	if main then
		local body = findBody("MainBuilding")
		if body then
			local mw: number = main.width or 101.4
			local md: number = main.depth or 12.2
			local mx: number = main.offsetX or 53.5
			local mz: number = main.offsetZ or -32.7
			shrinkToUpperFloors(body, FH)
			local x0, x1 = mx - mw / 2 + WALL_T, mx + mw / 2 - WALL_T
			local zBack, zFront = mz - md / 2 + WALL_T, mz + md / 2 - WALL_T
			local zCorr = zFront - CORRIDOR_D
			box(
				pl,
				schoolModel,
				"MainFloor",
				Vector3.new(mw, 0.12, md),
				Vector3.new(mx, 0.06, mz),
				FLOOR
			)
			box(
				pl,
				schoolModel,
				"MainCeiling",
				Vector3.new(mw, 0.2, md),
				Vector3.new(mx, FH - 0.1, mz),
				WALL
			)
			box(
				pl,
				schoolModel,
				"MainWallN",
				Vector3.new(mw, FH, WALL_T),
				Vector3.new(mx, FH / 2, zBack - WALL_T / 2),
				WALL
			)
			box(
				pl,
				schoolModel,
				"MainWallW",
				Vector3.new(WALL_T, FH, md - 2 * WALL_T),
				Vector3.new(x0 - WALL_T / 2, FH / 2, mz),
				WALL
			)
			box(
				pl,
				schoolModel,
				"MainWallE",
				Vector3.new(WALL_T, FH, md - 2 * WALL_T),
				Vector3.new(x1 + WALL_T / 2, FH / 2, mz),
				WALL
			)
			-- 남측 외벽: 정문(현관 캐노피 x = mx-2.0, 폭 3.0) + 교실 출입문 2
			local mainDoorX = mx - 2.0
			wallWithOpenings(pl, schoolModel, zFront + WALL_T / 2, mx - mw / 2, mx + mw / 2, {
				{ x = mx - 18.0, w = DOOR_W, h = DOOR_H },
				{ x = mainDoorX, w = 3.0, h = 2.6 },
				{ x = mx + 16.0, w = DOOR_W, h = DOOR_H },
			}, "MainWallS", WALL, FH)
			-- 복도 뒤 교실 칸막이(복도 벽) — 문만 비움
			local cellW = 12.0
			local cells = math.floor((x1 - x0) / cellW)
			local doors: { { x: number, w: number, h: number? } } = {}
			local parts: { number } = { x0 }
			for k = 1, cells - 1 do
				table.insert(parts, x0 + cellW * k)
			end
			table.insert(parts, x1)
			for k = 1, #parts - 1 do
				local a, b = parts[k], parts[k + 1]
				if b - a < 3.0 then
					continue
				end
				table.insert(doors, { x = a + 0.9, w = DOOR_W, h = DOOR_H })
			end
			wallWithOpenings(pl, schoolModel, zCorr, x0, x1, doors, "MainCorrWall", WALL, FH)
			-- 교실(칸 사이 세로 칸막이 포함)
			for k = 1, #parts - 1 do
				local a, b = parts[k], parts[k + 1]
				if b - a < 3.0 then
					continue
				end
				addClassroom(
					pl,
					schoolModel,
					string.format("MainRoom%d", k),
					a,
					b,
					zBack,
					zCorr - WALL_T / 2
				)
				if k > 1 then
					box(
						pl,
						schoolModel,
						string.format("MainDivider%d", k),
						Vector3.new(WALL_T, FH, zCorr - zBack),
						Vector3.new(a, FH / 2, (zBack + zCorr) / 2),
						WALL
					)
				end
			end
			-- 교무실(동측 끝 복도) 책상 + 급식실(서측 끝) 식대
			box(
				pl,
				schoolModel,
				"StaffDesk",
				Vector3.new(2.4, 0.8, 0.7),
				Vector3.new(x1 - 3.0, 0.46, zCorr + CORRIDOR_D / 2),
				DESK,
				Enum.Material.Wood,
				false
			)
			box(
				pl,
				schoolModel,
				"LunchCounter",
				Vector3.new(3.0, 0.95, 0.6),
				Vector3.new(x0 + 3.0, 0.535, zCorr + CORRIDOR_D / 2),
				Color3.fromRGB(196, 200, 204),
				Enum.Material.SmoothPlastic,
				false
			)
			schoolModel:SetAttribute("InteractionKind", "WorkShift")
			-- 계단 2개(서·동 계단코어 위치)
			addStairs(pl, schoolModel, "MainStairW", mx - mw / 2 + 2.0, zBack + 0.4)
			addStairs(pl, schoolModel, "MainStairE", mx + mw / 2 - 3.2, zBack + 0.4)
			built = true
		end
	end

	-- ── 서관(WestWing, 남북 긴 건물) ──
	local west = params.westWing
	if west then
		local body = findBody("WestWing")
		if body then
			local ww: number = west.width or 12.8
			local wd: number = west.depth or 45.2
			local wx: number = west.offsetX or 6.9
			local wz: number = west.offsetZ or -4.0
			shrinkToUpperFloors(body, FH)
			local x0, x1 = wx - ww / 2 + WALL_T, wx + ww / 2 - WALL_T
			local z0, z1 = wz - wd / 2 + WALL_T, wz + wd / 2 - WALL_T
			box(
				pl,
				schoolModel,
				"WestFloor",
				Vector3.new(ww, 0.12, wd),
				Vector3.new(wx, 0.06, wz),
				FLOOR
			)
			box(
				pl,
				schoolModel,
				"WestCeiling",
				Vector3.new(ww, 0.2, wd),
				Vector3.new(wx, FH - 0.1, wz),
				WALL
			)
			box(
				pl,
				schoolModel,
				"WestWallW",
				Vector3.new(WALL_T, FH, wd - 2 * WALL_T),
				Vector3.new(x0 - WALL_T / 2, FH / 2, wz),
				WALL
			)
			-- 동측(운동장 쪽) 외벽: 출입문 2
			wallWithOpenings(pl, schoolModel, x1 + WALL_T / 2, z0, z1, {
				{ x = wz - 6.0, w = DOOR_W, h = DOOR_H },
				{ x = wz + 6.0, w = DOOR_W, h = DOOR_H },
			}, "WestWallE", WALL, FH, true)
			-- 북측 외벽(본관 연결 통로 쪽) 출입문 1
			wallWithOpenings(pl, schoolModel, z0 - WALL_T / 2, x0, x1, {
				{ x = wx, w = DOOR_W, h = DOOR_H },
			}, "WestWallN", WALL, FH)
			box(
				pl,
				schoolModel,
				"WestWallS",
				Vector3.new(ww, FH, WALL_T),
				Vector3.new(wx, FH / 2, z1 + WALL_T / 2),
				WALL
			)
			-- 중앙 세로 칸막이 복도 벽 + 동측 교실 3칸(문은 복도 벽에)
			local midX = wx
			local roomD = wd / 3
			local corrDoors = {}
			for k = 1, 3 do
				local doorZ = wz - wd / 2 + roomD * (k - 0.5)
				table.insert(corrDoors, { x = doorZ, w = DOOR_W, h = DOOR_H })
			end
			wallWithOpenings(
				pl,
				schoolModel,
				midX,
				z0 + DOOR_W,
				z1 - DOOR_W,
				corrDoors,
				"WestCorrWall",
				WALL,
				FH,
				true
			)
			for k = 1, 3 do
				local a = wz - wd / 2 + roomD * (k - 1)
				local b = a + roomD
				addClassroom(
					pl,
					schoolModel,
					string.format("WestRoom%d", k),
					midX + WALL_T / 2,
					x1,
					a + WALL_T / 2,
					b - WALL_T / 2
				)
				local leaf = box(
					pl,
					schoolModel,
					string.format("WestDoor%d", k),
					Vector3.new(0.08, DOOR_H, DOOR_W),
					Vector3.new(midX, DOOR_H / 2, (a + b) / 2),
					DOORC,
					Enum.Material.Wood
				)
				DoorSet.bindDoor(leaf, string.format("school:west%d", k), {
					kind = "hinge",
					startOpen = true,
					promptAnchor = leaf,
				})
			end
			addStairs(pl, schoolModel, "WestStair", x0 + 1.0, z0 + 0.4)
			built = true
		end
	end

	-- ── 강남마루(SouthAnnex 2층 체육관) 1층: 매트 + 벤치 + 동·서측 출입문 ──
	local annex = params.annex
	if annex then
		local body = findBody("SouthAnnex")
		if body then
			local aw: number = annex.width or 20.6
			local ad: number = annex.depth or 29.5
			local ax: number = annex.offsetX or 6.9
			local az: number = annex.offsetZ or 33.9
			shrinkToUpperFloors(body, FH)
			local x0, x1 = ax - aw / 2 + WALL_T, ax + aw / 2 - WALL_T
			local z0, z1 = az - ad / 2 + WALL_T, az + ad / 2 - WALL_T
			box(
				pl,
				schoolModel,
				"GymFloor",
				Vector3.new(aw, 0.12, ad),
				Vector3.new(ax, 0.06, az),
				FLOOR
			)
			box(
				pl,
				schoolModel,
				"GymCeiling",
				Vector3.new(aw, 0.2, ad),
				Vector3.new(ax, FH - 0.1, az),
				WALL
			)
			box(
				pl,
				schoolModel,
				"GymWallN",
				Vector3.new(aw, FH, WALL_T),
				Vector3.new(ax, FH / 2, z0 - WALL_T / 2),
				WALL
			)
			box(
				pl,
				schoolModel,
				"GymWallS",
				Vector3.new(aw, FH, WALL_T),
				Vector3.new(ax, FH / 2, z1 + WALL_T / 2),
				WALL
			)
			wallWithOpenings(pl, schoolModel, x0 - WALL_T / 2, z0, z1, {
				{ x = az, w = 2.4, h = 2.6 },
			}, "GymWallW", WALL, FH, true)
			wallWithOpenings(pl, schoolModel, x1 + WALL_T / 2, z0, z1, {
				{ x = az - 3.0, w = 2.4, h = 2.6 },
			}, "GymWallE", WALL, FH, true)
			-- 체육관 매트 + 벤치
			box(
				pl,
				schoolModel,
				"GymMat",
				Vector3.new(math.max(aw - 4.0, 4.0), 0.05, math.max(ad - 8.0, 4.0)),
				Vector3.new(ax, 0.145, az),
				Color3.fromRGB(64, 136, 86),
				Enum.Material.Fabric,
				false
			)
			box(
				pl,
				schoolModel,
				"GymBench",
				Vector3.new(2.0, 0.42, 0.38),
				Vector3.new(ax, 0.27, z1 - 0.6),
				Color3.fromRGB(120, 90, 64),
				Enum.Material.Wood,
				false
			)
			schoolModel:SetAttribute("gymKind", "GangnamMaru")
			built = true
		end
	end

	if built then
		schoolModel:SetAttribute("interiorsBuilt", true)
	end
	return built
end

return SchoolInterior
