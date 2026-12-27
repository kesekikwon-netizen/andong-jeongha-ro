--!strict
-- 좀비가 다닐 수 있는 땅을 2 m 칸으로 나눈 지도. 건물·담·차를 피해 골목으로 다니게 한다.
-- flow() 는 플레이어들이 선 칸에서 바깥으로 거리를 매기고, step() 은 가까워지는 이웃 칸을 준다.

local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Rules = require(game:GetService("ReplicatedStorage").Shared.Night.Rules)

local SPM = Config.StudsPerMeter
local CELL = 2 * SPM
local X0, Z0 = -300 * SPM, -420 * SPM
local NX, NZ = 480, 440
local BUDGET = 0.004 -- 한 프레임에 쓰는 시간(초)
local BASE = 1024

local WalkGrid = {}

local height: { number } = table.create(NX * NZ, -1e9) -- -1e9 = 못 다님
local seen: { number } = table.create(NX * NZ, 0)
local gen = 0
WalkGrid.ready = false
WalkGrid.open = {} :: { number }

local rayParams = RaycastParams.new()
rayParams.RespectCanCollide = true
local boxParams = OverlapParams.new()
boxParams.RespectCanCollide = true
boxParams.MaxParts = 1

function WalkGrid.index(p: Vector3): number?
	local ix, iz = (p.X - X0) // CELL, (p.Z - Z0) // CELL
	if ix < 1 or iz < 1 or ix >= NX - 1 or iz >= NZ - 1 then
		return nil
	end
	return iz * NX + ix + 1
end

function WalkGrid.center(i: number): Vector3
	local ix, iz = (i - 1) % NX, (i - 1) // NX
	return Vector3.new(X0 + (ix + 0.5) * CELL, height[i], Z0 + (iz + 0.5) * CELL)
end

function WalkGrid.walkable(i: number?): boolean
	return i ~= nil and height[i] > -1e8
end

local function survey(i: number)
	local ix, iz = (i - 1) % NX, (i - 1) // NX
	local x, z = X0 + (ix + 0.5) * CELL, Z0 + (iz + 0.5) * CELL
	local hit =
		workspace:Raycast(Vector3.new(x, 2.4 * SPM, z), Vector3.new(0, -4 * SPM, 0), rayParams)
	if not hit or hit.Position.Y > 0.9 * SPM or hit.Position.Y < -1.2 * SPM then
		return
	end
	local y = hit.Position.Y
	local at = Vector3.new(x, y, z)
	if Rules.isSafe(at, 1.05) then
		return
	end
	-- 지붕 밑(실내)은 피난처로 남긴다
	if
		workspace:Raycast(at + Vector3.new(0, 1.6 * SPM, 0), Vector3.new(0, 9 * SPM, 0), rayParams)
	then
		return
	end
	local box = CFrame.new(x, y + 1.15 * SPM, z)
	if #workspace:GetPartBoundsInBox(box, Vector3.new(1.3, 1.5, 1.3) * SPM, boxParams) > 0 then
		return
	end
	height[i] = y
	table.insert(WalkGrid.open, i)
end

function WalkGrid.build()
	-- 낮은 중앙분리대는 좀비가 넘어 다닌다
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	local median = district and district:FindFirstChild("ChunghyoMedian")
	if median then
		rayParams.FilterDescendantsInstances = { median }
		boxParams.FilterDescendantsInstances = { median }
	end
	local t = os.clock()
	for i = 1, NX * NZ do
		survey(i)
		if os.clock() - t > BUDGET then
			RunService.Heartbeat:Wait()
			t = os.clock()
		end
	end
	WalkGrid.ready = true
end

local NEAR4 = { 1, -1, NX, -NX }

-- 여러 출발점에서 함께 퍼지는 너비 우선 탐색
function WalkGrid.flow(sources: { number }, maxSteps: number, maxCells: number)
	gen += 1
	local base = gen * BASE
	local queue, tail = {}, 0
	for _, i in sources do
		if seen[i] < base then
			seen[i] = base
			tail += 1
			queue[tail] = i
		end
	end
	local head = 1
	while head <= tail and tail < maxCells do
		local i = queue[head]
		head += 1
		local d = seen[i] + 1
		if d - base >= maxSteps then
			break
		end
		local h = height[i]
		for _, off in NEAR4 do
			local j = i + off
			local hj = height[j]
			if
				hj
				and hj > -1e8
				and seen[j] < base
				and (h < -1e8 or math.abs(hj - h) < 0.7 * SPM)
			then
				seen[j] = d
				tail += 1
				queue[tail] = j
			end
		end
	end
end

function WalkGrid.distance(i: number?): number?
	if not i then
		return nil
	end
	local d = seen[i] - gen * BASE
	return if d >= 0 and gen > 0 then d else nil
end

-- 플레이어 쪽으로 한 칸 가까운 이웃(대각선은 양옆이 모두 열려 있을 때만)
function WalkGrid.step(i: number): number?
	local best, bestD = nil, WalkGrid.distance(i)
	if not bestD then
		return nil
	end
	for _, off in NEAR4 do
		local d = WalkGrid.distance(i + off)
		if d and d < bestD then
			best, bestD = i + off, d
		end
	end
	for _, sx in { 1, -1 } do
		for _, sz in { NX, -NX } do
			local d = WalkGrid.distance(i + sx + sz)
			if d and d < bestD and height[i + sx] > -1e8 and height[i + sz] > -1e8 then
				best, bestD = i + sx + sz, d
			end
		end
	end
	return best
end

-- 가까운 열린 칸(지붕 위나 칸 경계에 선 플레이어용)
function WalkGrid.nearest(p: Vector3): number?
	local i = WalkGrid.index(p)
	if not i or WalkGrid.walkable(i) then
		return i
	end
	for r = 1, 5 do
		for dx = -r, r do
			for dz = -r, r do
				if math.max(math.abs(dx), math.abs(dz)) == r then
					local j = i + dx + dz * NX
					if height[j] and height[j] > -1e8 then
						return j
					end
				end
			end
		end
	end
	return nil
end

return WalkGrid
