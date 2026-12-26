--!strict
--!native
-- 옥상 설비 키트 (2026-12-26 Scene 1 개편):
--   물탱크(FRP 조립식 / 스테인리스) · 에어컨 실외기 · TV 안테나 · 위성 접시 ·
--   계단실(옥탑 출입구: 얼룩 없는 깔끔한 외장) · 안전 난간 · 태양광 패널 · 자동 배치(scatter).
--   Shophouse 가 이미 Stairhouse 를 만들지 않거나, KitFacade 가 중복 옥탑을 방지하도록 spec.penthouse 를 존중한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Parent.Parent.Config)
local KitCommon = require(script.Parent.KitCommon)
local WindowKit = require(script.Parent.WindowKit)

local RooftopEquipment = {}

local SPM = Config.StudsPerMeter
local STEEL = Color3.fromRGB(92, 96, 102)

local function findPropTemplate(name: string): Instance?
	for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
		local rf = ReplicatedStorage:FindFirstChild(folderName)
		local found = if rf then rf:FindFirstChild(name) else nil
		if found and (found:IsA("Model") or found:IsA("BasePart")) then
			return found
		end
	end
	local okS, serverStorage = pcall(function()
		return game:GetService("ServerStorage")
	end)
	if okS and serverStorage then
		for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
			local sf = serverStorage:FindFirstChild(folderName)
			local found = if sf then sf:FindFirstChild(name) else nil
			if found and (found:IsA("Model") or found:IsA("BasePart")) then
				return found
			end
		end
	end
	return nil
end

local function placePropTemplate(
	tplName: string,
	parent: Instance,
	cf: CFrame,
	targetHeightM: number,
	role: string,
	lod: KitCommon.Lod,
	budget: KitCommon.Budget?
): KitCommon.KitResult?
	if KitCommon.remaining(budget) < 1 then
		return nil
	end
	local tpl = findPropTemplate(tplName)
	if not tpl then
		return nil
	end
	local clone = tpl:Clone()
	clone.Name = tplName
	local parts: { BasePart } = {}
	local targetCF = KitCommon.toStuds(cf)
	if clone:IsA("Model") then
		local _, bb = clone:GetBoundingBox()
		if bb.Y > 0.05 then
			local scale = math.clamp((targetHeightM * SPM) / bb.Y, 0.1, 10)
			clone:ScaleTo(clone:GetScale() * scale)
		end
		local newCF, newSize = clone:GetBoundingBox()
		clone.WorldPivot = CFrame.new(newCF.Position - Vector3.new(0, newSize.Y / 2, 0))
		clone:PivotTo(targetCF)
		clone.Parent = parent
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d:SetAttribute(KitCommon.ROLE_ATTR, role)
				table.insert(parts, d)
			end
		end
		KitCommon.charge(budget, #parts)
		return { model = clone, instances = parts, parts = #parts, lod = lod, dropped = 0 }
	elseif clone:IsA("BasePart") then
		clone.CFrame = targetCF * CFrame.new(0, clone.Size.Y / 2, 0)
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone:SetAttribute(KitCommon.ROLE_ATTR, role)
		clone.Parent = parent
		table.insert(parts, clone)
		KitCommon.charge(budget, 1)
		return { model = nil, instances = parts, parts = 1, lod = lod, dropped = 0 }
	end
	clone:Destroy()
	return nil
end

local function start(
	parent: Instance,
	name: string,
	style: any,
	seed: any,
	lod: any,
	budget: KitCommon.Budget?
): (Model, KitCommon.Emitter, Random, number)
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local model = KitCommon.newModel(parent, name, "RooftopEquipment", l)
	local e = KitCommon.emitter(model, l, budget)
	local wx = KitCommon.pickWeathering(style, rng)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)
	return model, e, rng, wx
end

function RooftopEquipment.waterTank(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local wantLod = KitCommon.normLod(lod or (budget and budget.lod))
	local tplRes = placePropTemplate(
		"FacadeRooftopWaterTank",
		parent,
		cf,
		spec.height or 1.7,
		"WaterTankSteel",
		wantLod,
		budget
	)
	if tplRes then
		return tplRes
	end
	local model, e, rng, wx = start(parent, "WaterTank", style, seed, lod, budget)
	local kind = spec.kind or (if rng:NextNumber() < 0.55 then "stainless" else "panel")
	local l = e.lod
	if kind == "panel" then
		local W: number = spec.width or 1.8
		local D: number = spec.depth or 1.8
		local H: number = spec.height or 1.7
		local tones = {
			Color3.fromRGB(224, 222, 214),
			Color3.fromRGB(186, 208, 220),
			Color3.fromRGB(214, 216, 212),
		}
		local body = KitCommon.weather(
			KitCommon.get(style, "tankColor", tones[rng:NextInteger(1, #tones)]),
			wx * 0.4
		)
		local base = if l == "far" then 0 else 0.25
		KitCommon.add(e, {
			name = "TankBody",
			size = Vector3.new(W, H, D),
			cf = cf * CFrame.new(0, base + H / 2, 0),
			color = body,
			role = "WaterTankPanel",
			material = Enum.Material.SmoothPlastic,
			canCollide = true,
			weathering = wx,
		})
		if l == "far" then
			return KitCommon.result(model, e)
		end
		for i, sx in { -1, 1 } do
			KitCommon.add(e, {
				name = string.format("TankSkid_%d", i),
				size = Vector3.new(0.14, 0.25, D + 0.16),
				cf = cf * CFrame.new(sx * (W / 2 - 0.3), 0.125, 0),
				color = KitCommon.weather(STEEL, wx * 0.5),
				role = "SteelFrame",
				material = Enum.Material.Metal,
			})
		end
		if l == "mid" then
			return KitCommon.result(model, e)
		end
		for i = 1, math.max(1, math.floor(H) - 1) do
			KitCommon.add(e, {
				name = string.format("TankPanelBand_%d", i),
				size = Vector3.new(W + 0.04, 0.05, D + 0.04),
				cf = cf * CFrame.new(0, base + H * i / math.max(2, math.floor(H)), 0),
				color = KitCommon.weather(body, 0.18),
				role = "WaterTankPanelSeam",
				material = Enum.Material.SmoothPlastic,
				castShadow = false,
			})
		end
		KitCommon.add(e, {
			name = "TankHatch",
			size = Vector3.new(0.06, 0.55, 0.55),
			cf = cf * CFrame.new(W / 4, base + H + 0.03, 0) * KitCommon.UPRIGHT,
			color = KitCommon.weather(body, 0.15),
			role = "WaterTankHatch",
			shape = Enum.PartType.Cylinder,
		})
		KitCommon.add(e, {
			name = "TankPipe",
			size = Vector3.new(base + 0.5, 0.09, 0.09),
			cf = cf * CFrame.new(-W / 4, (base + 0.5) / 2, -D / 2 - 0.08) * KitCommon.UPRIGHT,
			color = Color3.fromRGB(188, 190, 194),
			role = "Pipe",
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
		})
		return KitCommon.result(model, e)
	end
	local Dm: number = spec.diameter or 1.25
	local H: number = spec.height or 1.65
	local stainless = kind == "stainless"
	local body = if stainless
		then Color3.fromRGB(204, 206, 210)
		else KitCommon.get(style, "tankColor", Color3.fromRGB(122, 174, 204))
	body = KitCommon.weather(body, wx * 0.35)
	KitCommon.add(e, {
		name = "TankBody",
		size = Vector3.new(H, Dm, Dm),
		cf = cf * CFrame.new(0, 0.15 + H / 2, 0) * KitCommon.UPRIGHT,
		color = body,
		role = if stainless then "WaterTankSteel" else "WaterTankPE",
		material = if stainless then Enum.Material.Metal else Enum.Material.SmoothPlastic,
		reflectance = if stainless then 0.2 else nil,
		shape = Enum.PartType.Cylinder,
		canCollide = true,
		weathering = wx,
	})
	if l == "far" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "TankLid",
		size = Vector3.new(0.10, Dm * 0.44, Dm * 0.44),
		cf = cf * CFrame.new(0, 0.15 + H + 0.05, 0) * KitCommon.UPRIGHT,
		color = KitCommon.weather(body, 0.15),
		role = "WaterTankHatch",
		shape = Enum.PartType.Cylinder,
	})
	if l == "near" then
		KitCommon.add(e, {
			name = "TankPad",
			size = Vector3.new(Dm + 0.2, 0.15, Dm + 0.2),
			cf = cf * CFrame.new(0, 0.075, 0),
			color = Color3.fromRGB(168, 166, 160),
			role = "ConcretePad",
			material = Enum.Material.Concrete,
		})
		KitCommon.add(e, {
			name = "TankPipe",
			size = Vector3.new(0.6, 0.08, 0.08),
			cf = cf * CFrame.new(0, 0.3, -Dm / 2 - 0.05) * KitCommon.UPRIGHT,
			color = Color3.fromRGB(186, 188, 192),
			role = "Pipe",
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
		})
	end
	return KitCommon.result(model, e)
end

function RooftopEquipment.acUnit(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local wantLod = KitCommon.normLod(lod or (budget and budget.lod))
	local large = spec.size == "large"
	local tplRes = placePropTemplate(
		"FacadeAcOutdoorUnit",
		parent,
		cf,
		if large then 1.25 else 0.72,
		"ACUnitBody",
		wantLod,
		budget
	)
	if tplRes then
		return tplRes
	end
	local model, e, _rng, wx = start(parent, "ACOutdoorUnit", style, seed, lod, budget)
	local W = if large then 0.95 else 0.82
	local H = if large then 1.25 else 0.6
	local D = if large then 0.37 else 0.3
	local lift = if spec.stand == false then 0 else 0.25
	KitCommon.add(e, {
		name = "ACBody",
		size = Vector3.new(W, H, D),
		cf = cf * CFrame.new(0, lift + H / 2, 0),
		color = KitCommon.weather(Color3.fromRGB(234, 232, 226), wx * 0.4),
		role = "ACUnitBody",
		material = Enum.Material.SmoothPlastic,
		weathering = wx,
	})
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	local fans = if large then 2 else 1
	for i = 1, fans do
		local y = if large then lift + H * (if i == 1 then 0.72 else 0.28) else lift + H / 2
		KitCommon.add(e, {
			name = string.format("ACFanGrille_%d", i),
			size = Vector3.new(0.02, 0.44, 0.44),
			cf = cf * CFrame.new(-W * 0.12, y, -D / 2 - 0.01) * CFrame.Angles(0, math.rad(90), 0),
			color = Color3.fromRGB(48, 50, 54),
			role = "ACFanGrille",
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			castShadow = false,
		})
	end
	if e.lod == "mid" then
		return KitCommon.result(model, e)
	end
	if lift > 0 then
		for i, sx in { -1, 1 } do
			KitCommon.add(e, {
				name = string.format("ACStand_%d", i),
				size = Vector3.new(0.05, lift, D + 0.14),
				cf = cf * CFrame.new(sx * (W / 2 - 0.1), lift / 2, 0),
				color = KitCommon.weather(STEEL, wx * 0.5),
				role = "SteelFrame",
				material = Enum.Material.Metal,
			})
		end
	end
	KitCommon.add(e, {
		name = "ACPipeCover",
		size = Vector3.new(0.11, 0.09, 0.85),
		cf = cf * CFrame.new(W / 2 + 0.08, 0.045, 0.28),
		color = KitCommon.weather(Color3.fromRGB(220, 218, 212), wx * 0.4),
		role = "PipeCover",
	})
	return KitCommon.result(model, e)
end

function RooftopEquipment.antenna(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, rng, wx = start(parent, "Antenna", style, seed, lod, budget)
	local kind = spec.kind or (if rng:NextNumber() < 0.6 then "yagi" else "dish")
	local metal = KitCommon.weather(Color3.fromRGB(178, 180, 184), wx * 0.4)
	if kind == "dish" then
		local h: number = spec.height or 1.0
		KitCommon.add(e, {
			name = "DishPole",
			size = Vector3.new(h, 0.05, 0.05),
			cf = cf * CFrame.new(0, h / 2, 0) * KitCommon.UPRIGHT,
			color = metal,
			role = "AntennaMast",
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
		})
		if e.lod == "far" then
			return KitCommon.result(model, e)
		end
		KitCommon.add(e, {
			name = "Dish",
			size = Vector3.new(0.05, 0.62, 0.62),
			cf = cf
				* CFrame.new(0, h, -0.12)
				* CFrame.Angles(math.rad(25), 0, 0)
				* CFrame.Angles(0, math.rad(90), 0),
			color = Color3.fromRGB(232, 232, 228),
			role = "SatelliteDish",
			shape = Enum.PartType.Cylinder,
		})
		if e.lod == "near" then
			KitCommon.add(e, {
				name = "DishArm",
				size = Vector3.new(0.025, 0.025, 0.45),
				cf = cf * CFrame.new(0, h - 0.1, -0.4) * CFrame.Angles(math.rad(-15), 0, 0),
				color = metal,
				role = "AntennaElement",
				material = Enum.Material.Metal,
			})
			KitCommon.add(e, {
				name = "DishLNB",
				size = Vector3.new(0.06, 0.06, 0.1),
				cf = cf * CFrame.new(0, h - 0.16, -0.62),
				color = Color3.fromRGB(60, 62, 66),
				role = "AntennaElement",
			})
		end
		return KitCommon.result(model, e)
	end
	local h: number = spec.height or 2.8
	KitCommon.add(e, {
		name = "AntennaMast",
		size = Vector3.new(h, 0.05, 0.05),
		cf = cf * CFrame.new(0, h / 2, 0) * KitCommon.UPRIGHT,
		color = metal,
		role = "AntennaMast",
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
	})
	if kind == "mast" or e.lod == "far" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "AntennaBoom",
		size = Vector3.new(0.025, 0.025, 1.4),
		cf = cf * CFrame.new(0, h - 0.15, -0.5),
		color = metal,
		role = "AntennaElement",
		material = Enum.Material.Metal,
	})
	if e.lod == "near" then
		for i = 1, 6 do
			local len = 0.9 - i * 0.07
			KitCommon.add(e, {
				name = string.format("AntennaElement_%d", i),
				size = Vector3.new(len, 0.015, 0.015),
				cf = cf * CFrame.new(0, h - 0.15, 0.15 - i * 0.22),
				color = metal,
				role = "AntennaElement",
				material = Enum.Material.Metal,
				castShadow = false,
			})
		end
	end
	return KitCommon.result(model, e)
end

function RooftopEquipment.stairPenthouse(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, rng, wx = start(parent, "StairPenthouse", style, seed, lod, budget)
	local W: number = spec.width or 2.6
	local D: number = spec.depth or 3.8
	local H: number = spec.height or 2.55
	-- 건물 본체 색을 맑게 따라간다(위장무늬 콘크리트 상자 방지)
	local wall = KitCommon.get(style, "wallColor", Color3.fromRGB(224, 218, 208))
	local coping = KitCommon.get(style, "copingColor", Color3.fromRGB(168, 166, 162))
	KitCommon.add(e, {
		name = "PenthouseBody",
		size = Vector3.new(W, H, D),
		cf = cf * CFrame.new(0, H / 2, 0),
		color = wall,
		role = "PenthouseWall",
		material = Enum.Material.Plaster,
		canCollide = true,
		weathering = wx,
	})
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "PenthouseRoofCap",
		size = Vector3.new(W + 0.2, 0.14, D + 0.2),
		cf = cf * CFrame.new(0, H + 0.07, 0),
		color = coping,
		role = "Coping",
		material = Enum.Material.Concrete,
	})
	KitCommon.add(e, {
		name = "PenthouseDoor",
		size = Vector3.new(0.9, 2.05, 0.06),
		cf = cf * CFrame.new(0, 1.025, -D / 2 - 0.03),
		color = Color3.fromRGB(116, 124, 130),
		role = "Door",
		material = Enum.Material.Metal,
	})
	if e.lod == "mid" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "PenthouseDoorCanopy",
		size = Vector3.new(1.35, 0.07, 0.55),
		cf = cf * CFrame.new(0, 2.25, -D / 2 - 0.28),
		color = coping,
		role = "Canopy",
		material = Enum.Material.Concrete,
	})
	KitCommon.add(e, {
		name = "PenthouseDoorStep",
		size = Vector3.new(1.15, 0.14, 0.36),
		cf = cf * CFrame.new(0, 0.07, -D / 2 - 0.18),
		color = Color3.fromRGB(178, 176, 170),
		role = "Step",
		material = Enum.Material.Concrete,
	})
	KitCommon.add(e, {
		name = "PenthouseVent",
		size = Vector3.new(0.04, 0.36, 0.55),
		cf = cf * CFrame.new(W / 2 + 0.02, H - 0.55, 0),
		color = Color3.fromRGB(128, 132, 136),
		role = "VentLouver",
		material = Enum.Material.Metal,
	})
	if spec.window ~= false then
		local wr = WindowKit.build(
			model,
			cf * CFrame.new(-W / 2, H * 0.58, D / 4) * CFrame.Angles(0, math.rad(90), 0),
			{ width = 0.8, height = 0.9, type = "villa", grille = false },
			{ wallColor = wall, weathering = wx },
			rng:NextInteger(1, 2 ^ 30),
			"mid",
			budget
		)
		for _, p in wr.instances do
			table.insert(e.parts, p)
		end
	end
	return KitCommon.result(model, e)
end

function RooftopEquipment.railing(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, _rng, wx = start(parent, "RoofRailing", style, seed, lod, budget)
	local L: number = spec.length
	local H: number = spec.height or 1.1
	local color = if spec.kind == "safety"
		then Color3.fromRGB(222, 186, 40)
		else KitCommon.weather(
			KitCommon.get(style, "railColor", Color3.fromRGB(150, 154, 158)),
			wx * 0.4
		)
	KitCommon.add(e, {
		name = "RailTop",
		size = Vector3.new(L, 0.05, 0.05),
		cf = cf * CFrame.new(0, H, 0),
		color = color,
		role = "RailingTopRail",
		material = Enum.Material.Metal,
		castShadow = false,
	})
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "RailMid",
		size = Vector3.new(L, 0.04, 0.04),
		cf = cf * CFrame.new(0, H * 0.5, 0),
		color = color,
		role = "RailingRail",
		material = Enum.Material.Metal,
		castShadow = false,
	})
	local n = math.max(1, math.ceil(L / (spec.postSpacing or 1.5)))
	if e.lod == "mid" then
		n = 1
	end
	n = math.min(n, 12)
	for i = 0, n do
		KitCommon.add(e, {
			name = string.format("RailPost_%d", i),
			size = Vector3.new(0.05, H, 0.05),
			cf = cf * CFrame.new(-L / 2 + L * i / n, H / 2, 0),
			color = color,
			role = "RailingPost",
			material = Enum.Material.Metal,
			castShadow = false,
		})
	end
	return KitCommon.result(model, e)
end

function RooftopEquipment.solarPanel(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e = start(parent, "SolarPanel", style, seed, lod, budget)
	local W: number = spec.width or 2.0
	local D: number = spec.depth or 1.0
	local tilt = math.rad(spec.tilt or 25)
	local hBack = D * math.sin(tilt)
	KitCommon.add(e, {
		name = "SolarPanel",
		size = Vector3.new(W, 0.04, D),
		cf = cf * CFrame.new(0, 0.3 + hBack / 2, 0) * CFrame.Angles(-tilt, 0, 0),
		color = Color3.fromRGB(28, 40, 66),
		role = "SolarPanel",
		material = Enum.Material.Glass,
		reflectance = 0.3,
	})
	if e.lod == "near" then
		for i, sz in { -1, 1 } do
			local hh = 0.3 + (if sz > 0 then 0 else hBack)
			KitCommon.add(e, {
				name = string.format("SolarLeg_%d", i),
				size = Vector3.new(W * 0.9, hh, 0.05),
				cf = cf * CFrame.new(0, hh / 2, sz * D * math.cos(tilt) / 2 * 0.9),
				color = Color3.fromRGB(174, 178, 182),
				role = "SteelFrame",
				material = Enum.Material.Metal,
			})
		end
	end
	return KitCommon.result(model, e)
end

function RooftopEquipment.scatter(
	parent: Instance,
	roofCf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local folder = KitCommon.newModel(parent, "RooftopEquipment", "RooftopEquipment", l)
	local out = KitCommon.result(folder, nil)
	out.lod = l
	local W: number = spec.width
	local D: number = spec.depth
	local T: number = spec.parapetThickness or 0.2
	local iw, id = W - 2 * T - 0.6, D - 2 * T - 0.6
	local function sub(): number
		return rng:NextInteger(1, 2 ^ 30)
	end
	local function run(r: KitCommon.KitResult)
		KitCommon.merge(out, r)
	end
	if spec.penthouse ~= false and iw > 3.5 and id > 4.5 then
		local pw, pd = 2.6, 3.8
		run(
			RooftopEquipment.stairPenthouse(
				folder,
				roofCf * CFrame.new(-iw / 2 + pw / 2, 0, id / 2 - pd / 2),
				{},
				style,
				sub(),
				l,
				budget
			)
		)
	end
	if spec.tank ~= false and iw > 2.5 then
		run(
			RooftopEquipment.waterTank(
				folder,
				roofCf * CFrame.new(iw / 2 - 1.1, 0, id / 2 - 1.1),
				{},
				style,
				sub(),
				l,
				budget
			)
		)
	end
	local acCount: number = spec.acCount
		or rng:NextInteger(1, math.clamp(math.floor(iw / 1.5), 1, 3))
	for i = 1, acCount do
		local x = -iw / 2 + 0.6 + (i - 1) * 1.2
		if x > iw / 2 - 0.5 then
			break
		end
		run(
			RooftopEquipment.acUnit(
				folder,
				roofCf * CFrame.new(x, 0, -id / 2 + 0.3) * CFrame.Angles(0, math.pi, 0),
				{ size = if rng:NextNumber() < 0.2 then "large" else "small" },
				style,
				sub(),
				l,
				budget
			)
		)
	end
	if spec.antenna ~= false and (spec.antenna == true or rng:NextNumber() < 0.55) then
		run(
			RooftopEquipment.antenna(
				folder,
				roofCf * CFrame.new(iw / 2 - 0.4, 0, -id / 2 + 0.4),
				{},
				style,
				sub(),
				l,
				budget
			)
		)
	end
	if spec.solar == true and iw > 3 and id > 3 then
		run(
			RooftopEquipment.solarPanel(
				folder,
				roofCf * CFrame.Angles(0, math.pi, 0),
				{},
				style,
				sub(),
				l,
				budget
			)
		)
	end
	if spec.railing == true then
		run(
			RooftopEquipment.railing(
				folder,
				roofCf * CFrame.new(0, 0, -id / 2 - 0.2),
				{ length = iw },
				style,
				sub(),
				l,
				budget
			)
		)
	end
	return out
end

return RooftopEquipment
