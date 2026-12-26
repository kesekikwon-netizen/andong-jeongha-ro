--!strict
--!native
-- 골목 담장·대문·마당(지반 구획)·정원수.
-- 측구 바깥선에서 건물 쪽으로 레이를 쏴서 1.2~12m 뒤에 건물이 있으면 그 사이를 "마당"으로 보고
-- 길가에 담장(적벽돌/시멘트블록/도장 미장)을 세운다. 건물이 길에 붙어 있으면(≤1.2m) 담장 없음.
-- 마당 바닥(콘크리트/잔디/흙)을 깔고, 일부 마당에 소나무·감나무·목련풍 정원수를 심는다.

local Util = require(script.Parent.Util)
local RoadIndex = require(script.Parent.RoadIndex)
local Clearance = require(script.Parent.Clearance)
local Trees = require(script.Parent.Trees)
local Street = require(script.Parent.Parent.Kits.Street)

local Walls = {}

local STYLES = {
	{
		role = "WallBrick",
		color = Color3.fromRGB(150, 74, 58),
		material = Enum.Material.Brick,
		h = 1.8,
	},
	{
		role = "WallBlock",
		color = Color3.fromRGB(168, 166, 160),
		material = Enum.Material.Concrete,
		h = 1.7,
	},
	{
		role = "WallPlaster",
		color = Color3.fromRGB(214, 206, 188),
		material = Enum.Material.Plaster,
		h = 1.6,
	},
	{
		role = "WallBrick",
		color = Color3.fromRGB(128, 86, 70),
		material = Enum.Material.Brick,
		h = 2.0,
	},
}
local GATES = {
	Color3.fromRGB(46, 92, 72), -- 녹색 철대문
	Color3.fromRGB(52, 70, 110), -- 청색
	Color3.fromRGB(96, 70, 52), -- 밤색
	Color3.fromRGB(150, 150, 146), -- 은회색
}
local YARDS = {
	{
		role = "YardConcrete",
		color = Color3.fromRGB(170, 168, 162),
		material = Enum.Material.Concrete,
	},
	{ role = "YardGrass", color = Color3.fromRGB(92, 124, 60), material = Enum.Material.Grass },
	{ role = "YardDirt", color = Color3.fromRGB(128, 104, 78), material = Enum.Material.Ground },
	{
		role = "YardConcrete",
		color = Color3.fromRGB(150, 146, 138),
		material = Enum.Material.Concrete,
	},
}

local function hitIsShop(
	clear: Clearance.Clearance,
	origin: Vector3,
	dir: Vector3,
	maxDist: number
): boolean
	if not clear.world or not clear.ray then
		return false
	end
	local res = workspace:Raycast(origin * Util.SPM, dir.Unit * (maxDist * Util.SPM), clear.ray)
	if not res or not res.Instance then
		return false
	end
	local cur: Instance? = res.Instance
	while cur and cur.Parent and cur.Parent.Name ~= "District" do
		cur = cur.Parent
	end
	if not cur then
		return false
	end
	return cur:FindFirstChild("Storefront_1", true) ~= nil
		or cur:FindFirstChild("ShopSign", true) ~= nil
		or cur:FindFirstChild("ShopSign_1", true) ~= nil
end

function Walls.build(ctx: Util.Ctx): number
	Street.ensureMaterials()
	local before = ctx.total
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		local gutters = ctx.shared.gutters[r.id]
		if r.generate and gutters and r.length >= 8 then
			local L = Util.LOD[r.lod]
			local parent = ctx.shared.roadModel(r)
			local unit = math.max(2.5, L.chunk)
			for _, side in { -1, 1 } do
				local rng = Util.rng(ctx, "walls", r.id, side)
				for _, run in gutters[side] do
					local s = run.s0
					while s + 1 <= run.s1 do
						local len = math.min(unit, run.s1 - s)
						local sm = s + len / 2
						local p, dir = RoadIndex.sample(r, sm)
						local rv = Util.right(dir) * side
						local edge = r.half + r.class.gutter
						local wallOff = edge + 0.12
						local probe = p + rv * (edge + 0.05) + Vector3.new(0, 1.2, 0)
						local dist = Clearance.cast(ctx.clear, probe, rv, 12)
						local lot = Util.hash(ctx.seed, "lot", r.id, side, math.floor(sm / 14))
						if not ctx.clear.world and ctx.opts.estimate then
							-- 견적 모드: 월드가 없으므로 길가 40% 가 마당 있는 집이라고 가정
							dist = if lot % 10 < 4 then 4.5 else nil
						end
						local style = STYLES[(lot % #STYLES) + 1]
						if dist and dist > 2.8 and not hitIsShop(ctx.clear, probe, rv, 12) then
							local wc = p + rv * wallOff
							local h = style.h + ((lot % 7) - 3) * 0.04
							if
								not RoadIndex.isInsideSite(wc.X, wc.Z)
								and not RoadIndex.onOtherRoad(ctx.index, r, wc, 0.05)
								and not Clearance.blocked(
									ctx.clear,
									Util.frame(Vector3.new(wc.X, h / 2 + 0.3, wc.Z), dir),
									Vector3.new(0.2, h - 0.6, len * 0.9)
								)
							then
								local isGate = rng:NextNumber() < 0.16 and len >= 2.4
								if isGate then
									local gateW = math.min(len - 0.3, 2.6)
									local gateCol = GATES[(lot % #GATES) + 1]
									Util.part(ctx, parent, "Gate", {
										size = Vector3.new(0.08, 1.7, gateW),
										cf = Util.frame(Vector3.new(wc.X, 0.85, wc.Z), dir),
										color = gateCol,
										material = Enum.Material.Metal,
										collide = true,
									})
									if L.rank >= 3 then
										-- 양개 철대문 중앙 접합선 + 손잡이
										Util.part(ctx, parent, "GateSeam", {
											size = Vector3.new(0.10, 1.66, 0.04),
											cf = Util.frame(Vector3.new(wc.X, 0.85, wc.Z), dir),
											color = gateCol:Lerp(Color3.fromRGB(24, 26, 28), 0.45),
											material = Enum.Material.Metal,
											tag = Util.TAG_NEAR,
										})
										Util.part(ctx, parent, "GateHandle", {
											size = Vector3.new(0.14, 0.16, 0.04),
											cf = Util.frame(
												Vector3.new(wc.X, 0.96, wc.Z) + dir * 0.14,
												dir
											),
											color = Color3.fromRGB(196, 198, 200),
											material = Enum.Material.Metal,
											tag = Util.TAG_NEAR,
										})
										-- 대문 기둥 2 + 화강석 기둥 캡
										for _, sg in { -1, 1 } do
											local gp = wc + dir * (sg * len / 2)
											Util.part(ctx, parent, "GatePier", {
												size = Vector3.new(0.3, h + 0.15, 0.3),
												cf = Util.frame(
													Vector3.new(gp.X, (h + 0.15) / 2, gp.Z),
													dir
												),
												color = style.color,
												material = style.material,
												collide = true,
											})
											local cap = Util.part(ctx, parent, "GatePierCap", {
												size = Vector3.new(0.36, 0.06, 0.36),
												cf = Util.frame(
													Vector3.new(gp.X, h + 0.18, gp.Z),
													dir
												),
												color = Color3.fromRGB(172, 170, 164),
												material = Enum.Material.Granite,
												tag = Util.TAG_NEAR,
											})
											if cap then
												cap.MaterialVariant = Street.MATS.graniteCurb
											end
										end
									end
								else
									Util.part(ctx, parent, style.role, {
										size = Vector3.new(0.2, h, len - 0.005),
										cf = Util.frame(Vector3.new(wc.X, h / 2, wc.Z), dir),
										color = Util.lerpColor(style.color, 0.03, rng),
										material = style.material,
										collide = true,
										shadow = true,
									})
									if L.rank >= 2 then
										local coping = Util.part(ctx, parent, "WallCoping", {
											size = Vector3.new(0.28, 0.06, len),
											cf = Util.frame(Vector3.new(wc.X, h + 0.03, wc.Z), dir),
											color = Color3.fromRGB(168, 166, 160),
											material = Enum.Material.Granite,
										})
										if coping then
											coping.MaterialVariant = Street.MATS.graniteCurb
										end
									end
									-- 근거리: 담장 하부 습기/빗물 튐 얼룩 띠 (지면 밀착, Z-파이팅 방지)
									if L.rank >= 3 and rng:NextNumber() < 0.35 then
										Util.part(ctx, parent, "WallStain", {
											size = Vector3.new(0.216, 0.35, len * 0.8),
											cf = Util.frame(Vector3.new(wc.X, 0.175, wc.Z), dir),
											color = style.color:Lerp(
												Color3.fromRGB(60, 60, 56),
												0.35
											),
											material = style.material,
											tag = Util.TAG_NEAR,
										})
									end
								end
								-- 마당 바닥
								local depth = dist - 0.35
								if L.rank >= 2 and depth > 0.8 then
									local yard = YARDS[(Util.hash(lot, "yard") % #YARDS) + 1]
									local yc = p + rv * (wallOff + 0.1 + depth / 2)
									Util.flatStrip(
										ctx,
										parent,
										yard.role,
										yc,
										dir,
										depth,
										len,
										0.03,
										0.03,
										yard.color,
										yard.material
									)
									-- 정원수
									if depth > 2.2 and rng:NextNumber() < 0.18 then
										local tp = p + rv * (wallOff + 0.1 + depth * 0.55)
										if Clearance.claim(ctx.clear, tp, 1.0, 3) then
											local sp = if rng:NextNumber() < 0.5
												then "pine"
												else "persimmon"
											Trees.tree(
												ctx,
												parent,
												sp,
												tp,
												0.75 + rng:NextNumber() * 0.35,
												L.tree,
												rng
											)
											ctx.stats.yardTrees = (ctx.stats.yardTrees or 0) + 1
										end
									end
								end
							end
						end
						s += len
					end
				end
			end
		end
	end
	return ctx.total - before
end

return Walls
