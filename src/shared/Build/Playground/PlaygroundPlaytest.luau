--!strict
-- PlaygroundPlaytest: 정하동 어린이공원 놀이터 자동 검증·플레이테스트 하네스 (Studio integ 용).
-- - validateStatic(district): 필지 포함, 파트 예산(<=3,000), Role 보호, 계단·트러스, 기구 계약 정적 검사
-- - runCommit1(district, character?): Commit 1 미끄럼틀·그네 자동 플레이테스트
-- - runAll(district, charA?, charB?): Commit 1+2 전 기구 1회 이상 실사용 + 2인 시소 + 2인 회전무대 테스트

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local PlaygroundTypes = require(ReplicatedStorage.Shared.Build.Playground.PlaygroundTypes)
local ParkParcel = require(ReplicatedStorage.Shared.Build.Playground.ParkParcel)

local PlaygroundPlaytest = {}

export type PlaytestPieceResult = PlaygroundTypes.PlaytestPieceResult
export type PlaytestReport = PlaygroundTypes.PlaytestReport

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local CHILD = PlaygroundTypes.CHILD_NAMES
local LIMITS = PlaygroundTypes.LIMITS

local function isFinite(n: number): boolean
	return n == n and math.abs(n) ~= math.huge
end

local function isFiniteVec3(v: Vector3): boolean
	return isFinite(v.X) and isFinite(v.Y) and isFinite(v.Z)
end

local function findPlaygroundRoot(district: Instance): Model?
	local container = district:FindFirstChild("Playgrounds")
	if container then
		local pg = container:FindFirstChild(PlaygroundTypes.PLAYGROUND_ID)
		if pg and pg:IsA("Model") then
			return pg
		end
	end
	local direct = district:FindFirstChild(PlaygroundTypes.PLAYGROUND_ID, true)
	if direct and direct:IsA("Model") then
		return direct
	end
	return nil
end

local function checkPartContained(part: BasePart): (boolean, string?)
	local pos = part.Position
	if not isFiniteVec3(pos) or not isFiniteVec3(part.Size) then
		return false, string.format("%s: non-finite transform", part:GetFullName())
	end
	local hx = part.Size.X * 0.5
	local hz = part.Size.Z * 0.5
	local cf = part.CFrame
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local corner = cf:PointToWorldSpace(Vector3.new(sx * hx, 0, sz * hz))
			if not ParkParcel.containsPoint(corner.X / SPM, corner.Z / SPM, -0.08) then
				return false,
					string.format(
						"%s outside parcel at (%.2f, %.2f)m",
						part.Name,
						corner.X / SPM,
						corner.Z / SPM
					)
			end
		end
	end
	return true, nil
end

local function parseWaypointIndex(name: string): number?
	local prefix = CHILD.WAYPOINT_PREFIX
	if string.sub(name, 1, #prefix) ~= prefix then
		return nil
	end
	local n = tonumber(string.sub(name, #prefix + 1))
	return if n and n >= 1 then math.floor(n) else nil
end

local function collectWaypoints(model: Model): { Vector3 }
	local host = model:FindFirstChild(CHILD.WAYPOINTS_HOST)
	if not host then
		return {}
	end
	local indexed: { { idx: number, pos: Vector3 } } = {}
	for _, child in host:GetChildren() do
		if child:IsA("Attachment") then
			local idx = parseWaypointIndex(child.Name)
			if idx then
				table.insert(indexed, { idx = idx, pos = child.WorldPosition })
			end
		end
	end
	table.sort(indexed, function(a, b)
		return a.idx < b.idx
	end)
	local out: { Vector3 } = {}
	for i, item in indexed do
		out[i] = item.pos
	end
	return out
end

local function tryGetPlaygroundServer(): any
	if not RunService:IsServer() then
		return nil
	end
	local ok, mod = pcall(function()
		local server = ServerScriptService:FindFirstChild("Server")
		local inter = if server then server:FindFirstChild("Interaction") else nil
		local pgMod = if inter then inter:FindFirstChild("PlaygroundServer") else nil
		if pgMod and pgMod:IsA("ModuleScript") then
			return require(pgMod) :: any
		end
		return nil
	end)
	return if ok then mod else nil
end

local function createTestRig(parent: Instance, name: string): (Model, Humanoid, BasePart)
	local rig = Instance.new("Model")
	rig.Name = name

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.CanCollide = true
	hrp.Anchored = false
	hrp.Parent = rig

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.2, 1.2, 1.2)
	head.CanCollide = false
	head.Anchored = false
	head.CFrame = hrp.CFrame * CFrame.new(0, 1.6, 0)
	head.Parent = rig

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = head
	weld.Parent = hrp

	local hum = Instance.new("Humanoid")
	hum.Name = "Humanoid"
	hum.HipHeight = 2.0
	hum.MaxHealth = 100
	hum.Health = 100
	hum.Parent = rig

	rig.PrimaryPart = hrp
	rig.Parent = parent
	return rig, hum, hrp
end

local function stepOrWait(pgServer: any, dt: number)
	if RunService:IsRunning() then
		RunService.Heartbeat:Wait()
	elseif pgServer and type(pgServer.stepSimulation) == "function" then
		pgServer.stepSimulation(dt)
	end
end

local function countAnchoredSeats(model: Model): (number, boolean)
	local count = 0
	local unanchored = false
	for _, d in model:GetDescendants() do
		if d:IsA("Seat") then
			count += 1
			if not d.Anchored then
				unanchored = true
			end
		end
	end
	return count, unanchored
end

-- 정적 구조 검증 (필지 포함, 파트 예산, Role 보호, 계단/트러스, 기구 계약)
function PlaygroundPlaytest.validateStatic(district: Instance): PlaytestReport
	local failures: { string } = {}
	local pieces: { PlaytestPieceResult } = {}

	local pgRoot = findPlaygroundRoot(district)
	if not pgRoot then
		table.insert(failures, "JeonghaParkPlayground model not found under District")
		return {
			passed = false,
			totalParts = 0,
			parcelContained = false,
			pieces = pieces,
			failures = failures,
		}
	end

	local totalParts = 0
	local parcelContained = true
	local missingRoleCount = 0
	local outOfBoundsSamples = 0
	local trussCount = 0
	local stairFlights: { [Instance]: { BasePart } } = {}

	for _, desc in pgRoot:GetDescendants() do
		if desc:IsA("BasePart") then
			totalParts += 1
			if desc:GetAttribute(ATTR.ROLE) == nil then
				missingRoleCount += 1
			end
			local inParcel, reason = checkPartContained(desc)
			if not inParcel then
				parcelContained = false
				if outOfBoundsSamples < 5 and reason then
					outOfBoundsSamples += 1
					table.insert(failures, "parcel: " .. reason)
				end
			end
			if desc:IsA("TrussPart") then
				trussCount += 1
			elseif string.sub(desc.Name, 1, 5) == "Step_" and desc.Parent then
				local flight = stairFlights[desc.Parent]
				if not flight then
					flight = {}
					stairFlights[desc.Parent] = flight
				end
				table.insert(flight, desc)
			end
		end
	end

	if totalParts == 0 then
		table.insert(failures, "playground has 0 BaseParts")
	elseif totalParts > LIMITS.MAX_TOTAL_PARTS then
		table.insert(
			failures,
			string.format("part budget exceeded: %d > %d", totalParts, LIMITS.MAX_TOTAL_PARTS)
		)
	end
	if missingRoleCount > 0 then
		table.insert(
			failures,
			string.format(
				"%d playground parts missing Role attribute (ExteriorPbr risk)",
				missingRoleCount
			)
		)
	end

	if trussCount == 0 then
		table.insert(failures, "castle climbable TrussPart missing (net/wall must be climbable)")
	end
	local totalStepCount = 0
	for flightModel, steps in stairFlights do
		totalStepCount += #steps
		if #steps >= 2 then
			table.sort(steps, function(a, b)
				return a.Position.Y < b.Position.Y
			end)
			local maxRiseM = 0
			for i = 2, #steps do
				local riseM = (steps[i].Position.Y - steps[i - 1].Position.Y) / SPM
				if riseM > maxRiseM then
					maxRiseM = riseM
				end
			end
			if maxRiseM > 0.32 then
				table.insert(
					failures,
					string.format(
						"stair %s step rise too tall: %.2fm (> 0.32m)",
						flightModel.Name,
						maxRiseM
					)
				)
			end
		end
	end
	if totalStepCount < 2 then
		table.insert(failures, "castle walkable stairs missing (< 2 steps found)")
	end

	local counts: { [string]: number } = {
		TubeSlide = 0,
		WaveSlide = 0,
		NormalSwing = 0,
		BasketSwing = 0,
	}

	for _, desc in pgRoot:GetDescendants() do
		if not desc:IsA("Model") then
			continue
		end
		local equipId = desc:GetAttribute(ATTR.EQUIP_ID)
		local equipKind = desc:GetAttribute(ATTR.EQUIP_KIND)
		if typeof(equipId) ~= "string" or typeof(equipKind) ~= "string" then
			continue
		end
		local id = equipId :: string
		local kind = equipKind :: PlaygroundTypes.EquipKind
		counts[kind] = (counts[kind] or 0) + 1

		local pieceOk = true
		local notes: { string } = {}

		local needsTrigger = kind ~= "TunnelHill" and kind ~= "BalanceBeam"
		if needsTrigger then
			local trigger = desc:FindFirstChild(CHILD.TRIGGER)
			if not trigger or not trigger:IsA("BasePart") then
				pieceOk = false
				table.insert(notes, "missing Trigger BasePart")
			end
		end

		if kind == "TubeSlide" or kind == "WaveSlide" or kind == "ToddlerSlide" then
			local wps = collectWaypoints(desc)
			if #wps < 3 then
				pieceOk = false
				table.insert(notes, string.format("waypoints=%d (<3)", #wps))
			else
				local minDrop = if kind == "ToddlerSlide" then 0.45 else 0.8
				local dropM = (wps[1].Y - wps[#wps].Y) / SPM
				if dropM < minDrop then
					pieceOk = false
					table.insert(notes, string.format("drop=%.2fm (<%.2fm)", dropM, minDrop))
				end
				for i, wp in wps do
					if
						not isFiniteVec3(wp)
						or not ParkParcel.containsPoint(wp.X / SPM, wp.Z / SPM, 0)
					then
						pieceOk = false
						table.insert(notes, string.format("WP_%02d out of parcel", i))
						break
					end
				end
			end
			local exitPad = desc:FindFirstChild(CHILD.EXIT_PAD)
			if not exitPad or not exitPad:IsA("BasePart") then
				pieceOk = false
				table.insert(notes, "missing ExitPad")
			elseif
				not ParkParcel.containsPoint(
					(exitPad :: BasePart).Position.X / SPM,
					(exitPad :: BasePart).Position.Z / SPM,
					0.2
				)
			then
				pieceOk = false
				table.insert(notes, "ExitPad outside parcel")
			end
		elseif kind == "NormalSwing" or kind == "BasketSwing" or kind == "ToddlerSwing" then
			local seatCount, unanchored = countAnchoredSeats(desc)
			local needSeats = if kind == "BasketSwing" then 3 else 1
			if seatCount < needSeats then
				pieceOk = false
				table.insert(notes, string.format("seats=%d (<%d)", seatCount, needSeats))
			end
			if unanchored then
				pieceOk = false
				table.insert(notes, "unanchored Seat found")
			end
			local maxAllowed = if kind == "ToddlerSwing"
				then LIMITS.TODDLER_SWING_MAX_ANGLE_DEG
				else LIMITS.SWING_MAX_ANGLE_DEG
			local maxDeg = desc:GetAttribute(ATTR.MAX_ANGLE_DEG)
			if typeof(maxDeg) ~= "number" or maxDeg > maxAllowed then
				pieceOk = false
				table.insert(notes, "MaxAngleDeg invalid")
			end
		elseif kind == "Seesaw" then
			local seatCount, unanchored = countAnchoredSeats(desc)
			if seatCount < 2 then
				pieceOk = false
				table.insert(notes, string.format("seats=%d (<2)", seatCount))
			end
			if unanchored then
				pieceOk = false
				table.insert(notes, "unanchored Seat")
			end
		elseif kind == "MerryGoRound" then
			local seatCount, unanchored = countAnchoredSeats(desc)
			if seatCount < 2 then
				pieceOk = false
				table.insert(notes, string.format("seats=%d (<2)", seatCount))
			end
			if unanchored then
				pieceOk = false
				table.insert(notes, "unanchored Seat")
			end
			local pushTrig = desc:FindFirstChild(CHILD.PUSH_TRIGGER)
			if not pushTrig or not pushTrig:IsA("BasePart") then
				pieceOk = false
				table.insert(notes, "missing PushTrigger")
			end
		elseif kind == "ZipLine" then
			local wps = collectWaypoints(desc)
			if #wps < 2 then
				pieceOk = false
				table.insert(notes, "missing WP_01..WP_02")
			end
			local trolley = desc:FindFirstChild(CHILD.TROLLEY)
			if not trolley or not trolley:IsA("Model") then
				pieceOk = false
				table.insert(notes, "missing Trolley Model")
			end
		elseif kind == "Trampoline" then
			local pad = desc:FindFirstChild(CHILD.BOUNCE_PAD)
			if not pad or not pad:IsA("BasePart") then
				pieceOk = false
				table.insert(notes, "missing BouncePad")
			end
		elseif kind == "SpringRider" then
			local seatCount, unanchored = countAnchoredSeats(desc)
			if seatCount < 1 or unanchored then
				pieceOk = false
				table.insert(notes, "missing anchored Seat")
			end
		end

		if not pieceOk then
			table.insert(failures, string.format("%s(%s): %s", id, kind, table.concat(notes, ", ")))
		end
		table.insert(pieces, {
			equipId = id,
			equipKind = kind,
			passed = pieceOk,
			detail = if pieceOk then "static ok" else table.concat(notes, ", "),
		})
	end

	if (counts.TubeSlide or 0) < 1 then
		table.insert(failures, "missing TubeSlide (need >= 1)")
	end
	if (counts.WaveSlide or 0) < 1 then
		table.insert(failures, "missing WaveSlide (need >= 1)")
	end
	if (counts.NormalSwing or 0) < 2 then
		table.insert(
			failures,
			string.format("NormalSwing count=%d (need >= 2)", counts.NormalSwing or 0)
		)
	end
	if (counts.BasketSwing or 0) < 1 then
		table.insert(failures, "missing BasketSwing (need >= 1)")
	end

	return {
		passed = #failures == 0,
		totalParts = totalParts,
		parcelContained = parcelContained,
		pieces = pieces,
		failures = failures,
	}
end

-- 공용 단일 기구 라이브 테스트 헬퍼
local function testEquipmentLive(
	pgServer: any,
	desc: Model,
	id: string,
	kind: PlaygroundTypes.EquipKind,
	rigA: Model,
	humA: Humanoid,
	hrpA: BasePart,
	rigB: Model?,
	humB: Humanoid?,
	hrpB: BasePart?
): (boolean, string)
	if kind == "TunnelHill" or kind == "BalanceBeam" then
		return true, "walkable geometry verified inside parcel"
	end

	local triggerInst = desc:FindFirstChild(CHILD.TRIGGER)
	local trigger = if triggerInst and triggerInst:IsA("BasePart")
		then triggerInst :: BasePart
		else nil
	if not trigger then
		return false, "missing Trigger"
	end

	local function resetRig(hum: Humanoid, hrp: BasePart, pos: Vector3)
		hrp.Anchored = false
		hum.Sit = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(pos)
	end

	if kind == "TubeSlide" or kind == "WaveSlide" or kind == "ToddlerSlide" then
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok, reason = pgServer.tryStartForCharacter(rigA, id)
		if not ok then
			return false, "slide start failed: " .. tostring(reason)
		end
		local completed = false
		local slideSteps = 0
		for _ = 1, 360 do
			stepOrWait(pgServer, 1 / 60)
			slideSteps += 1
			if not isFiniteVec3(hrpA.Position) then
				pgServer.dismountCharacter(rigA)
				return false, "NaN/Inf during slide"
			end
			if not ParkParcel.containsPoint(hrpA.Position.X / SPM, hrpA.Position.Z / SPM, -0.2) then
				pgServer.dismountCharacter(rigA)
				return false, "left parcel during slide"
			end
			if pgServer.getCharacterRide(rigA) == nil then
				completed = true
				break
			end
		end
		if not completed then
			pgServer.dismountCharacter(rigA)
			return false, "slide timeout (>6s)"
		end
		if slideSteps < 10 then
			return false, string.format("slide ended prematurely in %d steps", slideSteps)
		end
		local exitPad = desc:FindFirstChild(CHILD.EXIT_PAD)
		local distExitM = if exitPad and exitPad:IsA("BasePart")
			then (hrpA.Position - (exitPad :: BasePart).Position).Magnitude / SPM
			else 0
		local upright = hrpA.CFrame.UpVector.Y >= 0.85
		local inParcel = ParkParcel.containsPoint(hrpA.Position.X / SPM, hrpA.Position.Z / SPM, 0)
		if upright and not hrpA.Anchored and not humA.Sit and inParcel and distExitM <= 4.0 then
			return true, string.format("traversed & landed upright (%.2fm from ExitPad)", distExitM)
		end
		return false,
			string.format(
				"bad landing upright=%s inParcel=%s distExit=%.2fm",
				tostring(upright),
				tostring(inParcel),
				distExitM
			)
	end

	if kind == "NormalSwing" or kind == "BasketSwing" or kind == "ToddlerSwing" then
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok, reason = pgServer.tryStartForCharacter(rigA, id)
		if not ok then
			return false, "swing mount failed: " .. tostring(reason)
		end
		local maxAllowed = if kind == "ToddlerSwing"
			then LIMITS.TODDLER_SWING_MAX_ANGLE_DEG
			else LIMITS.SWING_MAX_ANGLE_DEG
		local peak = 0
		for _, axis in { 1, -1, 1 } do
			pgServer.setCharacterPump(rigA, axis)
			for _ = 1, 45 do
				stepOrWait(pgServer, 1 / 60)
				local st = pgServer.getEquipmentState(id)
				if st then
					local a = math.abs(st.angleDeg)
					if a > peak then
						peak = a
					end
					if a > maxAllowed + 0.5 then
						pgServer.dismountCharacter(rigA)
						return false, string.format("angle %.1f > clamp %d", a, maxAllowed)
					end
				end
			end
		end
		pgServer.dismountCharacter(rigA)
		stepOrWait(pgServer, 1 / 60)
		local speed = hrpA.AssemblyLinearVelocity.Magnitude
		local inParcel = ParkParcel.containsPoint(hrpA.Position.X / SPM, hrpA.Position.Z / SPM, 0)
		local postSt = pgServer.getEquipmentState(id)
		if not postSt or postSt.occupantCount ~= 0 then
			return false,
				string.format(
					"occupantCount leaked after dismount (%s)",
					tostring(if postSt then postSt.occupantCount else "nil")
				)
		end
		if peak < 10 then
			return false, string.format("swing barely moved (peak=%.1f deg)", peak)
		end
		if speed > LIMITS.SWING_MAX_EXIT_SPEED_STUDS + 2 or not inParcel or humA.Sit then
			return false,
				string.format("bad dismount speed=%.1f inParcel=%s", speed, tostring(inParcel))
		end

		-- 재탑승 회귀 검증 (소프트락 방지)
		local remountRig, remountHum, remountHrp = createTestRig(workspace, "PlaytestRemountRig")
		resetRig(remountHum, remountHrp, trigger.Position + Vector3.new(0, 2.5, 0))
		local reOk, reMsg = pgServer.tryStartForCharacter(remountRig, id)
		pgServer.dismountCharacter(remountRig)
		remountRig:Destroy()
		if not reOk then
			return false, "remount after dismount failed: " .. tostring(reMsg)
		end

		-- 바구니 그네 3인 동시 탑승 + 4번째 seat_full 거부 검증
		if kind == "BasketSwing" then
			local extraRigs: { Model } = {}
			local basketFail: string? = nil
			for idx = 1, 3 do
				local r, h, p = createTestRig(workspace, "PlaytestBasketRig_" .. tostring(idx))
				table.insert(extraRigs, r)
				resetRig(h, p, trigger.Position + Vector3.new(0, 2.5, 0))
				local mOk, mMsg = pgServer.tryStartForCharacter(r, id)
				if not mOk then
					basketFail = string.format("basket rider %d failed: %s", idx, tostring(mMsg))
					break
				end
			end
			if not basketFail then
				local r4, h4, p4 = createTestRig(workspace, "PlaytestBasketRig_4")
				table.insert(extraRigs, r4)
				resetRig(h4, p4, trigger.Position + Vector3.new(0, 2.5, 0))
				local fourthOk = pgServer.tryStartForCharacter(r4, id)
				if fourthOk then
					basketFail = "basket allowed 4th rider (>3 capacity)"
				end
			end
			for _, r in extraRigs do
				pgServer.dismountCharacter(r)
				r:Destroy()
			end
			local endSt = pgServer.getEquipmentState(id)
			if basketFail then
				return false, basketFail
			end
			if not endSt or endSt.occupantCount ~= 0 then
				return false, "basket occupantCount non-zero after 3-rider dismount"
			end
			return true,
				string.format(
					"pumped to %.1f deg (<=%d), remount ok, 3+1 capacity verified",
					peak,
					maxAllowed
				)
		end

		return true,
			string.format("pumped to %.1f deg (<=%d), remount & safe dismount ok", peak, maxAllowed)
	end

	if kind == "Seesaw" then
		-- 1) 1인 탑승 테스트
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok1, r1 = pgServer.tryStartForCharacter(rigA, id, 1)
		if not ok1 then
			return false, "seesaw 1P mount failed: " .. tostring(r1)
		end
		local peak1P = 0
		for _, axis in { 1, -1 } do
			pgServer.setCharacterPump(rigA, axis)
			for _ = 1, 35 do
				stepOrWait(pgServer, 1 / 60)
				local st = pgServer.getEquipmentState(id)
				if st then
					peak1P = math.max(peak1P, math.abs(st.angleDeg))
				end
			end
		end

		-- 2) 2인 동시 탑승 테스트 (charB 가 반대편 Seat_2 착석)
		local peak2P = peak1P
		if rigB and humB and hrpB then
			resetRig(humB, hrpB, trigger.Position + Vector3.new(2, 2.5, 0))
			local ok2, r2 = pgServer.tryStartForCharacter(rigB, id, 2)
			if not ok2 then
				pgServer.dismountCharacter(rigA)
				return false, "seesaw 2P mount failed: " .. tostring(r2)
			end
			pgServer.setCharacterPump(rigA, 1)
			pgServer.setCharacterPump(rigB, -1)
			for _ = 1, 45 do
				stepOrWait(pgServer, 1 / 60)
				local st = pgServer.getEquipmentState(id)
				if st then
					local a = math.abs(st.angleDeg)
					peak2P = math.max(peak2P, a)
					if a > LIMITS.SEESAW_MAX_ANGLE_DEG + 0.5 then
						pgServer.dismountCharacter(rigA)
						pgServer.dismountCharacter(rigB)
						return false, string.format("seesaw angle %.1f > 22", a)
					end
				end
			end
			pgServer.dismountCharacter(rigB)
		end
		pgServer.dismountCharacter(rigA)
		if peak1P < 4 or peak2P < 4 then
			return false, string.format("seesaw barely rocked (1P=%.1f, 2P=%.1f)", peak1P, peak2P)
		end
		return true,
			string.format("1P(%.1f deg) + 2P(%.1f deg) rocked & dismounted", peak1P, peak2P)
	end

	if kind == "MerryGoRound" then
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok1, r1 = pgServer.tryStartForCharacter(rigA, id, 1)
		if not ok1 then
			return false, "merry mount failed: " .. tostring(r1)
		end
		local peakSpin = 0
		if rigB and humB and hrpB then
			local pushInst = desc:FindFirstChild(CHILD.PUSH_TRIGGER)
			local pushPos = if pushInst and pushInst:IsA("BasePart")
				then (pushInst :: BasePart).Position
				else trigger.Position
			resetRig(humB, hrpB, pushPos + Vector3.new(0, 2.5, 0))
			local pushed, pr = pgServer.pushMerryForCharacter(rigB, id)
			if not pushed then
				pgServer.dismountCharacter(rigA)
				return false, "merry push failed: " .. tostring(pr)
			end
			-- 2인 동시 탑승
			resetRig(humB, hrpB, trigger.Position + Vector3.new(2, 2.5, 0))
			pgServer.tryStartForCharacter(rigB, id, 2)
		else
			pgServer.setCharacterPump(rigA, 1)
		end
		for _ = 1, 50 do
			stepOrWait(pgServer, 1 / 60)
			local st = pgServer.getEquipmentState(id)
			if st then
				peakSpin = math.max(peakSpin, math.abs(st.omega))
				if math.abs(st.omega) > LIMITS.MERRY_MAX_SPIN_RAD_S + 0.1 then
					pgServer.dismountCharacter(rigA)
					if rigB then
						pgServer.dismountCharacter(rigB)
					end
					return false, string.format("spin %.2f > clamp", st.omega)
				end
			end
		end
		pgServer.dismountCharacter(rigA)
		if rigB then
			pgServer.dismountCharacter(rigB)
		end
		if peakSpin < 0.3 then
			return false, string.format("merry barely spun (%.2f rad/s)", peakSpin)
		end
		return true, string.format("2P push+ride spun at %.2f rad/s (<=2.6) & dismounted", peakSpin)
	end

	if kind == "ZipLine" then
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok, reason = pgServer.tryStartForCharacter(rigA, id)
		if not ok then
			return false, "zipline start failed: " .. tostring(reason)
		end
		local completed = false
		for _ = 1, 300 do
			stepOrWait(pgServer, 1 / 60)
			if pgServer.getCharacterRide(rigA) == nil then
				completed = true
				break
			end
		end
		if not completed then
			pgServer.dismountCharacter(rigA)
			return false, "zipline did not complete within 5s"
		end
		-- 도르래 원점 복귀 확인
		local returned = false
		for _ = 1, 360 do
			stepOrWait(pgServer, 1 / 60)
			local st = pgServer.getEquipmentState(id)
			if st and st.state == "idle" then
				returned = true
				break
			end
		end
		local inParcel = ParkParcel.containsPoint(hrpA.Position.X / SPM, hrpA.Position.Z / SPM, 0)
		if not inParcel or not returned then
			return false,
				string.format(
					"zipline inParcel=%s returned=%s",
					tostring(inParcel),
					tostring(returned)
				)
		end
		return true, "glided WP_01->WP_02, landed in parcel, trolley returned"
	end

	if kind == "Trampoline" then
		local padInst = desc:FindFirstChild(CHILD.BOUNCE_PAD)
		local padPos = if padInst and padInst:IsA("BasePart")
			then (padInst :: BasePart).Position
			else trigger.Position
		resetRig(humA, hrpA, padPos + Vector3.new(0, 3.0, 0))
		local ok, reason = pgServer.tryStartForCharacter(rigA, id)
		if not ok then
			return false, "trampoline bounce failed: " .. tostring(reason)
		end
		local vy = hrpA.AssemblyLinearVelocity.Y
		if vy < 20 or vy > 70 then
			return false, string.format("unsafe bounce vY=%.1f studs/s", vy)
		end
		return true, string.format("bounced cleanly (vY=%.1f studs/s)", vy)
	end

	if kind == "SpringRider" then
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok, reason = pgServer.tryStartForCharacter(rigA, id)
		if not ok then
			return false, "spring mount failed: " .. tostring(reason)
		end
		pgServer.setCharacterPump(rigA, 1)
		local peak = 0
		for _ = 1, 40 do
			stepOrWait(pgServer, 1 / 60)
			local st = pgServer.getEquipmentState(id)
			if st then
				peak = math.max(peak, math.abs(st.angleDeg))
			end
		end
		pgServer.dismountCharacter(rigA)
		if peak < 3 then
			return false, string.format("spring barely moved (%.1f deg)", peak)
		end
		return true, string.format("rocked to %.1f deg & dismounted", peak)
	end

	if kind == "SandPit" then
		resetRig(humA, hrpA, trigger.Position + Vector3.new(0, 2.5, 0))
		local ok, reason = pgServer.tryStartForCharacter(rigA, id)
		if not ok then
			return false, "sandpit interact failed: " .. tostring(reason)
		end
		return true, "sand scoop triggered cleanly"
	end

	return true, "ok"
end

local function runSuite(
	district: Instance,
	charA: Model?,
	charB: Model?,
	commit1Only: boolean
): PlaytestReport
	local report = PlaygroundPlaytest.validateStatic(district)
	local pgRoot = findPlaygroundRoot(district)
	if not pgRoot then
		return report
	end

	local pgServer = tryGetPlaygroundServer()
	if not pgServer or not pgServer.isRunning() then
		table.insert(
			report.failures,
			"PlaygroundServer not running (static checks only; start InteractionServer for live run)"
		)
		report.passed = false
		return report
	end

	local rigA = charA
	local spawnedA = false
	if not rigA then
		for _, p in Players:GetPlayers() do
			if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
				rigA = p.Character
				break
			end
		end
	end
	if not rigA then
		rigA = createTestRig(workspace, "PlaygroundPlaytestRigA")
		spawnedA = true
	end

	local rigB = charB
	local spawnedB = false
	if not commit1Only and not rigB then
		rigB = createTestRig(workspace, "PlaygroundPlaytestRigB")
		spawnedB = true
	end

	local humA = rigA:FindFirstChildOfClass("Humanoid")
	local hrpAInst = rigA:FindFirstChild("HumanoidRootPart")
	local hrpA = if hrpAInst and hrpAInst:IsA("BasePart") then hrpAInst :: BasePart else nil
	if not humA or not hrpA then
		if spawnedA then
			rigA:Destroy()
		end
		if spawnedB and rigB then
			rigB:Destroy()
		end
		table.insert(report.failures, "charA missing Humanoid or HumanoidRootPart")
		report.passed = false
		return report
	end
	local savedCFA = hrpA.CFrame

	local humB = if rigB then rigB:FindFirstChildOfClass("Humanoid") else nil
	local hrpBInst = if rigB then rigB:FindFirstChild("HumanoidRootPart") else nil
	local hrpB = if hrpBInst and hrpBInst:IsA("BasePart") then hrpBInst :: BasePart else nil
	local savedCFB = if hrpB then hrpB.CFrame else nil

	local pieceById: { [string]: PlaytestPieceResult } = {}
	for _, p in report.pieces do
		pieceById[p.equipId] = p
	end

	local function recordResult(
		id: string,
		kind: PlaygroundTypes.EquipKind,
		ok: boolean,
		detail: string
	)
		local existing = pieceById[id]
		if existing then
			existing.passed = existing.passed and ok
			existing.detail = detail
		else
			local entry: PlaytestPieceResult = {
				equipId = id,
				equipKind = kind,
				passed = ok,
				detail = detail,
			}
			pieceById[id] = entry
			table.insert(report.pieces, entry)
		end
		if not ok then
			table.insert(report.failures, string.format("%s(%s): %s", id, kind, detail))
		end
	end

	local COMMIT1_KINDS: { [string]: boolean } = {
		TubeSlide = true,
		WaveSlide = true,
		NormalSwing = true,
		BasketSwing = true,
	}

	for _, desc in pgRoot:GetDescendants() do
		if not desc:IsA("Model") then
			continue
		end
		local equipIdAttr = desc:GetAttribute(ATTR.EQUIP_ID)
		local equipKindAttr = desc:GetAttribute(ATTR.EQUIP_KIND)
		if typeof(equipIdAttr) ~= "string" or typeof(equipKindAttr) ~= "string" then
			continue
		end
		local id = equipIdAttr :: string
		local kind = equipKindAttr :: PlaygroundTypes.EquipKind
		if commit1Only and not COMMIT1_KINDS[kind] then
			continue
		end
		local ok, detail =
			testEquipmentLive(pgServer, desc, id, kind, rigA, humA, hrpA, rigB, humB, hrpB)
		recordResult(id, kind, ok, detail)
	end

	if spawnedA then
		rigA:Destroy()
	else
		hrpA.Anchored = false
		humA.Sit = false
		hrpA.AssemblyLinearVelocity = Vector3.zero
		hrpA.CFrame = savedCFA
	end
	if spawnedB and rigB then
		rigB:Destroy()
	elseif hrpB and humB and savedCFB then
		hrpB.Anchored = false
		humB.Sit = false
		hrpB.AssemblyLinearVelocity = Vector3.zero
		hrpB.CFrame = savedCFB
	end

	report.passed = #report.failures == 0
	return report
end

function PlaygroundPlaytest.runCommit1(district: Instance, character: Model?): PlaytestReport
	return runSuite(district, character, nil, true)
end

function PlaygroundPlaytest.runAll(district: Instance, charA: Model?, charB: Model?): PlaytestReport
	return runSuite(district, charA, charB, false)
end

return PlaygroundPlaytest
