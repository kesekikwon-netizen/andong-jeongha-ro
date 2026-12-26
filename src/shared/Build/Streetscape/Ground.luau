--!strict
--!native
-- 지반 구획(Zones 데이터) 생성: 주차장(실측 퇴색 아스팔트 + 무광 백색 구획선 + 콘크리트 주차블럭), 마당/잔디/흙/광장 바닥.
-- 학교 밖 빈 땅은 Builder 의 콘크리트 Ground 4장이 덮고 있으므로 그 위 3cm 로 덮는다.

local Util = require(script.Parent.Util)
local Zones = require(script.Parent.Zones)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local Street = require(script.Parent.Parent.Kits.Street)

local Ground = {}

local PAINT_WHITE = Color3.fromRGB(216, 214, 206)

local SURF: {
	[string]: { role: string, color: Color3, material: Enum.Material, variant: string? },
} =
	{
		parking = {
			role = "StreetParkingAsphalt",
			color = Color3.fromRGB(56, 58, 63),
			material = Enum.Material.Asphalt,
			variant = Street.MATS.asphalt,
		},
		yard = {
			role = "YardConcrete",
			color = Color3.fromRGB(170, 168, 162),
			material = Enum.Material.Concrete,
		},
		grass = {
			role = "YardGrass",
			color = Color3.fromRGB(92, 124, 60),
			material = Enum.Material.Grass,
		},
		dirt = {
			role = "YardDirt",
			color = Color3.fromRGB(128, 104, 78),
			material = Enum.Material.Ground,
		},
		plaza = {
			role = "StreetPlaza200",
			color = Color3.fromRGB(126, 123, 118),
			material = Enum.Material.Pavement,
			variant = Street.MATS.interlock,
		},
	}

function Ground.build(ctx: Util.Ctx, zones: { any }?): number
	Street.ensureMaterials()
	local before = ctx.total
	local list: { any } = zones or Zones
	if #list == 0 then
		return 0
	end
	local model = Util.model("Ground", ctx.root)
	for i, z in list do
		local c = Vector3.new(z.center[1], 0, z.center[2])
		if not DistrictBounds.contains(c.X, c.Z, 2) then
			continue
		end
		local surf = SURF[z.kind] or SURF.yard
		local yaw = z.yaw or 6.5
		local w, d = z.size[1], z.size[2]
		local F = Util.frameYaw(c, yaw)
		local dir = F.LookVector * -1 -- 로컬 +Z
		local slab = Util.part(ctx, model, surf.role, {
			size = Vector3.new(w, 0.06, d),
			cf = F * CFrame.new(0, 0.03, 0),
			color = surf.color,
			material = surf.material,
			collide = true,
		})
		if slab then
			if surf.variant then
				slab.MaterialVariant = surf.variant
			end
			slab:SetAttribute("zone", i)
			slab:SetAttribute("verified", z.verified == true)
		end
		if z.kind == "parking" then
			local rows = if d >= 11 then 2 else 1
			local bayW, bayL = 2.5, 5.0
			local n = math.floor(w / bayW)
			for row = 1, rows do
				local rz = if rows == 1 then 0 else (row - 1.5) * (d - bayL)
				local outer = if rows == 1 or row == 1 then -1 else 1
				for k = 0, n do
					local x = -n * bayW / 2 + k * bayW
					local lp = (F * CFrame.new(x, 0, rz)).Position
					local line = Util.flatStrip(
						ctx,
						model,
						"ParkingLine",
						lp,
						dir,
						0.1,
						bayL,
						0.07,
						0.01,
						PAINT_WHITE,
						Enum.Material.Concrete
					)
					if line then
						line.MaterialVariant = Street.MATS.paint
						line.Transparency = 0.12
					end
				end
				if ctx.opts.parkingStops ~= false then
					for k = 1, n do
						local x = -n * bayW / 2 + (k - 0.5) * bayW
						local sp = (F * CFrame.new(x, 0.12, rz + outer * (bayL / 2 - 0.6))).Position
						local stop = Util.part(ctx, model, "WheelStop", {
							size = Vector3.new(1.6, 0.12, 0.18),
							cf = Util.frameYaw(sp, yaw),
							color = Color3.fromRGB(172, 170, 164),
							material = Enum.Material.Granite,
							tag = Util.TAG_MID,
						})
						if stop then
							stop.MaterialVariant = Street.MATS.graniteCurb
						end
					end
				end
			end
		end
	end
	return ctx.total - before
end

return Ground
