--!strict
--!native
-- 외관 키트 배선 모듈 (2026-12-26 Scene 1 개편):
--   * Scene1Facades 프로파일을 조회해 건물별 고유 창호 리듬·창틀 색·유리 톤·풍화도를 적용한다.
--   * 유리 계단실 코어(stairwell.glazed), 상층 소형 발코니(balcony.present),
--     판석 외장 수평·수직 줄눈(panelJoints)을 건물별로 개별 생성한다.
--   * 평지붕은 Shophouse 의 구식 Stairhouse/ACUnit 중복 박스를 정리한 뒤
--     건물 색과 일치하는 RooftopEquipment.scatter 로 깔끔하게 교체한다.

local Kits = script.Parent.Parent.Kits
local KitCommon = require(Kits.KitCommon)
local WindowKit = require(Kits.WindowKit)
local RooftopEquipment = require(Kits.RooftopEquipment)
local FacadeTrim = require(Kits.FacadeTrim)
local BalconyKit = require(Kits.BalconyKit)
local MaterialSpecs = require(script.Parent.Parent.Parent.Data.MaterialSpecs)
local Facades = require(script.Parent.Parent.Parent.Data.Facades)
local ApartmentComplexes = require(script.Parent.Parent.Parent.Data.ApartmentComplexes)

local KitFacade = {}

local CENTER = Vector3.new(60, 0, 30)
local NEAR_R = 230
local MID_R = 520
KitFacade.NEAR_BUDGET = 220
KitFacade.MID_BUDGET = 70

local stats = {
	near = 0,
	mid = 0,
	parts = 0,
	removed = 0,
	failed = 0,
	partyWalls = 0,
	sideGrids = 0,
	signsPruned = 0,
	apartments = 0,
	firstError = nil :: string?,
}
function KitFacade.resetStats()
	for k, v in stats do
		if type(v) == "number" then
			(stats :: any)[k] = 0
		end
	end
	stats.firstError = nil
end
function KitFacade.stats()
	return stats
end

-- ── 이웃 색인 (미터, 회전 사각형) ─────────────────────────
type Rect = { id: string, ox: number, oz: number, hw: number, hd: number, c: number, s: number }
local CELL = 30
local grid: { [string]: { Rect } } = {}

local function key(ix: number, iz: number): string
	return ix .. ":" .. iz
end

function KitFacade.setNeighbors(lists: { { any } })
	grid = {}
	for _, list in lists do
		for _, r in list do
			local p = r.params
			if type(p) == "table" and p.offsetX and p.width then
				local th = math.rad(r.rotationY or 0)
				local rect: Rect = {
					id = tostring(r.id),
					ox = p.offsetX,
					oz = p.offsetZ or 0,
					hw = (p.width or 8) / 2,
					hd = (p.depth or 8) / 2,
					c = math.cos(th),
					s = math.sin(th),
				}
				local rad = math.sqrt(rect.hw ^ 2 + rect.hd ^ 2)
				for ix = math.floor((rect.ox - rad) / CELL), math.floor((rect.ox + rad) / CELL) do
					for iz = math.floor((rect.oz - rad) / CELL), math.floor((rect.oz + rad) / CELL) do
						local k = key(ix, iz)
						local b = grid[k] or {}
						table.insert(b, rect)
						grid[k] = b
					end
				end
			end
		end
	end
end

local function toWorld(
	ox: number,
	oz: number,
	c: number,
	s: number,
	lx: number,
	lz: number
): (number, number)
	return ox + lx * c + lz * s, oz - lx * s + lz * c
end

local function occupied(selfId: string, wx: number, wz: number): boolean
	local b = grid[key(math.floor(wx / CELL), math.floor(wz / CELL))]
	if not b then
		return false
	end
	for _, r in b do
		if r.id ~= selfId then
			local dx, dz = wx - r.ox, wz - r.oz
			local lx = dx * r.c - dz * r.s
			local lz = dx * r.s + dz * r.c
			if math.abs(lx) <= r.hw and math.abs(lz) <= r.hd then
				return true
			end
		end
	end
	return false
end

local function wallBlocked(record: any, ctx: any, dir: string, dist: number): boolean
	local th = math.rad(record.rotationY or 0)
	local c, s = math.cos(th), math.sin(th)
	local hw, hd = ctx.width / 2, ctx.depth / 2
	local hits = 0
	for _, t in { -0.3, 0, 0.3 } do
		local lx, lz
		if dir == "east" then
			lx, lz = hw + dist, t * ctx.depth
		elseif dir == "west" then
			lx, lz = -hw - dist, t * ctx.depth
		elseif dir == "south" then
			lx, lz = t * ctx.width, hd + dist
		else
			lx, lz = t * ctx.width, -hd - dist
		end
		local wx, wz = toWorld(ctx.ox, ctx.oz, c, s, lx, lz)
		if occupied(tostring(record.id), wx, wz) then
			hits += 1
		end
	end
	return hits >= 2
end

local VILLA_STYLES: { [string]: boolean } =
	{ white_stucco = true, gray_stucco = true, beige_tile = true }

local function lodFor(ox: number, oz: number): string?
	local d = (Vector3.new(ox, 0, oz) - CENTER).Magnitude
	if d < NEAR_R then
		return "near"
	elseif d < MID_R then
		return "mid"
	end
	return nil
end

local function destroyWhere(m: Model, pred: (string) -> boolean): number
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Parent and pred(d.Name) then
			d:Destroy()
			n += 1
		end
	end
	return n
end

local function starts(nm: string, p: string): boolean
	return string.sub(nm, 1, #p) == p
end

local function removeFlatWindows(m: Model, dir: string, alsoDetail: boolean): number
	local prefix = "Upper_" .. dir .. "_F"
	return destroyWhere(m, function(nm)
		return starts(nm, prefix)
			or (alsoDetail and (starts(nm, "UpperMullion_") or starts(nm, "WindowSill_")))
	end)
end

local function pruneSideSigns(m: Model, side: string, alsoGlass: boolean): number
	return destroyWhere(m, function(nm)
		return nm == "ShopSign_" .. side
			or nm == "SubShopSign_" .. side
			or (
				alsoGlass
				and (
					nm == "Storefront_" .. side
					or starts(nm, "Storefront_" .. side .. "_")
					or starts(nm, "InteriorBacking_" .. side .. "_")
					or starts(nm, "RoomHint_" .. side .. "_")
					or nm == "WindowPrivacyFilm_" .. side
					or starts(nm, "Mullion_" .. side .. "_")
					or nm == "EntranceDoorFrame_" .. side
					or nm == "EntranceDoorGlass_" .. side
					or nm == "EntranceHandle_" .. side
					or nm == "Awning_" .. side
					or nm == "StorefrontKickplate_" .. side
					or nm == "StorefrontTransom_" .. side
					or nm == "StoneFrame_" .. side
					or starts(nm, "FirstFloor_" .. side)
				)
			)
	end)
end

local function pruneBackSigns(m: Model): number
	return destroyWhere(m, function(nm)
		return starts(nm, "ShopSign_Back") or starts(nm, "SubShopSign_Back")
	end)
end

local function claddingMaterial(cladding: string?): Enum.Material
	if cladding then
		local fam = MaterialSpecs.familyForCladding(cladding)
		local spec = if fam then MaterialSpecs.get(fam) else nil
		if spec then
			return spec.BaseMaterial
		end
	end
	return Enum.Material.Plaster
end

-- 유리 계단실 수직 통창(강남1길 75·81 등 실측):
-- FloorBand_1(floorHeight) 위로 시작해 1층 간판/파시아와 비충돌, FloorBand 돌출(0.07m) 바깥쪽 돌출 베이로 Z-fighting 차단
local function buildGlazedStairwell(
	parent: Instance,
	faceCf: CFrame,
	width: number,
	floors: number,
	floorHeight: number,
	position: string,
	glassTint: Color3,
	frameColor: Color3,
	budget: KitCommon.Budget?
)
	local sw = math.clamp(width * 0.20, 1.35, 2.0)
	local sx = if position == "left" then -width / 2 + sw / 2 + 0.35 else width / 2 - sw / 2 - 0.35
	local yBot = floorHeight + 0.14
	local yTop = floors * floorHeight - 0.24
	local sh = yTop - yBot
	if sh < 1.8 then
		return
	end
	local e = KitCommon.emitter(parent, "near", budget)
	local cy = (yBot + yTop) / 2
	local skyTint = glassTint:Lerp(Color3.fromRGB(124, 148, 168), 0.72)
	-- 음영감 있는 계단실 내부 + 층간 계단참 슬래브 + 중앙 수직 멀리언 + 외곽 프레임 (평면 흰판 제거)
	KitCommon.add(e, {
		name = "StairwellFrame",
		size = Vector3.new(sw, sh, 0.10),
		cf = faceCf * CFrame.new(sx, cy, -0.055),
		color = frameColor,
		role = "WindowFrame",
		material = Enum.Material.Metal,
		castShadow = false,
	})
	KitCommon.add(e, {
		name = "StairwellBack",
		size = Vector3.new(sw - 0.16, sh - 0.16, 0.015),
		cf = faceCf * CFrame.new(sx, cy, -0.108),
		color = Color3.fromRGB(96, 102, 110),
		role = "InteriorBacking",
		material = Enum.Material.SmoothPlastic,
		castShadow = false,
	})
	-- 계단참 슬래브 음영 띠 (유리 너머로 계단실 리듬이 선명히 읽힘)
	for f = 2, floors - 1 do
		KitCommon.add(e, {
			name = string.format("StairwellLanding_%d", f),
			size = Vector3.new(sw - 0.18, 0.24, 0.018),
			cf = faceCf * CFrame.new(sx, f * floorHeight, -0.114),
			color = Color3.fromRGB(64, 68, 74),
			role = "RoomHint",
			material = Enum.Material.Concrete,
			castShadow = false,
		})
	end
	-- 자연 주간 반사 유리
	KitCommon.add(e, {
		name = "StairwellGlass",
		size = Vector3.new(sw - 0.14, sh - 0.14, 0.016),
		cf = faceCf * CFrame.new(sx, cy, -0.128),
		color = skyTint,
		role = "WindowGlass",
		material = Enum.Material.Glass,
		transparency = 0.42,
		reflectance = 0.42,
		castShadow = false,
	})
	KitCommon.add(e, {
		name = "StairwellMullionV",
		size = Vector3.new(0.06, sh - 0.1, 0.03),
		cf = faceCf * CFrame.new(sx, cy, -0.142),
		color = frameColor,
		role = "WindowFrame",
		material = Enum.Material.Metal,
		castShadow = false,
	})
	for f = 2, floors - 1 do
		KitCommon.add(e, {
			name = string.format("StairwellMullion_%d", f),
			size = Vector3.new(sw - 0.04, 0.07, 0.03),
			cf = faceCf * CFrame.new(sx, f * floorHeight, -0.142),
			color = frameColor,
			role = "WindowFrame",
			material = Enum.Material.Metal,
			castShadow = false,
		})
	end
end

-- 판석/석재 히어로 건물 정면 수평·수직 줄눈 (z=-0.004 로 창 배면 z=-0.012 와 Z-fighting 없음)
local function buildPanelJoints(
	parent: Instance,
	faceCf: CFrame,
	width: number,
	floors: number,
	floorHeight: number,
	wallColor: Color3,
	isHero: boolean,
	budget: KitCommon.Budget?
)
	if not isHero or floors < 2 then
		return
	end
	local e = KitCommon.emitter(parent, "near", budget)
	local jointCol = wallColor:Lerp(Color3.new(0, 0, 0), 0.24)
	local totalH = floors * floorHeight
	local y = floorHeight + 1.1
	local hCount = 0
	while y < totalH - 0.35 and hCount < 5 do
		KitCommon.add(e, {
			name = string.format("PanelJointH_%d", hCount + 1),
			size = Vector3.new(width - 0.06, 0.016, 0.006),
			cf = faceCf * CFrame.new(0, y, -0.004),
			color = jointCol,
			role = "PanelJoint",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
		y += 1.4
		hCount += 1
	end
	local vCols = math.clamp(math.floor(width / 2.2), 3, 6)
	local upperH = totalH - floorHeight
	local upperCy = floorHeight + upperH / 2
	for i = 1, vCols - 1 do
		local vx = -width / 2 + width * i / vCols
		KitCommon.add(e, {
			name = string.format("PanelJointV_%d", i),
			size = Vector3.new(0.014, upperH - 0.12, 0.006),
			cf = faceCf * CFrame.new(vx, upperCy, -0.004),
			color = jointCol,
			role = "PanelJoint",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
	end
end

local function buildShophouse(m: Model, record: any, ctx: any, lod: string): number
	local styleName = m:GetAttribute("style")
	local facade = Facades.get(record.id, record.name)
	local isHero = facade ~= nil and facade.hero == true
	local body = m:FindFirstChild("Body", true)
	local wallColor = if facade
		then facade.colour
		elseif body and body:IsA("BasePart") then body.Color
		else Color3.fromRGB(220, 214, 204)
	local wallMat = if facade
		then claddingMaterial(facade.cladding)
		elseif body and body:IsA("BasePart") then body.Material
		else Enum.Material.Plaster
	local wx = if facade then facade.weathering else 0.18
	local style: { [string]: any } = {
		wallColor = wallColor,
		wallMaterial = wallMat,
		wallCladding = if facade then facade.cladding else nil,
		weathering = wx,
	}
	if facade then
		style.frameColor = facade.windowLayout.frameColour
		style.glassColor = facade.windowLayout.glassTint
		style.copingColor = facade.copingColour
	end
	local seed = tostring(record.id or record.name or "")
	local width: number = ctx.width
	local cols: number = if facade
		then math.clamp(facade.windowLayout.columns, 2, math.max(2, math.floor(width / 2.2)))
		else math.max(1, (record.params and record.params.columns) or 3)
	local winType = if VILLA_STYLES[styleName :: any] then "villa" else "shophouse"
	local front: string = ctx.facing
	local back = if front == "south" then "north" else "south"
	local budget = KitCommon.newBudget(
		lod,
		if lod == "near" then KitFacade.NEAR_BUDGET else KitFacade.MID_BUDGET
	)
	local upper = ctx.floors >= 2 and styleName ~= "wood_curtainwall"
	local winW = if facade
		then math.min(facade.windowLayout.windowWidth, math.max(1.1, (width - 1.2) / cols - 0.35))
		else 1.75
	local rawWinH = if facade then facade.windowLayout.windowHeight else 1.55
	local sill = math.max(0.86, ctx.floorHeight * 0.54 - rawWinH / 2)
	local winH = math.min(rawWinH, math.max(1.1, ctx.floorHeight - sill - 0.34))
	local window: WindowKit.WindowSpec = {
		width = winW,
		height = winH,
		type = winType,
		mount = "surface",
		cols = if facade and facade.windowLayout.style == "ribbon" then 3 else 2,
		rows = if facade and facade.windowLayout.hasTransom then 1 else 0,
		recess = if facade then facade.windowLayout.recess else 0.10,
		sill = isHero,
		grille = false,
	}

	-- 뒷면이 좁은 틈(<4.5m)으로 이웃을 보면 도로면이 아님 → 뒷면 간판 제거
	if wallBlocked(record, ctx, back, 4.5) then
		stats.signsPruned += pruneBackSigns(m)
	end

	-- 앞면 유리 계단실 코어 확인 (좌/우 1칸을 계단실 통창으로 치환)
	local hasGlazedStair = facade ~= nil
		and facade.stairwell.present
		and facade.stairwell.glazed
		and ctx.floors >= 2
		and width >= 7.0
		and (facade.stairwell.position == "left" or facade.stairwell.position == "right")

	-- 앞·뒤 창 + 정면 유리 계단실 + 발코니 + 히어로 판석 줄눈
	if upper then
		local usable = math.max(2.0, width - math.min(cols + 1, 4) * 0.65)
		for _, dir in { front, back } do
			local z = if dir == "south" then ctx.oz + ctx.depth / 2 else ctx.oz - ctx.depth / 2
			local face = KitCommon.wallFrame(Vector3.new(ctx.ox, 0, z), dir, 0)
			stats.removed += removeFlatWindows(m, dir, dir == front)
			if dir == back then
				-- 뒷벽은 층당 1파트 주간 리본 창으로 경량화 (대폭 파트 절감)
				WindowKit.band(m, face, {
					width = usable,
					height = winH,
					floors = ctx.floors,
					floorHeight = ctx.floorHeight,
					startFloor = 2,
					sillHeight = sill,
				}, style, budget)
			else
				local skipFn: ((number, number) -> boolean)? = nil
				if hasGlazedStair and facade then
					local skipCol = if facade.stairwell.position == "left" then 1 else cols
					skipFn = function(_f: number, c: number): boolean
						return c == skipCol
					end
				end
				WindowKit.grid(m, face, {
					width = usable,
					floors = ctx.floors,
					floorHeight = ctx.floorHeight,
					columns = cols,
					startFloor = 2,
					sillHeight = sill,
					window = window,
					skip = skipFn,
				}, style, seed .. dir, lod, budget)

				if lod == "near" and facade then
					if hasGlazedStair then
						buildGlazedStairwell(
							m,
							face,
							width,
							ctx.floors,
							ctx.floorHeight,
							facade.stairwell.position,
							facade.stairwell.glassTint or Color3.fromRGB(176, 200, 218),
							facade.windowLayout.frameColour,
							budget
						)
					end
					if facade.panelJoints and isHero then
						buildPanelJoints(
							m,
							face,
							width,
							ctx.floors,
							ctx.floorHeight,
							wallColor,
							true,
							budget
						)
					end
					if facade.balcony.present then
						for _, bf in facade.balcony.floors do
							if bf >= 2 and bf <= ctx.floors then
								local balW = math.min(width * 0.55, 5.2)
								local balY = (bf - 1) * ctx.floorHeight
								BalconyKit.unit(m, face * CFrame.new(0, balY, 0), {
									width = balW,
									depth = 0.72,
									floorHeight = ctx.floorHeight,
									kind = "shophouse",
									railing = (facade.balcony.railing :: any) or "metal",
									balusters = isHero,
								}, {
									wallColor = wallColor,
									slabColor = facade.trimColour,
									railColor = Color3.fromRGB(66, 70, 76),
									weathering = wx,
								}, seed .. "bal" .. tostring(bf), "near", budget)
							end
						end
					end
				end
			end
		end
	end

	-- 옆(동/서) 벽: 맞벽 / 좁은 틈 / 열린 면 (비히어로 옆면은 mid 2파트, 중경은 1파트 리본으로 경량화)
	for _, dir in { "east", "west" } do
		local x = if dir == "east" then ctx.ox + width / 2 else ctx.ox - width / 2
		local face = KitCommon.wallFrame(Vector3.new(x, 0, ctx.oz), dir, 0)
		if wallBlocked(record, ctx, dir, 1.0) then
			stats.removed += removeFlatWindows(m, dir, false)
			stats.signsPruned += pruneSideSigns(m, dir, true)
			FacadeTrim.partyWall(m, face, {
				width = ctx.depth,
				height = ctx.totalHeight,
				floors = ctx.floors,
				floorHeight = ctx.floorHeight,
				drainPipe = isHero,
			}, style, seed .. dir .. "pw", if isHero then lod else "mid", budget)
			stats.partyWalls += 1
		else
			local isAlleySide = wallBlocked(record, ctx, dir, 4.5)
			if isAlleySide then
				stats.signsPruned += pruneSideSigns(m, dir, false)
			end
			if upper then
				local sideCols = math.max(2, math.floor(ctx.depth / 3.8))
				local usable = math.max(2.0, ctx.depth - math.min(sideCols + 1, 4) * 0.65)
				stats.removed += removeFlatWindows(m, dir, false)
				if lod == "mid" then
					WindowKit.band(m, face, {
						width = usable,
						height = winH,
						floors = ctx.floors,
						floorHeight = ctx.floorHeight,
						startFloor = 2,
						sillHeight = sill,
					}, style, budget)
				else
					local sideWindow = table.clone(window)
					sideWindow.sill = false
					-- 근경 도로변 개방 옆면(강남1길 코너 등)도 창틀+중앙 분할살(near 4파트) 유지, 골목면은 mid(3파트)
					local sideLod = if not isAlleySide then "near" else "mid"
					WindowKit.grid(m, face, {
						width = usable,
						floors = ctx.floors,
						floorHeight = ctx.floorHeight,
						columns = sideCols,
						startFloor = 2,
						sillHeight = sill,
						window = sideWindow,
					}, style, seed .. dir, sideLod, budget)
				end
				stats.sideGrids += 1
			end
		end
	end

	-- 평지붕: Shophouse 구식 Stairhouse/ACUnit 중복 제거 후 깔끔한 RooftopEquipment.scatter 배치
	if ctx.hasFlatRoof then
		stats.removed += destroyWhere(m, function(nm)
			return nm == "Stairhouse" or starts(nm, "ACUnit_") or starts(nm, "ACGrille_")
		end)
		local roof = KitCommon.flatFrame(Vector3.new(ctx.ox, ctx.totalHeight + 0.14, ctx.oz), 0)
		local roofLod = if isHero then lod else "mid"
		RooftopEquipment.scatter(m, roof, {
			width = math.max(3, width - 2.0),
			depth = math.max(3, ctx.depth - 2.0),
			penthouse = ctx.floors >= 2,
			acCount = if facade then math.clamp(facade.acUnits, 1, 2) else 1,
			antenna = isHero,
		}, style, seed .. "roof", roofLod, budget)
	end
	return 1
end

local function buildApartment(m: Model, record: any, ctx: any, lod: string): number
	-- 성희여고·남광빌딩·힐스타 등 비아파트 대형 건물은 아파트 발코니 스택을 덮어씌우지 않는다.
	if m:GetAttribute("buildingType") ~= "apartment" then
		return 0
	end
	local complex, dongOv =
		ApartmentComplexes.resolve(tostring(record.id or ""), tostring(record.name or ""))
	local p = record.params or {}
	local units: number = (dongOv and dongOv.units) or math.max(1, p.unitsPerFloor or 2)
	local width: number = ctx.width
	local attrFloors = m:GetAttribute("floors")
	local attrFh = m:GetAttribute("floorHeight")
	local floors: number = if type(attrFloors) == "number"
		then attrFloors
		else ((dongOv and dongOv.floors) or ctx.floors)
	local fh: number = if type(attrFh) == "number" then attrFh else (p.floorHeight or 2.95)
	if width < 6 or floors < 3 then
		return 0
	end
	stats.removed += destroyWhere(m, function(nm)
		return starts(nm, "Win_south_") or starts(nm, "Balcony_") or starts(nm, "Rail_")
	end)
	local face = KitCommon.wallFrame(Vector3.new(ctx.ox, 0, ctx.oz + ctx.depth / 2), "south", 0)
	BalconyKit.stack(m, face, {
		units = units,
		unitWidth = width / units,
		depth = 1.35,
		floors = floors,
		floorHeight = fh,
		acDensity = (complex.acDensity or 0.45) * 0.6,
	}, {
		wallColor = complex.bodyColor,
		slabColor = complex.trimColor,
		weathering = 0.08,
	}, tostring(record.id) .. "bal", lod)
	stats.apartments += 1
	return 1
end

function KitFacade.build(m: Model, record: any, ctx: any): number
	local lod = lodFor(ctx.ox, ctx.oz)
	if lod == nil then
		return 0
	end
	local before = #m:GetDescendants()
	local did = 0
	if record.kind == "shophouse" then
		did = buildShophouse(m, record, ctx, lod)
	elseif record.kind == "apartment" then
		did = buildApartment(m, record, ctx, lod)
	end
	if did == 0 then
		return 0
	end
	if lod == "near" then
		stats.near += 1
	else
		stats.mid += 1
	end
	local added = #m:GetDescendants() - before
	stats.parts += added
	return added
end

function KitFacade.sidesFor(record: any, ctx: any): ({ [string]: string }, { [string]: number })
	local back = if ctx.facing == "south" then "north" else "south"
	local sides, clr = {}, {}
	for _, dir in { back, "east", "west" } do
		if wallBlocked(record, ctx, dir, 1.0) then
			sides[dir], clr[dir] = "party", 0
		elseif wallBlocked(record, ctx, dir, 2.0) then
			sides[dir], clr[dir] = "alley", 0.8
		elseif wallBlocked(record, ctx, dir, 4.5) then
			sides[dir], clr[dir] = "alley", 1.6
		else
			-- 도로변 개방 옆면(east/west)은 실외기 코너 돌출(>=0.9m) 방지를 위해 여유 0.85m 로 제한(배관·화분은 유지)
			sides[dir], clr[dir] = "open", if dir == back then 1.2 else 0.85
		end
	end
	return sides, clr
end

return KitFacade
