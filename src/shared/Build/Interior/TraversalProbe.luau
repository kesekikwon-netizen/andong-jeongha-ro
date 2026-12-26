--!strict
-- TraversalProbe: 전 시설 출입구 통과 검증기.
-- Opening.markOpening이 기록한 월드 좌표(openingWorldCF), 아파트 로비(aptLobbyBuilt),
-- 학교 정문(gateOpened)을 전수 조사해 지나갈 수 있는지(폭 ≥0.9m, 높이 ≥2.0m, 충돌 파트 없음)를 검사한다.
--
-- audit(district): 전수 검사 → { total, pass, fail, misses = { {name, reason} } }
-- 관례 출력: "349 openings: 349 pass, 0 fail"

local Geometry = require(script.Parent.Parent.Geometry)

local TraversalProbe = {}

local MIN_W = 0.9 -- 최소 통로 폭(m)
local MIN_H = 2.0 -- 최소 통로 높이(m)

export type OpeningCheck = {
	name: string,
	reason: string?,
}

export type AuditResult = {
	total: number,
	pass: number,
	fail: number,
	misses: { OpeningCheck },
}

local function attrNum(m: Instance, key: string): number?
	local v = m:GetAttribute(key)
	return if type(v) == "number" then v :: number else nil
end

-- 개구부 영역에 충돌 파트가 없는지 월드 좌표에서 직접 검사한다.
local function probeClear(model: Model, worldCFrame: CFrame, w: number, h: number): boolean
	local spm = Geometry.m2s(1)
	local probe = Instance.new("Part")
	probe.Anchored = true
	probe.CanCollide = false
	probe.CanQuery = false
	probe.Transparency = 1
	probe.Size = Vector3.new(w * 0.8, h * 0.8, 1.2) * spm
	probe.CFrame = worldCFrame
	probe.Parent = workspace
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { model }
	local parts = workspace:GetPartsInPart(probe, overlap)
	probe:Destroy()
	for _, p in parts do
		if p:GetAttribute("DoorState") ~= nil or p:GetAttribute("DoorLeaf") == true then
			continue -- 문 잎은 제외(닫혀 있어도 열 수 있다)
		end
		if p.CanCollide then
			return false -- 개구부에 충돌 파트가 남아 있다
		end
	end
	return true
end

-- 개구부 1건을 검사해 결과에 반영한다.
local function check(result: AuditResult, m: Model, w: number, h: number, worldCF: CFrame?)
	result.total += 1
	if w < MIN_W or h < MIN_H then
		result.fail += 1
		if #result.misses < 10 then
			table.insert(
				result.misses,
				{ name = m.Name, reason = string.format("too-narrow %.2fm", w) }
			)
		end
		return
	end
	if not worldCF then
		result.fail += 1
		if #result.misses < 10 then
			table.insert(result.misses, { name = m.Name, reason = "no-probe-position" })
		end
		return
	end
	if probeClear(m, worldCF, w, h) then
		result.pass += 1
		return
	end
	result.fail += 1
	if #result.misses < 10 then
		table.insert(result.misses, { name = m.Name, reason = "blocked" })
	end
end

-- ── 공개 API ───────────────────────────────────────────────

-- district 전수 검사. 실패 목록은 최대 10건까지 이름과 이유를 담는다.
function TraversalProbe.audit(district: Folder): AuditResult
	local result: AuditResult = { total = 0, pass = 0, fail = 0, misses = {} }
	for _, child in district:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local m = child :: Model
		-- 1) 상가/학교/아파트 실내: Opening.markOpening이 월드 좌표를 기록한 개구부
		local cfAttr = m:GetAttribute("openingWorldCF")
		local wAttr = attrNum(m, "openingDoorW")
		local hAttr = attrNum(m, "openingDoorH")
		if typeof(cfAttr) == "CFrame" and wAttr and hAttr then
			check(result, m, wAttr :: number, hAttr :: number, cfAttr :: CFrame)
		elseif m:GetAttribute("aptLobbyBuilt") == true then
			-- 2) 아파트 로비 폴백: 출입구는 남측 외벽(모델 pivot +Z 전면), 폭 2.0m × 높이 2.4m
			local depth = attrNum(m, "kitDepth") or 9
			local spm = Geometry.m2s(1)
			local pivot = m:GetPivot()
			local pos = pivot.Position + pivot.LookVector * (depth / 2) * spm
			check(result, m, 2.0, 2.4, CFrame.new(pos.X, 1.2 * spm, pos.Z))
		end
		-- 3) 학교 정문: GateBar 중심(모델 pivot 기준), 폭 5.0m × 높이 2.2m
		if m:GetAttribute("gateOpened") == true then
			local spm = Geometry.m2s(1)
			local gateBar = m:FindFirstChild("GateBar", true)
			local gatePos = if gateBar and gateBar:IsA("BasePart")
				then (gateBar :: BasePart).Position
				else m:GetPivot().Position
			check(result, m, 5.0, 2.2, CFrame.new(gatePos.X, 1.1 * spm, gatePos.Z))
		end
	end
	return result
end

return TraversalProbe
