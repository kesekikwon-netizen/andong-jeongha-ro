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

local function palette(data: Instance): { number }
	local packed: { number } = {}
	local rgb = string.split((data:FindFirstChild("Palette") :: StringValue).Value, ",")
	for i = 1, #rgb - 2, 3 do
		local r, g, b = tonumber(rgb[i]) or 0, tonumber(rgb[i + 1]) or 0, tonumber(rgb[i + 2]) or 0
		table.insert(packed, bit32.bor(r, bit32.lshift(g, 8), bit32.lshift(b, 16), 0xFF000000))
	end
	return packed
end

local function decode(data: Instance, colors: { number }, tileId: string, height: number): Content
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
	for i = 0, count - 1 do
		buffer.writeu32(rgba, i * 4, colors[buffer.readu8(index, i) + 1])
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
