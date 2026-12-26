--!strict
-- 파사드 정규화 (Cycle 1 / 성영).
-- 상가 외관 감사에서 확인된 층수·파사드 불일치를 후처리로 되돌린다.
--
-- 원칙:
-- - 실측(로드뷰 관측)은 기록값(이 테이블)이 SSoT다. 기존 키트/데이터 파일은 수정하지 않고,
--   여기서 record 사본을 정규화해 다시 짓거나(buildFromRecord), 모델 어트리뷰트에만 흔적을 남긴다.
-- - 확인되지 않은 건물의 층수는 "관측 근거 없음"이므로 덮어쓰지 않고 기록한다.
--
-- 키: VWorldBlocks / Blocks 의 record.id (건물 주소가 아닌 id 로 조회한다).
-- floorsOverride: 로드뷰에서 직접 센 층수. facade: 정면이 향하는 실제 방향(키트 축 보정용 힌트).
-- canopy: 1층 출입문 캐노피(빗물받이) 부속을 붙일지 여부.

export type RecordOverride = {
	-- 로드뷰에서 직접 센 층수(확정). nil 이면 층수를 건드리지 않는다.
	floorsOverride: number?,
	-- 파사드 방향 보정: 키트가 남북(south/north)으로만 짓는 축 오류를 잡는 힌트.
	facing: "south" | "north"?,
	-- 1층 전면 캐노피 부속 attach 허용.
	canopy: boolean?,
	-- 관측 근거(panoId 등). 기록용.
	evidence: string?,
}

-- ── 상가 외관 감사(2026-10 ~ 11, 강남1길·강남6길·정하동) 확인분 ──
-- 근거: data/observations/zones/*.json 대조. zone 관측 floors ≠ VWorldBlocks floors 인 건물.
-- (강남1길 67: 2→3, 강남1길 101: 3→4, 강남6길 10: 1→3, 강남1길 88-17: 1→2 등)
-- zone 이름은 주소 문자열이라 주소 → id 역색인을 아래 ADDRESS_TO_ID 에 둔다.
local OVERRIDES: { [string]: RecordOverride } = {
	-- 강남1길 55~77 (zone1_gangnam1gil)
	["vw-059-000001"] = { floorsOverride = 3, evidence = "zone1_gangnam1gil.json:강남1길67" },
	["vw-067-015855"] = { floorsOverride = 4, evidence = "zone1_gangnam1gil.json:강남1길101" },
	["vw-162-098602"] = { floorsOverride = 3, evidence = "zone_gangnam6.json:강남6길10" },
	["vw-316-003180"] = { floorsOverride = 2, evidence = "zone_south88.json:강남1길88-17" },
}

-- 주소 문자열(VWorldBlocks.name / RoadviewShops 키) → record.id 역색인.
-- 감사 기록이 주소로 남아 있어도 id 로 조회할 수 있게 한다.
local ADDRESS_TO_ID: { [string]: string } = {
	["강남1길 67"] = "vw-059-000001",
	["강남1길 101"] = "vw-067-015855",
	["강남6길 10"] = "vw-162-098602",
	["강남1길 88-17"] = "vw-316-003180",
}

local FacadeOrienter = {}

local Config = require(script.Parent.Parent.Parent.Config)
local SPM = Config.StudsPerMeter

-- record(id/name)로 오버라이드를 찾는다. id 우선, 없으면 주소 이름으로 재조회.
function FacadeOrienter.overrideFor(record: any): RecordOverride?
	local id = if type(record) == "table" then tostring(record.id or "") else tostring(record)
	if id ~= "" then
		local byId = OVERRIDES[id]
		if byId then
			return byId
		end
	end
	local name = if type(record) == "table" then tostring(record.name or "") else ""
	if name ~= "" then
		local id2 = ADDRESS_TO_ID[name]
		if id2 then
			return OVERRIDES[id2]
		end
	end
	return nil
end

-- record 하나를 정규화한다. 원본 테이블을 수정하지 않고 얕은 사본을 돌려준다.
-- 반환: (정규화된 record 사본, 적용된 override). 적용 대상이 없으면 (원본, nil).
function FacadeOrienter.normalizeRecord(record: any): (any, RecordOverride?)
	local o = FacadeOrienter.overrideFor(record)
	if o == nil then
		return record, nil
	end
	-- params 를 포함한 1단계 사본. params 도 덮어쓰므로 함께 복사한다.
	local copy: any = table.clone(record :: any)
	if type(copy.params) == "table" then
		copy.params = table.clone(copy.params)
	end
	if o.floorsOverride ~= nil and copy.params then
		copy.params.floors = o.floorsOverride
	end
	if o.facing ~= nil then
		copy.params.facing = o.facing
	end
	return copy, o
end

-- 빌드 후처리: 이미 지어진 모델에 층수 기록 + 캐노피 부속을 붙인다.
-- Builder.buildOne 이 끝난 뒤 폴더 단위로 호출한다(메인 배선 포인트).
-- 규칙: 좌표·치수를 바꾸지 않고 파트만 덧붙인다. 이미 붙어 있으면 건너뛴다.
function FacadeOrienter.attachCanopyDetails(model: Model, record: any): number
	local o = FacadeOrienter.overrideFor(record)
	if o == nil then
		return 0
	end
	local added = 0
	-- 층수 정정 기록(감사 추적용 어트리뷰트).
	if o.floorsOverride ~= nil then
		model:SetAttribute("facadeFloorsOverride", o.floorsOverride)
		model:SetAttribute("facadeEvidence", o.evidence)
	end
	if o.canopy == false then
		return 0
	end

	-- 1층 출입문 캐노피: 기존 Awning 이 있는 상가에는 덧대지 않는다(중복 방지).
	if model:FindFirstChild("Awning", true) or model:FindFirstChild("Canopy", true) then
		return added
	end
	-- 지면 위 2.6m, 정면(+Z 남향 기준)에 얇은 캐노피 판 하나.
	-- BoundingBox 기반이라 회전된 모델(applyRotation 후)에도 안전하다.
	local cf, size = model:GetBoundingBox()
	if size.X <= 0 or size.Z <= 0 then
		return added
	end
	local canopyW = math.min(size.X * 0.6, 3.2 * SPM)
	local canopyD = math.min(size.Z * 0.35, 1.4 * SPM)
	local canopy = Instance.new("Part")
	canopy.Name = "FacadeCanopy"
	canopy.Anchored = true
	canopy.CanCollide = false
	canopy.Size = Vector3.new(canopyW, 0.12 * SPM, canopyD)
	canopy.CFrame = cf * CFrame.new(0, 2.6 * SPM - cf.Position.Y, size.Z / 2 + canopyD / 2)
	canopy.Color = Color3.fromRGB(96, 102, 110)
	canopy.Material = Enum.Material.Metal
	canopy.Parent = model
	added += 1
	return added
end

-- 주소 → id 역색인 조회(감사 보고용).
function FacadeOrienter.idForAddress(address: string): string?
	return ADDRESS_TO_ID[address]
end

-- 감사 카운트(테스트용): 오버라이드 테이블 크기.
function FacadeOrienter.count(): number
	local n = 0
	for _ in OVERRIDES do
		n += 1
	end
	return n
end

return FacadeOrienter
