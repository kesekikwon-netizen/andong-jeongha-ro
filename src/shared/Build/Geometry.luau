--!strict
-- 미터 단위 좌표를 Roblox 파트로 바꾸는 공용 헬퍼.
-- 모든 빌더는 이 모듈만 통해 파트를 만든다 (단위 실수 방지).

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.Config)

local Geometry = {}

-- 밤에만 켜지는 조명(가로등·보안등·전조등). 클라이언트 NightLights 가 이 태그로 켜고 끈다.
Geometry.NIGHT_LIGHT_TAG = "NightLight"
-- 밤에만 빛나는 렌즈 파트(낮에는 SmoothPlastic, 밤에는 Neon)
Geometry.NIGHT_LENS_TAG = "NightLens"
-- 한글 간판 글꼴. Roblox 로컬 글꼴 폴더(content/fonts/families, Studio version-9b2d1d8c74404035)에
-- NotoSansKR.json 은 없고, 한글 글리프는 "NotoSansCJKFallback.json"(이름 "NotoSansCJK Fallback", Regular 400,
-- rbxassetid://123924484074402) 에만 있다. 2026-12-17 확인.
Geometry.KOREAN_FONT = "rbxasset://fonts/families/NotoSansCJKFallback.json"

export type PartOptions = {
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	parent: Instance,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	rotationY: number?,
	shape: Enum.PartType?,
	castShadow: boolean?,
}

-- 꽉 찬 몸통(Body) 벽면에 붙는 창 유리 공통 옵션.
-- 뒤가 벽이라 투명도는 색만 섞고 투명 정렬·그림자 비용만 든다 → 불투명 + 그림자 없음.
-- (2026-11-12 실측: 항공 시점 렌더 CPU 9.2~10.0ms → 7.4ms, 외관 변화 거의 없음)
-- 실내가 보여야 하는 정면 상가 유리·출입문 유리에는 쓰지 않는다.
Geometry.WALL_GLASS_TRANSPARENCY = 0

-- lens 파트의 face 쪽으로 비추는 SpotLight(그림자 없음, 꺼진 채로 만든다). rangeM 은 미터(최대 60 stud).
function Geometry.nightLight(
	lens: BasePart,
	face: Enum.NormalId,
	angle: number,
	rangeM: number,
	brightness: number,
	color: Color3
): SpotLight
	local light = Instance.new("SpotLight")
	light.Face = face
	light.Angle = angle
	light.Range = math.min(60, rangeM * Config.StudsPerMeter)
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Enabled = false
	light.Parent = lens
	CollectionService:AddTag(light, Geometry.NIGHT_LIGHT_TAG)
	CollectionService:AddTag(lens, Geometry.NIGHT_LENS_TAG)
	return light
end

function Geometry.m2s(meters: number): number
	return meters * Config.StudsPerMeter
end

function Geometry.box(opts: PartOptions): Part
	local part = Instance.new("Part")
	part.Name = opts.name
	part.Anchored = true
	part.Size = opts.size * Config.StudsPerMeter
	part.Position = opts.position * Config.StudsPerMeter
	part.Color = opts.color
	part.Material = opts.material or Enum.Material.SmoothPlastic
	part.Transparency = opts.transparency or 0
	part.CanCollide = if opts.canCollide ~= nil then opts.canCollide else true
	if opts.castShadow ~= nil then
		part.CastShadow = opts.castShadow
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if opts.shape then
		part.Shape = opts.shape
	end
	if opts.rotationY and opts.rotationY ~= 0 then
		part.CFrame = CFrame.new(part.Position) * CFrame.Angles(0, math.rad(opts.rotationY), 0)
	end
	part.Parent = opts.parent
	return part
end

-- 앞면(정면) 창호 그리드. south/north는 fz 기준, east/west는 fx 기준.
function Geometry.windowGrid(
	parent: Instance,
	opts: {
		name: string,
		centerX: number,
		fz: number,
		centerZ: number?,
		fx: number?,
		facing: "south" | "north" | "east" | "west",
		width: number,
		floors: number,
		floorHeight: number,
		baseY: number,
		columns: number,
		windowWidth: number,
		windowHeight: number,
		color: Color3,
	}
): number
	local total = 0
	local usable = opts.width - (opts.columns + 1) * 1.2
	local pitch = usable / opts.columns
	local isEW = opts.facing == "east" or opts.facing == "west"
	for floor = 1, opts.floors do
		local y = opts.baseY + (floor - 1) * opts.floorHeight + opts.floorHeight * 0.55
		for col = 1, opts.columns do
			if isEW then
				local cz = opts.centerZ or 0
				local fx = opts.fx or opts.centerX
				local z = cz - usable / 2 + pitch * (col - 1) + pitch / 2
				Geometry.box({
					name = string.format("%s_F%d_C%d", opts.name, floor, col),
					size = Vector3.new(0.16, opts.windowHeight, opts.windowWidth),
					position = Vector3.new(
						fx + if opts.facing == "east" then 0.08 else -0.08,
						y,
						z
					),
					color = opts.color,
					parent = parent,
					material = Enum.Material.Glass,
					transparency = Geometry.WALL_GLASS_TRANSPARENCY,
					castShadow = false,
					canCollide = false,
				})
			else
				local x = opts.centerX - usable / 2 + pitch * (col - 1) + pitch / 2
				Geometry.box({
					name = string.format("%s_F%d_C%d", opts.name, floor, col),
					size = Vector3.new(opts.windowWidth, opts.windowHeight, 0.16),
					position = Vector3.new(
						x,
						y,
						opts.fz + if opts.facing == "south" then 0.08 else -0.08
					),
					color = opts.color,
					parent = parent,
					material = Enum.Material.Glass,
					transparency = Geometry.WALL_GLASS_TRANSPARENCY,
					castShadow = false,
					canCollide = false,
				})
			end
			total += 1
		end
	end
	return total
end

function Geometry.sign(
	parent: Instance,
	opts: {
		name: string,
		size: Vector3,
		position: Vector3,
		text: string,
		textColor: Color3,
		backgroundColor: Color3,
		rotationY: number?,
		doubleSided: boolean?,
		maxDistance: number?,
		face: Enum.NormalId?,
	}
): Part
	local board = Geometry.box({
		name = opts.name,
		size = opts.size,
		position = opts.position,
		color = opts.backgroundColor,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		rotationY = opts.rotationY,
	})

	-- 빈 문구 = 빈 간판판(미검증 건물). 글자 GUI 를 만들지 않는다.
	if opts.text == "" then
		board:SetAttribute("blankSign", true)
		return board
	end
	local faces: { Enum.NormalId } = if opts.doubleSided == false
		then { opts.face or Enum.NormalId.Back }
		else { Enum.NormalId.Front, Enum.NormalId.Back }
	local maxDist = opts.maxDistance or 280
	for idx, face in faces do
		local surface = Instance.new("SurfaceGui")
		surface.Name = if idx == 1 then "Sign" else "SignBack"
		surface.Face = face
		surface.CanvasSize = Vector2.new(320, 96)
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.MaxDistance = maxDist
		surface.LightInfluence = 0.2
		surface.ZOffset = 0.05
		surface.Parent = board

		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(0.92, 0.84)
		label.Position = UDim2.fromScale(0.04, 0.08)
		label.BackgroundTransparency = 1
		label.Text = opts.text
		label.TextScaled = true
		label.TextColor3 = opts.textColor
		label.TextStrokeTransparency = 0.82
		label.TextStrokeColor3 = Color3.fromRGB(16, 18, 22)
		label.FontFace =
			Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		label.Parent = surface
	end

	return board
end

return Geometry
