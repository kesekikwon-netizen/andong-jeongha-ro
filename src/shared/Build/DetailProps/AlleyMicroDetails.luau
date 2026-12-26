--!strict
--!native
-- AlleyMicroDetails: 한국 골목·옆·뒷벽의 생활 디테일 (도로면 파사드는 건드리지 않음).
--   * 노란 도장 외부 가스관: 세로 입상관 + 층별 가로 인입관 + 밸브 + 벽 고정 클램프
--   * 은색 가스/전기 계량기 박스 + 전선관
--   * 회색 PVC 선홈통: 세로관 + 상부 엘보(파라펫 배수구로) + 하부 슈 + 층별 벽 브래킷
--   * 층별 실외기 거치대(철망 케이지 + 받침) + 실외기 + 팬 그릴 + 보온재 감은 냉매관 다발
--   * 뒷벽 외부 철계단(디딤판·측판·파이프 난간·참) — 여유가 있을 때만
--   * 벽 밑 화분·흰 스티로폼 텃밭 상자
-- 프레임: cf = KitCommon.wallFrame(벽 중심 지면점, 바깥 방향). 로컬 x ∈ [-width/2, width/2].
-- 클리어런스: spec.clearance(벽 앞 빈 폭, m). 맞벽(party) 면에는 호출하지 말 것(통합 진입점이 걸러냄).
--   실외기 0.9m↑, 계단 1.6m↑, 화분 0.8m↑, 그 밖(관·계량기)은 0.25m↑ 일 때만 만든다.

local Shared = require(script.Parent.Shared)
local KitCommon = require(script.Parent.Parent.Kits.KitCommon)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local RoadIndex = require(script.Parent.Parent.Streetscape.RoadIndex)
local C = Shared.COLORS

local AlleyMicroDetails = {}

export type Spec = {
	width: number, -- 벽 길이(m)
	floors: number,
	floorHeight: number,
	wallHeight: number?, -- 기본 floors*floorHeight
	role: string?, -- "rear" | "side"
	clearance: number?, -- 기본 1.2
	acSide: number?, -- 실외기·선홈통 쪽 (-1|1, 로컬 x 부호). 없으면 시드
	stairs: (boolean | string)?, -- true | false | "auto"(rear 에서 45%)
	plants: boolean?,
	maxACFloors: number?, -- 기본 4
}

function AlleyMicroDetails.build(
	parent: Instance,
	cf: CFrame,
	spec: Spec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local c = Shared.begin(parent, "AlleyMicroDetails", style, seed, lod, budget)
	local l = c.lod
	local rng = c.rng
	local W = spec.width
	if l == "far" or W < 2.5 or RoadIndex.isInsideSite(cf.Position.X, cf.Position.Z, -0.8) then
		return KitCommon.result(c.model, c.e)
	end
	local near = l == "near"
	local floors = math.max(1, math.floor(spec.floors))
	local fh = spec.floorHeight
	local wallH = spec.wallHeight or floors * fh
	local clear = spec.clearance or 1.2
	local H = W / 2
	local G = Shared.GAP

	-- 시드 결정은 lod 와 무관하게 먼저 고정
	local s = spec.acSide or (if rng:NextNumber() < 0.5 then -1 else 1)
	local stairRoll = rng:NextNumber()
	local plantCount = rng:NextInteger(2, 4)
	local plantRolls = {}
	for i = 1, 4 do
		plantRolls[i] = { rng:NextNumber(), rng:NextNumber(), rng:NextNumber() }
	end

	if clear < 0.25 then
		return KitCommon.result(c.model, c.e)
	end

	local downX = s * (H - 0.14)
	local gasX = -s * (H - 0.4)
	local meterX = -s * (H - 0.95)
	local acX = s * (H - 1.0)
	local inward = s -- 가스 인입관이 벽 중앙 쪽으로 뻗는 방향 (gasX 의 반대 부호)

	-- 1) PVC 선홈통 (세로관 + 상부 엘보 + 하부 슈)
	local dpD = 0.1
	local dpZ = -(G + 0.035 + dpD / 2)
	local dpLen = wallH - 0.3
	local pvc = Shared.w(c, C.pvcGrey, 0.6)
	if Shared.room(c, if near then 3 else 1) then
		Shared.vcyl(
			c,
			"Downspout",
			"DownspoutPVC",
			cf * CFrame.new(downX, 0.12 + dpLen / 2, dpZ),
			dpLen,
			dpD,
			pvc,
			Enum.Material.SmoothPlastic
		)
		if near then
			Shared.zcyl(
				c,
				"DownspoutElbow",
				"DownspoutElbow",
				cf * CFrame.new(downX, wallH - 0.12, -(G + 0.06)),
				0.1,
				dpD,
				pvc,
				Enum.Material.SmoothPlastic
			)
			Shared.box(
				c,
				"DownspoutShoe",
				"DownspoutElbow",
				Vector3.new(0.13, 0.1, 0.2),
				cf * CFrame.new(downX, 0.06, -(G + 0.12)),
				pvc,
				Enum.Material.SmoothPlastic
			)
		end
	end

	-- 2) 가스 입상관 + 층별 가로 인입관. 거리뷰(2026-04-10)의 관은 벽에 맞춘 아이보리색이다
	local gD = 0.06
	local gZ = -(G + 0.05 + gD / 2)
	local gasTop = math.min(wallH - 0.3, (floors - 1) * fh + 2.2)
	local gas = Shared.w(c, Color3.fromRGB(186, 180, 166), 0.5)
	if Shared.room(c, 1) then
		Shared.vcyl(
			c,
			"GasRiser",
			"GasPipe",
			cf * CFrame.new(gasX, 0.3 + (gasTop - 0.3) / 2, gZ),
			gasTop - 0.3,
			gD,
			gas,
			Enum.Material.Metal
		)
	end
	if near then
		for f = 1, math.min(floors, 4) do
			if not Shared.room(c, 1) then
				break
			end
			local y = math.min((f - 1) * fh + 2.2, gasTop)
			Shared.xcyl(
				c,
				"GasBranch",
				"GasPipe",
				cf * CFrame.new(gasX + inward * 0.45, y, gZ),
				0.9,
				0.05,
				gas,
				Enum.Material.Metal
			)
		end
	end

	-- 3) 계량기 박스 (스테인리스 함체 + 검침 유리창 + 적색 가스 차단밸브)
	local mSil = Shared.w(c, C.meterSilver, 0.5)
	local dialDark = Color3.fromRGB(34, 38, 42)
	local valveRed = Color3.fromRGB(178, 44, 38)
	if Shared.room(c, if near then 2 else 1) then
		Shared.box(
			c,
			"GasMeter",
			"MeterBox",
			Vector3.new(0.32, 0.4, 0.2),
			cf * CFrame.new(meterX, 1.45, Shared.out(0.2)),
			mSil,
			Enum.Material.Metal
		)
		if near then
			Shared.box(
				c,
				"GasMeterWindow",
				"MeterWindow",
				Vector3.new(0.16, 0.11, 0.015),
				cf * CFrame.new(meterX, 1.50, -(G + 0.208)),
				dialDark,
				Enum.Material.Glass,
				{ castShadow = false }
			)
		end
	end
	if near and W >= 4 and Shared.room(c, 4) then
		local ex = meterX + inward * 0.45
		Shared.box(
			c,
			"ElectricMeter",
			"MeterBox",
			Vector3.new(0.36, 0.48, 0.14),
			cf * CFrame.new(ex, 1.6, Shared.out(0.14)),
			mSil,
			Enum.Material.Metal
		)
		Shared.box(
			c,
			"ElectricMeterWindow",
			"MeterWindow",
			Vector3.new(0.18, 0.14, 0.015),
			cf * CFrame.new(ex, 1.66, -(G + 0.148)),
			dialDark,
			Enum.Material.Glass,
			{ castShadow = false }
		)
		Shared.vcyl(
			c,
			"MeterConduit",
			"MeterConduit",
			cf * CFrame.new(ex, 1.84 + 0.6, -(G + 0.03)),
			1.2,
			0.035,
			Shared.w(c, C.steel, 0.3),
			Enum.Material.Metal
		)
		Shared.xcyl(
			c,
			"GasValve",
			"GasValve",
			cf * CFrame.new(gasX, 1.0, gZ - 0.045),
			0.12,
			0.035,
			valveRed,
			Enum.Material.Metal
		)
	end

	-- 4) 실외기 스택 (2층부터, 벽 앞 여유 0.9m 이상)
	local acTopY = nil :: number?
	if clear >= 0.9 and W >= 4 then
		for f = 2, math.min(floors, (spec.maxACFloors or 4) + 1) do
			local per = if near then 4 else 1
			if not Shared.room(c, per) then
				break
			end
			local y = (f - 1) * fh + 0.35
			local body = Vector3.new(0.8, 0.6, 0.3)
			Shared.box(
				c,
				"ACUnit",
				"ACUnitBody",
				body,
				cf * CFrame.new(acX, y + 0.31, -(G + 0.12 + 0.15)),
				Shared.w(c, C.acWhite, 0.8),
				Enum.Material.SmoothPlastic
			)
			if near then
				Shared.zcyl(
					c,
					"ACFan",
					"ACFanGrille",
					cf * CFrame.new(acX - s * 0.1, y + 0.31, -(G + 0.12 + 0.3 + 0.015)),
					0.03,
					0.44,
					C.acGrille,
					Enum.Material.Metal
				)
				Shared.box(
					c,
					"ACShelf",
					"ACCage",
					Vector3.new(0.92, 0.04, 0.55),
					cf * CFrame.new(acX, y - 0.01, Shared.out(0.55)),
					Shared.w(c, C.steel, 1),
					Enum.Material.Metal
				)
				Shared.box(
					c,
					"ACCageBar",
					"ACCage",
					Vector3.new(0.92, 0.045, 0.045),
					cf * CFrame.new(acX, y + 0.36, -(G + 0.53)),
					Shared.w(c, C.steel, 1),
					Enum.Material.Metal,
					{ castShadow = false }
				)
			end
			acTopY = y + 0.31
		end
		-- 보온재 감은 냉매관 다발 (맨 위 실외기 → 지면)
		if near and acTopY ~= nil and Shared.room(c, 1) then
			local top = acTopY :: number
			Shared.vcyl(
				c,
				"RefrigerantPipes",
				"RefrigerantPipe",
				cf * CFrame.new(acX - s * 0.56, top / 2 + 0.1, -(G + 0.05)),
				top - 0.2,
				0.07,
				Shared.w(c, C.insulation, 1),
				Enum.Material.Fabric
			)
		end
	end

	-- 5) 외부 철계단 (뒷벽, 2층 이상, 여유 1.6m 이상)
	local stairSpan: { number }? = nil
	local wantStairs = spec.stairs == true
		or (spec.stairs ~= false and spec.role == "rear" and floors >= 2 and stairRoll < 0.45)
	if wantStairs and clear >= 1.6 then
		local R = fh
		local n = math.clamp(math.floor(R / 0.21 + 0.5), 10, 14)
		local g = 0.26
		local run = n * g
		local landW = 1.2
		-- 계단+참이 실외기·가스관 구간을 피해 들어갈 자리: [-H+1.1, H-1.6]
		local lo, hi = -H + 1.1, H - 1.6
		if hi - lo >= run + landW then
			local xa = math.clamp(-(run + landW) / 2, lo, hi - run - landW)
			local xb = xa + run
			local rise = R / n
			local steel = Shared.w(c, C.steel, 1.2)
			local zIn, zOut = -(G + 0.06), -(G + 0.98)
			local zMid = (zIn + zOut) / 2
			local cost = if near then 2 + n + 1 + 2 + 1 + 3 + 1 else 2
			if Shared.room(c, cost) then
				stairSpan = { xa - 0.2, xb + landW + 0.2 }
				if near then
					for _, z in { zIn, zOut } do
						Shared.beam(
							c,
							"StairStringer",
							"ExtStairStringer",
							cf,
							Vector3.new(xa, 0.13, z),
							Vector3.new(xb, R - 0.02, z),
							0.05,
							0.2,
							steel,
							Enum.Material.Metal
						)
					end
					for i = 1, n do
						Shared.box(
							c,
							"StairTread",
							"ExtStairTread",
							Vector3.new(g + 0.01, 0.035, 0.86),
							cf * CFrame.new(xa + (i - 0.5) * g, i * rise - 0.02, zMid),
							steel,
							Enum.Material.DiamondPlate
						)
					end
				else
					Shared.beam(
						c,
						"StairFlight",
						"ExtStairStringer",
						cf,
						Vector3.new(xa, 0.05, zMid),
						Vector3.new(xb, R, zMid),
						0.92,
						0.12,
						steel,
						Enum.Material.Metal
					)
				end
				Shared.box(
					c,
					"StairLanding",
					"ExtStairLanding",
					Vector3.new(landW, 0.08, 0.92),
					cf * CFrame.new(xb + landW / 2, R - 0.04, zMid),
					steel,
					Enum.Material.DiamondPlate
				)
				if near then
					for _, lx in { xb + 0.1, xb + landW - 0.1 } do
						Shared.vcyl(
							c,
							"LandingLeg",
							"SteelFrame",
							cf * CFrame.new(lx, (R - 0.08) / 2, zOut + 0.04),
							R - 0.08,
							0.06,
							steel,
							Enum.Material.Metal
						)
					end
					Shared.beam(
						c,
						"StairHandrail",
						"RailingTopRail",
						cf,
						Vector3.new(xa, 0.9, zOut - 0.03),
						Vector3.new(xb, R + 0.9, zOut - 0.03),
						0.045,
						0.045,
						steel,
						Enum.Material.Metal
					)
					for k = 1, 3 do
						local t = (k - 0.5) / 3
						local px = xa + run * t
						Shared.vcyl(
							c,
							"StairRailPost",
							"RailingPost",
							cf * CFrame.new(px, R * t + 0.45, zOut - 0.03),
							0.9,
							0.035,
							steel,
							Enum.Material.Metal
						)
					end
					Shared.xcyl(
						c,
						"LandingRail",
						"RailingTopRail",
						cf * CFrame.new(xb + landW / 2, R + 0.92, zOut - 0.03),
						landW,
						0.045,
						steel,
						Enum.Material.Metal
					)
				end
			end
		end
	end

	-- 6) 화분·스티로폼 상자 (벽 밑, 여유 0.8m 이상)
	if near and spec.plants ~= false and clear >= 0.8 then
		local placed = 0
		for i = 1, 4 do
			if placed >= plantCount then
				break
			end
			local r = plantRolls[i]
			local x = -H + 0.9 + r[1] * (W - 1.8)
			local blocked = math.abs(x - downX) < 0.4
				or math.abs(x - meterX) < 0.6
				or math.abs(x - gasX) < 0.3
			local sp = stairSpan
			if sp and x > sp[1] and x < sp[2] then
				blocked = true
			end
			if not blocked and Shared.room(c, 2) then
				placed += 1
				if r[2] < 0.5 then
					local d = 0.3 + r[3] * 0.15
					local ph = d * 0.9
					local pot = if r[3] < 0.5 then C.potTerracotta else C.potGrey
					Shared.vcyl(
						c,
						"PlantPot",
						"PlantPot",
						cf * CFrame.new(x, ph / 2 + 0.005, Shared.out(d * 1.35, 0.02)),
						ph,
						d,
						Shared.w(c, pot, 0.6),
						Enum.Material.Slate
					)
					local fd = d * 1.35
					local wallLook = cf.LookVector
					local wallYaw = math.atan2(-wallLook.X, -wallLook.Z)
					local plantPosM = (cf * CFrame.new(x, ph - 0.02, Shared.out(d * 1.35, 0.02))).Position
					local plant, added = MeshTemplates.placeShrub(c.model, {
						positionM = plantPosM,
						sizeM = Vector3.new(fd * 1.04, fd * 1.04, fd * 1.04),
						yawRad = wallYaw + r[1] * 6.28,
						kind = "pot_plant",
						color = KitCommon.jitter(C.leaf, c.rng, 0.15),
						role = "PlantFoliage",
						name = "PlantFoliage",
						canCollide = false,
						castShadow = false,
						sinkM = 0.025,
					})
					if plant and added > 0 then
						KitCommon.charge(c.e.budget, added)
						table.insert(c.e.parts, plant)
					end
				else
					local bw = 0.6 + r[3] * 0.2
					Shared.box(
						c,
						"StyrofoamBox",
						"StyrofoamBox",
						Vector3.new(bw, 0.3, 0.42),
						cf * CFrame.new(x, 0.155, Shared.out(0.42, 0.04)),
						Shared.w(c, C.styrofoam, 0.5),
						Enum.Material.SmoothPlastic
					)
					local wallLook = cf.LookVector
					local wallYaw = math.atan2(-wallLook.X, -wallLook.Z)
					local greenPosM = (cf * CFrame.new(x, 0.28, Shared.out(0.42, 0.04))).Position
					local plant, added = MeshTemplates.placeShrub(c.model, {
						positionM = greenPosM,
						sizeM = Vector3.new(bw - 0.06, 0.28, 0.36),
						yawRad = wallYaw,
						kind = "fern",
						color = KitCommon.jitter(C.leafDark, c.rng, 0.12),
						role = "PlantFoliage",
						name = "StyrofoamGreens",
						canCollide = false,
						castShadow = false,
						sinkM = 0.02,
					})
					if plant and added > 0 then
						KitCommon.charge(c.e.budget, added)
						table.insert(c.e.parts, plant)
					end
				end
			end
		end
	end

	-- 7) 고정 철물 (가장 낮은 우선순위): 선홈통 브래킷·가스관 클램프 (층마다)
	if near then
		for f = 1, math.min(floors, 4) do
			if not Shared.room(c, 2) then
				break
			end
			local y = (f - 1) * fh + 1.2
			Shared.box(
				c,
				"DownspoutBracket",
				"DownspoutBracket",
				Vector3.new(0.14, 0.04, 0.16),
				cf * CFrame.new(downX, y, Shared.out(0.16)),
				pvc,
				Enum.Material.Metal
			)
			Shared.box(
				c,
				"GasPipeClamp",
				"GasPipeClamp",
				Vector3.new(0.09, 0.03, 0.11),
				cf * CFrame.new(gasX, y + 0.4, Shared.out(0.11)),
				C.steel,
				Enum.Material.Metal
			)
		end
	end

	return KitCommon.result(c.model, c.e)
end

return AlleyMicroDetails
