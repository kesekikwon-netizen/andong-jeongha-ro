--!strict
-- Scene1SignsTest: Scene1Validator, Scene1ShopData 자동 검증 테스트 (ENGINEERING.md Domain E, verdict_signs_1).

local Scene1Types = require(script.Parent.Scene1Types)
local Scene1Validator = require(script.Parent.Scene1Validator)
local Scene1ShopData = require(script.Parent.Scene1ShopData)
local SignSurface = require(script.Parent.SignSurface)

local Scene1SignsTest = {}

export type TestReport = {
	passed: boolean,
	checks: number,
	failures: { string },
}

function Scene1SignsTest.run(): TestReport
	local failures: { string } = {}
	local checks = 0

	local function check(ok: boolean, msg: string)
		checks += 1
		if not ok then
			table.insert(failures, msg)
		end
	end

	-- 1) 실측 카탈로그 전수 검증 (오류 0건, 전화번호 0건)
	local catErrs, catIssues = Scene1Validator.validateCatalog(Scene1ShopData.catalog())
	check(
		catErrs == 0,
		string.format(
			"catalog validation errors: %d (first=%s)",
			catErrs,
			if catIssues[1] then catIssues[1].message else "none"
		)
	)

	-- 2) 전화번호 거부 테스트 (순수 더미 번호만 사용: 휴대전화·지역번호·국번)
	check(Scene1Validator.containsPhoneNumber("010-0000-0000"), "must reject mobile number")
	check(Scene1Validator.containsPhoneNumber("054-000-0000"), "must reject area landline")
	check(
		Scene1Validator.containsPhoneNumber("테스트학원 000-0000"),
		"must reject local landline"
	)
	check(Scene1Validator.containsPhoneNumber("T.000.0000"), "must reject dotted landline")
	check(not Scene1Validator.containsPhoneNumber("강남1길 88-5"), "must allow road address")
	check(not Scene1Validator.containsPhoneNumber("7-ELEVEN"), "must allow brand digits")

	local badPhone: Scene1Types.ShopfrontProfile = {
		id = "test-phone",
		address = "테스트 2",
		heroTier = "district_auto",
		verified = true,
		noSign = false,
		streetFaces = { "front" },
		signs = {
			{
				floor = 1,
				face = "front",
				text = "테스트학원 010-0000-0000",
				kind = "channel",
				bg = Color3.new(0.2, 0.2, 0.2),
				fg = Color3.new(1, 1, 1),
				nightLit = true,
			},
		},
		windowTreatment = "academy_bright",
		outsideGoods = {},
	}
	local phoneIssues = Scene1Validator.validateProfile(badPhone, 10, 10, 2, 3.6)
	local caughtPhone = false
	for _, iss in phoneIssues do
		if iss.severity == "error" and string.find(iss.message, "telephone", 1, true) then
			caughtPhone = true
			break
		end
	end
	check(caughtPhone, "validator must refuse phone numbers in sign text")

	-- 3) 미검증 건물에 텍스트 삽입 시 Validator 가 오류로 차단하는지 확인
	local badUnverified: Scene1Types.ShopfrontProfile = {
		id = "test-unverified",
		address = "테스트 1",
		heroTier = "district_auto",
		verified = false,
		noSign = false,
		streetFaces = { "front" },
		signs = {
			{
				floor = 1,
				face = "front",
				text = "가짜상호",
				kind = "lightbox",
				bg = Color3.new(1, 1, 1),
				fg = Color3.new(0, 0, 0),
				nightLit = true,
			},
		},
		windowTreatment = "shutter_closed",
		outsideGoods = {},
	}
	local badIssues = Scene1Validator.validateProfile(badUnverified, 10, 10, 2, 3.6)
	local caughtUnverified = false
	for _, iss in badIssues do
		if iss.severity == "error" then
			caughtUnverified = true
			break
		end
	end
	check(caughtUnverified, "validator must reject non-empty text on unverified shop")

	-- 4) 미검증 건물 리졸버가 가짜 상호 없이 중립 전면(셔터/커튼/불투명)을 돌려주는지 확인
	local dummyCtx: Scene1Types.BuildingCtx = {
		ox = 0,
		oz = 0,
		width = 10,
		depth = 10,
		floors = 2,
		floorHeight = 3.6,
		totalHeight = 7.2,
		facing = "south",
		detailLevel = 2,
		hash = 12345,
		hasMainSign = false,
		isVerified = false,
		signBg = Color3.fromRGB(200, 200, 200),
	}
	local resolved =
		Scene1ShopData.resolve({ id = "unknown-999", name = "미확인 99", params = {} }, dummyCtx)
	check(not resolved.verified, "resolved unknown must stay verified=false")
	check(#resolved.signs == 0, "resolved unknown must have 0 signs")
	check(
		resolved.windowTreatment == "shutter_closed"
			or resolved.windowTreatment == "neutral_curtain"
			or resolved.windowTreatment == "frosted_lower",
		"resolved unknown must use neutral front treatment"
	)

	-- 5) 벽면 초과 + NaN 경계 클램프 검증
	local overflowSign: Scene1Types.SignSpec = {
		floor = 1,
		face = "front",
		widthFrac = 1.8,
		offsetXFrac = 0.9,
		heightM = 0 / 0,
		text = "테스트",
		kind = "channel",
		bg = Color3.new(0.2, 0.2, 0.2),
		fg = Color3.new(1, 1, 1),
		nightLit = true,
	}
	local b = Scene1Validator.clampSignBounds(overflowSign, 8, 2, 3.6)
	check(not b.ok, "overflow/NaN sign must report ok=false")
	check(b.clampedWidth <= 8 and b.clampedWidth > 0, "clampedWidth must fit inside wall")
	check(
		math.abs(b.clampedOffsetU) + b.clampedWidth / 2 <= 4.01,
		"clamped span must stay inside wall"
	)
	check(
		b.clampedHeight == b.clampedHeight and b.clampedHeight > 0,
		"NaN height must clamp to finite positive"
	)

	-- 6) NaN/Inf floor·slot·offsetXFrac 방어 (레드팀 감사)
	local nanFloorSign: Scene1Types.SignSpec = {
		floor = 0 / 0,
		face = "front",
		slot = math.huge,
		slotCount = math.huge,
		widthFrac = 0 / 0,
		offsetXFrac = math.huge,
		heightM = -5,
		yOffsetM = 0 / 0,
		text = "안전테스트",
		kind = "lightbox",
		bg = Color3.new(0.9, 0.9, 0.9),
		fg = Color3.new(0.1, 0.1, 0.1),
		nightLit = true,
	}
	local nb = Scene1Validator.clampSignBounds(nanFloorSign, 0 / 0, 0 / 0, 0 / 0)
	check(not nb.ok, "NaN/Inf sign must report ok=false")
	check(
		nb.clampedWidth == nb.clampedWidth and nb.clampedWidth > 0,
		"NaN wallW/widthFrac must clamp to finite positive"
	)
	check(
		nb.clampedOffsetU == nb.clampedOffsetU and nb.clampedOffsetU ~= math.huge,
		"Inf slot/offset must clamp to finite"
	)
	check(
		nb.clampedY == nb.clampedY and nb.clampedY > 0 and nb.clampedY ~= math.huge,
		"NaN floor/yOffset must clamp to finite positive"
	)

	-- 7) SignSurface.canvasFor 비정상 치수(0/음수/NaN) 및 1:1 종횡비 보존 검증
	local cZero = SignSurface.canvasFor(Vector3.new(0, 0, 0))
	check(cZero.X > 0 and cZero.Y > 0, "canvasFor(0) must return positive Vector2")
	local cNan = SignSurface.canvasFor(Vector3.new(0 / 0, -2, math.huge))
	check(
		cNan.X == cNan.X and cNan.Y == cNan.Y and cNan.X > 0 and cNan.Y > 0,
		"canvasFor(NaN) must return finite positive Vector2"
	)
	local cSide = SignSurface.canvasFor(Vector3.new(0.5, 4, 12), Enum.NormalId.Right)
	check(cSide.X > cSide.Y, "Right face must use Z as width and Y as height")
	local cWide = SignSurface.canvasFor(Vector3.new(12, 1, 0.2))
	check(
		cWide.X == 1024 and math.abs((cWide.X / cWide.Y) - 12) < 0.25,
		"12:1 wide board must preserve 1:1 aspect ratio at 1024px cap"
	)

	-- 8) VWorld floorHeight=3.4m 에서 1층 간판 하단>=2.50m 및 2층 간판 2층 창 상단 회피 검증
	local f1Sign: Scene1Types.SignSpec = {
		floor = 1,
		face = "front",
		text = "일층간판",
		kind = "lightbox",
		bg = Color3.new(0.9, 0.9, 0.9),
		fg = Color3.new(0.1, 0.1, 0.1),
		nightLit = true,
	}
	local b1 = Scene1Validator.clampSignBounds(f1Sign, 8, 2, 3.4)
	check(
		b1.clampedY - b1.clampedHeight / 2 >= 2.50 - 1e-3,
		"1F sign bottom must stay >= 2.50m on floorHeight=3.4m"
	)
	local f2Sign: Scene1Types.SignSpec = {
		floor = 2,
		face = "front",
		text = "이층간판",
		kind = "channel",
		bg = Color3.new(0.2, 0.2, 0.2),
		fg = Color3.new(1, 1, 1),
		nightLit = true,
	}
	local b2 = Scene1Validator.clampSignBounds(f2Sign, 8, 2, 3.4)
	local f2WinTop = 3.4 + 3.4 * 0.55 + 0.80
	check(
		b2.clampedY - b2.clampedHeight / 2 >= f2WinTop - 1e-3,
		"2F sign bottom must clear 2F window top on floorHeight=3.4m"
	)

	-- 9) 구분자 없는 전화번호 제거 검증
	local strippedNoDash, hadNoDash = Scene1Validator.stripPhoneNumbers("테스트 01000000000")
	check(hadNoDash and strippedNoDash == "테스트", "must strip separator-less mobile number")

	return {
		passed = #failures == 0,
		checks = checks,
		failures = failures,
	}
end

return Scene1SignsTest
