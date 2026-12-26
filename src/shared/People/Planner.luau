--!strict
-- 보행자 보도 경로 · 횡단보도 횡단선 · 대화 지점 · 상인 자리 생성기.
-- Data/Streets 와 Data/RoadNetwork 를 읽어 Scene 1(강남1길·강남초 정문)은 물론
-- 정하동 전역(407동) 도로망으로 그대로 확장된다.

local Streets = require(script.Parent.Parent.Data.Streets)
local RoadNetwork = require(script.Parent.Parent.Data.RoadNetwork)
local Archetypes = require(script.Parent.Archetypes)

local Planner = {}

export type SidewalkTrack = {
	id: string,
	pts: { Vector3 },
	cum: { number },
	total: number,
	y: number,
	inScene1: boolean,
	crossIndices: { number }, -- 이 보도에서 건널 수 있는 CrossPath 인덱스
}

export type CrossPath = {
	id: string,
	fromM: Vector3,
	toM: Vector3,
	centerM: Vector3,
	yCurb: number,
	yRoad: number,
	inScene1: boolean,
}

export type TalkSpot = {
	posM: Vector3,
	dirM: Vector3,
	y: number,
	preferredRole: Archetypes.Role,
	inScene1: boolean,
}

export type ShopPost = {
	posM: Vector3,
	patrolEndM: Vector3,
	facingM: Vector3,
	y: number,
	inScene1: boolean,
}

export type WorldPlan = {
	tracks: { SidewalkTrack },
	crossings: { CrossPath },
	talkSpots: { TalkSpot },
	shopPosts: { ShopPost },
}

local function streetFrame(street: any): (Vector3, CFrame)
	local vertical = street.vertical == true
	local base = if vertical then (street.x or 0) else (street.z or 0)
	local center = if vertical then (street.zCenter or 0) else (street.xCenter or 0)
	local pivot = if vertical then Vector3.new(base, 0, center) else Vector3.new(center, 0, base)
	return pivot, CFrame.Angles(0, math.rad(street.rotationY or 0), 0)
end

local function toWorld(street: any, across: number, along: number): Vector3
	local pivot, rot = streetFrame(street)
	local localV = if street.vertical == true
		then Vector3.new(across, 0, along)
		else Vector3.new(along, 0, across)
	return pivot + rot:VectorToWorldSpace(localV)
end

local function inScene1(p: Vector3): boolean
	return p.X >= 55 and p.X <= 185 and p.Z >= -115 and p.Z <= 115
end

local function rightOf(d: Vector3): Vector3
	return Vector3.new(-d.Z, 0, d.X)
end

local function buildTrack(id: string, pts: { Vector3 }, y: number): SidewalkTrack?
	local clean: { Vector3 } = {}
	for _, p in pts do
		if #clean == 0 or (p - clean[#clean]).Magnitude > 0.1 then
			table.insert(clean, p)
		end
	end
	if #clean < 2 then
		return nil
	end
	local cum: { number } = { 0 }
	for i = 2, #clean do
		cum[i] = cum[i - 1] + (clean[i] - clean[i - 1]).Magnitude
	end
	if cum[#cum] < 8 then
		return nil
	end
	local mid = clean[math.max(1, #clean // 2)]
	return {
		id = id,
		pts = clean,
		cum = cum,
		total = cum[#cum],
		y = y,
		inScene1 = inScene1(clean[1]) or inScene1(mid) or inScene1(clean[#clean]),
		crossIndices = {},
	}
end

-- 시각(0..24h)별 역할 활성도(0..1)
function Planner.roleActivity(role: Archetypes.Role, clock: number): number
	local c = clock % 24
	if role == "pupil" then
		if c >= 7.8 and c < 9.1 then
			return 1.0 -- 등교
		elseif c >= 12.1 and c < 13.1 then
			return 0.45
		elseif c >= 13.5 and c < 17.8 then
			return 1.0 -- 하교·학원
		elseif c >= 17.8 and c < 19.5 then
			return 0.35
		end
		return 0.0
	elseif role == "elder" then
		if c >= 6.5 and c < 19.5 then
			return 1.0 -- 아침 산책·낮 시간 동네 외출
		elseif c >= 5.5 and c < 6.5 then
			return 0.45 -- 이른 아침 산책
		elseif c >= 19.5 and c < 20.8 then
			return 0.30 -- 저녁 산책
		end
		return 0.0
	elseif role == "shopkeeper" then
		if c >= 8.5 and c < 21.2 then
			return 1.0
		elseif c >= 21.2 and c < 22.3 then
			return 0.3
		end
		return 0.0
	end
	-- parent / 동네 주민
	if c >= 7.5 and c < 21.5 then
		return 1.0
	elseif c >= 21.5 and c < 23.0 then
		return 0.45
	end
	return 0.15
end

function Planner.build(): WorldPlan
	local tracks: { SidewalkTrack } = {}
	local crossings: { CrossPath } = {}
	local talkSpots: { TalkSpot } = {}
	local shopPosts: { ShopPost } = {}

	-- 1. 학교 둘레 도로(Streets): 양측 보도 + 횡단보도
	for _, street in Streets do
		local name = tostring(street.name or "Street")
		local sw = street.sidewalk or 2.0
		local halfW = street.width * 0.5
		local L = street.length - 10
		local walkY = 0.45

		local crossIdx: number? = nil
		if street.vertical == true and type(street.crosswalkZ) == "number" then
			local along = (street.crosswalkZ :: number) - (street.zCenter or 0)
			local fromM = toWorld(street, -(halfW + sw * 0.45), along)
			local toM = toWorld(street, halfW + sw * 0.45, along)
			local centerM = toWorld(street, 0, along)
			table.insert(crossings, {
				id = name .. "_Cross",
				fromM = fromM,
				toM = toM,
				centerM = centerM,
				yCurb = walkY,
				yRoad = 0.22,
				inScene1 = inScene1(centerM),
			})
			crossIdx = #crossings
		elseif street.vertical ~= true and type(street.crosswalkX) == "number" then
			local along = (street.crosswalkX :: number) - (street.xCenter or 0)
			local fromM = toWorld(street, -(halfW + sw * 0.45), along)
			local toM = toWorld(street, halfW + sw * 0.45, along)
			local centerM = toWorld(street, 0, along)
			table.insert(crossings, {
				id = name .. "_Cross",
				fromM = fromM,
				toM = toM,
				centerM = centerM,
				yCurb = walkY,
				yRoad = 0.22,
				inScene1 = inScene1(centerM),
			})
			crossIdx = #crossings
		end

		if L > 12 then
			for _, side in { -1, 1 } do
				local across = side * (halfW + sw * 0.5)
				local a = toWorld(street, across, -L * 0.5)
				local b = toWorld(street, across, L * 0.5)
				local tr = buildTrack(string.format("%s_%d", name, side), { a, b }, walkY)
				if tr then
					if crossIdx then
						table.insert(tr.crossIndices, crossIdx)
					end
					table.insert(tracks, tr)
				end
			end
		end

		-- 상가 측 보도 대화 지점·상인 자리(학교 정문·강남1길 동측·남측 상가열)
		if name == "SchoolEast" then
			-- 학교 정문 서측 보도(학부모·학생·어르신 만남)
			for _, along in { -14, -6, 6, 26 } do
				local p = toWorld(street, -(halfW + sw * 0.55), along)
				local rolePref: Archetypes.Role = if along == -14
					then "parent"
					elseif along == -6 then "elder"
					else "pupil"
				table.insert(talkSpots, {
					posM = p,
					dirM = Vector3.new(0, 0, 1),
					y = walkY,
					preferredRole = rolePref,
					inScene1 = true,
				})
			end
			-- 강남1길 동측 상가 보도(상인·주민·어르신 대화 + 상인 출입문 앞 활동)
			for _, along in { -44, -22, 0, 22, 46 } do
				local p = toWorld(street, halfW + sw * 0.62, along)
				local p2 = toWorld(street, halfW + sw * 0.62, along + 4.5)
				table.insert(shopPosts, {
					posM = p,
					patrolEndM = p2,
					facingM = Vector3.new(-1, 0, 0),
					y = walkY,
					inScene1 = true,
				})
				local spotRole: Archetypes.Role = if along == -22 or along == 22
					then "elder"
					else "parent"
				table.insert(talkSpots, {
					posM = toWorld(street, halfW + sw * 0.5, along + 9),
					dirM = Vector3.new(0, 0, 1),
					y = walkY,
					preferredRole = spotRole,
					inScene1 = true,
				})
			end
		elseif name == "SouthLane" or name == "SchoolNorth" then
			for _, along in { -30, 0, 30 } do
				local p = toWorld(street, halfW + sw * 0.55, along)
				table.insert(talkSpots, {
					posM = p,
					dirM = Vector3.new(1, 0, 0),
					y = walkY,
					preferredRole = if along == 0 then "elder" else "parent",
					inScene1 = inScene1(p),
				})
			end
		end
	end

	-- 2. 전 구역 도로(RoadNetwork) 길가장자리 보행로(정하동 전역 확장)
	local netAdded = 0
	for ri, road in RoadNetwork do
		if netAdded >= 32 then
			break
		end
		local center: { Vector3 } = {}
		for _, p in road.points do
			table.insert(center, Vector3.new(p[1], 0, p[2]))
		end
		if #center >= 2 then
			local side = if ri % 2 == 0 then 1 else -1
			local offPts: { Vector3 } = {}
			local off = road.width * 0.5 + 0.65
			for i, pt in center do
				local d = if i < #center then center[i + 1] - pt else pt - center[i - 1]
				local flatD = Vector3.new(d.X, 0, d.Z)
				local unit = if flatD.Magnitude > 1e-3 then flatD.Unit else Vector3.new(0, 0, 1)
				table.insert(offPts, pt + rightOf(unit) * (side * off))
			end
			local tr = buildTrack(string.format("Net_%d", ri), offPts, 0.06)
			if tr and tr.total >= 25 then
				table.insert(tracks, tr)
				netAdded += 1
			end
		end
	end

	return {
		tracks = tracks,
		crossings = crossings,
		talkSpots = talkSpots,
		shopPosts = shopPosts,
	}
end

return Planner
