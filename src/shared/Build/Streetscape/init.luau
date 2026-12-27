--!strict
-- Streetscape: RoadNetwork 전 도로에 한국형 가로경관을 등급별(대로/2차로/골목)로 생성한다.
--
-- 사용(Builder 배선은 통합 담당이 한다 — docs/streetscape.md 참고):
--   local Streetscape = require(script.Parent.Streetscape)
--   local model, stats = Streetscape.build(folder, { seed = 20261216 })
--
-- 생성 순서 = 우선순위(파트 예산 maxParts 를 넘으면 뒤쪽부터 잘린다):
--   횡단보도 계획 → 보도/연석/경사로/측구 → 노면표시 → 전주·전선·가로등 → 가로수 → 소품·표지 → 담장·마당 →
--   지반 구획(Zones) → 노면 노후화
-- 같은 seed·같은 데이터·같은 월드면 항상 같은 결과(결정론). 파트마다 Attribute "Role".

local Util = require(script.Util)
local RoadIndex = require(script.RoadIndex)
local Clearance = require(script.Clearance)
local Markings = require(script.Markings)
local Sidewalks = require(script.Sidewalks)
local Utility = require(script.Utility)
local Trees = require(script.Trees)
local Props = require(script.Props)
local Walls = require(script.Walls)
local Ground = require(script.Ground)
local Wear = require(script.Wear)
local KoreanStreet = require(script.KoreanStreet)

local CollectionService = game:GetService("CollectionService")

local Streetscape = {}

Streetscape.VERSION = "2026-12-17-v2"
Streetscape.MODEL_NAME = "Streetscape"

export type Options = {
	seed: number?, -- 기본 20261216
	lod: string?, -- "auto"(기본) | "near" | "mid" | "far"
	focus: Vector3?, -- auto LOD 초점(m). 기본 원점(학교 정문)
	nearRadius: number?, -- 기본 300m
	midRadius: number?, -- 기본 520m
	maxParts: number?, -- 기본 60000
	features: { [string]: boolean }?, -- sidewalks/markings/utility/trees/props/korean/walls/ground/wear/overlay (기본 전부 true)
	lampsOnPoles: boolean?, -- 전주 보안등(기본 true). RoadNet.placeLights 를 계속 쓰면 false
	schoolStreets: (boolean | string)?, -- true = 학교 둘레도 전부 생성 / "overlay" = 비중복 층만 / false(기본) = 건너뜀
	schoolOverlayOnly: boolean?, -- schoolStreets = "overlay" 와 같음
	overlayLayers: { [string]: boolean }?, -- 오버레이 층 끄기: wear/manholes/drains/tactile/redCurb/flex/studs/trash = false
	session3: any?, -- false = 끔, 표 = KoreanStreet.SESSION3_DEFAULT 일부 덮어쓰기(xMin/xMax/zMin/zMax/text/redPavingXMax/park)
	microClutter: boolean?, -- 표지병·탄력봉·종량제 더미·이륜차(기본 true)
	parkedCars: boolean?, -- 주차 구획 차량(기본 true)
	parkedCarFill: number?, -- 구획 점유율 0~1(기본 0.45)
	audit: boolean?, -- Stage-0 자체 점검(기본 true)
	auditFix: boolean?, -- 점검에서 차도·횡단보도 안 기둥류 제거(기본 true)
	zones: { any }?, -- Zones 데이터 대체
	parent: Instance?, -- 결과 모델 부모(기본 folder)
}

export type Stats = {
	parts: number,
	beams: number,
	byRole: { [string]: number },
	byStage: { [string]: number },
	byLod: { [string]: number },
	roads: number,
	overlayRoads: number,
	skipped: { [string]: number }, -- 배치 생략·잘림 사유별 개수(skip:* + 예산 초과)
	audit: any?, -- KoreanStreet.Audit
	auditOk: boolean, -- 점검 후 차도·횡단보도 안 기둥류 0
	ms: number,
}

local FEATURES = {
	"sidewalks",
	"markings",
	"utility",
	"trees",
	"props",
	"korean",
	"walls",
	"ground",
	"wear",
	"overlay",
}
Streetscape.FEATURES = FEATURES

local function countLod(root: Instance): { [string]: number }
	local out: { [string]: number } = { near = 0, mid = 0, far = 0 }
	for _, m in root:GetChildren() do
		local lod = m:GetAttribute("LOD")
		if type(lod) == "string" then
			local n = 0
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					n += 1
				end
			end
			out[lod] = (out[lod] or 0) + n
		end
	end
	return out
end

-- folder: 이미 건물이 지어진 District 폴더(월드 충돌 검사용). nil 이면 충돌 검사 없이 생성(견적용).
function Streetscape.build(folder: Instance?, options: Options?): (Model, Stats)
	local t0 = os.clock()
	local opts: { [string]: any } = (options or {}) :: any
	local root = Instance.new("Model")
	root.Name = Streetscape.MODEL_NAME
	root:SetAttribute("version", Streetscape.VERSION)
	CollectionService:AddTag(root, Util.TAG_ROOT)
	-- 월드 질의 전에 부모를 정해 두면 자기 자신이 질의에 걸리지 않게 제외 목록에 넣을 수 있다.
	local parent = opts.parent or folder
	if parent then
		root.Parent = parent
	end

	local features: { [string]: boolean } = {}
	for _, f in FEATURES do
		features[f] = true
	end
	if opts.features then
		for k, v in opts.features do
			features[k] = v
		end
	end

	local ctx: Util.Ctx = {
		root = root,
		opts = opts,
		stats = {},
		total = 0,
		beams = 0,
		budget = opts.maxParts or 60000,
		seed = opts.seed or 20261216,
		index = RoadIndex.build(opts),
		clear = Clearance.new(folder, root),
		features = features,
		shared = { crossings = {}, stops = {}, walks = {}, gutters = {}, parking = {} },
	}
	root:SetAttribute("seed", ctx.seed)

	-- 도로별 모델(LOD·등급 속성) — 스트리밍/클라이언트 LOD 단위
	local roadModels: { [number]: Model } = {}
	ctx.shared.roadModel = function(r: RoadIndex.Road): Model
		local existing = roadModels[r.id]
		if existing then
			return existing
		end
		local m = Util.model(
			string.format("Road_%03d_%s", r.id, if r.name ~= "" then r.name else "골목"),
			root
		)
		m:SetAttribute("LOD", r.lod)
		m:SetAttribute("class", r.class.key)
		m:SetAttribute("classLabel", r.class.label)
		m:SetAttribute("width", r.width)
		m:SetAttribute("verified", false)
		roadModels[r.id] = m
		return m
	end
	local utilityModel = Util.model("Utility", root)
	utilityModel:SetAttribute("LOD", "mixed")
	ctx.shared.utilityModel = utilityModel

	local byStage: { [string]: number } = {}
	local function stage(name: string, fn: (Util.Ctx) -> number)
		if not features[name] then
			return
		end
		local ok, res = pcall(fn, ctx)
		if ok then
			byStage[name] = res
		else
			byStage[name] = -1
			warn(string.format("[Streetscape] %s failed: %s", name, tostring(res)))
		end
	end

	Markings.plan(ctx)
	stage("sidewalks", Sidewalks.build)
	stage("markings", Markings.build)
	stage("utility", Utility.build)
	stage("trees", Trees.build)
	stage("props", Props.build)
	stage("korean", KoreanStreet.build)
	stage("walls", Walls.build)
	stage("ground", function(c: Util.Ctx): number
		return Ground.build(c, opts.zones)
	end)
	stage("wear", Wear.build)
	stage("overlay", KoreanStreet.overlay)

	-- Stage-0 자체 점검: 기둥·표지·볼라드·가로수가 차도/횡단보도/교차로 상자 안에 있는가
	local audit: any = nil
	if opts.audit ~= false then
		local okA, res = pcall(KoreanStreet.audit, ctx, opts.auditFix ~= false)
		if okA then
			audit = res
			if res.inRoad + res.inCrossing > 0 then
				warn(
					string.format(
						"[Streetscape] audit: %d standing parts in road, %d in crosswalk (removed %d parts) e.g. %s",
						res.inRoad,
						res.inCrossing,
						res.removed,
						table.concat(res.samples, ", ")
					)
				)
				ctx.total -= res.removed
			end
		else
			warn("[Streetscape] audit failed: " .. tostring(res))
		end
	end
	local skipped: { [string]: number } = {}
	for k, v in ctx.stats do
		if string.sub(k, 1, 5) == "skip:" then
			skipped[string.sub(k, 6)] = v
		end
	end
	if ctx.stats.skippedBudget then
		skipped.budget = ctx.stats.skippedBudget
	end

	local generated = 0
	local overlayRoads = 0
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate then
			generated += 1
		elseif r.overlay then
			overlayRoads += 1
		end
	end
	local stats: Stats = {
		parts = ctx.total,
		beams = ctx.beams,
		byRole = ctx.stats,
		byStage = byStage,
		byLod = countLod(root),
		roads = generated,
		overlayRoads = overlayRoads,
		skipped = skipped,
		audit = audit,
		auditOk = audit == nil
			or (opts.auditFix ~= false)
			or (audit.inRoad + audit.inCrossing == 0),
		ms = math.floor((os.clock() - t0) * 1000),
	}
	root:SetAttribute("parts", stats.parts)
	root:SetAttribute("beams", stats.beams)
	root:SetAttribute("roads", generated)
	root:SetAttribute("overlayRoads", overlayRoads)
	if audit then
		root:SetAttribute("auditChecked", audit.checked)
		root:SetAttribute("auditInRoad", audit.inRoad)
		root:SetAttribute("auditInCrossing", audit.inCrossing)
		root:SetAttribute("auditRemoved", audit.removed)
	end
	for k, v in skipped do
		root:SetAttribute("skip_" .. k, v)
	end
	root:SetAttribute("buildMs", stats.ms)
	for k, v in byStage do
		root:SetAttribute("stage_" .. k, v)
	end
	return root, stats
end

-- 월드 없이 생성만 해 보고 파트 수를 센 뒤 버린다(충돌 검사 생략 → 상한 견적).
function Streetscape.estimate(options: Options?): Stats
	local o: { [string]: any } = table.clone((options or {}) :: any)
	o.parent = nil
	o.estimate = true
	local model, stats = Streetscape.build(nil, o :: any)
	model:Destroy()
	return stats
end

-- 이전 결과 제거(재빌드 전)
function Streetscape.clear(parent: Instance)
	local old = parent:FindFirstChild(Streetscape.MODEL_NAME)
	if old then
		old:Destroy()
	end
end

-- 출력 창용 한 줄 요약
function Streetscape.summary(stats: Stats): string
	local stages: { string } = {}
	for k, v in stats.byStage do
		table.insert(stages, k .. "=" .. v)
	end
	table.sort(stages)
	local skips: { string } = {}
	for k, v in stats.skipped or {} do
		table.insert(skips, k .. "=" .. v)
	end
	table.sort(skips)
	local a = stats.audit
	local auditStr = if a
		then string.format(
			"audit checked=%d inRoad=%d inCrossing=%d removed=%d",
			a.checked,
			a.inRoad,
			a.inCrossing,
			a.removed
		)
		else "audit off"
	return string.format(
		"[Streetscape] parts=%d beams=%d roads=%d overlay=%d lod(near/mid/far)=%d/%d/%d %dms | %s | %s | skipped: %s",
		stats.parts,
		stats.beams,
		stats.roads,
		stats.overlayRoads or 0,
		stats.byLod.near or 0,
		stats.byLod.mid or 0,
		stats.byLod.far or 0,
		stats.ms,
		table.concat(stages, " "),
		auditStr,
		table.concat(skips, " ")
	)
end

return Streetscape
