--!strict
-- 자동차 정비소: 외관(Landmarks)이 판으로 그려 둔 정비 베이를 실제로 뚫고 안에 방을 만든다.
--
-- - 베이 자리는 외관의 ServiceBay / TireBay 파트가 알려 준다. 외관 파일은 고치지 않는다.
-- - 베이와 겹치는 네모난 파트는 겹친 만큼만 깎아 낸다(남는 조각은 같은 모양으로 다시 만든다).
-- - 안쪽 시설은 ShopFit 의 garage 배치가 놓는다.

local Config = require(script.Parent.Parent.Parent.Config)

local Garages = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB

local SHOPS = { "강남2길 16", "강남14길 16", "충효로 4424" }
local BAY = { ServiceBay = true, TireBay = true }
local FRONT = { LiftPost = true } -- 베이 앞에 그려 둔 장식. 실제 리프트가 대신한다
local H, WALL, MAX_W, MAX_D = 3.3, 0.25, 10.5, 9

type Box = { lo: Vector3, hi: Vector3 }

-- frame 좌표에서 본 파트의 범위. 축이 어긋난 파트는 nil.
local function boxOf(frame: CFrame, p: BasePart): Box?
	local r = frame:ToObjectSpace(p.CFrame)
	local half = V(0, 0, 0)
	for i, axis in { r.XVector, r.YVector, r.ZVector } do
		local a = V(math.abs(axis.X), math.abs(axis.Y), math.abs(axis.Z))
		if math.max(a.X, a.Y, a.Z) < 0.9995 then
			return nil
		end
		local size = if i == 1 then p.Size.X elseif i == 2 then p.Size.Y else p.Size.Z
		half += V(math.round(a.X), math.round(a.Y), math.round(a.Z)) * (size / 2)
	end
	return { lo = r.Position - half, hi = r.Position + half }
end

-- a 에서 cut 을 뺀 나머지 상자들
local function minus(a: Box, cut: Box): { Box }
	local out: { Box } = {}
	local lo, hi = a.lo, a.hi
	local function add(l: Vector3, h: Vector3)
		local s = h - l
		if math.min(s.X, s.Y, s.Z) > 0.03 then
			table.insert(out, { lo = l, hi = h })
		end
	end
	add(lo, V(math.min(hi.X, cut.lo.X), hi.Y, hi.Z))
	add(V(math.max(lo.X, cut.hi.X), lo.Y, lo.Z), hi)
	local x0, x1 = math.max(lo.X, cut.lo.X), math.min(hi.X, cut.hi.X)
	add(V(x0, lo.Y, lo.Z), V(x1, math.min(hi.Y, cut.lo.Y), hi.Z))
	add(V(x0, math.max(lo.Y, cut.hi.Y), lo.Z), V(x1, hi.Y, hi.Z))
	local y0, y1 = math.max(lo.Y, cut.lo.Y), math.min(hi.Y, cut.hi.Y)
	add(V(x0, y0, lo.Z), V(x1, y1, math.min(hi.Z, cut.lo.Z)))
	add(V(x0, y0, math.max(lo.Z, cut.hi.Z)), V(x1, y1, hi.Z))
	return out
end

local function carve(model: Model, frame: CFrame, cut: Box)
	for _, p in model:GetDescendants() do
		if p:IsA("Part") and p.Shape == Enum.PartType.Block then
			local b = boxOf(frame, p)
			if
				b
				and b.lo.X < cut.hi.X - 0.02
				and b.hi.X > cut.lo.X + 0.02
				and b.lo.Y < cut.hi.Y - 0.02
				and b.hi.Y > cut.lo.Y + 0.02
				and b.lo.Z < cut.hi.Z - 0.02
				and b.hi.Z > cut.lo.Z + 0.02
			then
				for _, rest in minus(b, cut) do
					local piece = p:Clone()
					local turn = frame:ToObjectSpace(p.CFrame).Rotation
					local size = turn:Inverse() * (rest.hi - rest.lo)
					piece.Size = V(math.abs(size.X), math.abs(size.Y), math.abs(size.Z))
					piece.CFrame = frame * CFrame.new((rest.lo + rest.hi) / 2) * turn
					piece.Parent = p.Parent
				end
				p:Destroy()
			end
		end
	end
end

local function open(model: Model): boolean
	local bay: BasePart? = nil
	local body: Part? = nil
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and BAY[p.Name] then
			bay = p
		end
	end
	if not bay then
		return false
	end
	-- frame: 베이 가운데 바닥, -Z 가 바깥
	local out = bay.CFrame.LookVector
	local centre = model:GetBoundingBox().Position
	if (bay.Position - centre):Dot(out) < 0 then
		out = -out
	end
	local at = V(bay.Position.X, bay.Position.Y - bay.Size.Y / 2, bay.Position.Z)
	local frame = CFrame.lookAt(at, at + out)
	for _, p in model:GetDescendants() do
		if p:IsA("Part") and p.Transparency < 1 then
			local b = boxOf(frame, p)
			if
				b
				and b.lo.X < 0
				and b.hi.X > 0
				and b.lo.Y < 1 * SPM
				and b.hi.Y > 2 * SPM
				and b.lo.Z < 1.5 * SPM
				and b.hi.Z > 4 * SPM
				and (not body or p.Size.Magnitude > body.Size.Magnitude)
			then
				body = p
			end
		end
	end
	local shell = body and boxOf(frame, body)
	if not body or not shell then
		return false
	end
	local groundY = math.max(shell.lo.Y, -0.3 * SPM)
	local floorTop = 0.04 * SPM
	local bw, bh = bay.Size.X / 2, math.min(bay.Size.Y, 3.05 * SPM)
	local wall = WALL * SPM
	local z0 = math.max(shell.lo.Z, 0) + wall
	local z1 = math.min(shell.hi.Z - wall, z0 + MAX_D * SPM)
	-- 방 폭은 베이보다 넓게, 건물 벽 안쪽까지
	local x0 = math.max(shell.lo.X + wall, -bw - 0.4 * SPM)
	local x1 = math.min(shell.hi.X - wall, bw + 0.4 * SPM)
	x0 = math.max(shell.lo.X + wall, math.min(x0, x1 - 8 * SPM))
	x1 = math.min(shell.hi.X - wall, math.max(x1, x0 + 8 * SPM), x0 + MAX_W * SPM)
	local top = math.min(H * SPM, shell.hi.Y - 0.12 * SPM)

	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and (BAY[p.Name] or FRONT[p.Name]) then
			p.Parent = nil
			p:Destroy()
		end
	end
	carve(model, frame, { lo = V(-bw, groundY, -0.6 * SPM), hi = V(bw, bh, z0 + 0.02) })
	carve(model, frame, { lo = V(x0, groundY, z0), hi = V(x1, top, z1) })

	local folder = Instance.new("Folder")
	folder.Name = "Garage"
	folder.Parent = model
	local function box(name: string, lo: Vector3, hi: Vector3, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = hi - lo
		p.CFrame = frame * CFrame.new((lo + hi) / 2)
		p.Parent = folder
		return p
	end
	local t = 0.06 * SPM
	local lining, steel = rgb(226, 228, 224), rgb(150, 154, 158)
	local floor = box("ShopFloor", V(x0, groundY, z0), V(x1, floorTop, z1), rgb(104, 122, 112))
	floor.Reflectance = 0.04
	box(
		"BaySill",
		V(-bw, groundY, z0 - wall - 0.02),
		V(bw, floorTop - 0.02, z0),
		rgb(120, 122, 120)
	)
	box("ShopCeiling", V(x0, top - t, z0), V(x1, top, z1), rgb(206, 208, 206))
	box("ShopWall", V(x0, floorTop, z0), V(x0 + t, top - t, z1), lining)
	box("ShopWall", V(x1 - t, floorTop, z0), V(x1, top - t, z1), lining)
	box("ShopLiningBack", V(x0, floorTop, z1 - t), V(x1, top - t, z1), lining)
	-- 앞벽 안쪽 마감과 말려 올라간 셔터
	if -bw - x0 > 0.1 then
		box("ShopWall", V(x0, floorTop, z0), V(-bw, top - t, z0 + t), lining)
	end
	if x1 - bw > 0.1 then
		box("ShopWall", V(bw, floorTop, z0), V(x1, top - t, z0 + t), lining)
	end
	box("ShutterRoll", V(-bw, bh - 0.32 * SPM, z0 - 0.1), V(bw, bh, z0 + 0.3 * SPM), steel)
	for _, x in { -bw, bw - 0.07 * SPM } do
		box("ShutterRail", V(x, floorTop, z0 - wall), V(x + 0.07 * SPM, bh, z0), steel)
	end
	for _, dx in { -1.32, 1.32 } do -- 차가 들어오는 선
		local line = box(
			"BayLine",
			V(dx * SPM - 0.05 * SPM, floorTop, z0 + 0.1),
			V(dx * SPM + 0.05 * SPM, floorTop + 0.02, math.min(z1, z0 + 6.4 * SPM)),
			rgb(238, 196, 48)
		)
		line.CanCollide = false
	end
	model:SetAttribute("interior", "garage")
	model:SetAttribute("shopEnriched", true)
	model:SetAttribute("openingWorldCF", frame * CFrame.new(0, 0, z0 - wall))
	return true
end

-- 반환: 연 정비소 수, 열지 못한 이름
function Garages.build(district: Instance): (number, { string })
	local done, failed = 0, {} :: { string }
	for _, name in SHOPS do
		local model = district:FindFirstChild(name)
		if model and model:IsA("Model") and not model:FindFirstChild("Garage") then
			local ok, result = pcall(open, model)
			if ok and result then
				done += 1
			else
				table.insert(failed, name .. ": " .. tostring(result))
			end
		end
	end
	return done, failed
end

return Garages
