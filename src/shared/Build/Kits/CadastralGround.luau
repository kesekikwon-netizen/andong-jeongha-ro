--!strict
-- 연속지적도(LP_PA_CBND_BUBUN) 및 도시계획 공간시설(LT_C_UPISUQ153) 면 지반 키트.
-- CadastralGroundData 의 삼각형({ kind, x1, z1, x2, z2, x3, z3 })을
-- 직각삼각형 2분할 WedgePart 로 정확히 렌더링한다.
--
-- Y-좌표 계약(m, Z-fighting 0건):
--   Ground (4장 콘크리트 바탕)  : 윗면 0.00
--   farm (전/답)                : 윗면 0.03
--   forest (임)                 : 윗면 0.04
--   park (공/어린이·근린공원)   : 윗면 0.05
--   buffer_green (완충녹지)     : 윗면 0.055
--   water (천/구)               : 윗면 0.06
--   road (도 지적도로 면)       : 윗면 0.17  (RoadNetwork 0.18, Street 0.20 아래)

local Config = require(script.Parent.Parent.Parent.Config)
local CadastralGroundData = require(script.Parent.Parent.Parent.Data.CadastralGroundData)
local Street = require(script.Parent.Street)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)

local CadastralGround = {}

type LayerStyle = {
	name: string,
	yTop: number,
	thick: number,
	color: Color3,
	material: Enum.Material,
	variant: string?,
}

local STYLES: { [string]: LayerStyle } = {
	farm = {
		name = "CadastralLand_farm",
		yTop = 0.03,
		thick = 0.06,
		color = Color3.fromRGB(128, 118, 86),
		material = Enum.Material.Ground,
	},
	forest = {
		name = "CadastralLand_forest",
		yTop = 0.04,
		thick = 0.06,
		color = Color3.fromRGB(78, 108, 56),
		material = Enum.Material.LeafyGrass,
	},
	park = {
		name = "CadastralLand_park",
		yTop = 0.05,
		thick = 0.06,
		color = Color3.fromRGB(104, 138, 72),
		material = Enum.Material.Grass,
	},
	buffer_green = {
		name = "CadastralLand_buffer_green",
		yTop = 0.055,
		thick = 0.06,
		color = Color3.fromRGB(88, 122, 62),
		material = Enum.Material.Grass,
	},
	water = {
		name = "CadastralLand_water",
		yTop = 0.06,
		thick = 0.08,
		color = Color3.fromRGB(74, 118, 146),
		material = Enum.Material.SmoothPlastic,
	},
	road = {
		name = "CadastralAsphalt",
		yTop = 0.17,
		thick = 0.17,
		color = Color3.fromRGB(58, 60, 65), -- RoadNet 아스팔트와 같은 색·재질: 도로 끝의 이음이 보이지 않게
		material = Enum.Material.Asphalt,
		variant = Street.MATS.asphalt,
	},
}

local MIN_LEG = 0.05 -- m

local function makeRightWedge(
	parent: Instance,
	style: LayerStyle,
	spm: number,
	tip: Vector3,
	foot: Vector3,
	apex: Vector3
): boolean
	local legVec = foot - tip
	local hVec = apex - foot
	local legLen = legVec.Magnitude
	local hLen = hVec.Magnitude
	if legLen < MIN_LEG or hLen < MIN_LEG then
		return false
	end
	local up = hVec / hLen
	local back = legVec / legLen
	local right = up:Cross(back)
	if right.Magnitude < 0.5 then
		return false
	end
	right = right.Unit
	local mid = (tip + apex) * 0.5
	local posY = (style.yTop - style.thick * 0.5) * spm

	local w = Instance.new("WedgePart")
	w.Name = style.name
	w.Anchored = true
	w.CanCollide = true
	w.CastShadow = false
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Material = style.material
	w.Color = style.color
	if style.variant then
		w.MaterialVariant = style.variant
		w:SetAttribute("Role", "StreetAsphalt") -- 재질 후처리가 다른 아스팔트로 바꾸지 않게
	end
	w.Size = Vector3.new(style.thick * spm, hLen * spm, legLen * spm)
	w.CFrame = CFrame.fromMatrix(Vector3.new(mid.X * spm, posY, mid.Z * spm), right, up, back)
	w.Parent = parent
	return true
end

function CadastralGround.build(): (Model, number)
	Street.ensureMaterials()
	local model = Instance.new("Model")
	model.Name = "CadastralGround"
	local spm = Config.StudsPerMeter
	local parts = 0

	for _, tri in CadastralGroundData do
		local kind = tri[1]
		local style = if type(kind) == "string" then STYLES[kind] else nil
		if style then
			local a = Vector3.new(tri[2] :: number, 0, tri[3] :: number)
			local b = Vector3.new(tri[4] :: number, 0, tri[5] :: number)
			local c = Vector3.new(tri[6] :: number, 0, tri[7] :: number)
			-- 꼭짓점 3개 모두 경계 내부인 삼각형만 생성해 내각(-105, 115) 바깥으로 녹색 쐐기가 튀어나오지 않게 한다.
			if
				not DistrictBounds.contains(a.X, a.Z, 0.5)
				or not DistrictBounds.contains(b.X, b.Z, 0.5)
				or not DistrictBounds.contains(c.X, c.Z, 0.5)
			then
				continue
			end

			-- 가장 긴 변을 밑변(A-B)으로 선택하면 수선의 발 H 가 항상 선분 AB 내부에 놓인다.
			local ab = (b - a).Magnitude
			local bc = (c - b).Magnitude
			local ca = (a - c).Magnitude
			if bc >= ab and bc >= ca then
				a, b, c = b, c, a
			elseif ca >= ab and ca >= bc then
				a, b, c = c, a, b
			end

			local edge = b - a
			local lenSq = edge:Dot(edge)
			if lenSq >= MIN_LEG * MIN_LEG then
				local t = (c - a):Dot(edge) / lenSq
				local h = a + edge * t
				if makeRightWedge(model, style, spm, a, h, c) then
					parts += 1
				end
				if makeRightWedge(model, style, spm, b, h, c) then
					parts += 1
				end
			end
		end
	end

	model:SetAttribute("parts", parts)
	return model, parts
end

return CadastralGround
