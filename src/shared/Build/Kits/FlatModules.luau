--!strict
-- 아파트 입면 모듈: 창 한 칸(새시·난간·슬래브 / 유리판)을 원점에서 한 번만 UnionAsync 로 합치고
-- 나머지는 복제·스케일한다. 창 한 칸 = 파트 2개(틀 + 유리)라서 실제 입체 난간 살대와 새시를
-- 모든 층에 넣어도 파트 수가 거의 늘지 않는다. (SurfaceGui 창은 Glass 뒤에서 보이지 않아 쓰지 않는다)
--
-- RenderFidelity 는 Precise: Automatic 은 조금만 멀어져도 난간 살대를 찌그러뜨린다.
--
-- 좌표: 원점 = 창 칸의 폭 중앙 · 층 바닥, 로컬 -Z = 바깥(KitCommon 벽 프레임과 같다). 단위 미터.

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Parent.Parent.Config)

local FlatModules = {}

local SPM = Config.StudsPerMeter

-- 기준 치수. place() 가 실제 폭·층고에 맞춰 늘린다.
FlatModules.BALCONY_W = 3.6
FlatModules.NORTH_W = 4.2
FlatModules.FLOOR_H = 2.9
FlatModules.BALCONY_VARIANTS = 10
FlatModules.NORTH_VARIANTS = 6

local SLAB_T = 0.22
local WHITE = Color3.fromRGB(240, 240, 236)
local SASH = Color3.fromRGB(232, 234, 231)
local RAIL = Color3.fromRGB(206, 210, 209)
local AC_BODY = Color3.fromRGB(226, 225, 219)
local AC_DARK = Color3.fromRGB(58, 62, 66)

-- ref/apartment_real.png 에서 읽은 유리 상태(청록 유리·어두운 실내·블라인드·커튼)
local GLASS = {
	Color3.fromRGB(84, 128, 124),
	Color3.fromRGB(106, 148, 143),
	Color3.fromRGB(72, 106, 108),
	Color3.fromRGB(136, 164, 164),
}
local DARK = Color3.fromRGB(40, 42, 42)
local BLIND = Color3.fromRGB(170, 166, 156)
local CURTAIN = Color3.fromRGB(208, 205, 197)

type Box = { size: Vector3, pos: Vector3, color: Color3, shape: Enum.PartType? }

local cache: { [string]: BasePart } = {}

local function makePart(b: Box): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if b.shape then
		p.Shape = b.shape
	end
	p.Size = b.size * SPM
	p.Position = b.pos * SPM
	p.Color = b.color
	p.Parent = ServerStorage
	return p
end

local function merge(
	key: string,
	material: Enum.Material,
	reflectance: number,
	boxes: { Box }
): BasePart
	local parts: { BasePart } = {}
	for _, b in boxes do
		table.insert(parts, makePart(b))
	end
	local first = table.remove(parts, 1) :: BasePart
	local union = first:UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise)
	first:Destroy()
	for _, p in parts do
		p:Destroy()
	end
	union.Name = key
	union.UsePartColor = false
	union.Material = material
	union.Reflectance = reflectance
	union.Anchored = true
	union.CanCollide = false
	union.CanTouch = false
	union:SetAttribute("FacadeExact", true)
	cache[key] = union
	return union
end

local function box(w: number, h: number, d: number, x: number, y: number, z: number, c: Color3): Box
	return { size = Vector3.new(w, h, d), pos = Vector3.new(x, y, z), color = c }
end

-- 유리 한 짝을 상태에 따라 1~2조각으로 나눈다. z 는 유리면 중심.
local function pane(
	out: { Box },
	rng: Random,
	x: number,
	y0: number,
	w: number,
	h: number,
	z: number
)
	local r = rng:NextNumber()
	local glass = GLASS[rng:NextInteger(1, #GLASS)]
	if r < 0.46 then
		table.insert(out, box(w, h, 0.03, x, y0 + h / 2, z, glass))
	elseif r < 0.66 then
		table.insert(out, box(w, h, 0.03, x, y0 + h / 2, z, DARK))
	elseif r < 0.86 then
		-- 반쯤 내린 블라인드
		local drop = h * rng:NextNumber(0.3, 0.7)
		table.insert(out, box(w, drop, 0.03, x, y0 + h - drop / 2, z, BLIND))
		table.insert(
			out,
			box(w, h - drop, 0.03, x, y0 + (h - drop) / 2, z, if r < 0.76 then DARK else glass)
		)
	else
		-- 한쪽으로 걷은 커튼
		local cw = w * rng:NextNumber(0.35, 0.75)
		table.insert(out, box(cw, h, 0.03, x - (w - cw) / 2, y0 + h / 2, z, CURTAIN))
		table.insert(out, box(w - cw, h, 0.03, x + cw / 2, y0 + h / 2, z, DARK))
	end
end

-- 발코니 창 한 칸: 앞면 z = 0 (슬래브 끝), 유리는 안쪽 0.24m.
local SASH_BOTTOM, SASH_TOP = 0.26, FlatModules.FLOOR_H - SLAB_T
local GLASS_Z = 0.24

function FlatModules.balconyFrame(panes: number): BasePart
	local key = "FlatBalconyFrame" .. panes
	if cache[key] then
		return cache[key]
	end
	local w = FlatModules.BALCONY_W
	local b: { Box } = {
		box(w, SLAB_T, 1.3, 0, -SLAB_T / 2, 0.65, WHITE), -- 슬래브
		box(w, SASH_BOTTOM, 0.14, 0, SASH_BOTTOM / 2, GLASS_Z, WHITE), -- 하부 턱
	}
	local h = SASH_TOP - SASH_BOTTOM
	local cy = SASH_BOTTOM + h / 2
	table.insert(b, box(w, 0.07, 0.12, 0, SASH_BOTTOM + 0.035, GLASS_Z - 0.03, SASH))
	table.insert(b, box(w, 0.08, 0.12, 0, SASH_TOP - 0.04, GLASS_Z - 0.03, SASH))
	for i = 0, panes do
		local x = -w / 2 + w * i / panes
		x = math.clamp(x, -w / 2 + 0.035, w / 2 - 0.035)
		table.insert(b, box(0.075, h - 0.15, 0.12, x, cy, GLASS_Z - 0.03, SASH))
	end
	-- 난간: 손스침, 하부대, 세로 살대(0.15m 간격), 양끝 기둥
	table.insert(b, box(w, 0.055, 0.06, 0, 1.12, 0.05, RAIL))
	table.insert(b, box(w, 0.04, 0.04, 0, 0.1, 0.05, RAIL))
	local n = math.floor(w / 0.15)
	for i = 1, n - 1 do
		table.insert(b, box(0.024, 0.98, 0.024, -w / 2 + w * i / n, 0.61, 0.05, RAIL))
	end
	for _, s in { -1, 1 } do
		table.insert(b, box(0.05, 1.12, 0.05, s * (w / 2 - 0.025), 0.56, 0.05, RAIL))
	end
	return merge(key, Enum.Material.SmoothPlastic, 0, b)
end

function FlatModules.balconyPanes(panes: number, variant: number): BasePart
	local key = string.format("FlatBalconyGlass%d_%d", panes, variant)
	if cache[key] then
		return cache[key]
	end
	local rng = Random.new(panes * 1000 + variant)
	local w = FlatModules.BALCONY_W
	local pw = w / panes
	local b: { Box } = {}
	for i = 1, panes do
		-- 미서기: 짝마다 앞뒤로 어긋난 레일
		local z = GLASS_Z + (if i % 2 == 0 then 0.035 else 0)
		pane(
			b,
			rng,
			-w / 2 + pw * (i - 0.5),
			SASH_BOTTOM + 0.05,
			pw - 0.02,
			SASH_TOP - SASH_BOTTOM - 0.1,
			z
		)
	end
	return merge(key, Enum.Material.Glass, 0.04, b)
end

-- 북측 창 한 묶음: 방 창(1.5m) + 욕실·복도 작은 창(0.7m). 벽면 z = 0.
local NORTH_WINDOWS = {
	{ x = -0.75, w = 1.5, y = 0.95, h = 1.25, panes = 2 },
	{ x = 1.35, w = 0.7, y = 1.35, h = 0.85, panes = 1 },
}

-- panel: 방 창 아래를 다음 층 창까지 채우는 색판(화성드림파크의 황토·연분홍 세로 줄)
function FlatModules.northFrame(panel: Color3?): BasePart
	local key = "FlatNorthFrame" .. (if panel then panel:ToHex() else "")
	if cache[key] then
		return cache[key]
	end
	local b: { Box } = {}
	for _, win in NORTH_WINDOWS do
		local cy = win.y + win.h / 2
		table.insert(b, box(win.w + 0.12, 0.07, 0.1, win.x, win.y - 0.035, -0.05, SASH))
		table.insert(b, box(win.w + 0.12, 0.07, 0.1, win.x, win.y + win.h + 0.035, -0.05, SASH))
		for _, s in { -1, 1 } do
			table.insert(b, box(0.06, win.h, 0.1, win.x + s * (win.w / 2 + 0.03), cy, -0.05, SASH))
		end
		if win.panes == 2 then
			table.insert(b, box(0.07, win.h, 0.08, win.x, cy, -0.05, SASH))
		end
		table.insert(b, box(win.w + 0.26, 0.05, 0.16, win.x, win.y - 0.09, -0.08, WHITE)) -- 창대
	end
	if panel then
		local win = NORTH_WINDOWS[1]
		local h = FlatModules.FLOOR_H - win.h - 0.19
		table.insert(b, box(win.w + 0.12, h, 0.05, win.x, win.y - 0.115 - h / 2, -0.025, panel))
	end
	return merge(key, Enum.Material.SmoothPlastic, 0, b)
end

-- 복도식 북측 한 칸: 현관문 + 쇠창살 방 창. 앞을 난간벽이 가리므로 문은 윗부분만 보인다.
local CORRIDOR_WIN = { x = 0.75, w = 1.6, y = 1.0, h = 1.15 }

function FlatModules.corridorFrame(): BasePart
	local key = "FlatCorridorFrame"
	if cache[key] then
		return cache[key]
	end
	local w = CORRIDOR_WIN
	local b: { Box } = {
		box(1.02, 2.12, 0.1, -1.1, 1.08, -0.04, Color3.fromRGB(206, 200, 188)),
		box(0.88, 2.0, 0.06, -1.1, 1.02, -0.1, Color3.fromRGB(150, 118, 96)),
		box(w.w + 0.14, 0.08, 0.12, w.x, w.y - 0.04, -0.06, SASH),
		box(w.w + 0.14, 0.08, 0.12, w.x, w.y + w.h + 0.04, -0.06, SASH),
		box(0.07, w.h, 0.08, w.x, w.y + w.h / 2, -0.05, SASH),
	}
	for _, s in { -1, 1 } do
		table.insert(
			b,
			box(0.07, w.h, 0.12, w.x + s * (w.w / 2 + 0.035), w.y + w.h / 2, -0.06, SASH)
		)
	end
	for i = 1, 9 do
		local x = w.x - w.w / 2 + w.w * i / 10
		table.insert(b, box(0.025, w.h + 0.1, 0.025, x, w.y + w.h / 2, -0.15, RAIL))
	end
	return merge(key, Enum.Material.SmoothPlastic, 0, b)
end

function FlatModules.corridorPanes(variant: number): BasePart
	local key = "FlatCorridorGlass" .. variant
	if cache[key] then
		return cache[key]
	end
	local rng = Random.new(7100 + variant)
	local w = CORRIDOR_WIN
	local b: { Box } = {}
	for i = 1, 2 do
		pane(b, rng, w.x - w.w / 2 + w.w / 2 * (i - 0.5), w.y, w.w / 2, w.h, -0.02)
	end
	return merge(key, Enum.Material.Glass, 0.04, b)
end

function FlatModules.northPanes(variant: number): BasePart
	local key = "FlatNorthGlass" .. variant
	if cache[key] then
		return cache[key]
	end
	local rng = Random.new(7000 + variant)
	local b: { Box } = {}
	for _, win in NORTH_WINDOWS do
		local pw = win.w / win.panes
		for i = 1, win.panes do
			pane(b, rng, win.x - win.w / 2 + pw * (i - 0.5), win.y, pw, win.h, -0.02)
		end
	end
	return merge(key, Enum.Material.Glass, 0.04, b)
end

-- 난간 바깥에 매단 실외기. 원점 = 난간 앞면 · 층 바닥.
function FlatModules.acUnit(): BasePart
	local key = "FlatAcUnit"
	if cache[key] then
		return cache[key]
	end
	local b: { Box } = {
		box(0.86, 0.62, 0.32, 0, 0.62, -0.2, AC_BODY),
		{
			size = Vector3.new(0.03, 0.48, 0.48),
			pos = Vector3.new(0, 0, 0),
			color = AC_DARK,
			shape = Enum.PartType.Cylinder,
		},
		box(0.94, 0.04, 0.4, 0, 0.29, -0.2, RAIL),
		box(0.04, 0.3, 0.04, -0.4, 0.15, -0.03, RAIL),
		box(0.04, 0.3, 0.04, 0.4, 0.15, -0.03, RAIL),
	}
	-- 원통(팬 그릴)은 축이 로컬 X 라 앞을 보도록 따로 돌린다.
	local parts: { BasePart } = {}
	for i, spec in b do
		local p = makePart(spec)
		if i == 2 then
			p.CFrame = CFrame.new(Vector3.new(-0.14, 0.62, -0.365) * SPM)
				* CFrame.Angles(0, math.rad(90), 0)
		end
		table.insert(parts, p)
	end
	local first = table.remove(parts, 1) :: BasePart
	local union = first:UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise)
	first:Destroy()
	for _, p in parts do
		p:Destroy()
	end
	union.Name = key
	union.UsePartColor = false
	union.Material = Enum.Material.SmoothPlastic
	union.Anchored = true
	union.CanCollide = false
	union.CanTouch = false
	union:SetAttribute("FacadeExact", true)
	cache[key] = union
	return union
end

-- 템플릿을 cf(미터, 창 칸 원점)에 놓는다. sx·sy 는 기준 치수에 대한 배율.
function FlatModules.place(
	tpl: BasePart,
	parent: Instance,
	cf: CFrame,
	sx: number,
	sy: number
): BasePart
	local p = tpl:Clone()
	local off = tpl.CFrame
	-- 합친 파트의 축은 원점과 나란하거나 90도 단위로만 돈다: 로컬 축마다 맞는 배율을 고른다.
	local scale = Vector3.new(sx, sy, 1)
	local function axisScale(axis: Vector3): number
		return math.abs(axis.X) * scale.X + math.abs(axis.Y) * scale.Y + math.abs(axis.Z) * scale.Z
	end
	p.Size = tpl.Size
		* Vector3.new(
			axisScale(off.RightVector),
			axisScale(off.UpVector),
			axisScale(off.LookVector)
		)
	p.CFrame = CFrame.new(cf.Position * SPM)
		* cf.Rotation
		* CFrame.new(off.Position * scale)
		* off.Rotation
	p.Parent = parent
	return p
end

return FlatModules
