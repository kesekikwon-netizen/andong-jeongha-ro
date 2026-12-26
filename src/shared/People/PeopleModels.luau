--!strict
-- 보행자 본보기: 로블록스 공식 무료 몸·머리·옷(제작자 Roblox, 가격 0)으로 만든 동네 사람들.
-- 서버가 시작할 때 한 번 만들어 ReplicatedStorage.PeopleModels 에 두고, 클라이언트 군중이 복제한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PeopleModels = {}

PeopleModels.FOLDER_NAME = "PeopleModels"

local MAN = {
	torso = 86500008,
	ra = 86500036,
	la = 86500054,
	ll = 86500064,
	rl = 86500078,
	head = 10725826963,
}
local WOMAN = {
	torso = 86499666,
	ra = 86499698,
	la = 86499716,
	ll = 86499753,
	rl = 86499793,
	head = 10725626210,
}
local CITY = {
	torso = 2492674027,
	ra = 2492669375,
	la = 2492667589,
	ll = 2492671662,
	rl = 2492670347,
	head = 15093243863,
}

local HAIR = {
	short = 62234425,
	side = 376548738,
	bangs = 451221329,
	curly = 63690008,
	long = 376526888,
	bun = 62724852,
}
local JEANS = 382537569
local GREEN_JEANS = 144076760
local JEAN_SHORTS = 382537950
local CARGO = { 6984740059, Enum.AccessoryType.Pants }

local SWEATER_BLACK = { 9240757332, Enum.AccessoryType.Sweater }
local SWEATER_BEIGE = { 6984769289, Enum.AccessoryType.Sweater }
local SWEATER_GRAY = { 9240758221, Enum.AccessoryType.Sweater }
local DENIM = { 8516609675, Enum.AccessoryType.Jacket }
local DENIM_WHITE = { 8516612751, Enum.AccessoryType.Jacket }
local HOODED = { 8516620262, Enum.AccessoryType.Jacket }
local LEATHER_BROWN = { 6984767443, Enum.AccessoryType.Jacket }
local TEE_WHITE = { 7178737816, Enum.AccessoryType.TShirt }
local TEE_GRAY = { 9112474888, Enum.AccessoryType.TShirt }
local TEE_STRIPE = { 9112483644, Enum.AccessoryType.TShirt }
local TEE_STRIPE_DARK = { 9119670803, Enum.AccessoryType.TShirt }

local BLACK_HAIR = Color3.fromRGB(36, 30, 28)
local BROWN_HAIR = Color3.fromRGB(66, 46, 36)
local GRAY_HAIR = Color3.fromRGB(150, 150, 152)
local WHITE_HAIR = Color3.fromRGB(196, 196, 198)

type Spec = {
	role: string,
	body: { [string]: number },
	hair: number,
	hairColor: Color3,
	wear: { { any } },
	pants: number,
	under: Color3, -- 옷 사이로 보이는 허리
	proportion: number,
	heightM: number,
	child: boolean?,
}

local WHITE = Color3.fromRGB(226, 226, 222)
local DARK = Color3.fromRGB(44, 46, 52)
local BEIGE = Color3.fromRGB(206, 196, 176)
local GRAY = Color3.fromRGB(98, 104, 112)

local SPECS: { Spec } = {
	-- 학부모·주민
	{
		role = "parent",
		body = WOMAN,
		hair = HAIR.long,
		hairColor = BLACK_HAIR,
		wear = { SWEATER_BEIGE },
		pants = GREEN_JEANS,
		under = BEIGE,
		proportion = 0.6,
		heightM = 1.62,
	},
	{
		role = "parent",
		body = CITY,
		hair = HAIR.bun,
		hairColor = BLACK_HAIR,
		wear = { DENIM, TEE_STRIPE },
		pants = 0,
		under = WHITE,
		proportion = 0,
		heightM = 1.64,
	},
	{
		role = "parent",
		body = CITY,
		hair = HAIR.long,
		hairColor = BROWN_HAIR,
		wear = { SWEATER_GRAY },
		pants = 0,
		under = GRAY,
		proportion = 0,
		heightM = 1.60,
	},
	{
		role = "parent",
		body = MAN,
		hair = HAIR.short,
		hairColor = BLACK_HAIR,
		wear = { HOODED, TEE_WHITE },
		pants = JEANS,
		under = WHITE,
		proportion = 0.7,
		heightM = 1.75,
	},
	{
		role = "parent",
		body = MAN,
		hair = HAIR.side,
		hairColor = BLACK_HAIR,
		wear = { SWEATER_BLACK, CARGO },
		pants = JEANS,
		under = DARK,
		proportion = 0.7,
		heightM = 1.73,
	},
	{
		role = "parent",
		body = MAN,
		hair = HAIR.bangs,
		hairColor = BROWN_HAIR,
		wear = { DENIM_WHITE, TEE_STRIPE_DARK },
		pants = JEANS,
		under = DARK,
		proportion = 0.6,
		heightM = 1.76,
	},
	-- 어르신
	{
		role = "elder",
		body = WOMAN,
		hair = HAIR.curly,
		hairColor = GRAY_HAIR,
		wear = { SWEATER_GRAY },
		pants = GREEN_JEANS,
		under = GRAY,
		proportion = 0.4,
		heightM = 1.53,
	},
	{
		role = "elder",
		body = MAN,
		hair = HAIR.side,
		hairColor = WHITE_HAIR,
		wear = { LEATHER_BROWN, TEE_WHITE, CARGO },
		pants = JEANS,
		under = WHITE,
		proportion = 0.5,
		heightM = 1.65,
	},
	{
		role = "elder",
		body = WOMAN,
		hair = HAIR.bun,
		hairColor = WHITE_HAIR,
		wear = { SWEATER_BEIGE },
		pants = JEANS,
		under = BEIGE,
		proportion = 0.4,
		heightM = 1.51,
	},
	-- 초등학생
	{
		role = "pupil",
		body = MAN,
		hair = HAIR.bangs,
		hairColor = BLACK_HAIR,
		wear = { TEE_STRIPE },
		pants = JEANS,
		under = WHITE,
		proportion = 0,
		heightM = 1.30,
		child = true,
	},
	{
		role = "pupil",
		body = WOMAN,
		hair = HAIR.long,
		hairColor = BLACK_HAIR,
		wear = { DENIM, TEE_WHITE },
		pants = JEANS,
		under = WHITE,
		proportion = 0,
		heightM = 1.27,
		child = true,
	},
	{
		role = "pupil",
		body = MAN,
		hair = HAIR.short,
		hairColor = BLACK_HAIR,
		wear = { TEE_GRAY },
		pants = JEAN_SHORTS,
		under = GRAY,
		proportion = 0,
		heightM = 1.34,
		child = true,
	},
	{
		role = "pupil",
		body = WOMAN,
		hair = HAIR.bun,
		hairColor = BROWN_HAIR,
		wear = { SWEATER_BEIGE },
		pants = GREEN_JEANS,
		under = BEIGE,
		proportion = 0,
		heightM = 1.24,
		child = true,
	},
	-- 상인
	{
		role = "shopkeeper",
		body = MAN,
		hair = HAIR.short,
		hairColor = BLACK_HAIR,
		wear = { SWEATER_GRAY, CARGO },
		pants = JEANS,
		under = GRAY,
		proportion = 0.6,
		heightM = 1.71,
	},
	{
		role = "shopkeeper",
		body = WOMAN,
		hair = HAIR.bun,
		hairColor = BLACK_HAIR,
		wear = { SWEATER_BLACK },
		pants = JEANS,
		under = DARK,
		proportion = 0.6,
		heightM = 1.60,
	},
}

local SKINS = {
	Color3.fromRGB(220, 172, 138),
	Color3.fromRGB(208, 158, 124),
	Color3.fromRGB(228, 184, 152),
}

local function describe(spec: Spec, skin: Color3): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	d.Torso, d.RightArm, d.LeftArm = spec.body.torso, spec.body.ra, spec.body.la
	d.RightLeg, d.LeftLeg, d.Head = spec.body.rl, spec.body.ll, spec.body.head
	d.HairAccessory = tostring(spec.hair)
	d.Pants = spec.pants
	d.BodyTypeScale = if spec.child then 0 else 1
	d.ProportionScale = spec.proportion
	d.WidthScale = if spec.child then 0.8 else 0.85
	d.DepthScale = 0.85
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	d.LeftLegColor, d.RightLegColor = skin, skin
	d.TorsoColor = spec.under
	local list = {}
	for i, item in spec.wear do
		table.insert(list, {
			AssetId = item[1],
			AccessoryType = item[2],
			IsLayered = true,
			Order = 10 - i,
		})
	end
	d:SetAccessories(list, false)
	return d
end

local function dyeHair(model: Model, color: Color3)
	for _, acc in model:GetChildren() do
		if acc:IsA("Accessory") and acc.AccessoryType == Enum.AccessoryType.Hair then
			local handle = acc:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				for _, c in handle:GetChildren() do
					if c:IsA("SurfaceAppearance") then
						c:Destroy()
					elseif c:IsA("SpecialMesh") then
						c.TextureId = ""
					end
				end
				if handle:IsA("MeshPart") then
					handle.TextureID = ""
				end
				handle.Color = color
				handle.Material = Enum.Material.SmoothPlastic
			end
		end
	end
end

-- 서버 전용. 하나가 실패해도 나머지로 간다. 끝나면 Ready 속성을 단다.
function PeopleModels.buildAll()
	local folder = Instance.new("Folder")
	folder.Name = PeopleModels.FOLDER_NAME
	folder.Parent = ReplicatedStorage
	local pending = #SPECS
	for i, spec in SPECS do
		task.spawn(function()
			local ok, result = pcall(function(): Model
				return Players:CreateHumanoidModelFromDescriptionAsync(
					describe(spec, SKINS[(i - 1) % #SKINS + 1]),
					Enum.HumanoidRigType.R15
				)
			end)
			if ok then
				local model = result
				dyeHair(model, spec.hairColor)
				local animate = model:FindFirstChild("Animate")
				if animate then
					animate:Destroy()
				end
				model.Name = string.format("%s_%02d", spec.role, i)
				model:SetAttribute("role", spec.role)
				model:SetAttribute("heightM", spec.heightM)
				model.Parent = folder
			else
				warn("[PeopleModels]", spec.role, result)
			end
			pending -= 1
			if pending == 0 then
				folder:SetAttribute("Ready", true)
			end
		end)
	end
end

-- 클라이언트: 본보기가 준비될 때까지 기다린다. 시간이 지나면 지금까지 온 것만 쓴다.
function PeopleModels.waitReady(timeoutS: number)
	local deadline = os.clock() + timeoutS
	local folder = ReplicatedStorage:WaitForChild(PeopleModels.FOLDER_NAME, timeoutS)
	while folder and not folder:GetAttribute("Ready") and os.clock() < deadline do
		task.wait(0.2)
	end
end

function PeopleModels.pick(role: string, seed: number): Model?
	local folder = ReplicatedStorage:FindFirstChild(PeopleModels.FOLDER_NAME)
	if not folder then
		return nil
	end
	local fits: { Model } = {}
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("role") == role then
			table.insert(fits, m)
		end
	end
	if #fits == 0 then
		return nil
	end
	table.sort(fits, function(a, b)
		return a.Name < b.Name
	end)
	return fits[math.abs(seed) // 7 % #fits + 1]
end

return PeopleModels
