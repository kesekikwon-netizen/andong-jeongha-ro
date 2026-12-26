--!strict
--!native
-- 배치 충돌 검사.
--  1) 월드 검사: 이미 지어진 건물·담장·학교 소품과 겹치는지 workspace 공간 질의로 확인한다.
--     (folder 가 nil 이면 월드 검사를 생략 → estimate/오프라인 모드)
--  2) 자체 점유: 이 모듈이 세운 기둥·나무·소품끼리 원형 점유 격자로 겹침을 막는다.
-- 노면(높이 0.5m 미만)은 질의 상자 아래라 자동으로 무시된다.

local Util = require(script.Parent.Util)

export type Clearance = {
	world: boolean,
	params: OverlapParams?,
	ray: RaycastParams?,
	occ: { [string]: { { number } } }, -- {x, z, r}
}

local CELL = 4

local Clearance = {}

local function key(ix: number, iz: number): string
	return ix .. ":" .. iz
end

local ROLE_RADIUS: { [string]: number } = {
	StreetHydrant = 0.55,
	StreetBin = 0.65,
	StreetSignal = 0.60,
	StreetSpeedCam = 0.70,
	StreetSign = 0.45,
	StreetNoticeBoard = 0.90,
	StreetBikeRack = 1.40,
	StreetShelter = 1.80,
	StreetCabinet = 0.85,
	StreetScooter = 0.75,
}
local IGNORE_CHILDREN = {
	RoadNetwork = true,
	CadastralGround = true,
	Ground = true,
	GateSpawn = true,
}

local function reserveIfNew(self: Clearance, p: Vector3, r: number)
	if Clearance.isOpen(self, p, 0.25) then
		Clearance.reserve(self, p, r)
	end
end

function Clearance.new(folder: Instance?, root: Model): Clearance
	local self: Clearance = { world = false, params = nil, ray = nil, occ = {} }
	if folder and folder:IsDescendantOf(workspace) then
		local exclude: { Instance } = { root }
		for _, c in folder:GetChildren() do
			if IGNORE_CHILDREN[c.Name] then
				table.insert(exclude, c)
			end
		end
		local bp = workspace:FindFirstChild("Baseplate")
		if bp then
			table.insert(exclude, bp)
		end
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = exclude
		self.params = params
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Exclude
		ray.FilterDescendantsInstances = exclude
		self.ray = ray
		self.world = true

		-- 기존 가로등·보안등·거리 소품(학교 둘레 Roadside, StreetFurniture, StreetscapeDetail) 자리를 점유로 등록
		local spm = Util.SPM
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				local n = d.Name
				local posM = Vector3.new(d.Position.X / spm, 0, d.Position.Z / spm)
				if
					n == "LampLens"
					or n == "PoleLampLens"
					or n == "LightLens"
					or n == "LightPole"
					or n == "PoleBody"
				then
					reserveIfNew(self, posM, 0.6)
				elseif
					n == "Trunk"
					or n == "Hydrant"
					or n == "HydrantBody"
					or n == "SignalPole"
					or n == "PedSignalPole"
					or n == "SpeedCamPole"
					or n == "SchoolSignPole"
					or n == "StreetSignPole"
					or n == "TrashBinBody"
					or n == "CabinetBody"
				then
					reserveIfNew(self, posM, 0.55)
				else
					local role = d:GetAttribute("Role")
					if type(role) == "string" then
						local rr = ROLE_RADIUS[role]
						if rr then
							reserveIfNew(self, posM, rr)
						end
					end
				end
			end
		end
	end
	return self
end

-- 공간 질의 결과에서 "막는" 파트인지. strict=false 면 수평 1m 이상(건물 벽·담장)만 막는다.
local function blocks(hit: BasePart, strict: boolean): boolean
	if hit.Transparency >= 0.95 and not hit.CanCollide then
		return false
	end
	if strict then
		return true
	end
	local spm = Util.SPM
	return math.max(hit.Size.X, hit.Size.Z) >= 1.0 * spm or hit.Size.Y >= 3 * spm
end

-- cf(m) 중심, size(m) 상자가 월드 구조물과 겹치는가
function Clearance.blocked(self: Clearance, cf: CFrame, size: Vector3, strict: boolean?): boolean
	if not self.world or not self.params then
		return false
	end
	local spm = Util.SPM
	local hits = workspace:GetPartBoundsInBox(
		CFrame.new(cf.Position * spm) * cf.Rotation,
		size * spm,
		self.params
	)
	for _, h in hits do
		if blocks(h, strict == true) then
			return true
		end
	end
	return false
end

-- 지면 위 기둥형 공간(높이 y0~y1, 반경 r)이 비었는가
function Clearance.columnFree(
	self: Clearance,
	p: Vector3,
	r: number,
	y0: number,
	y1: number
): boolean
	return not Clearance.blocked(
		self,
		CFrame.new(Vector3.new(p.X, (y0 + y1) / 2, p.Z)),
		Vector3.new(r * 2, y1 - y0, r * 2),
		true
	)
end

-- origin 에서 dir(단위) 방향 maxDist 안의 구조물 거리. 없으면 nil.
function Clearance.cast(
	self: Clearance,
	origin: Vector3,
	dir: Vector3,
	maxDist: number
): (number?, Vector3?)
	if not self.world or not self.ray then
		return nil, nil
	end
	local spm = Util.SPM
	local res = workspace:Raycast(origin * spm, dir * maxDist * spm, self.ray)
	if res and res.Instance:IsA("BasePart") and blocks(res.Instance, false) then
		return res.Distance / spm, res.Position / spm
	end
	return nil, nil
end

function Clearance.reserve(self: Clearance, p: Vector3, r: number)
	local k = key(math.floor(p.X / CELL), math.floor(p.Z / CELL))
	local list = self.occ[k]
	if not list then
		list = {}
		self.occ[k] = list
	end
	table.insert(list, { p.X, p.Z, r })
end

function Clearance.isOpen(self: Clearance, p: Vector3, r: number): boolean
	local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
	for ix = cx - 2, cx + 2 do
		for iz = cz - 2, cz + 2 do
			local list = self.occ[key(ix, iz)]
			if list then
				for _, q in list do
					local dx, dz = p.X - q[1], p.Z - q[2]
					local rr = r + q[3]
					if dx * dx + dz * dz < rr * rr then
						return false
					end
				end
			end
		end
	end
	return true
end

-- 점유 격자 + 월드 기둥 검사를 한 번에. 통과하면 점유 등록.
function Clearance.claim(self: Clearance, p: Vector3, r: number, height: number?): boolean
	if not Clearance.isOpen(self, p, r) then
		return false
	end
	if not Clearance.columnFree(self, p, r, 0.5, height or 3) then
		return false
	end
	Clearance.reserve(self, p, r)
	return true
end

return Clearance
