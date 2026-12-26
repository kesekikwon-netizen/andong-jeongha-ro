--!strict
-- 가로수/정원수 + 학교 조경 + 담장·식수대 잡초(2026-03 초봄).
-- 수종(은행나무·단풍나무·벚나무·느티나무·소나무·감나무) × 3수령(young/mid/mature) 빌드는
-- Nature/TreeBuilder 에 위임한다(Blender v2 템플릿 우선, 미업로드 시 다단 분지·광투과 다층 잎무리 폴백).
-- 기존 구형 네온그린 v1 메시(Tree_Deciduous 등)는 사용하지 않는다.

local Util = require(script.Parent.Util)
local RoadIndex = require(script.Parent.RoadIndex)
local Clearance = require(script.Parent.Clearance)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local SeasonSpec = require(script.Parent.Parent.Parent.Nature.SeasonSpec)
local TreeBuilder = require(script.Parent.Parent.Parent.Nature.TreeBuilder)
local SchoolLandscaping = require(script.Parent.Parent.Parent.Nature.SchoolLandscaping)
local WallWeeds = require(script.Parent.Parent.Parent.Nature.WallWeeds)
local EdgeLand = require(script.Parent.Parent.Kits.EdgeLand)

local Trees = {}

export type Species = SeasonSpec.Species

-- base: 지면 점(y 포함). detail 1~3. scale ≈1.
function Trees.tree(
	ctx: Util.Ctx,
	parent: Instance,
	species: string,
	base: Vector3,
	scale: number,
	detail: number,
	rng: Random,
	opts: TreeBuilder.BuildOpts?
)
	local buildOpts: TreeBuilder.BuildOpts = if opts then table.clone(opts) else {}
	buildOpts.scale = buildOpts.scale or scale
	buildOpts.detail = buildOpts.detail or detail
	TreeBuilder.build(ctx, parent, species, base, rng, buildOpts)
end

-- 가로수 식수대(화강석 테두리 + 흙 + 주철 수목보호판 + 근거리 틈새 잡초)
local function pit(
	ctx: Util.Ctx,
	parent: Instance,
	p: Vector3,
	dir: Vector3,
	detail: number,
	_stakes: boolean,
	rng: Random
)
	if detail >= 3 then
		Util.flatStrip(
			ctx,
			parent,
			"TreePitCurb",
			p,
			dir,
			1.34,
			1.34,
			Util.WALK_TOP + 0.008,
			0.025,
			Color3.fromRGB(152, 148, 142),
			Enum.Material.Granite
		)
		Util.flatStrip(
			ctx,
			parent,
			"TreePitSoil",
			p,
			dir,
			1.14,
			1.14,
			Util.WALK_TOP + 0.009,
			0.018,
			Color3.fromRGB(76, 63, 49),
			Enum.Material.Ground
		)
		Util.flatStrip(
			ctx,
			parent,
			"TreeGrate",
			p,
			dir,
			1.12,
			1.12,
			Util.WALK_TOP + 0.015,
			0.014,
			Color3.fromRGB(54, 54, 52),
			Enum.Material.DiamondPlate
		)
		WallWeeds.atTreePit(ctx, parent, p, Util.WALK_TOP + 0.016, rng)
	elseif detail == 2 then
		Util.flatStrip(
			ctx,
			parent,
			"TreePitSoil",
			p,
			dir,
			1.15,
			1.15,
			Util.WALK_TOP + 0.006,
			0.014,
			Color3.fromRGB(78, 65, 51),
			Enum.Material.Ground
		)
	end
end

local KFS_MATCHES = {
	{
		id = "3798",
		parent = "Road_116_충효로",
		oldX = 464.46482411703045,
		oldZ = -57.8354846565335,
		x = 467.9221965152403,
		z = -55.04273367020005,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "14531",
		parent = "Road_036_강남1길",
		oldX = 280.4698389735555,
		oldZ = 83.2646150915301,
		x = 283.15210225547816,
		z = 82.70069297808959,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 10,
	},
	{
		id = "16324",
		parent = "Road_120_강남로",
		oldX = -332.60831028054474,
		oldZ = -352.4133075877107,
		x = -331.70636047462096,
		z = -355.1563880906835,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "12463",
		parent = "Road_034_강남1길",
		oldX = 392.42922341816234,
		oldZ = -63.510362208874234,
		x = 394.7741357572438,
		z = -63.91735248602046,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "1184",
		parent = "Road_120_강남로",
		oldX = -246.56676989744042,
		oldZ = -346.5114195522939,
		x = -243.9933799993457,
		z = -343.30069761866497,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "14212",
		parent = "Road_120_강남로",
		oldX = -236.29360665744701,
		oldZ = -348.4975487225773,
		x = -236.5656080580654,
		z = -344.6065791994546,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "6013",
		parent = "Road_034_강남1길",
		oldX = 380.6459211439316,
		oldZ = -62.90227079629137,
		x = 378.9677629416379,
		z = -62.10085433539504,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "1538",
		parent = "Road_004_강남1길",
		oldX = 386.0001436652118,
		oldZ = 1.8108003903337866,
		x = 384.5615972806676,
		z = -0.34622191278927517,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 4,
	},
	{
		id = "1197",
		parent = "Road_120_강남로",
		oldX = -207.8865898505313,
		oldZ = -353.98958484636626,
		x = -205.24810073138644,
		z = -350.4921650600673,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "8125",
		parent = "Road_004_강남1길",
		oldX = 400.7598027581096,
		oldZ = -9.657434742388094,
		x = 399.1553612891344,
		z = -7.179864227375958,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 4,
	},
	{
		id = "8130",
		parent = "Road_004_강남1길",
		oldX = 395.2671172150627,
		oldZ = -25.77131243270649,
		x = 392.9817085365121,
		z = -25.68098114774486,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 4,
	},
	{
		id = "8139",
		parent = "Road_004_강남1길",
		oldX = 397.37954134101824,
		oldZ = -0.4555300247791386,
		x = 396.48982949823613,
		z = 0.5275004800901684,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 4,
	},
	{
		id = "1558",
		parent = "Road_116_충효로",
		oldX = 510.4526969028252,
		oldZ = 126.20072151983466,
		x = 508.8769495069059,
		z = 124.63685619135788,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "10346",
		parent = "Road_116_충효로",
		oldX = 463.1333437386249,
		oldZ = -136.23154883676568,
		x = 465.8933583234213,
		z = -139.11039666544596,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "3397",
		parent = "Road_003_강남1길",
		oldX = -15.45482502409824,
		oldZ = 116.98096758602193,
		x = -15.845183108433034,
		z = 116.4210926708273,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 10,
	},
	{
		id = "16706",
		parent = "Road_116_충효로",
		oldX = 461.93878828374375,
		oldZ = -146.02429563577132,
		x = 464.97199985498634,
		z = -147.26617967015883,
		y = 0,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
	{
		id = "9939",
		parent = "Road_003_강남1길",
		oldX = -27.165816386589686,
		oldZ = 108.35121104796963,
		x = -24.972973364195415,
		z = 106.19637506884487,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 10,
	},
	{
		id = "3779",
		parent = "Road_004_강남1길",
		oldX = 389.19901202959625,
		oldZ = -6.897138535872935,
		x = 387.77420582670106,
		z = -8.881976880357314,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 4,
	},
	{
		id = "5970",
		parent = "Road_116_충효로",
		oldX = 461.89278205631894,
		oldZ = -38.32196551127096,
		x = 465.8193092552263,
		z = -38.80997800178932,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "12483",
		parent = "Road_051_강남1길",
		oldX = 343.27693566861035,
		oldZ = -71.31268170750835,
		x = 342.3136405641914,
		z = -72.02137799543735,
		y = 0.33,
		support = "SidewalkPaving",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
	{
		id = "14204",
		parent = "Road_120_강남로",
		oldX = -312.5673687030121,
		oldZ = -352.0287488471783,
		x = -314.6247217575873,
		z = -354.72647436179966,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "16348",
		parent = "Road_120_강남로",
		oldX = -198.16430504100282,
		oldZ = -355.86920925836154,
		x = -197.21217163265695,
		z = -352.1981578509649,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "1517",
		parent = "Road_036_강남1길",
		oldX = 290.8637771055293,
		oldZ = 82.08037343986251,
		x = 291.08007519127653,
		z = 81.7723778964536,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 10,
	},
	{
		id = "1568",
		parent = "Road_051_강남1길",
		oldX = 343.766187629501,
		oldZ = -81.9460120134086,
		x = 342.69688162480116,
		z = -81.52546664691044,
		y = 0.33,
		support = "SidewalkPaving",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
	{
		id = "10280",
		parent = "Road_005_강남1길",
		oldX = 332.77521102981325,
		oldZ = 0.5304003947458216,
		x = 336.1678904724969,
		z = 2.8645139003999986,
		y = 0,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
	{
		id = "9968",
		parent = "Road_120_강남로",
		oldX = -348.10437663188804,
		oldZ = -342.80887528350223,
		x = -349.179898653248,
		z = -338.85024932453575,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "12123",
		parent = "Road_120_강남로",
		oldX = -378.1031371297845,
		oldZ = -343.3845341856485,
		x = -376.9325413423263,
		z = -340.43522839025104,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "14195",
		parent = "Road_120_강남로",
		oldX = -322.19654729894086,
		oldZ = -352.21352571601824,
		x = -324.4438514150614,
		z = -354.878082347518,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "5579",
		parent = "Road_003_강남1길",
		oldX = -37.875959745959214,
		oldZ = 109.57147837846765,
		x = -40.90910005361623,
		z = 107.86451070727097,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 13,
	},
	{
		id = "1208",
		parent = "Road_120_강남로",
		oldX = -292.56559736071637,
		oldZ = -352.54329397916433,
		x = -291.2632347337019,
		z = -355.3203394731627,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "3762",
		parent = "Road_005_강남1길",
		oldX = 339.9106196755824,
		oldZ = -18.497372405248772,
		x = 344.3389636234141,
		z = -18.554726431194837,
		y = 0,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
	{
		id = "3806",
		parent = "Road_004_강남1길",
		oldX = 392.54249580871647,
		oldZ = -15.998952912277595,
		x = 390.18234010345486,
		z = -15.781740267864564,
		y = 0,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		parts = 4,
	},
	{
		id = "12424",
		parent = "Road_116_충효로",
		oldX = 501.35877649521194,
		oldZ = 122.55832543730662,
		x = 501.83803534040237,
		z = 121.9565461119312,
		y = 0.33,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "10364",
		parent = "Road_116_충효로",
		oldX = 460.8187109637502,
		oldZ = -155.20612690292145,
		x = 464.68948996557793,
		z = -155.60298595257905,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "6007",
		parent = "Road_116_충효로",
		oldX = 451.979773064747,
		oldZ = -227.66501223806665,
		x = 455.4583349202134,
		z = -229.01236831022317,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "5982",
		parent = "Road_005_강남1길",
		oldX = 343.19821921856624,
		oldZ = -27.26426535533378,
		x = 347.0151727004233,
		z = -26.042995209757436,
		y = 0,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
	{
		id = "1204",
		parent = "Road_120_강남로",
		oldX = -342.0678195503689,
		oldZ = -352.5948715402223,
		x = -338.97857484224636,
		z = -355.3450224832491,
		y = 0,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		parts = 9,
	},
	{
		id = "10275",
		parent = "Road_005_강남1길",
		oldX = 312.35302616795934,
		oldZ = 56.229697274101625,
		x = 316.64585264902183,
		z = 55.175132599651704,
		y = 0,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		parts = 9,
	},
}
-- Official KFS individual street-tree locations (2025-08-26, EPSG:5186 -> project GeoOrigin).
-- Only rows which passed live root, identity, duplicate and crown/building checks.
-- Current crown style is approximate; registry species and coordinates are exact.
local function applyVerifiedKFS(root: Instance, strict: boolean): { any }
	local sc = 3.5714
	local d = root.Parent
	local function dist(p: Vector3, x: number, z: number): number
		return (Vector2.new(p.X / sc, p.Z / sc) - Vector2.new(x, z)).Magnitude
	end
	local function treepart(p: BasePart): boolean
		local n = p:GetAttribute("Role") or p.Name
		return n == "TreeTrunk"
			or n == "TreeBranch"
			or n == "TreeGrate"
			or n == "TreePitSoil"
			or n == "TreeStake"
			or n == "TreeFruit"
			or n:match("^Canopy") ~= nil
	end
	local all = {}
	if d then
		for _, q in d:GetDescendants() do
			if q:IsA("BasePart") and (q.Name == "TreeTrunk" or q.Name == "Trunk") then
				table.insert(all, q)
			end
		end
	end
	local stages = {}
	local reports = {}
	local used = {}
	for _, r in KFS_MATCHES do
		if not DistrictBounds.contains(r.x, r.z, 2) then
			continue
		end
		local parent = root:FindFirstChild(r.parent)
		local trunk: BasePart? = nil
		local trunks = {}
		if parent and not parent:FindFirstChild("KFS_" .. r.id) then
			for _, q in parent:GetChildren() do
				if q:IsA("BasePart") and q.Name == "TreeTrunk" then
					table.insert(trunks, q)
					if dist(q.Position, r.oldX, r.oldZ) < 0.05 then
						trunk = q
					end
				end
			end
		end
		local valid = trunk ~= nil and parent ~= nil
		local group = {}
		local delta = Vector3.zero
		if trunk and parent and math.abs(trunk.CFrame.RightVector.Y) > 0.999 then
			for _, q in parent:GetChildren() do
				if q:IsA("BasePart") and treepart(q) then
					local first, second = 999, 999
					local closest
					for _, t in trunks do
						local a = dist(q.Position, t.Position.X / sc, t.Position.Z / sc)
						if a < first then
							second = first
							first = a
							closest = t
						elseif a < second then
							second = a
						end
					end
					if closest == trunk and first < 4.5 and second - first >= 0.8 then
						table.insert(group, q)
						if used[q] then
							valid = false
						end
					end
				end
			end
			valid = valid and #group == r.parts
			local point = Vector3.new(r.x * sc, r.y * sc, r.z * sc)
			delta = Vector3.new(
				point.X - trunk.Position.X,
				point.Y - (trunk.Position.Y - trunk.Size.X / 2),
				point.Z - trunk.Position.Z
			)
			if strict or root:IsDescendantOf(workspace) then
				local ray = RaycastParams.new()
				ray.FilterType = Enum.RaycastFilterType.Exclude
				ray.FilterDescendantsInstances = group
				local hit = workspace:Raycast(
					point + Vector3.new(0, 0.65 * sc, 0),
					Vector3.new(0, -1.5 * sc, 0),
					ray
				)
				valid = valid
					and hit ~= nil
					and hit.Instance.Name == r.support
					and math.abs(hit.Position.Y / sc - r.y) < 0.02
				for _, q in all do
					if q ~= trunk and dist(q.Position, r.x, r.z) < 2.5 then
						valid = false
					end
				end
				local op = OverlapParams.new()
				op.FilterType = Enum.RaycastFilterType.Exclude
				op.FilterDescendantsInstances = group
				for _, q in
					workspace:GetPartBoundsInBox(
						CFrame.new(point + Vector3.new(0, 1.25 * sc, 0)),
						Vector3.new(0.5 * sc, 2.5 * sc, 0.5 * sc),
						op
					)
				do
					if
						q.CanCollide
						and d
						and q:IsDescendantOf(d)
						and (not hit or q ~= hit.Instance)
					then
						local top = (
							q.Position.Y
							+ math.abs(q.CFrame.RightVector.Y) * q.Size.X / 2
							+ math.abs(q.CFrame.UpVector.Y) * q.Size.Y / 2
							+ math.abs(q.CFrame.LookVector.Y) * q.Size.Z / 2
						) / sc
						if
							not (
								(
									q.Name == "Ground"
									or q.Name == "SidewalkPaving"
									or q.Name == "Curb"
								) and top <= r.y + 0.04
							)
						then
							valid = false
						end
					end
				end
				for _, p in group do
					if p.Name:match("^Canopy") then
						for _, q in
							workspace:GetPartBoundsInBox(p.CFrame + delta, p.Size * 0.88, op)
						do
							if q.CanCollide and d and q:IsDescendantOf(d) then
								local owner = q:FindFirstAncestorOfClass("Model")
								while owner and owner ~= d do
									local id = owner:GetAttribute("blockId")
									if type(id) == "string" and not id:find("tree", 1, true) then
										valid = false
										break
									end
									owner = owner:FindFirstAncestorOfClass("Model")
								end
							end
						end
					end
				end
			end
		else
			valid = false
		end
		if valid and trunk and parent then
			for _, q in group do
				used[q] = true
			end
			table.insert(
				stages,
				{ r = r, parent = parent, trunk = trunk, group = group, delta = delta }
			)
		end
	end
	if strict then
		assert(
			#stages == #KFS_MATCHES,
			"KFS live preflight changed: " .. #stages .. "/" .. #KFS_MATCHES
		)
	end
	local colors = {
		ginkgo = Color3.fromRGB(104, 142, 58),
		maple = Color3.fromRGB(80, 122, 52),
		cherry = Color3.fromRGB(82, 122, 60),
	}
	local roles = { ginkgo = "CanopyGinkgo", maple = "CanopyMaple", cherry = "CanopyCherry" }
	for _, v in stages do
		local r = v.r
		local model = Instance.new("Model")
		model.Name = "KFS_" .. r.id
		local moved = {}
		local oldRole = ""
		for _, q in v.group do
			table.insert(moved, {
				name = q.Name,
				cf = { q.CFrame:GetComponents() },
				size = { q.Size.X, q.Size.Y, q.Size.Z },
				color = { q.Color.R, q.Color.G, q.Color.B },
				role = q:GetAttribute("Role"),
			})
			q.CFrame += v.delta
			if q.Name:match("^Canopy") then
				oldRole = q.Name
				if oldRole ~= roles[r.species] then
					local col = colors[r.species]
					q.Color = q.Color:Lerp(col, 0.82)
					if r.species == "ginkgo" then
						q.Size = Vector3.new(q.Size.X * 0.84, q.Size.Y, q.Size.Z * 0.84)
					end
					q.Name = roles[r.species]
					q:SetAttribute("Role", roles[r.species])
				end
			end
			q.Parent = model
		end
		model:SetAttribute("KFSId", r.id)
		model:SetAttribute("Species", r.species)
		model:SetAttribute("SpeciesVerified", true)
		model:SetAttribute("KFSPositionVerified", true)
		model:SetAttribute("KFS_DBH", r.dbh)
		model:SetAttribute("CrownGeometryVerified", false)
		model:SetAttribute("SidewalkEdgeVerified", r.support == "SidewalkPaving")
		model:SetAttribute("Source", "KFS 15120900 dated 2025-08-26")
		model.Parent = v.parent
		v.trunk:SetAttribute("KFSId", r.id)
		table.insert(reports, {
			id = r.id,
			parent = r.parent,
			species = r.species,
			oldRole = oldRole,
			parts = #v.group,
			actual = { v.trunk.Position.X / sc, v.trunk.Position.Z / sc },
			rootY = (v.trunk.Position.Y - v.trunk.Size.X / 2) / sc,
			support = r.support,
			oldParts = moved,
		})
	end
	return reports
end

local KFS_NEW = {
	{
		id = "8196",
		x = 325.47726777069954,
		z = -106.7997447304549,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "14521",
		x = 365.45982677008266,
		z = -49.014586365593544,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "5987",
		x = 301.3218281156004,
		z = -104.5518328834018,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16697",
		x = 402.6728576881595,
		z = -64.60635227016937,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "1559",
		x = 352.9409322577044,
		z = -43.13288088245443,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "1589",
		x = 293.32461753179433,
		z = -103.34440189055996,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16689",
		x = 430.1202140125867,
		z = -119.15980390686514,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "8146",
		x = 349.9207205047663,
		z = -33.6215573169882,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "12462",
		x = 285.23730564003586,
		z = -102.19655098046275,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3770",
		x = 341.8798253036467,
		z = -12.063130952396932,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "8132",
		x = 466.97533509503984,
		z = -47.02128386032555,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "충효로",
	},
	{
		id = "8189",
		x = 398.17006339524266,
		z = -227.11241894862383,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "1563",
		x = 385.7954406337765,
		z = -233.9717612775111,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "12441",
		x = 462.88730682155506,
		z = -22.61495817714888,
		y = -0.000000,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		road = "충효로",
	},
	{
		id = "8133",
		x = 327.730015674448,
		z = 25.310618441335322,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "8206",
		x = 397.1101427608932,
		z = -234.78972140137898,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "14578",
		x = 499.9752985823045,
		z = -160.28151341764413,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "8187",
		x = 352.02375653501076,
		z = -259.61905536070856,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "14562",
		x = 359.9519548374257,
		z = -260.5970976537401,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "1588",
		x = 206.74662984796365,
		z = -78.08298942937796,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16687",
		x = 367.920024326673,
		z = -261.5652519775215,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "8185",
		x = 312.53258851477995,
		z = -254.88848622720624,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "12405",
		x = 319.41177916246164,
		z = 47.67661526225879,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "12465",
		x = 376.04799853440215,
		z = -262.533907712905,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "8191",
		x = 304.49428239147613,
		z = -254.03966919526368,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "1590",
		x = 296.6461925220804,
		z = -253.01192852804377,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "16705",
		x = 391.845222885672,
		z = -264.1610315387837,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "8153",
		x = 198.89829670065814,
		z = -77.21462060528751,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "10320",
		x = 288.59693505234185,
		z = -252.50173364590893,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "12460",
		x = 399.67351073384356,
		z = -265.10886375765125,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "6037",
		x = 512.0656212934246,
		z = -173.24429391057876,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "14556",
		x = 279.6010807905131,
		z = -251.16205670886742,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "16671",
		x = 258.38385046887845,
		z = -237.39685444637544,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "10334",
		x = 407.7716258804377,
		z = -266.02762939991965,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "14530",
		x = 491.7356589294745,
		z = 0.1574937127064402,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "16655",
		x = 272.6009599103853,
		z = -250.53517169468364,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "5994",
		x = 191.65941579363152,
		z = -76.2881796797788,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "1581",
		x = 263.8545626317094,
		z = -249.26589115014067,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "10295",
		x = 507.4119321937274,
		z = -12.635643247238875,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "16692",
		x = 494.00926889952774,
		z = -215.98872847079548,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "1609",
		x = 509.6415540101581,
		z = -197.6029426704774,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "3826",
		x = 256.91432953169505,
		z = -248.6590315683337,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "1547",
		x = 504.632375041273,
		z = -2.7565024151742534,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "1532",
		x = 483.2596967538462,
		z = 23.46020842789997,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "6036",
		x = 492.9887202665308,
		z = -223.90516867605186,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "14551",
		x = 183.71134912424426,
		z = -75.34977810025367,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3790",
		x = 502.05655508237766,
		z = 4.9606111941794495,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "8123",
		x = 480.53392272629725,
		z = 31.087977036026757,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "8228",
		x = 492.03776897396125,
		z = -231.93130944065132,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "12444",
		x = 477.5581567456545,
		z = 38.60696410221337,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "6000",
		x = 175.8227322788156,
		z = -74.60073559234814,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "8151",
		x = 474.89163057933405,
		z = 45.985606997350175,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "16682",
		x = 503.3915253631547,
		z = -233.0580821776988,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "16674",
		x = 167.84490531330425,
		z = -73.61245666887157,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "14597",
		x = 502.47091837348574,
		z = -240.94493490578145,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "8235",
		x = 501.6410778877665,
		z = -248.53314631873445,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "6012",
		x = 160.96585306829738,
		z = -72.5972538647872,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "14546",
		x = 208.08587676961383,
		z = -243.27467757903094,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "14601",
		x = 500.75996934601255,
		z = -256.59936370639355,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남14길",
	},
	{
		id = "16663",
		x = 152.06936609636085,
		z = -71.51680544344799,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "12453",
		x = 191.8108731019447,
		z = -241.0582046458167,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "8176",
		x = 144.21042038201054,
		z = -70.86749775667926,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5991",
		x = 183.94245587947438,
		z = -240.16986722099304,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "3848",
		x = 135.9430624958598,
		z = -69.82851607829446,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3760",
		x = 220.77533641230144,
		z = 78.5593520917044,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "10312",
		x = 166.72805190892726,
		z = -238.1399488442021,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "5939",
		x = 226.80782054365528,
		z = 89.25107982807617,
		y = 0.450000,
		support = "Sidewalk",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "1507",
		x = 212.7577971613668,
		z = 79.59757408974255,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "1587",
		x = 160.0578145222922,
		z = -237.4241766354575,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "8140",
		x = 205.7785975791001,
		z = 80.46353505927058,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "16631",
		x = 218.04103107592087,
		z = 90.23160497518617,
		y = 0.450000,
		support = "Sidewalk",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "5985",
		x = 152.01018087509567,
		z = -236.35596611296322,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "16648",
		x = 198.56858260829804,
		z = 80.97157428496857,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "8127",
		x = 210.65182924533696,
		z = 90.92933791684459,
		y = 0.450000,
		support = "Sidewalk",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "14525",
		x = 479.612043409554,
		z = 113.68950414483166,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "충효로",
	},
	{
		id = "10283",
		x = 203.16532775198766,
		z = 92.57371796437397,
		y = 0.450000,
		support = "Sidewalk",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "10323",
		x = 144.08130821134733,
		z = -235.63670339337534,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "10317",
		x = 136.6841365822053,
		z = -223.37382345048425,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "5984",
		x = 136.3329892395927,
		z = -234.67893446515447,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "16666",
		x = 128.7158040279874,
		z = -222.51501885155534,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "5921",
		x = 179.93756804706777,
		z = 83.37391542001583,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "5957",
		x = 494.62925765947057,
		z = 119.23682877352817,
		y = 0.330000,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		road = "충효로",
	},
	{
		id = "16662",
		x = 127.94455003782699,
		z = -234.02807250201207,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "1586",
		x = 120.80753622671162,
		z = -221.58660306786302,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "3837",
		x = 120.1767749943472,
		z = -232.86108055265657,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "16654",
		x = 112.78920794353328,
		z = -220.75746625751364,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남2길",
	},
	{
		id = "1516",
		x = 163.59149807146682,
		z = 84.94317012181313,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "14497",
		x = 162.67627454502428,
		z = 97.02880221949997,
		y = 0.463000,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "16630",
		x = 154.13837322135018,
		z = 97.68990587678005,
		y = 0.463000,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "8095",
		x = 146.3301139505306,
		z = 98.53832858711101,
		y = 0.463000,
		support = "SidewalkPaving",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "8101",
		x = 92.91823078722419,
		z = 92.8391122935929,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "3773",
		x = 85.28946361796987,
		z = 93.59738972876798,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "3765",
		x = 61.16600674624272,
		z = 96.30412097809256,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "1529",
		x = 45.509591369572014,
		z = 98.02114258339458,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "16274",
		x = 32.778579445597096,
		z = 99.35148290303431,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "10001",
		x = -29.53790595423678,
		z = -68.49190342537256,
		y = 0.450000,
		support = "Sidewalk",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5587",
		x = 20.797607906801254,
		z = 101.02846970177964,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "9929",
		x = -9.147240430765484,
		z = 104.30945845659807,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "16289",
		x = -17.015085040858025,
		z = 105.26771501441175,
		y = -0.000000,
		support = "Ground",
		species = "maple",
		dbh = 10.0,
		road = "강남1길",
	},
	{
		id = "12125",
		x = -101.07394442088977,
		z = -57.9722692567114,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 10.0,
		road = "강남5길",
	},
	{
		id = "14108",
		x = -142.5309120029428,
		z = -52.98512569953658,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "1131",
		x = -150.64849682693156,
		z = -51.9861096136988,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "12074",
		x = -158.50767271169357,
		z = -51.46600919294201,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "12060",
		x = -166.5951903685512,
		z = -50.41733608601277,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "7721",
		x = -174.51318337932966,
		z = -49.49858140211873,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5602",
		x = -190.1430786450987,
		z = -31.215603937476715,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "14117",
		x = -197.59794948596647,
		z = -28.973307526815404,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "14102",
		x = -205.5209351318425,
		z = -26.291396513882717,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "9941",
		x = -213.11465442193844,
		z = -23.72000771451937,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "7711",
		x = -220.61810138643412,
		z = -21.009346865361636,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5582",
		x = -228.2614475884017,
		z = -18.338138670905693,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3448",
		x = -183.196010275848,
		z = -354.9270738044555,
		y = -0.000000,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		road = "강남로",
	},
	{
		id = "5575",
		x = -235.9352744143001,
		z = -15.826232204676813,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16263",
		x = -243.47869718415234,
		z = -13.135390924874741,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "12054",
		x = -250.99237516981785,
		z = -10.504367406411035,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16260",
		x = -258.6055405250033,
		z = -7.783388710582528,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5656",
		x = -220.93175908845612,
		z = -347.53932511210155,
		y = -0.000000,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		road = "강남로",
	},
	{
		id = "9957",
		x = -266.2490432315657,
		z = -5.15208879241726,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3394",
		x = -273.77239231414234,
		z = -2.4214193749348567,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3367",
		x = -281.1451201342993,
		z = 0.5578678468258147,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16314",
		x = -252.9689654991501,
		z = -341.85103987787966,
		y = -0.000000,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		road = "강남로",
	},
	{
		id = "5601",
		x = -288.5668907934675,
		z = 3.876018027727639,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3350",
		x = -295.70864522598026,
		z = 7.322795300509171,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "9950",
		x = -302.6900336257203,
		z = 10.948544433426548,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "7722",
		x = -309.67990457958405,
		z = 15.112086528301205,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5583",
		x = -316.32051721590966,
		z = 19.175120188094326,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "9938",
		x = -325.4920351935154,
		z = 25.33720713094027,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16251",
		x = -332.6190343270761,
		z = 30.467419065311674,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16254",
		x = -339.0871892725264,
		z = 35.43643326220021,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16241",
		x = -344.9758118157369,
		z = 40.48356065208026,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "14115",
		x = -350.94367668549916,
		z = 45.74998636619412,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "16258",
		x = -356.79018844396876,
		z = 51.554039043158326,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3357",
		x = -362.22845002274266,
		z = 56.89868206188876,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "3373",
		x = -375.3449769638086,
		z = 56.13889107823155,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5573",
		x = -372.9224045936235,
		z = 68.60358206160754,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "5657",
		x = -359.9397431657793,
		z = -339.6266239313434,
		y = -0.000000,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		road = "강남로",
	},
	{
		id = "5588",
		x = -378.28921357325436,
		z = 74.4959205098705,
		y = -0.000000,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남5길",
	},
	{
		id = "1191",
		x = -368.4312784750404,
		z = -340.0708325893545,
		y = -0.000000,
		support = "Ground",
		species = "cherry",
		dbh = 10.0,
		road = "강남로",
	},
	{
		id = "1567",
		x = 76.633606182907,
		z = -269.985442317885,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "1585",
		x = 79.562259280997,
		z = -244.193857697146,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3796",
		x = 83.289267805443,
		z = -343.906702810145,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3802",
		x = 87.857834568157,
		z = -303.207642027424,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3804",
		x = 68.170762892153,
		z = -342.450188236560,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3805",
		x = 88.888156593484,
		z = -295.490468245976,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3808",
		x = 69.152084046864,
		z = -334.424141555951,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3814",
		x = 86.946209417217,
		z = -311.303652845603,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "3830",
		x = 89.958647836651,
		z = -287.713709259183,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "5959",
		x = 81.374630885582,
		z = -228.300731221098,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "5962",
		x = 69.972764579805,
		z = -326.666612530534,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "5963",
		x = 85.984185941161,
		z = -319.578752813553,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "5968",
		x = 67.369578709107,
		z = -350.347304541755,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "5978",
		x = 90.700299603505,
		z = -279.657105023722,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "8168",
		x = 71.895128826031,
		z = -310.723905140373,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "10306",
		x = 78.591221582533,
		z = -252.130280929201,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "10307",
		x = 75.642946760578,
		z = -277.792339284645,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "10311",
		x = 92.777182436210,
		z = -262.031368275520,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "10322",
		x = 93.738160741159,
		z = -254.124805171464,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "12425",
		x = 71.014008071454,
		z = -318.640684493649,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "12434",
		x = 73.970008023752,
		z = -293.825387213552,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "12437",
		x = 72.889872277382,
		z = -301.472638639375,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "12450",
		x = 91.807288828907,
		z = -269.549452887535,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "14533",
		x = 77.749685029968,
		z = -260.186686598322,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "14566",
		x = 94.619155933681,
		z = -246.208025452177,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "16650",
		x = 74.721543489764,
		z = -285.828565759344,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
	{
		id = "16677",
		x = 82.467605417446,
		z = -352.012949309964,
		y = -0.000000117,
		support = "Ground",
		species = "ginkgo",
		dbh = 7.0,
		road = "강남1길",
	},
}
-- Exact individually recorded missing trees; only root/crown-cleared locations.
-- Reuse existing lightweight tree kit, with estimated size and appearance.
local function addVerifiedKFS(ctx: Util.Ctx, strict: boolean): { any }
	local root = ctx.root
	local d = root.Parent
	local sc = 3.5714
	local all = {}
	local ids = {}
	if d then
		for _, p in d:GetDescendants() do
			-- 메시 나무는 TreeTrunk 파트가 없고 통짜 MeshPart(이름 Canopy*) 하나로 선다
			if
				p:IsA("BasePart")
				and (
					p.Name == "Trunk"
					or p.Name == "TreeTrunk"
					or (p:IsA("MeshPart") and p.Name:find("^Canopy") ~= nil)
				)
			then
				table.insert(all, p)
			end
			if p:IsA("Model") and p:GetAttribute("KFSId") then
				ids[p:GetAttribute("KFSId")] = true
			end
		end
	end
	local stages = {}
	for _, r in KFS_NEW do
		if not DistrictBounds.contains(r.x, r.z, 2) then
			continue
		end
		local pos = Vector3.new(r.x * sc, r.y * sc, r.z * sc)
		local valid = not ids[r.id]
		for _, p in all do
			if
				(Vector2.new(p.Position.X, p.Position.Z) - Vector2.new(pos.X, pos.Z)).Magnitude
					/ sc
				< 5.5
			then
				valid = false
			end
		end
		for _, n in stages do
			if (Vector2.new(n.pos.X, n.pos.Z) - Vector2.new(pos.X, pos.Z)).Magnitude / sc < 5.5 then
				valid = false
			end
		end
		if strict or root:IsDescendantOf(workspace) then
			local h =
				workspace:Raycast(pos + Vector3.new(0, 0.65 * sc, 0), Vector3.new(0, -1.5 * sc, 0))
			valid = valid
				and h ~= nil
				and h.Instance.Name == r.support
				and math.abs(h.Position.Y / sc - r.y) < 0.02
			for _, p in
				workspace:GetPartBoundsInBox(
					CFrame.new(pos + Vector3.new(0, 1.3 * sc, 0)),
					Vector3.new(0.45 * sc, 2.6 * sc, 0.45 * sc)
				)
			do
				if p.CanCollide and d and p:IsDescendantOf(d) and (not h or p ~= h.Instance) then
					local top = (
						p.Position.Y
						+ math.abs(p.CFrame.RightVector.Y) * p.Size.X / 2
						+ math.abs(p.CFrame.UpVector.Y) * p.Size.Y / 2
						+ math.abs(p.CFrame.LookVector.Y) * p.Size.Z / 2
					) / sc
					if
						not (
							(
								p.Name == "Ground"
								or p.Name == "SidewalkPaving"
								or p.Name == "Sidewalk"
								or p.Name == "Curb"
							) and top <= r.y + 0.04
						)
					then
						valid = false
					end
				end
			end
			local g = r.species == "ginkgo"
			local sz = Vector3.new(g and 2.8 or 4, g and 5 or 3.2, g and 2.8 or 4) * sc
			for _, p in
				workspace:GetPartBoundsInBox(
					CFrame.new(pos + Vector3.new(0, (g and 3.4 or 2.8) * sc, 0)),
					sz
				)
			do
				if p.CanCollide and d and p:IsDescendantOf(d) then
					local owner = p:FindFirstAncestorOfClass("Model")
					while owner and owner ~= d do
						local id = owner:GetAttribute("blockId")
						if type(id) == "string" and not id:find("tree", 1, true) then
							valid = false
							break
						end
						owner = owner:FindFirstAncestorOfClass("Model")
					end
				end
			end
		end
		if valid then
			table.insert(stages, { r = r, pos = pos })
		end
	end
	if strict then
		assert(#stages == #KFS_NEW, "missing-tree preflight changed " .. #stages .. "/" .. #KFS_NEW)
	end
	local folder = root:FindFirstChild("KFSVerifiedNew")
	if not folder then
		folder = Instance.new("Model")
		folder.Name = "KFSVerifiedNew"
		folder.Parent = root
	end
	local report = {}
	for _, stage in stages do
		local r = stage.r
		if ctx.total + 24 <= ctx.budget then
			local m = Instance.new("Model")
			m.Name = "KFS_" .. r.id
			local inScene1 = r.x >= 55 and r.x <= 185 and r.z >= -120 and r.z <= 120
			local treeDetail = if inScene1 then 3 else 2
			local age = TreeBuilder.build(
				ctx,
				m,
				r.species,
				Vector3.new(r.x, r.y, r.z),
				Random.new(tonumber(r.id) or 1),
				{
					dbh = r.dbh,
					scale = 0.86,
					detail = treeDetail,
				}
			)
			if inScene1 then
				WallWeeds.atTreePit(
					ctx,
					m,
					Vector3.new(r.x, r.y, r.z),
					r.y + 0.01,
					Random.new((tonumber(r.id) or 1) + 77)
				)
			end
			local trunk = m:FindFirstChild("TreeTrunk") or m:FindFirstChildWhichIsA("BasePart")
			if not trunk or not trunk:IsA("BasePart") then
				continue
			end
			m:SetAttribute("KFSId", r.id)
			m:SetAttribute("KFSPositionVerified", true)
			m:SetAttribute("Species", r.species)
			m:SetAttribute("SpeciesVerified", true)
			m:SetAttribute("TreeAge", age)
			m:SetAttribute("Season", SeasonSpec.SEASON)
			m:SetAttribute("CrownGeometryVerified", false)
			m:SetAttribute("KFS_DBH", r.dbh)
			m:SetAttribute("RoadName", r.road)
			m:SetAttribute("SidewalkEdgeVerified", r.support ~= "Ground")
			m:SetAttribute("Source", "KFS 15120900 dated 2025-08-26")
			m:SetAttribute("NewFromKFS", true)
			trunk:SetAttribute("KFSId", r.id)
			m.Parent = folder
			table.insert(report, {
				id = r.id,
				species = r.species,
				age = age,
				actual = { trunk.Position.X / sc, trunk.Position.Z / sc },
				rootY = r.y,
				parts = #m:GetChildren(),
				support = r.support,
			})
		end
	end
	return report
end

function Trees.build(ctx: Util.Ctx): number
	local before = ctx.total
	ctx.root:SetAttribute("natureSeason", SeasonSpec.SEASON)
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		local walks = ctx.shared.walks[r.id]
		if r.generate and r.class.treeSpacing > 0 and walks then
			local L = Util.LOD[r.lod]
			-- 도로별 실측 수종 우선 매핑(강남1길·강남5길 은행/단풍, 강남로 벚나무, 일반 가로 느티/은행)
			local species: string
			if string.find(r.name, "강남1길", 1, true) then
				species = if Util.hash(ctx.seed, "sp", r.id) % 5 < 3 then "ginkgo" else "maple"
			elseif string.find(r.name, "강남5길", 1, true) then
				species = if Util.hash(ctx.seed, "sp", r.id) % 2 == 0 then "ginkgo" else "maple"
			elseif string.find(r.name, "강남로", 1, true) then
				species = "cherry"
			elseif string.find(r.name, "충효로", 1, true) then
				species = if Util.hash(ctx.seed, "sp", r.id) % 2 == 0 then "maple" else "ginkgo"
			else
				species =
					r.class.trees[(Util.hash(ctx.seed, "species", r.name, r.id) % #r.class.trees) + 1]
			end
			local parent = ctx.shared.roadModel(r)
			for _, side in { -1, 1 } do
				local rng = Util.rng(ctx, "trees", r.id, side)
				local spacing = r.class.treeSpacing
				for _, run in walks[side] do
					if run.width >= 1.5 and run.s1 - run.s0 >= 4 then
						local s = run.s0 + 1.5 + rng:NextNumber() * 2
						while s <= run.s1 - 1.5 do
							local nearCross = false
							for _, x in ctx.shared.crossings do
								if x.roadId == r.id and math.abs(x.s - s) < x.depth / 2 + 3 then
									nearCross = true
								end
							end
							if not nearCross then
								local p, dir = RoadIndex.sample(r, s)
								local rv = Util.right(dir) * side
								local c = p + rv * (r.half + 0.2 + 0.75)
								if Clearance.claim(ctx.clear, c, 0.9, 3) then
									local missing = rng:NextNumber() < 0.08
									pit(ctx, parent, c, dir, L.tree, false, rng)
									if not missing then
										local scale = 0.86 + rng:NextNumber() * 0.24
										local canopyBox = CFrame.new(c + Vector3.new(0, 5, 0))
										if
											Clearance.blocked(
												ctx.clear,
												canopyBox,
												Vector3.new(3.0, 4, 3.0)
											)
										then
											scale *= 0.68
										end
										local age = TreeBuilder.build(
											ctx,
											parent,
											species,
											Vector3.new(c.X, Util.WALK_TOP, c.Z),
											rng,
											{
												scale = scale,
												detail = L.tree,
											}
										)
										ctx.stats.trees = (ctx.stats.trees or 0) + 1
										ctx.stats["age:" .. age] = (ctx.stats["age:" .. age] or 0)
											+ 1
									end
								end
							end
							s += spacing * (0.92 + rng:NextNumber() * 0.16)
						end
					end
				end
			end
		end
	end
	applyVerifiedKFS(ctx.root, false)
	addVerifiedKFS(ctx, false)
	SchoolLandscaping.build(ctx)
	EdgeLand.build(ctx)
	WallWeeds.build(ctx)
	return ctx.total - before
end

return Trees
