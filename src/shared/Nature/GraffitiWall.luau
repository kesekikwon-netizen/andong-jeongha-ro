--!strict
--!native
-- 방벽 전체를 두르는 연속 스프레이 그라피티(테두리·이음매 없음).
--
-- 그림: assets/blender/nature/graffiti/generate_ring_wall.py 가 그린 400 m 고리(양 끝이 이어진다).
-- 자료: Nature/GraffitiData/*.txt (색 번호 -> zstd -> base64). encode_ring_wall.py 가 만든다.
-- 화면: 장마다 EditableImage 하나를 만들어 모든 패널이 함께 쓴다(12장, 약 20 MB).
-- EditableImage 는 저장되지 않으므로 편집 빌드와 클라이언트 시작 때 각각 bindAll 을 부른다.

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService")

local GraffitiWall = {}

GraffitiWall.TAG = "GraffitiWallTile"
GraffitiWall.RING_M = 400

local TILE_W = 1024
local PX_PER_M = 20.48
local TOP_M = 82
local SPLIT_M = TOP_M - 1475 / PX_PER_M -- 위·아래 그림의 경계 높이(9.98 m)

type Zone = {
	name: string,
	tiles: number,
	tileM: number,
	height: number,
	topM: number,
	heightM: number,
}

local UPPER: Zone = {
	name = "Upper",
	tiles = 4,
	tileM = 100,
	height = 737,
	topM = TOP_M,
	heightM = 1475 / PX_PER_M,
}
local LOWER: Zone = {
	name = "Lower",
	tiles = 8,
	tileM = 50,
	height = 245,
	topM = SPLIT_M,
	heightM = 245 / PX_PER_M,
}

local cached: { [string]: Content } = {}
local images: { EditableImage } = {}

-- 오래된 벽처럼 보이게: 색을 빼고 콘크리트 쪽으로 바래게 한 색표를 바랜 정도·때 단계마다 미리 만든다
local FADES = 24
local STAINS = 4
local COLOR_KEEP = 0.36 -- 남기는 채도
local FADE_MIN, FADE_MAX = 0.4, 0.97 -- 콘크리트로 섞이는 비율
local CONCRETE = { 158, 153, 144 }

local function palette(data: Instance): { { number } }
	local rgb = string.split((data:FindFirstChild("Palette") :: StringValue).Value, ",")
	local tables: { { number } } = {}
	for stain = 0, STAINS - 1 do
		for step = 0, FADES - 1 do
			local fade = FADE_MIN + (FADE_MAX - FADE_MIN) * step / (FADES - 1)
			local dark = 1 - stain * 0.075
			local packed = table.create(256, 0)
			for i = 1, #rgb - 2, 3 do
				local c = {
					tonumber(rgb[i]) or 0,
					tonumber(rgb[i + 1]) or 0,
					tonumber(rgb[i + 2]) or 0,
				}
				local grey = c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11
				local v = 0xFF000000
				for k = 1, 3 do
					local x = grey + (c[k] - grey) * COLOR_KEEP
					x = (x + (CONCRETE[k] - x) * fade) * dark
					v = bit32.bor(
						v,
						bit32.lshift(math.clamp(math.floor(x + 0.5), 0, 255), 8 * (k - 1))
					)
				end
				packed[(i - 1) // 3 + 1] = v
			end
			table.insert(tables, packed)
		end
	end
	return tables
end

local function decode(
	data: Instance,
	colors: { { number } },
	tileId: string,
	height: number
): Content
	local parts: { string } = {}
	local p = 1
	while true do
		local chunk = data:FindFirstChild(`{tileId}_{p}`)
		if not chunk then
			break
		end
		table.insert(parts, (chunk :: StringValue).Value)
		p += 1
	end
	local packedData = EncodingService:Base64Decode(buffer.fromstring(table.concat(parts)))
	local index = EncodingService:DecompressBuffer(packedData, Enum.CompressionAlgorithm.Zstd)
	local count = TILE_W * height
	assert(buffer.len(index) == count, `graffiti tile {tileId} has a wrong size`)

	local rgba = buffer.create(count * 4)
	-- 8픽셀 칸마다 얼룩을 정하고(고리가 이어지도록 원 위에서 잡음을 뽑는다), 빗물 자국은 세로줄로 더한다
	local upper = string.sub(tileId, 1, 5) == "Upper"
	local zone = if upper then UPPER else LOWER
	local tile = (tonumber(string.match(tileId, "%d+$")) or 1) - 1
	local pxM = zone.tileM / TILE_W
	local radius = GraffitiWall.RING_M / (2 * math.pi)
	local CELL = 8
	local wide = TILE_W // CELL
	local patch = table.create(wide, 0)
	local streak = table.create(TILE_W, 0)
	for x = 0, TILE_W - 1 do
		local a = (tile * zone.tileM + x * pxM) / radius
		streak[x + 1] =
			math.max(0, math.noise(math.cos(a) * radius * 1.7, math.sin(a) * radius * 1.7, 3.3))
	end
	for y = 0, height - 1 do
		local high = zone.topM - y * pxM
		if y % CELL == 0 then
			for c = 0, wide - 1 do
				local a = (tile * zone.tileM + (c + 0.5) * CELL * pxM) / radius
				local px, pz = math.cos(a) * radius, math.sin(a) * radius
				patch[c + 1] = 0.42
					+ math.noise(px / 11, pz / 11, high / 11) * 0.75
					+ math.noise(px / 2.3, pz / 2.3, high / 3.1 + 40) * 0.5
			end
		end
		-- 빗물은 위에서 내려오며 옅어진다
		local wet = 0.35 + 0.65 * math.clamp(high / TOP_M, 0, 1)
		local row = y * TILE_W
		for x = 0, TILE_W - 1 do
			local grain = ((x * 7919 + y * 104729) % 97) / 97 - 0.5
			local rain = streak[x + 1] * wet
			local f = patch[x // CELL + 1] + rain * 0.5 + grain * 0.13
			local step = math.clamp(f * FADES // 1, 0, FADES - 1)
			local stain = math.clamp((rain * 5 + grain * 1.1) // 1, 0, STAINS - 1)
			local i = row + x
			buffer.writeu32(
				rgba,
				i * 4,
				colors[stain * FADES + step + 1][buffer.readu8(index, i) + 1]
			)
		end
	end
	local size = Vector2.new(TILE_W, height)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, rgba)
	table.insert(images, image)
	return Content.fromObject(image)
end

-- 패널 안쪽 면에 고리 그림의 [ringStartM, ringStartM + lengthM] 구간을 붙인다.
-- ringStartM 은 안에서 볼 때 패널 왼쪽 끝의 위치다.
function GraffitiWall.attach(
	panel: BasePart,
	face: Enum.NormalId,
	zoneName: "upper" | "lower",
	ringStartM: number,
	lengthM: number,
	bottomM: number,
	topM: number
)
	local zone = if zoneName == "upper" then UPPER else LOWER

	-- Folder 아래에 두고 Adornee 로 잇는다: 간판 밤 조명 처리가 벽화를 건드리지 않게 한다.
	local host = Instance.new("Folder")
	host.Name = "MuralHost"

	local gui = Instance.new("SurfaceGui")
	gui.Name = "GraffitiWall"
	gui.Adornee = panel
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = if zoneName == "upper" then Vector2.new(1024, 512) else Vector2.new(1024, 128)
	gui.LightInfluence = 1
	gui.ClipsDescendants = true
	gui.MaxDistance = 4000
	gui.ResetOnSpawn = false
	gui:SetAttribute("GraffitiMural", true)

	local panelH = topM - bottomM
	local first = math.floor(ringStartM / zone.tileM)
	local last = math.floor((ringStartM + lengthM - 1e-3) / zone.tileM)
	for t = first, last do
		local label = Instance.new("ImageLabel")
		label.Name = "Tile"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.ScaleType = Enum.ScaleType.Stretch
		label.Position =
			UDim2.fromScale((t * zone.tileM - ringStartM) / lengthM, (topM - zone.topM) / panelH)
		label.Size = UDim2.fromScale(zone.tileM / lengthM, zone.heightM / panelH)
		label:SetAttribute("TileId", zone.name .. (t % zone.tiles + 1))
		label:SetAttribute("TileHeight", zone.height)
		CollectionService:AddTag(label, GraffitiWall.TAG)
		label.Parent = gui
	end
	gui.Parent = host
	host.Parent = panel
end

-- 벽의 모든 조각에 그림을 넣는다. 그림 만들기가 막히면 콘크리트 벽으로 남고 경고 한 줄만 낸다.
function GraffitiWall.bindAll()
	local data = script.Parent:WaitForChild("GraffitiData", 20)
	if not data then
		warn("[GraffitiWall] GraffitiData missing")
		return
	end
	local colors = palette(data)
	local byTile: { [string]: { ImageLabel } } = {}
	for _, label in CollectionService:GetTagged(GraffitiWall.TAG) do
		local id = label:GetAttribute("TileId")
		if label:IsA("ImageLabel") and type(id) == "string" then
			byTile[id] = byTile[id] or {}
			table.insert(byTile[id], label)
		end
	end
	for id, labels in byTile do
		if not cached[id] then
			local ok, result =
				pcall(decode, data, colors, id, labels[1]:GetAttribute("TileHeight") :: number)
			if not ok then
				warn("[GraffitiWall] image not available:", result)
				return
			end
			cached[id] = result
			task.wait()
		end
		for _, label in labels do
			label.ImageContent = cached[id]
		end
	end
end

function GraffitiWall.cleanup()
	for _, image in images do
		image:Destroy()
	end
	table.clear(images)
	table.clear(cached)
end

return GraffitiWall
