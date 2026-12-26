--!strict
--!native
-- Scene1Validator: 상가·간판 레코드 정적/런타임 검증기 (ENGINEERING.md Domain A/E, verdict_signs_1).
-- 검사 항목:
--   1) 유한수/범위(NaN, Inf, 음수 치수, 색 채널 범위)
--   2) 상호 정직성: 미검증(verified=false) 건물에 텍스트 간판 금지, 검증 상가의 빈 간판 검출
--   3) 개인정보/전화번호 차단: 휴대전화(010 등)·지역번호(054 등)·국번-번호(XXX-XXXX) 전면 거부
--   4) 벽면 경계: 간판이 부모 벽 폭·높이 밖으로 튀어나오는지 검사하고 안전 치수로 클램프

local Scene1Types = require(script.Parent.Scene1Types)

local Scene1Validator = {}

local VALID_KINDS: { [string]: boolean } = {
	channel = true,
	lightbox = true,
	projecting = true,
	window_lettering = true,
	banner = true,
	awning_text = true,
	nameplate = true,
	standing = true,
}

local VALID_FACES: { [string]: boolean } = {
	front = true,
	back = true,
	east = true,
	west = true,
	corner = true,
}

local function isFinite(n: number?): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function isValidColor(c: Color3?): boolean
	if typeof(c) ~= "Color3" then
		return false
	end
	return isFinite(c.R)
		and isFinite(c.G)
		and isFinite(c.B)
		and c.R >= 0
		and c.R <= 1
		and c.G >= 0
		and c.G <= 1
		and c.B >= 0
		and c.B <= 1
end

-- 한국 전화번호·휴대전화 패턴 검출 (010-xxxx-xxxx, 054-xxx-xxxx, 050-xxxx-xxxx, xxx-xxxx, xxx.xxxx 등)
function Scene1Validator.containsPhoneNumber(text: string?): boolean
	if type(text) ~= "string" or text == "" then
		return false
	end
	-- 3~4자리 구분자 4자리 (예: 000-0000, T.000.0000, 010-0000-0000)
	if string.find(text, "%d%d%d+[-.%s)]+%d%d%d%d") ~= nil then
		return true
	end
	-- 010/011/016/017/018/019 휴대전화 접두어 + 숫자
	if string.find(text, "01[016789][-.%s)]*%d%d%d") ~= nil then
		return true
	end
	-- 054/050/070 지역·인터넷전화 접두어 + 숫자
	if string.find(text, "0[57][0-5][-.%s)]*%d%d%d") ~= nil then
		return true
	end
	return false
end

-- 런타임 방어용: 외부/구 데이터 문자열에서 전화번호를 제거하고 제거 여부를 돌려준다.
function Scene1Validator.stripPhoneNumbers(text: string): (string, boolean)
	if text == "" then
		return "", false
	end
	local orig = text
	local out = text
	out = string.gsub(out, "[Tt][Ee]?[Ll]?[.)%s:]*0?%d%d+[-.%s)]+%d%d%d+[-.%s]*%d%d%d%d", "")
	out = string.gsub(out, "[Tt][Ee]?[Ll]?[.)%s:]*%d%d%d+[-.%s)]+%d%d%d%d", "")
	out = string.gsub(out, "0%d%d[-.%s)]+%d%d%d+[-.%s]+%d%d%d%d", "")
	out = string.gsub(out, "%d%d%d+[-.%s)]+%d%d%d%d", "")
	out = string.gsub(out, "01[016789]%d%d%d%d%d%d%d%d?", "")
	out = string.gsub(out, "0[57][0-5]%d%d%d%d%d%d%d?", "")
	out = string.gsub(out, "%s*·%s*$", "")
	out = string.gsub(out, "^%s*·%s*", "")
	out = string.gsub(out, "%s+", " ")
	out = string.gsub(out, "^%s+", "")
	out = string.gsub(out, "%s+$", "")
	return out, (out ~= orig)
end

-- 간판이 부모 벽 폭(wallW)과 건물 총 높이(totalH) 안에 들어오는지 검사하고 안전 범위로 클램프한다.
function Scene1Validator.clampSignBounds(
	sign: Scene1Types.SignSpec,
	wallW: number,
	floors: number,
	floorH: number
): Scene1Types.BoundsCheck
	local safeW = if isFinite(wallW) and wallW > 1 then wallW else 6
	local safeFloors = if isFinite(floors) and floors >= 1 then math.floor(floors) else 1
	local safeFH = if isFinite(floorH) and floorH > 2 then floorH else 3.6
	local totalH = safeFloors * safeFH

	local margin = math.min(0.18, safeW * 0.04)
	local maxSpan = math.max(0.8, safeW - margin * 2)

	local slotCount = if isFinite(sign.slotCount) and (sign.slotCount :: number) >= 1
		then math.clamp(math.floor(sign.slotCount :: number), 1, 8)
		else 1
	local slot = if isFinite(sign.slot) and (sign.slot :: number) >= 1
		then math.clamp(math.floor(sign.slot :: number), 1, slotCount)
		else 1
	local rawW: number
	local rawU: number
	if sign.kind == "projecting" then
		rawW = 0.50
		rawU = if sign.cornerSide == "left" then -(safeW / 2 - 0.08) else (safeW / 2 - 0.08)
	elseif sign.kind == "nameplate" then
		rawW = math.min(safeW * 0.34, 2.4)
		rawU = (if isFinite(sign.offsetXFrac) then sign.offsetXFrac :: number else 0) * safeW
	elseif slotCount > 1 then
		local slotSpan = maxSpan / slotCount
		rawW = slotSpan - 0.16
		rawU = -maxSpan / 2 + slotSpan * (slot - 0.5)
	else
		local defaultFrac = if sign.kind == "window_lettering" then 0.78 else 0.84
		local frac = if isFinite(sign.widthFrac) then sign.widthFrac :: number else defaultFrac
		rawW = safeW * frac
		rawU = (if isFinite(sign.offsetXFrac) then sign.offsetXFrac :: number else 0) * safeW
	end

	local clampedW = math.clamp(if isFinite(rawW) then rawW else 2.0, 0.45, maxSpan)
	local maxU = math.max(0, safeW / 2 - margin - clampedW / 2)
	local clampedU: number
	if sign.kind == "projecting" then
		clampedU = math.clamp(if isFinite(rawU) then rawU else 0, -(safeW / 2), safeW / 2)
	else
		clampedU = math.clamp(if isFinite(rawU) then rawU else 0, -maxU, maxU)
	end

	local rawFloor = if isFinite(sign.floor) then math.floor(sign.floor) else 1
	local floorIdx = math.clamp(rawFloor, 1, safeFloors)
	local defaultH = if sign.kind == "projecting"
		then math.min(2.2, math.max(1.4, safeFH * 0.62))
		elseif sign.kind == "window_lettering" then math.min(1.24, safeFH * 0.36)
		elseif sign.kind == "nameplate" then 0.46
		elseif sign.kind == "banner" then 0.80
		elseif sign.kind == "channel" then 0.68
		else 0.74
	local rawH = if isFinite(sign.heightM) then sign.heightM :: number else defaultH
	local maxH = math.min(2.6, totalH - 0.4)
	if sign.kind == "window_lettering" and floorIdx >= 2 then
		-- 2층 창문 레터링이 상단 2층 띠간판과 겹치지 않도록 창 높이 안쪽으로 제한
		maxH = math.min(maxH, math.max(0.95, safeFH * 0.36))
	elseif (sign.kind == "channel" or sign.kind == "lightbox") and floorIdx >= 2 then
		-- 2층 이상 파시아 간판: 2층 창 상단(winTop) ~ 층 상단 스팬드럴 띠 안에 수납
		local winTop = (floorIdx - 1) * safeFH + safeFH * 0.55 + 0.80
		local bandSpace = floorIdx * safeFH - winTop - 0.04
		maxH = math.min(maxH, math.max(0.46, bandSpace))
	elseif (sign.kind == "channel" or sign.kind == "lightbox") and floorIdx == 1 then
		-- VWorld floorHeight=3.4m 포함 1층 간판: 하단>=2.52m, 상단<=safeFH-0.06m 확보
		maxH = math.min(maxH, math.max(0.54, safeFH - 2.58))
	end
	local clampedH = math.clamp(rawH, 0.28, maxH)

	local defaultY: number
	local minY = if sign.kind == "standing" then clampedH / 2 else 1.8 + clampedH / 2
	local maxY = math.max(minY, totalH - clampedH / 2 - 0.04)
	if sign.kind == "projecting" then
		defaultY = if safeFloors >= 2
			then safeFH + clampedH * 0.52
			else math.max(2.6, safeFH - 0.55)
	elseif sign.kind == "window_lettering" then
		defaultY = (floorIdx - 1) * safeFH + safeFH * 0.51
	elseif sign.kind == "nameplate" then
		defaultY = math.max(safeFH - 0.74, 2.52 + clampedH / 2)
		minY = math.max(minY, 2.50 + clampedH / 2)
	elseif floorIdx == 1 then
		-- 1층 간판 하단이 차양(2.42m)·포털(2.40m) 위(>=2.52m)에 놓이도록 보정
		defaultY = math.max(safeFH - 0.48, 2.52 + clampedH / 2)
		minY = math.max(minY, 2.50 + clampedH / 2)
	else
		-- 2층 이상 파시아 간판: 창문 상단(winTop) 바로 위 스팬드럴에 배치해 창 관통 0건 보장
		local winTop = (floorIdx - 1) * safeFH + safeFH * 0.55 + 0.80
		defaultY = winTop + clampedH / 2 + 0.04
		minY = math.max(minY, winTop + clampedH / 2 + 0.02)
		maxY = math.max(minY, totalH - clampedH / 2 + 0.04)
	end
	local rawY = defaultY + (if isFinite(sign.yOffsetM) then sign.yOffsetM :: number else 0)
	local clampedY = math.clamp(rawY, minY, maxY)

	local rawHeightValid = sign.heightM == nil or isFinite(sign.heightM)
	local rawFloorValid = isFinite(sign.floor)
	local rawSlotValid = (sign.slotCount == nil or isFinite(sign.slotCount))
		and (sign.slot == nil or isFinite(sign.slot))
	local rawFracValid = (sign.widthFrac == nil or isFinite(sign.widthFrac))
		and (sign.offsetXFrac == nil or isFinite(sign.offsetXFrac))
		and (sign.yOffsetM == nil or isFinite(sign.yOffsetM))
	local horizOk = sign.kind == "projecting" or (math.abs(rawU) + rawW / 2 <= safeW / 2 + 0.02)
	local vertOk = (rawY - rawH / 2 >= 0) and (rawY + rawH / 2 <= totalH + 0.05)

	return {
		ok = horizOk
			and vertOk
			and rawHeightValid
			and rawFloorValid
			and rawSlotValid
			and rawFracValid
			and isFinite(rawW)
			and isFinite(rawU)
			and isFinite(rawY),
		clampedWidth = clampedW,
		clampedOffsetU = clampedU,
		clampedY = clampedY,
		clampedHeight = clampedH,
	}
end

-- 단일 상가 프로필 검증. 오류·경고 목록을 반환한다.
function Scene1Validator.validateProfile(
	profile: Scene1Types.ShopfrontProfile,
	wallW: number?,
	wallD: number?,
	floors: number?,
	floorH: number?
): { Scene1Types.ValidationIssue }
	local issues: { Scene1Types.ValidationIssue } = {}
	local id = tostring(profile.id or profile.address or "unknown")

	local function push(field: string, severity: "error" | "warning", msg: string)
		table.insert(issues, {
			id = id,
			field = field,
			severity = severity,
			message = msg,
		})
	end

	if profile.address == "" then
		push("address", "warning", "empty address label")
	end

	local w = wallW or 10
	local d = wallD or 10
	local fl = floors or 2
	local fh = floorH or 3.6
	if not isFinite(w) or w <= 0 or not isFinite(d) or d <= 0 then
		push("dimensions", "error", "non-positive or non-finite footprint dimensions")
	end

	if not profile.verified then
		for idx, s in profile.signs do
			if s.text ~= "" then
				push(
					string.format("signs[%d].text", idx),
					"error",
					"unverified shop must not carry sign text (no invented names)"
				)
			end
		end
	elseif not profile.noSign and #profile.signs == 0 then
		push("signs", "warning", "verified commercial shop has zero sign entries")
	end

	for idx, s in profile.signs do
		local prefix = string.format("signs[%d]", idx)
		if not VALID_KINDS[s.kind] then
			push(prefix .. ".kind", "error", "unknown sign kind: " .. tostring(s.kind))
		end
		if not VALID_FACES[s.face] then
			push(prefix .. ".face", "error", "unknown face: " .. tostring(s.face))
		end
		if profile.verified and s.text == "" then
			push(prefix .. ".text", "error", "missing sign name on verified sign")
		end
		if Scene1Validator.containsPhoneNumber(s.text) then
			push(prefix .. ".text", "error", "telephone numbers are forbidden in signs")
		end
		if Scene1Validator.containsPhoneNumber(s.subText) then
			push(prefix .. ".subText", "error", "telephone numbers are forbidden in subText")
		end
		if type(s.panels) == "table" then
			for pIdx, pTxt in s.panels do
				if Scene1Validator.containsPhoneNumber(pTxt) then
					push(
						string.format("%s.panels[%d]", prefix, pIdx),
						"error",
						"telephone numbers are forbidden in window panels"
					)
				end
			end
		end
		if not isValidColor(s.bg) then
			push(prefix .. ".bg", "error", "invalid bg Color3")
		end
		if not isValidColor(s.fg) then
			push(prefix .. ".fg", "error", "invalid fg Color3")
		end
		if s.accent ~= nil and not isValidColor(s.accent) then
			push(prefix .. ".accent", "error", "invalid accent Color3")
		end
		local faceW = if s.face == "east" or s.face == "west" then d else w
		local bounds = Scene1Validator.clampSignBounds(s, faceW, fl, fh)
		if not bounds.ok then
			push(
				prefix .. ".bounds",
				"warning",
				string.format(
					"sign exceeds wall bounds (faceW=%.2f, floors=%d); clamped",
					faceW,
					fl
				)
			)
		end
	end

	if profile.awning and profile.awning.present then
		if not isValidColor(profile.awning.color) then
			push("awning.color", "error", "invalid awning Color3")
		end
		if not profile.verified and profile.awning.text and profile.awning.text ~= "" then
			push("awning.text", "error", "unverified shop must not carry awning text")
		end
		if Scene1Validator.containsPhoneNumber(profile.awning.text) then
			push("awning.text", "error", "telephone numbers are forbidden in awning text")
		end
	end

	if Scene1Validator.containsPhoneNumber(profile.standingText) then
		push("standingText", "error", "telephone numbers are forbidden in standingText")
	end

	if type(profile.rentalPosters) == "table" then
		for pIdx, txt in profile.rentalPosters do
			if Scene1Validator.containsPhoneNumber(txt) then
				push(
					string.format("rentalPosters[%d]", pIdx),
					"error",
					"telephone numbers are forbidden in posters"
				)
			end
		end
	end

	return issues
end

-- 카탈로그 전체 일괄 검증 (CI/테스트용).
function Scene1Validator.validateCatalog(
	catalog: { [string]: Scene1Types.ShopfrontProfile }
): (number, { Scene1Types.ValidationIssue })
	local all: { Scene1Types.ValidationIssue } = {}
	local errors = 0
	for _, prof in catalog do
		local list = Scene1Validator.validateProfile(prof, 10, 10, 3, 3.6)
		for _, issue in list do
			table.insert(all, issue)
			if issue.severity == "error" then
				errors += 1
			end
		end
	end
	return errors, all
end

return Scene1Validator
